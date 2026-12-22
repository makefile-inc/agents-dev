"""Tests for the installable skill in skills/find-agent-skill."""

from __future__ import annotations

import importlib.util
from dataclasses import asdict
from pathlib import Path

import build_site
import check_submission
import validate

SKILL = Path(__file__).resolve().parent.parent / "skills" / "find-agent-skill"
_spec = importlib.util.spec_from_file_location("find", SKILL / "scripts" / "find.py")
find = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(find)


def _entry(name: str, desc: str, works: list[str], stars: int = 1, tab: str = "skills"):
    """An entry exactly as build_site.py publishes it, so a renamed field fails here."""
    return asdict(
        build_site.Item(
            name,
            f"https://github.com/a/{name}",
            desc,
            tab,
            "Security",
            works,
            "a/b",
            stars,
        )
    )


ENTRIES = [
    _entry("terraform-kit", "Writes modules", ["Codex"], 5),
    _entry("cloud", "Reviews terraform plans", ["Any"], 900),
    _entry("slides", "Builds decks", ["Cursor"], 50),
    _entry("linter", "Lints terraform", [], tab="tools"),
]


def test_a_name_match_ranks_above_a_more_starred_description_match():
    hits = find.search(ENTRIES, "terraform")

    assert [h["name"] for h in hits] == ["terraform-kit", "cloud"]


def test_an_agent_keeps_skills_written_for_any_agent():
    hits = find.search(ENTRIES, "", agent="cursor")

    assert [h["name"] for h in hits] == ["cloud", "slides"]


def test_the_agent_names_match_the_list_vocabulary():
    assert {*find.AGENTS.values(), validate.ANY} == set(validate.WORKS_WITH)


def test_our_own_skill_meets_the_frontmatter_bar():
    fields, *_ = check_submission.parse_frontmatter(
        (SKILL / "SKILL.md").read_text(encoding="utf-8")
    )

    assert fields["name"] == SKILL.name
    assert 0 < len(fields["description"]) <= 1024
    assert fields["license"] == "CC0-1.0"
