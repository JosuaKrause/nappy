"""Checks when .github/workflows/ci.yml runs, what its `test` check may say, and who asks for it.

What GitHub itself does (a skipped required check counts as passed, checks belong to one commit)
cannot be tried here; these cases hold the workflow to the shape that is safe under those rules:

- a push to a branch and an opened pull request start nothing; a push to main and the label
  `run-tests` run everything; any other label reports no check named `test`
- `test` passes only when every job that ran passed, and skips count for a change to docs and the new game alone
- the new game's page is skipped only where nothing it is built from changes; a fault of it holds a pull request and a
  push to main alike, and it is built by the action and with the channel the deploy builds main with
- the deploy builds each page of the site by the action of the tree it builds, keeps only what passed, hands a page its
  version, commit and channel in one place, lets the old game hold nothing back, and publishes a push that only moves
  the root whatever main's tests came to
- the job `rust` runs in two legs that hold each of its checks once between them
- main takes twelve shards at once and is never canceled by a newer commit, a pull request six
- tools/ci-local.sh has a step for every script CI runs
- tools/request-ci.sh asks, or leaves alone, as the head stands; tools/land-prs.sh asks by itself;
  tools/await-merge.sh names a head nobody asked for
"""

from __future__ import annotations

import copy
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
        skipped = {"game": "skipped", "plan": "skipped", "shards": "skipped"}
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

    def test_a_page_that_does_not_pass_holds_a_pull_request_and_the_push_the_deploy_waits_for(self) -> None:
        for event in ("pull_request", "push"):
            for result in ("failure", "cancelled", "skipped"):
                closed = self.closing(event=event, page=result)
                self.assertNotEqual(closed.returncode, 0, (event, result))
                self.assertIn(f"FAILED: page is {result}", closed.stderr)

    def test_the_old_games_jobs_are_skipped_by_that_flag_alone(self) -> None:
        for name in ("game", "plan", "shards"):
            self.assertEqual(JOBS[name]["if"], "needs.classify.outputs.skips_old_game != 'true'", name)
        self.assertEqual(JOBS["classify"]["outputs"]["skips_old_game"], "${{ steps.classify.outputs.skips_old_game }}")


def rust_faults(jobs: dict[str, dict[str, Any]]) -> list[str]:
    """What the legs of `rust` leave out between them or run twice, and whether `test` would miss one of them."""
    job = jobs["rust"]
    halves = [leg["half"] for leg in job["strategy"]["matrix"]["include"]]
    ran: dict[str, list[str]] = {}
    for step in job["steps"]:
        if "run" not in step:
            continue
        condition = step.get("if")
        for half in halves:
            if condition is None or condition == f"matrix.half == '{half}'":
                ran.setdefault(step["run"], []).append(half)
    wanted = {
        "./tools/game.sh check": ["check"],
        "./tools/test_game.sh": ["breaks-and-bake"],
        "./tools/bake-atlases.sh --test-without-godot": ["breaks-and-bake"],
        "./tools/bake-atlases.sh --without-godot && ./tools/bake-atlases.sh --without-godot --check": [
            "breaks-and-bake"
        ],
    }
    faults = [f"{command}: in {ran.get(command, [])}" for command, legs in wanted.items() if ran.get(command) != legs]
    faults += [f"{command}: a step this list does not know" for command in ran if command not in wanted]
    # A leg is no job of its own to `needs`: `test` sees every leg through the job's one result, or none of them.
    if "rust" not in jobs["test"]["needs"]:
        faults.append("test does not wait for rust")
    if "needs.rust.result" not in str(jobs["test"]["steps"][0]["env"]):
        faults.append("test does not read what rust came to")
    if "continue-on-error" in job or any("continue-on-error" in step for step in job["steps"]):
        faults.append("a failure in rust is let by")
    return faults


class RustLegTests(unittest.TestCase):
    """The new game's checks run in two legs of one job, side by side."""

    def test_the_two_legs_hold_every_check_once_and_test_waits_for_both(self) -> None:
        self.assertEqual(rust_faults(JOBS), [])

    def test_a_planted_fault_is_noticed(self) -> None:
        for command in ("./tools/game.sh check", "./tools/test_game.sh"):
            jobs = copy.deepcopy(JOBS)
            jobs["rust"]["steps"] = [step for step in jobs["rust"]["steps"] if step.get("run") != command]
            self.assertNotEqual(rust_faults(jobs), [], f"{command} left out")
        jobs = copy.deepcopy(JOBS)
        next(step for step in jobs["rust"]["steps"] if "if" in step)["if"] = "matrix.half == 'chek'"
        self.assertNotEqual(rust_faults(jobs), [], "a step no leg runs")
        jobs = copy.deepcopy(JOBS)
        del jobs["rust"]["strategy"]["matrix"]["include"][1]
        self.assertNotEqual(rust_faults(jobs), [], "a leg left out")
        jobs = copy.deepcopy(JOBS)
        jobs["test"]["needs"].remove("rust")
        self.assertNotEqual(rust_faults(jobs), [], "test does not wait")

    def test_each_leg_checks_out_the_folders_its_steps_read(self) -> None:
        legs = {leg["half"]: leg["checkout"].split() for leg in JOBS["rust"]["strategy"]["matrix"]["include"]}
        for folders in legs.values():
            self.assertLessEqual({"art", "assets/atlases", "game", "tools"}, set(folders))
        # The tests of the crates that lay a scene run with the whole check alone.
        self.assertIn("scene-recipes", legs["check"])
        self.assertEqual(JOBS["rust"]["steps"][0]["with"]["sparse-checkout"], "${{ matrix.checkout }}")


class DeployTests(unittest.TestCase):
    """What the deploy builds and lays out: the workflow and the two actions read as data, and the steps that decide
    something run against stubs. Each job is held by itself, since two jobs that are wrong alike look alike."""

    WORKFLOW: dict[Any, Any] = yaml.safe_load((WORKFLOWS / "deploy.yml").read_text())
    DEPLOY: dict[str, dict[str, Any]] = WORKFLOW["jobs"]
    # The workflow that keeps the release before built, apart from the deploy.
    KEEPING: dict[Any, Any] = yaml.safe_load((WORKFLOWS / "keep-release-before.yml").read_text())
    ACTIONS = ROOT / ".github" / "actions"
    RECIPE = "./.github/actions/web-browser-check"
    PAGE = "./.github/actions/new-page"
    # Each job that builds a page: the plan's name of its tag, the channel it passes, the word its cache's key begins
    # with and the folder the build waits in.
    TAGS: ClassVar[dict[str, tuple[str, str | None, str, str]]] = {
        "build-release": ("release", None, "site-release", "site-release"),
        "build-before": ("before", None, "site-release", "site-release"),
        "build-old": ("old", "rc", "site-old", "site-old"),
    }
    # What the site is made of: the job, the name it hands its build over under, where `assemble` puts it and by which
    # word the layout takes it.
    PLACES: ClassVar[list[tuple[str, str, str, str]]] = [
        ("build-release", "site-release", "build/release", "--release"),
        ("build-main", "site-main", "build/main", "--main"),
        ("build-old", "site-old", "build/old", "--old"),
    ]

    def action(self, name: str) -> dict[str, Any]:
        read: dict[str, Any] = yaml.safe_load((self.ACTIONS / name / "action.yml").read_text())
        return read

    def job(self, name: str) -> dict[str, Any]:
        found: dict[str, Any] = (self.KEEPING["jobs"] if name == "build-before" else self.DEPLOY)[name]
        return found

    def step(self, job: str, uses: str) -> dict[str, Any]:
        found = [s for s in self.job(job)["steps"] if s.get("uses", "").startswith(uses)]
        self.assertEqual(len(found), 1, f"{job}: {uses}")
        step: dict[str, Any] = found[0]
        return step

    def named(self, job: str, name: str) -> dict[str, Any]:
        step: dict[str, Any] = next(s for s in self.job(job)["steps"] if s.get("name") == name)
        return step

    def test_each_job_of_a_tag_builds_that_tags_commit_and_no_other(self) -> None:
        for job, (output, channel, key, folder) in self.TAGS.items():
            with self.subTest(job):
                tag = f"${{{{ needs.plan.outputs.{output} }}}}"
                commit = f"${{{{ needs.plan.outputs.{output}_commit }}}}"
                self.assertEqual(self.step(job, "actions/checkout@")["with"]["ref"], commit)
                expected = {"release-tag": tag} if channel is None else {"release-tag": tag, "channel": channel}
                self.assertEqual(self.step(job, self.RECIPE)["with"], expected)
                where = {"path": f"${{{{ runner.temp }}}}/{folder}", "key": f"{key}-{tag}-{commit}"}
                self.assertEqual(self.step(job, "actions/cache/restore@")["with"], where)
                self.assertEqual(self.step(job, "actions/cache/save@")["with"], where)
                copied = self.named(job, "Set the build aside for the cache")["run"]
                self.assertEqual(copied, f'cp -R build/web "$RUNNER_TEMP/{folder}"')

    def test_main_is_built_from_the_pushed_commit_as_the_candidate(self) -> None:
        self.assertEqual(self.step("build-main", "actions/checkout@")["with"]["ref"], "${{ github.sha }}")
        self.assertEqual(
            self.step("build-main", self.RECIPE)["with"],
            {"release-tag": "${{ needs.plan.outputs.main }}", "channel": "rc"},
        )
        self.assertEqual(self.named("build-main", "Keep browser verification evidence")["if"], "always()")
        kept = self.named("build-main", "Keep main's build for the site")
        self.assertEqual((kept["with"]["name"], kept["with"]["path"]), ("site-main", "build/web"))

    def test_every_build_is_kept_only_after_the_action_passed_it(self) -> None:
        for job in [*self.TAGS, "build-main"]:
            with self.subTest(job):
                steps = self.job(job)["steps"]
                made = steps.index(self.step(job, self.RECIPE))
                self.assertLess(steps.index(self.step(job, "actions/checkout@")), made, "the action is the tree's")
                self.assertNotIn("continue-on-error", steps[made])
                self.assertNotIn("continue-on-error", self.job(job))
                # A tag's tree is checked out and built where its build is not cached, and only there.
                missed = "steps.cached.outputs.cache-hit != 'true'" if job in self.TAGS else None
                if job in self.TAGS:
                    self.assertEqual(self.step(job, "actions/cache/restore@")["id"], "cached")
                for uses in ("actions/checkout@", self.RECIPE):
                    self.assertEqual(self.step(job, uses).get("if"), missed, uses)
                # A step that runs after a failure would keep a page that did not pass.
                for step in steps[made + 1 :]:
                    if step.get("name") != "Keep browser verification evidence":
                        self.assertIn(step.get("if"), (None, "steps.cached.outputs.cache-hit != 'true'"), step)

    def test_each_address_is_laid_out_from_the_build_of_its_own_job(self) -> None:
        layout = self.named("assemble", "Lay out the site")["run"]
        downloads = [s for s in self.DEPLOY["assemble"]["steps"] if "download-artifact" in s.get("uses", "")]
        self.assertEqual(len(downloads), len(self.PLACES))
        for job, artifact, path, word in self.PLACES:
            with self.subTest(job):
                handed = [s for s in self.DEPLOY[job]["steps"] if s.get("with", {}).get("name") == artifact]
                self.assertEqual(len(handed), 1)
                fetch = next(s for s in downloads if s["with"]["name"] == artifact)
                self.assertEqual(fetch["with"]["path"], path)
                self.assertRegex(layout, rf"{word} {path}(\s|\))")
        self.assertEqual(self.step("assemble", "actions/upload-pages-artifact@")["with"]["path"], "build/site")

    def laid_out(self, main: str, moved: str) -> list[str]:
        """Runs the step that lays out the site with a `uv` that writes down what it was called with."""
        step = self.named("assemble", "Lay out the site")
        self.assertEqual(
            step["env"],
            {"MAIN_BUILD": "${{ needs.build-main.result }}", "ROOT_MOVED": "${{ needs.plan.outputs.root_moved }}"},
        )
        with tempfile.TemporaryDirectory() as folder:
            stub = Path(folder) / "uv"
            stub.write_text('#!/usr/bin/env bash\nprintf "%s\\n" "$@" > called\n')
            stub.chmod(0o755)
            env = {
                "PATH": f"{folder}:{os.environ['PATH']}",
                "MAIN_BUILD": main,
                "ROOT_MOVED": moved,
                "GITHUB_STEP_SUMMARY": str(Path(folder) / "summary"),
            }
            ran = subprocess.run(["bash", "-e", "-c", step["run"]], cwd=folder, env=env, capture_output=True, text=True)
            self.assertEqual(ran.returncode, 0, ran.stderr)
            return (Path(folder) / "called").read_text().split()

    def test_the_layout_is_told_what_mains_build_came_to_and_whether_the_root_moved(self) -> None:
        called = self.laid_out("failure", "true")
        self.assertEqual(called[called.index("--main-build") + 1], "failure")
        self.assertIn("--root-moved", called)
        self.assertNotIn("--root-moved", self.laid_out("success", "false"))

    def test_the_root_is_published_whatever_main_and_the_old_game_came_to(self) -> None:
        assemble, deploy = self.DEPLOY["assemble"], self.DEPLOY["deploy"]
        self.assertEqual(assemble["needs"], ["plan", "build-release", "build-main", "build-old"])
        self.assertEqual(assemble["if"], "${{ !cancelled() && needs.build-release.result == 'success' }}")
        self.assertEqual(deploy["if"], "${{ !cancelled() && needs.assemble.result == 'success' }}")
        for job, artifact in (("build-main", "site-main"), ("build-old", "site-old")):
            fetch = next(s for s in assemble["steps"] if s.get("with", {}).get("name") == artifact)
            self.assertEqual(fetch["if"], f"needs.{job}.result == 'success'")

    def test_which_job_runs_when(self) -> None:
        self.assertEqual(self.DEPLOY["plan"]["if"], "github.ref_type == 'branch'")
        for job in [*self.TAGS, "build-main"]:
            self.assertEqual(self.job(job)["needs"], "plan", job)
        self.assertNotIn("if", self.DEPLOY["build-release"])
        self.assertNotIn("if", self.DEPLOY["build-main"])
        self.assertEqual(self.job("build-before")["if"], "needs.plan.outputs.before != ''")
        self.assertEqual(self.DEPLOY["build-old"]["if"], "needs.plan.outputs.old != ''")

    def test_keeping_the_release_before_makes_no_deploy_wait(self) -> None:
        self.assertNotIn("build-before", self.DEPLOY, "a deploy's run lasts until the last of its jobs has ended")
        self.assertEqual(self.KEEPING[True], {"push": {"branches": ["main"]}})
        self.assertEqual(self.KEEPING["concurrency"], {"group": "keep-release-before", "cancel-in-progress": False})
        self.assertEqual(self.KEEPING["permissions"], {"contents": "read"})
        self.assertEqual(sorted(self.KEEPING["jobs"]), ["build-before", "plan"])

    def test_the_release_before_is_asked_about_the_pushed_commit_and_handed_to_its_build(self) -> None:
        plan = self.KEEPING["jobs"]["plan"]
        self.assertEqual(plan["steps"][0]["with"], {"filter": "blob:none", "fetch-depth": 0, "fetch-tags": True})
        given = plan["outputs"]
        self.assertEqual(given, {name: f"${{{{ steps.site.outputs.{name} }}}}" for name in ("before", "before_commit")})
        text = (WORKFLOWS / "keep-release-before.yml").read_text()
        self.assertEqual(set(re.findall(r"needs\.plan\.outputs\.(\w+)", text)), set(given))
        step = next(s for s in plan["steps"] if s.get("id") == "site")
        with tempfile.TemporaryDirectory() as folder:
            uv = Path(folder) / "uv"
            uv.write_text(
                '#!/usr/bin/env bash\necho "$@" > asked\n'
                "printf 'release=v0.30.0\\nbefore=v0.29.2\\nbefore_commit=abc\\nold=x\\n'\n"
            )
            uv.chmod(0o755)
            env = {
                "PATH": f"{folder}:{os.environ['PATH']}",
                "RUNNER_TEMP": folder,
                "GITHUB_SHA": "c0mm17",
                "GITHUB_OUTPUT": str(Path(folder) / "output"),
            }
            ran = subprocess.run(["bash", "-e", "-c", step["run"]], cwd=folder, env=env, capture_output=True, text=True)
            self.assertEqual(ran.returncode, 0, ran.stderr)
            self.assertIn("tools/release-tags.py site --main c0mm17", (Path(folder) / "asked").read_text())
            self.assertEqual((Path(folder) / "output").read_text(), "before=v0.29.2\nbefore_commit=abc\n")

    def test_deploys_wait_for_each_other_and_may_read_and_publish_what_they_must(self) -> None:
        self.assertEqual(
            self.WORKFLOW["concurrency"],
            {"group": "${{ github.ref_type == 'tag' && github.ref || 'pages' }}", "cancel-in-progress": False},
        )
        self.assertEqual(self.DEPLOY["plan"]["permissions"], {"contents": "read", "deployments": "read"})
        self.assertEqual(self.DEPLOY["deploy"]["permissions"], {"pages": "write", "id-token": "write"})

    def test_the_plan_is_asked_about_the_pushed_commit_and_the_last_published_one(self) -> None:
        read = self.named("plan", "Read what the site publishes")
        self.assertEqual(read["env"], {"SINCE": "${{ steps.published.outputs.since }}"})
        self.assertIn('release-tags.py site --main "$GITHUB_SHA" --since "$SINCE"', read["run"])

    def test_every_answer_a_job_reads_of_the_plan_is_the_one_of_that_name_and_is_checked(self) -> None:
        text = (WORKFLOWS / "deploy.yml").read_text()
        given = self.DEPLOY["plan"]["outputs"]
        self.assertEqual(given, {name: f"${{{{ steps.site.outputs.{name} }}}}" for name in given})
        self.assertEqual(set(re.findall(r"needs\.plan\.outputs\.(\w+)", text)), set(given))
        checked = self.named("plan", "Read what the site publishes")["run"]
        self.assertEqual(set(re.findall(r"'(\w+)=", checked)), set(given))

    def planned(self, old: str) -> tuple[int, str]:
        """Runs the plan's last step on an answer with `old` as the old game's tag; its exit and its summary."""
        read = self.named("plan", "Read what the site publishes")
        commit = "a" * 40
        answer = (
            f"release=v0.30.0\\nrelease_commit={commit}\\nbefore=\\nbefore_commit=\\nold={old}\\n"
            f"old_commit={commit if old else ''}\\nmain=v0.30.0\\nroot_moved=false\\n"
        )
        with tempfile.TemporaryDirectory() as folder:
            stub = Path(folder) / "uv"
            stub.write_text(f"#!/usr/bin/env bash\nprintf '{answer}'\n")
            stub.chmod(0o755)
            env = {
                "PATH": f"{folder}:{os.environ['PATH']}",
                "RUNNER_TEMP": folder,
                "SINCE": "none",
                "GITHUB_SHA": commit,
                "GITHUB_STEP_SUMMARY": str(Path(folder) / "summary"),
                "GITHUB_OUTPUT": str(Path(folder) / "output"),
            }
            ran = subprocess.run(["bash", "-e", "-c", read["run"]], cwd=folder, env=env, capture_output=True, text=True)
            summary = Path(folder) / "summary"
            return ran.returncode, summary.read_text() if summary.exists() else ""

    def test_a_missing_old_game_is_said_and_stops_nothing(self) -> None:
        self.assertEqual(self.planned("last-godot"), (0, ""))
        code, said = self.planned("")
        self.assertEqual(code, 0)
        self.assertIn("/old/ is left out", said)

    def verified(self, conclusion: str, only_the_root: bool, ref_type: str = "branch") -> int:
        """Runs `verify`'s step with a `gh` that answers for a commit whose test check came to `conclusion`."""
        step = self.DEPLOY["verify"]["steps"][0]
        state = "success" if conclusion == "success" else "failure"
        sha = "a" * 40
        with tempfile.TemporaryDirectory() as folder:
            gh = Path(folder) / "gh"
            gh.write_text(
                "#!/usr/bin/env bash\n"
                'case "$2" in\n'
                # It answers for the pushed commit alone: a step that asks about another gets nothing.
                f"  */workflows/ci.yml/runs?head_sha={sha}*) echo completed ;;\n"
                f"  */commits/{sha}/check-runs*) echo {state} ;;\n"
                f"  */commits/{sha}) echo {str(only_the_root).lower()} ;;\n"
                "  *) exit 1 ;;\n"
                "esac\n"
            )
            gh.chmod(0o755)
            env = {
                "PATH": f"{folder}:{os.environ['PATH']}",
                "GITHUB_REF_TYPE": ref_type,
                "GITHUB_REPOSITORY": "o/r",
                "GITHUB_SHA": sha,
            }
            ran = subprocess.run(["bash", "-e", "-c", step["run"]], cwd=folder, env=env, capture_output=True, text=True)
            return ran.returncode

    def test_a_red_main_publishes_nothing_but_a_push_that_only_moves_the_root(self) -> None:
        self.assertEqual(self.verified("success", only_the_root=False), 0)
        self.assertEqual(self.verified("failure", only_the_root=False), 1)
        self.assertEqual(self.verified("failure", only_the_root=True), 0)
        self.assertEqual(self.verified("failure", only_the_root=True, ref_type="tag"), 1, "a release is never red")
        run = self.DEPLOY["verify"]["steps"][0]["run"]
        self.assertIn("""--jq '[.files[].filename] == ["tools/root-release.txt"]'""", run)

    def test_the_action_takes_a_name_and_a_channel_and_leaves_the_page_in_build_web(self) -> None:
        recipe = self.action("web-browser-check")
        self.assertEqual(list(recipe["inputs"]), ["release-tag", "channel"])
        self.assertEqual(recipe["inputs"]["channel"]["default"], "release")
        steps = recipe["runs"]["steps"]
        self.assertEqual(len(steps), 2)
        self.assertEqual(steps[0]["uses"], self.PAGE)
        self.assertEqual(
            steps[0]["with"],
            {
                "build-name": "${{ inputs.release-tag }}",
                "channel": "${{ inputs.channel }}",
                "pictures": "${{ runner.temp }}/browser-result",
            },
        )
        self.assertEqual(steps[1]["run"].split("\n")[:3], ["mkdir -p build", "rm -rf build/web",
                                                           "cp -R game/target/page/game build/web"])  # fmt: skip

    def test_ci_tries_the_page_as_the_deploy_builds_main(self) -> None:
        tried = [s for s in JOBS["page"]["steps"] if s.get("uses") == self.RECIPE]
        self.assertEqual(len(tried), 1, "CI builds by the same action")
        self.assertEqual(tried[0]["with"]["channel"], self.step("build-main", self.RECIPE)["with"]["channel"])

    def test_the_page_is_built_then_played_then_closed_and_opened_again(self) -> None:
        steps = [s for s in self.action("new-page")["runs"]["steps"] if "run" in s]
        for step, script in zip(steps, ("game.sh page", "page/try.mjs", "page/kept.mjs"), strict=True):
            self.assertIn(script, step["run"])
            self.assertNotIn("if", step)
            self.assertNotIn("continue-on-error", step)
        for step in steps[1:]:
            self.assertEqual(step["env"], {"PICTURES": "${{ inputs.pictures }}"})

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
        for recipe in ("web-browser-check", "new-page"):
            action = (ROOT / ".github" / "actions" / recipe / "action.yml").read_text()
            steps = yaml.safe_load(action)["runs"]["steps"]
            wanted["page"] |= commands("\n".join(str(step.get("run", "")) for step in steps))
        # What a job repeats of another's: tools/ci-local.sh runs each once.
        repeated = {"game": {"tools/test_cli_help.sh"}}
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
