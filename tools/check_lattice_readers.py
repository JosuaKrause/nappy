#!/usr/bin/env python3
"""Fails a read of the city's sizes past `CitySizes`, and the game's lattice or its sizes made elsewhere.

The sizes a city is laid out by (a block's width and depth, a sidewalk and the road of each
direction in tiles and in px, the rows a building needs, a court's archways, a roof's reach) are the constants of
`Tuning` in `NAMES`, and `CitySizes` (`src/city/city_sizes.gd`) is the one object that reads them:
everything else asks the lattice it is handed (`StreetLattice`, `StreetLattice.sizes()`), which answers
for the axis or the street that is meant, so a run on other sizes meets no reader that still holds the
game's. This reads every `.gd` file under `src/`, `tests/` and `tools/` as text and fails four kinds
of line:

- `Tuning.<name>` for one of those names, in any file but `CitySizes`' own;
- the bare name inside `src/autoload/tuning.gd`, where the constant is in scope, anywhere but on the
  line that declares it;
- a call of `StreetLattice.new()` under `src/` anywhere but in the composition root
  (`src/main.gd`), which makes the run's lattice once and hands it down (`docs/ARCHITECTURE.md`);
- a call of `CitySizes.of_the_game()` or `CitySizes.read()`, which answers the game's sizes for whatever it is not
  asked, under `src/` anywhere but in the run's configuration (`src/run_config.gd`), whose `city_sizes()` are the
  run's own, the game's or others; and a call of `CitySizes.new()`, which makes any, under `src/` anywhere but in
  `CitySizes`' own file.
  A suite and a tool may make all of them, since they are their own roots.

Comments and string literals are not read. A name `CitySizes` no longer reads fails too,
so the list here cannot outlive the numbers it describes.

What it cannot see: one of the numbers written out as a literal, a width worked out from what the
lattice answers for the wrong street or the wrong side of a block, a number written out against a
street of six tiles with no word of the lattice, an alias of `Tuning` (`const T := Tuning`, a `preload` of its script),
`Tuning.get("BLOCK_TILES_WIDE")`, `(Tuning).BLOCK_TILES_WIDE`, a line break between `Tuning` and the name, and
the same forms of the four calls. A tile's side, `Tuning.TILE_SIZE`, is `tools/check_tile_arithmetic.py`'s.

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

SIZES = "src/city/city_sizes.gd"
TUNING = "src/autoload/tuning.gd"
FOLDERS = ("src", "tests", "tools")
NAMES = (
    "BLOCK_TILES_WIDE",
    "BLOCK_TILES_DEEP",
    "SIDEWALK_WIDTH",
    "ROAD_TILES_ACROSS",
    "ROAD_TILES_UP",
    "SIDEWALK_PX_ACROSS",
    "ROAD_PX_ACROSS",
    "SIDEWALK_PX_UP",
    "ROAD_PX_UP",
    "MIN_BUILDING_ROWS",
    "COURTYARD_ARCHWAYS",
    "ROOF_REACH_PX",
)

_ANY = "|".join(NAMES)
QUALIFIED = re.compile(r"\bTuning[ \t]*\.[ \t]*(" + _ANY + r")\b")
BARE = re.compile(r"(?<![\w.])(" + _ANY + r")\b")
DECLARED = re.compile(r"^const[ \t]+(" + _ANY + r")\b")
COMPOSITION_ROOT = "src/main.gd"
RUN_CONFIG = "src/run_config.gd"
# A call only one file under src/ may make, what it is called in a failure, that file, and what to ask instead.
MADE_ONCE = (
    (
        re.compile(r"\bStreetLattice[ \t]*\.[ \t]*new[ \t]*\("),
        "StreetLattice.new()",
        COMPOSITION_ROOT,
        "take the StreetLattice this is handed",
    ),
    (
        re.compile(r"\bCitySizes[ \t]*\.[ \t]*of_the_game[ \t]*\("),
        "CitySizes.of_the_game()",
        RUN_CONFIG,
        "ask the sizes of the lattice this is handed",
    ),
    (
        re.compile(r"\bCitySizes[ \t]*\.[ \t]*read[ \t]*\("),
        "CitySizes.read()",
        RUN_CONFIG,
        "ask the sizes of the lattice this is handed",
    ),
    (
        re.compile(r"\bCitySizes[ \t]*\.[ \t]*new[ \t]*\("),
        "CitySizes.new()",
        SIZES,
        "ask the sizes of the lattice this is handed",
    ),
)


def scan(root: Path) -> list[str]:
    """Every failure, as `path:line: message`, for the tree at `root`."""
    sizes = root / SIZES
    if not sizes.is_file():
        # A checkout with no game code (a fixture of the doc lint) has no sizes to go round.
        return []
    failures: list[str] = []
    for folder in FOLDERS:
        for path in sorted((root / folder).rglob("*.gd")):
            rel = path.relative_to(root).as_posix()
            if rel == SIZES:
                continue
            for number, raw in enumerate(path.read_text(encoding="utf-8").splitlines(), start=1):
                code = strip_code(raw)
                found = QUALIFIED.findall(code)
                if rel == TUNING:
                    declared = DECLARED.match(code)
                    found += BARE.findall(code[declared.end() :] if declared else code)
                for call, named, maker, instead in MADE_ONCE:
                    if folder == "src" and rel != maker and call.search(code):
                        failures.append(
                            f"{rel}:{number}: {named} called outside {maker}; {instead} "
                            "(tools/check_lattice_readers.py --help)"
                        )
                for name in found:
                    failures.append(
                        f"{rel}:{number}: {name} read outside {SIZES}; ask the StreetLattice this is handed "
                        "(tools/check_lattice_readers.py --help)"
                    )
    own = "\n".join(strip_code(line) for line in sizes.read_text(encoding="utf-8").splitlines())
    read = set(QUALIFIED.findall(own))
    for name in NAMES:
        if name not in read:
            failures.append(
                f"{SIZES}: no longer reads Tuning.{name}; take it out of NAMES in tools/check_lattice_readers.py"
            )
    return failures


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        prog="tools/check_lattice_readers.py",
        description="Fails one of the sizes the city is laid out by (a block's width and depth, a sidewalk's and a "
        "road's width in tiles and in px by direction, the rows a building needs, a court's archways, how "
        f"far a roof reaches) read anywhere under src/, tests/ or tools/ but in {SIZES}, whose sizes everything else "
        "asks the street lattice for; and "
        f"fails under src/ a StreetLattice made anywhere but in {COMPOSITION_ROOT}, CitySizes.of_the_game() or "
        f"CitySizes.read() asked anywhere but in {RUN_CONFIG}, which hands on the run's own sizes, and CitySizes.new() "
        f"anywhere but in {SIZES}.",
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
