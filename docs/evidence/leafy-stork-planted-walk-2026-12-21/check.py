"""Holds the measured places of the standing foot against the finished clips, for the walks going east.

    uv run python check.py --feet FILE --clips DIR --out foot-check.png

Run from the repository root. It reads the frames back out of the written clips. The picture has a row for each walk going
east and in it every second frame from one touch of a heel on; every cell shows the same piece round that heel's first place on the ground, in blue
at the top, with the end of the sole that `feet.json` says she stands on in yellow. The printed lines are from the clip at the size on screen: the
dark run of the shoe over its sole while the foot is flat, beside where the ball of the foot is said to be.
"""

import argparse
import json
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageSequence

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import planted  # noqa: E402

CELLS, EVERY, BEFORE, WIDE, GAP = 8, 2, 130, 225, 5
DARK = 3 * 75  # the most a shoe's red, green and blue add up to; the shadow on the paving is lighter


def frames_of(path):
    return [frame.convert("RGB").copy() for frame in ImageSequence.Iterator(Image.open(path))]


def standing(row, tick, start, table):
    """The right foot at a tick, if it stands: which end it stands on, and that end's place in the lane."""
    _ground, drawn, picture = row.at(tick)
    foot = table[picture * 32 // row.count].get("R")
    return foot and (foot["on"], start[0] + drawn + foot["at"][0], start[1] + foot["at"][1])


def shoe(frames, row, corner, start, table):
    print(row.words()[0])
    for tick in range(60, 125):
        foot = standing(row, tick, start, table)
        if foot and foot[0] == "ball":
            level = corner[1] + int((foot[2] - 0.8) * 2)
            reach = range(corner[0] + int((foot[1] - 9) * 2), corner[0] + int((foot[1] + 6) * 2))
            dark = [x for x in reach if sum(frames[tick].getpixel((x, level))) < DARK]
            print(f"  tick {tick}: ball {foot[1]:.1f}, shoe {(min(dark) - corner[0]) / 2} to {(max(dark) + 1 - corner[0]) / 2}")


def main():
    parser = argparse.ArgumentParser(prog="check.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--feet", type=Path, required=True, help="what feet.py wrote")
    parser.add_argument("--clips", type=Path, required=True, help="the folder of the clips")
    parser.add_argument("--out", type=Path, required=True, help="the PNG to write")
    options = parser.parse_args()
    feet = json.loads(options.feet.read_text())
    table = feet["views"]["side"]["pictures"]
    rows = [row for row in planted.rows_of(feet) if row.way == "east"]
    how = planted.CLIPS["planted-walk-east"]
    frames = frames_of(options.clips / "planted-walk-east.webp")
    for row, corner, _words in planted.lanes(rows, how["piece"], 2)[0]:
        shoe(frames, row, corner, how["start"], table)
    how = planted.CLIPS["planted-walk-feet-east"]
    frames, scale = frames_of(options.clips / "planted-walk-feet-east.webp"), 2 * how["times"]
    high = how["piece"][1] * scale
    sheet = Image.new("RGB", (CELLS * (WIDE + GAP) - GAP, len(rows) * (high + 20)), "white")
    pen = ImageDraw.Draw(sheet)
    for n, (row, (left, top), _words) in enumerate(planted.lanes(rows, how["piece"], scale)[0]):
        first = next(t for t in range(50, 120) if standing(row, t, how["start"], table) and not standing(row, t - 1, how["start"], table))
        touch = left + standing(row, first, how["start"], table)[1] * scale
        pen.text((2, n * (high + 20) + 3), ", ".join(row.words()), fill="black", font=planted.ImageFont.load_default(13))
        for k in range(CELLS):
            foot = standing(row, first + EVERY * k, how["start"], table)
            shown = frames[first + EVERY * k].copy()
            mark = ImageDraw.Draw(shown)
            mark.line((touch, top, touch, top + 30), fill="cyan", width=2)
            if foot:
                x, y = left + foot[1] * scale, top + foot[2] * scale
                mark.line((x, y, x, y + 20), fill="yellow", width=2)
            at = int(touch - BEFORE)
            sheet.paste(shown.crop((at, top, at + WIDE, top + high)), (k * (WIDE + GAP), n * (high + 20) + 20))
    sheet.save(options.out, optimize=True)


if __name__ == "__main__":
    main()
