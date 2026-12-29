#!/usr/bin/env python3
"""Lays what the new game's page fetches beside its program: the sheets of pictures and the table of
what is on them.

    uv run python tools/page-files.py --into game/target/page/game

`tools/game.sh page` runs it. It reads the bake without Godot, which has to have run
(`tools/bake-atlases.sh --without-godot`), and writes

- `sheets/<name>.webp`: each sheet without loss in about two thirds of its bytes, the colors under what
  is wholly clear included, since the card mixes them in at an edge;
- `sheets/letters.webp`: the sheet of letters, which is on no list of the bake's, and beside it the
  license of its font, which goes wherever the letters go;
- `pictures.txt`: the bake's own table of that name (`tools/bake-without-godot/src/table.rs` says its
  form), then a line `rest` and under it, as one record, what else `picture_sizes.json` has: the boxes
  of the modelled figures and the outlines of what stands on roofs. The sizes themselves are left out,
  since the table has them.

It puts the icon (`icon.png`) beside them, and into `index.html` the visit counter's script where the page
may count: built as the release (`NAPPY_CHANNEL=release`, the variable the program was built with) and
once the new game has taken the old one's place (`base::THE_NEW_GAME_HAS_TAKEN_OVER`, read from its
source). Every other page, the release candidate's among them, has no counter and sends nothing.

It has `index.html` ask for the table at once, beside the program, since the program asks for it only
when it runs. Then every file but `index.html` gets a name that carries what is in it, the program's
too, and `index.html` is told which: a browser never lays a file of one version beside those of another
(`game/crates/shell/src/names.rs`), and what a new version did not change is not fetched again.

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
HANDS = ROOT / "assets" / "cordon_hands.json"
# The sheet of letters and the table of it that the program carries (`game/crates/text-and-menus`).
LETTERS = "letters"
CARRIED = ROOT / "game" / "crates" / "text-and-menus" / "src" / "letter_sheet" / "letters.txt"
LICENSE = ROOT / "game" / "fonts" / "open-sans" / "OFL.txt"
ICON = ROOT / "icon.png"
# Where the program says whether the new game has taken the old one's place.
SWITCH = ROOT / "game" / "crates" / "base" / "src" / "build_info.rs"
# What of the packing changes a packed file, so that another way of packing finds none of the old ones.
WAY = "lossless-exact-q100-m6"

# Where index.html (game/crates/shell/page/) has the files that are asked for ahead, and what the root's `FILES` are.
MARK = "<!-- the game's own files -->"
ASKED_AHEAD = ("pictures.txt",)
# Where it has the counter's script, and that script: the old game's page's own (export_presets.cfg,
# html/head_include). GoatCounter's count.js counts the visit under the page's host and path and takes the game's
# events; under ?debug=1 none of it is loaded, and count.js itself counts nothing on this machine.
COUNTED = "<!-- the visit counter -->"
COUNTER = (
    "<script>if (!/[?&]debug=1(&|$)/.test(location.search)) { window.goatcounter = {path: function () "
    "{ return location.host + location.pathname }}; var counter = document.createElement('script'); "
    "counter.async = true; counter.dataset.goatcounter = 'https://nappy.goatcounter.com/count'; "
    "counter.src = 'https://gc.zgo.at/count.js'; document.head.appendChild(counter) }</script>"
)
# Where it has the names the files lie under.
NAMES = '<script type="application/json" id="names">{}</script>'


def pack(sheet: Path) -> tuple[str, Path]:
    """Packs one sheet, or finds it packed; answers with its name and the file."""
    packed = PACKED / f"{hashlib.sha256(WAY.encode() + sheet.read_bytes()).hexdigest()}.webp"
    if not packed.exists():
        unfinished = packed.with_suffix(f".{os.getpid()}")
        with Image.open(sheet) as picture:
            picture.convert("RGBA").save(unfinished, "WEBP", lossless=True, exact=True, quality=100, method=6)
        unfinished.replace(packed)
    return sheet.stem, packed


def with_the_rest(table: str, sizes: dict[str, Any], hands: dict[str, Any]) -> str:
    """The bake's table, and under it what else is known of the pictures, the cordon's officers' hands with it."""
    rest = {**sizes, "pictures": {}, "cordon_hands": hands}
    return f"{table}rest\n{json.dumps(rest, separators=(',', ':'))}\n"


def ask_ahead(index: Path) -> None:
    """Puts a line for each of the game's own files where `index.html` has its mark for them."""
    line = '<link rel="preload" href="{}" as="fetch" crossorigin>'
    text = index.read_text()
    if text.count(MARK) != 1:
        raise ValueError(f"{index} has no place for the files that are asked for ahead")
    index.write_text(text.replace(MARK, "\n".join(line.format(name) for name in ASKED_AHEAD)))


def has_taken_over(source: str) -> bool:
    """Whether the program's source says that the new game has taken the old one's place."""
    said = re.findall(r"^pub const THE_NEW_GAME_HAS_TAKEN_OVER: bool = (true|false);$", source, re.MULTILINE)
    if len(said) != 1:
        raise ValueError(f"{SWITCH} does not say once whether the new game has taken over")
    return bool(said[0] == "true")


def count_the_visits(index: Path, channel: str | None, taken_over: bool) -> None:
    """Puts the counter's script into the release's page from the switch on, and takes its mark from every other."""
    text = index.read_text()
    if text.count(COUNTED) != 1:
        raise ValueError(f"{index} has no place for the visit counter")
    index.write_text(text.replace(COUNTED, COUNTER if taken_over and channel == "release" else ""))


def name_by_content(into: Path) -> dict[str, str]:
    """Renames every file but `index.html` after what is in it; answers with the new name under each old one."""
    names = {}
    for path in sorted(into.rglob("*")):
        plain = path.relative_to(into).as_posix()
        if path.is_file() and plain != "index.html":
            named = path.with_suffix(f".{hashlib.sha256(path.read_bytes()).hexdigest()[:16]}{path.suffix}")
            path.rename(named)
            names[plain] = named.relative_to(into).as_posix()
    return names


def tell_the_names(index: Path, names: dict[str, str]) -> None:
    """Has `index.html` ask for each file under its new name, and tells the program the names."""
    text = index.read_text()
    if text.count(NAMES) != 1:
        raise ValueError(f"{index} has no place for the names of the files")
    # The page itself is in it too: a version that changed nothing else is one all the same.
    told = {"index.html": hashlib.sha256(text.encode()).hexdigest()[:16], **names}
    for plain, named in names.items():
        text = text.replace(f'href="{plain}"', f'href="{named}"')
    index.write_text(text.replace(NAMES, NAMES.replace("{}", json.dumps(told, separators=(",", ":")))))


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
    if (BAKED / f"{LETTERS}.txt").read_text() != CARRIED.read_text():
        print(
            f"page-files.py: the sheet of letters is not the one {CARRIED.relative_to(ROOT)} tells of", file=sys.stderr
        )
        return 1
    shutil.copyfile(LICENSE, into / "letters-license.txt")
    shutil.copyfile(ICON, into / "icon.png")
    count_the_visits(into / "index.html", os.environ.get("NAPPY_CHANNEL"), has_taken_over(SWITCH.read_text()))
    regions = json.loads((BAKED / "regions.json").read_text())
    baked = (BAKED / "pictures.txt").read_text()
    (into / "pictures.txt").write_text(
        with_the_rest(baked, json.loads(SIZES.read_text()), json.loads(HANDS.read_text()))
    )
    ask_ahead(into / "index.html")
    (into / "sheets").mkdir(exist_ok=True)
    PACKED.mkdir(parents=True, exist_ok=True)
    with ProcessPoolExecutor() as workers:
        for name, packed in workers.map(pack, [BAKED / f"{name}.png" for name in [*regions["pages"], LETTERS]]):
            shutil.copyfile(packed, into / "sheets" / f"{name}.webp")
    tell_the_names(into / "index.html", name_by_content(into))
    return 0


if __name__ == "__main__":
    sys.exit(main())
