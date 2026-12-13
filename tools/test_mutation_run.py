"""tools/mutation-run.py against a scratch repository with a stub tools/test.sh, never the game's suites."""

import json
import os
import signal
import subprocess
import sys
import tempfile
import time
import unittest
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parents[1]
TOOL = ROOT / "tools" / "mutation-run.py"

STUB_TEST_SH = """#!/usr/bin/env bash
# A stand-in for tools/test.sh: the suite named as $1 fails when src/thing.gd holds its marker.
echo "$1" >> "$MUTATION_STUB_LOG"
echo "-- $1  1 ms"
echo
fail() { echo "FAIL  $1"; echo; echo "3 checks, 1 failures"; exit 1; }
if [ "$1" = test_thing.gd ] && grep -q 'return 2' src/*.gd; then fail "thing returns 2 (got 2, want 1)"; fi
if [ "$1" = test_thing.gd ] && grep -q 'return 5' src/*.gd; then
    printf 'FAIL  thing returns 5 (got %s)\\n' "$(head -c 3000000 /dev/zero | tr '\\0' 'x')"
    echo "3 checks, 1 failures"; exit 1
fi
if [ "$1" = test_thing.gd ] && grep -q 'return 7' src/*.gd; then
    echo "-- test_thing.gd  LOAD FAIL"; echo "SCRIPT ERROR: Parse Error: nope"
    echo "FAIL  res://tests/test_thing.gd failed to load (parse error or missing script)"
    echo "0 checks, 1 failures"; exit 1
fi
if [ "$1" = test_thing.gd ] && grep -q 'return 8' src/*.gd; then
    fail "test_thing.gd: thing returns 8 (got 8, want 1)"
fi
if [ "$1" = test_thing.gd ] && grep -q 'return 9' src/*.gd; then
    sleep 300 & echo "$$ $!" >> "$MUTATION_STUB_PIDS"; wait
fi
if [ "$1" = test_other.gd ] && grep -q 'return 3' src/*.gd; then fail "other saw 3 (got 3)"; fi
if [ "$1" = test_other.gd ] && grep -q 'return 6' src/*.gd; then
    echo "SCRIPT ERROR: boom"; echo "3 checks, 0 failures"; exit 1
fi
echo "3 checks, 0 failures"
"""

SUITE = """extends RefCounted

func test_returns(t: TestRunner) -> void:
	t.check(Thing.value() == 1, "thing returns %d (got %d, want 1)" % [1, 1])
"""


def run(*args: str, env: dict[str, str] | None = None) -> subprocess.CompletedProcess[str]:
    return subprocess.run(
        [sys.executable, str(TOOL), *args],
        capture_output=True,
        text=True,
        env={**os.environ, **(env or {})},
        timeout=120,
    )


class Scratch:
    """A repository with a linked worktree holding the stub runner and two suites."""

    def __init__(self, base: Path) -> None:
        self.main = base / "main"
        self.worktree = base / "wt"
        self.main.mkdir()
        self.git(self.main, "init", "-q")
        for name, text in (
            ("src/thing.gd", "func value():\n\treturn 1\n\treturn 1\n"),
            ("src/once.gd", "func value():\n\treturn 1\n"),
            ("tools/test.sh", STUB_TEST_SH),
            ("tools/helper.sh", "echo hello\n"),
            ("tests/test_thing.gd", SUITE),
            ("tests/test_other.gd", SUITE),
        ):
            path = self.main / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(text)
        (self.main / "tools" / "test.sh").chmod(0o755)
        self.git(self.main, "add", "-A")
        self.git(self.main, "commit", "-q", "-m", "c")
        self.git(self.main, "worktree", "add", "-q", "--detach", str(self.worktree))
        self.log = base / "runs.log"
        self.log.write_text("")
        self.results = base / "results.json"
        self.jobs = base / "jobs.json"

    @staticmethod
    def git(cwd: Path, *args: str) -> str:
        env = ["-c", "user.name=t", "-c", "user.email=t@example.com", "-c", "commit.gpgsign=false"]
        return subprocess.run(["git", *env, *args], cwd=cwd, check=True, capture_output=True, text=True).stdout

    def mutate(self, jobs: list[dict[str, Any]], *flags: str) -> subprocess.CompletedProcess[str]:
        self.jobs.write_text(json.dumps(jobs))
        common = ["--worktree", str(self.worktree), "--jobs", str(self.jobs), "--results", str(self.results)]
        return run(*common, "--max-other", "99", *flags, env={"MUTATION_STUB_LOG": str(self.log)})

    def record(self, job: str) -> dict[str, Any]:
        data: dict[str, Any] = json.loads(self.results.read_text())
        record: dict[str, Any] = data["jobs"][job]
        return record

    def runs(self) -> list[str]:
        return self.log.read_text().split()

    def clean(self) -> bool:
        return self.git(self.worktree, "status", "--porcelain", "--untracked-files=no") == ""


def job(jid: str, new: str, suites: list[str], **more: Any) -> dict[str, Any]:
    return {"id": jid, "file": "src/once.gd", "old": "return 1", "new": new, "suites": suites, **more}


class MutationRunTests(unittest.TestCase):
    def setUp(self) -> None:
        scratch = tempfile.TemporaryDirectory(prefix="mutation-run-test-")
        self.addCleanup(scratch.cleanup)
        self.s = Scratch(Path(scratch.name))

    def test_a_mutation_a_named_suite_fails_is_caught_named_and_reverted(self) -> None:
        done = self.s.mutate([job("m1", "return 2", ["test_thing"])])
        self.assertEqual(done.returncode, 0, done.stderr)
        record = self.s.record("m1")
        self.assertEqual(record["outcome"], "caught-named")
        self.assertEqual(record["caught_by"], {"test_thing.gd": ["test_returns"]})
        self.assertTrue(self.s.clean())
        self.assertIn("return 1", (self.s.worktree / "src/once.gd").read_text())

    def test_a_mutation_only_an_unnamed_suite_fails_is_caught_elsewhere(self) -> None:
        self.s.mutate([job("m2", "return 3", ["test_thing"], then_all=True)])
        record = self.s.record("m2")
        self.assertEqual(record["outcome"], "caught-elsewhere")
        self.assertEqual(list(record["caught_by"]), ["test_other.gd"])

    def test_a_mutation_no_suite_fails_is_caught_by_none_and_not_without_the_whole_run(self) -> None:
        self.s.mutate([job("m3", "return 4", ["test_thing"], then_all=True), job("m4", "return 4", ["test_thing"])])
        self.assertEqual(self.s.record("m3")["outcome"], "caught-by-none")
        self.assertEqual(self.s.record("m4")["outcome"], "survived-named")

    def test_an_engine_error_without_a_failed_check_is_a_script_error(self) -> None:
        self.s.mutate([job("m5", "return 6", ["test_thing"], then_all=True)])
        self.assertEqual(self.s.record("m5")["outcome"], "script-error")

    def test_an_old_text_that_is_not_there_once_is_an_apply_error_and_nothing_is_written(self) -> None:
        self.s.mutate(
            [{"id": "twice", "file": "src/thing.gd", "old": "return 1", "new": "return 2", "suites": ["test_thing"]}]
        )
        self.assertEqual(self.s.record("twice")["outcome"], "apply-error")
        self.assertTrue(self.s.clean())
        self.assertEqual(self.s.runs(), [], "nothing ran")

    def test_a_file_that_no_longer_parses_is_unparseable_and_no_suite_runs(self) -> None:
        self.s.mutate(
            [{"id": "sh", "file": "tools/helper.sh", "old": "echo hello", "new": "if then", "suites": ["test_thing"]}]
        )
        self.assertEqual(self.s.record("sh")["outcome"], "unparseable")
        self.assertEqual(self.s.runs(), [])

    def test_a_group_of_edits_is_applied_together(self) -> None:
        edits = [
            {"file": "src/once.gd", "old": "return 1", "new": "return 2"},
            {"file": "tools/helper.sh", "old": "hello", "new": "bye"},
        ]
        self.s.mutate([{"id": "g", "edits": edits, "suites": ["test_thing"]}])
        self.assertEqual(self.s.record("g")["edits"], ["src/once.gd", "tools/helper.sh"])
        self.assertTrue(self.s.clean())

    def test_a_run_resumes_and_skips_the_jobs_it_recorded(self) -> None:
        jobs = [job("a", "return 2", ["test_thing"])]
        self.s.mutate(jobs)
        before = self.s.runs()
        self.s.mutate([*jobs, job("b", "return 4", ["test_thing"])])
        self.assertEqual(self.s.runs()[len(before) :], ["test_thing.gd"], "one run, for b; no baseline again")
        self.assertEqual(self.s.mutate(jobs, "--redo", "a").returncode, 0)
        self.assertEqual(self.s.runs()[len(before) + 1 :], ["test_thing.gd"], "redo ran a again")

    def test_a_mutation_left_applied_by_a_stopped_run_is_reverted_at_the_start(self) -> None:
        once = self.s.worktree / "src/once.gd"
        once.write_text("func value():\n\treturn 2\n")
        Path(str(self.s.results) + ".applied").write_text(json.dumps(["src/once.gd"]))
        done = self.s.mutate([job("m1", "return 2", ["test_thing"])])
        self.assertEqual(done.returncode, 0, done.stderr)
        self.assertEqual(self.s.record("m1")["outcome"], "caught-named", "the old text was found again")
        self.assertTrue(self.s.clean())

    def test_a_change_the_run_did_not_make_is_refused_and_left_alone(self) -> None:
        once = self.s.worktree / "src/once.gd"
        once.write_text("someone else's\n")
        done = self.s.mutate([job("m1", "return 2", ["test_thing"])])
        self.assertEqual(done.returncode, 2)
        self.assertEqual(once.read_text(), "someone else's\n")
        self.assertEqual(self.s.runs(), [])

    def test_a_main_checkout_is_refused(self) -> None:
        self.s.jobs.write_text("[]")
        done = run("--worktree", str(self.s.main), "--jobs", str(self.s.jobs), "--results", str(self.s.results))
        self.assertEqual(done.returncode, 2)
        self.assertIn("main checkout", done.stderr)

    def test_a_failure_message_of_megabytes_is_cut_before_it_is_matched(self) -> None:
        started = time.time()
        self.s.mutate([job("big", "return 5", ["test_thing"])])
        self.assertLess(time.time() - started, 60)
        record = self.s.record("big")["named"]["test_thing.gd"]
        self.assertEqual(record["funcs"], ["test_returns"])
        self.assertLessEqual(len(record["fails"][0]), 300)

    def test_a_script_that_fails_to_load_is_broken_not_a_kill_and_ends_the_job(self) -> None:
        self.s.mutate([job("load", "return 7", ["test_thing", "test_other"], then_all=True)])
        record = self.s.record("load")
        self.assertEqual(record["outcome"], "broken")
        self.assertEqual(record["caught_by"], {})
        self.assertEqual(list(record["named"]), ["test_thing.gd"], "no later suite ran")
        self.assertEqual(self.s.runs().count("test_other.gd"), 1, "only its baseline")
        self.assertTrue(self.s.clean())

    def test_a_fail_line_with_the_suite_before_the_message_is_attributed_the_same(self) -> None:
        self.s.mutate([job("pre", "return 8", ["test_thing"])])
        self.assertEqual(self.s.record("pre")["caught_by"], {"test_thing.gd": ["test_returns"]})

    def interrupt(self, sig: signal.Signals) -> subprocess.Popen[str]:
        pids = self.s.log.with_name("pids.txt")
        self.s.jobs.write_text(json.dumps([job("slow", "return 9", ["test_thing"])]))
        proc = subprocess.Popen(
            [
                sys.executable,
                str(TOOL),
                "--worktree",
                str(self.s.worktree),
                "--jobs",
                str(self.s.jobs),
                "--results",
                str(self.s.results),
                "--max-other",
                "99",
            ],
            env={**os.environ, "MUTATION_STUB_LOG": str(self.s.log), "MUTATION_STUB_PIDS": str(pids)},
            stderr=subprocess.PIPE,
            text=True,
        )
        deadline = time.time() + 60
        while not (pids.exists() and pids.read_text().strip()) and time.time() < deadline:
            time.sleep(0.1)
        self.assertTrue(pids.exists(), "the slow suite started")
        proc.send_signal(sig)
        _, err = proc.communicate(timeout=60)
        self.assertNotIn("Traceback", err)
        for pid in (int(p) for p in pids.read_text().split()):
            with self.assertRaises(ProcessLookupError, msg=f"process {pid} still alive"):
                for _ in range(50):
                    os.kill(pid, 0)
                    time.sleep(0.1)
        self.assertTrue(self.s.clean())
        self.assertIn("return 1", (self.s.worktree / "src/once.gd").read_text())
        self.assertNotIn("slow", json.loads(self.s.results.read_text())["jobs"])
        return proc

    def test_sigint_ends_the_run_group_reverts_and_prints_no_traceback(self) -> None:
        self.assertEqual(self.interrupt(signal.SIGINT).returncode, 130)

    def test_sigterm_ends_the_run_group_and_reverts(self) -> None:
        self.assertEqual(self.interrupt(signal.SIGTERM).returncode, 143)

    def test_a_jobs_file_with_a_missing_field_or_unknown_key_is_refused_before_any_run(self) -> None:
        cases: dict[str, dict[str, Any]] = {
            "typo": {
                "id": "typo",
                "file": "src/once.gd",
                "old": "return 1",
                "new": "x",
                "suites": ["test_thing"],
                "then-all": True,
            },
            "half": {"id": "half", "file": "src/once.gd", "suites": ["test_thing"]},
            "editkey": {
                "id": "editkey",
                "edits": [{"file": "src/once.gd", "old": "return 1", "nwe": "x"}],
                "suites": ["test_thing"],
            },
        }
        for name, bad in cases.items():
            done = self.s.mutate([job("fine", "return 2", ["test_thing"]), bad])
            self.assertEqual(done.returncode, 2, name)
            self.assertIn(f"job {name}:", done.stderr)
            self.assertNotIn("Traceback", done.stderr)
            self.assertEqual(self.s.runs(), [], name)
            self.assertTrue(self.s.clean())

    def test_check_validates_the_jobs_and_runs_nothing(self) -> None:
        done = self.s.mutate(
            [
                job("ok", "return 2", ["test_thing"]),
                {"id": "bad", "file": "src/thing.gd", "old": "return 1", "new": "x", "suites": ["test_thing"]},
            ],
            "--check",
        )
        self.assertEqual(done.returncode, 1)
        self.assertIn("ok: ok", done.stdout)
        self.assertIn("bad: the old text", done.stdout)
        self.assertEqual(self.s.runs(), [])
        self.assertFalse(self.s.results.exists())

    def test_help_and_an_unknown_flag_do_no_work(self) -> None:
        helped = run("--help")
        self.assertEqual(helped.returncode, 0)
        self.assertIn("usage:", helped.stdout)
        for bad in (["--bogus"], ["stray"], ["--worktree"]):
            refused = run(*bad)
            self.assertEqual(refused.returncode, 2, bad)
            self.assertIn("usage:", refused.stderr)


if __name__ == "__main__":
    unittest.main()
