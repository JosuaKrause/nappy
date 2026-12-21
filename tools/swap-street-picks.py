#!/usr/bin/env python3
"""Tries every pick of a street's direction under `src/` the wrong way round, and records what noticed.

The streets' arithmetic is one object, `StreetLattice` (`src/city/street_lattice.gd`), which answers
for the streets running up the screen and for those running across. A reader picks one of the two:
`up()` or `across()`, `streets(vertical)` or `cross_streets(vertical)`. While both directions are the
same width a wrong pick changes nothing a test can see, so the set of picks that a test holds is
measured, not read: this swaps one pick at a time in a scratch copy of the tree (`up` and `across`,
`streets` and `cross_streets`), runs the suites that lay streets of two widths, puts the line back,
and writes a row for the pick.

A pick is a call of `up()`, `across()`, `streets(...)` or `cross_streets(...)` on a lattice, found as
text: a receiver whose name holds `lattice` (`_map.lattice()`, `lattice`, `_lattice`,
`drafted_lattice()`) and then the call, with `streets` and `cross_streets` taking an argument. A
comment and a string are not read, and the lattice's own two files (`street_lattice.gd`,
`street_section.gd`) are left out. What it cannot see: a lattice held under a name without
`lattice` in it, a receiver on the line before its call, and a pick through `Tuning`.

Which suites run is worked out, not listed: the suites that stand on a lattice of two widths, that
is every `tests/test_*.gd` that calls `Lattices.seven_up_six_across()`,
`Lattices.the_players_streets()` or `StreetLattice.new(` itself, or that names a helper under
`tests/` that does (`tests/lattices.gd`, which makes the first two, is not one of them: its other
helpers hand out the game's own lattice, which every suite that lays a city asks), since on the
game's own lattice both directions are one number and no suite can tell the picks apart. They run
shortest first, by the time of each one's baseline run in the scratch copy (the cost table's row
where there is no baseline yet), one suite to a Godot process, and the first to fail ends the pick.
`--suites` prints the list and how it was made.

Each run is one Godot process of one suite. The first run goes through `tools/test.sh`, which bakes the
atlases and imports the scratch copy once; every other run starts the engine on the test scene itself
(`--engine`), since the runner's import pass costs about as much as a small suite and a swapped `.gd`
file needs no import. `--full-runner` sends every run through `tools/test.sh` instead, which also fails
a leak at exit. The scratch copy belongs on a fast disk: the engine's start there is several times
slower across WSL's mount of a Windows drive. `--out` keeps the rows and the logs apart from it.

A row is one JSON line in the results file: the file, the line, the text as it stands and as swapped,
the result (`caught by <suite>`, `nothing noticed`, `does not run`, `engine error in <suite>`,
`timed out in <suite>`, or `marked by hand`) and the seconds it took. A run stopped by a limit
resumes: a pick whose row is already there is skipped, so a row made before the tree changed is only
made again by a fresh folder or `--redo`; the table reads the last row of each pick. The scratch copy
is made from the files git tracks, with an `override.cfg` of its own so that its runs keep a `user://`
folder apart from the player's and the checkout's; it is brought up to date with the tree, tests
included, on every run, and a folder that holds anything else and is not such a copy is refused. The
pick's file is put back after every run and also when the run is killed, and the copy is compared with
the tree at the end. A pick's line in the copy that is not the pick's text is refused.

A pick whose swap does not compile, or changes nothing by construction (a sum over both), is marked
by hand in the marks file (`--marks`): `{"file": ..., "text": <the line, stripped>, "reason": ...}`.

  uv run python tools/swap-street-picks.py --list
  uv run python tools/swap-street-picks.py --suites
  uv run python tools/swap-street-picks.py --scratch /path/to/copy --out /path/to/out --files src/crowd/crowd.gd
  uv run python tools/swap-street-picks.py --scratch /path/to/copy --out /path/to/out --table
"""

from __future__ import annotations

import argparse
import json
import os
import re
import shutil
import signal
import subprocess
import sys
import time
from dataclasses import dataclass
from pathlib import Path
from types import FrameType
from typing import Any

sys.path.insert(0, str(Path(__file__).resolve().parent))

from check_closure_writers import strip_code
from lib_platform import godot_binary, machine_environment

ROOT = Path(__file__).resolve().parent.parent

OWN_FILES = ("src/city/street_lattice.gd", "src/city/street_section.gd")
SWAPPED = {"up": "across", "across": "up", "streets": "cross_streets", "cross_streets": "streets"}
PICK = re.compile(r"\b\w*lattice\w*(?:\(\))?[ \t]*\.[ \t]*(up|across|streets|cross_streets)[ \t]*\(([ \t]*)(\)?)")
TWO_WIDTHS = ("seven_up_six_across(", "the_players_streets(", "StreetLattice.new(")
MAKER = "tests/lattices.gd"
HELPER_ROOT = "tests"
COSTS = "tests/suite_costs.txt"
DEFAULT_COST_MS = 5000
SUITE_TIMEOUT_S = 900
FAIL_CAP = 160
CLOSING = re.compile(r"(\d+) checks, (\d+) failures")
ENGINE_ERRORS = ("SCRIPT ERROR", "Parse Error", "ERROR:")
LOAD_FAILED = "failed to load"
SCRATCH_OVERRIDE = (
    "; Written by tools/swap-street-picks.py: the scratch copy's runs keep their own user:// folder.\n"
    "[application]\n\n"
    "config/use_custom_user_dir=true\n"
    'config/custom_user_dir_name="Nappy-swap-street-picks-scratch"\n'
)
MARKER = ".swap-street-picks-ready"
SWAPPING = ".swap-street-picks-swapping"

Row = dict[str, Any]


@dataclass(frozen=True)
class Pick:
    """One pick: where it stands and what it is swapped for."""

    file: str
    line: int
    column: int
    name: str
    text: str

    @property
    def swapped_name(self) -> str:
        return SWAPPED[self.name]

    @property
    def key(self) -> str:
        return f"{self.file}:{self.line}:{self.column}"

    def swapped_line(self, raw: str) -> str:
        """`raw`, the pick's whole line, with this pick's name put the other way round."""
        return raw[: self.column] + self.swapped_name + raw[self.column + len(self.name) :]

    def swapped_text(self, raw: str) -> str:
        return self.swapped_line(raw).strip()


# ----------------------------------------------------------------------------- finding picks


def picks_in(rel: str, text: str) -> list[Pick]:
    """Every pick in the text of the file `rel`, in order of line and column."""
    found: list[Pick] = []
    for number, raw in enumerate(text.splitlines(), start=1):
        code = strip_code(raw)
        for match in PICK.finditer(code):
            name = match.group(1)
            asks_nothing = match.group(3) == ")" and not match.group(2).strip("\t ")
            if (name in ("up", "across")) != asks_nothing:
                continue
            found.append(Pick(rel, number, match.start(1), name, raw.strip()))
    return found


def find_picks(root: Path, files: list[str] | None = None) -> list[Pick]:
    """Every pick under `root/src`, the lattice's own files left out, or in `files` alone."""
    found: list[Pick] = []
    for path in sorted((root / "src").rglob("*.gd")):
        rel = path.relative_to(root).as_posix()
        if rel in OWN_FILES or (files is not None and rel not in files):
            continue
        found.extend(picks_in(rel, path.read_text(encoding="utf-8")))
    return found


# ----------------------------------------------------------------------------- the suites


def suites_on_two_widths(root: Path) -> list[str]:
    """The suites that stand on a lattice of two widths, by file name, in alphabetical order."""
    tests = root / HELPER_ROOT
    files = {
        p: p.read_text(encoding="utf-8") for p in sorted(tests.rglob("*.gd")) if p.relative_to(root).as_posix() != MAKER
    }
    helpers: list[str] = []
    for path, text in files.items():
        if not path.name.startswith("test_") and any(mark in text for mark in TWO_WIDTHS):
            classname = re.search(r"^class_name[ \t]+(\w+)", text, re.MULTILINE)
            helpers.extend([path.stem] + ([classname.group(1)] if classname else []))
    suites: list[str] = []
    for path, text in files.items():
        if path.parent != tests or not path.name.startswith("test_"):
            continue
        direct = any(mark in text for mark in TWO_WIDTHS)
        through_a_helper = any(re.search(rf"\b{re.escape(name)}\b", text) for name in helpers)
        if direct or through_a_helper:
            suites.append(path.name)
    return suites


def planned_cost_ms(root: Path, suite: str) -> int:
    """The cost table's row for `suite`, or the runner's default where it has none."""
    table = root / COSTS
    if table.is_file():
        for line in table.read_text(encoding="utf-8").splitlines():
            parts = line.split()
            if len(parts) == 2 and parts[0] == suite and parts[1].isdigit():
                return int(parts[1])
    return DEFAULT_COST_MS


def ordered(root: Path, suites: list[str], baseline: dict[str, float]) -> list[str]:
    """The suites shortest first: by their baseline seconds where measured, else the table's row."""
    return sorted(suites, key=lambda s: (baseline[s] if s in baseline else planned_cost_ms(root, s) / 1000.0, s))


# ----------------------------------------------------------------------------- the scratch copy


class Refusal(Exception):
    """A reason to stop, printed with exit status 2."""


def tracked_files(root: Path) -> list[str]:
    done = subprocess.run(["git", "-C", str(root), "ls-files", "-z"], capture_output=True, check=False)
    if done.returncode != 0:
        raise Refusal(f"git ls-files failed in {root}")
    return [name for name in done.stdout.decode().split("\0") if name]


def prepare(root: Path, scratch: Path) -> list[str]:
    """Makes the scratch copy, or brings it up to date with the tree; the files it wrote are returned.

    A folder that holds something and is not a copy of this tool's own is refused: it would be copied into.
    Every run brings the copy up to date with the files git tracks, tests included, so that a row never
    says what a copy older than the tree would.
    """
    if (scratch / SWAPPING).exists():
        put_back(root, scratch, (scratch / SWAPPING).read_text(encoding="utf-8").strip())
    if not (scratch / MARKER).exists():
        if scratch.exists() and (not scratch.is_dir() or any(scratch.iterdir())):
            raise Refusal(f"{scratch} holds something that is not a scratch copy of this tool: use an empty folder")
        scratch.mkdir(parents=True, exist_ok=True)
        (scratch / "override.cfg").write_text(SCRATCH_OVERRIDE, encoding="utf-8")
        (scratch / MARKER).write_text("ready\n", encoding="utf-8")
    tracked = [name for name in tracked_files(root) if (root / name).is_file()]
    written: list[str] = []
    for name in tracked:
        source, target = root / name, scratch / name
        if target.is_file() and target.read_bytes() == source.read_bytes():
            continue
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(source, target)
        written.append(name)
    kept = set(tracked)
    for top in ("src", "tests"):
        for path in sorted((scratch / top).rglob("*")) if (scratch / top).is_dir() else []:
            if path.is_file() and path.relative_to(scratch).as_posix() not in kept:
                path.unlink()
                written.append(path.relative_to(scratch).as_posix())
    return written


def put_back(root: Path, scratch: Path, relative: str) -> None:
    """The scratch copy's file `relative` as it is in the tree, and the marker of a swap taken off."""
    shutil.copy2(root / relative, scratch / relative)
    marker = scratch / SWAPPING
    if marker.exists():
        marker.unlink()


def differing_files(root: Path, scratch: Path) -> list[str]:
    """The files under `src/` whose scratch copy is not the tree's, which is none after a clean run."""
    different: list[str] = []
    for path in sorted((root / "src").rglob("*.gd")):
        rel = path.relative_to(root).as_posix()
        copy = scratch / rel
        if not copy.is_file() or copy.read_bytes() != path.read_bytes():
            different.append(rel)
    return different


# ----------------------------------------------------------------------------- running a suite


def read_log(log: Path) -> Row:
    fails: list[str] = []
    errors: list[str] = []
    finished = False
    with log.open("rb") as source:
        for raw in source:
            line = raw[: FAIL_CAP * 4].decode(errors="replace").rstrip("\n")
            if line.startswith("FAIL  "):
                fails.append(line[6 : 6 + FAIL_CAP])
            elif any(mark in line for mark in ENGINE_ERRORS):
                if len(errors) < 4:
                    errors.append(line[:FAIL_CAP])
            elif len(line) < 64 and CLOSING.fullmatch(line):
                finished = True
    return {"fails": fails, "errors": errors, "finished": finished}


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


def engine_command(engine: str, scratch: Path, suite: str) -> list[str]:
    """The engine started on the test scene of the scratch copy with one suite, as `tools/test.sh` starts it."""
    return [engine, "--headless", "--path", str(scratch), "res://tests/tests.tscn", "--", suite]


def run_suite(command: list[str], scratch: Path, log: Path, timeout: int) -> Row:
    """Runs `command` in the scratch copy and reads its verdict from what it printed."""
    started = time.time()
    timed_out = False
    with log.open("wb") as sink:
        proc = subprocess.Popen(
            command,
            cwd=scratch,
            env=machine_environment(),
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
    record.update(exit=code, timed_out=timed_out, seconds=round(time.time() - started, 1))
    return record


def verdict(record: Row) -> str:
    """`pass`, `fail`, `broken` (the suite did not load), `error` or `timeout`, from a run's record."""
    if record["timed_out"]:
        return "timeout"
    if any(LOAD_FAILED in fail for fail in record["fails"]):
        return "broken"
    if record["fails"]:
        return "fail"
    if record["exit"] != 0 or not record["finished"] or record["errors"]:
        return "error"
    return "pass"


def line_of(pick: Pick, lines: list[str]) -> str:
    """The copy's line of the pick, refused when it is not the pick's text: a swap would land on another line."""
    if pick.line > len(lines) or lines[pick.line - 1].strip() != pick.text:
        raise Refusal(f"{pick.file}:{pick.line} in the scratch copy is not the pick's line: {pick.text!r}")
    return lines[pick.line - 1]


# ----------------------------------------------------------------------------- the results


def read_rows(path: Path) -> list[Row]:
    if not path.is_file():
        return []
    return [json.loads(line) for line in path.read_text(encoding="utf-8").splitlines() if line.strip()]


def append_row(path: Path, row: Row) -> None:
    with path.open("a", encoding="utf-8") as sink:
        sink.write(json.dumps(row, sort_keys=True) + "\n")
        sink.flush()


def baseline_seconds(rows: list[Row]) -> dict[str, float]:
    return {row["suite"]: row["seconds"] for row in rows if row.get("kind") == "baseline"}


def done_keys(rows: list[Row]) -> dict[str, Row]:
    return {row["key"]: row for row in rows if row.get("kind") == "pick"}


def marks_for(path: Path) -> dict[tuple[str, str], str]:
    """The picks marked by hand, `(file, the stripped line)` to the reason."""
    if not path.is_file():
        return {}
    marks: dict[tuple[str, str], str] = {}
    for entry in json.loads(path.read_text(encoding="utf-8")):
        marks[(entry["file"], entry["text"])] = entry["reason"]
    return marks


def result_of(suite: str, record: Row, state: str) -> str:
    """The result column for a pick that a suite ended on."""
    first = (record["fails"] or record["errors"] or [""])[0]
    short = first if len(first) <= 90 else first[:87] + "..."
    if state == "fail":
        return f"caught by {suite}"
    if state == "broken":
        return f"does not run ({suite})"
    if state == "timeout":
        return f"timed out in {suite}"
    return f"engine error in {suite}" + (f": {short}" if short else "")


def table(rows: list[Row]) -> str:
    """The picks' rows as a Markdown table, in the order of file and line, the last row of each pick."""
    last = done_keys(rows)
    picks = sorted(last.values(), key=lambda r: (r["file"], r["line"], r["column"]))
    lines = ["| File | Line | Swapped to | Result | Seconds |", "|---|---|---|---|---|"]
    for row in picks:
        swapped = row["swapped"].replace("|", "\\|")
        lines.append(f"| `{row['file']}` | {row['line']} | `{swapped}` | {row['result']} | {row['seconds']} |")
    silent = sum(1 for row in picks if row["result"] == "nothing noticed")
    lines.append("")
    lines.append(f"{len(picks)} picks; {silent} nothing noticed.")
    return "\n".join(lines)


# ----------------------------------------------------------------------------- the run


class Termination(Exception):
    """Raised by a signal, so that the swapped file is put back on the way out."""


def raise_termination(_signal: int, _frame: FrameType | None) -> None:
    raise Termination


class Driver:
    def __init__(self, args: argparse.Namespace) -> None:
        self.root = Path(args.root).resolve()
        self.scratch = Path(args.scratch)
        self.out = Path(args.out) if args.out else self.scratch
        self.results = self.out / "results.jsonl"
        self.logs = self.out / "logs"
        self.marks = marks_for(Path(args.marks))
        self.files: list[str] | None = args.files
        self.budget_s = args.budget_hours * 3600.0
        self.timeout: int = args.suite_timeout
        self.runner: str = args.runner
        self.engine: str = args.engine or godot_binary()
        self.full_runner: bool = args.full_runner
        self.imported = False
        self.redo: bool = args.redo
        self.used = sum(float(row.get("seconds", 0)) for row in read_rows(self.results))

    def run_one(self, suite: str, log: Path) -> Row:
        """One suite in one process: through the runner the first time and with `--full-runner`, else the engine."""
        if self.full_runner or not self.imported:
            command = [str(self.scratch / self.runner), suite]
        else:
            command = engine_command(self.engine, self.scratch, suite)
        record = run_suite(command, self.scratch, log, self.timeout)
        self.imported = True
        return record

    def baseline(self, suites: list[str]) -> list[str]:
        """Runs every suite once, clean, in the scratch copy, and returns them shortest first."""
        known = baseline_seconds(read_rows(self.results))
        for suite in ordered(self.root, suites, known):
            if suite in known:
                continue
            record = self.run_one(suite, self.logs / f"baseline-{suite}.log")
            state = verdict(record)
            if state != "pass":
                raise Refusal(f"{suite} does not pass on the unswapped copy ({state}): {record['fails'][:1]}")
            append_row(self.results, {"kind": "baseline", "suite": suite, "seconds": record["seconds"]})
            self.used += float(record["seconds"])
            known[suite] = float(record["seconds"])
            print(f"baseline {suite}: {record['seconds']} s", flush=True)
        return ordered(self.root, suites, known)

    def try_pick(self, pick: Pick, suites: list[str]) -> Row:
        path = self.scratch / pick.file
        lines = path.read_text(encoding="utf-8").split("\n")
        swapped_line = pick.swapped_line(line_of(pick, lines))
        base: Row = {
            "kind": "pick",
            "key": pick.key,
            "file": pick.file,
            "line": pick.line,
            "column": pick.column,
            "text": pick.text,
            "swapped": swapped_line.strip(),
        }
        reason = self.marks.get((pick.file, pick.text))
        if reason is not None:
            return {**base, "result": "marked by hand", "reason": reason, "seconds": 0.0}
        lines[pick.line - 1] = swapped_line
        started = time.time()
        (self.scratch / SWAPPING).write_text(pick.file + "\n", encoding="utf-8")
        try:
            path.write_text("\n".join(lines), encoding="utf-8")
            for suite in suites:
                record = self.run_one(suite, self.logs / "last.log")
                state = verdict(record)
                if state != "pass":
                    result = result_of(suite, record, state)
                    return {**base, "result": result, "suite": suite, "seconds": round(time.time() - started, 1)}
            return {**base, "result": "nothing noticed", "seconds": round(time.time() - started, 1)}
        finally:
            put_back(self.root, self.scratch, pick.file)

    def run(self) -> int:
        suites = suites_on_two_widths(self.root)
        if not suites:
            raise Refusal("no suite stands on a lattice of two widths")
        written = prepare(self.root, self.scratch)
        if written:
            print(f"the scratch copy brought up to date: {len(written)} files", flush=True)
        self.logs.mkdir(parents=True, exist_ok=True)
        signal.signal(signal.SIGTERM, raise_termination)
        signal.signal(signal.SIGINT, raise_termination)
        suites = self.baseline(suites)
        known = done_keys(read_rows(self.results))
        todo = [p for p in find_picks(self.root, self.files) if self.redo or p.key not in known]
        print(f"{len(todo)} picks to try, {len(suites)} suites, {self.used / 3600:.2f} h used", flush=True)
        try:
            for index, pick in enumerate(todo, start=1):
                if self.used >= self.budget_s:
                    print(f"engine time budget used up; {len(todo) - index + 1} picks left", flush=True)
                    return 3
                row = self.try_pick(pick, suites)
                append_row(self.results, row)
                self.used += float(row["seconds"])
                print(f"[{index}/{len(todo)}] {pick.key}: {row['result']} ({row['seconds']} s)", flush=True)
        except Termination:
            print("interrupted; the swapped file is put back", flush=True)
            return 130
        left = differing_files(self.root, self.scratch)
        if left:
            raise Refusal(f"the scratch copy differs from the tree in: {', '.join(left[:5])}")
        return 0


# ----------------------------------------------------------------------------- the command line


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        prog="tools/swap-street-picks.py",
        description=(
            "Swaps each pick of a street's direction under src/ (up and across, streets and cross_streets) "
            "one at a time in a scratch copy of the tree, runs the suites that stand on a lattice of two "
            "widths, shortest first and stopping at the first failure, puts the line back and writes a row: "
            "file, line, the swapped text, what failed or 'nothing noticed', and how long. Resumable."
        ),
        epilog=(
            "example: uv run python tools/swap-street-picks.py --scratch /path/to/copy --out /path/to/out "
            "--files src/crowd/crowd.gd\n"
            "The docstring of this file says what a pick and a row are."
        ),
        formatter_class=argparse.RawDescriptionHelpFormatter,
        allow_abbrev=False,
    )
    parser.add_argument(
        "--root", default=str(ROOT), help="the tree to read the picks and the suites from (default: this one)"
    )
    parser.add_argument(
        "--scratch",
        help="the scratch copy's folder, empty or this tool's own, outside the tree; brought up to date every run",
    )
    parser.add_argument(
        "--out",
        help="the folder of results.jsonl (a JSON row a line) and the logs, outside the tree (default: the scratch)",
    )
    parser.add_argument(
        "--marks",
        default=str(ROOT / "tools" / "swap_street_picks_marks.json"),
        help="the picks marked by hand, with the reason each is not run (default: tools/swap_street_picks_marks.json)",
    )
    parser.add_argument("--files", nargs="+", metavar="FILE", help="only the picks in these files, as src/... paths")
    parser.add_argument(
        "--list", action="store_true", help="print the picks and what each is swapped to, and run nothing"
    )
    parser.add_argument(
        "--suites", action="store_true", help="print the suites that run and how the list is made, and run nothing"
    )
    parser.add_argument(
        "--table", action="store_true", help="print the results file as a Markdown table, and run nothing"
    )
    parser.add_argument(
        "--redo", action="store_true", help="try the picks again although the results file has a row for them"
    )
    parser.add_argument(
        "--budget-hours",
        type=float,
        default=4.0,
        help="stop once the engine time in the results file passes this (default 4)",
    )
    parser.add_argument(
        "--suite-timeout",
        type=int,
        default=SUITE_TIMEOUT_S,
        help="seconds before a suite's run is killed (default 900)",
    )
    parser.add_argument(
        "--runner",
        default="tools/test.sh",
        help="the test runner, relative to the scratch copy: the first run goes through it (default: tools/test.sh)",
    )
    parser.add_argument(
        "--engine", help="the Godot binary every later run starts (default: the machine's own, tools/lib_platform.py)"
    )
    parser.add_argument(
        "--full-runner",
        action="store_true",
        help="send every run through the runner, import pass and leak check included",
    )
    return parser


def show_picks(root: Path, files: list[str] | None) -> None:
    picks = find_picks(root, files)
    for pick in picks:
        raw = (root / pick.file).read_text(encoding="utf-8").split("\n")[pick.line - 1]
        print(f"{pick.key}\t{pick.text}\t->\t{pick.swapped_text(raw)}")
    print(f"{len(picks)} picks", file=sys.stderr)


def show_suites(root: Path) -> None:
    suites = suites_on_two_widths(root)
    print("Suites that stand on a lattice of two widths: those under tests/ that call")
    print(f"  {', '.join(TWO_WIDTHS)}")
    print("themselves or name a helper under tests/ that does. Shortest first by the cost table's row")
    print("(a baseline run in the scratch copy replaces it):")
    for suite in ordered(root, suites, {}):
        print(f"  {suite}\t{planned_cost_ms(root, suite)} ms")


def main(argv: list[str] | None = None) -> int:
    parser = build_parser()
    args = parser.parse_args(argv)
    root = Path(args.root).resolve()
    for name in args.files or []:
        if not name.startswith("src/") or not (root / name).is_file():
            parser.error(f"--files {name}: not a file under src/ of the tree")
    if args.list:
        show_picks(root, args.files)
        return 0
    if args.suites:
        show_suites(root)
        return 0
    if not args.scratch:
        parser.error("--scratch is needed to run or to read the table (or use --list or --suites)")
    scratch = Path(args.scratch).resolve()
    if args.table:
        print(table(read_rows((Path(args.out) if args.out else scratch) / "results.jsonl")))
        return 0
    if scratch == root or root in scratch.parents:
        parser.error("--scratch is a folder outside the tree it copies")
    if args.out and (Path(args.out).resolve() == root or root in Path(args.out).resolve().parents):
        parser.error("--out is a folder outside the tree")
    args.scratch = str(scratch)
    try:
        return Driver(args).run()
    except Refusal as refusal:
        print(f"tools/swap-street-picks.py: {refusal}", file=sys.stderr)
        return 2


if __name__ == "__main__":
    sys.exit(main())
