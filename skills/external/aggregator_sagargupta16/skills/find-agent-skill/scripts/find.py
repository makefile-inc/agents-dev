#!/usr/bin/env python3
"""Search Awesome Agent Skills (https://github.com/Sagargupta16/awesome-skills).

    python find.py "pdf forms"
    python find.py terraform --agent codex --limit 5
    python find.py --category Security --json

Reads the list's published skills.json and prints the best matches. Standard
library only; it sends nothing but the request for that one file.
"""

from __future__ import annotations

import argparse
import json
import re
import sys
import urllib.error
import urllib.request
from pathlib import Path

DATA_URL = "https://sagargupta.online/awesome-skills/skills.json"
AGENTS = {
    "claude-code": "Claude Code",
    "codex": "Codex",
    "cursor": "Cursor",
    "gemini-cli": "Gemini CLI",
    "copilot": "Copilot",
}
INSTALLABLE = ("skills", "collections", "official")


def load(source: str) -> list[dict]:
    """Return the entries from a URL, or from a local copy of skills.json."""
    if not source.startswith("https://"):
        return json.loads(Path(source).read_text(encoding="utf-8"))
    req = urllib.request.Request(source, headers={"User-Agent": "find-agent-skill"})
    with urllib.request.urlopen(req, timeout=30) as resp:
        return json.load(resp)


def words(text: str) -> list[str]:
    return re.findall(r"[^\W_]+", text.lower())


def score(entry: dict, terms: list[str]) -> int:
    """Rank a match: a word in the name counts most, then the description."""
    fields = (
        (4, entry["name"]),
        (2, entry["desc"]),
        (1, f"{entry['category']} {entry['slug']}"),
    )
    total = 0
    for term in terms:
        best = 0
        for weight, text in fields:
            found = words(text)
            if term in found:
                best = max(best, weight * 2)
            elif len(term) > 2 and any(w.startswith(term) for w in found):
                best = max(best, weight)
        total += best
    return total


def search(
    entries: list[dict], query: str = "", agent: str = "", category: str = ""
) -> list[dict]:
    terms = words(query)
    hits = []
    for e in entries:
        if e["tab"] not in INSTALLABLE:
            continue
        works = e["works_with"]
        if agent and works and AGENTS[agent] not in works and "Any" not in works:
            continue
        if category and e["category"].lower() != category.lower():
            continue
        points = score(e, terms)
        if terms and not points:
            continue
        hits.append((points, e["stars"] or 0, e))
    hits.sort(key=lambda h: (-h[0], -h[1], h[2]["name"].lower()))
    return [e for _, _, e in hits]


def render(entry: dict) -> str:
    facts = [entry["category"], ", ".join(entry["works_with"])]
    if entry["stars"] is not None:
        facts.append(f"{entry['stars']:,} stars")
    if entry["pushed"]:
        facts.append(f"last push {entry['pushed']}")
    lines = [
        entry["name"],
        f"  {entry['desc']}",
        f"  {' | '.join(f for f in facts if f)}",
        f"  {entry['url']}",
    ]
    if entry.get("install"):
        lines.append(f"  install: {entry['install']}")
    return "\n".join(lines)


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Search Awesome Agent Skills.")
    parser.add_argument("query", nargs="*", help="words describing the task")
    parser.add_argument("--agent", choices=sorted(AGENTS), default="")
    parser.add_argument("--category", default="", help='for example "Testing & QA"')
    parser.add_argument("--limit", type=int, default=8)
    parser.add_argument("--json", action="store_true", help="print raw entries")
    parser.add_argument("--source", default=DATA_URL, help="URL or local skills.json")
    args = parser.parse_args(argv)
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    try:
        entries = load(args.source)
    except (urllib.error.URLError, TimeoutError, OSError, ValueError) as exc:
        print(f"could not read {args.source}: {exc}", file=sys.stderr)
        return 1
    hits = search(entries, " ".join(args.query), args.agent, args.category)
    shown = hits[: args.limit]
    if args.json:
        print(json.dumps(shown, indent=1, ensure_ascii=False))
        return 0
    if not hits:
        print("No match. Try one or two plainer words.")
        return 0
    print("\n\n".join(render(e) for e in shown))
    if len(hits) > len(shown):
        print(f"\n{len(hits) - len(shown)} more; raise --limit to see them.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
