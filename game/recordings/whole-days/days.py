#!/usr/bin/env python3
"""The whole days of days.tsv, walked in the old game, played again in the new one, and laid beside each other.

    game/recordings/whole-days/days.py record FOLDER [NAME...]    # the old game walks those that FOLDER lacks
    game/recordings/whole-days/days.py again FOLDER [NAME...]     # it walks them once more: both have to be the same
    game/recordings/whole-days/days.py sums FOLDER [NAME...]      # holds what FOLDER has to large.sha256
    game/recordings/whole-days/days.py compare FOLDER [NAME...]   # the new game plays them, her place given; the table
    game/recordings/whole-days/days.py small FOLDER [NAME...]     # cuts those of small.tsv out, for every check

`record` writes FOLDER/NAME.walk.gz with every step whole, FOLDER/NAME.log.gz, the lines of the run's log,
FOLDER/NAME.plans.gz, all that is planned and shut in the city as the walk begins and ends, and FOLDER/NAME.run.gz, the
run the day leaves in the form of a save, on which a walk that comes after it begins. `again`
writes their checksums into large.sha256 once both walks are the same, bit for bit. `compare` needs `sums` to hold for
what it compares. It says for each day which groups are the same to the last step and which are not, and holds what
differs to differs.tsv: it ends with 0 only where nothing else differs. --help has this text.
GODOT names the old game's binary, as for steps/record.sh, which walks the days.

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
OF_A_GROUP = re.compile(r'^  "(?P<group>[^"]+)": (?P<things>\d+) things in (?P<steps>\d+) steps(?P<rest>.*)$')
DIFFERING = re.compile(r"; (?P<many>\d+) of \d+ steps differ, the first is (?P<first>\d+)")
WIDTHS = {"u8": 1, "u32": 4, "i32": 4, "f32": 4, "f64": 8, "word": 4}
ALL_STEPS = "1-99999"
# The kinds of line in a log that measure the machine.
OF_THE_CLOCK = b"texture", b"frame"


@dataclass(frozen=True)
class Day:
    name: str
    flags: tuple[str, ...]
    after: str
    """The walk whose run it begins on, `-` where it is a fresh run of its flags."""
    asks: tuple[str, ...]
    """What the recorder is asked for besides: `--past N`, `--then KEYS` and `--from N`, with which `how` may begin."""

    @classmethod
    def of(cls, row: list[str]) -> Day:
        flags = tuple(row[3].split())
        asks = tuple[str, ...]()
        while flags[0] in ("--past", "--then", "--from"):
            asks, flags = asks + flags[:2], flags[2:]
        return cls(row[0], flags, row[2], asks)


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


def days(names: list[str]) -> list[Day]:
    all_of_them = [Day.of(row) for row in rows(HERE / "days.tsv")]
    unknown = set(names) - {day.name for day in all_of_them}
    if unknown:
        raise SystemExit(f"days.py: days.tsv has no walk named {', '.join(sorted(unknown))}")
    return [day for day in all_of_them if not names or day.name in names]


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


def walk(folder: Path, day: Day, into: Path) -> dict[str, bytes]:
    """The old game walks the day once: the walk's bytes, its log's and those of the run it leaves."""
    file, begun_on = into / f"{day.name}.walk", into / "begun-on.json"
    further: list[str | Path] = []
    if day.after != "-":
        begun_on.write_bytes(gzip.decompress((folder / f"{day.after}.run.gz").read_bytes()))
        further = ["--run", begun_on]
    further += day.asks
    said = subprocess.run(
        [STEPS / "record.sh", file, day.name, "--whole", ALL_STEPS, "--once", "--log", *further, "--", *day.flags],
        capture_output=True,
        text=True,
    )
    if said.returncode != 0:
        raise RuntimeError(f"{day.name} was not walked:\n{said.stdout}{said.stderr}")
    print("\n".join(line for line in said.stdout.splitlines() if "to the walk's end" in line), flush=True)
    log = without_the_clock(Path(f"{file}.log.txt").read_bytes())
    plans = Path(f"{file}.plans.txt").read_bytes()
    made = {f"{day.name}.log": log, f"{day.name}.plans": plans, f"{day.name}.walk": file.read_bytes()}
    if (left := Path(f"{file}.run.json")).exists():
        made[f"{day.name}.run"] = without_the_build(left.read_bytes())
    return made


def record(folder: Path, wanted: list[Day]) -> bool:
    for day in wanted:
        packed = folder / f"{day.name}.walk.gz"
        if packed.exists():
            continue
        with tempfile.TemporaryDirectory() as work:
            made = walk(folder, day, Path(work))
        # The walk last: where it lies the day is there.
        for name in sorted(made, key=lambda name: name.endswith(".walk")):
            (folder / f"{name}.gz").write_bytes(gzip.compress(made[name], 6, mtime=0))
    return True


def sums() -> dict[str, str]:
    if not SUMS.exists():
        return {}
    return {name: of_it for of_it, name in (line.split("  ") for line in SUMS.read_text().splitlines())}


def kept(folder: Path, day: Day) -> dict[str, bytes]:
    steps, log = (gzip.decompress((folder / f"{day.name}.{what}.gz").read_bytes()) for what in ("walk", "log"))
    found = {f"{day.name}.walk": steps, f"{day.name}.log": without_the_clock(log)}
    for name in (f"{day.name}.run", f"{day.name}.plans"):
        if (packed := folder / f"{name}.gz").exists():
            found[name] = gzip.decompress(packed.read_bytes())
    return found


def again(folder: Path, wanted: list[Day]) -> bool:
    is_well = True
    for day in wanted:
        first = kept(folder, day)
        with tempfile.TemporaryDirectory() as work:
            second = walk(folder, day, Path(work))
        if any(second.get(name) != data for name, data in first.items()):
            print(f"{day.name}: the old game walked it otherwise the second time")
            is_well = False
            continue
        # A day walked before the recorder wrote the plans has none yet.
        for name in second.keys() - first.keys():
            (folder / f"{name}.gz").write_bytes(gzip.compress(second[name], 6, mtime=0))
        first |= second
        lines = sums() | {name: hashlib.sha256(data).hexdigest() for name, data in first.items()}
        SUMS.write_text("".join(f"{lines[name]}  {name}\n" for name in sorted(lines)))
        print(f"{day.name}: twice the same", flush=True)
    return is_well


def is_as_recorded(folder: Path, wanted: list[Day]) -> bool:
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


def cut(walk: bytes, most: int) -> bytes:
    """A walk whose steps are all whole, made small: `given` whole, a fingerprint of each group both games say but the
    picture, which is never the same to the last thing, and nothing of the rest (../steps/README.md has the form)."""
    head_ends = 12 + struct.unpack_from("<I", walk, 8)[0]
    lines = walk[12:head_ends].decode().split("\n")
    rows = [line.split("\t") for line in lines if line.startswith("group\t")]
    groups = [(row[1], sum(WIDTHS[quantity.rsplit(":", 1)[1]] for quantity in row[2:])) for row in rows]
    has = next(int(line.split("\t")[1]) for line in lines if line.startswith("steps\t"))
    most = most or has
    lines = [f"steps\t{most}" if line.startswith("steps\t") else line for line in lines]
    head = "\n".join(lines).encode()
    made = bytearray(walk[:8] + struct.pack("<I", len(head)) + head)
    at, written = head_ends, 0
    while walk[at : at + 1] != b"E" and written < most:
        if walk[at : at + 1] == b"W":
            at += 7 + struct.unpack_from("<H", walk, at + 5)[0]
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


def make_small(folder: Path, wanted: list[Day]) -> bool:
    cuts = {row[0]: Cut(row[0], int(row[1])) for row in rows(HERE / "small.tsv")}
    for day in wanted:
        if (of_it := cuts.get(day.name)) is None:
            continue
        found = kept(folder, day)
        found[f"{day.name}.walk"] = cut(found[f"{day.name}.walk"], of_it.steps)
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


def compare_a_day(folder: Path, day: Day, but_for: list[Known]) -> bool:
    is_well = True
    with tempfile.TemporaryDirectory() as made:
        work = Path(made)
        old, old_log = work / "old.walk", work / "old.log"
        new, new_log = work / "new.walk", work / "new.log"
        recorded = kept(folder, day)
        old.write_bytes(recorded[f"{day.name}.walk"])
        old_log.write_bytes(recorded[f"{day.name}.log"])
        left = work / "left.json"
        plans = work / "plans.txt"
        told = "--log", new_log, "--plans", plans, "--run-left", left
        played = of_the_program("play", old, new, "--whole", ALL_STEPS, *told)
        if played.returncode != 0:
            print(f"{day.name}: the new game does not play it: {played.stderr.strip()}")
            return False
        if (has := steps_in(new)) != (of := steps_in(old)):
            print(f"{day.name}: the new game's walk ends after {has} steps of {of}")
            is_well = False
        said = of_the_program("compare", old, new, "--before", "0", "--without", f"{UNSAID},drawn")
        if said.returncode not in (0, 1, 3):
            print(f"{day.name}: {said.stderr.strip()}")
            return False
        found = groups_of(said.stdout)
        log = of_the_program("logs", old_log, new_log)
        found["log"] = log_of(log.stdout)
        drawn = subprocess.run([STEPS / "seen.py", old, new], capture_output=True, text=True)
        found |= drawn_of(drawn.stdout)
        if (old_left := recorded.get(f"{day.name}.run")) is not None:
            found["the run it leaves"] = run_of(json.loads(old_left), json.loads(without_the_build(left.read_bytes())))
        if (old_plans := recorded.get(f"{day.name}.plans")) is not None:
            found["all that is planned and shut"] = plans_of(old_plans.decode(), plans.read_text())
    same = [name for name, group in found.items() if group.differ == 0 and group.things > 0]
    empty = [name for name, group in found.items() if group.differ == 0 and group.things == 0]
    steps = max(group.steps for group in found.values())
    print(
        f"{day.name}: {steps} steps. The same: {', '.join(same)}"
        + (f"; empty in both: {', '.join(empty)}" if empty else "")
    )
    for name, group in found.items():
        if group.differ == 0:
            continue
        line = next((line for line in but_for if line.is_of(day.name, name, group)), None)
        is_well = is_well and line is not None
        why = "NOT KNOWN" if line is None else line.why
        where = f", from step {group.first} on" if group.first else ""
        print(f"  {name}: differs in {group.differ}{where}: {why}")
        for named in group.named if line is None else []:
            print(f"    {named}")
    sys.stdout.flush()
    return is_well


def compare(folder: Path, wanted: list[Day]) -> bool:
    if not is_as_recorded(folder, wanted):
        return False
    but_for = known()
    is_well = [compare_a_day(folder, day, but_for) for day in wanted].count(False) == 0
    print(f"Said by the old game alone, so in no day compared: {UNSAID}.")
    print("All as it should be." if is_well else "Something differs that differs.tsv does not have.")
    return is_well


COMMANDS: dict[str, Callable[[Path, list[Day]], bool]] = {
    "record": record,
    "again": again,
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
    first_owed = [day for day in wanted if day.after != "-" and not (asked.folder / f"{day.after}.walk.gz").exists()]
    if asked.command == "record" and any(day.after not in [one.name for one in wanted] for day in first_owed):
        about.error(f"the walk before is not recorded yet: {', '.join(day.after for day in first_owed)}")
    missing = [day.name for day in wanted if not (asked.folder / f"{day.name}.walk.gz").exists()]
    if missing and asked.command != "record":
        about.error(f"not recorded yet: {', '.join(missing)}")
    return 0 if COMMANDS[asked.command](asked.folder, wanted) else 1


if __name__ == "__main__":
    sys.exit(main())
