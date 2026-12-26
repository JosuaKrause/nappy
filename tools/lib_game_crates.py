#!/usr/bin/env python3
"""Holds the crates of the new game (game/) to what each may name and use. `tools/game.sh check` runs it.

What a crate may name, read from every Cargo.toml:

- a contract names only the contracts before it, and `paint` does not name `ports`;
- a part names contracts and no other part, for its code, its tests and its build alike, so that it is written
  and tested alone. The four in `NAMES_PARTS` are the exception: they need a game that runs;
- a crate from outside stands in `OUTSIDE`, beside the one crate that may name it;
- a dependency is written `name.workspace = true` and the folder is the crate's name, so that a name says which
  crate is meant.

What a crate may use is clippy's to catch, by the lints game/Cargo.toml switches on. Three things are left:

- every crate takes those lints, and none lets one of them pass by an `allow`;
- `base` and `shell` each have a clippy.toml of their own, without the floats and without the clock, which is
  otherwise the workspace's;
- a field is `pub` only on a plain value, which is a struct that derives `Clone`: what can be copied has nothing
  to guard; or on what is lent for one call, a struct whose every field is a borrow and so owns nothing.
  (That such a struct has no closed field beside the open one is clippy's `partial_pub_fields`.)
"""

from __future__ import annotations

import argparse
import re
import sys
import tomllib
from collections.abc import Iterator
from pathlib import Path
from typing import Any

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
DEPENDENCIES = ("dependencies", "dev-dependencies", "build-dependencies")
# What a crate may say of a dependency beside `workspace`.
SAID_OF_A_DEPENDENCY = {"workspace", "features", "default-features", "optional"}

# The lints of the workspace as they have to stand, `unsafe_code` so that no `allow` can undo it.
LINTS = {
    "rust": {"unsafe_code": "forbid"},
    "clippy": {"disallowed_methods": "deny", "disallowed_types": "deny", "partial_pub_fields": "deny"},
}
# The lints an `allow` may not name: those three, and the groups that hold them.
GUARDED = re.compile(
    r"clippy::(?:disallowed_methods|disallowed_types|partial_pub_fields|all|style|restriction)\b|\bwarnings\b"
)
# What the clippy.toml of a crate leaves out of the workspace's, by the start of a path.
OWN_CLIPPY = {"base": ("f32::", "f64::"), "shell": ("std::time::",)}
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


def listed(manifest: dict[str, Any]) -> Iterator[tuple[str, str, Any]]:
    """Each dependency of a manifest: the table it stands in, its name, and what is said of it."""
    tables = [("", manifest)] + [(f"target.{name}.", table) for name, table in manifest.get("target", {}).items()]
    for where, table in tables:
        for kind in DEPENDENCIES:
            for name, value in table.get(kind, {}).items():
                yield f"{where}{kind}", name, value


def without(lists: dict[str, Any], left_out: tuple[str, ...]) -> dict[str, Any]:
    """A clippy.toml without the paths that start with one of `left_out`, nor a list that is empty then."""
    kept = {
        key: [entry for entry in value if not entry["path"].startswith(left_out)] if key in CLIPPY_LISTS else value
        for key, value in lists.items()
    }
    return {key: value for key, value in kept.items() if value}


def check_workspace(game: Path) -> list[str]:
    """What is wrong with game/Cargo.toml and the two clippy.toml that stand in for the workspace's."""
    failures = []
    workspace = read(game / "Cargo.toml").get("workspace", {})
    if workspace.get("members") != ["crates/*"] or "exclude" in workspace:
        failures.append('Cargo.toml: the members are ["crates/*"], all of them')
    for name, value in workspace.get("dependencies", {}).items():
        if name in OUTSIDE:
            version = value.get("version", "") if isinstance(value, dict) else value
            stray = set(value) - {"version", "features", "default-features"} if isinstance(value, dict) else set()
            if not str(version).startswith("=") or stray:
                failures.append(f'Cargo.toml: {name} is from outside and is held to one version, as "=1.2.3"')
        elif value != {"path": f"crates/{name}"}:
            failures.append(f'Cargo.toml: {name} is {{ path = "crates/{name}" }}, or it is not on the plan\'s list')
    for tool, lints in LINTS.items():
        for lint, level in lints.items():
            if workspace.get("lints", {}).get(tool, {}).get(lint) != level:
                failures.append(f'Cargo.toml: the lint {tool}::{lint} has to stand at "{level}"')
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


def check_manifest(folder: Path, crates: set[str]) -> list[str]:
    failures = []
    crate = folder.name
    manifest = read(folder / "Cargo.toml")
    if manifest.get("package", {}).get("name") != crate:
        failures.append(f"the package has to be named as its folder, {crate}")
    if manifest.get("lints") != {"workspace": True}:
        failures.append("it has to take the workspace's lints: [lints] with workspace = true, and nothing else")
    for table, name, value in listed(manifest):
        reason = may_name(crate, name, crates)
        if reason:
            failures.append(f"[{table}] {reason}")
        elif not isinstance(value, dict) or value.get("workspace") is not True or set(value) - SAID_OF_A_DEPENDENCY:
            failures.append(f"[{table}] {name} has to be written {name}.workspace = true")
    for path in (folder / "clippy.toml", folder / ".clippy.toml"):
        if path.exists() and (crate not in OWN_CLIPPY or path.name != "clippy.toml"):
            failures.append(f"{path.name}: only {' and '.join(OWN_CLIPPY)} have one, clippy.toml by name")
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


TOKEN = re.compile(r"#!?\s*\[|\bpub\b(?:\s*\([^)]*\))?|\bstruct\s+(\w+)|\S")


def structs(code: str) -> Iterator[tuple[int, str, str, str]]:
    """Each struct with a body: where it starts, its name, its attributes and its body."""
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
            i = at
            while i < len(code) and code[i] not in "{(;":
                i = closing(code, i) + 1 if code[i] == "<" else i + 1
            if i < len(code) and code[i] != ";":
                end = closing(code, i)
                yield match.start(), name, attributes, code[i + 1 : end]
                at = end + 1
        attributes = ""


ATTRIBUTE = re.compile(r"#!?\s*\[")
LETS_PASS = re.compile(r"\b(?:allow|expect|warn)\s*\(([^)]*)\)")
DERIVES_CLONE = re.compile(r"\bderive\s*\([^)]*\bClone\b")
OPEN_FIELD = re.compile(r"pub\s+\w")
LENT = re.compile(r"'(?!static\b)[a-z]\w*\b(?!')")


def check_source(text: str) -> list[tuple[int, str]]:
    """What a file of Rust breaks that clippy does not see, each with its line."""
    code = code_alone(text)
    found = []
    for match in ATTRIBUTE.finditer(code):
        attribute = code[match.start() : closing(code, match.end() - 1) + 1]
        for passed in LETS_PASS.finditer(attribute):
            if guarded := GUARDED.search(passed.group(1)):
                found.append((match.start(), f"{guarded.group()} may not be let pass: the rule has no exception here"))
    for at, name, attributes, body in structs(code):
        lent = all(LENT.search(field) for field in fields(body))
        if any(OPEN_FIELD.match(field) for field in fields(body)) and not (lent or DERIVES_CLONE.search(attributes)):
            found.append((at, f"{name} has an open field and is no plain value: close its fields, or derive Clone"))
    return [(code.count("\n", 0, at) + 1, message) for at, message in sorted(found)]


def check(game: Path, only: str = "") -> list[str]:
    """Every failure of the workspace and its crates, or of one crate beside the workspace's own."""
    folders = sorted(path.parent for path in (game / "crates").glob("*/Cargo.toml"))
    crates = {folder.name for folder in folders}
    failures = check_workspace(game)
    for folder in folders:
        if only and folder.name != only:
            continue
        failures += check_manifest(folder, crates)
        for path in sorted(folder.rglob("*.rs")):
            for line, message in check_source(path.read_text(encoding="utf-8")):
                failures.append(f"{path.relative_to(game)}:{line}: {message}")
    return failures


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(
        prog="tools/lib_game_crates.py",
        description="Fails a crate of game/ that names what it may not or gets round a lint; its header has the rules.",
        epilog="example: uv run python tools/lib_game_crates.py walkers",
    )
    parser.add_argument("crate", nargs="?", default="", help="this crate alone (default: all of them)")
    args = parser.parse_args(argv)
    if args.crate and not (ROOT / "game" / "crates" / args.crate / "Cargo.toml").is_file():
        parser.error(f"no crate is named {args.crate}")
    failures = check(ROOT / "game", args.crate)
    for failure in failures:
        print(f"game/{failure}", file=sys.stderr)
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
