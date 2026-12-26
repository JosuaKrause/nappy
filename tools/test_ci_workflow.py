"""Checks when .github/workflows/ci.yml runs, what its `test` check may say, and who asks for it.

What GitHub itself does (a skipped required check counts as passed, checks belong to one commit)
cannot be tried here; these cases hold the workflow to the shape that is safe under those rules:

- a push to a branch and an opened pull request start nothing; a push to main and the label
  `run-tests` run everything; any other label reports no check named `test`
- `test` passes only when every job that ran passed, and skips count for a docs-only change alone
- main takes twelve shards at once and is never canceled by a newer commit, a pull request six
- tools/ci-local.sh has a step for every script CI runs
- tools/request-ci.sh asks, or leaves alone, as the head stands; tools/land-prs.sh asks by itself;
  tools/await-merge.sh names a head nobody asked for
"""

from __future__ import annotations

import json
import os
import re
import subprocess
import tempfile
import unittest
from pathlib import Path
from typing import Any

import yaml  # type: ignore[import-untyped]

ROOT = Path(__file__).resolve().parent.parent
WORKFLOWS = ROOT / ".github" / "workflows"
CI: dict[Any, Any] = yaml.safe_load((WORKFLOWS / "ci.yml").read_text())
JOBS: dict[str, dict[str, Any]] = CI["jobs"]
# YAML 1.1 reads the key `on` as true.
TRIGGERS: dict[str, Any] = CI[True]

PUSH = {"event_name": "push", "label": None, "number": None, "sha": "c0mm17", "run_id": 7}


def labeled(name: str) -> dict[str, Any]:
    return {"event_name": "pull_request", "label": name, "number": 42, "sha": "merge", "run_id": 8}


def evaluate(expression: str, event: dict[str, Any]) -> Any:
    """The value of a workflow expression over the few names ci.yml's own conditions use."""
    text = expression.strip()
    if text.startswith("${{"):
        text = text[3:-2]
    for name, value in {
        "github.event_name": event["event_name"],
        "github.event.label.name": event["label"],
        "github.event.pull_request.number": event["number"],
        "github.sha": event["sha"],
        "github.run_id": event["run_id"],
    }.items():
        text = text.replace(name, repr(value))
    text = text.replace("&&", " and ").replace("||", " or ")
    text = re.sub(r"format\('([^']*)',", r"'\1'.format(", text)
    return eval(" ".join(text.split()), {"__builtins__": {}})


def commands(text: str) -> set[str]:
    """The scripts of this repository a workflow's step or a listed step names, wherever they stand."""
    return set(re.findall(r"(?:[\w-]+/)+[\w-]+\.(?:sh|py|mjs)", text))


class WhenItRunsTests(unittest.TestCase):
    def test_only_main_and_a_label_start_it(self) -> None:
        self.assertEqual(TRIGGERS, {"push": {"branches": ["main"]}, "pull_request": {"types": ["labeled"]}})

    def test_no_other_workflow_starts_on_a_branch_or_a_pull_request(self) -> None:
        for path in WORKFLOWS.glob("*.yml"):
            if path.name == "ci.yml":
                continue
            triggers = yaml.safe_load(path.read_text())[True]
            self.assertNotIn("pull_request", triggers, path.name)
            self.assertNotIn("pull_request_target", triggers, path.name)
            push = triggers.get("push")
            if push is not None:
                self.assertTrue(set(push) & {"branches", "tags"}, path.name)
                self.assertLessEqual(set(push.get("branches", [])), {"main"}, path.name)

    def asked_jobs(self, event: dict[str, Any]) -> set[str]:
        """The jobs an event runs, taking every job as passed and the change as not docs-only."""
        running: set[str] = set()
        for name, job in JOBS.items():
            condition = str(job.get("if", "true"))
            needs = job.get("needs", [])
            needs = [needs] if isinstance(needs, str) else needs
            if "always()" in condition:
                running.add(name)
            elif not set(needs) <= running:
                continue
            elif "github." not in condition or evaluate(condition, event):
                running.add(name)
        return running

    def test_main_and_the_label_run_every_job(self) -> None:
        self.assertEqual(self.asked_jobs(PUSH), set(JOBS))
        self.assertEqual(self.asked_jobs(labeled("run-tests")), set(JOBS))

    def test_another_label_runs_no_job_but_the_last(self) -> None:
        for name in ("fable-only", "bug", "run-tests-not", ""):
            self.assertEqual(self.asked_jobs(labeled(name)), {"test"}, name)

    def test_another_label_never_reports_a_check_named_test(self) -> None:
        name = JOBS["test"]["name"]
        self.assertEqual(evaluate(name, PUSH), "test")
        self.assertEqual(evaluate(name, labeled("run-tests")), "test")
        self.assertEqual(evaluate(name, labeled("fable-only")), "no tests asked for")
        # Skipping it instead would be the trap: GitHub counts a skipped required check as passed.
        self.assertEqual(JOBS["test"]["if"], "always()")
        for other, job in JOBS.items():
            if other != "test":
                self.assertNotEqual(job.get("name", other), "test")

    def test_no_run_of_main_is_canceled_and_no_other_label_cancels_an_asked_run(self) -> None:
        group = CI["concurrency"]["group"].removeprefix("ci-")
        newer = {**PUSH, "sha": "0ther"}
        self.assertNotEqual(evaluate(group, PUSH), evaluate(group, newer))
        self.assertEqual(evaluate(group, labeled("run-tests")), 42)
        self.assertEqual(evaluate(group, labeled("fable-only")), "no-tests-8")

    def test_main_takes_every_shard_at_once_and_a_pull_request_six(self) -> None:
        strategy = JOBS["shards"]["strategy"]
        self.assertEqual(evaluate(strategy["max-parallel"], PUSH), CI["env"]["SHARD_COUNT"])
        self.assertEqual(len(strategy["matrix"]["shard"]), CI["env"]["SHARD_COUNT"])
        self.assertEqual(evaluate(strategy["max-parallel"], labeled("run-tests")), 6)
        text = (ROOT / "tools" / "await-merge.sh").read_text()
        self.assertIn("\nPR_SHARDS_AT_ONCE=6\n", text)


NEEDED = tuple(name for name in JOBS if name != "test")


class WhatTestSaysTests(unittest.TestCase):
    def verdict(self, asked: str = "true", docs_only: str = "false", **results: str) -> int:
        step = JOBS["test"]["steps"][0]
        env = {"PATH": os.environ["PATH"], "ASKED": asked, "DOCS_ONLY": docs_only}
        for key, value in step["env"].items():
            job = re.search(r"needs\.([\w-]+)\.result", str(value))
            if job:
                env[key] = results.get(job[1].replace("-", "_"), "success")
        return subprocess.run(["bash", "-c", step["run"]], env=env, capture_output=True, check=False).returncode

    def test_it_waits_for_every_other_job(self) -> None:
        self.assertEqual(sorted(JOBS["test"]["needs"]), sorted(NEEDED))

    def test_green_when_everything_passed(self) -> None:
        self.assertEqual(self.verdict(), 0)

    def test_red_when_any_job_failed_was_canceled_or_was_skipped(self) -> None:
        for job in NEEDED:
            if job == "costs":
                continue
            for result in ("failure", "cancelled", "skipped"):
                got = self.verdict(**{job.replace("-", "_"): result})
                self.assertNotEqual(got, 0, (job, result))

    def test_a_docs_only_change_may_skip_the_game_and_nothing_else(self) -> None:
        skipped = {"game": "skipped", "plan": "skipped", "shards": "skipped", "browser": "skipped"}
        self.assertEqual(self.verdict(docs_only="true", costs="skipped", **skipped), 0)
        self.assertNotEqual(self.verdict(docs_only="true", gates="skipped", **skipped), 0)
        self.assertNotEqual(self.verdict(docs_only="true", shards="failure"), 0)


class LocalRunTests(unittest.TestCase):
    def test_it_has_a_step_for_every_script_ci_runs(self) -> None:
        listed = subprocess.run(
            [ROOT / "tools" / "ci-local.sh", "--list"], capture_output=True, text=True, check=True
        ).stdout
        wanted: dict[str, set[str]] = {}
        for name, job in JOBS.items():
            # classify is asked by the script itself; plan and costs carry timings between runs.
            if name in ("classify", "plan", "costs", "test"):
                continue
            text = "\n".join(str(step.get("run", "")) for step in job["steps"])
            wanted[name] = commands(text)
        action = (ROOT / ".github/actions/web-browser-check/action.yml").read_text()
        steps = yaml.safe_load(action)["runs"]["steps"]
        wanted["browser"] = commands("\n".join(str(step.get("run", "")) for step in steps))
        # What a job repeats of another's: tools/ci-local.sh runs each once.
        repeated = {"game": {"tools/test_cli_help.sh"}, "browser": {"tools/check.sh"}}
        for name, scripts in wanted.items():
            own = "\n".join(line for line in listed.splitlines() if line.startswith(f"{name}: "))
            missing = scripts - commands(own) - repeated.get(name, set())
            missing.discard("tools/lib_suite_costs.sh")
            self.assertEqual(missing, set(), f"{name}: in ci.yml and not in tools/ci-local.sh")


STUB = """#!/usr/bin/env bash
# `gh` for the cases below: answers from files in $STUB, and logs every write.
case "$1 $2" in
    "pr view")
        if [[ "$*" == *" -q "* ]]; then echo true; else cat "$STUB/view.json"; fi ;;
    "pr checks") if [[ -e "$STUB/checks.json" ]]; then cat "$STUB/checks.json"; else echo "[]"; fi ;;
    "pr edit")
        echo "$*" >> "$STUB/writes"
        if [[ "$*" == *--add-label* && -e "$STUB/starts" ]]; then echo 200 > "$STUB/run"; fi ;;
    "pr merge") echo "$*" >> "$STUB/writes" ;;
    "api repos/"*workflows/ci.yml/runs*)
        if [[ -e "$STUB/run" ]]; then echo "$(cat "$STUB/run") https://example.test/run"; fi ;;
    *) exit 1 ;;
esac
"""


def link(run: int) -> str:
    return f"https://github.com/o/r/actions/runs/{run}/job/{run}1"


def check(name: str, conclusion: str, run: int = 5) -> dict[str, str]:
    return {
        "workflowName": "ci",
        "name": name,
        "status": "COMPLETED" if conclusion else "IN_PROGRESS",
        "conclusion": conclusion,
        "detailsUrl": link(run),
    }


GREEN = [check("classify", "SUCCESS"), check("test", "SUCCESS")]
RED = [check("classify", "SUCCESS"), check("test", "FAILURE")]
RUNNING = [check("classify", "SUCCESS"), check("gates", "")]
OTHER_LABEL = [check("classify", "SKIPPED"), check("no tests asked for", "SUCCESS")]


class ToolCase(unittest.TestCase):
    def setUp(self) -> None:
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.stub = Path(folder.name)
        gh = self.stub / "gh"
        gh.write_text(STUB)
        gh.chmod(0o755)
        self.view()

    def view(self, checks: list[dict[str, str]] | None = None, **fields: Any) -> None:
        info: dict[str, Any] = {
            "state": "OPEN",
            "isDraft": False,
            "mergeable": "MERGEABLE",
            "mergeStateStatus": "BLOCKED",
            "headRefOid": "a" * 40,
            "headRefName": "stub-branch",
            "url": "https://example.test/pull/42",
            "autoMergeRequest": {"enabledAt": "2026-12-26T00:00:00Z"},
            "reviewDecision": "APPROVED",
            "statusCheckRollup": checks or [],
        }
        (self.stub / "view.json").write_text(json.dumps({**info, **fields}))

    def checks(self, *rows: tuple[str, str, int]) -> None:
        """What `gh pr checks` lists: a check's name, its bucket and its run."""
        listed = [{"workflow": "ci", "name": n, "bucket": b, "link": link(r)} for n, b, r in rows]
        (self.stub / "checks.json").write_text(json.dumps(listed))

    def run_tool(self, tool: Path, *arguments: str) -> subprocess.CompletedProcess[str]:
        environment = {
            **os.environ,
            "PATH": f"{self.stub}:{os.environ['PATH']}",
            "STUB": str(self.stub),
            "REQUEST_CI_START_WAIT_SECONDS": "0",
            "AWAIT_MERGE_NO_RUN_SECONDS": "0",
        }
        environment.pop("NAPPY_AGENT_ROLE", None)
        return subprocess.run([tool, *arguments], env=environment, capture_output=True, text=True, check=False)

    def writes(self) -> list[str]:
        path = self.stub / "writes"
        return path.read_text().splitlines() if path.exists() else []


class AskingTests(ToolCase):
    def ask(self, *arguments: str) -> subprocess.CompletedProcess[str]:
        return self.run_tool(ROOT / "tools" / "request-ci.sh", *arguments, "42")

    def test_it_puts_the_label_on_and_takes_it_off_again(self) -> None:
        (self.stub / "starts").touch()
        done = self.ask()
        self.assertEqual(done.returncode, 0, done.stderr)
        self.assertEqual(
            self.writes(),
            [
                "pr edit 42 --remove-label run-tests",
                "pr edit 42 --add-label run-tests",
                "pr edit 42 --remove-label run-tests",
            ],
        )
        self.assertIn("https://example.test/run", done.stdout)

    def test_an_ask_that_starts_nothing_fails(self) -> None:
        (self.stub / "run").write_text("100\n")
        done = self.ask()
        self.assertEqual(done.returncode, 1)
        self.assertIn("no run started", done.stderr)

    def test_a_green_or_running_head_is_left_alone(self) -> None:
        for checks in (GREEN, RUNNING):
            self.view(checks)
            self.assertEqual(self.ask().returncode, 0)
        self.assertEqual(self.writes(), [])

    def test_a_red_head_is_asked_for_only_with_again(self) -> None:
        self.view(RED)
        self.assertEqual(self.ask().returncode, 1)
        self.assertEqual(self.writes(), [])
        (self.stub / "starts").touch()
        self.assertEqual(self.ask("--again").returncode, 0)

    def test_a_run_another_label_started_counts_as_none(self) -> None:
        self.view(OTHER_LABEL)
        self.assertIn("would ask", self.ask("--dry-run").stdout)
        self.assertEqual(self.writes(), [])

    def test_another_label_after_a_run_leaves_its_answer(self) -> None:
        later = [check("classify", "SKIPPED", 6), check("no tests asked for", "SUCCESS", 6)]
        self.view(GREEN + later)
        self.assertIn("green", self.ask().stdout)
        self.view(RED + later)
        self.assertIn("red", self.ask().stderr)

    def test_a_newer_run_counts_and_not_the_older_answer(self) -> None:
        self.view([check("classify", "", 6), *GREEN])
        self.assertIn("under way", self.ask().stdout)

    def test_a_canceled_run_that_was_replaced_does_not_count(self) -> None:
        # GitHub keeps both runs' checks on the commit, in no order that tells them apart.
        canceled = [check("shards", "CANCELLED", 4), check("test", "FAILURE", 4)]
        self.view([*GREEN, *canceled])
        self.assertIn("green", self.ask().stdout)
        self.view(canceled)
        self.assertIn("red", self.ask().stderr)

    def test_what_cannot_merge_is_refused(self) -> None:
        for fields in ({"state": "CLOSED"}, {"isDraft": True}, {"mergeable": "CONFLICTING"}):
            self.view(**fields)
            self.assertEqual(self.ask().returncode, 1, fields)
        self.assertEqual(self.writes(), [])

    def test_waiting_looks_at_the_newest_run_alone(self) -> None:
        wait = ROOT / "tools" / "await-merge.sh"
        self.view(RUNNING)
        self.checks(("shards", "cancel", 4), ("shards (1)", "pass", 5), ("test", "pending", 5))
        done = self.run_tool(wait, "--max-poll", "0", "42")
        self.assertNotIn("red check", done.stdout)
        self.checks(("shards", "cancel", 4), ("shards (1)", "fail", 5))
        done = self.run_tool(wait, "--max-poll", "0", "42")
        self.assertIn("#42 red check: shards (1)", done.stdout)

    def test_waiting_names_a_head_nobody_asked_for(self) -> None:
        wait = ROOT / "tools" / "await-merge.sh"
        done = self.run_tool(wait, "--max-poll", "0", "42")
        self.assertEqual(done.returncode, 1)
        self.assertIn("#42 its tests were not asked for on its head", done.stdout)
        self.view(RUNNING)
        done = self.run_tool(wait, "--max-poll", "0", "42")
        self.assertIn("#42 not merged within the cap", done.stdout)


class LandingTests(ToolCase):
    """tools/land-prs.sh, in a small clone whose origin has the pull request's head."""

    def setUp(self) -> None:
        super().setUp()
        origin = self.stub / "origin"
        self.git("init", "--quiet", "--initial-branch=main", str(origin))
        who = ("-c", "user.name=t", "-c", "user.email=t@example.test")
        self.git("-C", str(origin), *who, "commit", "--quiet", "--allow-empty", "-m", "first")
        self.git("-C", str(origin), "update-ref", "refs/pull/42/head", "HEAD")
        clone = self.stub / "clone"
        self.git("clone", "--quiet", str(origin), str(clone))
        (clone / "tools").mkdir()
        for path in (ROOT / "tools").glob("*.sh"):
            target = clone / "tools" / path.name
            target.write_text(path.read_text())
            target.chmod(0o755)
        self.tool = clone / "tools" / "land-prs.sh"

    def git(self, *arguments: str) -> None:
        subprocess.run(["git", *arguments], check=True, capture_output=True)

    def test_landing_asks_for_the_tests_after_auto_merge(self) -> None:
        (self.stub / "starts").touch()
        done = self.run_tool(self.tool, "42")
        self.assertEqual(done.returncode, 0, done.stderr)
        self.assertEqual(self.writes()[0], "pr merge 42 --squash --auto")
        self.assertIn("pr edit 42 --add-label run-tests", self.writes())

    def test_a_canceled_run_that_was_replaced_does_not_stop_it(self) -> None:
        """The case met on #2855: `shards` of the canceled run stays beside `shards (1)` and on."""
        self.view(GREEN, mergeStateStatus="CLEAN")
        self.checks(("shards", "cancel", 4), ("shards (1)", "pass", 5), ("test", "pass", 5))
        done = self.run_tool(self.tool, "42")
        self.assertEqual(done.returncode, 0, done.stderr)
        self.assertEqual(self.writes(), ["pr merge 42 --squash"])

    def test_a_red_newest_run_stops_it_whatever_another_label_started_since(self) -> None:
        self.view(RED)
        self.checks(
            ("shards (1)", "pass", 4),
            ("test", "fail", 5),
            ("classify", "skipping", 6),
            ("no tests asked for", "pass", 6),
        )
        done = self.run_tool(self.tool, "42")
        self.assertEqual(done.returncode, 1)
        self.assertIn("failing check(s)", done.stderr)

    def test_an_unapproved_one_is_not_asked_for(self) -> None:
        self.view(reviewDecision="REVIEW_REQUIRED")
        done = self.run_tool(self.tool, "42")
        self.assertEqual(done.returncode, 0, done.stderr)
        self.assertEqual(self.writes(), ["pr merge 42 --squash --auto"])
        self.assertIn("NOT approved", done.stdout)

    def test_an_ask_that_fails_turns_auto_merge_off(self) -> None:
        done = self.run_tool(self.tool, "42")
        self.assertEqual(done.returncode, 1)
        self.assertIn("pr merge 42 --disable-auto", self.writes())


if __name__ == "__main__":
    unittest.main()
