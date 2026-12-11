#!/usr/bin/env python3
"""Unit tests for `tools/check_doc_paths.py`, each against a small checkout in a temp folder."""

from __future__ import annotations

import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import check_doc_paths


def hits(files: dict[str, str], only: list[str] | None = None) -> list[str]:
    """The check's findings on a checkout holding `files` (path -> text) beside a few real files."""
    with tempfile.TemporaryDirectory() as raw:
        root = Path(raw)
        tree = {
            "src/thing.gd": "extends RefCounted\n",
            "tools/real.sh": "#!/bin/sh\n",
            "art/crowd/park_bench.svg": "<svg/>\n",
            "docs/review/2026-01-01-a-b.md": "# x\n",
        }
        tree.update(files)
        for rel, text in tree.items():
            path = root / rel
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(text, encoding="utf-8")
        return check_doc_paths.check(root, only)


class CheckDocPathsTests(unittest.TestCase):
    def test_paths_and_names_that_exist_pass(self) -> None:
        doc = "`src/thing.gd`, `res://src/thing.gd`, `src/thing.gd:12`, `src/`, `art/crowd/` and `park_bench.svg`.\n"
        self.assertEqual(hits({"docs/EVENTS.md": doc}), [])

    def test_a_path_that_names_no_file_fails(self) -> None:
        found = hits({"docs/EVENTS.md": "first\n`art/props/park_bench.svg` is the bench.\n"})
        self.assertEqual(
            found, ["docs/EVENTS.md:2: art/props/park_bench.svg names no file or folder of the repository"]
        )

    def test_an_anchor_is_read_off_the_path(self) -> None:
        doc = "See `docs/review/2026-01-01-a-b.md#the-question` and `src/thing.gd#L3`.\n"
        self.assertEqual(hits({"docs/EVENTS.md": doc}), [])
        found = hits({"docs/EVENTS.md": "See `src/gone.gd#the-question`.\n"})
        self.assertEqual(found, ["docs/EVENTS.md:1: src/gone.gd names no file or folder of the repository"])

    def test_the_first_word_of_a_command_is_read(self) -> None:
        self.assertEqual(hits({"docs/EVENTS.md": "Run `tools/real.sh --help` or `real.sh -h`.\n"}), [])
        found = hits({"docs/EVENTS.md": "Run `tools/nope.sh --help`, then `nope.sh -h`.\n"})
        self.assertEqual(
            found,
            [
                "docs/EVENTS.md:1: tools/nope.sh names no file or folder of the repository",
                "docs/EVENTS.md:1: nope.sh names no file or folder of the repository",
            ],
        )

    def test_a_phrase_that_does_not_start_with_a_path_is_not_read(self) -> None:
        self.assertEqual(hits({"docs/EVENTS.md": "A `the src/gone.gd file` and `run tools/nope.sh`.\n"}), [])

    def test_a_folder_that_names_nothing_fails(self) -> None:
        self.assertEqual(len(hits({"CLAUDE.md": "See `src/gone/`.\n"})), 1)

    def test_a_bare_name_that_names_no_file_fails(self) -> None:
        found = hits({"README.md": "See `gone.py`.\n"})
        self.assertEqual(len(found), 1)
        self.assertIn("gone.py", found[0])

    def test_a_bare_name_is_found_at_any_depth(self) -> None:
        self.assertEqual(hits({"README.md": "`thing.gd`\n"}), [])

    def test_a_game_term_or_an_identifier_is_not_read(self) -> None:
        doc = "`police_patrol`, `SEEN_RADIUS`, `Baby.cry()`, `user://save.json` and `foo bar.gd`.\n"
        self.assertEqual(hits({"docs/MECHANICS.md": doc}), [])

    def test_a_placeholder_or_a_wildcard_is_not_a_name(self) -> None:
        doc = "`docs/todo/<entry>/`, `src/ui/**`, `src/{a,b}.gd`, `tests/test_x...gd` and `${root}/src/x.gd`.\n"
        self.assertEqual(hits({"docs/MECHANICS.md": doc}), [])

    def test_the_tail_of_a_family_of_names_is_not_a_name(self) -> None:
        self.assertEqual(hits({"docs/CITY.md": "The runs `_b.gd` and `_c.svg`.\n"}), [])

    def test_a_fenced_block_is_not_read(self) -> None:
        doc = "```\n`src/gone.gd`\n```\nafter `src/gone.gd`\n"
        self.assertEqual(
            hits({"docs/CITY.md": doc}), ["docs/CITY.md:4: src/gone.gd names no file or folder of the repository"]
        )

    def test_a_file_to_come_or_denied_is_not_read(self) -> None:
        doc = "A new `src/gone.gd`, and to be written `src/gone2.gd`; No `hal.gd`, no `var x`.\n"
        self.assertEqual(hits({"docs/CITY.md": doc}), [])

    def test_a_line_marked_lint_allow_is_not_read(self) -> None:
        self.assertEqual(hits({"docs/CITY.md": "`src/gone.gd` <!-- lint-allow: an example -->\n"}), [])

    def test_the_history_and_the_queue_are_not_read(self) -> None:
        files = {
            "docs/DECISIONS.md": "`src/gone.gd`\n",
            "docs/decisions/2026-01-01-a-b.md": "`src/gone.gd`\n",
            "docs/playtests/PLAYTEST-1.md": "`src/gone.gd`\n",
            "docs/todo/2026-01-01-a-b/README.md": "`src/gone.gd`\n",
            "docs/review/2026-01-01-a-b.md": "`src/gone.gd`\n",
        }
        self.assertEqual(hits(files), [])

    def test_the_skills_are_read(self) -> None:
        self.assertEqual(len(hits({".claude/skills/x/references/y.md": "`src/gone.gd`\n"})), 1)

    def test_a_gd_file_is_not_read(self) -> None:
        self.assertEqual(hits({"src/other.gd": "# `src/gone.gd`\n"}), [])

    def test_named_files_limit_the_scope(self) -> None:
        files = {"docs/CITY.md": "`src/gone.gd`\n", "docs/EVENTS.md": "`src/gone.gd`\n"}
        found = hits(files, ["docs/CITY.md", "docs/todo/x.md"])
        self.assertEqual(found, ["docs/CITY.md:1: src/gone.gd names no file or folder of the repository"])

    def test_a_path_git_ignores_is_not_read(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            subprocess.run(["git", "-C", str(root), "init", "-q"], check=True)
            (root / ".gitignore").write_text("/assets/baked/\n", encoding="utf-8")
            (root / "docs").mkdir()
            (root / "docs" / "VISUALS.md").write_text(
                "`assets/baked/` and `assets/baked/regions.json` and `assets/other/`\n", encoding="utf-8"
            )
            self.assertEqual(
                check_doc_paths.check(root),
                ["docs/VISUALS.md:1: assets/other/ names no file or folder of the repository"],
            )

    def test_the_real_tree_passes(self) -> None:
        self.assertEqual(check_doc_paths.check(check_doc_paths.ROOT), [])

    def test_a_named_file_that_does_not_exist_is_an_error(self) -> None:
        self.assertEqual(check_doc_paths.main(["docs/no-such-file.md"]), 2)


if __name__ == "__main__":
    unittest.main()
