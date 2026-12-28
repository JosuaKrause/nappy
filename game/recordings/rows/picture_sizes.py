#!/usr/bin/env python3
"""Writes game/crates/rows/data/picture_sizes.json, how big every picture is, which `rows::PictureSizes` reads,
and beside the sizes the outlines of what stands on a roof.

    python3 game/recordings/rows/picture_sizes.py           # writes it
    python3 game/recordings/rows/picture_sizes.py --check   # says whether it is what it would write

It is run again whenever a picture was added, taken away or changed. It bakes the new game's sheets itself first
(`tools/bake-atlases.sh --without-godot`, which needs cargo), so that no earlier bake is read in their place:

1. `pictures` comes from that bake's table, build/bake-without-godot/regions.json: for each picture the size it
   was drawn at and the part of that which is on the sheet.
2. `figures` comes from figure_boxes.json beside this script: the boxes of the figures rendered from a model, which
   the old game works out from the way they walk. `ask.sh` beside it writes that file anew.
3. `roof_outlines` comes from the bake's roof_outlines.json, traced from the pictures' pixels.
"""

from __future__ import annotations

import argparse
import json
import subprocess
import sys
from pathlib import Path
from typing import Any

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
BAKER = ROOT / "tools/bake-atlases.sh"
BAKE = ROOT / "build/bake-without-godot"
SHEETS = BAKE / "regions.json"
OUTLINES = BAKE / "roof_outlines.json"
FIGURES = HERE / "figure_boxes.json"
WRITTEN = ROOT / "game/crates/rows/data/picture_sizes.json"
# How many differences `--check` names before it counts the rest.
TOLD = 20


def picture_sizes(sheets: dict[str, Any], figures: dict[str, Any], outlines: dict[str, Any]) -> str:
    """The data file: one line a picture, a look and an outlined picture, so that a change shows what it changes."""
    pictures = {}
    for name, region in sorted(sheets["regions"].items()):
        _, _, wide, high = region["rect"]
        pictures[name] = [*region["size"], *region.get("at", [0, 0]), wide, high]
    records = {"pictures": pictures, "figures": figures, "roof_outlines": outlines["roof_outlines"]}
    written = [
        f"{json.dumps(record)}: {{\n"
        + ",\n".join(f"{json.dumps(name)}: {json.dumps(entry)}" for name, entry in entries.items())
        + "\n}"
        for record, entries in records.items()
    ]
    return "{" + ",\n".join(written) + "}\n"


def differences(file: dict[str, Any], baked: dict[str, Any]) -> list[str]:
    """Which entries are not the same in the file as in what would be written, each said in a line."""
    told = []
    for record, entries in baked.items():
        written = file.get(record, {})
        told += [f"{record}: {name} is not in the file" for name in entries if name not in written]
        told += [f"{record}: {name} is on no sheet any more" for name in written if name not in entries]
        told += [
            f"{record}: {name} is {written[name]} in the file and {entry} as baked"
            for name, entry in entries.items()
            if name in written and written[name] != entry
        ]
    return told


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--check", action="store_true", help="write nothing, and fail where the file is another")
    asked = parser.parse_args()
    bake = subprocess.run([str(BAKER), "--without-godot", "--force"], capture_output=True, text=True, check=False)
    if bake.returncode != 0:
        sys.stderr.write(bake.stdout + bake.stderr)
        print("picture_sizes.py: the sheets could not be baked", file=sys.stderr)
        return 1
    sheets, figures, outlines = (json.loads(path.read_text()) for path in (SHEETS, FIGURES, OUTLINES))
    text = picture_sizes(sheets, figures, outlines)
    if not asked.check:
        WRITTEN.write_text(text)
        return 0
    if not WRITTEN.exists() or WRITTEN.read_text() != text:
        told = differences(json.loads(WRITTEN.read_text()) if WRITTEN.exists() else {}, json.loads(text))
        for line in told[:TOLD]:
            print(f"picture_sizes.py: {line}", file=sys.stderr)
        if len(told) > TOLD:
            print(f"picture_sizes.py: and {len(told) - TOLD} more", file=sys.stderr)
        print("picture_sizes.py: the file is not what the sheets give; run it without --check", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
