#!/usr/bin/env python3
"""Tests for tools/lib_release_tags.py and tools/release-tags.py.

The grammar, the arithmetic and the reading of `tools/root-release.txt` are pure functions,
checked on strings and lists; what a deploy publishes also asks git for a tag's commit and a
`git describe` of the build of `main`, checked on a throwaway git repository in $TMPDIR, through
the command line `tools/release.sh` and `.github/workflows/deploy.yml` read.
"""

from __future__ import annotations

import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import lib_release_tags as tags

TOOLS = Path(__file__).resolve().parent

DATE = "2026-01-01T12:00:00+0000"


class GrammarTests(unittest.TestCase):
    def test_a_release_is_three_numbers_and_nothing_else(self) -> None:
        self.assertEqual(tags.parse_release("v0.29.3"), (0, 29, 3))
        self.assertEqual(tags.parse_release("v10.0.12"), (10, 0, 12))
        for name in ("v0.29.3-rc.1", "v1", "v1.2", "0.29.3", "v0.29.3-dirty", "trailer-2026-10-18"):
            self.assertIsNone(tags.parse_release(name), name)

    def test_a_candidate_is_a_release_number_with_a_counter(self) -> None:
        self.assertEqual(tags.parse_candidate("v0.30.0-rc.1"), ((0, 30, 0), 1))
        self.assertEqual(tags.parse_candidate("v0.30.0-rc.12"), ((0, 30, 0), 12))
        for name in ("v0.30.0", "v0.30.0-rc", "v0.30.0-rc.1-3-gabc1234", "v0.30.0-rc.1-dirty", "v0.30-rc.1"):
            self.assertIsNone(tags.parse_candidate(name), name)


class ArithmeticTests(unittest.TestCase):
    NAMES = ("v0.9.0", "v0.10.0", "v0.10.1", "v0.11.0-rc.1", "v0.11.0-rc.2", "v0.10.2-rc.1")

    def test_the_latest_release_ignores_candidates_and_sorts_numerically(self) -> None:
        self.assertEqual(tags.latest_release(self.NAMES), (0, 10, 1))
        self.assertIsNone(tags.latest_release(["v0.11.0-rc.1"]))

    def test_the_next_release_bumps_the_latest_release_never_a_candidate(self) -> None:
        self.assertEqual(tags.next_release(self.NAMES, "patch"), (0, 10, 2))
        self.assertEqual(tags.next_release(self.NAMES, "minor"), (0, 11, 0))
        self.assertEqual(tags.next_release(self.NAMES, "major"), (1, 0, 0))
        self.assertEqual(tags.next_release([], "minor"), (0, 1, 0))

    def test_a_part_that_is_not_one_refuses(self) -> None:
        with self.assertRaises(tags.TagError):
            tags.bump((0, 1, 0), "micro")


class RootReleaseFileTests(unittest.TestCase):
    def test_the_one_line_that_is_no_comment_is_the_release(self) -> None:
        self.assertEqual(tags.read_root_release("# the root\n\n  v0.29.2  \n# after\n"), "v0.29.2")

    def test_a_file_naming_no_release_or_several_refuses(self) -> None:
        for text in ("", "# only a comment\n", "v0.29.2\nv0.29.3\n"):
            with self.assertRaises(tags.TagError, msg=repr(text)):
                tags.read_root_release(text)

    def test_a_candidate_or_any_other_name_refuses(self) -> None:
        for text in ("v0.30.0-rc.11\n", "main\n", "0.29.2\n"):
            with self.assertRaises(tags.TagError, msg=repr(text)):
                tags.read_root_release(text)


class CommandLineTests(unittest.TestCase):
    """The command line on a real history, where the tags' commits and the describe are git's."""

    def setUp(self) -> None:
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.repo = Path(self.temp.name)
        self.env = dict(
            os.environ,
            GIT_AUTHOR_DATE=DATE,
            GIT_COMMITTER_DATE=DATE,
            GIT_AUTHOR_NAME="t",
            GIT_AUTHOR_EMAIL="t@example.com",
            GIT_COMMITTER_NAME="t",
            GIT_COMMITTER_EMAIL="t@example.com",
        )
        self.git("init", "-q", "-b", "main")

    def git(self, *args: str) -> str:
        result = subprocess.run(["git", *args], cwd=self.repo, env=self.env, capture_output=True, text=True)
        if result.returncode != 0:
            raise AssertionError(f"git {' '.join(args)}: {result.stderr}")
        return result.stdout

    def commit(self, name: str) -> None:
        (self.repo / "f.txt").write_text(f"{name}\n")
        self.git("add", "-A")
        self.git("commit", "-q", "-m", name)

    def commit_and_tag(self, name: str) -> None:
        self.commit(name)
        self.git("tag", "-a", name, "-m", name)

    def pin(self, text: str) -> None:
        (self.repo / "tools").mkdir(exist_ok=True)
        (self.repo / tags.ROOT_RELEASE_FILE).write_text(text)

    def pin_old(self, text: str) -> None:
        (self.repo / "tools").mkdir(exist_ok=True)
        (self.repo / tags.OLD_GAME_FILE).write_text(text)

    def cli(self, *args: str) -> subprocess.CompletedProcess[str]:
        return subprocess.run(
            [sys.executable, str(TOOLS / "release-tags.py"), "-C", str(self.repo), *args],
            capture_output=True,
            text=True,
        )

    def test_latest_and_next_read_release_tags_only(self) -> None:
        for name in ("v0.29.3", "v0.30.0-rc.1"):
            self.commit_and_tag(name)
        self.assertEqual(self.cli("latest").stdout, "v0.29.3\n")
        self.assertEqual(self.cli("next", "patch").stdout, "v0.29.4\n")
        self.assertEqual(self.cli("next", "minor").stdout, "v0.30.0\n")

    def test_the_root_is_the_pinned_release_not_the_newest_one(self) -> None:
        for name in ("v0.29.2", "v0.29.3"):
            self.commit_and_tag(name)
        self.pin("# the root\nv0.29.2\n")
        self.assertEqual(self.cli("root").stdout, "v0.29.2\n")

    def test_site_names_the_pinned_release_its_commit_and_main_past_the_newest_release(self) -> None:
        self.commit_and_tag("v0.29.2")
        pinned = self.git("rev-parse", "HEAD").strip()
        self.commit_and_tag("v0.29.3")
        self.commit_and_tag("v0.30.0-rc.1")
        self.commit("on main")
        self.pin("v0.29.2\n")
        self.git("tag", "-a", "last-godot", "-m", "last-godot")
        last = self.git("rev-parse", "HEAD").strip()
        self.pin_old("# the old game\nlast-godot\n")
        self.git("add", "-A")
        self.git("commit", "-q", "-m", "pin the root")
        head = self.git("rev-parse", "--short=7", "HEAD").strip()
        answered = self.cli("site")
        self.assertEqual(
            answered.stdout,
            f"release=v0.29.2\nrelease_commit={pinned}\nbefore=\nbefore_commit=\nold=last-godot\nold_commit={last}\n"
            f"main=v0.29.3-3-g{head}\nroot_moved=true\n",
            "main is named past the newest release, never past a candidate; the file is new, so the root moved",
        )

    def test_site_says_the_root_did_not_move_when_the_parent_named_the_same_release(self) -> None:
        self.commit_and_tag("v0.29.2")
        self.commit_and_tag("v0.29.3")
        self.pin_old("v0.29.2\n")
        self.pin("v0.29.2\n")
        self.git("add", "-A")
        self.git("commit", "-q", "-m", "pin the root")
        self.commit("a later push to main")
        self.assertTrue(self.cli("site").stdout.endswith("root_moved=false\n"))
        self.pin("# moved\nv0.29.3\n")
        self.git("add", "-A")
        self.git("commit", "-q", "-m", "move the root")
        self.assertTrue(self.cli("site").stdout.endswith("root_moved=true\n"))

    def test_site_reads_the_move_against_the_last_published_commit_not_the_first_parent(self) -> None:
        # A pins v0.29.2 and is published; P moves the root to v0.29.3 but its deploy fails, is
        # skipped or is replaced by the next push's run; C is the next push to main.
        self.commit_and_tag("v0.29.2")
        self.commit_and_tag("v0.29.3")
        self.pin_old("v0.29.2\n")
        self.pin("v0.29.2\n")
        self.git("add", "-A")
        self.git("commit", "-q", "-m", "pin the root")
        published = self.git("rev-parse", "HEAD").strip()
        self.pin("v0.29.3\n")
        self.git("add", "-A")
        self.git("commit", "-q", "-m", "move the root, never published")
        self.commit("the next push to main")
        self.assertTrue(
            self.cli("site").stdout.endswith("root_moved=false\n"),
            "the first parent names the same release as C, so without --since the move is lost",
        )
        self.assertTrue(self.cli("site", "--since", published).stdout.endswith("root_moved=true\n"))
        self.assertTrue(self.cli("site", "--since", "HEAD").stdout.endswith("root_moved=false\n"))

    def test_site_says_the_root_moved_when_the_last_published_commit_is_unknown(self) -> None:
        self.commit_and_tag("v0.29.2")
        self.pin_old("v0.29.2\n")
        self.pin("v0.29.2\n")
        answered = self.cli("site", "--since", "no-such-commit")
        self.assertEqual(answered.returncode, 0)
        self.assertTrue(answered.stdout.endswith("root_moved=true\n"), "nothing published is known, so publish")

    def test_site_names_main_by_its_tag_when_main_is_a_release(self) -> None:
        self.commit_and_tag("v0.29.2")
        self.commit_and_tag("v0.29.3")
        self.pin_old("v0.29.2\n")
        self.pin("v0.29.2\n")
        self.assertIn("main=v0.29.3\n", self.cli("site").stdout)

    def test_root_and_site_refuse_a_pin_whose_tag_does_not_exist_or_a_missing_file(self) -> None:
        self.commit_and_tag("v0.29.2")
        for question in ("root", "site"):
            refused = self.cli(question)
            self.assertEqual((refused.returncode, refused.stdout), (1, ""), f"{question} with no file")
        self.pin("v0.29.9\n")
        for question in ("root", "site"):
            refused = self.cli(question)
            self.assertEqual((refused.returncode, refused.stdout), (1, ""), f"{question} on a missing tag")

    def answers(self) -> dict[str, str]:
        answered = self.cli("site")
        self.assertEqual(answered.returncode, 0, answered.stderr)
        return dict(line.split("=", 1) for line in answered.stdout.splitlines())

    def move_root(self, name: str) -> None:
        self.pin(f"# the root\n{name}\n")
        self.git("add", "-A")
        self.git("commit", "-q", "-m", f"the root serves {name}")

    def test_the_old_game_is_any_tag_that_exists_and_without_one_the_site_goes_on_without_it(self) -> None:
        self.commit_and_tag("v0.29.2")
        self.git("tag", "last-godot")
        self.pin("v0.29.2\n")
        for text in ("last-godot\n", "v0.29.2\n"):
            self.pin_old(text)
            self.assertEqual(self.cli("old").stdout, text)
            self.assertEqual(self.answers()["old"], text.strip())
        bad = ("", "last-godot\nv0.29.2\n", "no-such-tag\n", "../elsewhere\n", None)
        for line in bad:
            if line is None:
                (self.repo / tags.OLD_GAME_FILE).unlink()
            else:
                self.pin_old(line)
            with self.subTest(line=line):
                refused = self.cli("old")
                self.assertEqual((refused.returncode, refused.stdout), (1, ""))
                answered = self.answers()
                self.assertEqual((answered["old"], answered["old_commit"]), ("", ""))
                self.assertEqual(answered["release"], "v0.29.2", "the root is not held")
                self.assertIn("warning: /old/ is left out", self.cli("site").stderr)

    def test_the_release_before_is_the_last_other_one_the_file_named(self) -> None:
        self.commit_and_tag("v0.29.2")
        first = self.git("rev-parse", "HEAD").strip()
        self.commit_and_tag("v0.30.0")
        second = self.git("rev-parse", "HEAD").strip()
        self.commit_and_tag("v0.31.0")
        self.pin_old("v0.29.2\n")
        self.move_root("v0.29.2")
        self.assertEqual(self.answers()["before"], "", "the file never named another")
        self.move_root("v0.30.0")
        self.commit("a later push")
        answered = self.answers()
        self.assertEqual((answered["before"], answered["before_commit"]), ("v0.29.2", first))
        self.move_root("v0.31.0")
        self.assertEqual(self.answers()["before"], "v0.30.0")
        self.move_root("v0.30.0")
        self.assertEqual(self.answers()["before"], "v0.31.0", "after going back, the way forward again")
        self.pin("# said another way\nv0.30.0\n")
        self.git("add", "-A")
        self.git("commit", "-q", "-m", "a comment of the file")
        self.assertEqual(self.answers()["before"], "v0.31.0", "a change that names the same release is none")
        self.git("tag", "-d", "v0.31.0")
        answered = self.answers()
        self.assertEqual((answered["before"], answered["before_commit"]), ("v0.29.2", first))
        self.assertNotEqual(first, second)

    def test_the_repositorys_own_two_files_each_name_one_tag(self) -> None:
        root = TOOLS.parent
        tags.read_root_release((root / tags.ROOT_RELEASE_FILE).read_text(encoding="utf-8"))
        tags.read_old_game((root / tags.OLD_GAME_FILE).read_text(encoding="utf-8"))

    def test_the_root_goes_back_to_an_earlier_release_and_forward_again_by_its_one_line(self) -> None:
        self.commit_and_tag("v0.29.2")
        earlier = self.git("rev-parse", "HEAD").strip()
        self.commit_and_tag("v0.30.0")
        later = self.git("rev-parse", "HEAD").strip()
        self.pin_old("v0.29.2\n")
        answers = []
        for line in ("v0.30.0", "v0.29.2", "v0.30.0"):
            self.pin(f"# the root\n{line}\n")
            self.git("add", "-A")
            self.git("commit", "-q", "-m", f"the root serves {line}")
            answered = dict(one.split("=", 1) for one in self.cli("site").stdout.split())
            answers.append((answered["release"], answered["release_commit"], answered["root_moved"]))
        self.assertEqual(
            answers, [("v0.30.0", later, "true"), ("v0.29.2", earlier, "true"), ("v0.30.0", later, "true")]
        )

    def test_site_refuses_a_main_that_is_no_commit(self) -> None:
        self.commit_and_tag("v0.29.2")
        self.pin_old("v0.29.2\n")
        self.pin("v0.29.2\n")
        refused = self.cli("site", "--main", "no-such-commit")
        self.assertEqual((refused.returncode, refused.stdout), (1, ""))


if __name__ == "__main__":
    unittest.main()
