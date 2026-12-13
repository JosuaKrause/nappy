#!/usr/bin/env python3
"""Drives a mutation run for the test audit: applies each mutation, runs the suites, reverts.

The audit (.claude/skills/test-audit/SKILL.md, "How a mutation run is driven") settles whether a
test is unique or overlapping by breaking the code it is for and seeing which suites fail. A whole
audit is hundreds of such runs, and it was driven by a hand-written script for each area. This is
that script, once.

The jobs file is a JSON list; a job is one mutation, or a group of independent mutations applied
together (the whole-suite run of survivors is made in groups, with the masking caveat the skill
names: one failure hides another it shares a test with):

  {"id": "p1-cap-off-by-one",
   "file": "src/city/street_network.gd", "old": "<text, once in the file>", "new": "<text>",
   "suites": ["test_street_network", "test_routes_lattice.gd"],
   "then_all": true}

  a group: "edits": [{"file": ..., "old": ..., "new": ...}, ...] in place of file, old and new.
  "suites" are the suites named for the mutation (with or without .gd; a path under tests/ such as
  probes/x.gd is allowed; "all" is every tests/test_*.gd). A job with no edit is a baseline.
  "then_all" runs every suite not named when the named ones all pass, to tell a mutation caught
  elsewhere from one caught by none.

What it does, for each job not yet in the results file (so a run stopped by a time limit resumes):

  1. reverts what an interrupted run left applied (its own marker beside the results file names
     the files), then refuses a worktree with any other tracked change;
  2. checks every old text occurs exactly once, applies the edits, and checks the file still
     parses (a .py file compiles, a .sh file passes bash -n, a .json file loads); a .gd file is not
     parsed here: the runner reports a script that fails to load as a FAIL line, and the job is
     recorded broken after that first suite, never as a kill;
  3. runs each suite alone through the worktree's tools/test.sh (one process per suite, so a
     failure names its suite), one Godot at a time, waiting only for test runs of its own worktree
     and for a second one elsewhere;
  4. reverts the files it changed and checks the worktree is clean again, also when it is killed;
  5. records the outcome and the failing suites and tests.

The outcomes: caught-named (a named suite failed a check), caught-elsewhere (only an unnamed suite
did), caught-by-none (the whole suite passed: a gap, or a survivor to argue), survived-named (the
named suites passed and no whole run was asked for), script-error (the engine reported an error, a
leak or no closing line, with no failed check anywhere), broken (a suite failed to load the mutated
script: not a kill, no other suite is run), unparseable (a .py, .sh or .json file that no longer
parses) and apply-error (the text occurred n times, not once). A suite's failures are the FAIL
lines its baseline run did not have; the baseline of each suite is run first, clean, and kept in
the results.

A FAIL line is read as "FAIL  message" and as "FAIL  <suite>.gd: message". A failure message is cut
to 1500 characters before it is matched to the test function whose string it came from, by plain
substring search and never a regular expression, so a message that is a whole recording
(megabytes) costs nothing. A check in a shared helper names the helper.

Run it on a detached worktree (tools/agent-setup.sh --detach <sha> <name>), never the checkout the
tool lives in or the main checkout: the revert is a git checkout of the files it changed.

  uv run python tools/mutation-run.py --worktree .claude/worktrees/audit-x --jobs jobs.json --results results.json
  uv run python tools/mutation-run.py --worktree W --jobs jobs.json --results results.json --check
"""

from __future__ import annotations

import argparse
import json
import os
import re
import signal
import subprocess
import sys
import time
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parents[1]
MESSAGE_CAP = 1500
STORED_CAP = 300
STORED_FAILS = 40
LOG_KEEP = 100_000
ID_RE = re.compile(r"[A-Za-z0-9_.-]+")
CLOSING_RE = re.compile(r"(\d+) checks, (\d+) failures")
SPEC_RE = re.compile(r"%[-+ 0-9.]*[sdfvxXc%]")
ENGINE_ERRORS = ("SCRIPT ERROR", "Parse Error", "ERROR:")
BASELINE_TIMEOUT_S = 900
TIMEOUT_FLOOR_S = 200
OUTCOMES = (
    "caught-named",
    "caught-elsewhere",
    "caught-by-none",
    "survived-named",
    "script-error",
    "broken",
    "unparseable",
    "apply-error",
)
LOAD_FAILED = "failed to load (parse error or missing script)"
JOB_KEYS = ("id", "file", "old", "new", "edits", "suites", "then_all")
EDIT_KEYS = ("file", "old", "new")

Record = dict[str, Any]


class Refusal(Exception):
    """A reason to stop before or between jobs, printed with exit status 2."""


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        prog="tools/mutation-run.py",
        description=(
            "Applies each mutation of a jobs file in a detached worktree, runs the named suites (and, "
            "asked to, every other suite) alone through its tools/test.sh, reverts, and records which "
            "suites and tests failed. Resumable."
        ),
        epilog=(
            "example: uv run python tools/mutation-run.py --worktree .claude/worktrees/audit-x "
            "--jobs jobs.json --results results.json\n"
            "The jobs file's form, the outcomes and what the run refuses are in this file's docstring "
            "and in .claude/skills/test-audit/SKILL.md."
        ),
        formatter_class=argparse.RawDescriptionHelpFormatter,
    )
    parser.add_argument(
        "--worktree", required=True, help="the linked worktree to mutate and run in (never the main checkout)"
    )
    parser.add_argument("--jobs", required=True, help="the jobs file (JSON list)")
    parser.add_argument("--results", required=True, help="the results file; read to resume, rewritten after each job")
    parser.add_argument("--check", action="store_true", help="validate the jobs against the worktree and run nothing")
    parser.add_argument("--redo", default="", metavar="ID[,ID]", help="run these jobs again although recorded")
    parser.add_argument(
        "--all-catchers", action="store_true", help="a then_all run goes on after the first failing suite"
    )
    parser.add_argument(
        "--max-other", type=int, default=1, metavar="N", help="test runs of other worktrees to run beside (default 1)"
    )
    return parser


# ----------------------------------------------------------------------------- git and files


def git(worktree: Path, *args: str) -> str:
    done = subprocess.run(["git", *args], cwd=worktree, capture_output=True, text=True)
    if done.returncode != 0:
        raise Refusal("git {} failed in {}: {}".format(" ".join(args), worktree, done.stderr.strip()[:300]))
    return done.stdout


def check_worktree(worktree: Path) -> None:
    if not (worktree / "tools" / "test.sh").is_file():
        raise Refusal(f"{worktree} has no tools/test.sh: not a checkout of this project")
    gitdir = Path(git(worktree, "rev-parse", "--absolute-git-dir").strip()).resolve()
    common = Path(git(worktree, "rev-parse", "--git-common-dir").strip())
    common = (common if common.is_absolute() else worktree / common).resolve()
    if gitdir == common:
        raise Refusal(
            f"{worktree} is a main checkout, not a linked worktree; make one with tools/agent-setup.sh --detach"
        )
    if worktree.resolve() == ROOT:
        raise Refusal(f"{worktree} is the checkout this tool lives in; run it on another worktree")


def tracked_changes(worktree: Path) -> list[str]:
    return [
        line for line in git(worktree, "status", "--porcelain", "--untracked-files=no").splitlines() if line.strip()
    ]


def revert(worktree: Path, files: list[str]) -> None:
    if files:
        git(worktree, "checkout", "--", *files)
    left = tracked_changes(worktree)
    if left:
        raise Refusal("the worktree is not clean after the revert: {}".format("; ".join(left[:5])))


def write_json(path: Path, data: Any) -> None:
    scratch = path.with_name(path.name + ".tmp")
    scratch.write_text(json.dumps(data, indent=1) + "\n")
    scratch.replace(path)


# ----------------------------------------------------------------------------- jobs


def all_suites(worktree: Path) -> list[str]:
    return sorted(p.name for p in (worktree / "tests").glob("test_*.gd"))


def suite_name(worktree: Path, name: str) -> str:
    suite = name if name.endswith(".gd") else name + ".gd"
    if not (worktree / "tests" / suite).is_file():
        raise Refusal(f"no suite tests/{suite}")
    return suite


def load_jobs(worktree: Path, path: Path) -> list[Record]:
    try:
        raw = json.loads(path.read_text())
    except (OSError, ValueError) as error:
        raise Refusal(f"cannot read the jobs file {path}: {error}") from error
    if not isinstance(raw, list):
        raise Refusal("the jobs file is not a JSON list")
    jobs: list[Record] = []
    seen: set[str] = set()
    for item in raw:
        if not isinstance(item, dict) or not isinstance(item.get("id"), str) or not ID_RE.fullmatch(item["id"]):
            raise Refusal(f"a job needs an id of letters, digits, _ . - : {str(item)[:100]}")
        jid: str = item["id"]
        if jid in seen:
            raise Refusal(f"job id {jid} occurs twice")
        seen.add(jid)
        unknown = sorted(set(item) - set(JOB_KEYS))
        if unknown:
            raise Refusal(f"job {jid}: unknown key {', '.join(unknown)} (the keys are {', '.join(JOB_KEYS)})")
        edits = item.get("edits")
        if edits is None:
            single = [k for k in EDIT_KEYS if k in item]
            if single and len(single) != len(EDIT_KEYS):
                missing = [k for k in EDIT_KEYS if k not in item]
                raise Refusal(f"job {jid}: a mutation needs file, old and new; missing {', '.join(missing)}")
            edits = [{k: item[k] for k in EDIT_KEYS}] if single else []
        elif any(k in item for k in EDIT_KEYS) or not isinstance(edits, list):
            raise Refusal(f"job {jid}: edits is a list and stands in place of file, old and new")
        if (
            "suites" in item
            and item["suites"] != "all"
            and not (isinstance(item["suites"], list) and all(isinstance(n, str) for n in item["suites"]))
        ):
            raise Refusal(f'job {jid}: suites is a list of suite names or "all"')
        if not isinstance(item.get("then_all", False), bool):
            raise Refusal(f"job {jid}: then_all is true or false")
        for edit in edits:
            if not isinstance(edit, dict) or set(edit) != set(EDIT_KEYS):
                raise Refusal(f"job {jid}: an edit has exactly the keys file, old and new")
            if (
                not all(isinstance(edit.get(k), str) for k in EDIT_KEYS)
                or not edit["old"]
                or edit["old"] == edit["new"]
            ):
                raise Refusal(f"job {jid}: an edit needs file, a non-empty old text and a different new text")
            if Path(edit["file"]).is_absolute() or ".." in Path(edit["file"]).parts:
                raise Refusal("job {}: {} is not a path inside the worktree".format(jid, edit["file"]))
            if not (worktree / edit["file"]).is_file():
                raise Refusal("job {}: no file {}".format(jid, edit["file"]))
            git(worktree, "ls-files", "--error-unmatch", edit["file"])
        names = item.get("suites", [])
        suites = all_suites(worktree) if names == "all" else [suite_name(worktree, n) for n in names]
        then_all = bool(item.get("then_all", False))
        if not suites and not then_all:
            raise Refusal(f"job {jid} names no suite and asks for no whole run")
        jobs.append({"id": jid, "edits": edits, "suites": suites, "then_all": then_all})
    return jobs


def apply_edits(worktree: Path, edits: list[Record]) -> tuple[dict[str, str], str]:
    """Returns the new text of each file and, when an old text does not occur once, a message."""
    texts: dict[str, str] = {}
    for edit in edits:
        text = texts.get(edit["file"], (worktree / edit["file"]).read_text())
        count = text.count(edit["old"])
        if count != 1:
            return {}, f"the old text of an edit to {edit['file']} occurs {count} times, not once"
        texts[edit["file"]] = text.replace(edit["old"], edit["new"], 1)
    return texts, ""


def parse_problem(worktree: Path, name: str, text: str) -> str:
    """What is wrong with a file that should still parse, or the empty string."""
    if name.endswith(".py"):
        try:
            compile(text, name, "exec")
        except SyntaxError as error:
            return f"{name}: {error}"
    elif name.endswith(".json"):
        try:
            json.loads(text)
        except ValueError as error:
            return f"{name}: {error}"
    elif name.endswith(".sh"):
        done = subprocess.run(["bash", "-n"], input=text, capture_output=True, text=True)
        if done.returncode != 0:
            return f"{name}: {done.stderr.strip()[:300]}"
    return ""


# ----------------------------------------------------------------------------- attribution


class Attribution:
    """Maps a failure message to the function of a suite whose string it came from."""

    def __init__(self, worktree: Path) -> None:
        self.worktree = worktree
        self.cache: dict[str, list[tuple[int, list[str], str]]] = {}

    def strings(self, suite: str) -> list[tuple[int, list[str], str]]:
        if suite not in self.cache:
            found: list[tuple[int, list[str], str]] = []
            func = "?"
            for line in (self.worktree / "tests" / suite).read_text(errors="replace").splitlines():
                head = re.match(r"^(?:static )?func (\w+)", line)
                if head:
                    func = head.group(1)
                for literal in re.findall(r'"((?:[^"\\]|\\.)*)"', line[:2000]):
                    parts = [p for p in SPEC_RE.split(literal) if p]
                    size = sum(len(p) for p in parts)
                    if size >= 6:
                        found.append((size, parts, func))
            found.sort(key=lambda entry: -entry[0])
            self.cache[suite] = found
        return self.cache[suite]

    def function_of(self, suite: str, message: str) -> str:
        """The function whose string the message is, from its first MESSAGE_CAP characters.

        A string matches when every fixed part of it occurs in order. A message that was cut may
        have lost the parts after the cut, so a second pass accepts a string whose first part
        opens the message, which is how a message that is a whole recording still names its check.
        """
        cut = len(message) > MESSAGE_CAP
        message = message[:MESSAGE_CAP]
        for _, parts, func in self.strings(suite):
            at = 0
            for part in parts:
                at = message.find(part, at)
                if at < 0:
                    break
                at += len(part)
            else:
                return func
        if cut:
            for _, parts, func in self.strings(suite):
                if message.startswith(parts[0]):
                    return func
        return "?"


# ----------------------------------------------------------------------------- running


def wait_for_runs(worktree: Path, max_other: int) -> None:
    """Waits while a test run of this worktree is alive, or more than max_other of others are."""
    own = {str(worktree), str(worktree.resolve())}
    announced = False
    while True:
        listing = subprocess.run(["ps", "-axo", "pid=,command="], capture_output=True, text=True).stdout
        mine = other = 0
        for line in listing.splitlines():
            if "tests/tests.tscn" in line and "--headless" in line and "tools/test.sh" not in line:
                if any((f"--path {o} ") in line + " " for o in own):
                    mine += 1
                else:
                    other += 1
        if mine == 0 and other <= max_other:
            return
        if not announced:
            print(f"waiting: {mine} test run(s) of this worktree, {other} elsewhere", flush=True)
            announced = True
        time.sleep(10)


def kill_group(proc: subprocess.Popen[bytes]) -> None:
    """Ends the run's whole process group (test.sh and the engine under it), TERM first."""
    for sig in (signal.SIGTERM, signal.SIGKILL):
        try:
            os.killpg(proc.pid, sig)
        except ProcessLookupError:
            return
        try:
            proc.wait(timeout=5)
            return
        except subprocess.TimeoutExpired:
            continue


def run_suite(worktree: Path, suite: str, log: Path, timeout: int, max_other: int) -> Record:
    wait_for_runs(worktree, max_other)
    log.parent.mkdir(parents=True, exist_ok=True)
    started = time.time()
    timed_out = False
    with log.open("wb") as sink:
        proc = subprocess.Popen(
            [str(worktree / "tools" / "test.sh"), suite],
            cwd=worktree,
            stdout=sink,
            stderr=subprocess.STDOUT,
            start_new_session=True,
        )
        try:
            code: int | None = proc.wait(timeout=timeout)
        except subprocess.TimeoutExpired:
            timed_out = True
            code = None
            kill_group(proc)
        except BaseException:
            kill_group(proc)
            raise
    record = read_log(log)
    record.update(exit=code, timed_out=timed_out, wall=round(time.time() - started))
    trim_log(log)
    return record


def strip_suite(message: str) -> str:
    """A FAIL line's message without a leading "<suite>.gd: ", which the runner may put there."""
    head, sep, _ = message[:120].partition(".gd: ")
    return message[len(head) + len(sep) :] if sep and re.fullmatch(r"[\w/]+", head) else message


def read_log(log: Path) -> Record:
    """The FAIL lines, engine errors and closing line of a run's output, line by line and bounded."""
    fails: list[str] = []
    errors: list[str] = []
    closing: tuple[int, int] | None = None
    leaked = False
    with log.open("rb") as source:
        for raw in source:
            line = raw[: MESSAGE_CAP + 8].decode(errors="replace").rstrip("\n")
            if line.startswith("FAIL  "):
                fails.append(strip_suite(line[6 : 7 + MESSAGE_CAP]))
            elif any(mark in line for mark in ENGINE_ERRORS):
                if len(errors) < 6:
                    errors.append(line[:STORED_CAP])
            elif len(line) < 64 and (m := CLOSING_RE.fullmatch(line)):
                closing = (int(m.group(1)), int(m.group(2)))
            if "leaked" in line[:300] or "still in use at exit" in line[:300]:
                leaked = True
    return {
        "fails": fails,
        "errors": errors,
        "checks": closing[0] if closing else None,
        "finished": closing is not None,
        "leak": leaked,
    }


def trim_log(log: Path) -> None:
    data = log.read_bytes()
    if len(data) > 2 * LOG_KEEP:
        log.write_bytes(data[:LOG_KEEP] + b"\n[... %d bytes cut ...]\n" % (len(data) - 2 * LOG_KEEP) + data[-LOG_KEEP:])


def judge(run: Record, baseline_fails: set[str]) -> Record:
    new = [f for f in run["fails"] if f not in baseline_fails]
    errored = (run["exit"] != 0 or not run["finished"] or run["timed_out"]) and not new
    if any(LOAD_FAILED in f for f in new):
        return {"verdict": "broken", "new_fails": new}
    return {"verdict": "fail" if new else ("error" if errored else "pass"), "new_fails": new}


class Driver:
    def __init__(self, args: argparse.Namespace) -> None:
        self.worktree = Path(args.worktree).resolve()
        self.results_path = Path(args.results)
        self.logs = self.results_path.with_name(self.results_path.name + ".logs")
        self.marker = self.results_path.with_name(self.results_path.name + ".applied")
        self.all_catchers: bool = args.all_catchers
        self.max_other: int = args.max_other
        self.attribution = Attribution(self.worktree)
        self.results: Record = {"baseline": {}, "jobs": {}}
        if self.results_path.exists():
            self.results = json.loads(self.results_path.read_text())

    def save(self) -> None:
        write_json(self.results_path, self.results)

    def start_clean(self) -> None:
        if self.marker.exists():
            revert(self.worktree, json.loads(self.marker.read_text()))
            self.marker.unlink()
        left = tracked_changes(self.worktree)
        if left:
            raise Refusal("the worktree has tracked changes this run did not make: {}".format("; ".join(left[:5])))

    def timeout_for(self, suite: str) -> int:
        base = self.results["baseline"].get(suite)
        return max(TIMEOUT_FLOOR_S, int(base["wall"]) * 4 + 60) if base else BASELINE_TIMEOUT_S

    def baselines(self, suites: list[str]) -> None:
        for suite in suites:
            if suite in self.results["baseline"]:
                continue
            run = run_suite(
                self.worktree, suite, self.logs / (f"baseline--{suite}.log"), BASELINE_TIMEOUT_S, self.max_other
            )
            judged = judge(run, set())
            # A baseline that fails checks is allowed (its FAIL lines are subtracted); one with no
            # check failure that still errored, hung or left no closing line says nothing.
            if judged["verdict"] in ("error", "broken"):
                raise Refusal(
                    "the baseline of {} is broken (exit {}, finished {}, errors {})".format(
                        suite, run["exit"], run["finished"], run["errors"][:2]
                    )
                )
            self.results["baseline"][suite] = {"wall": run["wall"], "checks": run["checks"], "fails": run["fails"]}
            self.save()
            print(
                f"baseline {suite}: {run['checks']} checks, {len(run['fails'])} failures, {run['wall']}s",
                flush=True,
            )

    def one_suite(self, job_id: str, suite: str) -> Record:
        base = self.results["baseline"][suite]
        run = run_suite(
            self.worktree, suite, self.logs / (f"{job_id}--{suite}.log"), self.timeout_for(suite), self.max_other
        )
        judged = judge(run, set(base["fails"]))
        funcs = (
            []
            if judged["verdict"] == "broken"
            else sorted({self.attribution.function_of(suite, m) for m in judged["new_fails"]})
        )
        return {
            "verdict": judged["verdict"],
            "wall": run["wall"],
            "checks": run["checks"],
            "n_fails": len(judged["new_fails"]),
            "fails": [m[:STORED_CAP] for m in judged["new_fails"][:STORED_FAILS]],
            "funcs": funcs,
            "errors": run["errors"],
            "timed_out": run["timed_out"],
            "leak": run["leak"],
        }

    def do_job(self, job: Record) -> Record:
        record: Record = {"edits": [e["file"] for e in job["edits"]], "named": {}, "elsewhere": {}}
        texts, problem = apply_edits(self.worktree, job["edits"])
        if problem:
            record.update(outcome="apply-error", detail=problem)
            return record
        for name, text in texts.items():
            bad = parse_problem(self.worktree, name, text)
            if bad:
                record.update(outcome="unparseable", detail=bad)
                return record
        named = list(job["suites"])
        self.baselines(named + ([s for s in all_suites(self.worktree) if s not in named] if job["then_all"] else []))
        files = sorted(texts)
        write_json(self.marker, files)
        try:
            for name, text in texts.items():
                (self.worktree / name).write_text(text)
            for suite in named:
                record["named"][suite] = self.one_suite(job["id"], suite)
                if record["named"][suite]["verdict"] == "broken":
                    break
            failed = any(r["verdict"] in ("fail", "broken") for r in record["named"].values())
            if job["then_all"] and not failed:
                for suite in [s for s in all_suites(self.worktree) if s not in named]:
                    record["elsewhere"][suite] = self.one_suite(job["id"], suite)
                    if record["elsewhere"][suite]["verdict"] == "fail" and not self.all_catchers:
                        break
        finally:
            revert(self.worktree, files)
            self.marker.unlink(missing_ok=True)
        verdicts = [r["verdict"] for r in [*record["named"].values(), *record["elsewhere"].values()]]
        if "broken" in verdicts:
            record["outcome"] = "broken"
        elif any(r["verdict"] == "fail" for r in record["named"].values()):
            record["outcome"] = "caught-named"
        elif any(r["verdict"] == "fail" for r in record["elsewhere"].values()):
            record["outcome"] = "caught-elsewhere"
        elif "error" in verdicts:
            record["outcome"] = "script-error"
        elif job["then_all"]:
            record["outcome"] = "caught-by-none"
        else:
            record["outcome"] = "survived-named"
        catchers = {
            s: r["funcs"] for s, r in {**record["named"], **record["elsewhere"]}.items() if r["verdict"] == "fail"
        }
        record["caught_by"] = catchers
        return record

    def run(self, jobs: list[Record], redo: set[str]) -> None:
        self.start_clean()
        todo = [j for j in jobs if j["id"] not in self.results["jobs"] or j["id"] in redo]
        print(f"{len(todo)} job(s) to run, {len(jobs) - len(todo)} already recorded", flush=True)
        for job in todo:
            started = time.time()
            self.results["jobs"][job["id"]] = record = self.do_job(job)
            record["wall"] = round(time.time() - started)
            self.save()
            print("{}: {} {}".format(job["id"], record["outcome"], sorted(record.get("caught_by", {}))), flush=True)
        if tracked_changes(self.worktree):
            raise Refusal("the worktree is not clean at the end of the run")


def check_jobs(worktree: Path, jobs: list[Record]) -> int:
    bad = 0
    for job in jobs:
        texts, problem = apply_edits(worktree, job["edits"])
        for name, text in texts.items():
            problem = problem or parse_problem(worktree, name, text)
        print("{}: {}".format(job["id"], problem or "ok"))
        bad += bool(problem)
    return 1 if bad else 0


def main(argv: list[str]) -> int:
    args = build_parser().parse_args(argv)
    if args.max_other < 0:
        build_parser().error("--max-other wants 0 or more")
    try:
        worktree = Path(args.worktree).resolve()
        if not worktree.is_dir():
            raise Refusal(f"{worktree} is not a directory")
        check_worktree(worktree)
        jobs = load_jobs(worktree, Path(args.jobs))
        redo = {i for i in args.redo.split(",") if i}
        if redo - {j["id"] for j in jobs}:
            raise Refusal(
                "--redo names a job the jobs file lacks: {}".format(", ".join(sorted(redo - {j["id"] for j in jobs})))
            )
        if args.check:
            return check_jobs(worktree, jobs)
        signal.signal(signal.SIGTERM, lambda *_: sys.exit(143))
        Driver(args).run(jobs, redo)
    except Refusal as refusal:
        print(f"tools/mutation-run.py: {refusal}", file=sys.stderr)
        return 2
    except KeyboardInterrupt:
        print(
            "tools/mutation-run.py: interrupted; the run's process group is ended and the worktree reverted",
            file=sys.stderr,
        )
        return 130
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
