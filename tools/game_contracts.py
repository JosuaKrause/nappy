#!/usr/bin/env python3
"""Says whether every name one part of the old game takes from another is met by a contract of the new one.

    tools/game_contracts.py            # every failure, and exit code 1 where there is one
    tools/game_contracts.py --count    # how many names each part takes, and how many of them are met
    tools/game_contracts.py --count-calls    # how many calls are met and open, and which parts ask each other for much
    tools/game_contracts.py --write-calls    # the lists of calls anew, every answer in them kept

A part stops at a call and not at a class, so there are two lists, of the names and of the calls.

**The names.** Three things are read:

- `src/`, for which script names which class. The old game stands still, so this is the same every time;
- `game/parts-of-the-old-game.tsv`, for the part that answers for each script;
- `game/contracts.tsv`, one line a name: the part, its old class, the class it names, the kind (moved, made, trait),
  what meets it, and what of that class is still to be met elsewhere. What meets it is one or more names with a space
  between, each `crate::name`, `crate::module::name` or `crate::Type::name`. A name after a type is looked up in that
  type's own body and its `impl`s, one after a module in that module's file.

What fails: a script in no part or in two, a name with no line, a line for no name (the script no longer takes it), a
line twice, a line that says something is still to be met, and a name of the last-but-one column that its crate does not
have. `the-game::Class` says that the root makes the part's own type of that class; there the class has to be one of
the old game, since the part that will have it may still be empty.

**The calls**, `game/calls/`: a line for each member of a class that a part asks of another part or a contract, found by
`tools/lib_old_game_calls.py`, which says what counts as one. The lists are three, by who has to meet the call:
`events.tsv`, `her-crowd-and-seen.tsv` and `tables.tsv` for what lies in `base`, `rows` and `facts`. A line: the asking
part, the class, the member (`?` for a class that cannot be told), how it is asked, how often, one place, and the
answer:

- the head that meets it, written as in the first list, more than one with a space between;
- `away: ` and why nobody asks it in the new game;
- nothing, or `maybe: ` and a head of the same name elsewhere in the crate or of another part's line: both are open.

`--write-calls` keeps every answer whose head is still there. It fills by itself what has the same name in what
answers for the class, and gives a line without an answer the head that another part's line for the same member has,
as a `maybe: `, since the two may ask it for different reasons. What fails: a head its crate does not have, one
that is another part's own business (`ONLY_FOR`: how the modules of `an-event` speak with each other), a call with no
line, a line for no call, and **an open line of a part that has a body**, a function of its crate, its tests
left out, that does more than `todo!()`: the first author of a part closes its lines before writing one. The parts
whose lines are open are named, with how many.

**The part that names everybody is left out** (`the-game`, `rigs`, `scene-recipes`), and so is a contract that names a
part: that is turned round in the contract and is no name a part waits for.

It goes with the old game: after the switch there is nothing left to read.
"""

from __future__ import annotations

import argparse
import collections
import itertools
import re
import sys
from collections.abc import Collection
from dataclasses import dataclass
from pathlib import Path

import lib_old_game_calls as old_game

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
# What another crate can name: `pub` alone, since `pub(crate)` is closed to it.
OPENS = re.compile(r"\bpub\s+(?:const\s+)?(?:fn|struct|enum|trait|type|const|static|mod|union)\s+(\w+)")
RE_EXPORT = re.compile(r"\bpub use [^;]*;")
# What has members of its own. An `impl` is named by what it is for.
HAS_MEMBERS = re.compile(r"\b(struct|enum|trait|union|impl)\b([^;{]*)\{")
RUST_TEXT = re.compile(r'"(?:\\.|[^"\\])*"', re.S)
# A variant, and a field others can read: a name at the beginning of a piece between two commas.
VARIANT = re.compile(r"^\s*(?:#\[\s*\]\s*)*(\w+)")
FIELD = re.compile(r"^\s*(?:#\[\s*\]\s*)*pub\s+(\w+)")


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


@dataclass(frozen=True)
class Crate:
    """The names a crate gives to others: all of them, those of each module's file, and the members of each type."""

    names: frozenset[str]
    modules: dict[str, frozenset[str]]
    members: dict[str, frozenset[str]]


def names_of(crate: Path) -> Crate:
    """Every name the crate's source defines that another crate can name."""
    names: set[str] = set()
    modules: dict[str, frozenset[str]] = {}
    members: dict[str, set[str]] = collections.defaultdict(set)
    for path in crate.glob("src/**/*.rs"):
        text = "\n".join(line.split("//")[0] for line in path.read_text(encoding="utf-8").splitlines())
        text = RUST_TEXT.sub('""', text)
        here = set(OPENS.findall(text))
        for shared in RE_EXPORT.findall(text):
            here |= set(WORD.findall(shared))
        for block in HAS_MEMBERS.finditer(text):
            kind, head = block.groups()
            if named := type_of(kind, head):
                members[named] |= members_in(kind, inside(text, block.end()), " for " in outside(head, "<", ">"))
        module = path.parent.name if path.stem in ("mod", "lib") else path.stem
        shared_here = {word for shared in RE_EXPORT.findall(text) for word in WORD.findall(shared)}
        modules[module] = modules.get(module, frozenset()) | set(OPENS.findall(outside(text, "{", "}"))) | shared_here
        names |= here
    return Crate(frozenset(names), modules, {named: frozenset(those) for named, those in members.items()})


def type_of(kind: str, head: str) -> str:
    """The type a block belongs to, by what stands before its brace."""
    if kind == "impl":
        head = outside(head, "<", ">").split(" where ")[0].split(" for ")[-1]
        words = WORD.findall(head)
        return words[-1] if words else ""
    words = WORD.findall(head)
    return words[0] if words else ""


def inside(text: str, begins: int) -> str:
    """What stands between a brace that ends before `begins` and the one that closes it."""
    depth = 1
    for at in range(begins, len(text)):
        depth += {"{": 1, "}": -1}.get(text[at], 0)
        if depth == 0:
            return text[begins:at]
    return text[begins:]


def outside(text: str, opens: str, closes: str) -> str:
    """The text without what stands between brackets; the brackets themselves stay."""
    depth, kept = 0, []
    for before, sign in zip(" " + text, text, strict=False):
        if sign in closes and depth and not (sign == ">" and before == "-"):
            depth -= 1
        if depth == 0:
            kept.append(sign)
        if sign in opens:
            depth += 1
    return "".join(kept)


def members_in(kind: str, body: str, of_a_trait: bool) -> set[str]:
    """The open names a type's block gives it: what a function takes is none, nor what a variant holds.

    A trait's functions are open wherever they stand."""
    flat = outside(body, "{([", "})]")
    if kind in ("impl", "trait"):
        return set((DEFINES if of_a_trait or kind == "trait" else OPENS).findall(flat))
    pieces = outside(flat, "<", ">").split(",")
    return {found.group(1) for piece in pieces if (found := (VARIANT if kind == "enum" else FIELD).match(piece))}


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


def missing(name: str, crates: dict[str, Crate], codes: Collection[str]) -> str:
    """What the crate a name starts with lacks of it, or nothing."""
    crate, *path = name.split("::")
    if crate == "the-game":
        return "" if path and path[0] in codes else f"{name}: the old game has no such class"
    if crate not in crates:
        return f"{name}: {crate} is no contract"
    if not path:
        return f"{name}: names nothing of {crate}"
    has = crates[crate]
    if len(path) > 1:
        *_, holder, last = path
        there = has.members.get(holder, has.modules.get(holder))
        if there is not None and last not in there:
            return f"{crate}'s {holder} has no {last} ({name})"
        path = path[:-1] if there is not None else path
    lacks = [step for step in path if step not in has.names and step not in has.modules]
    return f"{crate} has no {'::'.join(lacks)} ({name})" if lacks else ""


# ---- the calls

# Which list a class's calls stand in: by the part that answers for it, and for one of `ports` by the class.
OF_THE_EVENTS = {
    "an-event",
    "closures-and-regions",
    "dawn-draws",
    "dawn-phases",
    "finding-the-way",
    "hints",
    "resistance",
    "routes",
    "seals",
    "street-judge",
    "the-event-manager",
}
OF_THE_EVENTS_IN_PORTS = {
    "DoorHolds",
    "EventBus",
    "EventReports",
    "JunctionBoxes",
    "PlacementView",
    "VehicleDoor",
    "Warning",
    "WarningBoard",
    "WayIn",
}
TABLES = ("base", "rows", "facts")
LISTS = ("events", "her-crowd-and-seen", "tables")
UNTOLD = "?"
AWAY, MAYBE = "away: ", "maybe: "
HEAD = """\
# What one part of the old game asks of another, one line a member. A line: the asking part, the class, the member, how
# it is asked, how often, one place, and the head that meets it (crate::module::Name::function) or `away: ` and why.
# A line with no answer or with `maybe: ` is open. tools/game_contracts.py writes, fills and checks it,
# and its header says how. Some answers are given in groups, by one rule each:
# - `new`: a value is made by naming its type or by the function that makes it; `the-game::Class` is made by the root.
# - `away: a node`: the engine's own members of what is drawn (its place, its name, whether it is shown, its freeing).
#   Nothing that is drawn is kept: each picture has a list of its own, and what no look puts on it is not there.
# - `away: by the look`: what a thing asks of its own picture. In the new game it knows none: it makes a value of what
#   is to be seen (ports::HerSeen, ports::CrowdSeen), and its look (paint::Look) picks and places the picture from that.
# - `away: the sheets`: nobody holds a sheet; the shell keeps those that the list of a picture names.
# - `away: nothing is put away`: no thing is dropped while it is far off and built again as she comes near.
# - `away: timed from outside`: no part times itself; the root measures round its call.
"""
BOTH_WAYS = 25
# Heads that one part alone is ever lent, by its name. As an answer to another part they close a line nobody can ask.
ONLY_FOR = {
    f"ports::{name}": "an-event"
    for name in ("Ability", "AbilityAsk", "AbilityKind", "Aside", "Begin", "EventCore", "EventState")
}


@dataclass(frozen=True, order=True)
class Call:
    """One member of one class that one part asks for."""

    owner: str
    member: str
    part: str


@dataclass
class Asked:
    """How a call is asked in the old game."""

    how: set[str]
    times: int
    place: str
    # The parts whose classes answer, more than one where they override each other.
    answers: set[str]


@dataclass(frozen=True)
class CallLine:
    """One line of a list of calls."""

    where: str
    call: Call
    answer: str

    @property
    def open(self) -> bool:
        return not self.answer or self.answer.startswith(MAYBE)


def calls(game: old_game.OldGame, part_of: dict[str, str]) -> dict[Call, Asked]:
    """Every call that crosses a border of the new game."""
    uses, doubts = game.asked()
    found: dict[Call, Asked] = {}

    def keep(call: Call, how: str, place: str, answers: str) -> None:
        asked = found.setdefault(call, Asked(set(), 0, place, set()))
        asked.how.add(how)
        asked.answers.add(answers)
        asked.times += 1

    for use in uses:
        part, there = part_of.get(use.script, ""), part_of.get(use.owner.split(".")[0], "")
        answers = part_of.get(use.answered_by.split(".")[0], "") if use.answered_by else there
        # An overriding class is a border of its own only where the declaring class is none.
        # One of a dev rig is a border for nobody: the part is played with it, and does not ask it.
        if use.answered_by and answers == "rigs":
            continue
        if asks(part) and answers not in ("", part) and (not use.answered_by or there == part):
            keep(Call(use.owner, use.member, part), use.how, f"{use.path}:{use.line}", answers)
    for doubt in doubts:
        if asks(part := part_of.get(doubt.script, "")):
            keep(Call(UNTOLD, doubt.member, part), "unknown", f"{doubt.path}:{doubt.line}", UNTOLD)
    return found


def asks(part: str) -> bool:
    """Whether a part's own questions need a head: a contract's are turned round, and the root names everybody."""
    return bool(part) and part not in CONTRACTS and part not in NAMES_EVERYBODY


def list_of(call: Call, asked: Asked) -> str:
    """The list a call stands in."""
    if asked.answers <= set(TABLES):
        return "tables"
    of_the_events = asked.answers & OF_THE_EVENTS or call.owner.split(".")[0] in OF_THE_EVENTS_IN_PORTS
    return "events" if of_the_events else "her-crowd-and-seen"


def call_lines(root: Path) -> list[CallLine]:
    """The lines of every list of calls."""
    return [
        CallLine(f"{name}.tsv:{at}", Call(owner, member, part), answer.strip())
        for name in LISTS
        if (path := root / "game" / "calls" / f"{name}.tsv").exists()
        for at, (part, owner, member, _how, _times, _place, answer, *_) in rows(path, 7)
    ]


def check_calls(root: Path) -> list[str]:
    """Every failure of the lists of calls."""
    part_of = parts(root)
    game = old_game.OldGame(root / "src")
    wanted = calls(game, part_of)
    crates = {crate: names_of(root / "game" / "crates" / crate) for crate in CONTRACTS}
    failures = []
    begun = {part for part in set(part_of.values()) if asks(part) and has_a_body(root / "game" / "crates" / part)}
    seen: set[Call] = set()
    for line in call_lines(root):
        where = f"{line.where}: {line.call.part} asks {line.call.owner} for {line.call.member}"
        if line.call in seen:
            failures.append(f"{where}: a second line")
        seen.add(line.call)
        if line.call not in wanted:
            failures.append(f"{where}: the old game does not, or not across this border")
        if line.open:
            failures += (
                [f"{where}: nothing meets it, and {line.call.part} has a body"] if line.call.part in begun else []
            )
        elif line.answer.startswith(AWAY.strip()):
            failures += [] if line.answer.removeprefix(AWAY.strip()).strip() else [f"{where}: away, and no reason"]
        else:
            heads = line.answer.split()
            failures += [f"{where}: {fault}" for name in heads if (fault := missing(name, crates, game.scripts))]
            failures += [f"{where}: {fault}" for name in heads if (fault := not_lent(line.call.part, name))]
    for call in sorted(wanted.keys() - seen):
        failures.append(
            f"calls: no line for {call.part}, which asks {call.owner} for {call.member} at {wanted[call].place}"
        )
    return failures


def not_lent(part: str, head: str) -> str:
    """Whose business a head is that this part is never lent, or nothing."""
    owner = ONLY_FOR.get("::".join(head.split("::")[:2]), part)
    return "" if owner == part else f"{head} is lent to {owner} alone"


FUNCTION = re.compile(r"\bfn\s+\w+[^;{]*\{")
SAYS_NOTHING = re.compile(r"(?:let _ = [^;]*;|\s)*(?:todo!\([^)]*\);?)?\s*")


def has_a_body(crate: Path) -> bool:
    """Whether a function of a part's crate does more than `todo!()`; its tests do not count."""
    for path in sorted((crate / "src").glob("**/*.rs")):
        if path.stem == "tests" or "tests" in path.relative_to(crate).parts:
            continue
        code = RUST_TEXT.sub('""', re.sub(r"//[^\n]*", "", path.read_text(encoding="utf-8")))
        if any(not SAYS_NOTHING.fullmatch(inside(code, found.end())) for found in FUNCTION.finditer(code)):
            return True
    return False


def waiting(root: Path) -> list[tuple[str, int]]:
    """The parts with open lines, and how many each has."""
    return sorted(collections.Counter(line.call.part for line in call_lines(root) if line.open).items())


def parts(root: Path) -> dict[str, str]:
    """The part that answers for each script."""
    return {script: part for _, (script, part, *_) in rows(root / "game/parts-of-the-old-game.tsv", 2)}


class Fills:
    """Finds the head of the same name in what answers for a class."""

    REPLACES = re.compile(r"src/[\w/]+\.gd")
    ITEM = re.compile(r"\s*pub (?:struct|enum|trait|type|fn|const) (\w+)")
    # A trait that asks for others has their functions too.
    BUILDS_ON = re.compile(r"\bpub trait (\w+)(?:<[^{]*?>)?\s*:\s*([^{]+)\{")
    OPEN_FIELD = re.compile(r"\bpub struct (\w+)[^{;(]*\{\s*(?:#\[[^\]]*\]\s*)*pub\b")

    def __init__(self, root: Path, game: old_game.OldGame) -> None:
        self._crates = {crate: names_of(root / "game" / "crates" / crate) for crate in CONTRACTS}
        self._game = game
        # What answers for each class, as `crate::Type` and `crate::module`, the surest first.
        self._holders: dict[str, dict[str, None]] = collections.defaultdict(dict)
        self._heads: dict[str, dict[str, None]] = collections.defaultdict(dict)
        self._open: set[str] = set()
        self._made_by_the_root: set[str] = set()
        self._builds_on: dict[str, list[str]] = {}
        by_path = {script.path: name for name, script in game.scripts.items() if not script.outer}
        for name in game.scripts:
            self._of_the_same_name(name)
        for crate in CONTRACTS:
            for path in sorted((root / "game" / "crates" / crate / "src").glob("**/*.rs")):
                self._replaced(crate, path, by_path)
        for line in lines(root / "game" / "contracts.tsv"):
            for head in line.met_by:
                if head == f"the-game::{line.name.takes}":
                    self._made_by_the_root.add(line.name.takes)
                elif head.split("::")[0] in CONTRACTS:
                    self._heads[line.name.takes][head] = None
                    self._holders[line.name.takes][head.rpartition("::")[0] if head.count("::") > 1 else head] = None

    def _of_the_same_name(self, name: str) -> None:
        outer, _, inner = name.rpartition(".")
        word = inner or outer
        for crate in CONTRACTS:
            if word in self._crates[crate].members:
                self._holders[name][f"{crate}::{word}"] = None
            if snake(word) in self._crates[crate].modules:
                self._holders[name][f"{crate}::{snake(word)}"] = None

    def _replaced(self, crate: str, path: Path, by_path: dict[str, str]) -> None:
        """A file's own words on what it replaces hold for all of it, an item's for the item."""
        text = path.read_text(encoding="utf-8")
        self._open |= {f"{crate}::{name}" for name in self.OPEN_FIELD.findall(text)}
        for name, others in self.BUILDS_ON.findall(text):
            self._builds_on[f"{crate}::{name}"] = [f"{crate}::{other}" for other in WORD.findall(others)]
        module = path.parent.name if path.stem in ("mod", "lib") else path.stem
        waiting: list[str] = []
        whole: list[str] = []
        for line in text.splitlines():
            named = [by_path[old] for old in self.REPLACES.findall(line) if old in by_path]
            if line.startswith("//!"):
                whole += named
            elif line.lstrip().startswith("///"):
                waiting += named
            elif item := self.ITEM.match(line):
                for old in waiting + whole:
                    self._holders[old][f"{crate}::{item.group(1)}"] = None
                waiting = []
        for old in whole:
            self._holders[old][f"{crate}::{module}"] = None

    def lacks(self, answer: str) -> bool:
        """Whether an answer names a head its crate does not have."""
        if answer.startswith(AWAY.strip()):
            return False
        return any(missing(name, self._crates, self._game.scripts) for name in answer.split())

    def head(self, call: Call) -> str:
        """The head of the same name, one of the same name elsewhere in the crates after `maybe: `, or nothing."""
        owner, member = call.owner, call.member
        if owner not in self._game.scripts or member == "is":
            return ""
        if member == "new":
            word = owner.rpartition(".")[2]
            own = [holder for holder in self._holders[owner] if holder.endswith(f"::{word}")]
            made = [f"{holder}::new" for holder in own if self._has(holder, "new")]
            # What is a plain value is made by naming its fields.
            made += [holder for holder in own if holder in self._open]
            made += [f"the-game::{owner}"] if owner in self._made_by_the_root else []
            return (made or [""])[0]
        kind, _, value = member.rpartition(".")
        if kind:
            holders = [holder for holder in self._holders[owner] if holder.endswith(f"::{kind}")]
            holders += [f"{crate}::{kind}" for crate in CONTRACTS if kind in self._crates[crate].members]
            word = camel(value)
            return next((f"{holder}::{word}" for holder in holders if self._has(holder, word)), "")
        word = member.lstrip("_")
        # A class within another is answered for by what answers for the whole, unless it has its own.
        around = dict.fromkeys((owner, owner.split(".")[0]))
        for head in itertools.chain.from_iterable(self._heads[name] for name in around):
            if head.endswith(f"::{word}"):
                return head
        holders = list(itertools.chain.from_iterable(self._holders[name] for name in around))
        for holder in itertools.chain(holders, *(self._builds_on.get(holder, []) for holder in holders)):
            if self._has(holder, word):
                return f"{holder}::{word}"
            if holder.endswith(f"::{word}"):
                return holder
        elsewhere = [
            f"{crate}::{holder}::{word}"
            for crate, has in self._crates.items()
            for holder, those in itertools.chain(has.members.items(), has.modules.items())
            if word in those and "_" in word and not holder.startswith("Fake")
        ]
        return MAYBE + " ".join(elsewhere) if 0 < len(elsewhere) < 3 else ""

    def _has(self, holder: str, word: str) -> bool:
        crate, _, name = holder.partition("::")
        name = name.rpartition("::")[2]
        there = self._crates[crate]
        return word in there.members.get(name, ()) or word in there.modules.get(name, ())


def snake(name: str) -> str:
    return re.sub(r"(?<=[a-z\d])(?=[A-Z])", "_", name).lower()


def camel(name: str) -> str:
    return "".join(word.capitalize() for word in name.lower().split("_"))


def by_its_name(of_another: str | None, found: str) -> str:
    """What a line nobody answered is given: the head another part's line has is only a hint, since that part may ask
    the same member for another reason (what a thing is, to count it or to go on with it)."""
    return found if of_another in (None, found) else f"{MAYBE}{of_another}"


def write_calls(root: Path) -> None:
    """The lists anew: the calls of the old game, each with the answer it had or one that can be found by its name."""
    part_of = parts(root)
    game = old_game.OldGame(root / "src")
    wanted = calls(game, part_of)
    fills = Fills(root, game)
    answers = {}
    for line in call_lines(root):
        if not line.open:
            # A head that went elsewhere is looked for anew, and its line is open where none is found.
            answers[line.call] = fills.head(line.call) if fills.lacks(line.answer) else line.answer
    met = {
        (call.owner, call.member): answer
        for call, answer in sorted(answers.items())
        if answer and not answer.startswith((AWAY.strip(), MAYBE))
    }
    written: dict[str, list[tuple[str, Call]]] = {name: [] for name in LISTS}
    for call, asked in wanted.items():
        part = part_of.get(call.owner.split(".")[0], UNTOLD)
        written[list_of(call, asked)].append((part, call))
    folder = root / "game" / "calls"
    folder.mkdir(exist_ok=True)
    for name, those in written.items():
        text = HEAD
        for part, group in itertools.groupby(sorted(those), key=lambda one: one[0]):
            text += f"\n## {'the class cannot be told' if part == UNTOLD else part}\n"
            for _, call in group:
                asked = wanted[call]
                found = fills.head(call)
                found = "" if not_lent(call.part, found.removeprefix(MAYBE)) else found
                answer = answers.get(call) or by_its_name(met.get((call.owner, call.member)), found)
                how = " ".join(sorted(asked.how))
                text += "\t".join(
                    (call.part, call.owner, call.member, how, str(asked.times), asked.place, answer)
                ).rstrip("\t")
                text += "\n"
        (folder / f"{name}.tsv").write_text(text, encoding="utf-8")


def count_calls(root: Path) -> None:
    """How far the lists are, and which parts ask each other for much in both directions."""
    part_of = parts(root)
    wanted = calls(old_game.OldGame(root / "src"), part_of)
    counted: dict[str, collections.Counter[str]] = {name: collections.Counter() for name in LISTS}
    for line in call_lines(root):
        kind = "open" if line.open else "away" if line.answer.startswith(AWAY.strip()) else "met"
        counted[line.where.split(".tsv")[0]][kind] += 1
    print(f"{'':24}{'lines':>7}{'met':>7}{'away':>7}{'open':>7}")
    for name, count in [*counted.items(), ("in all", sum(counted.values(), collections.Counter[str]()))]:
        print(f"{name:24}{count.total():7}{count['met']:7}{count['away']:7}{count['open']:7}")
    print(f"asked in {sum(asked.times for asked in wanted.values())} places")
    print(
        f"the class cannot be told: {sum(asked.times for call, asked in wanted.items() if call.owner == UNTOLD)} places"
    )
    between: dict[tuple[str, str], set[tuple[str, str]]] = collections.defaultdict(set)
    for call, asked in wanted.items():
        for part in asked.answers - {*CONTRACTS, UNTOLD}:
            between[call.part, part].add((call.owner, call.member))
    for (one, other), there in sorted(between.items(), key=lambda pair: -len(pair[1])):
        back = between.get((other, one), set())
        if one < other and min(len(there), len(back)) > BOTH_WAYS:
            print(f"{one} asks {other} for {len(there)} things, and is asked for {len(back)}")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    doing = parser.add_mutually_exclusive_group()
    doing.add_argument("--count", action="store_true", help="the names each part takes, and how many are met")
    doing.add_argument("--count-calls", action="store_true", help="the calls met and open, and who asks whom for much")
    doing.add_argument("--write-calls", action="store_true", help="write the lists of calls anew, answers kept")
    asked = parser.parse_args()
    if asked.count_calls:
        count_calls(ROOT)
        return 0
    if asked.write_calls:
        write_calls(ROOT)
        return 0
    if asked.count:
        part_of = parts(ROOT)
        wanted = taken(ROOT / "src", part_of)
        met = {line.name for line in lines(ROOT / "game/contracts.tsv") if line.met_by and not line.still}
        for part, count in sorted(collections.Counter(name.part for name in wanted).items()):
            print(f"{part:34}{count:5}{sum(name.part == part for name in wanted & met):5}")
        print(f"{'in all':34}{len(wanted):5}{len(wanted & met):5}")
        return 0
    failures = check(ROOT) + check_calls(ROOT)
    for failure in failures:
        print(failure, file=sys.stderr)
    if not failures:
        still = waiting(ROOT)
        print(f"every name is met, and {sum(count for _, count in still)} calls are open" if still else "all are met")
        for part, count in still:
            print(f"    {part}: {count}, to be closed before its first body")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
