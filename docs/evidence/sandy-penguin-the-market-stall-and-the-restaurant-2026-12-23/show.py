"""Puts together what is looked at: whole pictures of the round everybody goes through, the sheets and the clip.

    uv run --with pillow --with numpy python show.py rounds --pictures DIR         # <name>_whole_<n>.png, one every 50 ms
    uv run --with pillow --with numpy python show.py sheets --shots SHOTS --out OUT
    uv run --with pillow --with numpy python show.py clip --shots SHOTS --out OUT

`sheets` and `clip` cut the captures of `in_the_street.gd` and lay them side by side in the game's own pixels; only what
is named close is enlarged, in hard pixels.
"""

import argparse
import json
from pathlib import Path

import numpy as np
from PIL import Image

STEP, SHOWN = 100, 50  # milliseconds between two steps of a person, and between two pictures
GAP = 8
AGAIN = {"stall": "-2", "tables": "-2"}  # a sheet that was shown is not written over: its next one has a number
PLACES = ("upper", "lower", "left", "right")
# Where on a capture the thing is cut out: its left and top corner, for each way the street runs.
CUT = {"across": (500, 100, 570, 420), "up": (470, 10, 340, 420)}
CLOSE = {"stall": {"upper": (718, 178, 132, 258), "lower": (718, 178, 132, 258),
                   "left": (552, 30, 176, 258), "right": (552, 30, 176, 258)},
         "tables": {"upper": (708, 160, 344, 285), "right": (552, 5, 176, 285)}}  # fmt: skip


def rounds(folder):
    for notes in sorted(folder.glob("*.json")):
        said = json.loads(notes.read_text(encoding="utf-8"))
        if not said["people"]:
            continue
        name = notes.stem
        rest = np.asarray(Image.open(folder / f"{name}.png").convert("RGBA"))
        steps = round(said["loop"] * 1000 / STEP)
        for n in range(steps):
            made = rest.copy()
            for number, one in said["people"].items():
                left, top, right, bottom = one["box"]
                step = np.asarray(Image.open(folder / f"{name}_{number}_{one['order'][n]:02d}.png").convert("RGBA"))
                was, into = rest[top:bottom, left:right], made[top:bottom, left:right]
                moved = (np.abs(step.astype(int) - was) > 1).any(axis=2)
                into[moved] = step[moved]
            for k in range(STEP // SHOWN):
                Image.fromarray(made).save(folder / f"{name}_whole_{n * STEP // SHOWN + k:03d}.png")
        print(name, steps * STEP // SHOWN, "pictures")


def cut(path, box):
    left, top, wide, high = box
    return Image.open(path).convert("RGB").crop((left, top, left + wide, top + high))


def rows(pictures):
    wide = max(sum(p.width for p in row) + GAP * (len(row) - 1) for row in pictures)
    high = sum(row[0].height for row in pictures) + GAP * (len(pictures) - 1)
    sheet, y = Image.new("RGB", (wide, high), "white"), 0
    for row in pictures:
        x = 0
        for one in row:
            sheet.paste(one, (x, y))
            x += one.width + GAP
        y += row[0].height + GAP
    return sheet


def way(place):
    return "across" if place in ("upper", "lower") else "up"


def sheets(shots, out):
    for thing, close in CLOSE.items():
        both = [[cut(shots / f"{thing}-{p}-{kind}.png", CUT[way(p)]) for p in PLACES] for kind in ("today", "new")]
        rows(both).save(out / f"{thing}-on-the-sidewalks{AGAIN[thing]}.png", optimize=True)
        near = [cut(shots / f"{thing}-{p}-new.png", box) for p, box in close.items()]
        high = max(one.height for one in near)
        near = [one.resize((one.width * 3, one.height * 3), Image.Resampling.NEAREST) for one in near]
        sheet = Image.new("RGB", (sum(one.width for one in near) + GAP * (len(near) - 1), high * 3), "white")
        x = 0
        for one in near:
            sheet.paste(one, (x, 0))
            x += one.width + GAP
        sheet.save(out / f"{thing}-close{AGAIN[thing]}.png", optimize=True)


def clip(shots, out):
    """Each place's round, at the game's own size with her before it and twice as large."""
    for thing, name, near in (("tables", "tables_upper", (706, 180, 348, 262)), ("stall", "stall_west", (700, 180, 160, 256))):
        more = "-2" if thing == "stall" else ""
        taken = sorted(shots.glob(f"{name}-upper-clip-*.png"))
        if not taken:
            continue
        wide = [cut(one, (560, 130, 520, 330)) for one in taken]
        close = [cut(one, near) for one in taken]
        close = [one.resize((one.width * 2, one.height * 2), Image.Resampling.NEAREST) for one in close]
        for said, pictures in ((f"{thing}-moving{more}", wide), (f"{thing}-moving-close{more}", close)):
            pictures[0].save(out / f"{said}.webp", save_all=True, append_images=pictures[1:], duration=SHOWN, loop=0,
                             quality=88, method=6)  # fmt: skip


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("what", choices=("rounds", "sheets", "clip"))
    parser.add_argument("--pictures", type=Path, help="the folder places.py wrote")
    parser.add_argument("--shots", type=Path, help="the captures")
    parser.add_argument("--out", type=Path, help="where the sheets go")
    options = parser.parse_args()
    if options.what == "rounds":
        rounds(options.pictures)
    else:
        {"sheets": sheets, "clip": clip}[options.what](options.shots, options.out)


if __name__ == "__main__":
    main()
