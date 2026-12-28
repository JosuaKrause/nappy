"""Checks when .github/workflows/ci.yml runs, what its `test` check may say, and who asks for it.

What GitHub itself does (a skipped required check counts as passed, checks belong to one commit)
cannot be tried here; these cases hold the workflow to the shape that is safe under those rules:

- a push to a branch and an opened pull request start nothing; a push to main and the label
  `run-tests` run everything; any other label reports no check named `test`
- `test` passes only when every job that ran passed, and skips count for a change to docs and the new game alone
- the new game's page is skipped only where nothing it is built from changes; a fault of it holds a pull request and
  not a push to main
- the deploy builds each page of the site by the action of the tree it builds, keeps only what passed, hands a page its
  version, commit and channel in one place, and lets the old game hold nothing back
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
from typing import Any, ClassVar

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
        self.assertEqual(
            TRIGGERS,
            {
                "push": {"branches": ["main"]},
                # Its base has to be main: a check stays on the commit when the base is changed.
                "pull_request": {"types": ["labeled"], "branches": ["main"]},
            },
        )

    def test_a_run_says_in_its_title_whether_tests_were_asked_for(self) -> None:
        title = CI["run-name"]
        self.assertEqual(evaluate(title, labeled("run-tests")), "Tests asked for: #42")
        self.assertNotIn("Tests asked for", evaluate(title, labeled("documentation")))
        self.assertEqual(evaluate(title, PUSH).strip(), "")
        tool = (ROOT / "tools" / "request-ci.sh").read_text()
        self.assertIn('startswith("Tests asked for")', tool)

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
        """The jobs an event runs, taking every job as passed and the change as one the Godot game may read."""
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
        for name in ("documentation", "bug", "run-tests-not", ""):
            self.assertEqual(self.asked_jobs(labeled(name)), {"test"}, name)

    def test_another_label_never_reports_a_check_named_test(self) -> None:
        name = JOBS["test"]["name"]
        self.assertEqual(evaluate(name, PUSH), "test")
        self.assertEqual(evaluate(name, labeled("run-tests")), "test")
        self.assertEqual(evaluate(name, labeled("bug")), "no tests asked for")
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
        self.assertEqual(evaluate(group, labeled("bug")), "no-tests-8")

    def test_main_takes_every_shard_at_once_and_a_pull_request_six(self) -> None:
        strategy = JOBS["shards"]["strategy"]
        self.assertEqual(evaluate(strategy["max-parallel"], PUSH), CI["env"]["SHARD_COUNT"])
        self.assertEqual(len(strategy["matrix"]["shard"]), CI["env"]["SHARD_COUNT"])
        self.assertEqual(evaluate(strategy["max-parallel"], labeled("run-tests")), 6)
        text = (ROOT / "tools" / "await-merge.sh").read_text()
        self.assertIn("\nPR_SHARDS_AT_ONCE=6\n", text)


NEEDED = tuple(name for name in JOBS if name != "test")


class WhatTestSaysTests(unittest.TestCase):
    def closing(
        self,
        asked: str = "true",
        skips_old_game: str = "false",
        skips_new_page: str = "false",
        event: str = "pull_request",
        **results: str,
    ) -> subprocess.CompletedProcess[str]:
        step = JOBS["test"]["steps"][0]
        env = {"PATH": os.environ["PATH"], "ASKED": asked, "SKIPS_OLD_GAME": skips_old_game}
        env |= {"SKIPS_NEW_PAGE": skips_new_page, "EVENT": event}
        for key, value in step["env"].items():
            job = re.search(r"needs\.([\w-]+)\.result", str(value))
            if job:
                env[key] = results.get(job[1].replace("-", "_"), "success")
        return subprocess.run(["bash", "-c", step["run"]], env=env, capture_output=True, text=True, check=False)

    def verdict(
        self,
        asked: str = "true",
        skips_old_game: str = "false",
        skips_new_page: str = "false",
        event: str = "pull_request",
        **results: str,
    ) -> int:
        return self.closing(asked, skips_old_game, skips_new_page, event, **results).returncode

    def test_a_run_nobody_asked_for_ends_well_and_says_so(self) -> None:
        skipped = {job.replace("-", "_"): "skipped" for job in NEEDED}
        done = self.closing(asked="false", **skipped)
        self.assertEqual(done.returncode, 0)
        self.assertIn("no tests asked for", done.stdout)
        self.assertNotEqual(self.verdict(asked="true", **skipped), 0)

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

    def test_a_change_the_old_game_does_not_read_may_skip_its_tests_and_nothing_else(self) -> None:
        skipped = {"game": "skipped", "plan": "skipped", "shards": "skipped", "browser": "skipped"}
        self.assertEqual(self.verdict(skips_old_game="true", costs="skipped", **skipped), 0)
        self.assertNotEqual(self.verdict(skips_old_game="true", gates="skipped", **skipped), 0)
        self.assertNotEqual(self.verdict(skips_old_game="true", rust="skipped", **skipped), 0)
        self.assertNotEqual(self.verdict(skips_old_game="true", shards="failure"), 0)

    def test_the_new_games_page_may_be_skipped_where_classify_says_so_and_only_there(self) -> None:
        self.assertEqual(self.verdict(skips_new_page="true", page="skipped"), 0)
        self.assertNotEqual(self.verdict(skips_new_page="false", page="skipped"), 0)
        self.assertNotEqual(self.verdict(skips_old_game="true", page="skipped"), 0)
        self.assertNotEqual(self.verdict(skips_new_page="true", rust="skipped", page="skipped"), 0)
        self.assertEqual(JOBS["page"]["if"], "needs.classify.outputs.skips_new_page != 'true'")
        self.assertEqual(JOBS["classify"]["outputs"]["skips_new_page"], "${{ steps.classify.outputs.skips_new_page }}")

    def test_a_page_that_does_not_pass_holds_a_pull_request_and_not_the_push_the_deploy_waits_for(self) -> None:
        for result in ("failure", "cancelled", "skipped"):
            self.assertNotEqual(self.verdict(page=result), 0, result)
            pushed = self.closing(event="push", page=result)
            self.assertEqual(pushed.returncode, 0, result)
            self.assertIn("::warning::page is", pushed.stdout)
        self.assertNotEqual(self.verdict(event="push", page="failure", shards="failure"), 0)

    def test_the_old_games_jobs_are_skipped_by_that_flag_alone(self) -> None:
        for name in ("game", "plan", "shards", "browser"):
            self.assertEqual(JOBS[name]["if"], "needs.classify.outputs.skips_old_game != 'true'", name)
        self.assertEqual(JOBS["classify"]["outputs"]["skips_old_game"], "${{ steps.classify.outputs.skips_old_game }}")


class DeployTests(unittest.TestCase):
    """What the deploy builds and lays out, from the workflow and the two actions."""

    DEPLOY: dict[str, dict[str, Any]] = yaml.safe_load((WORKFLOWS / "deploy.yml").read_text())["jobs"]
    ACTIONS = ROOT / ".github" / "actions"
    RECIPE = "./.github/actions/web-browser-check"
    PAGE = "./.github/actions/new-page"
    # The three builds of the site, and under which name each is handed to `assemble`.
    BUILDS: ClassVar[dict[str, str]] = {
        "build-release": "site-release",
        "build-old": "site-old",
        "build-main": "site-main",
    }

    def action(self, name: str) -> dict[str, Any]:
        read: dict[str, Any] = yaml.safe_load((self.ACTIONS / name / "action.yml").read_text())
        return read

    def steps(self, job: dict[str, Any]) -> list[str]:
        return [str(step.get("uses", "")) for step in job["steps"]]

    def keeping(self, job: str) -> int:
        """Where `job` hands its build to `assemble`."""
        steps = self.DEPLOY[job]["steps"]
        found = [n for n, step in enumerate(steps) if step.get("with", {}).get("name") == self.BUILDS[job]]
        self.assertEqual(len(found), 1, job)
        return found[0]

    def making(self, job: str) -> dict[str, Any]:
        """The step of `job` that builds its page."""
        step: dict[str, Any] = self.DEPLOY[job]["steps"][self.steps(self.DEPLOY[job]).index(self.RECIPE)]
        return step

    def test_every_build_is_made_by_the_action_of_its_own_tree_and_kept_only_after_it(self) -> None:
        for name in self.BUILDS:
            with self.subTest(name):
                job = self.DEPLOY[name]
                made = self.steps(job).index(self.RECIPE)
                checkout = next(n for n, uses in enumerate(self.steps(job)) if uses.startswith("actions/checkout@"))
                self.assertLess(checkout, made, "a local action is read from what is checked out")
                self.assertGreater(self.keeping(name), made)
                # A step that runs after a failure would keep a page that did not pass.
                self.assertNotIn("continue-on-error", job["steps"][made])
                self.assertNotIn("if", job["steps"][self.keeping(name)])
                self.assertNotIn("continue-on-error", job)

    def test_the_action_takes_a_name_and_a_channel_and_leaves_the_page_in_build_web(self) -> None:
        recipe = self.action("web-browser-check")
        self.assertEqual(list(recipe["inputs"]), ["release-tag", "channel"])
        self.assertEqual(recipe["inputs"]["channel"]["default"], "release")
        steps = recipe["runs"]["steps"]
        self.assertEqual(steps[0]["uses"], self.PAGE)
        self.assertEqual(
            steps[0]["with"],
            {
                "build-name": "${{ inputs.release-tag }}",
                "channel": "${{ inputs.channel }}",
                "pictures": "${{ runner.temp }}/browser-result",
            },
        )
        self.assertIn("cp -R game/target/page/game build/web", steps[1]["run"])
        self.assertIn(self.PAGE, self.steps(JOBS["page"]), "CI builds and tries the page by the same recipe")

    def built_with(self, channel: str) -> dict[str, str]:
        """Runs the page's build step of the action and answers with what the compile was told."""
        steps = self.action("new-page")["runs"]["steps"]
        step = next(s for s in steps if "game.sh page" in s.get("run", ""))
        self.assertEqual(step["env"], {"NAPPY_BUILD": "${{ inputs.build-name }}", "CHANNEL": "${{ inputs.channel }}"})
        with tempfile.TemporaryDirectory() as folder:
            tools = Path(folder) / "tools"
            tools.mkdir()
            (tools / "game.sh").write_text("#!/usr/bin/env bash\nenv | grep '^NAPPY_' > told\n")
            (tools / "game.sh").chmod(0o755)
            # A `git` that says which commit is asked about: the step asks nothing else of it.
            stub = Path(folder) / "git"
            stub.write_text('#!/usr/bin/env bash\n[[ "$*" == "rev-parse --short HEAD" ]] && echo ab12cd3\n')
            stub.chmod(0o755)
            env = {"PATH": f"{folder}:{os.environ['PATH']}", "NAPPY_BUILD": "v0.30.0", "CHANNEL": channel}
            ran = subprocess.run(["bash", "-e", "-c", step["run"]], cwd=folder, env=env, capture_output=True, text=True)
            self.assertEqual(ran.returncode, 0, ran.stderr)
            return dict(line.split("=", 1) for line in (Path(folder) / "told").read_text().splitlines())

    def test_a_page_is_told_its_version_commit_and_channel(self) -> None:
        said = {"NAPPY_BUILD": "v0.30.0", "NAPPY_COMMIT": "ab12cd3"}
        self.assertEqual(self.built_with("rc"), {**said, "NAPPY_CHANNEL": "rc"})
        self.assertEqual(self.built_with(""), said, "no channel is said for a build that is not published")

    def test_main_is_the_candidate_and_the_root_and_the_old_game_are_releases(self) -> None:
        self.assertEqual(self.making("build-main")["with"]["channel"], "rc")
        for name, output in (("build-release", "release"), ("build-old", "old")):
            self.assertEqual(self.making(name)["with"], {"release-tag": f"${{{{ needs.plan.outputs.{output} }}}}"})

    def test_the_old_games_build_is_the_roots_steps_with_its_own_tag(self) -> None:
        def as_the_roots(step: dict[str, Any]) -> str:
            text = json.dumps(step, sort_keys=True)
            text = re.sub(r"outputs\.old\b", "outputs.release", text)
            for old, root in (
                ("outputs.old_commit", "outputs.release_commit"),
                ("site-old", "site-release"),
                ("old-web-browser", "release-web-browser"),
                ("the old game", "the root's release"),
            ):
                text = text.replace(old, root)
            return text

        roots = [json.dumps(step, sort_keys=True) for step in self.DEPLOY["build-release"]["steps"]]
        self.assertEqual([as_the_roots(step) for step in self.DEPLOY["build-old"]["steps"]], roots)

    def test_an_unchanged_tag_is_built_once_and_found_by_either_job(self) -> None:
        for name, output in (("build-release", "release"), ("build-old", "old")):
            commit = f"{output}_commit"
            key = f"site-release-${{{{ needs.plan.outputs.{output} }}}}-${{{{ needs.plan.outputs.{commit} }}}}"
            with self.subTest(name):
                caches = [s for s in self.DEPLOY[name]["steps"] if s.get("uses", "").startswith("actions/cache/")]
                expected = {"path": "${{ runner.temp }}/site-release", "key": key}
                self.assertEqual([c["with"] for c in caches], [expected, expected])

    def test_the_old_game_holds_nothing_back(self) -> None:
        assemble = self.DEPLOY["assemble"]
        self.assertEqual(assemble["needs"], ["plan", "build-release", "build-main", "build-old"])
        self.assertNotIn("build-old", assemble["if"])
        fetch = next(s for s in assemble["steps"] if s.get("with", {}).get("name") == "site-old")
        self.assertEqual(fetch["if"], "needs.build-old.result == 'success'")
        layout = next(s for s in assemble["steps"] if s.get("name") == "Lay out the site")
        self.assertIn(f"--old {fetch['with']['path']}", layout["run"])

    def test_a_tags_deploy_builds_no_page(self) -> None:
        self.assertEqual(self.DEPLOY["plan"]["if"], "github.ref_type == 'branch'")
        for name in self.BUILDS:
            self.assertEqual(self.DEPLOY[name]["needs"], "plan", name)

    def test_every_answer_a_job_reads_of_the_plan_is_one_the_plan_gives_and_checks(self) -> None:
        text = (WORKFLOWS / "deploy.yml").read_text()
        given = set(self.DEPLOY["plan"]["outputs"])
        self.assertEqual(set(re.findall(r"needs\.plan\.outputs\.(\w+)", text)), given)
        checked = next(s["run"] for s in self.DEPLOY["plan"]["steps"] if s.get("id") == "site")
        self.assertEqual(set(re.findall(r"'(\w+)=", checked)), given)


class LocalRunTests(unittest.TestCase):
    def test_every_shard_is_run_once_whatever_the_number_of_lanes(self) -> None:
        with tempfile.TemporaryDirectory() as folder:
            tree = Path(folder)
            for name in ("tools/ci-local.sh", ".github/workflows/ci.yml"):
                (tree / name).parent.mkdir(parents=True, exist_ok=True)
                (tree / name).write_text((ROOT / name).read_text())
            (tree / "tools" / "test.sh").write_text('echo "$2" >> shards\n')
            (tree / "tools" / "check.sh").write_text("")
            (tree / "uv").write_text("#!/bin/sh\n")
            for name in ("tools/ci-local.sh", "tools/test.sh", "tools/check.sh", "uv"):
                (tree / name).chmod(0o755)
            for name in ("tools/test.sh", "tools/check.sh"):
                (tree / name).write_text("#!/usr/bin/env bash\n" + (tree / name).read_text())
            subprocess.run(["git", "init", "--quiet", str(tree)], check=True, capture_output=True)
            done = subprocess.run(
                [tree / "tools" / "ci-local.sh", *["--only", "shards", "--shards", "40", "--jobs", "4", "--pr", "1"]],
                env={**os.environ, "PATH": f"{tree}:{os.environ['PATH']}"},
                capture_output=True,
                text=True,
                check=False,
            )
            self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
            ran = (tree / "shards").read_text().split()
            self.assertEqual(sorted(ran), sorted(f"{i}/40" for i in range(1, 41)))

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
        for name, recipe in (("browser", "web-browser-check"), ("page", "new-page")):
            action = (ROOT / ".github" / "actions" / recipe / "action.yml").read_text()
            steps = yaml.safe_load(action)["runs"]["steps"]
            wanted[name] |= commands("\n".join(str(step.get("run", "")) for step in steps))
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
        if [[ "$*" == *" -q "* ]]; then echo true; exit; fi
        cat "$STUB/view.json"
        echo x >> "$STUB/views"
        if [[ -e "$STUB/merges" && "$(wc -l < "$STUB/views")" -ge 3 ]]; then
            sed 's/"OPEN"/"MERGED"/' "$STUB/view.json" > "$STUB/next" && mv "$STUB/next" "$STUB/view.json"
        fi ;;
    "pr checks") if [[ -e "$STUB/checks.json" ]]; then cat "$STUB/checks.json"; else echo "[]"; fi ;;
    "pr edit")
        echo "$*" >> "$STUB/writes"
        if [[ "$*" == *--add-label* && -e "$STUB/starts" ]]; then echo 200 > "$STUB/run"; fi ;;
    "pr merge") echo "$*" >> "$STUB/writes" ;;
    "api repos/"*workflows/ci.yml/runs*)
        if [[ -e "$STUB/run" ]]; then echo "$(cat "$STUB/run") https://example.test/run"; fi ;;
    "api repos/"*"actions/runs/1/jobs"*) cat "$STUB/history.json" ;;
    "api repos/"*"actions/runs/5/jobs"*) cat "$STUB/jobs.json" ;;
    "api repos/"*"runs?branch=main&"*) echo '{"workflow_runs":[{"id":1,"path":".github/workflows/ci.yml"}]}' ;;
    "api repos/"*"runs?head_sha="*)
        if [[ "$*" == *" -q "* || ! -e "$STUB/jobs.json" ]]; then exit 1; fi
        echo '{"workflow_runs":[{"id":5,"path":".github/workflows/ci.yml"}]}' ;;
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
            "baseRefName": "main",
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
            "AWAIT_MERGE_POLL_SECONDS": "1",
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

    def test_another_label_after_a_run_takes_its_place(self) -> None:
        # GitHub reads a required check in the workflow's newest run alone, and that one has no `test`.
        later = [check("classify", "SKIPPED", 6), check("no tests asked for", "SUCCESS", 6)]
        for earlier in (GREEN, RUNNING, RED):
            self.view(earlier + later)
            self.assertIn("would ask", self.ask("--dry-run").stdout)
        done = self.run_tool(ROOT / "tools" / "await-merge.sh", "--max-poll", "0", "42")
        self.assertIn("#42 a label put on since took the place of the run asked for", done.stdout)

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
        for fields in (
            {"state": "CLOSED"},
            {"isDraft": True},
            {"mergeable": "CONFLICTING"},
            {"baseRefName": "another-branch"},
        ):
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


class WaitingTests(ToolCase):
    """How long tools/await-merge.sh waits, over what a run of ci.yml lists at each point."""

    def setUp(self) -> None:
        super().setUp()
        self.view(RUNNING)
        took = {"classify": 10, "hooks": 160, "cost-table": 100, "gates": 600, "test": 2}
        took |= {f"shards ({i})": 1200 for i in range(1, 13)}
        jobs = [
            {
                "name": name,
                "conclusion": "success",
                "started_at": "2026-12-26T00:00:00Z",
                "completed_at": f"2026-12-26T00:{s // 60:02}:{s % 60:02}Z",
            }
            for name, s in took.items()
        ]
        (self.stub / "history.json").write_text(json.dumps({"jobs": jobs}))

    def jobs(self, *rows: tuple[str, str], started: str | None = None) -> None:
        listed = [
            {"name": n, "status": s, "conclusion": None, "started_at": started, "completed_at": None} for n, s in rows
        ]
        (self.stub / "jobs.json").write_text(json.dumps({"jobs": listed}))

    def wait(self, *arguments: str) -> subprocess.CompletedProcess[str]:
        return self.run_tool(ROOT / "tools" / "await-merge.sh", *arguments, "42")

    def seconds(self) -> int:
        found = re.search(r"\((-?\d+) s from now\)", self.wait("--estimate-only").stdout)
        self.assertIsNotNone(found)
        return int(found[1]) if found else 0

    def test_right_after_the_ask_it_reckons_with_the_shards_to_come(self) -> None:
        self.jobs(("classify", "queued"), ("hooks", "queued"), ("cost-table", "queued"))
        # Twelve of 1200 s, six at once, less the minute it looks early.
        self.assertAlmostEqual(self.seconds(), 2 * 1200 - 60, delta=5)

    def test_the_shards_that_wait_take_turns(self) -> None:
        self.jobs(*((f"shards ({i})", "queued") for i in range(1, 13)))
        self.assertAlmostEqual(self.seconds(), 2 * 1200 - 60, delta=5)
        self.jobs(("shards (12)", "queued"), ("gates", "queued"))
        self.assertAlmostEqual(self.seconds(), 1200 - 60, delta=5)

    def test_a_docs_only_run_waits_for_no_shards(self) -> None:
        self.jobs(("shards", "completed"), ("gates", "queued"))
        self.assertAlmostEqual(self.seconds(), 600 - 60, delta=5)

    def test_it_never_gives_up_on_a_run_with_an_unfinished_job(self) -> None:
        # Long past every estimate, with no time to spare, and merged at the third look.
        self.jobs(("shards (1)", "in_progress"), started="2026-12-25T00:00:00Z")
        (self.stub / "merges").touch()
        done = self.wait("--max-poll", "0")
        self.assertIn("merged #42", done.stdout)
        self.assertEqual(done.returncode, 0, done.stdout)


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

    def test_a_red_newest_run_stops_it_and_says_how_to_ask_again(self) -> None:
        self.view(RED)
        self.checks(("test", "pass", 4), ("test", "fail", 5))
        done = self.run_tool(self.tool, "42")
        self.assertEqual(done.returncode, 1)
        self.assertIn("failing check(s)", done.stderr)
        self.assertIn("tools/request-ci.sh --again 42", done.stderr)

    def test_a_label_put_on_after_the_run_makes_it_ask_again(self) -> None:
        (self.stub / "starts").touch()
        self.view([*GREEN, check("classify", "SKIPPED", 6), check("no tests asked for", "SUCCESS", 6)])
        self.assertEqual(self.run_tool(self.tool, "42").returncode, 0)
        self.assertIn("pr edit 42 --add-label run-tests", self.writes())

    def test_a_pull_request_into_another_branch_is_not_landed(self) -> None:
        self.view(GREEN, baseRefName="another-branch", mergeStateStatus="CLEAN")
        done = self.run_tool(self.tool, "42")
        self.assertEqual(done.returncode, 1)
        self.assertIn("not into main", done.stderr)
        self.assertNotIn("pr merge 42 --squash", self.writes())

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
