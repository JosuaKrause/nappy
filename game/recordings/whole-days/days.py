#!/usr/bin/env python3
"""The whole days of days.tsv, walked in the old game, played again in the new one, and laid beside each other.

    game/recordings/whole-days/days.py record FOLDER [NAME...]    # the old game walks those that FOLDER lacks
    game/recordings/whole-days/days.py again FOLDER [NAME...]     # it walks them once more: both have to be the same
    game/recordings/whole-days/days.py sums FOLDER [NAME...]      # holds what FOLDER has to large.sha256
    game/recordings/whole-days/days.py compare FOLDER [NAME...]   # the new game plays them, her place given; the table

`record` writes FOLDER/NAME.walk.gz with every step whole and FOLDER/NAME.log.gz, the lines of the run's log. `again`
writes their checksums into large.sha256 once both walks are the same, bit for bit. `compare` needs `sums` to hold for
what it compares. It says for each day which groups are the same to the last step and which are not, and holds what
differs to differs.tsv: it ends with 0 only where nothing else differs. --help has this text.
GODOT names the old game's binary, as for steps/record.sh, which walks the days.

Ends with 0 where all is as it should be, 1 where something differs or fails, 2 where it is not asked rightly.
"""

import argparse
import gzip
import hashlib
import re
import subprocess
import sys
import tempfile
from collections.abc import Callable
from dataclasses import dataclass
from fnmatch import fnmatchcase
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
ALL_STEPS = "1-99999"
# The kinds of line in a log that measure the machine.
OF_THE_CLOCK = b"texture", b"frame"


@dataclass(frozen=True)
class Day:
    name: str
    flags: tuple[str, ...]


@dataclass(frozen=True)
class Known:
    """A difference that is known: from which step on, in how many steps at most, and why. `day` and `group` are
    patterns."""

    day: str
    group: str
    first: int
    most: int
    why: str

    def is_of(self, day: str, name: str, group: Group) -> bool:
        is_there = fnmatchcase(day, self.day) and fnmatchcase(name, self.group)
        return is_there and group.first >= self.first and group.differ <= self.most


def rows(path: Path) -> list[list[str]]:
    lines = [line for line in path.read_text().splitlines() if line and not line.startswith("#")]
    return [line.split("\t") for line in lines[1:]]


def days(names: list[str]) -> list[Day]:
    all_of_them = [Day(row[0], tuple(row[2].split())) for row in rows(HERE / "days.tsv")]
    unknown = set(names) - {day.name for day in all_of_them}
    if unknown:
        raise SystemExit(f"days.py: days.tsv has no walk named {', '.join(sorted(unknown))}")
    return [day for day in all_of_them if not names or day.name in names]


def known() -> list[Known]:
    return [Known(row[0], row[1], int(row[2]), int(row[3]), row[4]) for row in rows(HERE / "differs.tsv")]


def without_the_clock(log: bytes) -> bytes:
    """A log without the lines that say how long the machine took, which are another in every play."""
    return b"".join(line for line in log.splitlines(keepends=True) if line[8:].split(b" ")[0] not in OF_THE_CLOCK)


def walk(day: Day, into: Path) -> tuple[bytes, bytes]:
    """The old game walks the day once: the walk's bytes and its log's."""
    file = into / f"{day.name}.walk"
    said = subprocess.run(
        [STEPS / "record.sh", file, day.name, "--whole", ALL_STEPS, "--once", "--log", "--", *day.flags],
        capture_output=True,
        text=True,
    )
    if said.returncode != 0:
        raise RuntimeError(f"{day.name} was not walked:\n{said.stdout}{said.stderr}")
    print("\n".join(line for line in said.stdout.splitlines() if "to the walk's end" in line), flush=True)
    return file.read_bytes(), without_the_clock(Path(f"{file}.log.txt").read_bytes())


def record(folder: Path, wanted: list[Day]) -> bool:
    for day in wanted:
        packed = folder / f"{day.name}.walk.gz"
        if packed.exists():
            continue
        with tempfile.TemporaryDirectory() as work:
            steps, log = walk(day, Path(work))
        (folder / f"{day.name}.log.gz").write_bytes(gzip.compress(log, 6, mtime=0))
        # The walk last: where it lies the day is there.
        packed.write_bytes(gzip.compress(steps, 6, mtime=0))
    return True


def sums() -> dict[str, str]:
    if not SUMS.exists():
        return {}
    return {name: of_it for of_it, name in (line.split("  ") for line in SUMS.read_text().splitlines())}


def kept(folder: Path, day: Day) -> dict[str, bytes]:
    steps, log = (gzip.decompress((folder / f"{day.name}.{what}.gz").read_bytes()) for what in ("walk", "log"))
    return {f"{day.name}.walk": steps, f"{day.name}.log": without_the_clock(log)}


def again(folder: Path, wanted: list[Day]) -> bool:
    is_well = True
    for day in wanted:
        first = kept(folder, day)
        with tempfile.TemporaryDirectory() as work:
            second = dict(zip(first, walk(day, Path(work)), strict=True))
        if first != second:
            print(f"{day.name}: the old game walked it otherwise the second time")
            is_well = False
            continue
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


def drawn_of(said: str) -> dict[str, Group]:
    """The picture as seen.py tells it: a group for each picture or line of text that differs, by its name."""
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
    return found


def compare_a_day(folder: Path, day: Day, but_for: list[Known]) -> bool:
    is_well = True
    with tempfile.TemporaryDirectory() as made:
        work = Path(made)
        old, old_log = work / "old.walk", work / "old.log"
        new, new_log = work / "new.walk", work / "new.log"
        for path, data in zip((old, old_log), kept(folder, day).values(), strict=True):
            path.write_bytes(data)
        played = of_the_program("play", old, new, "--whole", ALL_STEPS, "--log", new_log)
        if played.returncode != 0:
            print(f"{day.name}: the new game does not play it: {played.stderr.strip()}")
            return False
        said = of_the_program("compare", old, new, "--before", "0", "--without", f"{UNSAID},drawn")
        if said.returncode not in (0, 1, 3):
            print(f"{day.name}: {said.stderr.strip()}")
            return False
        found = groups_of(said.stdout)
        log = of_the_program("logs", old_log, new_log)
        found["log"] = log_of(log.stdout)
        drawn = subprocess.run([STEPS / "seen.py", old, new], capture_output=True, text=True)
        found |= drawn_of(drawn.stdout)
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
    missing = [day.name for day in wanted if not (asked.folder / f"{day.name}.walk.gz").exists()]
    if missing and asked.command != "record":
        about.error(f"not recorded yet: {', '.join(missing)}")
    return 0 if COMMANDS[asked.command](asked.folder, wanted) else 1


if __name__ == "__main__":
    sys.exit(main())
