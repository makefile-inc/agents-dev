#!/usr/bin/env python3
"""Build the searchable website for this list from README.md, into _site/.

README.md stays the single source of truth: this reads it with the same parser the
validator uses, adds live stars and last-push dates from the GitHub API when a token
is available, and renders one static page (cards rendered in HTML, so it works
without JavaScript; site/app.js only filters and sorts them), one landing page per
category and agent, a sitemap, and the two live images README.md shows.

    python scripts/build_site.py                  # no token: no stars, still builds
    GITHUB_TOKEN=$(gh auth token) python scripts/build_site.py
"""

from __future__ import annotations

import json
import os
import re
import shutil
import subprocess
import sys
import urllib.error
import urllib.request
from dataclasses import asdict, dataclass, field
from datetime import datetime, timezone
from html import escape
from pathlib import Path

import validate

ROOT = Path(__file__).resolve().parent.parent
SITE_SRC = ROOT / "site"
OUT = ROOT / "_site"
REPO = "Sagargupta16/awesome-skills"
REPO_URL = f"https://github.com/{REPO}"
SUBMIT_URL = f"{REPO_URL}/issues/new?template=add-skill.yml"
SITE_URL = "https://sagargupta.online/awesome-skills/"
# The badge listed projects can show. It links to the repository rather than the
# site because the repository is where a reader can star the list, and this one
# definition is shared with scripts/thank_contributors.py.
BADGE_URL = f"{SITE_URL}badge.svg"
# Installs skills/find-agent-skill, which searches this list from inside an agent.
FINDER_COMMAND = f"npx skills add {REPO}"
BADGE_MARKDOWN = f"[![Listed in Awesome Agent Skills]({BADGE_URL})]({REPO_URL})"

# The page's tabs: (key, label, README sections in it). Skills are split by category.
TABS = [
    ("skills", "Skills", validate.SKILL_CATEGORIES),
    ("collections", "Collections", ["Collections"]),
    ("official", "Official", ["Official"]),
    ("tools", "Tools", ["Tools"]),
    ("learn", "Learn", ["Tutorials & Articles"]),
    ("community", "Community", ["Community"]),
]
# The tab the page opens on, shown even before it has entries.
HOME_TAB = "skills"
# Tabs whose entries carry a "Works with" list, and so get the agent filter.
TAGGED = ("skills", "collections")
# owner/repo, also for links into a repository folder (".../tree/main/skills/pdf"),
# which then show the stars of the repository that holds them
GITHUB_RE = re.compile(
    r"^https?://github\.com/([\w.-]+)/([\w.-]+?)(?:\.git)?(?:[/#?].*)?$"
)
# A repository, or a folder inside one, in characters no shell gives a meaning to:
# the site hands readers a command to paste, so anything else gets no command.
SAFE_URL_RE = re.compile(r"https://github\.com/[\w.-]+/[\w.-]+(?:/tree/[\w./%-]+)?/?")
ADDED_RE = re.compile(r"^\+\s*(?:\||[-*+]\s).*?\]\((https?://[^)\s]+)\)")
BATCH = 50  # repositories per GraphQL request
PANEL_ROWS = 6  # entries in each README image


@dataclass
class Item:
    name: str
    url: str
    desc: str
    tab: str
    category: str
    works_with: list[str] = field(default_factory=list)  # agents, for table rows
    slug: str = ""  # owner/repo for GitHub links
    stars: int | None = None
    pushed: str = ""  # ISO date of the last push
    added: str = ""  # ISO date the entry joined the list
    order: int = 0  # position among additions, newest highest
    install: str = ""  # command that installs it with the skills CLI


@dataclass(frozen=True)
class Page:
    """One generated page: the home page, or a landing page for a slice of the skills."""

    slug: str = ""  # folder under the site root; "" is the home page
    label: str = ""
    title: str = "Awesome Agent Skills, Checked: {n} skills for coding agents"
    description: str = (
        "A curated, CI-checked list of {n} Agent Skills across {c} categories, plus"
        " collections, tools and guides. Every entry holds a SKILL.md, is open source"
        " and actively maintained."
    )
    h1: str = "Agent Skills,<br>checked before they are listed."
    lede: str = (
        "Every entry holds a SKILL.md an agent can load, states an open-source licence,"
        " was pushed to in the last 180 days, and documents how to install it, all"
        " verified by CI. Your project needs no minimum stars: new skills are welcome."
    )


HOME = Page()


def github_slug(url: str) -> str:
    """Return owner/repo for a repository URL, or "" for anything else."""
    m = GITHUB_RE.match(url)
    return f"{m.group(1)}/{m.group(2)}" if m else ""


def install_command(url: str, tab: str) -> str:
    """The skills CLI command for an entry that holds skills, or "" when none is safe."""
    if tab not in ("skills", "collections", "official"):
        return ""
    if not SAFE_URL_RE.fullmatch(url):
        return ""
    return f"npx skills add {url if '/tree/' in url else github_slug(url)}"


def parse_added(log: str) -> dict[str, tuple[str, int]]:
    """Map each URL to (date, order) of the oldest commit that added a row for it.

    `log` is newest first, so a later match is an older commit and replaces the
    earlier one: re-aligning a table re-adds its rows without making them new.
    """
    found: dict[str, tuple[str, int]] = {}
    date, order = "", 0
    for line in log.splitlines():
        if line.startswith("@@"):
            continue
        if line.startswith("@"):
            date, order = line[1:], order - 1
        elif m := ADDED_RE.match(line):
            found[m.group(1)] = (date, order)
    return found


def add_dates(items: list[Item]) -> None:
    """Fill when each entry joined, from README.md's history. Needs a full clone."""
    try:
        log = subprocess.run(
            ["git", "log", "--format=@%cs", "-p", "-U0", "--", "README.md"],
            cwd=ROOT,
            capture_output=True,
            check=True,
        ).stdout.decode("utf-8", "replace")
    except (OSError, subprocess.CalledProcessError) as exc:
        print(f"no git history, building without added dates: {exc}")
        return
    added = parse_added(log)
    for i in items:
        i.added, i.order = added.get(i.url, ("", -len(added)))


def load_items(lines: list[str]) -> list[Item]:
    """Return every entry in README.md, tagged with the tab and category it belongs to."""
    entries, _, _ = validate.parse(lines)
    items = []
    for tab, _, sections in TABS:
        for section in sections:
            for e in entries.get(section, []):
                works = [w for w in validate.split_works_with(e.third) if w]
                items.append(
                    Item(
                        e.name,
                        e.url,
                        e.desc,
                        tab,
                        section,
                        works,
                        github_slug(e.url),
                        install=install_command(e.url, tab),
                    )
                )
    return items


def _graphql(query: str, token: str) -> dict:
    req = urllib.request.Request(
        "https://api.github.com/graphql",
        data=json.dumps({"query": query}).encode(),
        headers={"Authorization": f"bearer {token}", "User-Agent": REPO},
    )
    with urllib.request.urlopen(req, timeout=60) as resp:
        return json.load(resp).get("data") or {}


def add_github_stats(items: list[Item], token: str) -> int:
    """Fill stars and last push for GitHub entries; return how many were found."""
    slugs = sorted({i.slug for i in items if i.slug})
    stats: dict[str, tuple[int, str]] = {}
    for start in range(0, len(slugs), BATCH):
        batch = slugs[start : start + BATCH]
        fields = " ".join(
            f"r{n}: repository(owner: {json.dumps(s.split('/')[0])}, name: {json.dumps(s.split('/')[1])})"
            " { nameWithOwner stargazerCount pushedAt }"
            for n, s in enumerate(batch)
        )
        try:
            data = _graphql(f"query {{ {fields} }}", token)
        except (urllib.error.URLError, TimeoutError) as exc:
            print(f"GitHub stats batch failed, building without them: {exc}")
            continue
        for n, slug in enumerate(batch):
            repo = data.get(f"r{n}")
            if repo:
                stats[slug.lower()] = (repo["stargazerCount"], repo["pushedAt"][:10])
    for i in items:
        if i.slug.lower() in stats:
            i.stars, i.pushed = stats[i.slug.lower()]
    return len(stats)


def _stars(n: int | None) -> str:
    if n is None:
        return ""
    return f"{n / 1000:.1f}k".replace(".0k", "k") if n >= 1000 else str(n)


def render_card(i: Item) -> str:
    meta = [f'<span class="chip">{escape(agent)}</span>' for agent in i.works_with]
    if i.stars is not None:
        meta.append(
            f'<span class="stat" title="{i.stars:,} stars"><svg viewBox="0 0 16 16" aria-hidden="true">'
            '<path d="M8 1.5l1.9 4 4.4.5-3.3 3 .9 4.3L8 11.2 4.1 13.3 5 9 1.7 6l4.4-.5z"/></svg>'
            f"{_stars(i.stars)}</span>"
        )
    if i.pushed:
        meta.append(f'<time class="stat" datetime="{i.pushed}">{i.pushed}</time>')
    source = i.slug or re.sub(r"^https?://(www\.)?", "", i.url).split("/")[0]
    search = " ".join([i.name, i.desc, *i.works_with, i.category, i.slug]).lower()
    if i.install:
        # app.js shows it: without JavaScript the button could not copy anything
        meta.append(
            f'<button class="copy" type="button" hidden data-copy="{escape(i.install, quote=True)}"'
            f' aria-label="Copy the install command for {escape(i.name, quote=True)}">Copy install</button>'
        )
    return (
        '<article class="card"'
        f' data-tab="{i.tab}" data-cat="{escape(i.category, quote=True)}"'
        f' data-agents="{escape(",".join(i.works_with), quote=True)}" data-stars="{i.stars or 0}"'
        f' data-pushed="{i.pushed}" data-added="{i.order}" data-name="{escape(i.name.lower(), quote=True)}"'
        f' data-search="{escape(search, quote=True)}">'
        f'<span class="card-top"><a class="name" href="{escape(i.url, quote=True)}"'
        f' target="_blank" rel="noopener">{escape(i.name)}</a>'
        '<svg class="arrow" viewBox="0 0 16 16" aria-hidden="true"><path d="M5 11L11 5M6 5h5v5"/></svg></span>'
        f'<span class="source">{escape(source)}</span>'
        f'<span class="desc">{escape(i.desc)}</span>'
        f'<span class="meta">{"".join(meta)}</span></article>'
    )


def agent_label(agent: str) -> str:
    """How the filter names an agent; `Any` means written to the open standard."""
    return "Any agent (open standard)" if agent == validate.ANY else agent


def slugify(text: str) -> str:
    return re.sub(r"[^a-z0-9]+", "-", text.lower()).strip("-")


def landing_pages(items: list[Item]) -> list[tuple[Page, list[Item]]]:
    """A page per agent and per category, so each has its own title a search can find."""
    skills = [i for i in items if i.tab == HOME_TAB]
    pages = []
    for agent in validate.WORKS_WITH:
        if agent == validate.ANY:
            continue
        subset = [i for i in skills if {agent, validate.ANY} & set(i.works_with)]
        page = Page(
            slug=f"{slugify(agent)}-skills",
            label=agent,
            title=f"{agent} skills: {{n}} checked and open source",
            description=(
                f"{{n}} skills that work with {agent}, across {{c}} categories. Each one"
                " holds a SKILL.md, is open source and was updated in the last 180 days."
            ),
            h1=f"{agent} skills,<br>checked before they are listed.",
            lede=(
                f"Skills whose authors name {agent}, plus those written for any agent."
                " Each holds a SKILL.md, states an open-source licence and was pushed to"
                " in the last 180 days."
            ),
        )
        pages.append((page, subset))
    for category in validate.SKILL_CATEGORIES:
        name = escape(category)
        page = Page(
            slug=f"{slugify(category)}-skills",
            label=category,
            title=f"{name} agent skills: {{n}} checked and open source",
            description=(
                f"{{n}} {name} skills for Claude Code, Codex, Cursor, Gemini CLI and"
                " Copilot. Each one holds a SKILL.md, is open source and was updated in"
                " the last 180 days."
            ),
            h1=f"{name} skills<br>for coding agents.",
            lede=(
                "Each holds a SKILL.md an agent can load, states an open-source licence"
                " and was pushed to in the last 180 days, all verified by CI."
            ),
        )
        pages.append((page, [i for i in skills if i.category == category]))
    return [(page, subset) for page, subset in pages if subset]


def render_browse(items: list[Item], root: str) -> str:
    """Links to every landing page."""
    return "".join(
        f'<a href="{root}{page.slug}/">{escape(page.label)}'
        f'<span class="count">{len(subset)}</span></a>'
        for page, subset in landing_pages(items)
    )


def render_panel(title: str, rows: list[tuple[str, str, str]]) -> str:
    """A README image: (name, category, fact) rows on the site's dark card."""

    def cut(text: str, limit: int) -> str:
        return text if len(text) <= limit else text[: limit - 3].rstrip() + "..."

    height = 58 + 44 * len(rows)
    body = "".join(
        f'<g transform="translate(20 {58 + 44 * n})">'
        '<path d="M0 0H400" stroke="#fff" stroke-opacity=".08"/>'
        f'<text y="19" fill="#eceef1" font-size="15" font-weight="600">{escape(cut(name, 32))}</text>'
        f'<text y="35" fill="#9aa1ab" font-size="12">{escape(category)}</text>'
        f'<text x="400" y="27" fill="#5eb1ff" font-size="14" font-weight="600" text-anchor="end">{escape(fact)}</text></g>'
        for n, (name, category, fact) in enumerate(rows)
    )
    label = escape(f"{title}: " + ", ".join(r[0] for r in rows), quote=True)
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="440" height="{height}"'
        f' viewBox="0 0 440 {height}" role="img" aria-label="{label}">'
        f'<rect x=".5" y=".5" width="439" height="{height - 1}" rx="14" fill="#0a0b0d" stroke="#2a2e35"/>'
        '<g font-family="-apple-system,BlinkMacSystemFont,Segoe UI,Helvetica,Arial,sans-serif">'
        f'<text x="20" y="36" fill="#eceef1" font-size="18" font-weight="700">{escape(title)}</text>'
        f"{body}</g></svg>\n"
    )


def panels(items: list[Item]) -> dict[str, str]:
    """The live images: the most-starred skills and the newest entries."""
    skills = [i for i in items if i.tab == HOME_TAB]
    top = sorted(skills, key=lambda i: (-(i.stars or 0), i.name.lower()))
    new = sorted(
        (i for i in items if i.tab in TAGGED), key=lambda i: (-i.order, i.name.lower())
    )
    return {
        "most-starred.svg": render_panel(
            "Most starred",
            [(i.name, i.category, _stars(i.stars)) for i in top[:PANEL_ROWS]],
        ),
        "just-added.svg": render_panel(
            "Just added", [(i.name, i.category, i.added) for i in new[:PANEL_ROWS]]
        ),
    }


def render_sitemap(pages: list[Page], built: datetime) -> str:
    urls = "".join(
        f"<url><loc>{SITE_URL}{p.slug + '/' if p.slug else ''}</loc>"
        f"<lastmod>{built:%Y-%m-%d}</lastmod></url>\n"
        for p in pages
    )
    return (
        '<?xml version="1.0" encoding="UTF-8"?>\n'
        f'<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n{urls}</urlset>\n'
    )


def render_page(
    items: list[Item],
    template: str,
    built: datetime,
    page: Page = HOME,
    browse: str = "",
) -> str:
    counts = {tab: sum(1 for i in items if i.tab == tab) for tab, _, _ in TABS}
    tabs = "".join(
        f'<button class="tab" role="tab" data-tab="{key}" aria-selected="{str(key == HOME_TAB).lower()}">'
        f'{label}<span class="count">{counts[key]}</span></button>'
        for key, label, _ in TABS
        if counts[key] or key == HOME_TAB
    )
    categories = "".join(
        f'<button class="cat" data-cat="{escape(c, quote=True)}">{escape(c)}'
        f'<span class="count">{sum(1 for i in items if i.category == c)}</span></button>'
        for c in validate.SKILL_CATEGORIES
        if any(i.category == c for i in items)
    )
    named = {agent for i in items if i.tab in TAGGED for agent in i.works_with}
    agent_options = "".join(
        f'<option value="{escape(a, quote=True)}">{escape(agent_label(a))}</option>'
        for a in validate.WORKS_WITH
        if a in named
    )
    skills = [i for i in items if i.tab == HOME_TAB]
    n, c = len(skills), len({i.category for i in skills})
    values = {
        "{{ROOT}}": "../" if page.slug else "./",
        "{{CANONICAL}}": f"{SITE_URL}{page.slug + '/' if page.slug else ''}",
        "{{SITE_URL}}": SITE_URL,
        "{{TITLE}}": page.title.format(n=n, c=c),
        "{{DESCRIPTION}}": page.description.format(n=n, c=c),
        "{{H1}}": page.h1,
        "{{LEDE}}": page.lede,
        "{{BROWSE}}": browse,
        "{{FINDER}}": FINDER_COMMAND,
        "{{SKILL_COUNT}}": str(n),
        "{{CATEGORY_COUNT}}": str(c),
        "{{COLLECTION_COUNT}}": str(counts["collections"]),
        "{{TOTAL_COUNT}}": str(len(items)),
        "{{UPDATED}}": built.strftime("%Y-%m-%d"),
        "{{UPDATED_ISO}}": built.strftime("%Y-%m-%dT%H:%MZ"),
        "{{TABS}}": tabs,
        "{{CATEGORIES}}": categories,
        "{{AGENT_OPTIONS}}": agent_options,
        "{{CARDS}}": "\n".join(render_card(i) for i in items),
        "{{REPO_URL}}": REPO_URL,
        "{{SUBMIT_URL}}": escape(SUBMIT_URL, quote=True),
        "{{BADGE_MARKDOWN}}": escape(BADGE_MARKDOWN),
    }
    html = template
    for key, value in values.items():
        html = html.replace(key, value)
    return html


def build(token: str | None) -> Path:
    items = load_items(
        (ROOT / "README.md").read_text(encoding="utf-8").splitlines(True)
    )
    add_dates(items)
    found = add_github_stats(items, token) if token else 0
    if OUT.exists():
        shutil.rmtree(OUT)
    OUT.mkdir()
    template = (SITE_SRC / "index.html").read_text(encoding="utf-8")
    built = datetime.now(timezone.utc)
    landings = landing_pages(items)
    for page, subset in [(HOME, items), *landings]:
        folder = OUT / page.slug
        folder.mkdir(exist_ok=True)
        browse = render_browse(items, "../" if page.slug else "./")
        (folder / "index.html").write_text(
            render_page(subset, template, built, page, browse), encoding="utf-8"
        )
    (OUT / "sitemap.xml").write_text(
        render_sitemap([HOME, *(page for page, _ in landings)], built), encoding="utf-8"
    )
    for name, svg in panels(items).items():
        (OUT / name).write_text(svg, encoding="utf-8")
    for name in (
        "styles.css",
        "app.js",
        "favicon.svg",
        "badge.svg",
        "banner.svg",
        "social.png",
    ):
        shutil.copy2(SITE_SRC / name, OUT / name)
    (OUT / "skills.json").write_text(
        json.dumps([asdict(i) for i in items], indent=1) + "\n", encoding="utf-8"
    )
    (OUT / ".nojekyll").write_text("", encoding="utf-8")
    print(f"built {len(items)} entries into {OUT} ({found} with GitHub stats)")
    return OUT


if __name__ == "__main__":
    build(os.environ.get("GITHUB_TOKEN") or os.environ.get("GH_TOKEN"))
    sys.exit(0)
