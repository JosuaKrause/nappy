#!/usr/bin/env python3
"""Fails a read of the street lattice's numbers elsewhere, and the game's lattice made outside `src/main.gd`.

How many tiles a block, a sidewalk and the road of each direction are, and how many px wide the
sidewalk and the road of each direction are, are eight constants of `Tuning` (`NAMES`), and
`StreetLattice` (`src/city/street_lattice.gd`) is the one object that reads them: everything else
asks the lattice it is handed, which answers for the street that is meant, so a street running up
the screen and one running across it may differ in width without a reader that still holds the other
direction's number. This reads every `.gd` file under `src/`, `tests/` and `tools/` as text and
fails three kinds of line:

- `Tuning.<name>` for one of those names, in any file but the lattice's own;
- the bare name inside `src/autoload/tuning.gd`, where the constant is in scope, anywhere but on the
  line that declares it;
- a call of `StreetLattice.of_the_game()` under `src/` anywhere but in the composition root
  (`src/main.gd`), which makes the game's lattice once and hands it down (`docs/ARCHITECTURE.md`).
  A suite and a tool may call it, since they are their own roots.

Comments and string literals are not read. A name the lattice's own file no longer reads fails too,
so the list here cannot outlive the numbers it describes.

What it cannot see: one of the numbers written out as a literal, a width worked out from what the
lattice answers for the wrong street, a number written out against a street of six tiles with no
word of the lattice, an alias of `Tuning` (`const T := Tuning`, a `preload` of its script),
`Tuning.get("BLOCK_SIZE")`, `(Tuning).BLOCK_SIZE`, a line break between `Tuning` and the name, and
the same forms of a call of `of_the_game()`.

This runs under the host's own `python3` (tools/lint.sh calls it), so it stays 3.9-compatible.

  uv run python tools/check_lattice_readers.py
  uv run python tools/check_lattice_readers.py --root /path/to/a/copy
"""

from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from check_closure_writers import strip_code

ROOT = Path(__file__).resolve().parent.parent

LATTICE = "src/city/street_lattice.gd"
TUNING = "src/autoload/tuning.gd"
FOLDERS = ("src", "tests", "tools")
NAMES = (
    "BLOCK_SIZE",
    "SIDEWALK_WIDTH",
    "ROAD_TILES_ACROSS",
    "ROAD_TILES_UP",
    "SIDEWALK_PX_ACROSS",
    "ROAD_PX_ACROSS",
    "SIDEWALK_PX_UP",
    "ROAD_PX_UP",
)

_ANY = "|".join(NAMES)
QUALIFIED = re.compile(r"\bTuning[ \t]*\.[ \t]*(" + _ANY + r")\b")
BARE = re.compile(r"(?<![\w.])(" + _ANY + r")\b")
DECLARED = re.compile(r"^const[ \t]+(" + _ANY + r")\b")
COMPOSITION_ROOT = "src/main.gd"
THE_GAMES_LATTICE = re.compile(r"\bStreetLattice[ \t]*\.[ \t]*of_the_game[ \t]*\(")


def scan(root: Path) -> list[str]:
    """Every failure, as `path:line: message`, for the tree at `root`."""
    lattice = root / LATTICE
    if not lattice.is_file():
        # A checkout with no game code (a fixture of the doc lint) has no lattice to go round.
        return []
    failures: list[str] = []
    for folder in FOLDERS:
        for path in sorted((root / folder).rglob("*.gd")):
            rel = path.relative_to(root).as_posix()
            if rel == LATTICE:
                continue
            for number, raw in enumerate(path.read_text(encoding="utf-8").splitlines(), start=1):
                code = strip_code(raw)
                found = QUALIFIED.findall(code)
                if rel == TUNING:
                    declared = DECLARED.match(code)
                    found += BARE.findall(code[declared.end() :] if declared else code)
                if folder == "src" and rel != COMPOSITION_ROOT and THE_GAMES_LATTICE.search(code):
                    failures.append(
                        f"{rel}:{number}: StreetLattice.of_the_game() called outside {COMPOSITION_ROOT}; "
                        "take the StreetLattice this is handed (tools/check_lattice_readers.py --help)"
                    )
                for name in found:
                    failures.append(
                        f"{rel}:{number}: {name} read outside {LATTICE}; ask the StreetLattice this is handed "
                        "(tools/check_lattice_readers.py --help)"
                    )
    own = "\n".join(strip_code(line) for line in lattice.read_text(encoding="utf-8").splitlines())
    read = set(QUALIFIED.findall(own))
    for name in NAMES:
        if name not in read:
            failures.append(
                f"{LATTICE}: no longer reads Tuning.{name}; take it out of NAMES in tools/check_lattice_readers.py"
            )
    return failures


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        prog="tools/check_lattice_readers.py",
        description="Fails one of the numbers the city's streets are laid out by (a block's size and a "
        "sidewalk's and a road's width in tiles, the sidewalk's and the road's width in px by direction) read "
        "anywhere under src/, tests/ or tools/ "
        "but in the street lattice, which everything else asks; and fails a call of "
        f"StreetLattice.of_the_game() under src/ anywhere but in {COMPOSITION_ROOT}, which makes the game's "
        "lattice once and hands it down.",
        epilog="example: uv run python tools/check_lattice_readers.py",
        allow_abbrev=False,
    )
    parser.add_argument("--root", type=Path, default=ROOT, help="the checkout to read (default: this one)")
    args = parser.parse_args(argv)
    failures = scan(args.root.resolve())
    for failure in failures:
        print(failure)
    if failures:
        print(f"tools/check_lattice_readers.py: {len(failures)} failure(s)", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
