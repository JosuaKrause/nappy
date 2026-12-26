"""Measures, in pictures of the running game, how far a pedestrian's standing foot moves over the ground.

    uv run --with numpy python drift.py --frames DIR --art DIR --feet FILE --pictures 32 --view side --near 170,560 --out FILE

`--frames` holds what `street_frames.gd` kept of a street whose view stands still (1280 by 720, two screen pixels to a pixel of
the game), `--art` the pictures that build draws (`art/illustrated/crowd-walkers`), with `--pictures` to a walk, and `--feet`
what `render.py` wrote. `--near` is where on the screen the middle of the pedestrian's ground is in the first picture, within
12 pixels. In every picture it lays the legs of each picture of both walks over the screen and keeps the one that differs
least, near where the last one was; the model says where in it the standing foot is. To half a pixel of the game at best: the
screen's own pixel.
"""

import argparse
import itertools
import json
from pathlib import Path

import numpy as np
from PIL import Image

ZOOM = 2
ANCHOR = (13, 35)
WALKS = ("by_hand", "library")
WAY = {"side": (1, 0), "front": (0, 1), "back": (0, -1), "front_diagonal": (0.7071, 0.7071), "back_diagonal": (0.7071, -0.7071)}
# The rows of a picture from here down are the legs and the shoes, whose colors no coat tints.
LEGS = 22


def screen(folder, n):
    return np.asarray(Image.open(folder / f"frame{n:08d}.png").convert("RGB")).astype(np.float32)


def shapes(art, view, walk, count, mirrored):
    made = []
    for n in range(count):
        picture = Image.open(art / f"walker_{view}_trim_{walk}_{n}.png").convert("RGBA")
        if mirrored:
            picture = picture.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        large = np.asarray(picture.resize((picture.width * ZOOM, picture.height * ZOOM), Image.Resampling.NEAREST)).astype(np.float32)
        large = large[LEGS * ZOOM :]
        made.append((large[..., :3], large[..., 3] >= 250))
    return made


def best(made, shown, corner, reach):
    """The picture and its corner on the screen that differ least from what is shown, within `reach` of a corner."""
    found = (np.inf, 0, corner)
    for n, (colors, solid) in enumerate(made):
        high, wide = solid.shape
        for dy, dx in itertools.product(range(-reach, reach + 1), range(-reach, reach + 1)):
            x, y = corner[0] + dx, corner[1] + dy
            cut = shown[y : y + high, x : x + wide] if x >= 0 and y >= 0 else np.empty(0)
            if cut.shape != colors.shape:
                continue
            off = float(np.abs(cut - colors)[solid].mean())
            if off < found[0]:
                found = (off, n, (x, y))
    return found


def main():
    parser = argparse.ArgumentParser(prog="drift.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--frames", type=Path, required=True, help="the folder street_frames.gd wrote")
    parser.add_argument("--art", type=Path, required=True, help="the pedestrian's pictures in that build")
    parser.add_argument("--feet", type=Path, required=True, help="the feet.json render.py wrote")
    parser.add_argument("--pictures", type=int, required=True, help="how many pictures a walk has there")
    parser.add_argument("--view", choices=list(WAY), required=True, help="the view the pedestrian is drawn in")
    parser.add_argument("--west", action="store_true", help="the view is mirrored")
    parser.add_argument("--near", required=True, help="x,y on the screen in the picture it begins with")
    parser.add_argument("--from", type=int, default=0, dest="start", help="the picture to begin with (0)")
    parser.add_argument("--to", type=int, help="the last picture, before somebody walks in front (the last there is)")
    parser.add_argument("--out", type=Path, required=True, help="the JSON file to write")
    options = parser.parse_args()
    count = options.to + 1 if options.to else len(list(options.frames.glob("frame*.png")))
    first = screen(options.frames, options.start)
    near = [int(v) for v in options.near.split(",")]
    corner = (near[0] - ANCHOR[0] * ZOOM, near[1] - (ANCHOR[1] - LEGS) * ZOOM)
    tried = []
    for walk in WALKS:
        made = shapes(options.art, options.view, walk, options.pictures, options.west)
        tried.append((*best(made, first, corner, 12), walk, made))
    off, picture, corner, walk, made = min(tried, key=lambda row: row[0])
    feet = json.loads(options.feet.read_text())["walks"][walk][options.view]["pictures"]
    side = -1 if options.west else 1
    way = (WAY[options.view][0] * side, WAY[options.view][1])
    rows = []
    for n in range(options.start, count):
        off, picture, corner = best(made, screen(options.frames, n), corner, 5)
        at = [corner[0] / ZOOM + ANCHOR[0], corner[1] / ZOOM + ANCHOR[1] - LEGS]
        row = {"frame": n, "picture": picture, "apart": round(off, 1), "at": at}
        for name, foot in feet[picture * 32 // options.pictures].items():
            row[name] = (at[0] + foot["spot"][0] * side) * way[0] + (at[1] + foot["spot"][1]) * way[1]
        rows.append(row)
    standings = []
    for name in "RL":
        for stands, group in itertools.groupby(rows, key=lambda row, name=name: name in row):
            if stands:
                standings.append([(row["frame"], row[name]) for row in group])
    whole = [s for s in standings if s[0][0] > options.start and s[-1][0] < count - 1 and len(s) > 3]
    if not whole:
        raise SystemExit(f"no whole standing of a foot in these pictures ({walk}, {rows[0]['apart']} to {rows[-1]['apart']} apart)")
    went = np.hypot(rows[-1]["at"][0] - rows[0]["at"][0], rows[-1]["at"][1] - rows[0]["at"][1])
    told = {
        "walk": walk,
        "went, px": round(float(went), 1),
        "the foot strays over, px": [round(max(p for _n, p in s) - min(p for _n, p in s), 2) for s in whole],
        "the foot moves in one frame, px, at most": round(max(abs(b[1] - a[1]) for s in whole for a, b in itertools.pairwise(s)), 2),
        "pictures shown": len({row["picture"] for row in rows}),
        "worst likeness, of 255": max(row["apart"] for row in rows),
    }
    print(json.dumps(told))
    options.out.write_text(json.dumps(told | {"rows": rows}) + "\n")


if __name__ == "__main__":
    main()
