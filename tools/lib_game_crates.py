#!/usr/bin/env python3
"""Holds the crates of the new game (game/) to what each may name and use. `tools/game.sh check` runs it.

**It says what is allowed, and all else is red**, so that a way nobody thought of needs no rule of its own. It is
there against a slip and not against somebody who wants to get past it; game/README.md says what it does not hold.

What a crate may name:

- a contract names only the contracts before it, and `paint` does not name `ports`;
- a part names contracts and no other part, for its code and its tests alike, so that it is written and tested
  alone. The four in `NAMES_PARTS` are the exception: they need a game that runs;
- a crate from outside stands in `OUTSIDE`, beside the one crate that may name it;
- a Cargo.toml holds the tables and keys of `CRATE_KEYS` and `WORKSPACE_KEYS`, and a dependency is written
  `name.workspace = true`, the folder being the crate's name, so that a name says which crate is meant;
- no manifest switches on a feature of a contract: Cargo joins the features of a workspace, so one that asks for
  `base`'s `old-game-angles` hands every crate the machine's own sine. A proof run names it on its command line;
- a file of Rust stands under src/ or tests/ of its crate and is reached by a plain `mod`; `include_str!` and
  `include_bytes!` read a file of the same crate, named in one string;
- a file that sets a tool (one with a dot in front, or a .toml) is one of `SETTINGS`. What git ignores and nobody
  committed is let be, since that is what a file manager or an editor leaves (`.DS_Store`, `*.swp`).

What a crate may use is the compiler's and clippy's to catch, by the lints of game/Cargo.toml, which stand at
`forbid`. Left to this script:

- every crate takes those lints. The shell has them in its own manifest, clippy's at `deny`, since wasm-bindgen's
  code does not compile under `forbid`; what it may let pass is `SHELL_ALLOWS`;
- `base` and `shell` each have a clippy.toml of their own, without the floats and without the clock, which is
  otherwise the workspace's;
- a field is `pub` only on a plain value, which is a struct that derives `Clone`: what can be copied has nothing
  to guard; or on what is lent for one call, a struct whose every field is a borrow and so owns nothing.
  (That such a struct has no closed field beside the open one is clippy's `partial_pub_fields`.)

What one place alone of the game may do, or none, where the compiler cannot say so (`RULES`, each with the way out
and the files that may, and why): shutting a street, building a closure, making the run's street lattice or the city's
sizes, turning a tile into a place or a place into a tile by a tile's size, and keeping state in a `static` that can
be written (a value made once in a `LazyLock` and never written is no state). Code
under `#[cfg(test)]` is not read by these. A listed file that no longer does its thing fails too, as does one that is
gone when the whole workspace is checked, so that no line of the list outlives its reason.

It cannot see: a name brought in under another one (`use ... as`), a closure handed to a listed file from elsewhere,
a tile's size under a name that is neither `TILE`, `A_TILE`, `TILE_SIZE` nor declared from it in the same file, a
tile's number in a variable that is not an `x`, a `y` or a cell (`column as f64 * TILE`), a product or quotient cut in
two by a `let` or written as a call (`mul_add`), and half a tile or a tile's far edge written as `TILE * 0.5`, which
may as well be a length.

Nor a static whose writable part stands inside a type of the game's own. It does not hold that one object never
reads another's fields (inbox #1173 in gray-dolphin): the compiler keeps a private field from other modules only, so a
`pub(crate)` or `pub(super)` field, and two types in one module, are left to review.
"""

from __future__ import annotations

import argparse
import functools
import os
import re
import subprocess
import sys
import tomllib
from collections.abc import Callable, Iterator
from pathlib import Path
from typing import Any, NamedTuple

ROOT = Path(__file__).resolve().parent.parent

# Each contract with those it may name.
CONTRACTS: dict[str, tuple[str, ...]] = {
    "base": (),
    "rows": ("base",),
    "facts": ("base", "rows"),
    "ports": ("base", "rows", "facts"),
    "paint": ("base", "rows", "facts"),
}
# The root, which puts the parts together, and the three that play the whole game.
NAMES_PARTS = ("the-game", "rigs", "runner-and-comparer", "scene-recipes")
# Each crate from outside with the crate that may name it. `resvg` is for the bake, which never reaches the page.
OUTSIDE = {
    "indexmap": "base",
    "js-sys": "shell",
    "libm": "base",
    "resvg": "bake",
    "wasm-bindgen": "shell",
    "web-sys": "shell",
}
DEPENDENCIES = ("dependencies", "dev-dependencies")
# What a crate may say of a dependency beside `workspace`.
SAID_OF_A_DEPENDENCY = {"workspace", "features", "default-features", "optional"}

INHERITED = ("version", "edition", "rust-version", "publish")
# The tables and keys a manifest may hold; None where the keys are names, which are looked at on their own.
CRATE_KEYS: dict[str, set[str] | None] = {
    "package": {"name", "description", *INHERITED},
    "lib": {"crate-type"},
    "features": None,
    "dependencies": None,
    "dev-dependencies": None,
    "lints": None,
}
WORKSPACE_KEYS: dict[str, set[str] | None] = {
    "workspace": {"members", "resolver", "package", "dependencies", "lints"},
    "profile": {"release"},
}
# The files that set a tool, by their place under game/; a crate's own Cargo.toml beside them.
SETTINGS = {
    ".gdignore",
    ".gitignore",
    "Cargo.toml",
    "clippy.toml",
    "rustfmt.toml",
    "crates/base/clippy.toml",
    "crates/shell/clippy.toml",
}

# The lints as they have to stand: the workspace's, and the shell's own.
LINTS = {
    "rust": {"unsafe_code": "forbid"},
    "clippy": {"disallowed_methods": "forbid", "disallowed_types": "forbid", "partial_pub_fields": "forbid"},
    "cargo": {"unused_dependencies": "allow"},
}
SHELL_LINTS = LINTS | {"clippy": dict.fromkeys(LINTS["clippy"], "deny")}
# What the shell's own code may let pass, since nothing there stands at `forbid` for clippy.
SHELL_ALLOWS = {"dead_code", "clippy::too_many_arguments", "clippy::too_many_lines"}
# What the clippy.toml of a crate leaves out of the workspace's, by the start of a path.
OWN_CLIPPY = {"base": ("f32::", "f64::"), "shell": ("std::time::", "std::fs::Metadata::")}
CLIPPY_LISTS = ("disallowed-types", "disallowed-methods")


def read(path: Path) -> dict[str, Any]:
    return tomllib.loads(path.read_text(encoding="utf-8"))


def may_name(crate: str, other: str, crates: set[str]) -> str:
    """Why `crate` may not name `other`, or nothing when it may."""
    if other in OUTSIDE:
        owner = OUTSIDE[other]
        return "" if crate == owner else f"{other} comes from outside, and only {owner} may name it"
    if other not in crates:
        return f"{other} is no crate of the game, and not one from outside that the plan names"
    if crate in CONTRACTS:
        if other in CONTRACTS[crate]:
            return ""
        if other not in CONTRACTS:
            return f"{crate} is a contract and {other} a part: a contract names no part"
        return f"{other} is not before {crate} in the order of the contracts"
    if other in CONTRACTS or (crate in NAMES_PARTS and other != crate):
        return ""
    return f"{other} is a part, and a part names contracts only"


def unknown_keys(manifest: dict[str, Any], known: dict[str, set[str] | None]) -> Iterator[str]:
    """The tables and keys of a manifest that are not on the list of known ones."""
    for table, value in manifest.items():
        if table not in known:
            yield f"[{table}]"
            continue
        keys = known[table]
        for key in value:
            if keys is not None and key not in keys:
                yield f"{key} in [{table}]"


def ignored(game: Path, places: list[str]) -> set[str]:
    """Those of `places` that git ignores, which never holds for a committed file; none outside a checkout."""
    if not places:
        return set()
    command = ["git", "-C", str(game), "check-ignore", "-z", "--stdin"]
    asked = subprocess.run(command, input="\0".join(places), capture_output=True, text=True, check=False)
    return set(asked.stdout.split("\0"))


def check_settings(game: Path) -> list[str]:
    """Each file or folder that sets a tool and is not a known one, and each link, which could lead anywhere."""
    failures = []
    strays = []
    # What is compiled stands in target/, thousands of files that are nobody's to write.
    tops = [path for path in game.iterdir() if path.name != "target"]
    for path in sorted(path for top in tops for path in (top, *top.rglob("*"))):
        place = path.relative_to(game)
        if path.is_symlink():
            failures.append(f"{place}: a link may lead out of its crate")
        elif path.name.startswith(".") or path.suffix == ".toml":
            manifest = len(place.parts) == 3 and place.parts[0] == "crates" and path.name == "Cargo.toml"
            if not manifest and place.as_posix() not in SETTINGS:
                strays.append(place.as_posix())
    let_be = ignored(game, strays)
    known = ", ".join(sorted(SETTINGS))
    failures += [f"{place}: no file but {known} sets a tool" for place in strays if place not in let_be]
    return failures


def without(lists: dict[str, Any], left_out: tuple[str, ...]) -> dict[str, Any]:
    """A clippy.toml without the paths that start with one of `left_out`, nor a list that is empty then."""
    kept = {
        key: [entry for entry in value if not entry["path"].startswith(left_out)] if key in CLIPPY_LISTS else value
        for key, value in lists.items()
    }
    return {key: value for key, value in kept.items() if value}


def check_workspace(game: Path) -> list[str]:
    """What is wrong with game/Cargo.toml and the two clippy.toml that stand in for the workspace's."""
    manifest = read(game / "Cargo.toml")
    failures = [f"Cargo.toml: {key} is nothing this check knows" for key in unknown_keys(manifest, WORKSPACE_KEYS)]
    workspace = manifest.get("workspace", {})
    if workspace.get("members") != ["crates/*"]:
        failures.append('Cargo.toml: the members are ["crates/*"], all of them')
    for name, value in workspace.get("dependencies", {}).items():
        if name in OUTSIDE:
            version = value.get("version", "") if isinstance(value, dict) else value
            stray = set(value) - {"version", "features", "default-features"} if isinstance(value, dict) else set()
            if not str(version).startswith("=") or stray:
                failures.append(f'Cargo.toml: {name} is from outside and is held to one version, as "=1.2.3"')
        elif value != {"path": f"crates/{name}"}:
            failures.append(f'Cargo.toml: {name} is {{ path = "crates/{name}" }}, or it is not on the plan\'s list')
    if workspace.get("lints") != LINTS:
        failures.append(f"Cargo.toml: the lints have to stand as {LINTS}")
    everybody = read(game / "clippy.toml")
    for crate, left_out in OWN_CLIPPY.items():
        path = game / "crates" / crate / "clippy.toml"
        own = read(path) if path.exists() else {}
        if own != without(everybody, left_out):
            failures.append(
                f"crates/{crate}/clippy.toml: it has to hold what clippy.toml holds, but for the paths that start"
                f" with {' or '.join(left_out)}"
            )
    return failures


def check_features(game: Path) -> list[str]:
    """Each place a manifest switches on a feature of a contract, in whichever crate: read for one crate's check too,
    since what one asks for every crate built with it gets."""
    failures = []
    for path in [game / "Cargo.toml", *sorted(game.glob("crates/*/Cargo.toml"))]:
        manifest = read(path)
        place = path.relative_to(game).as_posix()
        tables = [manifest.get(kind, {}) for kind in DEPENDENCIES]
        tables.append(manifest.get("workspace", {}).get("dependencies", {}))
        for table in tables:
            for name, value in table.items():
                if name in CONTRACTS and isinstance(value, dict) and {"features", "default-features"} & set(value):
                    failures.append(f"{place}: no manifest says which features {name} has; the command line does")
        for feature, asked in manifest.get("features", {}).items():
            if any(one.split("/")[0].removesuffix("?") in CONTRACTS or "old-game-angles" in one for one in asked):
                failures.append(f"{place}: the feature {feature} switches on a contract's, which no manifest does")
    return failures


def check_manifest(folder: Path, crates: set[str]) -> list[str]:
    failures = []
    crate = folder.name
    manifest = read(folder / "Cargo.toml")
    failures += [f"{key} is nothing this check knows" for key in unknown_keys(manifest, CRATE_KEYS)]
    package = manifest.get("package", {})
    if package.get("name") != crate:
        failures.append(f"the package has to be named as its folder, {crate}")
    for key in INHERITED:
        if package.get(key) != {"workspace": True}:
            failures.append(f"{key}.workspace = true has to stand in [package]")
    if crate == "shell":
        if manifest.get("lints") != SHELL_LINTS:
            failures.append(f"the shell's lints have to stand as {SHELL_LINTS}")
    elif manifest.get("lints") != {"workspace": True}:
        failures.append("it has to take the workspace's lints: [lints] with workspace = true, and nothing else")
    named = [(table, *item) for table in DEPENDENCIES for item in manifest.get(table, {}).items()]
    for table, name, value in named:
        reason = may_name(crate, name, crates)
        if reason:
            failures.append(f"[{table}] {reason}")
        elif not isinstance(value, dict) or value.get("workspace") is not True or set(value) - SAID_OF_A_DEPENDENCY:
            failures.append(f"[{table}] {name} has to be written {name}.workspace = true")
    return [f"crates/{crate}/Cargo.toml: {failure}" for failure in failures]


# A comment, a string of any kind or a character, longest first; a lifetime ('a) is none of them.
NOT_CODE = re.compile(
    r"//[^\n]*"
    r'|\b(?:b|c)?r(?P<hashes>#*)".*?"(?P=hashes)'
    r'|"(?:\\.|[^"\\])*"'
    r"|'(?:\\(?:u\{[^}]*\}|x..|.)|[^'\\])'",
    re.DOTALL,
)
BLOCK_COMMENT = re.compile(r"/\*|\*/")


@functools.cache
def code_alone(text: str) -> str:
    """The text with comments, strings and characters blanked, every line where it was."""

    def blank(piece: str) -> str:
        return re.sub(r"[^\n]", " ", piece)

    out = []
    at = 0
    while at < len(text):
        block = text.find("/*", at)
        other = NOT_CODE.search(text, at)
        if block >= 0 and (other is None or block < other.start()):
            depth, end = 0, len(text)
            for mark in BLOCK_COMMENT.finditer(text, block):
                depth += 1 if mark.group() == "/*" else -1
                if depth == 0:
                    end = mark.end()
                    break
            start = block
        elif other is not None:
            start, end = other.span()
        else:
            break
        out += [text[at:start], blank(text[start:end])]
        at = end
    return "".join(out) + text[at:]


CLOSES = {"(": ")", "[": "]", "{": "}", "<": ">"}


def closing(code: str, at: int) -> int:
    """Where the bracket that opens at `at` closes. `->` and `=>` close nothing."""
    waiting: list[str] = []
    for i in range(at, len(code)):
        char = code[i]
        if char in CLOSES:
            waiting.append(CLOSES[char])
        elif char == ">" and code[i - 1] in "-=":
            continue
        elif waiting and char == waiting[-1]:
            waiting.pop()
            if not waiting:
                return i
    return len(code)


def fields(body: str) -> Iterator[str]:
    """Each field of a struct's body, without its attributes."""
    start = at = 0
    while at <= len(body):
        if at == len(body) or body[at] == ",":
            field = body[start:at].strip()
            while field.startswith("#"):
                field = field[closing(field, field.index("[")) + 1 :].strip()
            if field:
                yield field
            start = at + 1
        elif body[at] in CLOSES:
            at = closing(body, at)
        at += 1


TOKEN = re.compile(r"#\s*!?\s*\[|\bpub\b(?:\s*\([^)]*\))?|\b(?:struct|union)\s+(\w+)|\S")


def structs(code: str) -> Iterator[tuple[int, str, str, str]]:
    """Each struct or union with a body: where it starts, its name, its attributes and its body."""
    attributes = ""
    at = 0
    while match := TOKEN.search(code, at):
        at = match.end()
        if match.group().startswith("#") and match.group().endswith("["):
            at = closing(code, match.end() - 1) + 1
            attributes += code[match.start() : at]
            continue
        if match.group().startswith("pub"):
            continue
        if name := match.group(1):
            # A bracket before the body belongs to a bound: `<T: Fn(u8)>`, or anything after `where` but `{`.
            i = at
            opens = "{(;"
            while i < len(code) and code[i] not in opens:
                if where := WHERE.match(code, i):
                    opens = "{;"
                    i = where.end()
                else:
                    i = closing(code, i) + 1 if code[i] in "<([" else i + 1
            if i < len(code) and code[i] != ";":
                end = closing(code, i)
                yield match.start(), name, attributes, code[i + 1 : end]
                at = end + 1
        attributes = ""


WHERE = re.compile(r"\bwhere\b")
ATTRIBUTE = re.compile(r"#\s*!?\s*\[")
LETS_PASS = re.compile(r"\b(?:allow|expect|warn)\s*\(([^)]*)\)")
OTHER_FILE = re.compile(r"\bpath\s*=")
INCLUDE = re.compile(r"\binclude(?:_str|_bytes)?\b")
OWN_DATA = re.compile(r'include_(?:str|bytes)!\(\s*"([^"\\]+)"\s*,?\s*\)')
DERIVES_CLONE = re.compile(r"\bderive\s*\([^)]*\bClone\b")
OPEN_FIELD = re.compile(r"pub\s+\w")
LENT = re.compile(r"'(?!static\b)[a-z]\w*\b(?!')")


def let_pass(listed: str, crate: str) -> str:
    """What an `allow` names that may not be let pass, or nothing. Under `forbid` the compiler sees to the rest."""
    for item in listed.split(","):
        lint = item.strip()
        if lint == "warnings":
            return lint
        if crate == "shell" and lint and not lint.startswith("reason") and lint not in SHELL_ALLOWS:
            return lint
    return ""


def check_source(text: str, path: Path = Path("src/lib.rs"), crate: str = "") -> list[tuple[int, str]]:
    """What a file of Rust breaks that clippy does not see, each with its line. `path` is its place in the crate."""
    code = code_alone(text)
    found = []
    if path.parts[0] not in ("src", "tests"):
        found.append((0, "a file of Rust stands under src/ or tests/ of its crate"))
    for match in ATTRIBUTE.finditer(code):
        attribute = code[match.start() : closing(code, match.end() - 1) + 1]
        if OTHER_FILE.search(attribute):
            found.append((match.start(), "a file of Rust is reached by a plain `mod`, not by a path"))
        for passed in LETS_PASS.finditer(attribute):
            if lint := let_pass(passed.group(1), crate):
                found.append((match.start(), f"{lint} may not be let pass here"))
    for match in INCLUDE.finditer(code):
        data = OWN_DATA.match(text, match.start())
        # Counted from the crate's folder: a place above it starts with "..".
        if not data or os.path.normpath(path.parent / data.group(1)).startswith(("..", "/")):
            found.append((match.start(), "only include_str! and include_bytes! of a file of this crate, in one string"))
    for at, name, attributes, body in structs(code):
        lent = all(LENT.search(field) for field in fields(body))
        if any(OPEN_FIELD.match(field) for field in fields(body)) and not (lent or DERIVES_CLONE.search(attributes)):
            found.append((at, f"{name} has an open field and is no plain value: close its fields, or derive Clone"))
    return [(code.count("\n", 0, at) + 1, message) for at, message in sorted(found)]


# What stands for a tile's size: the constant, the names the parts give it, and its number. `_tile_size()` adds the
# names a file declares from it.
TILE_NAMES = ("TILE", "A_TILE", "TILE_SIZE")
TILE_ALIAS = re.compile(r"\bconst\s+(\w+)\s*:\s*\w+\s*=\s*(?:base::)?(?:tuning::)?TILE_SIZE\s+as\s+\w+\s*;")


def _tile_size(code: str) -> str:
    """The pattern of one operand that is a tile's size in this file."""
    names = "|".join(sorted({*TILE_NAMES, *TILE_ALIAS.findall(code)}))
    return rf"(?:(?:base::)?(?:tuning::)?\b(?:{names})\b(?:\s+as\s+\w+)?|(?<![\w.])32\.0\b)"


# A coordinate of a cell or a place: `.x` and `.y`, the field and the method.
COORDINATE = r"\.[xy](?:\(\)|(?!\w))"
# What may stand between a coordinate and the product or quotient it goes into: a cast, the brackets around it, and a
# sum that a bracket closes (in `a.y() + n * TILE` the coordinate is not multiplied).
AS_A_TYPE = r"(?:\s+as\s+\w+)?"
TO_ITS_FACTOR = rf"{AS_A_TYPE}(?:(?:\s*[+-]\s*[\w.]+(?:\(\))?{AS_A_TYPE})?\s*\))*"
# A tile's size as a whole number: the number itself, and the constant where nothing makes a float of it.
WHOLE_NUMBER = r"(?<![\w.])32\b(?![.\w])"
WHOLE_SIZE = rf"(?:(?:base::)?(?:tuning::)?\bTILE_SIZE\b(?!\s+as\s+f)|{WHOLE_NUMBER})"
THIRTY_TWO = re.compile(r"(?<![\w.])32\b")


def _names_a_size(code: str) -> bool:
    """Whether a tile's size can stand in this file at all, asked before the slow patterns are."""
    return "TILE" in code or THIRTY_TWO.search(code) is not None


def _divides(code: str) -> Iterator[int]:
    """Where a place is turned into a tile by a tile's size: a coordinate divided, a quotient floored or made a cell,
    a whole division, a remainder."""
    if not _names_a_size(code):
        return
    size = _tile_size(code)
    quotient = re.compile(rf"/\s*\(?\s*{size}")
    always = re.compile(
        rf"\bas\s+i(?:32|64)\)?\s*/\s*{size}|%\s*{size}|[/%]\s*\(?\s*{WHOLE_SIZE}"
        rf"|\b(?:div_euclid|rem_euclid|fposmod|posmod|snappedf|snappedi)\s*\([^;{{}}]*?(?:{size}|{WHOLE_NUMBER})"
    )
    # Found at its `/`, where the floored look finds it too, so that one quotient is one line.
    of_a_coordinate = re.compile(rf"{COORDINATE}{TO_ITS_FACTOR}\s*(/)\s*\(?\s*{size}")
    floored = re.compile(r"\b(?:floori?|to_cell)\s*\(")
    for match in always.finditer(code):
        yield match.start()
    for match in of_a_coordinate.finditer(code):
        yield match.start(1)
    # A statement at a time, so that a chain broken over lines is one.
    for statement in re.finditer(r"[^;{}]+", code):
        if floored.search(statement.group()):
            for match in quotient.finditer(statement.group()):
                yield statement.start() + match.start()


def _multiplies(code: str) -> Iterator[int]:
    """Where a tile's number is turned into a place by a tile's size: a cell's x or y, or a cell, times the size, in
    either order, through a cast, a `::from(`, a sum and the brackets around them."""
    if not _names_a_size(code):
        return
    size = rf"(?:{_tile_size(code)}|{WHOLE_NUMBER})"
    of_a_tile = rf"(?:{COORDINATE}|\bto_vec2\(\))"
    product = re.compile(
        rf"{of_a_tile}{TO_ITS_FACTOR}\s*\*\s*(?:\(\s*)*{size}"
        rf"|{size}(?:\s*\))?\s*\*\s*(?:\(\s*)*(?:\w+::from\(\s*)?[\w.]*{of_a_tile}"
    )
    for match in product.finditer(code):
        yield match.start()


def _matches(pattern: str) -> Callable[[str], Iterator[int]]:
    compiled = re.compile(pattern)
    return lambda code: (match.start() for match in compiled.finditer(code))


class Rule(NamedTuple):
    """What only the files of `may` do, each with why: `where` finds it in a file's code."""

    what: str
    way_out: str
    where: Callable[[str], Iterator[int]]
    may: dict[str, str]


INSIDE = "a building's own cells of 32 px, whatever a tile of the streets measures"
FAKE = "a fake's answers on a hand-drawn map of 32 px tiles"
# A `static` that can be written while the game runs, told by its type, and a `thread_local!`, which is made to be.
# A lifetime ('static) is none of them.
WRITTEN_STATIC = (
    r"(?<!')\bstatic\s+(?:mut\s+\w+|\w+\s*:[^=;]*?"
    r"(?:\bAtomic\w+|\b(?:Mutex|RwLock|OnceLock|Condvar)\b|\b(?:Once|Ref|Unsafe)?Cell<))"
    r"|\bthread_local\s*!"
)
RULES = (
    Rule(
        "shuts a street",
        "a street is shut only as the closure planner accepted it (closures-and-regions: plan_closures, or "
        "pin_closures for a scene), by the root's dawn",
        _matches(r"(?<!fn )\b(?:close_streets|shut_as_recorded)\s*\("),
        {
            "the-game/src/day.rs": "the dawn shuts and draws what the planner chose",
            "the-game/src/escape.rs": "the escape's city opens every street: the call, with nothing to shut",
            "closures-and-regions/src/day/closures.rs": "the planner's own step of that name",
        },
    ),
    Rule(
        "builds a closure",
        "ask the closure planner (closures-and-regions: plan_closures, or pin_closures for a scene), which checks "
        "each against what keeps the day winnable",
        _matches(r"\b\w+::of_a_(?:street|park)\b|\bParkFence::fence\b"),
        {
            "closures-and-regions/src/day/closures.rs": "the planner builds each closure it accepts, and the fence",
            "closures-and-regions/src/day/pinned.rs": "a scene's closure, built once the planner's own check holds",
            "facts/src/ways/road_closure.rs": "the fenced park's runs",
            "the-cordon/src/cordon.rs": "reads the fence's runs for the line the officers stand on, and shuts nothing",
        },
    ),
    Rule(
        "makes a street lattice",
        "take the StreetLattice this is handed: the root makes the run's once, on the run's own sizes",
        _matches(r"\bStreetLattice::new\b"),
        {
            "the-game/src/city.rs": "the root",
            "rigs/src/cost_table.rs": "the table of what each row costs, a run of its own on the game's sizes",
            "scene-recipes/src/cli.rs": "the play of a scene's file, a run of its own, read before there is a city",
        },
    ),
    Rule(
        "makes the city's sizes",
        "ask the sizes of the lattice this is handed (StreetLattice::sizes()): another object answers the game's "
        "sizes for a run that is played on others",
        _matches(r"\bCitySizes::(?:of_the_game|read|new)\b"),
        {
            "rows/src/run_config.rs": "the run's configuration, which holds the run's own",
            "rigs/src/cost_table.rs": "the table of what each row costs, a run of its own on the game's sizes",
        },
    ),
    Rule(
        "turns a place into a tile by a tile's size",
        "ask the map's grid (map.grid().tile_at()): a street's tiles are not 32 px across",
        _divides,
        {
            "houses/src/house.rs": INSIDE,
            "houses/src/house/sheets.rs": INSIDE,
            "shadows/src/roofs.rs": INSIDE,
            "ports/src/around.rs": FAKE,
        },
    ),
    Rule(
        "turns a tile into a place by a tile's size",
        "ask the map's grid (map.grid().start_of(), middle_of(), rect_of()): a street's tiles are not 32 px across",
        _multiplies,
        {"escape-building/src/rooms.rs": INSIDE, "houses/src/house/dressed.rs": INSIDE},
    ),
    Rule(
        "keeps state in a static",
        "hand it in: the root makes what is kept between steps and lends it (a value nobody changes is a `const`, or "
        "made once in a `LazyLock`)",
        _matches(WRITTEN_STATIC),
        {
            "shell/src/browser.rs": "what the browser's callbacks reach, which nothing can lend them",
            "rows/src/city_kit/drawn_art.rs": "the tests' reading of the art, which keeps each picture it has decoded",
        },
    ),
    Rule(
        "takes the grid of no map",
        "take the grid of the map this is handed (map.grid()): the even grid is right only where every tile is 32 px",
        _matches(r"\bTileGrid::even\b"),
        {
            "escape-building/src/building.rs": INSIDE,
            "facts/src/map/world_map.rs": "a map with no streets has the even grid",
            "facts/src/map/fixtures.rs": "no fixtures on no map",
        },
    ),
)
# The listed files that a pull request open beside the list writes: until it has landed, such a file may be missing or
# not do its thing yet. Each is taken out of here once it has.
MEETING = frozenset({"the-game/src/escape.rs", "rigs/src/cost_table.rs"})

# The attribute of what is compiled for the tests alone, and a module declared by name.
FOR_TESTS = re.compile(r"#\s*\[\s*cfg\s*\(\s*(?:all\s*\(\s*)?test\b")
MODULE = re.compile(r"\bmod\s+(\w+)\s*;")
# What starts an item, which ends at its body or at a `;`. Anything else under an attribute is a part of something: a
# field, a variant, an arm of a `match`, a statement, which ends at a `,` or where what holds it closes.
ITEM = re.compile(
    r"\s*(?:pub(?:\s*\([^)]*\))?\s+)?"
    r"(?:fn|mod|struct|enum|union|impl|trait|use|const|static|type|extern|async|unsafe|let|macro_rules)\b"
)


def item_end(code: str, at: int) -> int:
    """The last character of the item that starts at `at`."""
    end = at
    while end < len(code) and code[end] not in "{;":
        end = closing(code, end) + 1 if code[end] in "([" else end + 1
    return closing(code, end) if end < len(code) and code[end] == "{" else end


def part_end(code: str, at: int) -> int:
    """The last character of the field, variant, arm or statement that starts at `at`."""
    end = at
    while end < len(code):
        char = code[end]
        if char in ",;":
            return end
        if char in ")]}":
            return end - 1
        if char == "{":
            end = closing(code, end)
            after = len(code) - len(code[end + 1 :].lstrip())
            return after if code[after : after + 1] == "," else end
        # A `<` that stands against a name opens the arguments of a type; one with a space before it compares.
        if char in "([" or (char == "<" and (code[end - 1].isalnum() or code[end - 1] in "_:")):
            end = closing(code, end)
        end += 1
    return end


def without_tests(code: str) -> tuple[str, list[str]]:
    """The code, blanked as `code_alone()` blanks it, with everything under `#[cfg(test)]` blanked too, and the names
    of the modules that stand in files of their own under it."""
    modules = []
    for match in FOR_TESTS.finditer(code):
        # One inside what is blanked already.
        if code[match.start()] != "#":
            continue
        at = closing(code, code.index("[", match.start())) + 1
        while attribute := ATTRIBUTE.match(code, len(code) - len(code[at:].lstrip())):
            at = closing(code, attribute.end() - 1) + 1
        end = item_end(code, at) if ITEM.match(code, at) else part_end(code, at)
        if declared := MODULE.search(code, at, end + 1):
            modules.append(declared.group(1))
        code = code[: match.start()] + re.sub(r"[^\n]", " ", code[match.start() : end + 1]) + code[end + 1 :]
    return code, modules


def game_code(folder: Path) -> dict[str, str]:
    """The code of each file of a crate that the game is built from: under src/, and not for the tests alone."""
    found: dict[str, str] = {}
    for_tests: list[Path] = []
    for path in sorted((folder / "src").rglob("*.rs")):
        code, modules = without_tests(code_alone(path.read_text(encoding="utf-8")))
        found[path.relative_to(folder).as_posix()] = code
        # Where the modules of this file stand: beside it for a root, else in a folder of its name.
        beside = path.parent if path.name in ("lib.rs", "main.rs", "mod.rs") else path.with_suffix("")
        for_tests += [beside / name for name in modules]
    tests = [under.relative_to(folder).as_posix() for under in for_tests]
    return {
        file: code
        for file, code in found.items()
        if not any(file == f"{under}.rs" or file.startswith(f"{under}/") for under in tests)
    }


def check_rules(folders: list[Path]) -> list[str]:
    """Each place the game does what only a few files may (`RULES`), and each of those that no longer does."""
    failures = []
    for folder in folders:
        files = game_code(folder)
        for rule in RULES:
            held: set[str] = set()
            for file, code in files.items():
                place = f"{folder.name}/{file}"
                lines = sorted({code.count("\n", 0, at) + 1 for at in rule.where(code)})
                if place in rule.may:
                    held |= {place} if lines else set()
                    continue
                failures += [f"crates/{place}:{line}: {rule.what}; {rule.way_out}" for line in lines]
            if files:
                failures += [
                    f"crates/{place}: no longer {rule.what}; take it out of RULES in tools/lib_game_crates.py"
                    for place in rule.may
                    if place.startswith(f"{folder.name}/") and place not in held | MEETING
                ]
    return failures


def check_listed(game: Path) -> list[str]:
    """Each file `RULES` lists that is gone, its crate removed or renamed. Asked of the whole workspace alone, since
    `check_rules()` sees only what a crate that is there holds."""
    return [
        f"crates/{place}: is gone, and was listed as one that {rule.what}; take it out of RULES in "
        "tools/lib_game_crates.py"
        for rule in RULES
        for place in rule.may
        if place not in MEETING and not (game / "crates" / place).is_file()
    ]


def check(game: Path, only: str = "") -> list[str]:
    """Every failure of the workspace and its crates, or of one crate beside the workspace's own."""
    folders = sorted(path.parent for path in (game / "crates").glob("*/Cargo.toml"))
    crates = {folder.name for folder in folders}
    failures = check_settings(game) + check_workspace(game) + check_features(game)
    failures += check_rules([folder for folder in folders if not only or folder.name == only])
    for folder in folders:
        if only and folder.name != only:
            continue
        failures += check_manifest(folder, crates)
        for path in sorted(folder.rglob("*.rs")):
            for line, message in check_source(path.read_text(encoding="utf-8"), path.relative_to(folder), folder.name):
                failures.append(f"{path.relative_to(game)}:{line}: {message}")
    return failures


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(
        prog="tools/lib_game_crates.py",
        description="Fails a crate of game/ that names what it may not, gets round a lint, or does what only a few "
        "files may (shut a street, make the run's lattice or sizes, reckon by a tile's size, keep a static); its "
        "header has the rules.",
        epilog="example: uv run python tools/lib_game_crates.py walkers",
    )
    parser.add_argument("crate", nargs="?", default="", help="this crate alone (default: all of them)")
    args = parser.parse_args(argv)
    if args.crate and not (ROOT / "game" / "crates" / args.crate / "Cargo.toml").is_file():
        parser.error(f"no crate is named {args.crate}")
    failures = check(ROOT / "game", args.crate)
    if not args.crate:
        failures += check_listed(ROOT / "game")
    for failure in failures:
        print(f"game/{failure}", file=sys.stderr)
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
