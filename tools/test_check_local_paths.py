#!/usr/bin/env python3
"""Unit tests for `tools/check_local_paths.py`, each against a small checkout in a temp folder."""

from __future__ import annotations

import contextlib
import io
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import check_local_paths

RECORD = "docs/decisions/2026-01-01-calm-owl.md"


def hits(files: dict[str, str], only: list[str] | None = None) -> list[str]:
    """The check's findings on a checkout holding `files` (path -> text)."""
    with tempfile.TemporaryDirectory() as raw:
        root = Path(raw)
        for rel, text in files.items():
            path = root / rel
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(text, encoding="utf-8")
        return check_local_paths.check(root, only)


class CheckLocalPathsTests(unittest.TestCase):
    def test_each_machine_path_prefix_fails(self) -> None:
        for path in (
            "/Users/someone/work/log.txt",
            "/tmp/run.log",
            "/private/tmp/run/",
            "/private/var/folders/x",
            "/var/folders/ab/cd",
            "$CLAUDE_JOB_DIR/report.md",
            "${CLAUDE_JOB_DIR}/report.md",
            ".claude/briefs/designs/plan.md",
            ".claude/briefs/designs/plan/",
        ):
            with self.subTest(path=path):
                found = hits({RECORD: f"first\nThe log is at `{path}` there.\n"})
                self.assertEqual(len(found), 1, found)
                self.assertTrue(found[0].startswith(f"{RECORD}:2: "), found)

    def test_the_message_names_the_whole_path(self) -> None:
        found = hits({RECORD: "see `.claude/briefs/designs/plan.md`, local\n"})
        self.assertEqual(len(found), 1)
        self.assertTrue(found[0].startswith(f"{RECORD}:1: .claude/briefs/designs/plan.md is a path only one"), found)

    def test_the_briefs_folder_named_as_a_convention_is_not_a_pointer(self) -> None:
        doc = "Briefs live in `.claude/briefs/` and are not committed; so is `.claude/briefs/`.\n"
        self.assertEqual(hits({RECORD: doc}), [])

    def test_a_briefs_path_wrapped_at_its_slash_fails_on_its_first_line(self) -> None:
        found = hits({RECORD: "a\nthe design (`.claude/briefs/\ndesigns/plan.md`, local)\n"})
        self.assertEqual(len(found), 1)
        self.assertIn(f"{RECORD}:2: ", found[0])

    def test_a_longer_path_that_only_contains_the_prefix_is_not_one(self) -> None:
        doc = "`build/tmp/x`, `a.tmp/x`, `src/Users/x.gd`, `my-tmp/`, `/temp/x`, `/Userspace/`.\n"
        self.assertEqual(hits({RECORD: doc}), [])

    def test_a_path_under_the_home_folder_is_no_machine_path(self) -> None:
        doc = "`~/tmp/x`, `~/private/tmp/z` and `~/var/folders/y`.\n"
        self.assertEqual(hits({RECORD: doc}), [])

    def test_a_home_path_is_not_read(self) -> None:
        doc = "Settings live in `~/.claude/settings.json`, the saves under `~/Library/Application Support/`.\n"
        self.assertEqual(hits({RECORD: doc, "docs/TELEMETRY.md": doc}), [])

    def test_the_scope_is_the_readme_the_top_level_docs_the_records_the_review_items_and_the_queue(self) -> None:
        bad = "`/tmp/x.log`\n"
        files = {
            "README.md": bad,
            "docs/CITY.md": bad,
            RECORD: bad,
            "docs/review/2026-01-01-calm-owl.md": bad,
            "docs/todo/2026-01-01-calm-owl/README.md": bad,
            "docs/todo/2026-01-01-calm-owl/an-item.md": bad,
        }
        self.assertEqual(len(hits(files)), 6)

    def test_what_teaches_or_quotes_is_not_read(self) -> None:
        bad = "`/tmp/x.log` and `.claude/briefs/designs/plan.md`\n"
        files = {
            "CLAUDE.md": bad,
            "AGENTS.md": bad,
            ".claude/skills/x/SKILL.md": bad,
            ".claude/skills/x/references/y.md": bad,
            "docs/DECISIONS.md": bad,
            "docs/playtests/2026-01-01-calm-owl.md": bad,
            "docs/todo/README.md": bad,
            "docs/todo/2026-01-01-calm-owl/sub/deeper.md": bad,
            "docs/decisions/sub/deeper.md": bad,
            "docs/evidence/folder/README.md": bad,
            "tools/notes.md": bad,
        }
        self.assertEqual(hits(files), [])

    def test_a_line_marked_lint_allow_is_not_read(self) -> None:
        self.assertEqual(hits({RECORD: "`/tmp/x.log` <!-- lint-allow: an example -->\n"}), [])

    def test_named_files_outside_the_scope_are_skipped_and_inside_it_are_read(self) -> None:
        files = {RECORD: "`/tmp/a`\n", "CLAUDE.md": "`/tmp/b`\n"}
        self.assertEqual(len(hits(files, [RECORD, "CLAUDE.md"])), 1)

    def test_a_clean_tree_passes(self) -> None:
        self.assertEqual(hits({RECORD: "Nothing local here.\n", "README.md": "# Nappy\n"}), [])


class MainTests(unittest.TestCase):
    def run_main(self, argv: list[str]) -> tuple[int, str, str]:
        out, err = io.StringIO(), io.StringIO()
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
            try:
                code = check_local_paths.main(argv)
            except SystemExit as exit_:
                code = int(exit_.code) if isinstance(exit_.code, int) else 1
        return code, out.getvalue(), err.getvalue()

    def test_help_exits_zero(self) -> None:
        code, out, _ = self.run_main(["--help"])
        self.assertEqual(code, 0)
        self.assertIn("usage", out)

    def test_an_unknown_flag_is_rejected(self) -> None:
        code, _, _ = self.run_main(["--nope"])
        self.assertEqual(code, 2)

    def test_a_missing_file_is_an_error(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            code, _, err = self.run_main(["--root", raw, "docs/gone.md"])
        self.assertEqual(code, 2)
        self.assertIn("no such file", err)

    def test_a_hit_exits_one_and_a_clean_tree_zero(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            path = Path(raw) / RECORD
            path.parent.mkdir(parents=True)
            path.write_text("clean\n", encoding="utf-8")
            self.assertEqual(self.run_main(["--root", raw])[0], 0)
            path.write_text("`/tmp/x`\n", encoding="utf-8")
            code, out, err = self.run_main(["--root", raw])
        self.assertEqual(code, 1)
        self.assertIn(f"{RECORD}:1: /tmp/x", out)
        self.assertIn("1 failure(s)", err)


if __name__ == "__main__":
    unittest.main()
