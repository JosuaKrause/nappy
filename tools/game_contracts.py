#!/usr/bin/env python3
"""Says whether every name one part of the old game takes from another is met by a contract of the new one.

    tools/game_contracts.py            # every failure, and exit code 1 where there is one
    tools/game_contracts.py --count    # how many names each part takes, and how many of them are met

Three things are read:

- `src/`, for which script names which class. The old game stands still, so this is the same every time;
- `game/parts-of-the-old-game.tsv`, for the part that answers for each script;
- `game/contracts.tsv`, one line a name: the part, its old class, the class it names, the kind (moved, made, trait),
  what meets it, and what of that class is still to be met elsewhere. What meets it is one or more names with a space
  between, each `crate::name`, `crate::module::name` or `crate::Type::name`.

What fails: a script in no part or in two, a name with no line, a line for no name (the script no longer takes it), a
line twice, a line that says something is still to be met, and a name of the last-but-one column that its crate does not
have. `the-game::Class` says that the root makes the part's own type of that class; there the class has to be one of
the old game, since the part that will have it may still be empty.

**The part that names everybody is left out** (`the-game`, `rigs`, `scene-recipes`), and so is a contract that names a
part: that is turned round in the contract and is no name a part waits for.

It goes with the old game: after the switch there is nothing left to read.
"""

from __future__ import annotations

import argparse
import collections
import re
import sys
from dataclasses import dataclass
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CONTRACTS = ("base", "rows", "facts", "ports", "paint")
NAMES_EVERYBODY = ("the-game", "rigs", "scene-recipes")
KINDS = ("moved", "made", "trait")

# Two autoloads are named in the code by another word than their file.
NAMED = {"tuning": "Tuning", "event_bus": "EventBus"}
TEXT = re.compile(r'"(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\'')
WORD = re.compile(r"\b[A-Za-z_]\w*\b")
CLASS_NAME = re.compile(r"^class_name\s+(\w+)", re.M)
SCRIPT_PATH = re.compile(r"res://(src/[\w/]+\.gd)")
DEFINES = re.compile(r"\b(?:fn|struct|enum|trait|type|const|static|mod|union)\s+(\w+)")
RE_EXPORT = re.compile(r"\bpub use [^;]*;")
# A variant or a field: a name at the beginning of a line, before what a variant or a field goes on with.
MEMBER = re.compile(r"^\s*(?:pub\s+)?(\w+)\s*(?:[,:({=]|$)", re.M)


@dataclass(frozen=True)
class Name:
    """One class that one script of a part takes from another part."""

    part: str
    script: str
    takes: str


@dataclass(frozen=True)
class Line:
    """One line of the list."""

    at: int
    name: Name
    kind: str
    met_by: tuple[str, ...]
    still: str


def code_of(text: str) -> str:
    """The script without its comments. A text stays, since a path to a script stands in one."""
    kept = []
    for line in text.splitlines():
        without = TEXT.sub(lambda match: "_" * len(match.group()), line)
        cut = without.find("#")
        kept.append(line if cut < 0 else line[:cut])
    return "\n".join(kept)


def scripts(source: Path) -> dict[str, str]:
    """The code of every script, by its class's name or, where it has none, its file's."""
    found = {}
    for path in sorted(source.rglob("*.gd")):
        text = path.read_text(encoding="utf-8")
        named = CLASS_NAME.search(text)
        found[named.group(1) if named else NAMED.get(path.stem, path.stem)] = code_of(text)
    return found


def files(source: Path) -> dict[str, str]:
    """The name of each script by its path as the code writes it."""
    found = {}
    for path in sorted(source.rglob("*.gd")):
        named = CLASS_NAME.search(path.read_text(encoding="utf-8"))
        found[f"src/{path.relative_to(source).as_posix()}"] = (
            named.group(1) if named else NAMED.get(path.stem, path.stem)
        )
    return found


def rows(path: Path, columns: int) -> list[tuple[int, list[str]]]:
    """The lines of a table with their numbers; a short one is filled up."""
    found = []
    for at, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
        if line.strip() and not line.startswith("#"):
            cells = line.split("\t")
            found.append((at, cells + [""] * (columns - len(cells))))
    return found


def taken(source: Path, part_of: dict[str, str]) -> set[Name]:
    """Every name a part takes from another part."""
    codes, by_path = scripts(source), files(source)
    # A script with no class of its own is reached by its path alone: `main` is also a word for a street.
    classes = {name for path, name in by_path.items() if name in NAMED.values() or name != Path(path).stem}
    found = set()
    for script, code in codes.items():
        part = part_of.get(script, "")
        if not part or part in CONTRACTS or part in NAMES_EVERYBODY:
            continue
        words = set(WORD.findall(TEXT.sub('""', code))) & classes
        words |= {by_path[path] for path in SCRIPT_PATH.findall(code) if path in by_path}
        for word in words - {script}:
            there = part_of.get(word, "")
            if there and there != part and there not in CONTRACTS:
                found.add(Name(part, script, word))
    return found


def names_of(crate: Path) -> set[str]:
    """Every name the crate's source defines: items, and the variants and fields in them."""
    found: set[str] = set()
    for path in crate.glob("src/**/*.rs"):
        text = "\n".join(line.split("//")[0] for line in path.read_text(encoding="utf-8").splitlines())
        found |= set(DEFINES.findall(text)) | set(MEMBER.findall(text))
        for shared in RE_EXPORT.findall(text):
            found |= set(WORD.findall(shared))
    return found


def check(root: Path) -> list[str]:
    """Every failure."""
    game = root / "game"
    table, listed = game / "parts-of-the-old-game.tsv", game / "contracts.tsv"
    failures = []
    codes = scripts(root / "src")
    part_of: dict[str, str] = {}
    for at, (script, part, *_) in rows(table, 2):
        if script in part_of:
            failures.append(f"{table.name}:{at}: {script} stands here twice")
        if script not in codes:
            failures.append(f"{table.name}:{at}: src/ has no {script}")
        if not (game / "crates" / part).is_dir():
            failures.append(f"{table.name}:{at}: there is no crate {part}")
        part_of[script] = part
    failures += [f"{table.name}: {script} is in no part" for script in sorted(codes.keys() - part_of.keys())]

    wanted = taken(root / "src", part_of)
    crates = {crate: names_of(game / "crates" / crate) for crate in CONTRACTS}
    seen: set[Name] = set()
    for line in lines(listed):
        where = f"{listed.name}:{line.at}: {line.name.script} takes {line.name.takes}"
        if line.name in seen:
            failures.append(f"{where}: a second line")
        seen.add(line.name)
        if line.name not in wanted:
            failures.append(f"{where}: the old game does not, or not across this border")
        if line.kind not in KINDS:
            failures.append(f"{where}: {line.kind or 'nothing'} is no kind")
        if line.still:
            failures.append(f"{where}: still to be met: {line.still}")
        if not line.met_by:
            failures.append(f"{where}: nothing meets it")
        failures += [f"{where}: {fault}" for name in line.met_by if (fault := missing(name, crates, codes))]
    for name in sorted(wanted - seen, key=lambda name: (name.part, name.script, name.takes)):
        failures.append(f"{listed.name}: no line for {name.part}'s {name.script}, which takes {name.takes}")
    return failures


def lines(listed: Path) -> list[Line]:
    """The list's lines."""
    return [
        Line(at, Name(part, script, takes), kind, tuple(met_by.split()), still.strip())
        for at, (part, script, takes, kind, met_by, still, *_) in rows(listed, 6)
    ]


def missing(name: str, crates: dict[str, set[str]], codes: dict[str, str]) -> str:
    """What the crate a name starts with lacks of it, or nothing."""
    crate, *path = name.split("::")
    if crate == "the-game":
        return "" if path and path[0] in codes else f"{name}: the old game has no such class"
    if crate not in crates:
        return f"{name}: {crate} is no contract"
    lacks = [step for step in path if step not in crates[crate]]
    return f"{crate} has no {'::'.join(lacks)} ({name})" if lacks or not path else ""


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--count", action="store_true", help="the names each part takes, and how many are met")
    asked = parser.parse_args()
    if asked.count:
        part_of = {script: part for _, (script, part, *_) in rows(ROOT / "game/parts-of-the-old-game.tsv", 2)}
        wanted = taken(ROOT / "src", part_of)
        met = {line.name for line in lines(ROOT / "game/contracts.tsv") if line.met_by and not line.still}
        for part, count in sorted(collections.Counter(name.part for name in wanted).items()):
            print(f"{part:34}{count:5}{sum(name.part == part for name in wanted & met):5}")
        print(f"{'in all':34}{len(wanted):5}{len(wanted & met):5}")
        return 0
    failures = check(ROOT)
    for failure in failures:
        print(failure, file=sys.stderr)
    if not failures:
        print("every name is met")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
