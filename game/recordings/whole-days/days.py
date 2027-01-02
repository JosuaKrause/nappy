#!/usr/bin/env python3
"""The whole days of days.tsv, which the old game walked, played again in the new one, and laid beside each other.

    game/recordings/whole-days/days.py sums FOLDER [NAME...]      # holds what FOLDER has to large.sha256
    game/recordings/whole-days/days.py compare FOLDER [NAME...]   # the new game plays them, her place given; the table
    game/recordings/whole-days/days.py small FOLDER [NAME...]     # cuts those of small.tsv out, for every check

FOLDER holds what the old game wrote: NAME.walk.gz with every step whole, NAME.log.gz, the lines of the run's log,
NAME.plans.gz, all that is planned and shut in the city as the walk begins and ends, and NAME.run.gz, the run the day
leaves in the form of a save, on which a walk that comes after it begins. `compare` needs `sums` to hold for
what it compares. It says for each day which groups are the same to the last step and which are not, the picture by what
is drawn and the events by their row, and holds what differs to differs.tsv: it ends with 0 only where nothing else
differs. --help has this text.

Ends with 0 where all is as it should be, 1 where something differs or fails, 2 where it is not asked rightly.
"""

import argparse
import gzip
import hashlib
import json
import re
import struct
import subprocess
import sys
import tempfile
from collections.abc import Callable
from dataclasses import dataclass
from fnmatch import fnmatchcase
from itertools import zip_longest
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
STEPS = HERE.parent / "steps"
GAME = ROOT / "tools" / "game.sh"
SUMS = HERE / "large.sha256"
# The new game has no ear at these three seams, so it says nothing of them (README.md).
UNSAID = "ground written,draws,answers"
# The events that are left out of the comparison, by their row (README.md): a mouse in an alley, which waits elsewhere
# in the new game. Every other event is held to the bit.
LEFT_OUT = ("alley_mouse",)
# What stands for the row where events differ in their order and no row of them otherwise.
ORDER = "in another order"
OF_A_GROUP = re.compile(r'^  "(?P<group>[^"]+)": (?P<things>\d+) things in (?P<steps>\d+) steps(?P<rest>.*)$')
DIFFERING = re.compile(r"; (?P<many>\d+) of \d+ steps differ, the first is (?P<first>\d+)")
WIDTHS = {"u8": 1, "u32": 4, "i32": 4, "f32": 4, "f64": 8, "word": 4}
ALL_STEPS = "1-99999"
# The kinds of line in a log that measure the machine.
OF_THE_CLOCK = b"texture", b"frame"


@dataclass(frozen=True)
class Known:
    """A difference that is known: from which step on, in how many steps at most, and why. `day` and `group` are
    patterns; `first` is None where it is in the walk's last step alone."""

    day: str
    group: str
    first: int | None
    most: int
    why: str

    def is_of(self, day: str, name: str, group: Group) -> bool:
        is_there = fnmatchcase(day, self.day) and fnmatchcase(name, self.group)
        first = group.steps if self.first is None else self.first
        return is_there and group.first >= first and group.differ <= self.most


def rows(path: Path) -> list[list[str]]:
    lines = [line for line in path.read_text().splitlines() if line and not line.startswith("#")]
    return [line.split("\t") for line in lines[1:]]


def days(names: list[str]) -> list[str]:
    all_of_them = [row[0] for row in rows(HERE / "days.tsv")]
    unknown = set(names) - set(all_of_them)
    if unknown:
        raise SystemExit(f"days.py: days.tsv has no walk named {', '.join(sorted(unknown))}")
    return [day for day in all_of_them if not names or day in names]


def known() -> list[Known]:
    def first(cell: str) -> int | None:
        return None if cell == "last" else int(cell)

    return [Known(row[0], row[1], first(row[2]), int(row[3]), row[4]) for row in rows(HERE / "differs.tsv")]


def without_the_clock(log: bytes) -> bytes:
    """A log without the lines that say how long the machine took, which are another in every play."""
    return b"".join(line for line in log.splitlines(keepends=True) if line[8:].split(b" ")[0] not in OF_THE_CLOCK)


def without_the_build(run: bytes) -> bytes:
    """A save without the line that names the build, which is another at each commit and read by nobody."""
    kept = json.loads(run)
    del kept["build"]
    return json.dumps(kept, sort_keys=True).encode()


def sums() -> dict[str, str]:
    if not SUMS.exists():
        return {}
    return {name: of_it for of_it, name in (line.split("  ") for line in SUMS.read_text().splitlines())}


def kept(folder: Path, day: str) -> dict[str, bytes]:
    steps, log = (gzip.decompress((folder / f"{day}.{what}.gz").read_bytes()) for what in ("walk", "log"))
    found = {f"{day}.walk": steps, f"{day}.log": without_the_clock(log)}
    for name in (f"{day}.run", f"{day}.plans"):
        if (packed := folder / f"{name}.gz").exists():
            found[name] = gzip.decompress(packed.read_bytes())
    return found


def is_as_recorded(folder: Path, wanted: list[str]) -> bool:
    known_sums, is_well = sums(), True
    for day in wanted:
        for name, data in kept(folder, day).items():
            if hashlib.sha256(data).hexdigest() != known_sums.get(name):
                print(f"{name} is not the file large.sha256 names")
                is_well = False
    return is_well


def of_the_program(*words: str | Path) -> subprocess.CompletedProcess[str]:
    return subprocess.run([GAME, "steps", *words], capture_output=True, text=True)


@dataclass(frozen=True)
class Group:
    things: int
    steps: int
    differ: int
    first: int
    named: list[str]


def groups_of(said: str) -> dict[str, Group]:
    found = dict[str, Group]()
    for line in said.splitlines():
        if (match := OF_A_GROUP.match(line)) is None:
            continue
        differing = DIFFERING.search(match["rest"])
        many, first = (int(differing["many"]), int(differing["first"])) if differing else (0, 0)
        found[match["group"]] = Group(int(match["things"]), int(match["steps"]), many, first, [])
    return found


def log_of(said: str) -> Group:
    """The log as a group: its things are the lines both have, and it differs in the lines one alone has."""
    head = re.match(r"log: (\d+) lines in both, (\d+) in the old one alone, (\d+) in the new one alone", said)
    if head is None:
        raise RuntimeError(f"no two logs were compared: {said}")
    both, old, new = (int(number) for number in head.groups())
    return Group(both, 0, max(old, new), 0, said.splitlines()[1:])


@dataclass(frozen=True)
class Cut:
    name: str
    steps: int
    """After how many steps it is cut, 0 for the whole walk."""


def without(whole: bytes, size: int, words: set[int]) -> bytes:
    """A group's count and its things, without those that begin with one of these words."""
    things = [whole[at : at + size] for at in range(4, len(whole), size)]
    others = [thing for thing in things if struct.unpack_from("<I", thing)[0] not in words]
    return struct.pack("<I", len(others)) + b"".join(others)


def head_of(walk: bytes) -> tuple[int, list[str], list[tuple[str, int]]]:
    """Where a walk's head ends, the lines of the head, and each group by its name and the bytes of a thing of it."""
    head_ends = 12 + struct.unpack_from("<I", walk, 8)[0]
    lines = walk[12:head_ends].decode().split("\n")
    rows = [line.split("\t") for line in lines if line.startswith("group\t")]
    groups = [(row[1], sum(WIDTHS[quantity.rsplit(":", 1)[1]] for quantity in row[2:])) for row in rows]
    return head_ends, lines, groups


type Events = list[tuple[str, bytes]]
"""The live events of a step, in their order: each by the name of its row and its bytes."""


def events_of(walk: bytes) -> list[Events]:
    """The events of each step of a walk that has them whole, without those that are left out. ../steps/README.md has
    the form."""
    at, _, groups = head_of(walk)
    words: dict[int, str] = {}
    steps = list[Events]()
    while walk[at : at + 1] != b"E":
        if walk[at : at + 1] == b"W":
            number, long = struct.unpack_from("<IH", walk, at + 1)
            words[number] = walk[at + 7 : at + 7 + long].decode()
            at += 7 + long
            continue
        at += 5
        for name, size in groups:
            kept = walk[at]
            at += 1
            # Nothing of it is said, not even how many things it has.
            if kept == 2:
                continue
            many = struct.unpack_from("<I", walk, at)[0]
            at += 4
            if name == "events":
                if kept != 1:
                    raise RuntimeError(f"the events are not whole in step {len(steps) + 1}")
                things = [walk[at + size * of : at + size * (of + 1)] for of in range(many)]
                named = [(words[struct.unpack_from("<I", thing)[0]], thing) for thing in things]
                steps.append([(row, thing) for row, thing in named if row not in LEFT_OUT])
            # A fingerprint, the things themselves, or a print of each question.
            at += {0: 8, 1: size * many, 3: 10 * many}[kept]
    return steps


def events_by_row(old: list[Events], new: list[Events]) -> tuple[dict[str, Group], int]:
    """The events as a group for each row that differs, so that a line of differs.tsv is about one row and passes over
    no other; and in how many steps anything differs."""
    differing = dict[str, list[int]]()
    named = dict[str, str]()
    many = 0
    for step, (one, two) in enumerate(zip(old, new, strict=False), 1):
        if one == two:
            continue
        many += 1
        rows = {row for row, _ in one + two}
        of_old = {row: [thing for of, thing in one if of == row] for row in rows}
        of_new = {row: [thing for of, thing in two if of == row] for row in rows}
        apart = {row for row in rows if of_old[row] != of_new[row]}
        # What is left when these are taken away is the same things, so it can differ in their order alone.
        if [thing for row, thing in one if row not in apart] != [thing for row, thing in two if row not in apart]:
            apart.add(ORDER)
        for row in apart:
            differing.setdefault(row, []).append(step)
            has = f"{len(of_old.get(row, []))} of it in the old, {len(of_new.get(row, []))} in the new"
            named.setdefault(row, f"  in step {step}" + ("" if row == ORDER else f": {has}"))
    steps = min(len(old), len(new))
    found = {
        f"events: {row}": Group(len(of_it), steps, len(of_it), of_it[0], [named[row]])
        for row, of_it in sorted(differing.items())
    }
    return found, many


def cut(walk: bytes, most: int) -> bytes:
    """A walk whose steps are all whole, made small: `given` whole, a fingerprint of each group both games say but the
    picture, which is never the same to the last thing, and nothing of the rest (../steps/README.md has the form). The
    fingerprint of the events is made without those that are left out."""
    head_ends, lines, groups = head_of(walk)
    has = next(int(line.split("\t")[1]) for line in lines if line.startswith("steps\t"))
    most = most or has
    lines = [f"steps\t{most}" if line.startswith("steps\t") else line for line in lines]
    head = "\n".join(lines).encode()
    made = bytearray(walk[:8] + struct.pack("<I", len(head)) + head)
    at, written = head_ends, 0
    left_out = set[int]()
    while walk[at : at + 1] != b"E" and written < most:
        if walk[at : at + 1] == b"W":
            number, long = struct.unpack_from("<IH", walk, at + 1)
            if walk[at + 7 : at + 7 + long].decode() in LEFT_OUT:
                left_out.add(number)
            at += 7 + long
            continue
        made += walk[at : at + 5]
        at += 5
        written += 1
        is_given = True
        for name, size in groups:
            kept, many = walk[at], struct.unpack_from("<I", walk, at + 1)[0]
            if kept != 1:
                raise RuntimeError(f"{name} is not whole in step {written}")
            whole = walk[at + 1 : at + 5 + many * size]
            at += 5 + many * size
            if name == "events":
                whole = without(whole, size, left_out)
            if name == "given":
                is_given = many > 0
            # A step within the walk that she was given nothing for says itself that a section ended in it.
            if name == "given" or (name == "day" and not is_given and written < most):
                made += b"\x01" + whole
            elif name in (*UNSAID.split(","), "drawn"):
                made += b"\x02"
            else:
                made += b"\x00" + whole[:4] + hashlib.md5(whole).digest()[:8]
    if written < most:
        raise RuntimeError(f"it has {written} steps and not {most}")
    made += b"E" + struct.pack("<I", written)
    return bytes(made) + hashlib.md5(made).digest()


def make_small(folder: Path, wanted: list[str]) -> bool:
    cuts = {row[0]: Cut(row[0], int(row[1])) for row in rows(HERE / "small.tsv")}
    for day in wanted:
        if (of_it := cuts.get(day)) is None:
            continue
        found = kept(folder, day)
        found[f"{day}.walk"] = cut(found[f"{day}.walk"], of_it.steps)
        for name, data in found.items():
            # The log and the run left are of the whole day.
            if name.endswith(".walk") or of_it.steps == 0:
                (HERE / "small" / f"{name}.gz").write_bytes(gzip.compress(data, 9, mtime=0))
    return True


def told_flat(thing: object, name: str = "") -> dict[str, object]:
    """Each number and word of a save by its way through the save."""
    if isinstance(thing, dict):
        inner = [(f"{name}.{key}", value) for key, value in thing.items()]
    elif isinstance(thing, list):
        inner = [(f"{name}[{at}]", value) for at, value in enumerate(thing)]
    else:
        return {name.lstrip("."): thing}
    flat: dict[str, object] = {name.lstrip("."): len(inner)}
    for way, value in inner:
        flat |= told_flat(value, way)
    return flat


def run_of(old: object, new: object) -> Group:
    """The run two games leave as a group: its things are the numbers of a save, and those that differ are named."""
    one, other = told_flat(old), told_flat(new)
    named = [
        f"  {name}: {one.get(name)} in the old, {other.get(name)} in the new"
        for name in sorted(one.keys() | other.keys())
        if one.get(name) != other.get(name)
    ]
    return Group(len(one), 0, len(named), 0, named)


def plans_of(old: str, new: str) -> Group:
    """All that is planned and shut in the city as the walk begins and ends, a line each; what differs named by both."""
    lines = list(zip_longest(old.splitlines(), new.splitlines()))
    other = [(one, two) for one, two in lines if one != two]
    named = [f"  {str(one)[:150]} in the old, {str(two)[:150]} in the new" for one, two in other[:10]]
    return Group(len(lines), 0, len(other), 0, named)


def steps_in(walk: Path) -> int:
    """How many steps a file has, by its end: the walk's own number stands in its head, whatever it has."""
    number: int = struct.unpack("<I", walk.read_bytes()[-20:-16])[0]
    return number


def drawn_of(said: str) -> dict[str, Group]:
    """The picture as seen.py tells it: a group for each picture or line of text that differs, by its name. What
    both have in as many steps from the same one on is there in both, and only lies otherwise."""
    head = re.match(r"(\d+) steps, \d+ the same as they are seen\n.*: (\d+) \[(\d*)", said)
    if head is None:
        raise RuntimeError(f"no picture was compared: {said}")
    steps, turned = int(head[1]), int(head[2])
    found = {"drawn": Group(steps, steps, turned, int(head[3] or 0), ["in another order"])}
    for line in said.splitlines()[2:]:
        if (match := re.match(r"  the (old|new) game alone: (.*), in (\d+) steps, first in step (\d+)", line)) is None:
            raise RuntimeError(f"no picture is named here: {line}")
        name, many, first = f"drawn, {match[1]}: {match[2]}", int(match[3]), int(match[4])
        found[name] = Group(steps, steps, many, first, [line])
    for name, group in list(found.items()):
        of_it = name.removeprefix("drawn, old: ")
        other = found.get(f"drawn, new: {of_it}")
        if of_it == name or other is None or (group.differ, group.first) != (other.differ, other.first):
            continue
        del found[name], found[f"drawn, new: {of_it}"]
        found[f"drawn, both: {of_it}"] = Group(steps, steps, group.differ, group.first, group.named + other.named)
    return found


def compare_a_day(folder: Path, day: str, but_for: list[Known]) -> bool:
    is_well = True
    with tempfile.TemporaryDirectory() as made:
        work = Path(made)
        old, old_log = work / "old.walk", work / "old.log"
        new, new_log = work / "new.walk", work / "new.log"
        recorded = kept(folder, day)
        old.write_bytes(recorded[f"{day}.walk"])
        old_log.write_bytes(recorded[f"{day}.log"])
        left = work / "left.json"
        plans = work / "plans.txt"
        told = "--log", new_log, "--plans", plans, "--run-left", left
        played = of_the_program("play", old, new, "--whole", ALL_STEPS, *told)
        if played.returncode != 0:
            print(f"{day}: the new game does not play it: {played.stderr.strip()}")
            return False
        if (has := steps_in(new)) != (of := steps_in(old)):
            print(f"{day}: the new game's walk ends after {has} steps of {of}")
            is_well = False
        but_these = "--without-events", ",".join(LEFT_OUT)
        said = of_the_program("compare", old, new, "--before", "0", "--without", f"{UNSAID},drawn", *but_these)
        if said.returncode not in (0, 1, 3):
            print(f"{day}: {said.stderr.strip()}")
            return False
        found = groups_of(said.stdout)
        if (events := found["events"]).differ:
            of_rows, many = events_by_row(events_of(old.read_bytes()), events_of(new.read_bytes()))
            # Both read the same two files, so another number here is a fault of one of the two readings.
            if many != events.differ:
                raise RuntimeError(f"{day}: the events differ in {many} steps by their rows, and in {events.differ}")
            del found["events"]
            found |= of_rows
        log = of_the_program("logs", old_log, new_log)
        found["log"] = log_of(log.stdout)
        drawn = subprocess.run([STEPS / "seen.py", old, new], capture_output=True, text=True)
        found |= drawn_of(drawn.stdout)
        if (old_left := recorded.get(f"{day}.run")) is not None:
            found["the run it leaves"] = run_of(json.loads(old_left), json.loads(without_the_build(left.read_bytes())))
        if (old_plans := recorded.get(f"{day}.plans")) is not None:
            found["all that is planned and shut"] = plans_of(old_plans.decode(), plans.read_text())
    same = [name for name, group in found.items() if group.differ == 0 and group.things > 0]
    empty = [name for name, group in found.items() if group.differ == 0 and group.things == 0]
    steps = max(group.steps for group in found.values())
    print(
        f"{day}: {steps} steps. The same: {', '.join(same)}"
        + (f"; empty in both: {', '.join(empty)}" if empty else "")
    )
    for name, group in found.items():
        if group.differ == 0:
            continue
        line = next((line for line in but_for if line.is_of(day, name, group)), None)
        is_well = is_well and line is not None
        why = "NOT KNOWN" if line is None else line.why
        where = f", from step {group.first} on" if group.first else ""
        print(f"  {name}: differs in {group.differ}{where}: {why}")
        for named in group.named if line is None else []:
            print(f"    {named}")
    sys.stdout.flush()
    return is_well


def compare(folder: Path, wanted: list[str]) -> bool:
    if not is_as_recorded(folder, wanted):
        return False
    but_for = known()
    is_well = [compare_a_day(folder, day, but_for) for day in wanted].count(False) == 0
    print(f"Said by the old game alone, so in no day compared: {UNSAID}.")
    print(f"Left out of the events of every day: {', '.join(LEFT_OUT)}.")
    print("All as it should be." if is_well else "Something differs that differs.tsv does not have.")
    return is_well


COMMANDS: dict[str, Callable[[Path, list[str]], bool]] = {
    "sums": is_as_recorded,
    "compare": compare,
    "small": make_small,
}


def main() -> int:
    about = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter, usage=argparse.SUPPRESS
    )
    about.add_argument("command", choices=COMMANDS, help=argparse.SUPPRESS)
    about.add_argument("folder", type=Path, help=argparse.SUPPRESS)
    about.add_argument("names", nargs="*", help=argparse.SUPPRESS)
    asked = about.parse_args()
    if not asked.folder.is_dir():
        about.error(f"no such folder: {asked.folder}")
    wanted = days(asked.names)
    missing = [day for day in wanted if not (asked.folder / f"{day}.walk.gz").exists()]
    if missing:
        about.error(f"FOLDER does not have: {', '.join(missing)}")
    return 0 if COMMANDS[asked.command](asked.folder, wanted) else 1


if __name__ == "__main__":
    sys.exit(main())
