#!/usr/bin/env python3
"""The tables of `game/recordings/steps/README.md` say what the code says of a recorded walk.

Whoever writes or reads a recorded walk reads the form in that README, and the crate
`runner-and-comparer` holds the same in its code. Two of its tables are held here:

- **The kinds a question is spelled in, and in how many numbers**: `KINDS` in `recorded.rs`. Each has a
  line that begins ``| `kind` | how many | ``.
- **Where both games may leave a group or a seam empty**: `GROUPS_THAT_MAY` and `SEAMS` in `owed.rs`. Each
  has the line `| name | in what words |`.

Both files are read as text. A list that cannot be read whole, by the length its own type names, is a
failure: a pattern that stopped matching would find nothing missing.

It is a check of the repository's own consistency, not of the game, so it runs on every pull
request, a docs-only one included, on which the game's own tests do not run; it needs nothing but Python.
"""

from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
README = "game/recordings/steps/README.md"
CRATE = "game/crates/runner-and-comparer/src"
RECORDED = f"{CRATE}/recorded.rs"
OWED = f"{CRATE}/owed.rs"
GROUPS = f"{CRATE}/groups.rs"
KIND = re.compile(r"\(\"([a-z_]+)\",\s*(\d+)\)")
MAY_BE_EMPTY = re.compile(
    r"\bowed\(\s*(?:\"([^\"\\]*)\"|([A-Z_]+)),\s*InAStep::\w+,\s*InTheWalk::\w+,\s*\"([^\"\\]*)\",?\s*\)"
)
TEXT = re.compile(r"\bconst ([A-Z_]+): &str = \"([^\"\\]*)\";")

EPILOG = """\
examples:
  uv run python tools/ci_steps_readme.py
"""


def list_named(name: str, code: str, entry: re.Pattern[str]) -> list[tuple[str, ...]] | None:
    """The entries of the list `const NAME: [...; HOW MANY] = [...];`, or None where they are not as many as it says."""
    found = re.search(rf"\bconst {name}: \[[^;=]*; (\d+)\] = \[\n(.*?)\n\];", code, re.DOTALL)
    if found is None:
        return None
    entries = [match.groups("") for match in entry.finditer(found[2])]
    return entries if entries and len(entries) == int(found[1]) else None


def check(recorded: str, owed: str, groups: str, readme: str) -> list[str]:
    failures: list[str] = []
    rows = readme.splitlines()
    kinds = list_named("KINDS", recorded, KIND)
    if kinds is None:
        failures.append(f"{RECORDED}: the list KINDS cannot be read whole")
    for kind, many in kinds or []:
        start = f"| `{kind}` | {many} | "
        if not any(row.startswith(start) for row in rows):
            failures.append(f"{README}: no line begins `{start}`, as KINDS in {RECORDED} has it")
    texts = dict(TEXT.findall(groups))
    for name in ("GROUPS_THAT_MAY", "SEAMS"):
        entries = list_named(name, owed, MAY_BE_EMPTY)
        if entries is None:
            failures.append(f"{OWED}: the list {name} cannot be read whole")
        for written, constant, words in entries or []:
            if constant and constant not in texts:
                failures.append(f"{GROUPS}: no text is named {constant}, which {name} in {OWED} names")
                continue
            line = f"| {written or texts[constant]} | {words} |"
            if line not in rows:
                failures.append(f"{README}: no line `{line}`, as {name} in {OWED} has it")
    return failures


def parse(argv: list[str]) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        prog="tools/ci_steps_readme.py",
        description=(
            f"Fails unless the tables of {README} say what the crate runner-and-comparer says: in how many"
            " numbers each kind is spelled, and where both games may leave a group or a seam empty. Reads"
            " both as text, so it needs no Rust. Takes no arguments."
        ),
        epilog=EPILOG,
        formatter_class=argparse.RawDescriptionHelpFormatter,
    )
    return parser.parse_args(argv)


def main(argv: list[str]) -> int:
    parse(argv)
    failures = check(*((ROOT / path).read_text(encoding="utf-8") for path in (RECORDED, OWED, GROUPS, README)))
    for failure in failures:
        print(f"FAILED: {failure}")
    if failures:
        return 1
    print(f"OK: {README} says of a recorded walk what the code says")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
