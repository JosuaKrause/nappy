#!/usr/bin/env python3
"""Tests for tools/rollup.py and tools/lib_rollup.py: real git on throwaway repositories, a made-up GitHub.

What the tool promises is about git (which merges it makes, that nothing else is in them), so the
repositories are real and pushes land in a bare one beside them. GitHub is `FakeShell`: it answers the
reads from a table of pull requests, does the writes to that table, and notes each write with the role
it went out as.
"""

from __future__ import annotations

import contextlib
import io
import json
import os
import re
import subprocess
import sys
import tempfile
import textwrap
import unittest
from collections.abc import Callable, Sequence
from functools import partial
from pathlib import Path
from typing import Any
from unittest import mock

import yaml  # type: ignore[import-untyped]

sys.path.insert(0, str(Path(__file__).resolve().parent))

import ci_pr_questions
import inbox
import lib_rollup
import rollup

REVIEWER = "nappy-claude-reviewer[bot]"
CODER = "nappy-claude-coder[bot]"
ROLE = "claude-coder"


def identity(name: str) -> dict[str, str]:
    return {f"GIT_{who}_{what}": f"{name}@x.invalid" for who in ("AUTHOR", "COMMITTER") for what in ("NAME", "EMAIL")}


def git(cwd: Path, *args: str) -> str:
    env = {**os.environ, "GIT_CONFIG_NOSYSTEM": "1", "GIT_CONFIG_GLOBAL": os.devnull, **identity("t")}
    return subprocess.check_output(["git", *args], cwd=cwd, env=env, text=True, stderr=subprocess.PIPE).strip()


def check(status: str, conclusion: str = "", name: str = "test", run: int = 1) -> dict[str, str]:
    """One check of a run of ci.yml as GitHub lists it."""
    link = f"https://github.com/o/r/actions/runs/{run}/job/1"
    return {"workflowName": "ci", "name": name, "status": status, "conclusion": conclusion, "detailsUrl": link}


class FakeShell(rollup.Shell):
    """git for real; the GitHub CLI, the identity wrapper and the repository's other tools made up."""

    def __init__(self, root: Path) -> None:
        super().__init__(root)
        self.pulls: dict[int, dict[str, Any]] = {}
        self.reviews: dict[int, list[dict[str, Any]]] = {}
        self.writes: list[tuple[str, list[str]]] = []
        self.tools: list[tuple[str, list[str]]] = []
        self.failing: dict[tuple[str, int], str] = {}
        # What each check of a pull request reads as the files it changes, in the environment it is run in.
        self.changed: dict[tuple[str, int], list[str]] = {}
        # The checks of each head, and what happens at GitHub in each pause of `land`'s wait, one step a pause.
        self.checks = [check("COMPLETED", "SUCCESS")]
        self.meanwhile: list[Callable[[], object]] = []

    def pause(self, seconds: float) -> None:
        assert self.meanwhile, "`land` waits for something that never happens"
        self.meanwhile.pop(0)()

    def run(self, args: Sequence[str], stdin: str | None = None, env: dict[str, str] | None = None) -> rollup.Done:
        args = list(args)
        if len(args) > 1 and args[1].endswith("agent-identity.py"):
            role, command = args[3], args[5:]
            self.writes.append((role, command))
            if command[0] == "git":
                return super().run(command, stdin, identity(role))
            if command[:3] == ["gh", "pr", "create"]:
                return self.create(command, stdin or "")
            if command[:3] == ["gh", "pr", "close"]:
                self.pulls[int(command[3])].update(state="closed", closed_at="2026-01-03")
                return rollup.Done(0, "")
            if command[:3] == ["gh", "pr", "merge"]:
                self.pulls[int(command[3])].update(state="closed", merged=True)
                return rollup.Done(0, "")
            return self.tool(command)
        if args[:3] == ["gh", "api", "graphql"]:
            return self.look(args[4])
        if args[:2] == ["gh", "api"]:
            return self.read(args[2])
        if args[:3] == ["gh", "pr", "view"]:
            return rollup.Done(0, json.dumps({"statusCheckRollup": self.checks}))
        if args[0] in ("git", "bash"):
            return super().run(args, stdin, env)
        command = args[1:] if args[0] == sys.executable else args
        if "--base" in command and "--pr" in command:
            base, head, number = (command[command.index(word) + 1] for word in ("--base", "--head", "--pr"))
            said = super().run(["git", "diff", "--name-only", f"{base}...{head}"], env=env)
            self.changed[Path(command[0]).name, int(number)] = said.out.split()
        return self.tool(command)

    def look(self, query: str) -> rollup.Done:
        found = {}
        for number in map(int, re.findall(r"p(\d+):pullRequest", query)):
            pull = self.pulls[number]
            last = self.reviews.get(number, [{"state": ""}])[-1]["state"]
            found[f"p{number}"] = {
                "state": "MERGED" if pull["merged"] else pull["state"].upper(),
                "isDraft": pull["draft"],
                "baseRefName": pull["base"]["ref"],
                "headRefOid": pull["head"]["sha"],
                "reviewDecision": last,
                "autoMergeRequest": pull["auto_merge"],
            }
        return rollup.Done(0, json.dumps({"data": {"repository": found}}))

    def tool(self, command: list[str]) -> rollup.Done:
        name = Path(command[0]).name
        self.tools.append((name, command[1:]))
        number = int(command[command.index("--pr") + 1]) if "--pr" in command else 0
        failure = self.failing.get((name, number))
        return rollup.Done(1, f"FAILED: {failure}\n") if failure else rollup.Done(0, f"{name} ran\n")

    def read(self, endpoint: str) -> rollup.Done:
        match = re.fullmatch(r"repos/o/r/pulls/(\d+)(/reviews\?per_page=100&page=1)?", endpoint)
        assert match, endpoint
        number = int(match.group(1))
        return rollup.Done(0, json.dumps(self.reviews.get(number, []) if match.group(2) else self.pulls[number]))

    def create(self, command: list[str], body: str) -> rollup.Done:
        number = max(self.pulls) + 1
        branch = command[command.index("--head") + 1]
        head = git(self.root, "ls-remote", "origin", f"refs/heads/{branch}").split()[0]
        labels = [command[at + 1] for at, word in enumerate(command) if word == "--label"]
        self.add(number, branch, head, title=command[command.index("--title") + 1], body=body, labels=labels)
        git(self.root, "push", "-q", "origin", f"{head}:refs/pull/{number}/head")
        return rollup.Done(0, f"https://github.com/o/r/pull/{number}\n")

    def add(self, number: int, branch: str, head: str, **fields: Any) -> None:
        labels = [{"name": name} for name in fields.pop("labels", [])]
        self.pulls[number] = {
            "title": f"[game] Part {number}",
            "body": f"What {number} does.",
            "state": "open",
            "merged": False,
            "draft": False,
            "base": {"ref": "main"},
            "head": {"ref": branch, "sha": head},
            "user": {"login": CODER},
            "auto_merge": None,
            "labels": labels,
            "merge_commit_sha": None,
            "closed_at": None,
            **fields,
        }

    def review(self, number: int, state: str = "APPROVED", author: str = REVIEWER, commit: str | None = None) -> None:
        self.reviews.setdefault(number, []).append(
            {
                "user": {"login": author},
                "state": state,
                "commit_id": commit or self.pulls[number]["head"]["sha"],
                "html_url": f"https://github.com/o/r/pull/{number}#r{len(self.reviews.get(number, []))}",
            }
        )


class RollupTests(unittest.TestCase):
    def setUp(self) -> None:
        scratch = tempfile.TemporaryDirectory(prefix="rollup-test-")
        self.addCleanup(scratch.cleanup)
        root = Path(scratch.name).resolve()
        self.origin, self.repo = root / "origin.git", root / "clone"
        git(root, "init", "-q", "--bare", "-b", "main", str(self.origin))
        git(root, "init", "-q", "-b", "main", str(self.repo))
        git(self.repo, "remote", "add", "origin", str(self.origin))
        self.main = self.commit({"shared.txt": self.shared(-1, ""), "one.txt": "1\n", "f.txt": "zero\n"})
        git(self.repo, "push", "-q", "origin", "main")
        self.shell = FakeShell(self.repo)
        self.part(11, {"src/a.gd": "a\n", "shared.txt": self.shared(0, "eleven")})
        self.part(12, {"src/b.gd": "b\n", "shared.txt": self.shared(19, "twelve")})

    def shared(self, line: int, text: str) -> str:
        return "".join(f"{text if n == line else n}\n" for n in range(20))

    def commit(self, files: dict[str, str]) -> str:
        self.write(self.repo, files)
        git(self.repo, "add", "-A")
        git(self.repo, "commit", "-q", "-m", "work")
        return git(self.repo, "rev-parse", "HEAD")

    def write(self, root: Path, files: dict[str, str]) -> None:
        for name, text in files.items():
            (root / name).parent.mkdir(parents=True, exist_ok=True)
            (root / name).write_text(text)

    def part(self, number: int, files: dict[str, str], *, approved: bool = True, start: str = "", **fields: Any) -> str:
        """An open pull request with these files on `start`, or on main, approved at its head."""
        git(self.repo, "checkout", "-q", "-b", f"part-{number}", start or self.main)
        head = self.commit(files)
        git(self.repo, "push", "-q", "origin", f"part-{number}", f"{head}:refs/pull/{number}/head")
        git(self.repo, "checkout", "-q", "main")
        self.shell.add(number, f"part-{number}", head, **fields)
        if approved:
            self.shell.review(number)
        return head

    def call(self, *args: str) -> tuple[int, str]:
        said = io.StringIO()
        with contextlib.redirect_stdout(said), contextlib.redirect_stderr(said):
            code = rollup.main(["--repo", "o/r", *args], self.shell)
        return code, said.getvalue()

    def make(self, *args: str) -> tuple[int, str]:
        return self.call("make", "--role", ROLE, *args)

    def finish(self, *args: str) -> tuple[int, str]:
        return self.call("finish", "--role", ROLE, *args)

    def rows(self, number: int) -> list[int]:
        return [row.number for row in lib_rollup.read_rows(self.shell.pulls[number]["body"])]

    def closings(self) -> dict[str, str]:
        """The pull requests closed so far, each with the comment it was closed with."""
        return {command[3]: command[-1] for _role, command in self.shell.writes if command[:3] == ["gh", "pr", "close"]}

    def land(self, number: int) -> None:
        """What GitHub does when a pull request merges: its own merge into main, as one squashed commit."""
        pull = self.shell.pulls[number]
        git(self.repo, "fetch", "-q", "origin", "main")
        self.main = git(self.repo, "rev-parse", "origin/main")
        tree = git(self.repo, "merge-tree", "--write-tree", self.main, pull["head"]["sha"])
        message = ["-m", f"{pull['title']} (#{number})", "-m", pull["body"]]
        squash = git(self.repo, "commit-tree", tree, "-p", self.main, *message)
        git(self.repo, "push", "-q", "origin", f"{squash}:refs/heads/main")
        pull.update(state="closed", merged=True, merge_commit_sha=squash, closed_at="2026-01-02")
        self.shell.writes.clear()

    # ----------------------------------------------------------------------------------------- make ---

    def test_a_rollup_is_main_and_one_merge_for_each_part_and_is_tested_once(self) -> None:
        code, said = self.make("11", "12")
        self.assertEqual(code, 0, said)
        made = self.shell.pulls[13]
        head = made["head"]["sha"]
        parents = [git(self.repo, "rev-parse", f"{head}{way}") for way in ("~2", "~1^2", "^2")]
        heads = [self.shell.pulls[number]["head"]["sha"] for number in (11, 12)]
        self.assertEqual(parents, [self.main, *heads])
        merged = git(self.repo, "show", f"{head}:shared.txt").split("\n")
        self.assertEqual((merged[0], merged[-1]), ("eleven", "twelve"))
        self.assertEqual(made["title"], "[game] Rollup: Part 11; Part 12")
        self.assertEqual(self.rows(13), [11, 12])
        self.assertIn("# [game] Part 11 (#11)\n\nWhat 11 does.", made["body"])
        landing = [name for name, args in self.shell.tools if args == ["13"]]
        self.assertEqual(landing, ["request-ci.sh"])
        self.assertIsNone(made["auto_merge"])
        self.assertEqual({role for role, _command in self.shell.writes}, {ROLE})
        self.assertEqual(git(self.repo, "for-each-ref", "refs/rollup"), "")

    def test_open_only_asks_for_no_tests(self) -> None:
        code, said = self.make("--open-only", "11", "12")
        self.assertEqual(code, 0, said)
        self.assertIn(13, self.shell.pulls)
        self.assertNotIn("request-ci.sh", {name for name, _args in self.shell.tools})

    def test_a_dry_run_and_a_run_with_no_role_write_nothing(self) -> None:
        with mock.patch.dict(os.environ):
            os.environ.pop("NAPPY_AGENT_ROLE", None)
            code, said = self.call("make", "--dry-run", "11", "12")
            self.assertEqual(code, 0, said)
            self.assertIn("would open: [game] Rollup: Part 11; Part 12", said)
            code, said = self.call("make", "11", "12")
            self.assertEqual(code, 1, said)
            self.assertIn("--role", said)
        self.assertEqual(self.shell.writes, [])
        self.assertNotIn("rollup-", git(self.repo, "ls-remote", "origin"))

    def test_who_is_not_ready_stays_out_and_is_named_with_the_reason(self) -> None:
        self.part(21, {"n.txt": "21\n"}, approved=False)
        self.part(22, {"n.txt": "22\n"}, draft=True)
        self.part(23, {"n.txt": "23\n"}, base={"ref": "part-11"})
        self.part(24, {"n.txt": "24\n"}, auto_merge={"merge_method": "squash"})
        self.part(25, {"n.txt": "25\n"}, state="closed")
        self.part(26, {"n.txt": "26\n"}, approved=False)
        self.shell.review(26, commit="0" * 40)
        self.part(27, {"n.txt": "27\n"})
        self.shell.review(27, "CHANGES_REQUESTED", author="JosuaKrause")
        self.part(28, {"n.txt": "28\n"}, approved=False)
        self.shell.review(28, author=CODER)
        self.part(29, {"n.txt": "29\n"})
        self.shell.failing["ci_fable_only.py", 29] = "no label"
        code, said = self.make("21", "22", "23", "24", "25", "26", "27", "28", "29", "11", "12")
        self.assertEqual(code, 0, said)
        for number, reason in {
            21: "no reviewer has approved it",
            22: "it is a draft",
            23: "it goes into part-11 and not into main",
            24: "its own auto-merge is on",
            25: "it is closed",
            26: "it was approved at 000000000",
            27: "JosuaKrause asks for changes",
            28: "no reviewer has approved it",
            29: "tools/ci_fable_only.py: no label",
        }.items():
            self.assertIn(f"left out: #{number}: {reason}", said)
        self.assertEqual(self.rows(30), [11, 12])

    def test_a_conflict_is_left_out_and_says_with_whom(self) -> None:
        self.part(31, {"shared.txt": self.shared(0, "not eleven")})
        self.part(32, {"one.txt": "from the part\n"})
        moved = self.commit({"one.txt": "from main\n"})
        git(self.repo, "push", "-q", "origin", "main")
        code, said = self.make("11", "31", "32", "12")
        self.assertEqual(code, 0, said)
        self.assertIn("left out: #31: it conflicts with #11 in shared.txt", said)
        self.assertIn("left out: #32: it conflicts with main in one.txt", said)
        self.assertIn(f"The branch is main at {moved}", self.shell.pulls[33]["body"])

    def test_fewer_than_two_make_no_rollup(self) -> None:
        self.shell.pulls[12]["draft"] = True
        code, said = self.make("11", "12")
        self.assertEqual(code, 1)
        self.assertIn("land #11 alone", said)
        self.assertNotIn(13, self.shell.pulls)
        self.assertNotIn("rollup-", git(self.repo, "ls-remote", "origin"))

    def test_the_label_a_check_reads_is_on_the_rollup_when_it_is_opened(self) -> None:
        self.shell.pulls[12]["labels"] = [{"name": "fable-only"}, {"name": "documentation"}]
        self.make("11", "12")
        self.assertEqual(self.shell.pulls[13]["labels"], [{"name": "fable-only"}])

    def test_making_it_anew_closes_the_old_one_and_takes_a_part_out(self) -> None:
        self.part(14, {"src/c.gd": "c\n"})
        self.make("11", "12", "14")
        old = self.shell.pulls[15]["head"]["ref"]
        code, said = self.make("--instead-of", "15", "11", "14")
        self.assertEqual(code, 0, said)
        self.assertEqual(self.shell.pulls[15]["state"], "closed")
        self.assertEqual(self.shell.pulls[12]["state"], "open")
        self.assertNotIn(old, git(self.repo, "ls-remote", "origin"))
        self.assertEqual(self.rows(16), [11, 14])
        self.assertIn("made anew without #12", self.closings()["15"])

    def test_a_bisection_along_the_merges_names_the_part_that_breaks_a_suite(self) -> None:
        self.part(14, {"tests/test_new.gd": "a suite this part adds\n", "broken": "by the part itself\n"})
        self.part(15, {"src/d.gd": "d\n"})
        self.make("11", "14", "12", "15")
        head = self.shell.pulls[16]["head"]["sha"]
        git(self.repo, "bisect", "start", "--first-parent", head, self.main)
        said = git(self.repo, "bisect", "run", "sh", "-c", "test ! -e tests/test_new.gd || test ! -e broken")
        self.assertIn("#14: [game] Part 14", said)
        self.assertNotIn("#12: [game] Part 12", said.split("is the first")[-1])

    def test_a_part_is_taken_back_out_of_main_through_its_merge(self) -> None:
        self.make("11", "12")
        head = self.shell.pulls[13]["head"]["sha"]
        self.land(13)
        git(self.repo, "fetch", "-q", "origin", "main")
        git(self.repo, "checkout", "-q", "--detach", "origin/main")
        reverse = f"git diff {head}^1^1 {head}^1 | git apply -R --3way --index"
        subprocess.run(["sh", "-c", reverse], cwd=self.repo, check=True, capture_output=True)
        self.assertEqual((self.repo / "shared.txt").read_text(), self.shared(19, "twelve"))
        self.assertFalse((self.repo / "src/a.gd").exists())
        self.assertTrue((self.repo / "src/b.gd").exists())

    def test_only_an_open_rollup_is_replaced(self) -> None:
        code, said = self.make("--instead-of", "11", "11", "12")
        self.assertEqual(code, 1)
        self.assertIn("#11 is no open rollup", said)
        self.assertEqual(self.shell.writes, [])

    # ------------------------------------------------------------------------- after a rollup landed ---

    def landed(self) -> str:
        """#11 and #12 land as rollup #13, one squashed commit, and main moves on. Gives #13's own head."""
        self.make("11", "12")
        head = self.head_of(13)
        self.land(13)
        self.move_main({"src/b.gd": "b, later on main\n"})
        return head

    def move_main(self, files: dict[str, str]) -> None:
        git(self.repo, "fetch", "-q", "origin", "main")
        git(self.repo, "checkout", "-q", "--detach", "origin/main")
        self.main = self.commit(files)
        git(self.repo, "push", "-q", "origin", "HEAD:refs/heads/main")
        git(self.repo, "checkout", "-q", "main")

    def head_of(self, number: int) -> str:
        return str(self.shell.pulls[number]["head"]["sha"])

    def file(self, commit: str, name: str) -> str:
        return git(self.repo, "show", f"{commit}:{name}") + "\n"

    def test_a_branch_on_one_part_of_a_landed_rollup_or_on_the_whole_of_it_goes_in(self) -> None:
        whole = self.landed()
        self.part(14, {"src/a.gd": "a, then fourteen\n", "src/c.gd": "c\n"}, start=self.head_of(11))
        # What a branch on the whole of it takes back stays taken back.
        self.part(15, {"shared.txt": self.shared(0, "eleven"), "src/d.gd": "d\n"}, start=whole)
        with self.assertRaises(subprocess.CalledProcessError):
            git(self.repo, "merge-tree", "--write-tree", self.main, self.head_of(14))
        code, said = self.make("14", "15")
        self.assertEqual(code, 0, said)
        self.assertEqual(self.rows(16), [14, 15], said)
        made = self.head_of(16)
        self.assertEqual(self.file(made, "src/a.gd"), "a, then fourteen\n")
        self.assertEqual(self.file(made, "src/b.gd"), "b, later on main\n")
        self.assertEqual(self.file(made, "shared.txt"), self.shared(0, "eleven"))
        self.assertEqual((self.file(made, "src/c.gd"), self.file(made, "src/d.gd")), ("c\n", "d\n"))
        message = git(self.repo, "log", "-1", "--format=%B", f"{made}~1")
        self.assertIn(f"Common base: {self.head_of(11)}. main holds the rollup #13 (head {whole})", message)
        self.assertEqual(git(self.repo, "for-each-ref", "refs/rollup", "refs/replace"), "")
        code, said = self.call("check", "16")
        self.assertEqual(code, 0, said)
        self.assertIn("main holds the rollup #13", said)
        self.assertIn("to be read as they are merged: none", said)

    def test_a_real_conflict_stays_one_after_a_landed_rollup(self) -> None:
        self.landed()
        self.part(14, {"src/a.gd": "fourteen's\n"}, start=self.head_of(11))
        self.part(15, {"src/d.gd": "d\n"})
        self.part(16, {"src/e.gd": "e\n"})
        self.move_main({"src/a.gd": "main's\n"})
        code, said = self.make("14", "15", "16")
        self.assertEqual(code, 0, said)
        self.assertIn("left out: #14: it conflicts with main in src/a.gd", said)

    def test_a_branch_on_parts_of_two_rollups_one_built_on_the_other_goes_in(self) -> None:
        self.landed()
        self.part(14, {"src/a.gd": "a, then fourteen\n"}, start=self.head_of(11))
        self.part(15, {"src/d.gd": "d\n"})
        self.make("14", "15")
        self.land(16)
        self.part(17, {"src/a.gd": "a, then seventeen\n"}, start=self.head_of(14))
        self.move_main({"src/d.gd": "d, later on main\n"})
        self.part(18, {"src/e.gd": "e\n"})
        code, said = self.make("17", "18")
        self.assertEqual(code, 0, said)
        self.assertEqual(self.rows(19), [17, 18], said)
        made = self.head_of(19)
        self.assertEqual(self.file(made, "src/a.gd"), "a, then seventeen\n")
        self.assertEqual(self.file(made, "src/d.gd"), "d, later on main\n")
        code, said = self.call("check", "19")
        self.assertEqual(code, 0, said)

    def push_on(self, number: int, files: dict[str, str]) -> None:
        """The pull request goes on: a commit with these files, pushed and approved."""
        git(self.repo, "checkout", "-q", f"part-{number}")
        self.commit(files)
        self.pushed(number)

    def pushed(self, number: int) -> None:
        head = git(self.repo, "rev-parse", f"part-{number}")
        git(self.repo, "push", "-q", "origin", f"{head}:refs/pull/{number}/head")
        git(self.repo, "checkout", "-q", "main")
        self.shell.pulls[number]["head"]["sha"] = head
        self.shell.review(number)

    def brings_main(self, number: int, files: dict[str, str] | None = None) -> None:
        """Main comes into the pull request's branch, with these files changed in the merge itself."""
        git(self.repo, "checkout", "-q", f"part-{number}")
        with mock.patch.dict(os.environ, identity("t")):
            code, said = self.call("bring-main", f"part-{number}")
        self.assertEqual(code, 0, said)
        self.write(self.repo, files or {})
        git(self.repo, "commit", "-q", "--no-edit", "-a")
        self.pushed(number)

    def goes_in(self, *numbers: int) -> str:
        """All of them go into a rollup that its check calls right; gives the rollup's head."""
        code, said = self.make(*map(str, numbers))
        self.assertEqual(code, 0, said)
        made = max(self.shell.pulls)
        self.assertEqual(self.rows(made), list(numbers), said)
        code, said = self.call("check", str(made))
        self.assertEqual(code, 0, said)
        return self.head_of(made)

    def test_a_line_set_back_in_one_of_two_branches_of_the_same_part_stays_so(self) -> None:
        # #14 lands in a rollup. #15, built on it, undoes one line and changes another, and the branches of
        # #16 and #17 stand on #15 and have taken main. #17 then does its own to both lines.
        self.part(14, {"f.txt": "one\n", "g.txt": "one\n"})
        between = self.part(15, {"f.txt": "zero\n", "g.txt": "two\n"}, start=self.head_of(14))
        self.part(16, {"p.txt": "p\n"}, start=between)
        self.part(17, {"q.txt": "q\n"}, start=between)
        self.goes_in(11, 14)
        self.land(18)
        for number in (16, 17):
            self.brings_main(number)
            self.assertEqual(self.file(self.head_of(number), "f.txt"), "zero\n")
        self.push_on(17, {"f.txt": "one\n", "g.txt": "three\n"})
        made = self.goes_in(16, 17)
        self.assertEqual((self.file(made, "f.txt"), self.file(made, "g.txt")), ("one\n", "three\n"))

    def test_a_line_set_back_after_its_part_landed_in_a_second_rollup_stays_so(self) -> None:
        self.part(14, {"f.txt": "one\n"})
        between = self.part(15, {"f.txt": "zero\n"}, start=self.head_of(14))
        self.part(16, {"q.txt": "q\n"}, start=between)
        self.goes_in(11, 14)
        self.land(17)
        self.brings_main(16)
        self.push_on(16, {"f.txt": "one\n"})
        self.goes_in(12, 15)
        self.land(18)
        self.part(19, {"r.txt": "r\n"})
        self.assertEqual(self.file(self.goes_in(19, 16), "f.txt"), "one\n")

    def test_a_branch_on_parts_of_both_of_two_rollups_goes_in_behind_a_fresh_one(self) -> None:
        self.landed()
        self.part(14, {"src/c.gd": "c\n"})
        self.part(15, {"src/d.gd": "d\n"})
        self.goes_in(14, 15)
        self.land(16)
        self.move_main({"src/new.gd": "main goes on\n"})
        git(self.repo, "checkout", "-q", "-b", "part-17", self.head_of(11))
        git(self.repo, "merge", "-q", "--no-edit", self.head_of(14))
        head = self.commit({"src/a.gd": "a, then seventeen\n", "src/c.gd": "c, then seventeen\n"})
        self.shell.add(17, "part-17", head)
        self.pushed(17)
        self.part(18, {"src/e.gd": "e\n"})
        made = self.goes_in(18, 17)
        self.assertEqual(self.file(made, "src/a.gd"), "a, then seventeen\n")
        self.assertEqual(self.file(made, "src/c.gd"), "c, then seventeen\n")

    def test_a_single_pull_request_that_landed_is_read_as_merged_where_a_branch_is_built_on_it(self) -> None:
        self.part(14, {"f.txt": "one\n"})
        self.part(15, {"f.txt": "zero\n"}, start=self.head_of(14))
        self.land(14)
        self.part(16, {"src/d.gd": "begun after it\n"}, start="origin/main")
        code, said = self.make("16", "15")
        self.assertEqual(code, 0, said)
        self.assertIn(f"main holds #14 (head {self.head_of(14)}) as one squashed commit", said)
        self.assertEqual(self.file(self.head_of(17), "f.txt"), "zero\n")

    def test_one_that_went_on_after_a_branch_was_built_on_it_and_landed_alone_is_read_as_merged_too(self) -> None:
        self.part(14, {"f.txt": "one\n"})
        self.part(15, {"f.txt": "zero\n"}, start=self.head_of(14))
        self.push_on(14, {"src/c.gd": "c\n"})
        self.make("11", "15")
        self.assertEqual(self.call("check", "16")[0], 0)
        self.land(14)
        code, said = self.call("check", "16")
        self.assertEqual(code, 1, said)
        self.assertIn("GitHub's merge would get f.txt wrong with no conflict", said)
        self.assertEqual(self.file(self.goes_in(12, 15), "f.txt"), "zero\n")

    def test_main_from_before_a_landed_rollup_is_not_forgotten(self) -> None:
        self.make("11", "12")
        self.move_main({"one.txt": "2\n"})
        self.part(14, {"one.txt": "1\n"})
        self.land(13)
        self.part(15, {"src/d.gd": "d\n"}, start=self.head_of(11))
        self.assertEqual(self.file(self.goes_in(14, 15), "one.txt"), "1\n")

    def test_a_commit_that_only_says_it_is_a_squashed_pull_request_is_read_as_it_is(self) -> None:
        self.main = self.commit({"src/z.gd": "no work of eleven's\n"})
        git(self.repo, "commit", "-q", "--amend", "-m", "Something else (#11)")
        git(self.repo, "push", "-q", "origin", "main")
        self.part(14, {"src/c.gd": "c\n"}, start=self.head_of(11))
        code, said = self.make("12", "14")
        self.assertEqual(code, 0, said)
        self.assertIn("is read as it is: it is not what git makes of its parent and #11's head", said)
        self.assertEqual(self.file(self.head_of(15), "src/a.gd"), "a\n")

    def test_a_rollup_that_names_a_head_it_does_not_hold_is_read_as_merged_and_named(self) -> None:
        self.make("11", "12")
        self.shell.pulls[13]["body"] = self.shell.pulls[13]["body"].replace(self.head_of(12), "e" * 40)
        self.land(13)
        self.move_main({"src/a.gd": "a\nlater on main\n"})
        self.part(14, {"src/a.gd": "fourteen\na\n"}, start=self.head_of(11))
        self.part(15, {"src/d.gd": "d\n"})
        code, said = self.make("15", "14")
        self.assertEqual(code, 0, said)
        self.assertIn("note: #13 does not hold the head it names for #12", said)
        self.assertIn("main holds the rollup #13", said)

    def test_a_part_on_a_landed_one_is_checked_for_its_own_files_alone(self) -> None:
        self.landed()
        self.part(14, {"src/c.gd": "c\n"}, start=self.head_of(12))
        self.part(15, {"docs/note.md": "A note.\n"}, start=self.head_of(12))
        self.goes_in(14, 15)
        self.assertEqual(self.shell.changed["ci_code_pr_queue.py", 14], ["src/c.gd"])
        self.assertEqual(self.shell.changed["ci_transcription.py", 15], ["docs/note.md"])
        # It changes no code, so the check of a pull request with code is not made of it.
        self.assertNotIn(("ci_code_pr_queue.py", 15), self.shell.changed)

    def test_two_parts_on_a_landed_one_that_conflict_name_each_other_and_not_main(self) -> None:
        self.landed()
        self.part(14, {"src/a.gd": "fourteen's\n"}, start=self.head_of(11))
        self.part(15, {"src/a.gd": "fifteen's\n"}, start=self.head_of(11))
        self.part(16, {"src/d.gd": "d\n"})
        code, said = self.make("14", "15", "16")
        self.assertEqual(code, 0, said)
        self.assertIn("left out: #15: it conflicts with #14 in src/a.gd", said)

    # ---------------------------------------------------------------- no change is lost without a word ---

    def merging_as(self, tree: Callable[[str, str], str]) -> Any:
        """The tool's merges, gone wrong: each gives this tree of (onto, head), and no conflict."""
        return mock.patch.object(rollup, "merge", lambda _shell, onto, head, *_args, **_named: (tree(onto, head), []))

    def tree(self, commit: str) -> str:
        return git(self.repo, "rev-parse", f"{commit}^{{tree}}")

    def test_a_merge_that_drops_a_side_stops_make_before_anything_is_pushed(self) -> None:
        self.move_main({"src/new.gd": "main goes on\n"})
        with self.merging_as(lambda onto, _head: self.tree(onto)):
            code, said = self.make("11", "12")
        self.assertEqual(code, 1, said)
        self.assertIn("nothing but #11 changed src/a.gd, and it is not as there", said)
        self.assertIn("nothing but #12 changed src/b.gd, and it is not as there", said)
        with self.merging_as(lambda _onto, head: self.tree(head)):
            code, said = self.make("11", "12")
        self.assertEqual(code, 1, said)
        self.assertIn("nothing but main changed src/new.gd, and it is not as there", said)
        self.assertNotIn("rollup-", git(self.repo, "ls-remote", "origin"))
        self.assertNotIn(13, self.shell.pulls)

    def test_check_names_what_a_merge_dropped(self) -> None:
        self.make("11", "12")
        head = self.head_of(13)
        onto, part = (git(self.repo, "rev-parse", f"{head}^{n}") for n in (1, 2))
        wrong = self.own({"src/b.gd": "neither side's\n"}, start=head)
        for tree in (onto, wrong):
            self.rollup_becomes(f"{tree}^{{tree}}", onto, part, subject="an evil merge")
            said = self.call("check", "13")[1]
            self.assertIn("nothing but #12 changed src/b.gd, and it is not as there", said)

    def test_what_a_part_changed_in_a_merge_of_its_own_is_no_loss(self) -> None:
        self.landed()
        self.part(14, {"src/c.gd": "c\n"}, start=self.head_of(11))
        self.brings_main(14, {"one.txt": "changed in the merge\n"})
        self.part(15, {"src/d.gd": "d\n"})
        self.assertEqual(self.file(self.goes_in(14, 15), "one.txt"), "changed in the merge\n")

    def test_the_merge_github_would_make_is_looked_at_for_losses_too(self) -> None:
        self.make("11", "12")
        self.move_main({"src/new.gd": "main goes on\n"})
        with self.merging_as(lambda onto, _head: self.tree(onto)):
            said = self.call("check", "13")[1]
        self.assertIn(f"merged into main at {self.main[:9]}, a change is lost: nothing but #11 changed", said)

    def test_a_file_that_main_renamed_and_a_part_edits_is_no_loss(self) -> None:
        self.part(14, {"shared.txt": self.shared(5, "fourteen")})
        git(self.repo, "mv", "shared.txt", "renamed.txt")
        self.main = self.commit({})
        git(self.repo, "push", "-q", "origin", "main")
        self.part(15, {"src/d.gd": "d\n"})
        self.assertEqual(self.file(self.goes_in(14, 15), "renamed.txt"), self.shared(5, "fourteen"))

    def test_a_file_that_main_and_a_part_both_changed_is_listed(self) -> None:
        self.move_main({"shared.txt": self.shared(10, "main's")})
        self.make("11", "12")
        self.assertIn("shared.txt (main, #11, #12)", self.call("check", "13")[1])

    def in_between(self) -> None:
        """Rollup #16 brings #14, and rollup #17 #15, which is built on #14 and undoes its line: both open."""
        self.part(14, {"f.txt": "one\n"})
        self.part(15, {"f.txt": "zero\n"}, start=self.head_of(14))
        self.make("11", "14")
        self.make("12", "15")
        self.shell.review(17)
        self.shell.writes.clear()

    def test_a_rollup_is_refused_once_what_it_is_built_on_landed_in_another(self) -> None:
        self.in_between()
        self.assertEqual(self.call("check", "17")[0], 0)
        self.land(16)
        for command in (["check", "17"], ["land", "--role", ROLE, "17"]):
            code, said = self.call(*command)
            self.assertEqual(code, 1, said)
            self.assertIn("GitHub's merge would get f.txt wrong with no conflict, so make the rollup anew", said)
        self.assertEqual(self.merges(), [])
        code, said = self.make("--instead-of", "17", "12", "15")
        self.assertEqual(code, 0, said)
        self.assertEqual(self.file(self.head_of(18), "f.txt"), "zero\n")
        self.assertEqual(self.call("check", "18")[0], 0)

    def test_landing_looks_at_main_again_when_it_moves_during_the_wait(self) -> None:
        self.in_between()
        self.shell.checks = [check("IN_PROGRESS")]

        def another_lands() -> None:
            here = git(self.repo, "rev-parse", "origin/main")
            self.land(16)
            # It lands at GitHub, and nobody has fetched it.
            git(self.repo, "update-ref", "refs/remotes/origin/main", here)
            self.shell.checks = [check("COMPLETED", "SUCCESS")]

        self.shell.meanwhile = [lambda: self.move_main({"src/new.gd": "no matter\n"}), another_lands]
        code, said = self.call("land", "--role", ROLE, "17")
        self.assertEqual(code, 1, said)
        self.assertEqual(self.shell.meanwhile, [])
        self.assertIn("stopped: main has taken something since", said)
        self.assertEqual(self.merges(), [])

    def test_a_rollup_lands_when_main_moved_elsewhere_and_not_when_it_conflicts_there(self) -> None:
        self.approved()
        self.move_main({"src/new.gd": "no matter\n"})
        code, said = self.landing()
        self.assertEqual(code, 0, said)
        self.shell.pulls[13].update(state="open", merged=False)
        self.move_main({"src/a.gd": "main's own\n"})
        code, said = self.landing()
        self.assertEqual(code, 1, said)
        self.assertIn("GitHub cannot merge it there, for src/a.gd, so make the rollup anew", said)
        self.assertEqual(len(self.merges()), 1)

    def test_finish_says_when_main_got_another_commit_than_the_right_merge(self) -> None:
        self.in_between()
        self.land(16)
        self.land(17)
        code, said = self.finish("17")
        self.assertEqual(code, 1, said)
        self.assertIn("in main is not the right merge of #17", said)
        self.assertEqual(set(self.closings()), {"12", "15"})

    # ----------------------------------------------------------------------------------- bring-main ---

    def worktree(self, branch: str, files: dict[str, str], start: str) -> Path:
        path = self.repo.parent / branch
        git(self.repo, "worktree", "add", "-q", "-b", branch, str(path), start)
        self.write(path, files)
        git(path, "add", "-A")
        git(path, "commit", "-q", "-m", "work")
        return path

    def test_bring_main_merges_into_the_branchs_worktree_and_commits_nothing(self) -> None:
        self.landed()
        path = self.worktree("own", {"src/a.gd": "a, then own\n"}, self.head_of(11))
        before = git(path, "rev-parse", "HEAD")
        with mock.patch.dict(os.environ, identity("t")):
            code, said = self.call("bring-main", "--dry-run", "own")
            self.assertEqual(code, 0, said)
            self.assertIn("without a conflict; dry run: nothing was merged", said)
            self.assertEqual(git(path, "status", "--porcelain"), "")
            code, said = self.call("bring-main", "own")
        self.assertEqual(code, 0, said)
        self.assertIn("and committed nothing", said)
        self.assertEqual(git(path, "rev-parse", "HEAD"), before)
        self.assertEqual(git(path, "rev-parse", "MERGE_HEAD"), self.main)
        self.assertEqual((path / "src/b.gd").read_text(), "b, later on main\n")
        self.assertEqual((path / "src/a.gd").read_text(), "a, then own\n")
        git(path, "commit", "-q", "--no-edit")
        self.assertIn("main holds the rollup #13", git(path, "log", "-1", "--format=%B"))
        self.assertIn("has main at", self.call("bring-main", "own")[1])
        self.assertEqual(git(self.repo, "for-each-ref", "refs/rollup", "refs/replace"), "")

    def test_bring_main_leaves_a_real_conflict_for_a_person(self) -> None:
        self.landed()
        path = self.worktree("own", {"src/a.gd": "own's\n"}, self.head_of(11))
        self.move_main({"src/a.gd": "main's\n"})
        with mock.patch.dict(os.environ, identity("t")):
            self.assertIn("with conflicts in src/a.gd", self.call("bring-main", "--dry-run", "own")[1])
            code, said = self.call("bring-main", "own")
            self.assertEqual(code, 1, said)
            self.assertEqual(git(path, "diff", "--name-only", "--diff-filter=U"), "src/a.gd")
            self.assertIn("<<<<<<<", (path / "src/a.gd").read_text())
            code, said = self.call("bring-main", "own")
        self.assertEqual(code, 1, said)
        self.assertIn("uncommitted changes or a merge under way", said)

    def test_bring_main_leaves_a_worktree_with_uncommitted_changes_as_it_is(self) -> None:
        self.landed()
        path = self.worktree("own", {"src/c.gd": "c\n"}, self.head_of(11))
        self.write(path, {"src/c.gd": "not committed\n"})
        with mock.patch.dict(os.environ, identity("t")):
            code, said = self.call("bring-main", "own")
        self.assertEqual(code, 1, said)
        self.assertIn("uncommitted changes or a merge under way", said)
        self.assertEqual(git(path, "status", "--porcelain"), "M src/c.gd")

    def test_bring_main_leaves_a_conflict_that_git_remembers_a_resolution_of(self) -> None:
        self.landed()
        git(self.repo, "config", "rerere.enabled", "true")
        git(self.repo, "config", "rerere.autoUpdate", "true")
        start = self.head_of(11)
        path = self.worktree("own", {"src/a.gd": "own's\n"}, start)
        head = git(path, "rev-parse", "HEAD")
        # The same conflict resolved once before, with a branch that is not main.
        other = self.own({"src/a.gd": "main's\n"}, start=start)
        with self.assertRaises(subprocess.CalledProcessError):
            git(path, "merge", "-q", "--no-commit", other)
        self.write(path, {"src/a.gd": "resolved\n"})
        git(path, "add", "-A")
        git(path, "commit", "-q", "-m", "resolved")
        git(path, "reset", "-q", "--hard", head)
        self.move_main({"src/a.gd": "main's\n"})
        with mock.patch.dict(os.environ, identity("t")):
            code, said = self.call("bring-main", "own")
        self.assertEqual(code, 1, said)
        self.assertIn("<<<<<<<", (path / "src/a.gd").read_text())
        self.assertEqual(git(path, "diff", "--name-only", "--diff-filter=U"), "src/a.gd")

    def test_bring_main_stops_before_a_merge_that_drops_a_side(self) -> None:
        self.landed()
        path = self.worktree("own", {"src/c.gd": "c\n"}, self.head_of(11))
        with mock.patch.dict(os.environ, identity("t")), self.merging_as(lambda onto, _head: self.tree(onto)):
            code, said = self.call("bring-main", "own")
        self.assertEqual(code, 1, said)
        self.assertIn("nothing was merged, since the merge is not right: a change is lost: nothing but main", said)
        self.assertEqual(git(path, "status", "--porcelain"), "")

    def test_bring_main_wants_the_branch_checked_out_somewhere(self) -> None:
        code, said = self.call("bring-main", "part-11")
        self.assertEqual(code, 1)
        self.assertIn("no worktree has part-11 checked out", said)

    # ---------------------------------------------------------------------------- the rollup's own ---

    def own(self, files: dict[str, str], start: str = "") -> str:
        """A commit on no part's branch, as one made in a checkout of a rollup is."""
        git(self.repo, "checkout", "-q", "--detach", start or self.main)
        commit = self.commit(files)
        git(self.repo, "checkout", "-q", "main")
        return commit

    def test_a_commit_of_the_rollups_own_is_named_listed_and_lands(self) -> None:
        fix = self.own({"fix.txt": "a folder a job needs\n"}, start=self.own({"other.txt": "not asked for\n"}))
        code, said = self.make("--with", fix, "11", "12")
        self.assertEqual(code, 0, said)
        made = self.head_of(13)
        self.assertEqual(self.file(made, "fix.txt"), "a folder a job needs\n")
        self.assertEqual(git(self.repo, "ls-tree", "--name-only", made, "other.txt"), "")
        self.assertIn(f"- Rollup's own commit: {made} work", self.shell.pulls[13]["body"])
        code, said = self.call("check", "13")
        self.assertEqual(code, 0, said)
        self.assertIn(f"to be read by the reviewer: {made} work\n    fix.txt", said)
        self.assertIn("The sum of approved heads and 1 of its own", said)
        self.shell.review(13)
        code, said = self.call("land", "--role", ROLE, "13")
        self.assertEqual(code, 0, said)
        self.land(13)
        code, said = self.finish("13")
        self.assertEqual(code, 0, said)
        self.assertNotIn("note:", said)

    def test_a_commit_that_cannot_be_the_rollups_own_stops_it_with_nothing_written(self) -> None:
        self.make("--open-only", "11", "12")
        merged = self.head_of(13)
        self.shell.writes.clear()
        for commit, reason in {
            self.own({"shared.txt": self.shared(0, "not eleven")}): "it conflicts with the rollup in shared.txt",
            merged: "it has 2 parents",
            self.head_of(11): "it changes nothing in the rollup",
            "0" * 40: "there is no such commit here",
        }.items():
            with self.subTest(reason=reason):
                code, said = self.call("make", "--dry-run", "--with", commit, "11", "12")
                self.assertEqual(code, 1, said)
                self.assertIn(reason, said)
        self.assertEqual(self.shell.writes, [])

    # ---------------------------------------------------------------------------- a part in a part ---

    def test_finish_closes_the_named_pull_request_that_a_part_holds(self) -> None:
        inner = self.part(14, {"src/c.gd": "c\n"})
        self.part(15, {"src/d.gd": "d\n"}, start=inner, body="It carries #14, which closes with it. Before #16.")
        self.part(16, {"src/e.gd": "e\n"})
        self.make("11", "15")
        self.land(17)
        code, said = self.call("finish", "--dry-run", "17")
        self.assertEqual(code, 0, said)
        self.assertIn("would close #14, held by #15, and retire part-14", said)
        self.assertEqual(self.shell.writes, [])
        code, said = self.finish("17")
        self.assertEqual(code, 0, said)
        closed = self.closings()
        self.assertEqual(set(closed), {"11", "14", "15"})
        self.assertIn(f"inside #15, whose history holds its head {inner[:9]}.", closed["14"])
        self.assertIn(("prune-merged.sh", ["--in-rollup", "17", "part-11", "part-15", "part-14"]), self.shell.tools)

    def holding(self, says: str = "It carries #14.") -> None:
        """#15 is built on #14 and goes in with #11 as rollup #16, which lands."""
        self.part(14, {"src/c.gd": "c\n"})
        self.part(15, {"src/d.gd": "d\n"}, start=self.head_of(14), body=says)
        self.make("11", "15")
        self.land(16)

    def pruned(self) -> list[str]:
        """The branches last handed to the pruning tool."""
        return [args for name, args in self.shell.tools if name == "prune-merged.sh"][-1][2:]

    def test_a_second_finish_hands_over_the_branch_of_a_held_one_again(self) -> None:
        self.holding()
        self.shell.failing["prune-merged.sh", 0] = "a brief is not released"
        self.assertEqual(self.finish("16")[0], 1)
        self.assertEqual(self.shell.pulls[14]["state"], "closed")
        self.shell.failing.clear()
        code, said = self.finish("16")
        self.assertEqual(code, 0, said)
        self.assertIn("closed already: #14, in main inside #15", said)
        self.assertEqual(self.pruned(), ["part-11", "part-15", "part-14"])

    def test_finish_leaves_a_held_one_that_no_description_names(self) -> None:
        self.holding(says="It carries another one, beside #12.")
        code, said = self.finish("16")
        self.assertEqual(code, 0, said)
        self.assertEqual(self.shell.pulls[14]["state"], "open")
        self.assertEqual(self.pruned(), ["part-11", "part-15"])

    def test_finish_leaves_one_held_by_a_part_that_failed_the_proof(self) -> None:
        self.holding()
        self.shell.review(15, "CHANGES_REQUESTED")
        self.assertEqual(self.finish("16")[0], 1)
        self.assertEqual(self.shell.pulls[14]["state"], "open")
        self.assertEqual(self.pruned(), ["part-11"])

    def test_finish_leaves_a_held_one_that_was_done_with_before(self) -> None:
        self.holding()
        self.shell.pulls[14].update(state="closed", closed_at="2026-01-01")
        code, said = self.finish("16")
        self.assertEqual(code, 0, said)
        self.assertIn("left as it is: #14, held by #15: it was closed before #16 merged", said)
        self.assertEqual(self.pruned(), ["part-11", "part-15"])
        self.shell.pulls[14].update(merged=True, closed_at="2026-01-03")
        self.assertNotIn("#14", self.finish("16")[1])
        self.assertEqual(self.pruned(), ["part-11", "part-15"])

    def test_finish_leaves_a_held_one_whose_head_main_had_before_the_rollup(self) -> None:
        inner = self.part(14, {"src/c.gd": "c\n"})
        git(self.repo, "push", "-q", "origin", f"{inner}:refs/heads/main")
        self.part(15, {"src/d.gd": "d\n"}, start=inner, body="It carries #14.")
        self.make("11", "15")
        self.land(16)
        self.assertEqual(self.finish("16")[0], 0)
        self.assertEqual(self.shell.pulls[14]["state"], "open")

    # ---------------------------------------------------------------------------------------- check ---

    def test_a_rollup_as_made_is_the_sum_and_what_its_parts_share_is_listed(self) -> None:
        self.make("11", "12")
        code, said = self.call("check", "13")
        self.assertEqual(code, 0, said)
        self.assertIn("The sum of approved heads and nothing else.", said)
        self.assertIn("shared.txt (#11, #12)", said)

    def rollup_becomes(self, tree: str, *parents: str, subject: str) -> None:
        """The rollup's head is another commit than the tool made."""
        head = git(self.repo, "commit-tree", tree, *(word for p in parents for word in ("-p", p)), "-m", subject)
        git(self.repo, "push", "-q", "-f", "origin", f"{head}:refs/pull/13/head")
        self.shell.pulls[13]["head"]["sha"] = head

    def test_a_commit_of_its_own_is_found(self) -> None:
        self.make("11", "12")
        head = self.shell.pulls[13]["head"]["sha"]
        self.rollup_becomes(f"{self.main}^{{tree}}", head, subject="a fix")
        code, said = self.call("check", "13")
        self.assertEqual(code, 1)
        self.assertIn("is no merge of a part: a fix", said)

    def test_a_merge_that_holds_more_than_git_makes_is_found(self) -> None:
        self.make("11", "12")
        head = self.shell.pulls[13]["head"]["sha"]
        onto, part = (git(self.repo, "rev-parse", f"{head}^{n}") for n in (1, 2))
        self.rollup_becomes(f"{onto}^{{tree}}", onto, part, subject="an evil merge")
        code, said = self.call("check", "13")
        self.assertEqual(code, 1)
        self.assertIn("holds something git's own merge", said)

    def test_a_merge_that_resolves_a_conflict_is_found(self) -> None:
        self.make("11", "12")
        other = self.part(17, {"shared.txt": self.shared(0, "not eleven")})
        head = self.shell.pulls[13]["head"]["sha"]
        self.rollup_becomes(f"{head}^{{tree}}", head, other, subject="resolved by hand")
        self.assertIn("resolves a conflict in shared.txt", self.call("check", "13")[1])

    def test_a_rollup_pointed_at_another_branch_is_found(self) -> None:
        self.make("11", "12")
        self.shell.pulls[13]["base"] = {"ref": "other"}
        code, said = self.call("check", "13")
        self.assertEqual(code, 1)
        self.assertIn("it goes into other and not into main", said)

    def test_a_part_the_table_does_not_name_is_found(self) -> None:
        self.make("11", "12")
        extra = self.part(17, {"x.txt": "x\n"})
        head = self.shell.pulls[13]["head"]["sha"]
        self.rollup_becomes(git(self.repo, "merge-tree", "--write-tree", head, extra), head, extra, subject="one more")
        code, said = self.call("check", "13")
        self.assertEqual(code, 1)
        self.assertIn("its merges are not the table's heads", said)

    def test_a_part_that_changed_after_it_went_in_is_found(self) -> None:
        self.make("11", "12")
        self.shell.review(11, "CHANGES_REQUESTED")
        self.shell.pulls[12]["head"]["sha"] = self.part(18, {"y.txt": "y\n"})
        self.shell.pulls[11]["body"] = "Another text."
        self.shell.pulls[11]["labels"] = [{"name": "fable-only"}]
        code, said = self.call("check", "13")
        self.assertEqual(code, 1)
        self.assertIn(f"- #11: {REVIEWER} asks for changes", said)
        self.assertIn("- #12: its head is now", said)
        self.assertIn("#11 has the label fable-only and the rollup has not", said)
        self.assertIn("its description is not the one its parts give now", said)

    def test_the_text_its_parts_give_now_can_be_written_and_then_passes(self) -> None:
        self.make("11", "12")
        self.shell.pulls[11]["body"] = "Another text."
        file = self.repo.parent / "text.md"
        self.assertEqual(self.call("check", "--text", str(file), "13")[0], 1)
        self.shell.pulls[13]["body"] = file.read_text().replace("\n", "\r\n")
        code, said = self.call("check", "13")
        self.assertEqual(code, 0, said)

    def test_a_rollup_opened_by_one_who_approves_is_refused(self) -> None:
        self.make("11", "12")
        self.shell.pulls[13]["user"]["login"] = REVIEWER
        code, said = self.call("check", "13")
        self.assertEqual(code, 1)
        self.assertIn("nobody approves their own work", said)

    def test_a_part_make_would_refuse_by_now_is_found(self) -> None:
        self.make("11", "12")
        for change, reason in self.taken_back():
            with self.subTest(reason=reason):
                before = dict(self.shell.pulls[11])
                self.shell.pulls[11].update(change)
                code, said = self.call("check", "13")
                self.assertEqual(code, 1, said)
                self.assertIn(f"- #11: {reason}", said)
                self.shell.pulls[11] = before
        self.assertEqual(self.call("check", "13")[0], 0)

    def taken_back(self) -> list[tuple[dict[str, Any], str]]:
        return [
            ({"state": "closed"}, "it is closed"),
            ({"draft": True}, "it is a draft"),
            ({"base": {"ref": "other"}}, "it goes into other and not into main"),
            ({"auto_merge": {"merge_method": "squash"}}, "its own auto-merge is on"),
            ({"state": "closed", "merged": True}, "it is merged already"),
        ]

    def test_a_merged_rollup_whose_parts_are_closed_still_compares(self) -> None:
        self.make("11", "12")
        self.land(13)
        self.finish("13")
        code, said = self.call("check", "13")
        self.assertEqual(code, 0, said)

    def test_a_part_that_fails_a_check_alone_is_found_though_the_rollup_would_pass(self) -> None:
        self.make("11", "12")
        self.shell.failing["ci_code_pr_queue.py", 12] = "no queue item"
        code, said = self.call("check", "13")
        self.assertEqual(code, 1)
        self.assertIn("- #12: tools/ci_code_pr_queue.py: no queue item", said)

    # ----------------------------------------------------------------------------------------- land ---

    def approved(self) -> None:
        """The rollup #13 of #11 and #12, approved by its reviewer."""
        self.make("11", "12")
        self.shell.review(13)
        self.shell.tools.clear()
        self.shell.writes.clear()

    def landing(self) -> tuple[int, str]:
        return self.call("land", "--role", ROLE, "13")

    def merges(self) -> list[list[str]]:
        return [command for _role, command in self.shell.writes if command[:3] == ["gh", "pr", "merge"]]

    def stopped(self, reason: str) -> None:
        code, said = self.landing()
        self.assertEqual(code, 1, said)
        self.assertIn(f"stopped: {reason}", said)
        self.assertEqual(self.merges(), [])

    def test_landing_waits_for_green_tests_and_merges_the_approved_head_itself(self) -> None:
        self.approved()
        self.shell.checks = [check("IN_PROGRESS")]
        self.shell.meanwhile = [lambda: None, lambda: setattr(self.shell, "checks", [check("COMPLETED", "SUCCESS")])]
        code, said = self.landing()
        self.assertEqual(code, 0, said)
        self.assertEqual(self.shell.meanwhile, [])
        head = self.shell.pulls[13]["head"]["sha"]
        merge = ["gh", "pr", "merge", "13", "-R", "o/r", "--squash", "--match-head-commit", head]
        self.assertEqual(self.merges(), [merge])
        self.assertEqual(self.shell.writes[-1], (ROLE, merge))
        names = [name for name, args in self.shell.tools if args == ["13"]]
        self.assertEqual(names, ["request-ci.sh", "await-merge.sh"])

    def test_landing_waits_for_the_approval_and_for_a_check_that_says_yes(self) -> None:
        self.make("11", "12")
        self.shell.writes.clear()
        code, said = self.landing()
        self.assertEqual(code, 1)
        self.assertIn("no reviewer has approved it", said)
        self.shell.review(13)
        self.shell.pulls[11]["state"] = "closed"
        self.assertEqual(self.landing()[0], 1)
        self.shell.pulls[11].update(state="open", body="Another text.")
        self.assertEqual(self.landing()[0], 1)
        self.assertEqual(self.shell.writes, [])

    def test_landing_again_tells_a_merged_rollup_from_a_closed_one(self) -> None:
        self.approved()
        self.assertEqual(self.landing()[0], 0)
        code, said = self.landing()
        self.assertEqual(code, 1)
        self.assertIn("#13 has merged: `finish` is next", said)
        self.assertEqual(len(self.merges()), 1)
        self.shell.pulls[13]["merged"] = False
        code, said = self.landing()
        self.assertEqual(code, 1)
        self.assertIn("#13 is not open", said)

    def test_a_pull_request_that_is_no_rollup_is_refused_and_keeps_its_auto_merge(self) -> None:
        self.shell.pulls[12]["auto_merge"] = {"merge_method": "squash"}
        for reviews in (self.shell.reviews[12], []):
            # That it is no rollup is said first of all, whatever else would stop it.
            self.shell.reviews[12] = reviews
            code, said = self.call("land", "--role", ROLE, "12")
            self.assertEqual(code, 1)
            self.assertIn("#12's description has no table of parts, so it is no rollup", said)
        self.assertEqual((self.shell.writes, self.shell.tools), ([], []))
        self.assertIsNotNone(self.shell.pulls[12]["auto_merge"])

    def test_a_rollup_with_auto_merge_on_is_refused_and_left_as_it_is(self) -> None:
        self.approved()
        left_on = {"merge_method": "squash"}
        self.shell.pulls[13]["auto_merge"] = left_on
        for command in (["check", "13"], ["land", "--role", ROLE, "13"]):
            code, said = self.call(*command)
            self.assertEqual(code, 1, said)
            self.assertIn("turn it off (`gh pr merge 13 --disable-auto`", said)
        self.assertEqual(self.shell.writes, [])
        self.assertEqual(self.shell.pulls[13]["auto_merge"], left_on)
        self.shell.pulls[13]["auto_merge"] = None
        self.shell.checks = [check("IN_PROGRESS")]
        self.shell.meanwhile = [partial(self.shell.pulls[13].update, auto_merge=left_on)]
        self.stopped("#13 has auto-merge on")

    def test_what_is_taken_back_while_the_tests_run_keeps_the_rollup_out(self) -> None:
        self.approved()
        moved = "d" * 40
        changes = [
            (11, {"state": "closed"}, "#11 was closed"),
            (11, {"draft": True}, "#11 is a draft"),
            (11, {"base": {"ref": "other"}}, "#11 goes into other and not into main"),
            (11, {"head": {"ref": "part-11", "sha": moved}}, "#11's head is now ddddddddd"),
            (13, {"head": {"ref": "x", "sha": moved}}, "#13's head is now ddddddddd"),
            (13, {"state": "closed"}, "#13 was closed"),
        ]
        green = self.shell.checks
        for number, change, reason in changes:
            with self.subTest(reason=reason):
                before = dict(self.shell.pulls[number])
                self.shell.checks = [check("IN_PROGRESS")]
                self.shell.meanwhile = [partial(self.shell.pulls[number].update, change)]
                self.stopped(reason)
                self.shell.pulls[number] = before
        for number in (12, 13):
            with self.subTest(approval=number):
                self.shell.meanwhile = [partial(self.shell.review, number, "CHANGES_REQUESTED")]
                self.stopped(f"#{number} is no longer approved")
                self.shell.reviews[number].pop()

        # The tests turn green and a part is closed in the same pause: the look before the merge sees it.
        def both() -> None:
            self.shell.checks = green
            self.shell.pulls[11].update(state="closed")

        self.shell.meanwhile = [both]
        self.stopped("#11 was closed")

    def test_tests_that_cannot_be_asked_for_turn_red_or_do_not_count_end_the_wait(self) -> None:
        self.approved()
        self.shell.failing["request-ci.sh", 0] = "the test check is red"
        self.stopped("its tests could not be asked for")
        self.shell.failing.clear()
        self.shell.checks = [check("COMPLETED", "FAILURE")]
        self.stopped("its `test` check is red")
        replaced = [check("COMPLETED", "SUCCESS"), check("COMPLETED", "SKIPPED", "no tests asked for", run=2)]
        for word, checks in (("none", []), ("replaced", replaced)):
            with self.subTest(word=word):
                self.shell.checks = checks
                self.shell.meanwhile = [lambda: None] * (rollup.NO_RUN_LOOKS - 1)
                self.stopped(f"no run of its tests counts on its head ({word})")
                self.assertEqual(self.shell.meanwhile, [])

    def test_looks_that_cannot_be_read_stop_it_after_three_in_a_row(self) -> None:
        self.approved()
        self.shell.checks = [check("IN_PROGRESS")]
        self.shell.meanwhile = [lambda: None] * 5
        real, looks = self.shell.look, iter([False, False, True, False, False, False])
        with mock.patch.object(self.shell, "look", lambda q: real(q) if next(looks) else rollup.Done(0, "no")):
            self.stopped("GitHub could not be read")
        self.assertEqual(self.shell.meanwhile, [])

    # --------------------------------------------------------------------------------------- finish ---

    def test_finish_leaves_a_part_whose_head_is_not_in_what_merged(self) -> None:
        self.make("11", "12")
        head = self.shell.pulls[13]["head"]["sha"]
        alone = git(self.repo, "rev-parse", f"{head}^1")
        git(self.repo, "push", "-q", "-f", "origin", f"{alone}:refs/pull/13/head")
        self.shell.pulls[13]["head"]["sha"] = alone
        self.land(13)
        code, said = self.finish("13")
        self.assertEqual(code, 1)
        self.assertIn("left as it is: #12:", said)
        self.assertIn("is not in the rollup's branch", said)
        self.assertEqual(self.shell.pulls[12]["state"], "open")
        self.assertIn(("prune-merged.sh", ["--in-rollup", "13", "part-11"]), self.shell.tools)

    def test_finish_leaves_a_part_that_merged_by_itself(self) -> None:
        self.make("11", "12")
        self.land(13)
        self.shell.pulls[12].update(state="closed", merged=True, closed_at="2026-01-03")
        code, said = self.finish("13")
        self.assertEqual(code, 1)
        self.assertIn("left as it is: #12: it merged by itself", said)

    def test_finish_does_nothing_while_main_does_not_hold_the_commit(self) -> None:
        self.make("11", "12")
        self.land(13)
        self.shell.pulls[13]["merge_commit_sha"] = self.shell.pulls[13]["head"]["sha"]
        code, said = self.finish("13")
        self.assertEqual(code, 1)
        self.assertIn("is not in main", said)
        self.assertEqual(self.closings(), {})

    def test_finish_leaves_a_part_whose_approval_is_gone(self) -> None:
        self.make("11", "12")
        self.land(13)
        self.shell.review(12, "CHANGES_REQUESTED")
        code, said = self.finish("13")
        self.assertEqual(code, 1)
        self.assertIn(f"left as it is: #12: {REVIEWER} asks for changes", said)
        self.assertEqual(self.shell.pulls[12]["state"], "open")
        self.assertIn(("prune-merged.sh", ["--in-rollup", "13", "part-11"]), self.shell.tools)

    def test_finish_names_a_part_closed_before_the_merge_and_a_text_that_is_another(self) -> None:
        self.make("11", "12")
        self.land(13)
        self.assertNotIn("note:", self.call("finish", "--dry-run", "13")[1])
        self.shell.pulls[12].update(state="closed", closed_at="2026-01-01")
        self.shell.pulls[13]["body"] += "\n\nAdded later."
        code, said = self.finish("13")
        self.assertEqual(code, 1)
        self.assertIn("left as it is: #12: it was closed before #13 merged", said)
        self.assertIn("note: the description of #13", said)
        self.assertIn(("prune-merged.sh", ["--in-rollup", "13", "part-11"]), self.shell.tools)

    def test_finish_closes_each_part_and_hands_its_branch_to_the_pruning_tool(self) -> None:
        self.make("11", "12")
        self.land(13)
        code, said = self.finish("13")
        self.assertEqual(code, 0, said)
        closed = self.closings()
        head = self.shell.pulls[11]["head"]["sha"][:9]
        self.assertEqual(set(closed), {"11", "12"})
        self.assertEqual(closed["11"], f"In main with the rollup #13, at its approved head {head}.")
        self.assertIn(("prune-merged.sh", ["--in-rollup", "13", "part-11", "part-12"]), self.shell.tools)
        self.assertNotIn("inbox.py", {name for name, _args in self.shell.tools})

    def test_finish_waits_for_the_merge(self) -> None:
        self.make("11", "12")
        self.shell.writes.clear()
        code, said = self.finish("13")
        self.assertEqual(code, 1)
        self.assertIn("#13 has not merged into main", said)
        self.assertEqual(self.shell.writes, [])

    def test_finish_leaves_a_part_with_work_the_rollup_does_not_hold(self) -> None:
        self.make("11", "12")
        self.land(13)
        self.shell.pulls[12]["head"]["sha"] = self.part(19, {"z.txt": "z\n"})
        code, said = self.finish("13")
        self.assertEqual(code, 1)
        self.assertIn("left as it is: #12:", said)
        self.assertEqual(self.shell.pulls[12]["state"], "open")
        self.assertIn(("prune-merged.sh", ["--in-rollup", "13", "part-11"]), self.shell.tools)

    def test_finish_retires_parts_closed_by_hand_and_a_dry_run_only_says_so(self) -> None:
        self.make("11", "12")
        self.land(13)
        self.shell.pulls[11].update(state="closed", closed_at="2026-01-03")
        code, said = self.call("finish", "--dry-run", "13")
        self.assertEqual(code, 0, said)
        self.assertIn("would close #12 and retire part-12", said)
        self.assertEqual(self.shell.writes, [])
        self.assertIn(("prune-merged.sh", ["--dry-run", "--in-rollup", "13", "part-11"]), self.shell.tools)

    def test_the_notes_a_part_files_are_closed_from_the_rollup(self) -> None:
        self.shell.pulls[12]["body"] = "Files a note.\n\nFiled from #7"
        self.make("11", "12")
        self.land(13)
        self.finish("13")
        args = ["--repo", "o/r", "close", "--pr", "13", "--role", "claude-orchestrator"]
        self.assertIn(("inbox.py", args), self.shell.tools)


class TextTests(unittest.TestCase):
    def part(self, number: int, body: str, title: str = "[game] A part") -> rollup.Part:
        pull = rollup.Pull(
            number=number,
            title=title,
            body=body,
            state="open",
            merged=False,
            draft=False,
            base="main",
            branch="b",
            head="a" * 40,
            author=CODER,
            auto_merge=False,
            labels=frozenset(),
            merge_commit="",
            closed_at="",
        )
        return rollup.Part(pull, "https://x", frozenset())

    def test_the_table_reads_back_what_it_was_written_from(self) -> None:
        rows = [lib_rollup.Row(1, "[game] a | b", "a" * 40, "https://x"), lib_rollup.Row(2, "c", "b" * 40, "https://y")]
        self.assertEqual(lib_rollup.read_rows(f"Text.\n\n{lib_rollup.table(rows)}\n\nMore."), rows)
        self.assertEqual(lib_rollup.read_rows(f"| #1 | no table | {'a' * 40} | x |"), [])

    def test_the_table_is_read_from_a_commit_message_as_github_wraps_it(self) -> None:
        rows = [
            lib_rollup.Row(
                n, f"[game] A title of part {n} that is longer than one line of it", str(n) * 40, f"https://{n}"
            )
            for n in (1, 2)
        ]
        lines = f"Two.\n\n{lib_rollup.table(rows)}\n\nMore.".split("\n")
        wrapped = "\n".join(textwrap.fill(line, 72, break_long_words=False, break_on_hyphens=False) for line in lines)
        self.assertNotIn(lib_rollup.table(rows), wrapped)
        self.assertEqual(lib_rollup.read_rows(wrapped), rows)

    def test_long_descriptions_are_cut_to_fit_and_keep_the_lines_a_check_reads(self) -> None:
        long = "\n\n".join(["A paragraph of some length."] * 4000) + "\n\nFiled from #7\nNo queue item: a reason\n"
        body = rollup.compose_body([self.part(1, "Short."), self.part(2, long), self.part(3, long)], "c" * 40)
        self.assertLessEqual(len(body), rollup.BODY_LIMIT)
        self.assertGreater(len(body), rollup.BODY_LIMIT - 1000)
        self.assertIn("# [game] A part (#1)\n\nShort.", body)
        self.assertEqual(body.count("\nFiled from #7\nNo queue item: a reason"), 2)
        self.assertIn("(Cut here to fit; the whole description is in #2.)", body)

    def test_a_fence_left_open_does_not_swallow_the_next_part(self) -> None:
        body = rollup.compose_body([self.part(1, "```\nopen"), self.part(2, "Filed from #7")], "c" * 40)
        self.assertEqual(inbox.filed_numbers(body)[0], [7])

    def test_the_rollup_answers_the_architecture_questions(self) -> None:
        body = rollup.compose_body([self.part(1, "One."), self.part(2, "Two.")], "c" * 40)
        self.assertEqual(ci_pr_questions.check_answers(body, ["Which layer?"])[0], [])

    def test_it_is_tooling_only_when_every_part_is(self) -> None:
        parts = [self.part(1, "", "[tooling] a"), self.part(2, "", "[tooling] b")]
        self.assertEqual(rollup.compose_title(parts, None), "[tooling] Rollup: a; b")
        self.assertEqual(rollup.compose_title([*parts, self.part(3, "", "[game] c")], "all"), "[game] Rollup: all")
        self.assertEqual(rollup.compose_title(parts, "x" * 300), "[tooling] Rollup: #1, #2")


class WorkflowTests(unittest.TestCase):
    def test_every_check_ci_makes_of_a_pull_request_itself_is_made_of_each_part(self) -> None:
        workflow = yaml.safe_load((rollup.ROOT / ".github/workflows/ci.yml").read_text(encoding="utf-8"))
        steps = workflow["jobs"]["gates"]["steps"]
        own = [step for step in steps if "github.event_name == 'pull_request'" in str(step.get("if", ""))]
        found = {
            match.group(1): "PR_NUMBER" in step.get("env", {})
            for step in own
            if (match := re.search(r"tools/(ci_\w+\.py)", step["run"]))
        }
        self.assertEqual({check.script: check.reads_pull for check in rollup.CHECKS}, found)


if __name__ == "__main__":
    unittest.main()
