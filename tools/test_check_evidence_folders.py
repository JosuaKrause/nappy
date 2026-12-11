#!/usr/bin/env python3
"""Unit tests for `tools/check_evidence_folders.py`, each against a small git repository in a temp folder."""

from __future__ import annotations

import contextlib
import io
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import check_evidence_folders

NEW = "docs/evidence/fresh-pictures-2026-12-01"
OLD = "docs/evidence/old-pictures-2026-09-12"


def git(root: Path, *args: str) -> None:
    subprocess.run(["git", "-C", str(root), *args], check=True, capture_output=True)


def hits(files: dict[str, str], only: list[str] | None = None, sparse: bool = False, commit: bool = True) -> list[str]:
    """The check's findings on a repository holding `files` (path -> text).

    `sparse` leaves docs/evidence/ off the disk the way an agent's worktree and CI's gates job do,
    with every file still in the index; `commit` False leaves the files untracked.
    """
    with tempfile.TemporaryDirectory() as raw:
        root = Path(raw)
        git(root, "init", "-q")
        git(root, "config", "user.email", "t@example.com")
        git(root, "config", "user.name", "t")
        for rel, text in files.items():
            path = root / rel
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(text, encoding="utf-8")
        if commit:
            git(root, "add", "-A")
            git(root, "commit", "-q", "-m", "x")
        if sparse:
            git(root, "sparse-checkout", "set", "--no-cone", "/*", "!/docs/evidence/")
            assert not (root / "docs/evidence").exists()
        return check_evidence_folders.check(root, only)


class CheckEvidenceFoldersTests(unittest.TestCase):
    def test_a_new_folder_with_a_readme_or_a_manifest_passes(self) -> None:
        for name in ("README.md", "GENERATION.md", "manifest.json", "MANIFEST.txt"):
            with self.subTest(name=name):
                self.assertEqual(hits({f"{NEW}/{name}": "x\n", f"{NEW}/a.png": "p"}), [])

    def test_a_new_folder_with_none_fails(self) -> None:
        found = hits({f"{NEW}/a.png": "p", f"{NEW}/notes.md": "n"})
        self.assertEqual(
            found,
            [f"{NEW}: no README.md, GENERATION.md or manifest at the top of a folder dated 2026-12-01"],
        )

    def test_a_readme_below_the_top_is_not_the_folders(self) -> None:
        self.assertEqual(len(hits({f"{NEW}/sub/README.md": "x\n", f"{NEW}/a.png": "p"})), 1)

    def test_the_day_the_rule_landed_is_judged_and_the_day_before_is_not(self) -> None:
        day = "docs/evidence/pictures-" + check_evidence_folders.RULE_DATE
        self.assertEqual(len(hits({f"{day}/a.png": "p"})), 1)
        self.assertEqual(hits({f"{OLD}/a.png": "p"}), [])

    def test_a_folder_with_no_date_is_not_judged(self) -> None:
        self.assertEqual(hits({"docs/evidence/merry-elk/a.png": "p"}), [])

    def test_archive_and_loose_files_are_not_folders_of_this_kind(self) -> None:
        files = {
            "docs/evidence/archive/session-captures/2026-12-01/a.png": "p",
            "docs/evidence/loose-2026-12-01.png": "p",
        }
        self.assertEqual(hits(files), [])

    def test_a_footprint_count_that_is_the_folders_passes(self) -> None:
        for line in (
            "Footprint: 3 files, about 2 KB.",
            "Footprint: three files.",
            "- Footprint: two files and this README, about 1 MB.",
        ):
            with self.subTest(line=line):
                files = {f"{NEW}/README.md": "# t\n" + line + "\n", f"{NEW}/a.png": "p", f"{NEW}/b.png": "p"}
                self.assertEqual(hits(files), [])

    def test_a_footprint_count_that_is_not_the_folders_fails(self) -> None:
        files = {f"{NEW}/README.md": "# t\nFootprint: 7 files.\n", f"{NEW}/a.png": "p", f"{NEW}/b.png": "p"}
        self.assertEqual(
            hits(files),
            [f"{NEW}/README.md:2: the footprint says 7 files, the folder holds 3 (2 without its README)"],
        )

    def test_a_number_word_is_read(self) -> None:
        files = {f"{NEW}/README.md": "Footprint: twelve files.\n", f"{NEW}/a.png": "p"}
        self.assertEqual(len(hits(files)), 1)

    def test_an_estimate_and_a_count_of_a_part_are_not_read(self) -> None:
        text = "Footprint: about 300 files.\nOf its 40 files, 12 are kept.\nFootprint: roughly 40 files.\n"
        self.assertEqual(hits({f"{NEW}/README.md": text, f"{NEW}/a.png": "p"}), [])

    def test_a_line_without_footprint_is_not_read(self) -> None:
        files = {f"{NEW}/README.md": "There are 40 files here.\n", f"{NEW}/a.png": "p"}
        self.assertEqual(hits(files), [])

    def test_a_checkout_that_lacks_the_folder_is_read_from_the_index(self) -> None:
        files = {
            f"{NEW}/README.md": "Footprint: 9 files.\n",
            f"{NEW}/a.png": "p",
            "docs/evidence/bare-2026-12-02/a.png": "p",
        }
        found = hits(files, sparse=True)
        self.assertEqual(
            found,
            [
                "docs/evidence/bare-2026-12-02: no README.md, GENERATION.md or manifest at the top of a folder"
                " dated 2026-12-02",
                f"{NEW}/README.md:1: the footprint says 9 files, the folder holds 2 (1 without its README)",
            ],
        )

    def test_an_untracked_folder_counts_and_an_ignored_one_does_not(self) -> None:
        files = {
            f"{NEW}/a.png": "p",
            "docs/evidence/gone-2026-12-02/a.png": "p",
            ".gitignore": "docs/evidence/gone-*\n",
        }
        self.assertEqual(len(hits(files, commit=False)), 1)

    def test_only_the_named_folders_are_read(self) -> None:
        files = {f"{NEW}/a.png": "p", "docs/evidence/other-2026-12-02/a.png": "p"}
        self.assertEqual(len(hits(files)), 2)
        self.assertEqual(len(hits(files, only=["other-2026-12-02"])), 1)
        self.assertEqual(hits(files, only=["old-pictures-2026-09-12"]), [])

    def test_a_folder_name_is_read_off_a_path(self) -> None:
        for arg in ("fresh-2026-12-01", "docs/evidence/fresh-2026-12-01/", "docs/evidence/fresh-2026-12-01/a.png"):
            self.assertEqual(check_evidence_folders.folder_name(arg), "fresh-2026-12-01")


class CommandLineTests(unittest.TestCase):
    def run_main(self, argv: list[str]) -> tuple[int, str]:
        out = io.StringIO()
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(out):
            try:
                code = check_evidence_folders.main(argv)
            except SystemExit as stop:
                code = int(stop.code or 0)
        return code, out.getvalue()

    def test_help_prints_the_usage_and_exits_zero(self) -> None:
        for flag in ("--help", "-h"):
            code, text = self.run_main([flag])
            self.assertEqual(code, 0)
            self.assertIn("usage: tools/check_evidence_folders.py", text)

    def test_an_unknown_flag_is_refused_before_any_work(self) -> None:
        code, text = self.run_main(["--nope"])
        self.assertEqual(code, 2)
        self.assertIn("usage: tools/check_evidence_folders.py", text)


if __name__ == "__main__":
    unittest.main()
