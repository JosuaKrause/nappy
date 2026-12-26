#!/usr/bin/env python3
"""Lays the painter's pictures beside the old game's and says how far apart they are.

usage: compare.py OLD NEW SHEET [LISTS]

OLD and NEW are folders with 0.png, 1.png, ... of the lists in LISTS (scenes.json where none is
named); SHEET is the picture to write: for each list the old game's, the painter's, and what
differs, eight times as strong. compare.sh calls it.
"""

from __future__ import annotations

import json
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw

WIDTH, HEIGHT, TITLE = 480, 270, 18
# A difference this small on a channel of 255 is rounding, and no eye sees it.
ROUNDING = 2


def main() -> int:
    if {"--help", "-h"} & set(sys.argv[1:]):
        print(__doc__)
        return 0
    if len(sys.argv) not in (4, 5) or any(word.startswith("-") for word in sys.argv[1:]):
        print(__doc__, file=sys.stderr)
        return 2
    old, new, sheet = map(Path, sys.argv[1:4])
    lists = Path(sys.argv[4]) if len(sys.argv) == 5 else Path(__file__).parent / "scenes.json"
    scenes = json.loads(lists.read_text())
    page = Image.new("RGB", (WIDTH * 3, (HEIGHT + TITLE) * len(scenes)), "white")
    for line, scene in enumerate(scenes):
        pair = [Image.open(folder / f"{line}.png").convert("RGB") for folder in (old, new)]
        apart = ImageChops.difference(*pair)
        largest = ImageChops.lighter(
            ImageChops.lighter(apart.getchannel(0), apart.getchannel(1)), apart.getchannel(2)
        )
        counts = largest.histogram()
        count = sum(counts)
        beyond = sum(counts[ROUNDING + 1 :])
        most = max(value for value, here in enumerate(counts) if here)
        mean = sum(value * here for value, here in enumerate(counts)) / count
        words = f"{line} {scene['name']}: {100 * beyond / count:.3f} % of the px more than {ROUNDING} off, {most} at most, {mean:.4f} in the middle"
        print(words)
        top = line * (HEIGHT + TITLE)
        ImageDraw.Draw(page).text((4, top + 3), words + "   (old game, painter, difference x 8)", fill="black")
        shown = [*pair, apart.point(lambda value: min(255, value * 8))]
        for column, picture in enumerate(shown):
            page.paste(picture.resize((WIDTH, HEIGHT)), (column * WIDTH, top + TITLE))
    page.save(sheet, quality=70)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
