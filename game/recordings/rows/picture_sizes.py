#!/usr/bin/env python3
"""Writes game/crates/rows/data/picture_sizes.json, how big every picture is, which `rows::PictureSizes` reads.

    python3 game/recordings/rows/picture_sizes.py           # writes it
    python3 game/recordings/rows/picture_sizes.py --check   # says whether it is what it would write

It is run again whenever a picture was added, taken away or changed, after the sheets were baked:

1. `pictures` comes from the sheets' own table, assets/atlases/baked/regions.json (tools/bake-atlases.sh makes it):
   for each picture the size it was drawn at and the part of that which is on the sheet.
2. `figures` comes from figure_boxes.json beside this script: the boxes of the figures rendered from a model, which
   the old game works out from the way they walk. `ask.sh` beside it writes that file anew.
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path
from typing import Any

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
SHEETS = ROOT / "assets/atlases/baked/regions.json"
FIGURES = HERE / "figure_boxes.json"
WRITTEN = ROOT / "game/crates/rows/data/picture_sizes.json"


def picture_sizes(sheets: dict[str, Any], figures: dict[str, Any]) -> str:
    """The data file: one line a picture and one a look, so that a change shows what it changes."""
    pictures = {}
    for name, region in sorted(sheets["regions"].items()):
        _, _, wide, high = region["rect"]
        pictures[name] = [*region["size"], *region.get("at", [0, 0]), wide, high]
    lines = [
        ",\n".join(f"{json.dumps(name)}: {json.dumps(entry)}" for name, entry in entries.items())
        for entries in (pictures, figures)
    ]
    return '{"pictures": {\n' + lines[0] + '\n},\n"figures": {\n' + lines[1] + "\n}}\n"


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--check", action="store_true", help="write nothing, and fail where the file is another")
    asked = parser.parse_args()
    if not SHEETS.exists():
        print("picture_sizes.py: no baked sheets; run tools/bake-atlases.sh first", file=sys.stderr)
        return 1
    text = picture_sizes(json.loads(SHEETS.read_text()), json.loads(FIGURES.read_text()))
    if not asked.check:
        WRITTEN.write_text(text)
        return 0
    if not WRITTEN.exists() or WRITTEN.read_text() != text:
        print("picture_sizes.py: the sizes are not those of the sheets; run it without --check", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
