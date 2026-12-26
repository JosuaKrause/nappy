#!/usr/bin/env python3
"""Lays what the new game's page fetches beside its program: the sheets of pictures and the table of
what is on them.

    uv run python tools/page-files.py --into game/target/page/game

`tools/game.sh page` runs it. It reads the bake without Godot, which has to have run
(`tools/bake-atlases.sh --without-godot`), and writes

- `sheets/<name>.webp`: each sheet without loss in about two thirds of its bytes, the colors under what
  is wholly clear included, since the card mixes them in at an edge;
- `pictures.txt`, the table: a line `sheet <name>` for each sheet in the order of their numbers, then
  one for each picture in the order of the names, `<name> <sheet's number> <x> <y> <wide> <high>`.
  Where the picture was drawn larger than what of it is on the sheet, four numbers more say where that
  lies on it and how large it was. Last a line `rest` and under it, as one record, what else
  `picture_sizes.json` has: the boxes of the modelled figures, and the outlines of what stands on
  roofs where the bake made them. It says all that `regions.json` and `picture_sizes.json` say, and is
  read in a tenth of the time.

It has `index.html` ask for the table and the recorded city at once, beside the program, since the
program asks for them only when it runs.

A sheet that was packed once is taken from `build/page-sheets/` the next time, by its own checksum.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import shutil
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
from typing import Any

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
BAKED = ROOT / "build" / "bake-without-godot"
PACKED = ROOT / "build" / "page-sheets"
SIZES = ROOT / "game" / "crates" / "rows" / "data" / "picture_sizes.json"
# What of the packing changes a packed file, so that another way of packing finds none of the old ones.
WAY = "lossless-exact-q100-m6"

# Where index.html (game/crates/shell/page/) has the files that are asked for ahead, and what the root's `FILES` are.
MARK = "<!-- the game's own files -->"
ASKED_AHEAD = ("pictures.txt", "city-4242.json")


def pack(sheet: Path) -> tuple[str, Path]:
    """Packs one sheet, or finds it packed; answers with its name and the file."""
    packed = PACKED / f"{hashlib.sha256(WAY.encode() + sheet.read_bytes()).hexdigest()}.webp"
    if not packed.exists():
        unfinished = packed.with_suffix(f".{os.getpid()}")
        with Image.open(sheet) as picture:
            picture.convert("RGBA").save(unfinished, "WEBP", lossless=True, exact=True, quality=100, method=6)
        unfinished.replace(packed)
    return sheet.stem, packed


def table(regions: dict[str, Any], sizes: dict[str, Any]) -> str:
    """The table's text, from the bake's own two files."""
    sheets = list(regions["pages"])
    numbers = {name: number for number, name in enumerate(sheets)}
    lines = [f"sheet {name}" for name in sheets]
    for name, picture in sorted(regions["regions"].items(), key=lambda one: one[0].encode()):
        words = [name, numbers[picture["group"]], *picture["rect"]]
        at, size = picture.get("at", [0, 0]), picture["size"]
        if at != [0, 0] or size != picture["rect"][2:]:
            words += [*at, *size]
        if " " in name or not all(isinstance(word, int) for word in words[1:]):
            raise ValueError(f"the picture {name} does not fit on a line")
        lines.append(" ".join(map(str, words)))
    rest = {name: record for name, record in sizes.items() if name != "pictures"}
    lines += ["rest", json.dumps({"pictures": {}, **rest}, separators=(",", ":"))]
    return "\n".join(lines) + "\n"


def ask_ahead(index: Path) -> None:
    """Puts a line for each of the game's own files where `index.html` has its mark for them."""
    line = '<link rel="preload" href="{}" as="fetch" crossorigin>'
    text = index.read_text()
    if text.count(MARK) != 1:
        raise ValueError(f"{index} has no place for the files that are asked for ahead")
    index.write_text(text.replace(MARK, "\n".join(line.format(name) for name in ASKED_AHEAD)))


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument(
        "--into", type=Path, required=True, metavar="FOLDER", help="the page's own folder, which is there"
    )
    into = parser.parse_args().into
    if not into.is_dir():
        parser.error(f"no folder {into}")
    if not (BAKED / "regions.json").is_file():
        print("page-files.py: the sheets are not baked: tools/bake-atlases.sh --without-godot", file=sys.stderr)
        return 1
    regions = json.loads((BAKED / "regions.json").read_text())
    (into / "pictures.txt").write_text(table(regions, json.loads(SIZES.read_text())))
    ask_ahead(into / "index.html")
    (into / "sheets").mkdir(exist_ok=True)
    PACKED.mkdir(parents=True, exist_ok=True)
    with ProcessPoolExecutor() as workers:
        for name, packed in workers.map(pack, [BAKED / f"{name}.png" for name in regions["pages"]]):
            shutil.copyfile(packed, into / "sheets" / f"{name}.webp")
    return 0


if __name__ == "__main__":
    sys.exit(main())
