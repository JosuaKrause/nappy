#!/usr/bin/env python3
"""Lays what the new game's page fetches beside its program: the sheets of pictures and the table of
what is on them.

    uv run python tools/page-files.py --into game/target/page/game

`tools/game.sh page` runs it. It reads the bake without Godot, which has to have run
(`tools/bake-atlases.sh --without-godot`), and writes

- `sheets/<name>.webp`: each sheet without loss in about two thirds of its bytes, the colors under what
  is wholly clear included, since the card mixes them in at an edge;
- `pictures.txt`: the bake's own table of that name (`tools/bake-without-godot/src/table.rs` says its
  form), then a line `rest` and under it, as one record, what else `picture_sizes.json` has: the boxes
  of the modelled figures and the outlines of what stands on roofs. The sizes themselves are left out,
  since the table has them.

It has `index.html` ask for the table at once, beside the program, since the program asks for it only
when it runs; and for the sheets every street needs (`FIRST_SHEETS` of the root's `page.rs`) and the
noise beside them, so that they come while the program starts and the graphics card is made ready.

A sheet that was packed once is taken from `build/page-sheets/` the next time, by its own checksum.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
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
ASKED_AHEAD = ("pictures.txt",)
# Asked for ahead too, but the program and its table go first.
NOISE = "assets/shaders/harbor_noise.png"
ROOT_PAGE = ROOT / "game" / "crates" / "the-game" / "src" / "page.rs"


def pack(sheet: Path) -> tuple[str, Path]:
    """Packs one sheet, or finds it packed; answers with its name and the file."""
    packed = PACKED / f"{hashlib.sha256(WAY.encode() + sheet.read_bytes()).hexdigest()}.webp"
    if not packed.exists():
        unfinished = packed.with_suffix(f".{os.getpid()}")
        with Image.open(sheet) as picture:
            picture.convert("RGBA").save(unfinished, "WEBP", lossless=True, exact=True, quality=100, method=6)
        unfinished.replace(packed)
    return sheet.stem, packed


def with_the_rest(table: str, sizes: dict[str, Any]) -> str:
    """The bake's table, and under it what else is known of the pictures."""
    rest = {**sizes, "pictures": {}}
    return f"{table}rest\n{json.dumps(rest, separators=(',', ':'))}\n"


def first_sheets() -> list[str]:
    """The names in the root's `FIRST_SHEETS`, the one place that says which they are."""
    found = re.search(r"const FIRST_SHEETS: [^=]*= \[([^\]]*)\];", ROOT_PAGE.read_text())
    names = re.findall(r'"(\w+)"', found.group(1)) if found else []
    if not names:
        raise ValueError(f"{ROOT_PAGE} has no FIRST_SHEETS")
    return names


def ask_ahead(index: Path) -> None:
    """Puts a line for each of the game's own files where `index.html` has its mark for them."""
    line = '<link rel="preload" href="{}" as="fetch" crossorigin>'
    later = line.replace(" crossorigin", ' crossorigin fetchpriority="low"')
    lines = [line.format(name) for name in ASKED_AHEAD]
    lines += [later.format(name) for name in (*(f"sheets/{name}.webp" for name in first_sheets()), NOISE)]
    text = index.read_text()
    if text.count(MARK) != 1:
        raise ValueError(f"{index} has no place for the files that are asked for ahead")
    index.write_text(text.replace(MARK, "\n".join(lines)))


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
    baked = (BAKED / "pictures.txt").read_text()
    (into / "pictures.txt").write_text(with_the_rest(baked, json.loads(SIZES.read_text())))
    ask_ahead(into / "index.html")
    (into / "sheets").mkdir(exist_ok=True)
    PACKED.mkdir(parents=True, exist_ok=True)
    with ProcessPoolExecutor() as workers:
        for name, packed in workers.map(pack, [BAKED / f"{name}.png" for name in regions["pages"]]):
            shutil.copyfile(packed, into / "sheets" / f"{name}.webp")
    return 0


if __name__ == "__main__":
    sys.exit(main())
