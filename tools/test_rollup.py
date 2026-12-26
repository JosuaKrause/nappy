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
        return self.tool(args[1:] if args[0] == sys.executable else args)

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
        self.main = self.commit({"shared.txt": self.shared(-1, ""), "one.txt": "1\n"})
        git(self.repo, "push", "-q", "origin", "main")
        self.shell = FakeShell(self.repo)
        self.part(11, {"src/a.gd": "a\n", "shared.txt": self.shared(0, "eleven")})
        self.part(12, {"src/b.gd": "b\n", "shared.txt": self.shared(19, "twelve")})

    def shared(self, line: int, text: str) -> str:
        return "".join(f"{text if n == line else n}\n" for n in range(20))

    def commit(self, files: dict[str, str]) -> str:
        for name, text in files.items():
            (self.repo / name).parent.mkdir(parents=True, exist_ok=True)
            (self.repo / name).write_text(text)
        git(self.repo, "add", "-A")
        git(self.repo, "commit", "-q", "-m", "work")
        return git(self.repo, "rev-parse", "HEAD")

    def part(self, number: int, files: dict[str, str], *, approved: bool = True, **fields: Any) -> str:
        """An open pull request from main with these files, approved at its head."""
        git(self.repo, "checkout", "-q", "-b", f"part-{number}", self.main)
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
        """What GitHub does when a rollup merges: one squashed commit on main."""
        pull = self.shell.pulls[number]
        tree = git(self.repo, "rev-parse", f"{pull['head']['sha']}^{{tree}}")
        squash = git(self.repo, "commit-tree", tree, "-p", self.main, "-m", f"{pull['title']} (#{number})")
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
