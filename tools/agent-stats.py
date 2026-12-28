#!/usr/bin/env python3
"""Counter of what each sub-agent did and how it went.

The data stays outside the repository, in ~/.claude/nappy-agent-stats/: log.jsonl holds the
orchestrator's grades (this tool writes it, one JSON line per agent), runs.jsonl holds what the
SubagentStop hook (.claude/hooks/agent-stats.py) measured for every finished agent. The two join
by agent id, a prefix match, since a grade may carry a shortened id.

Kinds: build-parity, build-play, investigate, measure, capture, fix, review, filing.
rounds: how many times the agent's work came back not ready, or needed another agent to correct it.
--redone: the orchestrator redid or overrode the agent's own conclusion; it counts as a correction,
and a task handed out whole is graded on what the agent itself concluded, never on what the
orchestrator added.

ungraded: the finished agents nobody graded, or graded before they stopped again. An agent is listed
when runs.jsonl has a stop for it after the date of its last grade in log.jsonl (every stop when it
has no grade), joined by agent id as above. The comparison is by date, since a grade carries a date
and no time: a stop later on the same day as a grade counts as graded, so an agent resumed on the
day it was graded is not listed for that day's stops. A grade whose prefix several agents share is
reported on stderr and attributed to none of them. One line per agent: id, model, stops counted,
first and last stop, largest tokens, last grade's date or "never", description. Stops are counted
from --since (default: the last 7 days), --all lifts the limit, --session keeps one session's agents.

debate: the figures of a design made by two planners (orchestrating, "The debate"), kept in
log.jsonl as one line a side: the plan's name, the model, the points its critique raised and of them
those taken, taken in part and held against (the rest cannot be told), those of weight A raised and
taken, the rounds, whether it drafted the joint plan and the planner's tokens. A later line,
--faults with --a-faults, adds the faults of a plan that only its build found, its review included;
a further such line adds to the ones before it. A side is recorded once: a second line of the same
plan and agent, and a third side of a plan, are refused. --rows makes the side lines from a list of
points, one tab-separated row each under a header naming debate, date, raised_by, model, fate and
weight, and with --fault-rows (debate, fault, grade) the faults line of every debate of that list,
one with no fault included; such a line has no rounds, drafter or tokens, a plan or rule taken whole
(fate "base or whole rule") is in no sum, and what is there already is left alone. summary prints
the debates by pairing of models; a debate line is no grade, so ungraded ignores it.

draw: a choice about how the work is done that is left to a lot (orchestrating, "A choice about how
the work is done is drawn by lot"): one of --options is drawn at random for a case and kept as a line
of log.jsonl, and the same choice and case give the same answer ever after. draws prints how often
each way was drawn and for which cases. A side line takes whether it drafted the joint plan from the
lot "drafter" of its plan, where that was drawn between models.

Every line add and debate write holds the exact model id (model_id) beside the family, taken from the
agent's run and never typed; "unknown" where no run names one. Two versions of a family are never
counted in one line: summary splits by version, and --by-family sums a family's versions where that is
asked for. versions fills model_id into the lines that have none, from runs.jsonl and, failing that,
from the transcripts under the folders it is handed; it keeps the file as it was in log.jsonl.bak.

A line of either file that is not a JSON object (a line torn by two sessions appending at once) is
skipped with a note on stderr, by every subcommand. add, debate, draw and versions hold a lock
(log.jsonl.lock) from their read of log.jsonl to their write, so two at once act one after the other,
and a line added where the last one was torn starts on a new line.
"""

from __future__ import annotations

import argparse
import csv
import fcntl
import json
import os
import secrets
import shutil
import statistics
import sys
from bisect import bisect_left
from collections import defaultdict
from collections.abc import Iterator
from contextlib import contextmanager
from datetime import date, datetime, timedelta
from pathlib import Path
from typing import Any

DATA = Path.home() / ".claude" / "nappy-agent-stats"
KINDS = ["build-parity", "build-play", "investigate", "measure", "capture", "fix", "review", "filing"]
MODELS = ["haiku", "sonnet", "opus", "fable"]
GRADES = ("good", "ok", "bad")
MIN_PREFIX = 6
UNKNOWN = "unknown"
# The counts of one side of a debate, and the figures summary averages rather than adds.
POINTS = ("raised", "taken", "in_part", "held", "a_raised", "a_taken")
MEANS = ("rounds", "tokens")
# The fates a list of points gives a point, and the column each is counted in beside "raised".
FATES = {"in": "taken", "in part": "in_part", "held against": "held", "both had it": None, "cannot be told": None}
WHOLE = "base or whole rule"
WEIGHTS = ("A", "B", "C")

Row = dict[str, Any]


def read_lines(name: str) -> list[Row]:
    path = DATA / name
    if not path.exists():
        return []
    rows: list[Row] = []
    for number, line in enumerate(path.read_text().splitlines(), start=1):
        if not line.strip():
            continue
        try:
            row = json.loads(line)
        except json.JSONDecodeError:
            row = None
        if isinstance(row, dict):
            rows.append(row)
        else:
            print(f"agent-stats.py: {name} line {number} is not a JSON object; skipped", file=sys.stderr)
    return rows


class AmbiguousAgentError(Exception):
    """More than one run's agent id starts with the given prefix."""


def version(model_id: object) -> str | None:
    """The exact model id, or None for what names no model ("<synthetic>", "unknown", nothing)."""
    if isinstance(model_id, str) and model_id and model_id != UNKNOWN and not model_id.startswith("<"):
        return model_id
    return None


def one_of(prefix: str, ids: list[str]) -> str | None:
    """The one id of the sorted `ids` that starts with `prefix`.

    A prefix shorter than MIN_PREFIX joins nothing; a prefix several distinct agents share raises.
    """
    if len(prefix) < MIN_PREFIX:
        return None
    found: list[str] = []
    for ident in ids[bisect_left(ids, prefix) :]:
        if not ident.startswith(prefix):
            break
        found.append(ident)
    if len(found) > 1:
        raise AmbiguousAgentError(f"agent prefix {prefix!r} matches {', '.join(found)}")
    return found[0] if found else None


class Runs:
    """Each agent's latest run, with the last model version any of its runs names."""

    def __init__(self, rows: list[Row]) -> None:
        self.agents: dict[str, Row] = {}
        for row in rows:
            full = str(row.get("agent") or row.get("agent_id") or "")
            if full:
                known = version(row.get("model_id")) or self.agents.get(full, {}).get("model_id")
                self.agents[full] = {**row, "model_id": known}
        self.ids = sorted(self.agents)

    def of(self, prefix: str) -> Row | None:
        found = one_of(prefix, self.ids)
        return self.agents[found] if found else None


def run_for(agent: str, runs: list[Row]) -> Row | None:
    """The run of the one agent whose id starts with the given prefix (see one_of)."""
    return Runs(runs).of(agent)


def agent_id(run: Row) -> str:
    return str(run.get("agent") or run.get("agent_id") or "")


def last_grades(runs: list[Row], grades: list[Row]) -> dict[str, str]:
    """The date of each agent's last grade, by full agent id; a grade is joined by prefix like run_for."""
    ids = {agent_id(r) for r in runs} - {""}
    last: dict[str, str] = {}
    for grade in grades:
        if "debate" in grade:
            continue
        prefix = str(grade.get("agent") or "")
        if len(prefix) < MIN_PREFIX:
            continue
        found = sorted(i for i in ids if i.startswith(prefix))
        if len(found) > 1:
            print(f"agent-stats.py: grade prefix {prefix!r} matches {', '.join(found)}; skipped", file=sys.stderr)
        elif found:
            last[found[0]] = max(last.get(found[0], ""), str(grade.get("date") or ""))
    return last


def ungraded_lines(runs: list[Row], grades: list[Row], since: date | None, session: str | None) -> list[str]:
    graded = last_grades(runs, grades)
    stops: defaultdict[str, list[Row]] = defaultdict(list)
    for run in runs:
        ident = agent_id(run)
        ts = str(run.get("ts") or "")
        if not ident or (session and run.get("session_id") != session):
            continue
        if since and ts[:10] < since.isoformat():
            continue
        if ts[:10] <= graded.get(ident, ""):
            continue
        stops[ident].append(run)
    lines: list[tuple[str, str]] = []
    for ident, rows in stops.items():
        times = sorted(str(r.get("ts") or "") for r in rows)
        tokens = max((int(r["tokens"]) for r in rows if r.get("tokens") is not None), default=0)
        info = rows[-1]
        text = (
            f"{ident}  {info.get('model') or '-':7} {len(rows):>3} stops  {times[0]} .. {times[-1]}  "
            f"{tokens:>8} tokens  graded {graded.get(ident) or 'never'}  {info.get('description') or '-'}"
        )
        lines.append((times[-1], text))
    return [text for _, text in sorted(lines)]


def ungraded(args: argparse.Namespace) -> int:
    since = None if args.all else args.since or date.today() - timedelta(days=7)
    for line in ungraded_lines(read_lines("runs.jsonl"), read_lines("log.jsonl"), since, args.session):
        print(line)
    return 0


@contextmanager
def locked_log() -> Iterator[None]:
    """Holds the one lock of log.jsonl. Whatever writes there holds it from its read to its write."""
    DATA.mkdir(parents=True, exist_ok=True)
    with (DATA / "log.jsonl.lock").open("a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        yield


def append_log(row: Row) -> None:
    """Adds a line to log.jsonl, on a line of its own even after a torn one; under locked_log."""
    with (DATA / "log.jsonl").open("a+b") as f:
        if f.seek(0, os.SEEK_END):
            f.seek(-1, os.SEEK_END)
            if f.read(1) != b"\n":
                f.write(b"\n")
        f.write((json.dumps(row) + "\n").encode())


def same_side(line: Row, model: str, agent: str) -> bool:
    """Whether a side line is this planner's: by agent id, full or short, else by the family."""
    other = str(line.get("agent") or "")
    if agent and other:
        return other.startswith(agent) or agent.startswith(other)
    return bool(line.get("model") == model)


def lot_of(choice: str, case: str) -> Row | None:
    """The line of the lot already drawn for this choice and case."""
    rows = read_lines("log.jsonl")
    return next((r for r in rows if r.get("draw") == choice and r.get("for") == case), None)


@locked_log()
def draw(args: argparse.Namespace) -> int:
    options = [option.strip() for option in args.options.split(",")]
    if len(options) < 2 or len(set(options)) != len(options) or not all(options):
        print("agent-stats.py: --options takes two or more different ways, with commas between", file=sys.stderr)
        return 2
    lot = lot_of(args.choice, args.case)
    if lot is None:
        now = datetime.now().isoformat(timespec="seconds")
        lot = {"draw": args.choice, "for": args.case, "options": options, "ts": now}
        lot["drawn"] = secrets.choice(options)
        append_log(lot)
    elif sorted(lot["options"]) != sorted(options):
        was = ",".join(lot["options"])
        print(f"agent-stats.py: {args.choice} for {args.case} was drawn between {was}", file=sys.stderr)
        return 2
    print(f"{args.choice} for {args.case}: {lot['drawn']}")
    return 0


def draws() -> int:
    """How often each way of each choice was drawn, and for which cases."""
    choices: defaultdict[str, list[Row]] = defaultdict(list)
    for row in read_lines("log.jsonl"):
        if "draw" in row:
            choices[row["draw"]].append(row)
    for choice, lots in sorted(choices.items()):
        print(choice)
        for option in sorted({option for lot in lots for option in lot["options"]}):
            cases = [lot["for"] for lot in lots if lot["drawn"] == option]
            print(f"  {option:20} {len(cases):>3}  {', '.join(cases)}".rstrip())
    return 0


@locked_log()
def debate(args: argparse.Namespace) -> int:
    side = {name: getattr(args, name) for name in ("model", *POINTS, *MEANS)}
    given = [name for name, value in side.items() if value is not None] + [
        name for name in ("agent", "drafted") if getattr(args, name)
    ]
    if args.rows is not None:
        if given or args.plan or args.faults is not None or args.a_faults is not None:
            print("agent-stats.py: --rows takes no other flag but --fault-rows", file=sys.stderr)
            return 2
        return debate_rows(args.rows, args.fault_rows)
    if args.fault_rows is not None or not args.plan:
        print("agent-stats.py: debate needs --plan, or --rows (which --fault-rows goes with)", file=sys.stderr)
        return 2
    if args.faults is not None or args.a_faults is not None:
        if given or args.faults is None or args.a_faults is None or args.a_faults > args.faults:
            print("agent-stats.py: --faults and --a-faults (no more of them) go with --plan alone", file=sys.stderr)
            return 2
        append_log({"debate": args.plan, "faults": args.faults, "a_faults": args.a_faults, "date": args.date})
        print(f"recorded {args.faults} faults of {args.plan}, {args.a_faults} of weight A")
        return 0
    try:
        run = run_for(args.agent, read_lines("runs.jsonl")) or {}
    except AmbiguousAgentError as e:
        print(f"agent-stats.py: {e}; give more of the id", file=sys.stderr)
        return 2
    if side["tokens"] is None:
        side["tokens"] = run.get("tokens")
    missing = [f"--{name.replace('_', '-')}" for name, value in side.items() if value is None]
    if missing:
        print(f"agent-stats.py: debate needs {', '.join(missing)}, or --faults or --rows", file=sys.stderr)
        return 2
    if args.taken + args.in_part + args.held > args.raised:
        print("agent-stats.py: --taken, --in-part and --held are more than --raised", file=sys.stderr)
        return 2
    if not (args.a_taken <= args.a_raised <= args.raised and args.a_taken <= args.taken):
        print("agent-stats.py: the weight A points are more than the points they are of", file=sys.stderr)
        return 2
    there = [r for r in read_lines("log.jsonl") if r.get("debate") == args.plan and "faults" not in r]
    if len(there) >= 2 or any(same_side(r, args.model, args.agent) for r in there):
        print(f"agent-stats.py: {args.plan} already has this side; nothing recorded", file=sys.stderr)
        return 2
    drafted = args.drafted
    lot = lot_of("drafter", args.plan)
    if lot and lot["drawn"] in MODELS:
        if args.drafted and lot["drawn"] != args.model:
            print(f"agent-stats.py: the lot drew {lot['drawn']} to draft {args.plan}", file=sys.stderr)
            return 2
        drafted = lot["drawn"] == args.model
    model_id = run.get("model_id") or UNKNOWN
    extra = {"model_id": model_id, "agent": args.agent, "drafted": drafted, "date": args.date}
    append_log({"debate": args.plan, **side, **extra})
    print(f"recorded {args.plan} / {side['model']} {model_id}, {side['taken']} of {side['raised']} points taken")
    return 0


def read_table(path: Path) -> list[dict[str, str]]:
    with path.open(newline="") as f:
        return list(csv.DictReader(f, delimiter="\t", quoting=csv.QUOTE_NONE))


def debate_rows(path: Path, faults_path: Path | None) -> int:
    """Appends a side line for each debate, side and model of a list of points, and each debate's faults."""
    try:
        points = read_table(path)
        faults = read_table(faults_path) if faults_path else []
    except OSError as e:
        print(f"agent-stats.py: {e}", file=sys.stderr)
        return 2
    sides: dict[tuple[str, str], Row] = {}
    for number, point in enumerate(points, start=2):
        fate, model_id = point.get("fate"), str(point.get("model") or "")
        if fate == WHOLE:
            continue
        family = next((m for m in MODELS if m in model_id), None)
        weight = point.get("weight")
        named = point.get("debate") and point.get("date")
        if fate not in FATES or weight not in WEIGHTS or family is None or not named:
            print(f"agent-stats.py: {path.name} line {number} is no point; nothing recorded", file=sys.stderr)
            return 2
        key = (str(point["debate"]), model_id)
        if key not in sides:
            counts = dict.fromkeys(POINTS, 0)
            sides[key] = {"debate": key[0], "model": family, "model_id": model_id, **counts}
            sides[key].update({"from_records": True, "date": point["date"]})
        sides[key]["raised"] += 1
        sides[key]["a_raised"] += weight == "A"
        column = FATES[fate]
        if column:
            sides[key][column] += 1
            sides[key]["a_taken"] += weight == "A" and column == "taken"
    dates = {plan: row["date"] for (plan, _), row in sides.items()}
    for number, fault in enumerate(faults, start=2):
        if fault.get("debate") not in dates or fault.get("grade") not in WEIGHTS:
            print(
                f"agent-stats.py: the faults' line {number} names no debate or grade; nothing recorded", file=sys.stderr
            )
            return 2
    log = read_lines("log.jsonl")
    there = {row.get("debate") for row in log if "faults" not in row}
    new = [row for (plan, _), row in sides.items() if plan not in there]
    for row in new:
        append_log(row)
    counted = {row.get("debate") for row in log if "faults" in row}
    owed = [plan for plan in dates if plan not in counted] if faults_path else []
    for plan in owed:
        grades = [fault["grade"] for fault in faults if fault["debate"] == plan]
        append_log({"debate": plan, "faults": len(grades), "a_faults": grades.count("A"), "date": dates[plan]})
    debates = len({row["debate"] for row in new})
    also = f" and the faults of {len(owed)}" if faults_path else ""
    print(f"recorded {len(new)} sides of {debates} debates{also}; {len(set(dates) & there)} debates were there")
    return 0


def side_name(row: Row, by_family: bool) -> str:
    if by_family:
        return str(row["model"])
    return version(row.get("model_id")) or f"{row['model']} {UNKNOWN}"


def debate_lines(rows: list[Row], by_family: bool) -> list[str]:
    """The debates summed by pairing of models, the pairing being the versions of a plan's side lines."""
    sides: defaultdict[str, list[Row]] = defaultdict(list)
    faults: defaultdict[str, list[tuple[int, int]]] = defaultdict(list)
    for row in rows:
        if "faults" in row:
            faults[row["debate"]].append((row["faults"], row.get("a_faults", 0)))
        else:
            sides[row["debate"]].append(row)
    for plan in sorted(set(faults) - set(sides)):
        print(f"agent-stats.py: faults of {plan!r}, which has no side line; not counted", file=sys.stderr)
    pairings: defaultdict[str, list[str]] = defaultdict(list)
    for plan, plan_sides in sides.items():
        pairings["+".join(sorted(side_name(s, by_family) for s in plan_sides))].append(plan)
    lines: list[str] = []
    for pairing, plans in sorted(pairings.items()):
        counted = [p for p in plans if p in faults]
        all_sides = [s for p in plans for s in sides[p]]
        afterwards = sum(all(s.get("from_records") for s in sides[p]) for p in plans)
        found = "-"
        if counted:
            total, heavy = (sum(line[i] for p in counted for line in faults[p]) for i in (0, 1))
            found = f"{total} ({heavy} of weight A) in {len(counted)} built, {total / len(counted):.1f} a plan"
        lines.append(f"{pairing}: {len(plans)} plans, {afterwards} counted afterwards, faults {found}")
        columns = "".join(f" {name.replace('_', '-'):>8}" for name in (*POINTS, "drafted", *MEANS))
        lines.append(f"  {'side':20}{columns}")
        for model in sorted({side_name(s, by_family) for s in all_sides}):
            text = f"  {model:20}"
            of_side = [s for s in all_sides if side_name(s, by_family) == model]
            for name in (*POINTS, "drafted", *MEANS):
                values = [s[name] for s in of_side if s.get(name) is not None]
                if not values:
                    text += f" {'-':>8}"
                elif name in (*POINTS, "drafted"):
                    text += f" {sum(values):>8}"
                else:
                    mean = statistics.mean(values)
                    text += f" {mean:>8.1f}" if name == "rounds" else f" {int(mean):>8}"
            lines.append(text)
    return lines


@locked_log()
def add(args: argparse.Namespace) -> int:
    try:
        run = run_for(args.agent, read_lines("runs.jsonl"))
    except AmbiguousAgentError as e:
        print(f"agent-stats.py: {e}; give more of the id", file=sys.stderr)
        return 2
    tokens = args.tokens if args.tokens is not None else (run or {}).get("tokens")
    tools = args.tools if args.tools is not None else (run or {}).get("tools")
    if tokens is None:
        print("agent-stats.py: --tokens is required when runs.jsonl has no run for --agent", file=sys.stderr)
        return 2
    row: Row = {
        "kind": args.kind,
        "model": args.model,
        "model_id": (run or {}).get("model_id") or UNKNOWN,
        "pr": args.pr,
        "tokens": tokens,
        "tools": tools,
        "rounds": args.rounds,
        "grade": args.grade,
        "redone": args.redone,
        "note": args.note,
        "agent": args.agent,
        "date": args.date,
    }
    append_log(row)
    print(f"recorded {row['kind']} / {row['model']} {row['model_id']} ({row['grade']}), tokens {tokens}, tools {tools}")
    return 0


def summary(by_family: bool) -> int:
    runs = Runs(read_lines("runs.jsonl"))
    groups: defaultdict[tuple[str, str, str], list[Row]] = defaultdict(list)
    debates: list[Row] = []
    for row in read_lines("log.jsonl"):
        if "draw" in row:
            continue
        if "faults" in row:
            debates.append(row)
            continue
        if row.get("tokens") is None or version(row.get("model_id")) is None:
            try:
                run = runs.of(str(row.get("agent") or "")) or {}
            except AmbiguousAgentError:
                run = {}
            if row.get("tokens") is None:
                row["tokens"] = run.get("tokens")
            row["model_id"] = version(row.get("model_id")) or run.get("model_id")
        if "debate" in row:
            debates.append(row)
            continue
        model_id = "all" if by_family else version(row.get("model_id")) or UNKNOWN
        groups[(row["kind"], row["model"], model_id)].append(row)
    head = f"{'kind':14} {'model':7} {'version':20} {'n':>3} {'tokens':>8} {'rounds':>6} {'redone':>6}"
    print(f"{head}  good/ok/bad")
    for (kind, model, model_id), rows in sorted(groups.items()):
        tokens = [r["tokens"] for r in rows if r["tokens"] is not None]
        mean_tokens = int(statistics.mean(tokens)) if tokens else 0
        grades = "/".join(str(sum(r["grade"] == g for r in rows)) for g in GRADES)
        redone = sum(bool(r.get("redone")) for r in rows)
        mean_rounds = statistics.mean(r["rounds"] for r in rows)
        line = f"{kind:14} {model:7} {model_id:20} {len(rows):>3} {mean_tokens:>8} {mean_rounds:>6.1f} {redone:>6}"
        print(f"{line}  {grades}")
    if debates:
        print("\ndebates by pairing of models")
        print("\n".join(debate_lines(debates, by_family)))
    return 0


def transcript_version(path: Path) -> str | None:
    """The model of the last turn of a transcript that names one."""
    found = None
    with path.open(errors="replace") as lines:
        for line in lines:
            if '"model"' not in line:
                continue
            try:
                row = json.loads(line)
            except json.JSONDecodeError:
                continue
            if isinstance(row, dict) and row.get("type") == "assistant":
                found = version((row.get("message") or {}).get("model")) or found
    return found


class Versions:
    """The exact model of an agent by a prefix of its id: from its run, else from its transcript."""

    def __init__(self, runs: Runs, folders: list[Path]) -> None:
        self.runs = runs
        self.paths: defaultdict[str, list[Path]] = defaultdict(list)
        for folder in folders:
            for path in folder.rglob("agent-*.jsonl"):
                self.paths[path.stem.removeprefix("agent-")].append(path)
        self.ids = sorted(set(self.paths) | set(runs.agents))

    def of(self, prefix: str) -> str | None:
        try:
            ident = one_of(prefix, self.ids)
        except AmbiguousAgentError:
            return None
        if ident is None:
            return None
        known = self.runs.agents.get(ident, {}).get("model_id")
        if known:
            return str(known)
        return next((found for found in map(transcript_version, self.paths.get(ident, [])) if found), None)


@locked_log()
def versions(folders: list[Path]) -> int:
    """Fills model_id into every line of log.jsonl that has none; every other line stays byte for byte."""
    missing = [str(folder) for folder in folders if not folder.is_dir()]
    if missing:
        print(f"agent-stats.py: not a folder: {', '.join(missing)}", file=sys.stderr)
        return 2
    path = DATA / "log.jsonl"
    if not path.exists():
        print("no log yet")
        return 0
    size = path.stat().st_size
    known = Versions(Runs(read_lines("runs.jsonl")), folders)
    lines = path.read_text().split("\n")
    filled = unknown = 0
    for number, line in enumerate(lines):
        try:
            row = json.loads(line)
        except json.JSONDecodeError:
            continue
        if not isinstance(row, dict) or "faults" in row or "draw" in row or version(row.get("model_id")):
            continue
        found = known.of(str(row.get("agent") or ""))
        filled += found is not None
        unknown += found is None
        lines[number] = json.dumps({**row, "model_id": found or UNKNOWN})
    new = path.with_name("log.jsonl.new")
    new.write_text("\n".join(lines))
    if path.stat().st_size != size:
        new.unlink()
        print("agent-stats.py: the log was written to meanwhile; nothing changed, run it again", file=sys.stderr)
        return 1
    shutil.copy2(path, path.with_name("log.jsonl.bak"))
    new.replace(path)
    print(f"filled {filled} lines, {unknown} stay {UNKNOWN}")
    return 0


def list_rows(last: int) -> int:
    for row in read_lines("log.jsonl")[-last:]:
        print(json.dumps(row))
    return 0


def parser() -> argparse.ArgumentParser:
    p = argparse.ArgumentParser(
        prog="agent-stats.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    sub = p.add_subparsers(dest="cmd", required=True)
    a = sub.add_parser("add", help="record one agent's grade")
    a.add_argument("--kind", required=True, choices=KINDS)
    a.add_argument("--model", required=True, choices=MODELS)
    a.add_argument("--pr", type=int)
    a.add_argument("--tokens", type=int, help="default: the hook's measure of --agent")
    a.add_argument("--tools", type=int, help="default: the hook's measure of --agent")
    a.add_argument("--rounds", type=int, required=True)
    a.add_argument("--grade", required=True, choices=GRADES)
    a.add_argument("--redone", action="store_true", help="the orchestrator redid or overrode the agent's conclusion")
    a.add_argument("--note", default="")
    a.add_argument("--agent", default="", help="the agent id, full or shortened")
    a.add_argument("--date", default=date.today().isoformat())
    d = sub.add_parser(
        "debate",
        help="record one side of a design debate, or the faults later found in its plan",
        description="One line a side of a design debate: --plan with --model, --raised, --taken, --in-part, "
        "--held, --a-raised, --a-taken, --rounds, --agent or --tokens, and --drafted for the side that drafted "
        "the joint plan. "
        "A side is recorded once. Later, --plan with --faults and --a-faults adds the faults only the build found; "
        "a further such line adds to the ones before it. --rows makes the lines of "
        "debates counted afterwards from a list of their points, and with --fault-rows of their faults.",
        epilog="Example: agent-stats.py debate --plan calm-fox --model sonnet --raised 9 --taken 5 "
        "--in-part 1 --held 3 --a-raised 2 --a-taken 2 --rounds 2 --drafted --agent abc123",
    )
    d.add_argument("--plan", help="the plan's name, the same on every line of one debate")
    d.add_argument("--model", choices=MODELS)
    d.add_argument("--raised", type=int, help="points this side's critique raised")
    d.add_argument("--taken", type=int, help="of those, in the joint plan")
    d.add_argument("--in-part", type=int, help="of those, in it in part")
    d.add_argument("--held", type=int, help="of those, held against")
    d.add_argument("--a-raised", type=int, help="of those raised, the ones of weight A")
    d.add_argument("--a-taken", type=int, help="of those taken, the ones of weight A")
    d.add_argument("--rounds", type=int, help="rounds of the discussion")
    d.add_argument(
        "--drafted",
        action="store_true",
        help="this side drafted the joint plan (read from the lot, where one was drawn)",
    )
    d.add_argument("--tokens", type=int, help="default: the hook's measure of --agent")
    d.add_argument("--agent", default="", help="the planner's agent id, full or shortened")
    d.add_argument("--faults", type=int, help="faults of the plan that only the build found")
    d.add_argument("--a-faults", type=int, help="of those faults, the ones of weight A")
    d.add_argument("--rows", type=Path, metavar="TSV", help="a list of points, one row each, with a header")
    d.add_argument("--fault-rows", type=Path, metavar="TSV", help="with --rows: a list of faults, one row each")
    d.add_argument("--date", default=date.today().isoformat())
    s = sub.add_parser(
        "summary",
        help="per kind and model version: count, mean tokens, mean rounds, redone, grades; then the debates",
    )
    s.add_argument("--by-family", action="store_true", help="sum the versions of each family (opus, sonnet, ...)")
    v = sub.add_parser(
        "versions",
        help="fill the exact model id into the lines that have none",
        description="Fills the exact model id into every line of log.jsonl that has none, from runs.jsonl and "
        "failing that from the agent's transcript under the given folders; what neither names is marked "
        "unknown. The file as it was is kept in log.jsonl.bak.",
    )
    v.add_argument("folders", nargs="+", type=Path, metavar="TRANSCRIPTS", help="folders holding agent-*.jsonl")
    ls = sub.add_parser("list", help="the raw entries")
    ls.add_argument("--last", type=int, default=20)
    w = sub.add_parser(
        "draw",
        help="draw by lot one way of a choice about how the work is done",
        description="Draws one of --options at random for a case and records it; the same choice and case give "
        "the same answer ever after.",
        epilog="Example: agent-stats.py draw --choice drafter --options opus,sonnet --for calm-fox",
    )
    w.add_argument("--choice", required=True, help="what is chosen, the same name every time it comes up")
    w.add_argument("--options", required=True, help="the ways, with commas between")
    w.add_argument("--for", dest="case", required=True, help="the case, such as a plan's name")
    sub.add_parser("draws", help="how often each way of each choice was drawn, and for which cases")
    u = sub.add_parser(
        "ungraded",
        help="agents with no grade, or stops after their last grade's date",
        description="The finished agents with no grade, or with stops after their last grade's date. The comparison "
        "is by date: a stop later on the same day as a grade counts as graded.",
    )
    window = u.add_mutually_exclusive_group()
    window.add_argument("--since", type=date.fromisoformat, metavar="DATE", help="stops on or after DATE (YYYY-MM-DD)")
    window.add_argument("--all", action="store_true", help="no date limit (default: the last 7 days)")
    u.add_argument("--session", help="only the agents of this session id")
    return p


def main() -> int:
    args = parser().parse_args()
    if args.cmd == "add":
        return add(args)
    if args.cmd == "debate":
        return debate(args)
    if args.cmd == "draw":
        return draw(args)
    if args.cmd == "draws":
        return draws()
    if args.cmd == "ungraded":
        return ungraded(args)
    if args.cmd == "list":
        return list_rows(args.last)
    if args.cmd == "versions":
        return versions(args.folders)
    return summary(args.by_family)


if __name__ == "__main__":
    sys.exit(main())
