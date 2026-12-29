#!/usr/bin/env python3
"""Counts which moments of moments.tsv the walks come to that both games are compared on, step by step.

    game/recordings/moments/count.sh compared FOLDER RECORDINGS [NAME...]   # play those FOLDER lacks, then the sum
    game/recordings/moments/count.sh compared --sum FOLDER                  # the sum of what FOLDER holds
    game/recordings/moments/count.sh compared --keep FOLDER                 # the sum, written down in met.tsv

The walks are those of ../whole-days/days.tsv, ../steps/small.tsv and ../sittings/sittings.tsv. The old game plays each
once more with count.gd looking on, and it counts only where it is the walk that was recorded: its last step, or each
picture of a sitting, is held against the recording. RECORDINGS is the folder of the whole days (days.py); a walk
that is not there is said and not counted.

The sum says how many moments are met, names each that is not with its line of missing.tsv, and ends with 1 where a
moment that met.tsv has is met no more, or where one is neither met nor in missing.tsv. --help has this text.
"""

import argparse
import gzip
import subprocess
import sys
import tempfile
from dataclasses import dataclass
from pathlib import Path

HERE = Path(__file__).resolve().parent
RECORDINGS = HERE.parent
sys.path.insert(0, str(RECORDINGS / "whole-days"))
sys.path.insert(0, str(RECORDINGS / "steps"))

from days import ALL_STEPS, days, rows, steps_in, without_the_build  # noqa: E402
from last_step import READ, last_step  # noqa: E402

MET = HERE / "met.tsv"
MISSING = HERE / "missing.tsv"
STEPS = RECORDINGS / "steps"
SITTINGS = RECORDINGS / "sittings"


@dataclass(frozen=True)
class Walk:
    name: str
    recording: Path
    """What it is held to, packed."""
    words: tuple[str, ...]
    """What record.sh takes before the game's own flags."""
    flags: tuple[str, ...]
    after: str = "-"


def walks(recordings: Path) -> list[Walk]:
    whole = [
        Walk(
            day.name,
            recordings / f"{day.name}.walk.gz",
            ("--whole", ALL_STEPS, *day.asks),
            day.flags,
            day.after,
        )
        for day in days([])
    ]
    small = [
        Walk(
            f"small-{name}",
            STEPS / "small" / f"{name}.walk.gz",
            (),
            tuple(how.split()),
        )
        for name, _steps, how in rows(STEPS / "small.tsv")
    ]
    return whole + small


def sittings() -> list[str]:
    return [f"sitting-{row[0]}" for row in rows(SITTINGS / "sittings.tsv")]


def ran(*words: str | Path) -> bool:
    said = subprocess.run(words, capture_output=True, text=True)
    if said.returncode != 0:
        print(f"{said.stdout}{said.stderr}".strip())
    return said.returncode == 0


def count_a_walk(folder: Path, recordings: Path, walk: Walk) -> bool:
    """Play `walk` with the counter looking on; whether it was the one recorded. Only then it is counted."""
    with tempfile.TemporaryDirectory() as made:
        work = Path(made)
        old, file = work / "old.walk", work / walk.name
        old.write_bytes(gzip.decompress(walk.recording.read_bytes()))
        # Ended where the recording ends, a walk whose rig quits the game in mid-day has a last step to hold too.
        words: list[str | Path] = [*walk.words, "--steps", str(steps_in(old))]
        if walk.after != "-":
            begun_on, stood = work / "begun-on.json", folder / f"{walk.after}.stands.json"
            begun_on.write_bytes(gzip.decompress((recordings / f"{walk.after}.run.gz").read_bytes()))
            words += ["--run", begun_on]
            if stood.exists():
                words += ["--after", stood]
            else:
                print(f"{walk.name}: {walk.after} is not counted yet, so nothing it carries on is")
        if not ran(STEPS / "record.sh", "moments", file, walk.name, *words, "--", *walk.flags):
            return False
        one, two = last_step(old), last_step(file)
        differs = [group for group in READ if one.get(group) != two.get(group)]
        left, is_left = recordings / f"{walk.name}.run.gz", Path(f"{file}.run.json")
        if left.exists() and gzip.decompress(left.read_bytes()) != without_the_build(is_left.read_bytes()):
            differs.append("the run it leaves")
        if differs:
            print(f"{walk.name}: not the walk that was recorded: {', '.join(differs)}")
            return False
        keep(folder, file)
    return True


def keep(folder: Path, file: Path) -> None:
    # What was met last: where it lies the walk is counted.
    for what in ("facts.tsv", "stands.json", "met.tsv"):
        if (made := Path(f"{file}.{what}")).exists():
            (folder / made.name).write_bytes(made.read_bytes())
    lines = len(Path(f"{file}.met.tsv").read_text().splitlines())
    print(f"{file.name}: {lines} moments", flush=True)


def count_a_sitting(folder: Path, name: str) -> bool:
    with tempfile.TemporaryDirectory() as made:
        file, sitting = Path(made) / name, name.removeprefix("sitting-")
        if not ran(SITTINGS / "record.sh", "moments", sitting, file):
            return False
        for old, new in ((f"{sitting}.gz", file), (f"{sitting}.kept.gz", Path(f"{file}.kept"))):
            packed = SITTINGS / "small" / old
            if packed.exists() and gzip.decompress(packed.read_bytes()) != new.read_bytes():
                print(f"{name}: not the sitting that was recorded")
                return False
        keep(folder, file)
    return True


def count(folder: Path, recordings: Path, names: list[str]) -> bool:
    all_walks, all_sittings, is_well = walks(recordings), sittings(), True
    if unknown := set(names) - {walk.name for walk in all_walks} - set(all_sittings):
        raise SystemExit(f"compared.py: no walk is named {', '.join(sorted(unknown))}")
    for walk in all_walks:
        if (names and walk.name not in names) or (folder / f"{walk.name}.met.tsv").exists():
            continue
        if not walk.recording.exists():
            print(f"{walk.name}: not recorded in {recordings}, so not counted")
            is_well = False
            continue
        is_well &= count_a_walk(folder, recordings, walk)
    for name in all_sittings:
        if (not names or name in names) and not (folder / f"{name}.met.tsv").exists():
            is_well &= count_a_sitting(folder, name)
    return is_well


def met_in(folder: Path) -> dict[str, tuple[str, str]]:
    """Each moment met with the first walk that comes to it, in the order of the tables, and the step."""
    found = dict[str, tuple[str, str]]()
    for name in [walk.name for walk in walks(folder)] + sittings():
        if (file := folder / f"{name}.met.tsv").exists():
            for line in file.read_text().splitlines():
                moment, step = line.split("\t")[:2]
                found.setdefault(moment, (name, step))
    return found


def sum_up(folder: Path, is_kept: bool) -> bool:
    all_of_them = [walk.name for walk in walks(folder)] + sittings()
    counted = [name for name in all_of_them if (folder / f"{name}.met.tsv").exists()]
    if not counted:
        raise SystemExit(f"compared.py: no walk is counted in {folder}")
    whats = {row[0]: row[2] for row in rows(RECORDINGS / "moments.tsv")}
    met = met_in(folder)
    print(f"{len(met)} of {len(whats)} moments met on {len(counted)} walks of {len(all_of_them)}.")
    if is_kept:
        old = MET.read_text().splitlines(keepends=True) if MET.exists() else []
        head = [line for line in old if line.startswith("#")]
        lines = [f"{name}\t{met[name][0]}\t{met[name][1]}\n" for name in whats if name in met]
        MET.write_text("".join([*head, "moment\twalk\tstep\n", *lines]))
    before = {row[0]: row[1] for row in rows(MET)} if MET.exists() else {}
    known = {row[0]: row for row in rows(MISSING)} if MISSING.exists() else {}
    is_well = True
    for name, walk in before.items():
        if name not in met:
            is_well = False
            print(f"MET NO MORE {name}: met.tsv has it on {walk}")
    for name in known:
        if name in met or name not in whats:
            is_well = False
            who = f", {met[name][0]} meets it" if name in met else ""
            print(f"NOT MISSING {name}: take its line out of missing.tsv{who}")
    missing = [name for name in whats if name not in met]
    order = {name: place for place, name in enumerate(known)}
    for name in sorted(missing, key=lambda name: order.get(name, -1)):
        if name in known:
            _, weight, script, how = known[name]
            tried = "" if script == "-" else f" (scripts.tsv: {script})"
            print(f"missing {name}: {whats[name]}. {weight}: {how}{tried}")
        else:
            is_well = False
            print(f"MISSING {name}: {whats[name]}. No line in missing.tsv says how it is met")
    return is_well


def main() -> int:
    about = argparse.ArgumentParser(
        description=__doc__,
        formatter_class=argparse.RawDescriptionHelpFormatter,
        usage="count.sh compared FOLDER RECORDINGS [NAME...] | --sum FOLDER | --keep FOLDER",
    )
    about.add_argument("--sum", action="store_true", help=argparse.SUPPRESS)
    about.add_argument("--keep", action="store_true", help=argparse.SUPPRESS)
    about.add_argument("folder", type=Path, help=argparse.SUPPRESS)
    about.add_argument("recordings", nargs="?", type=Path, help=argparse.SUPPRESS)
    about.add_argument("names", nargs="*", help=argparse.SUPPRESS)
    asked = about.parse_args()
    only_the_sum = asked.sum or asked.keep
    if only_the_sum == (asked.recordings is not None):
        about.error("a folder and the recordings, or --sum or --keep and a folder")
    for folder in (asked.folder, asked.recordings):
        if folder is not None and not folder.is_dir():
            about.error(f"no such folder: {folder}")
    is_well = only_the_sum or count(asked.folder, asked.recordings, asked.names)
    return 0 if sum_up(asked.folder, asked.keep) and is_well else 1


if __name__ == "__main__":
    sys.exit(main())
