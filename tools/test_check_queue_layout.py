#!/usr/bin/env python3
"""Unit tests for `tools/check_queue_layout.py`, each against a small queue in a temp folder."""

from __future__ import annotations

import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import check_queue_layout

ENTRY = "docs/todo/2026-01-01-calm-owl"


def hits(files: dict[str, str], only: list[str] | None = None) -> list[str]:
    """The check's findings on a checkout holding `files` (path -> text) beside a real doc."""
    with tempfile.TemporaryDirectory() as raw:
        root = Path(raw)
        tree = {"CLAUDE.md": "# x\n", ".claude/skills/a/SKILL.md": "# x\n"}
        tree.update(files)
        for rel, text in tree.items():
            path = root / rel
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(text, encoding="utf-8")
        return check_queue_layout.check(root, only)


def readme(text: str, **items: str) -> list[str]:
    """Findings for an entry whose README is `text` and which holds the item files named in `items`."""
    files = {f"{ENTRY}/README.md": text}
    for name in items:
        files[f"{ENTRY}/{name}.md"] = "An item.\n"
    return hits(files)


def narration(text: str) -> list[str]:
    """Findings for an entry file holding `text`."""
    return hits({f"{ENTRY}/README.md": text})


class ItemFilesTests(unittest.TestCase):
    def test_a_named_item_that_exists_passes(self) -> None:
        self.assertEqual(
            readme("1. `first.md`\n2. `docs/todo/2026-01-01-calm-owl/second.md`\n", first="", second=""), []
        )

    def test_a_named_item_that_is_gone_fails(self) -> None:
        found = readme("Items:\n1. `first.md`\n2. `second.md`\n", first="")
        self.assertEqual(found, [f"{ENTRY}/README.md:3: second.md is no item file of this entry (the file is gone)"])

    def test_a_path_into_its_own_entry_that_is_gone_fails(self) -> None:
        found = readme("See `docs/todo/2026-01-01-calm-owl/gone.md`.\n")
        self.assertEqual(len(found), 1)

    def test_a_file_that_exists_elsewhere_is_not_an_item(self) -> None:
        self.assertEqual(readme("See `SKILL.md` and `CLAUDE.md` and `README.md`.\n"), [])

    def test_a_path_into_another_entry_is_not_read(self) -> None:
        self.assertEqual(readme("See `docs/todo/2026-02-02-other-owl/gone.md`.\n"), [])

    def test_an_item_file_the_readme_does_not_name_passes(self) -> None:
        self.assertEqual(readme("Prose only.\n", loose=""), [])
        self.assertEqual(readme("1. `first.md`\n", first="", loose=""), [])

    def test_a_name_after_new_or_no_is_not_read(self) -> None:
        self.assertEqual(readme("A new `later.md`, and no `never.md`.\n"), [])

    def test_a_fenced_block_and_an_allowed_line_are_not_read(self) -> None:
        self.assertEqual(readme("```\n`gone.md`\n```\n`gone.md` <!-- lint-allow -->\n"), [])

    def test_only_a_readme_is_read_for_names(self) -> None:
        files = {f"{ENTRY}/README.md": "# x\n", f"{ENTRY}/item.md": "See `gone.md`.\n"}
        self.assertEqual(hits(files), [])


class NarrationTests(unittest.TestCase):
    def test_a_leading_status_word_fails(self) -> None:
        for line in (
            "Built: the thing.",
            "Done: the thing.",
            "- **Done:** it.",
            "Merged in #2090.",
            "Merged",
            "1. Shipped as #2001",
        ):
            with self.subTest(line=line):
                self.assertEqual(len(narration(f"{line}\n")), 1)

    def test_a_status_word_in_another_sense_passes(self) -> None:
        for line in (
            "Done when the suite is green.",
            "Built from the three parts.",
            "Fixed lanes are kept.",
            "Merged lanes are kept.",
        ):
            with self.subTest(line=line):
                self.assertEqual(narration(f"{line}\n"), [])

    def test_work_done_in_a_pull_request_fails(self) -> None:
        for line in (
            "The first half was built in #2090.",
            "It was merged in PR 2090.",
            "PR #2090 merged on Monday.",
            "It landed in the branch of the earlier work.",
            "Fixed in pull request 12.",
            "It was built in `tooling-golden-owl-x`.",
        ):
            with self.subTest(line=line):
                self.assertEqual(len(narration(f"{line}\n")), 1)

    def test_a_future_or_conditional_sense_passes(self) -> None:
        for line in (
            "It is to be built in PR 2090.",
            "Once it is merged in #2090 the item goes.",
            "Nothing is built before the player answers in PR 12.",
            "If it was fixed in #2090, this goes.",
        ):
            with self.subTest(line=line):
                self.assertEqual(narration(f"{line}\n"), [])

    def test_a_sentence_about_the_players_words_passes(self) -> None:
        self.assertEqual(narration("The ask was built in the earlier PR 2090 (inbox #2106 in azure-stork).\n"), [])
        self.assertEqual(narration('The player said "it was built in #2090" and nothing else.\n'), [])
        self.assertEqual(narration("> It was merged in PR 2090.\n"), [])

    def test_another_sentence_of_the_line_is_read(self) -> None:
        self.assertEqual(len(narration("A fine point. It was merged in PR 2090. Another.\n")), 1)

    def test_a_fenced_block_and_an_allowed_line_are_not_read(self) -> None:
        self.assertEqual(narration("```\nBuilt: x\n```\nBuilt: x <!-- lint-allow -->\n"), [])

    def test_an_item_file_is_read_too(self) -> None:
        files = {f"{ENTRY}/README.md": "# x\n", f"{ENTRY}/item.md": "Done: it.\n"}
        self.assertEqual(hits(files), [f"{ENTRY}/item.md:1: narrates work done (the queue holds open work only)"])


class ScopeTests(unittest.TestCase):
    def test_named_files_limit_the_scope(self) -> None:
        files = {f"{ENTRY}/README.md": "Done: x\n", "docs/todo/2026-02-02-other-owl/README.md": "Done: y\n"}
        found = hits(files, ["docs/todo/2026-02-02-other-owl/README.md", "docs/CITY.md"])
        self.assertEqual(
            found, ["docs/todo/2026-02-02-other-owl/README.md:1: narrates work done (the queue holds open work only)"]
        )

    def test_the_real_queue_passes(self) -> None:
        self.assertEqual(check_queue_layout.check(check_queue_layout.ROOT), [])

    def test_a_named_file_that_does_not_exist_is_an_error(self) -> None:
        self.assertEqual(check_queue_layout.main(["docs/todo/no-such/README.md"]), 2)


if __name__ == "__main__":
    unittest.main()
