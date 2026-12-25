#!/usr/bin/env python3
"""Unit tests for `tools/check_evidence_folders.py`, each against a small git repository in a temp folder."""

from __future__ import annotations

import contextlib
import gzip
import io
import json
import os
import subprocess
import sys
import tempfile
import unittest
from collections.abc import Iterator
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parent))

import check_evidence_folders

NEW = "docs/evidence/fresh-pictures-2026-12-01"
OLD = "docs/evidence/old-pictures-2026-09-12"
SWEPT = "docs/evidence/swept-pictures-2026-12-12"
RECENT = "docs/evidence/recent-pictures-2026-12-12"
COMMIT = "0123456789abcdef0123456789abcdef01234567"


def git(root: Path, *args: str) -> None:
    subprocess.run(["git", "-C", str(root), *args], check=True, capture_output=True)


@contextlib.contextmanager
def tiny_cap() -> Iterator[None]:
    """A file cap of ten bytes, so that a file over it is small, and no commit rule, whose README is not."""
    with (
        mock.patch.object(check_evidence_folders, "MAX_FILE_BYTES", 10),
        mock.patch.object(check_evidence_folders, "COMMIT_RULE_DATE", "9999-12-31"),
    ):
        yield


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


class CommitTests(unittest.TestCase):
    """The README of a folder dated 2026-12-12 or later names the commit its evidence came from, in full."""

    def test_a_readme_naming_a_full_commit_passes(self) -> None:
        for text in (
            f"Taken on commit {COMMIT}.\n",
            f"Taken on `{COMMIT}` (`refs/pull/2143/head`), the head of pull request 2143.\n",
            f"Branch x, commit:{COMMIT}\n",
        ):
            with self.subTest(text=text):
                self.assertEqual(hits({f"{RECENT}/README.md": text, f"{RECENT}/a.png": "p"}), [])

    def test_a_readme_naming_no_commit_fails_and_says_what_it_lacks(self) -> None:
        found = hits({f"{RECENT}/README.md": "Taken on main.\n", f"{RECENT}/a.png": "p"})
        self.assertEqual(len(found), 1)
        self.assertTrue(found[0].startswith(f"{RECENT}/README.md: names no commit in full (40 hex digits)"), found[0])

    def test_a_short_hash_is_not_read_so_it_neither_fails_nor_counts(self) -> None:
        with_full = f"Taken on {COMMIT}; the fix is 6ab6838 and a1b2c3d4e5f6.\n"
        self.assertEqual(hits({f"{RECENT}/README.md": with_full, f"{RECENT}/a.png": "p"}), [])
        found = hits({f"{RECENT}/README.md": "Taken on 6ab6838.\n", f"{RECENT}/a.png": "p"})
        self.assertEqual(len(found), 1)
        self.assertIn("names no commit in full", found[0])

    def test_a_forty_one_digit_run_is_not_a_full_commit(self) -> None:
        found = hits({f"{RECENT}/README.md": f"Taken on {COMMIT}8.\n", f"{RECENT}/a.png": "p"})
        self.assertEqual(len(found), 1)
        self.assertIn("names no commit in full", found[0])

    def test_an_uppercase_commit_counts(self) -> None:
        self.assertEqual(hits({f"{RECENT}/README.md": f"Taken on {COMMIT.upper()}.\n", f"{RECENT}/a.png": "p"}), [])

    def test_hex_text_that_is_not_a_commit_is_left_alone(self) -> None:
        text = (
            f"Commit {COMMIT}.\n"
            "Godot 4.7.2 (ed1daf0bf), receipt key 3ea03ee7c647, sha-256 ea0a6f8cacb48194, colour #ff00aa80, 1e10000.\n"
            "Digest sha256 " + "ab12" * 16 + ".\n"
        )
        self.assertEqual(hits({f"{RECENT}/README.md": text, f"{RECENT}/a.png": "p"}), [])

    def test_a_folder_dated_before_the_rule_is_not_read(self) -> None:
        older = "docs/evidence/recent-pictures-2026-12-11"
        self.assertEqual(hits({f"{older}/README.md": "Taken on 6ab6838.\n", f"{older}/a.png": "p"}), [])

    def test_a_folder_with_no_readme_fails_once(self) -> None:
        found = hits({f"{RECENT}/a.png": "p"})
        self.assertEqual(len(found), 1)
        self.assertIn("no README.md, GENERATION.md or manifest", found[0])

    def test_a_generation_file_or_a_manifest_may_hold_the_commit(self) -> None:
        for name in ("GENERATION.md", "manifest.md", "manifest.txt", "manifest.json"):
            with self.subTest(name=name):
                files = {f"{RECENT}/{name}": f'{{"commit": "{COMMIT}"}}\n', f"{RECENT}/a.png": "p"}
                self.assertEqual(hits(files), [])

    def test_a_commit_in_another_file_or_below_the_top_is_not_the_readmes(self) -> None:
        files = {
            f"{RECENT}/README.md": "Taken on main.\n",
            f"{RECENT}/notes.md": f"{COMMIT}\n",
            f"{RECENT}/sub/README.md": f"{COMMIT}\n",
        }
        self.assertEqual(len(hits(files)), 1)

    def test_a_checkout_that_lacks_the_folder_is_read_from_the_index(self) -> None:
        good = {f"{RECENT}/README.md": f"Taken on {COMMIT}.\n", f"{RECENT}/a.png": "p"}
        self.assertEqual(hits(good, sparse=True), [])
        bad = {f"{RECENT}/README.md": "Taken on 6ab6838.\n", f"{RECENT}/a.png": "p"}
        self.assertEqual(len(hits(bad, sparse=True)), 1)

    def test_only_the_named_folders_are_read(self) -> None:
        files = {f"{RECENT}/README.md": "x\n", "docs/evidence/other-2026-12-13/README.md": "y\n"}
        self.assertEqual(len(hits(files, only=["other-2026-12-13"])), 1)


class SizeCapTests(unittest.TestCase):
    """The per-file cap, against a cap of ten bytes so that a file over it is small."""

    def sized(self, files: dict[str, bytes], only: list[str] | None = None, sparse: bool = False) -> list[str]:
        with tempfile.TemporaryDirectory() as raw, tiny_cap():
            root = Path(raw)
            git(root, "init", "-q")
            git(root, "config", "user.email", "t@example.com")
            git(root, "config", "user.name", "t")
            for rel, data in files.items():
                path = root / rel
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_bytes(data)
            git(root, "add", "-A")
            git(root, "commit", "-q", "-m", "x")
            if sparse:
                git(root, "sparse-checkout", "set", "--no-cone", "/*", "!/docs/evidence/")
                assert not (root / "docs/evidence").exists()
            return check_evidence_folders.check(root, only)

    def test_a_file_at_the_cap_passes_and_one_byte_over_fails(self) -> None:
        self.assertEqual(self.sized({f"{SWEPT}/README.md": b"r", f"{SWEPT}/a.png": b"0123456789"}), [])
        found = self.sized({f"{SWEPT}/README.md": b"r", f"{SWEPT}/a.png": b"0123456789a"})
        self.assertEqual(len(found), 1)
        self.assertTrue(found[0].startswith(f"{SWEPT}/a.png: 11 bytes as stored, over the 10-byte cap"), found[0])

    def test_a_gz_counts_at_its_compressed_size(self) -> None:
        text = b"a line of a log\n" * 4000
        packed = gzip.compress(text)
        self.assertGreater(len(text), 10)
        readme = {f"{SWEPT}/README.md": b"r"}
        self.assertEqual(self.sized(readme | {f"{SWEPT}/run.log.gz": packed[:10]}), [])
        self.assertEqual(len(self.sized(readme | {f"{SWEPT}/run.log.gz": packed})), 1)

    def test_a_folder_has_no_cap_of_its_own(self) -> None:
        files = {f"{SWEPT}/README.md": b"r"} | {f"{SWEPT}/f{n}.png": b"0123456789" for n in range(20)}
        self.assertEqual(self.sized(files), [])

    def test_a_folder_dated_on_or_after_the_rule_date_is_swept_and_older_evidence_is_not(self) -> None:
        big = b"x" * 11
        swept = {
            f"{SWEPT}/README.md": b"r",
            f"{SWEPT}/deep/er/e.png": big,
            "docs/evidence/merry-elk-2026-12-20/b.png": big,
            "docs/evidence/merry-elk-2026-12-20/README.md": b"r",
        }
        older = {
            f"{OLD}/a.png": big,
            "docs/evidence/merry-elk-2026-12-11/README.md": b"r",
            "docs/evidence/merry-elk-2026-12-11/f.png": big,
            "docs/evidence/undated/d.png": big,
            "docs/evidence/archive/rejected-graphics/c.png": big,
            "docs/evidence/loose.jpeg": big,
        }
        found = self.sized(swept | older)
        self.assertEqual(
            [line.split(":")[0] for line in found],
            ["docs/evidence/merry-elk-2026-12-20/b.png", f"{SWEPT}/deep/er/e.png"],
        )

    def test_a_file_the_checkout_lacks_is_sized_from_the_index(self) -> None:
        found = self.sized({f"{SWEPT}/README.md": b"r", f"{SWEPT}/a.png": b"x" * 11}, sparse=True)
        self.assertEqual(len(found), 1)

    def test_only_the_named_folders_are_sized(self) -> None:
        big = b"x" * 11
        files = {
            f"{SWEPT}/README.md": b"r",
            f"{SWEPT}/a.png": big,
            "docs/evidence/other-2026-12-13/README.md": b"r",
            "docs/evidence/other-2026-12-13/b.png": big,
            "docs/evidence/loose.png": big,
        }

        def over(only: list[str] | None) -> int:
            return len([line for line in self.sized(files, only=only) if "bytes as stored" in line])

        self.assertEqual(over(["other-2026-12-13"]), 1)
        self.assertEqual(over(["loose.png"]), 0)
        self.assertEqual(over(None), 2)


class BlobslessCloneTests(unittest.TestCase):
    """A clone that does not hold the evidence, CI's `gates` job: only what `--base` names is fetched."""

    def build(self, raw: str) -> tuple[Path, Path]:
        origin = Path(raw) / "origin"
        origin.mkdir()
        git(origin, "init", "-q", "-b", "main")
        git(origin, "config", "user.email", "t@example.com")
        git(origin, "config", "user.name", "t")
        git(origin, "config", "uploadpack.allowFilter", "true")
        (origin / OLD).mkdir(parents=True)
        (origin / OLD / "legacy.png").write_bytes(b"x" * 11)
        (origin / OLD / "untouched.png").write_bytes(b"u" * 11)
        git(origin, "add", "-A")
        git(origin, "commit", "-q", "-m", "base")
        (origin / SWEPT).mkdir(parents=True)
        (origin / SWEPT / "README.md").write_bytes(b"r")
        (origin / SWEPT / "new.png").write_bytes(b"y" * 11)
        (origin / OLD / "legacy.png").write_bytes(b"z" * 12)
        git(origin, "add", "-A")
        git(origin, "commit", "-q", "-m", "pull request")
        clone = Path(raw) / "clone"
        subprocess.run(
            ["git", "clone", "-q", "--filter=blob:none", "--no-checkout", origin.as_uri(), str(clone)],
            check=True,
            capture_output=True,
        )
        git(clone, "sparse-checkout", "set", "--no-cone", "/*", "!/docs/evidence/")
        git(clone, "checkout", "-q", "main")
        return origin, clone

    def holds(self, clone: Path, rel: str) -> bool:
        blob = subprocess.run(
            ["git", "-C", str(clone), "rev-parse", f"HEAD:{rel}"], capture_output=True, text=True, check=True
        ).stdout.strip()
        env = dict(os.environ, GIT_NO_LAZY_FETCH="1")
        done = subprocess.run(["git", "-C", str(clone), "cat-file", "-e", blob], env=env, capture_output=True)
        return done.returncode == 0

    def test_the_evidence_is_not_downloaded_without_a_base_and_only_what_changed_is_with_one(self) -> None:
        with tempfile.TemporaryDirectory() as raw, tiny_cap():
            _, clone = self.build(raw)
            self.assertFalse((clone / "docs/evidence").exists())
            self.assertEqual(check_evidence_folders.check(clone), [])
            self.assertFalse(self.holds(clone, f"{SWEPT}/new.png"))
            found = check_evidence_folders.check(clone, base="HEAD~1")
            self.assertEqual(len(found), 2)
            self.assertTrue(found[0].startswith(f"{OLD}/legacy.png: 12 bytes as stored"), found[0])
            self.assertTrue(found[1].startswith(f"{SWEPT}/new.png: 11 bytes as stored"), found[1])
            self.assertTrue(self.holds(clone, f"{SWEPT}/new.png"))
            self.assertTrue(self.holds(clone, f"{OLD}/legacy.png"))
            self.assertFalse(self.holds(clone, f"{OLD}/untouched.png"))

    def test_a_folder_renamed_into_the_rules_is_judged_in_a_blobless_clone_as_on_main(self) -> None:
        moved = "docs/evidence/legacy-" + check_evidence_folders.FORMAT_RULE_DATE
        with tempfile.TemporaryDirectory() as raw, tiny_cap():
            origin, clone = self.build(raw)
            git(origin, "mv", f"{OLD}/untouched.png", f"{SWEPT}/untouched.png")
            (origin / moved).mkdir()
            git(origin, "mv", f"{OLD}/legacy.png", f"{moved}/legacy.png")
            git(origin, "commit", "-q", "-m", "rename")
            git(clone, "pull", "-q")
            self.assertFalse(self.holds(clone, f"{moved}/legacy.png"))
            found = check_evidence_folders.check(clone, base="HEAD~1")
            sized = [line.split(":")[0] for line in found if "bytes as stored" in line]
            self.assertEqual(sized, [f"{moved}/legacy.png", f"{SWEPT}/untouched.png"])
            main = [line.split(":")[0] for line in check_evidence_folders.check(origin) if "bytes as stored" in line]
            self.assertEqual([path for path in main if not path.endswith("/new.png")], sized)

    def test_a_move_or_a_mode_change_of_an_old_oversized_file_writes_no_blob_and_passes(self) -> None:
        with tempfile.TemporaryDirectory() as raw, tiny_cap():
            self.build(raw)
            # a clone that holds the blobs, where the move and the mode change can be made
            full = Path(raw) / "full"
            subprocess.run(
                ["git", "clone", "-q", str(Path(raw) / "origin"), str(full)], check=True, capture_output=True
            )
            git(full, "config", "user.email", "t@example.com")
            git(full, "config", "user.name", "t")
            git(full, "checkout", "-q", "-b", "move", "HEAD~1")
            (full / "docs/evidence/archive").mkdir(parents=True)
            git(full, "mv", f"{OLD}/legacy.png", "docs/evidence/archive/legacy.png")
            git(full, "commit", "-q", "-m", "move")
            self.assertEqual(check_evidence_folders.check(full, base="HEAD~1"), [])
            (full / "docs/evidence/archive/legacy.png").chmod(0o755)
            git(full, "update-index", "--chmod=+x", "docs/evidence/archive/legacy.png")
            git(full, "commit", "-q", "-m", "mode")
            self.assertEqual(check_evidence_folders.check(full, base="HEAD~2"), [])

    def test_a_copy_of_a_blob_the_base_holds_passes_and_a_rewrite_does_not(self) -> None:
        with tempfile.TemporaryDirectory() as raw, tiny_cap():
            self.build(raw)
            full = Path(raw) / "full"
            subprocess.run(
                ["git", "clone", "-q", str(Path(raw) / "origin"), str(full)], check=True, capture_output=True
            )
            git(full, "config", "user.email", "t@example.com")
            git(full, "config", "user.name", "t")
            git(full, "checkout", "-q", "-b", "copy", "HEAD~1")
            (full / "docs/evidence/archive").mkdir(parents=True)
            (full / "docs/evidence/archive/again.png").write_bytes(b"x" * 11)
            git(full, "add", "-A")
            git(full, "commit", "-q", "-m", "copy")
            self.assertEqual(check_evidence_folders.check(full, base="HEAD~1"), [])
            (full / f"{OLD}/legacy.png").write_bytes(b"w" * 13)
            git(full, "add", "-A")
            git(full, "commit", "-q", "-m", "rewrite")
            found = check_evidence_folders.check(full, base="HEAD~2")
            self.assertEqual(len(found), 1)
            self.assertTrue(found[0].startswith(f"{OLD}/legacy.png: 13 bytes as stored"), found[0])

    def test_a_base_that_does_not_resolve_is_a_failure_not_a_pass(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            _, clone = self.build(raw)
            found = check_evidence_folders.check(clone, base="no-such-ref")
            self.assertEqual(len(found), 1)
            self.assertIn("cannot tell what changed since no-such-ref", found[0])


class GithubSweepTests(unittest.TestCase):
    """The sweep of a push to main: sizes from GitHub's tree, a blob of the clone never fetched."""

    def fake_gh(
        self, directory: Path, entries: list[dict[str, object]], truncated: bool = False, fail: bool = False
    ) -> None:
        answers = {
            "repos/o/r/git/commits/abc": {"tree": {"sha": "T0"}},
            "repos/o/r/git/trees/T0": {"tree": [{"path": "docs", "type": "tree", "sha": "T1"}]},
            "repos/o/r/git/trees/T1": {"tree": [{"path": "evidence", "type": "tree", "sha": "T2"}]},
            "repos/o/r/git/trees/T2?recursive=1": {"tree": entries, "truncated": truncated},
        }
        script = directory / "gh"
        cases = "".join(f"    {path!r}) cat <<'EOF'\n{json.dumps(body)}\nEOF\n;;\n" for path, body in answers.items())
        script.write_text(
            "#!/bin/sh\n" + ("echo boom >&2; exit 1\n" if fail else f'case "$2" in\n{cases}  *) exit 1;;\nesac\n')
        )
        script.chmod(0o755)

    def sweep(self, entries: list[dict[str, object]], **kw: bool) -> list[str]:
        with tempfile.TemporaryDirectory() as raw, tiny_cap():
            root = Path(raw) / "repo"
            (root / SWEPT).mkdir(parents=True)
            git(root, "init", "-q")
            git(root, "config", "user.email", "t@example.com")
            git(root, "config", "user.name", "t")
            (root / SWEPT / "README.md").write_bytes(b"r")
            (root / SWEPT / "a.png").write_bytes(b"x" * 11)
            git(root, "add", "-A")
            git(root, "commit", "-q", "-m", "x")
            git(root, "sparse-checkout", "set", "--no-cone", "/*", "!/docs/evidence/")
            self.assertFalse((root / "docs/evidence").exists())
            bin_dir = Path(raw) / "bin"
            bin_dir.mkdir()
            self.fake_gh(bin_dir, entries, **kw)
            with mock.patch.dict(os.environ, {"PATH": f"{bin_dir}:{os.environ['PATH']}"}):
                return check_evidence_folders.check(root, github="o/r@abc")

    def blob(self, name: str, size: int) -> dict[str, object]:
        return {"path": f"swept-pictures-2026-12-12/{name}", "type": "blob", "size": size}

    def test_a_file_over_the_cap_in_the_tree_fails_and_one_at_it_passes(self) -> None:
        found = self.sweep([self.blob("README.md", 1), self.blob("a.png", 11)])
        self.assertEqual(len(found), 1)
        self.assertTrue(found[0].startswith(f"{SWEPT}/a.png: 11 bytes as stored, over the 10-byte cap"), found[0])
        self.assertEqual(self.sweep([self.blob("README.md", 1), self.blob("a.png", 10)]), [])

    def test_a_file_the_tree_does_not_list_is_a_failure(self) -> None:
        found = self.sweep([self.blob("README.md", 1)])
        self.assertEqual(len(found), 1)
        self.assertIn("a.png: GitHub's tree lists no size for it", found[0])

    def test_a_truncated_tree_is_a_failure_not_a_partial_pass(self) -> None:
        found = self.sweep([self.blob("README.md", 1), self.blob("a.png", 1)], truncated=True)
        self.assertEqual(len(found), 1)
        self.assertIn("cut the tree", found[0])

    def test_gh_failing_is_a_failure_not_a_pass(self) -> None:
        found = self.sweep([], fail=True)
        self.assertEqual(len(found), 1)
        self.assertIn("cannot read the file sizes of abc from GitHub", found[0])

    def test_a_malformed_argument_is_a_failure(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            found = check_evidence_folders.check(Path(raw), github="no-commit")
        self.assertEqual(len(found), 1)
        self.assertIn("--github takes OWNER/NAME@COMMIT", found[0])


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

    def test_the_help_names_the_cap_and_the_base_flag(self) -> None:
        code, text = self.run_main(["--help"])
        self.assertEqual(code, 0)
        self.assertIn("--base", text)
        self.assertIn("1,000,000", text)

    def test_the_help_names_the_github_sweep(self) -> None:
        code, text = self.run_main(["--help"])
        self.assertEqual(code, 0)
        self.assertIn("--github", text)

    def test_a_github_flag_without_its_value_is_refused(self) -> None:
        code, _ = self.run_main(["--github"])
        self.assertEqual(code, 2)

    def test_a_base_flag_without_its_value_is_refused(self) -> None:
        code, _ = self.run_main(["--base"])
        self.assertEqual(code, 2)

    def test_an_unknown_flag_is_refused_before_any_work(self) -> None:
        code, text = self.run_main(["--nope"])
        self.assertEqual(code, 2)
        self.assertIn("usage: tools/check_evidence_folders.py", text)


DATED = "docs/evidence/small-pictures-" + check_evidence_folders.FORMAT_RULE_DATE
DAY_BEFORE = "docs/evidence/small-pictures-2026-12-26"


@contextlib.contextmanager
def small_caps() -> Iterator[None]:
    """A still cap of ten bytes and a clip cap of twenty, so that a picture over one is small."""
    with (
        mock.patch.object(check_evidence_folders, "STILL_MAX_BYTES", 10),
        mock.patch.object(check_evidence_folders, "CLIP_MAX_BYTES", 20),
    ):
        yield


class PictureRuleTests(unittest.TestCase):
    """The formats and the caps by kind of a folder dated FORMAT_RULE_DATE or later."""

    def found(self, readme: str, files: dict[str, str], folder: str = DATED, sparse: bool = False) -> list[str]:
        paper = {f"{folder}/README.md": f"Taken on {COMMIT}.\n\n{readme}\n"}
        return hits(paper | {f"{folder}/{name}": text for name, text in files.items()}, sparse=sparse)

    def test_the_rule_date_is_after_the_day_the_rules_landed(self) -> None:
        self.assertEqual(check_evidence_folders.FORMAT_RULE_DATE, "2026-12-27")

    def test_a_webp_still_and_a_webp_clip_pass(self) -> None:
        self.assertEqual(self.found("Two pictures.", {"a.webp": "p", "walk.clip.webp": "p"}), [])

    def test_each_other_format_fails_unless_named(self) -> None:
        names = ["a.png", "a.gif", "a.jpg", "a.JPEG", "a.mp4", "sub/a.PNG"]
        names += ["a.webm", "a.mov", "a.avif", "a.apng", "a.bmp", "a.tif", "a.TIFF"]
        for name in names:
            with self.subTest(name=name):
                found = self.found("Pictures.", {name: "p"})
                self.assertEqual(len(found), 1, found)
                self.assertTrue(found[0].startswith(f"{DATED}/{name}: a "), found[0])
                self.assertIn("because", found[0])

    def test_a_folder_dated_before_the_rule_is_not_held(self) -> None:
        self.assertEqual(self.found("x", {"a.png": "p", "a.gif": "p", "a.mp4": "p"}, folder=DAY_BEFORE), [])

    def test_a_name_with_its_reason_passes(self) -> None:
        for readme in (
            "`a.png` is a PNG because check.py compares its pixels.",
            "- a.png: kept lossless, because the diff reads its pixels",
            "The picture a.png stays as it is\nbecause the player sent it.",
            f"`{DATED}/a.png` is kept because a tool reads it.",
            "| [a.png](a.png) | PNG because a byte-for-byte comparison |",
            "- `*.png` are PNG, because the runner compares each byte for byte.",
        ):
            with self.subTest(readme=readme):
                self.assertEqual(self.found(readme, {"a.png": "p"}), [])

    def test_a_name_with_a_space_is_given_its_reason_in_backticks(self) -> None:
        for name, readme in (
            ("the door.png", "`the door.png` stays because a tool reads it."),
            ("sub dir/the door.png", "`sub dir/the door.png` stays because a tool reads it."),
            ("the door.png", f"- `{DATED}/the door.png`: kept, because the diff reads its pixels"),
            ("the door.png", "`a.webp` is small; `the door.png` stays because a tool reads it."),
        ):
            with self.subTest(readme=readme):
                self.assertEqual(self.found(readme, {name: "p"}), [])
        self.assertEqual(len(self.found("`the window.png` stays because it does.", {"the door.png": "p"})), 1)

    def test_a_name_in_a_folder_below_is_read_by_path_name_or_pattern(self) -> None:
        for readme in (
            "frames/a.png is compared, so it stays because it is an input.",
            "a.png stays because it is an input.",
            "`frames/*.png` stay because they are inputs.",
        ):
            with self.subTest(readme=readme):
                self.assertEqual(self.found(readme, {"frames/a.png": "p"}), [])

    def test_a_name_without_a_reason_or_a_reason_elsewhere_fails(self) -> None:
        for readme in (
            "The files are a.png.",
            "- a.png\n- b.webp, small because cropped",
            "| a.png | the first frame |\n| b.webp | because |",
            "a.png is here.\n\nIt is lossless because a tool reads it.",
            "data.png is kept because a tool reads it.",
            "`*.gif` are kept because they move.",
            "other/a.png is kept because a tool reads it.",
            "*.png are kept because a tool reads them.",
        ):
            with self.subTest(readme=readme):
                self.assertEqual(len(self.found(readme, {"a.png": "p"})), 1, readme)

    def test_a_manifest_may_give_the_reason_and_another_file_may_not(self) -> None:
        reason = "a.png stays because a tool reads it\n"
        files = {f"{DATED}/manifest.txt": f"{COMMIT}\n{reason}", f"{DATED}/a.png": "p"}
        self.assertEqual(hits(files), [])
        files = {f"{DATED}/README.md": f"{COMMIT}\n", f"{DATED}/notes.md": reason, f"{DATED}/a.png": "p"}
        self.assertEqual(len(hits(files)), 1)

    def test_a_checkout_that_lacks_the_folder_reads_the_reason_from_the_index(self) -> None:
        self.assertEqual(self.found("a.png stays because a tool reads it.", {"a.png": "p"}, sparse=True), [])
        self.assertEqual(len(self.found("a.png.", {"a.png": "p"}, sparse=True)), 1)

    def test_each_kind_has_its_cap(self) -> None:
        reason = "`*.png` `*.gif` `*.mp4` `*.jpg` stay because the test names them."
        with small_caps():
            at_the_cap = {"s.webp": "x" * 10, "s.png": "x" * 10, "c.clip.webp": "x" * 20, "c.gif": "x" * 20}
            self.assertEqual(self.found(reason, at_the_cap), [])
            for name, size, kind in (
                ("s.webp", 11, "a still"),
                ("s.png", 11, "a still"),
                ("s.jpg", 11, "a still"),
                ("c.clip.webp", 21, "a clip"),
                ("c.gif", 21, "a clip"),
                ("c.mp4", 21, "a clip"),
            ):
                with self.subTest(name=name):
                    found = self.found(reason, {name: "x" * size})
                    self.assertEqual(len(found), 1, found)
                    self.assertIn(f"cap of {kind}", found[0])

    def test_the_caps_are_the_rules_numbers(self) -> None:
        self.assertEqual(check_evidence_folders.STILL_MAX_BYTES, 300_000)
        self.assertEqual(check_evidence_folders.CLIP_MAX_BYTES, 1_000_000)

    def test_a_cap_is_not_held_before_the_rule_date_or_on_other_files(self) -> None:
        with small_caps():
            self.assertEqual(self.found("x", {"a.webp": "x" * 30}, folder=DAY_BEFORE), [])
            self.assertEqual(self.found("x", {"run.log": "x" * 30}), [])

    def test_a_file_over_the_cap_of_any_file_is_reported_once(self) -> None:
        big = "x" * (check_evidence_folders.MAX_FILE_BYTES + 1)
        found = self.found("x", {"a.webp": big})
        self.assertEqual(len(found), 1, found)
        self.assertIn("cap of a file under", found[0])


if __name__ == "__main__":
    unittest.main()
