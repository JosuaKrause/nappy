#!/usr/bin/env python3
"""Fails a `pub` item of the new game (game/crates/) that nothing outside tests names. `tools/game.sh check` runs it.

The player's rule on members only tests call (inbox #1095 in curly-rabbit; writing-tests): delete them; a test hands
in a fake or reads what the game shows; one is kept only where the information cannot be had another way and the test
needs it. The compiler holds this for a private or `pub(crate)` item, which is dead code when only tests use it. A
`pub` item it cannot see, since another crate may name it, so this looks by name.

**What is asked about**: every `pub` function, constant, static, struct, enum, union, trait and type alias of a crate's
`src/`, outside `#[cfg(test)]`. **What counts as naming it**: its name as a word anywhere in the code of the game that
is not for tests alone, in any crate, or in the programs built on the crates (`CALLERS`), a name written into a format
string (`{NAME}`) included. Its own definition, a `use` line and the head of an `impl` of it are not a naming. A fake
(a `Fake...` type and what its `impl` holds: those of `ports`, and `paint`'s) is there for tests and is not asked
about.

**The list**, `tools/game_test_only_members.txt`, holds what may stand, one `<file under game/crates> <name>` a line, in
groups, each opened by a comment whose first word is its tag:

- `[after the switch]` only shrinks. A line whose item the game names now, or that is gone, fails too (`REMOVE`);
- `[meeting]` only shrinks. Its lines are what the pull requests open beside the list add or wire, so a line there may
  stand for an item that is not there yet, or one the game names: neither fails;
- `[kept]` takes new lines, each with its reason after a `#`; a stale one fails.

With `--base REV`, a line in `[after the switch]` or `[meeting]` that `REV`'s list did not hold in either fails, unless
a line of the same name left one of the two (an item moved to another file) or the same diff changes this script (a
better look finds what the old one could not see). CI passes the pull request's base.

**It is by name, and can be fooled.** It *misses* an item whose name the game uses for anything else (another type's
method, a field, a variable, a variant: `new`, `len` and such are never found), one a `use ... as` brings in under
another name, one only its own definition's code calls, a method of a `pub` trait, a `pub` field and what a macro
makes. It can *accuse falsely* an item only something outside Rust calls by name, which goes under `[kept]` with that
reason.

**It does not hold** that a `pub` item only its own crate names becomes `pub(crate)` (inbox #1098 in curly-rabbit).
"""

from __future__ import annotations

import argparse
import re
import subprocess
import sys
from collections.abc import Iterable, Iterator
from pathlib import Path
from typing import NamedTuple

sys.path.insert(0, str(Path(__file__).resolve().parent))

import lib_game_crates as crates

ROOT = Path(__file__).resolve().parent.parent
LIST = "tools/game_test_only_members.txt"
SCRIPT = "tools/lib_game_members.py"
# The programs that are built on the game's crates and call them, so that what one of them names is not test-only.
CALLERS = ("tools/bake-without-godot", "tools/painter-page")

SHRINKS = ("after the switch", "meeting")
TAGS = (*SHRINKS, "kept")

DEFINITION = re.compile(
    r"\bpub\s+(?:(?:async|unsafe|const(?=\s+fn\b))\s+)*"
    r"(?:fn|struct|enum|union|trait|type|const|static)\s+(?:mut\s+)?(?P<name>\w+)"
)
DEFINED = re.compile(r"\b(?:fn|struct|enum|union|trait|type|static|mod)\s+(?:mut\s+)?(\w+)|\bconst\s+(?!fn\b)(\w+)")
USE = re.compile(r"\buse\s[^;]*;")
RENAMED = re.compile(r"\b(\w+)\s+as\s+\w+")
IMPL = re.compile(r"\bimpl\b")
FORMATTED = re.compile(r"\{(\w+)(?=[:}])")
WORD = re.compile(r"\b[A-Za-z_]\w*")


class Item(NamedTuple):
    file: str  # under game/crates/
    name: str
    line: int


class Impl(NamedTuple):
    start: int  # where the name of its own type stands
    end: int
    closes: int  # where the block ends
    name: str


def impls(code: str) -> Iterator[Impl]:
    """Each `impl` block of a file."""
    for match in IMPL.finditer(code):
        # An `impl` where an item starts, not `-> impl Trait` or `x: impl Fn()`.
        before = match.start() - 1
        while before >= 0 and code[before].isspace():
            before -= 1
        if before >= 0 and code[before] not in "{};]":
            continue
        at = match.end()
        rest = len(code) - len(code[at:].lstrip())
        if rest < len(code) and code[rest] == "<":
            at = crates.closing(code, rest) + 1
        end = at
        while end < len(code) and code[end] not in "{;" and not crates.WHERE.match(code, end):
            end = crates.closing(code, end) + 1 if code[end] in "([<" else end + 1
        for_at = re.search(r"\bfor\b(?!\s*<)", code[at:end])
        own = at + (for_at.end() if for_at else 0)
        name = re.compile(r"\s*(?:&\s*(?:'\w+\s+)?(?:mut\s+)?)?(?:\w+::)*(\w+)").match(code, own, end)
        if name:
            block = code.find("{", end)
            closes = crates.closing(code, block) if block >= 0 else end
            yield Impl(name.start(1), name.end(1), closes, name.group(1))


def blank(code: str, spans: Iterable[tuple[int, int]]) -> str:
    out = list(code)
    for start, end in spans:
        out[start:end] = " " * (end - start)
    return "".join(out)


def names_used(code: str, text: str) -> set[str]:
    """The words of a file's code that name something: `code` as `lib_game_crates.game_code()` gives it, `text` as the
    file holds it, for the names a format string takes."""
    spans = [(block.start, block.end) for block in impls(code)]
    spans += [match.span(1 if match.group(1) else 2) for match in DEFINED.finditer(code)]
    for use in USE.finditer(code):
        # What is brought in under another name stands for itself, since its uses are under the other.
        kept = {found.span(1) for found in RENAMED.finditer(code, use.start(), use.end())}
        spans += [found.span() for found in WORD.finditer(code, use.start(), use.end()) if found.span() not in kept]
    used = set(WORD.findall(blank(code, spans)))
    for string in crates.NOT_CODE.finditer(text):
        if string.group().startswith(('"', "r", "b", "c")):
            used.update(FORMATTED.findall(string.group()))
    return used


def definitions(crate: str, file: str, code: str) -> Iterator[Item]:
    """The `pub` items a file defines, a fake and what it holds left out."""
    fakes = [block for block in impls(code) if block.name.startswith("Fake")]
    for match in DEFINITION.finditer(code):
        name = match.group("name")
        if name.startswith("Fake") or any(fake.start < match.start() < fake.closes for fake in fakes):
            continue
        yield Item(f"{crate}/{file}", name, code.count("\n", 0, match.start()) + 1)


def scan(root: Path) -> tuple[list[Item], set[str]]:
    """Every `pub` item of the game's crates, and every name its code outside the tests uses."""
    items: list[Item] = []
    used: set[str] = set()
    folders = sorted(path.parent for path in (root / "game" / "crates").glob("*/Cargo.toml"))
    programs = [root / name for name in CALLERS if (root / name / "Cargo.toml").is_file()]
    for folder in folders + programs:
        for file, code in crates.game_code(folder).items():
            used |= names_used(code, (folder / file).read_text(encoding="utf-8"))
            if folder in folders:
                items += definitions(folder.name, file.removeprefix("src/"), code)
    return items, used


class Line(NamedTuple):
    number: int
    group: str
    file: str
    name: str
    reason: str


def parse(text: str) -> tuple[list[Line], list[str]]:
    """The lines of the list, and what is wrong with its form."""
    lines: list[Line] = []
    wrong: list[str] = []
    seen: set[tuple[str, str]] = set()
    group = ""
    for number, raw in enumerate(text.split("\n"), start=1):
        if head := re.match(r"#\s*\[([^\]]*)\]", raw):
            group = head.group(1)
            if group not in TAGS:
                wrong.append(f"{LIST}:{number}: no group is tagged [{group}]; the tags are {', '.join(TAGS)}")
            continue
        entry, _, reason = raw.partition("#")
        words = entry.split()
        if not words:
            continue
        if len(words) != 2 or group not in TAGS:
            wrong.append(f"{LIST}:{number}: a line is `<file> <name>`, under a group's heading")
            continue
        if (words[0], words[1]) in seen:
            wrong.append(f"{LIST}:{number}: {words[0]} {words[1]} is listed twice")
        seen.add((words[0], words[1]))
        lines.append(Line(number, group, words[0], words[1], reason.strip()))
    return lines, wrong


def place(item: Item) -> str:
    """The item's file and line from the root of the repository."""
    crate, _, file = item.file.partition("/")
    return f"game/crates/{crate}/src/{file}:{item.line}"


def check(root: Path, only: str = "") -> list[str]:
    """Every item only tests name that the list does not hold, and every line of the list that has outlived its use."""
    items, used = scan(root)
    path = root / LIST
    listed, failures = parse(path.read_text(encoding="utf-8") if path.is_file() else "")
    unnamed = {(item.file, item.name): item for item in items if item.name not in used}
    held = {(line.file, line.name) for line in listed}
    for key, item in sorted(unnamed.items()):
        if key not in held and (not only or item.file.startswith(f"{only}/")):
            failures.append(
                f"{place(item)}: nothing outside tests names the `pub` item {item.name}; delete it, and let its test "
                f"hand in a fake or read what the game shows (only where neither can be, a line under [kept] in {LIST} "
                "says why)"
            )
    for line in listed:
        if only and not line.file.startswith(f"{only}/"):
            continue
        if line.group == "kept" and not line.reason:
            failures.append(f"{LIST}:{line.number}: a [kept] line carries its reason after a '#'")
        if line.group != "meeting" and (line.file, line.name) not in unnamed:
            failures.append(
                f"{LIST}:{line.number}: REMOVE {line.file} {line.name}: the game names it now, or it is gone"
            )
    return failures


def grown(base: str, head: str) -> list[str]:
    """The lines of a group that only shrinks that `head`'s list holds and `base`'s did not."""
    old = {(line.file, line.name) for line in parse(base)[0] if line.group in SHRINKS}
    new = [line for line in parse(head)[0] if line.group in SHRINKS]
    # A line that left such a group lets one of the same name come in: an item that moved to another file.
    left = [name for _file, name in old - {(line.file, line.name) for line in new}]
    failures = []
    for line in new:
        if (line.file, line.name) in old:
            continue
        if line.name in left:
            left.remove(line.name)
            continue
        failures.append(
            f"{LIST}:{line.number}: [{line.group}] only shrinks, and {line.file} {line.name} is new in it: delete the "
            "item, or keep it under [kept] with its reason"
        )
    return failures


def git(root: Path, *args: str) -> subprocess.CompletedProcess[str]:
    return subprocess.run(["git", "-C", str(root), *args], capture_output=True, text=True, check=False)


def check_base(root: Path, base: str) -> list[str]:
    """What `--base` adds: nothing where `base` has no list yet, or where this script differs from the base's."""
    old = git(root, "show", f"{base}:{LIST}")
    if old.returncode != 0 or git(root, "diff", "--quiet", base, "--", SCRIPT).returncode != 0:
        return []
    return grown(old.stdout, (root / LIST).read_text(encoding="utf-8"))


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(
        prog=SCRIPT,
        description=f"Fails a `pub` item of game/ that nothing outside tests names, but for the lines of {LIST}; its "
        "header says what counts and how it can be fooled.",
        epilog=f"example: uv run python {SCRIPT} her --base origin/main",
        allow_abbrev=False,
    )
    parser.add_argument("crate", nargs="?", default="", help="this crate's items alone (default: all of them)")
    parser.add_argument("--base", help="also fail a line added since this commit to a group that only shrinks")
    args = parser.parse_args(argv)
    if args.crate and not (ROOT / "game" / "crates" / args.crate / "Cargo.toml").is_file():
        parser.error(f"no crate is named {args.crate}")
    if args.base and git(ROOT, "rev-parse", "--verify", "--quiet", f"{args.base}^{{commit}}").returncode != 0:
        parser.error(f"--base: {args.base} is no commit of this checkout")
    failures = check(ROOT, args.crate)
    if args.base:
        failures += check_base(ROOT, args.base)
    for failure in failures:
        print(failure, file=sys.stderr)
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
