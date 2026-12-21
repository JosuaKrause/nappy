"""Measures, in frames of the running game, how far a walking parent's standing foot moves over the ground.

    uv run --with numpy python drift.py --frames DIR --art DIR --feet FILE --way east --from 30 --to 200 --pictures 32 --out FILE

`--frames` holds the pictures of Godot's movie writer (`frame%08d.png`, 60 a second, 1280 by 720, two screen pixels to a
pixel of the game), of a run in which the parent walks one way from `--from` to `--to`. `--art` is the folder of the
pictures that build draws (`walk_east_0.png` and on) and `--feet` what `feet.py` wrote for the parent.

In every frame it finds which of the walk's pictures is drawn and where, by laying each of them over the screen, and how far
the view has moved over the ground since the frame before, by laying the street over itself. The picture says where in it the
standing foot is, so the three together say where on the ground the foot stands. To half a pixel of the game at best: the
screen's own pixel.
"""

import argparse
import itertools
import json
from pathlib import Path

import numpy as np
from PIL import Image

ZOOM = 2
VIEW = {"east": ("side", (1, 0)), "west": ("side_west", (-1, 0)), "north": ("back", (0, -1)), "south": ("front", (0, 1))}
BELOW = 6  # `PushingFigure.PARENT_BELOW_THE_GROUND`


def screen(folder, n):
    return np.asarray(Image.open(folder / f"frame{n:08d}.png").convert("RGB")).astype(np.float32)


class Shapes:
    """The pictures of one way at the size on screen, and the part of each that nothing is drawn over."""

    def __init__(self, art, way, count):
        self.made = []
        for n in range(count):
            picture = Image.open(art / f"walk_{way}_{n}.png").convert("RGBA")
            large = np.asarray(picture.resize((picture.width * ZOOM, picture.height * ZOOM), Image.Resampling.NEAREST)).astype(np.float32)
            solid = large[..., 3] >= 250
            if way in ("east", "west"):  # the stroller stands over what is ahead of the parent
                ahead = np.arange(solid.shape[1]) - solid.shape[1] / 2
                solid &= (ahead if way == "east" else -ahead)[None, :] < 7 * ZOOM
            self.made.append((large[..., :3], solid))

    def best(self, shown, corner, reach):
        """The picture and its corner on the screen that differ least from what is shown, within `reach` of a corner."""
        found = (np.inf, 0, corner)
        for n, (colors, solid) in enumerate(self.made):
            high, wide = solid.shape
            for dy, dx in itertools.product(range(-reach[1], reach[1] + 1), range(-reach[0], reach[0] + 1)):
                x, y = corner[0] + dx, corner[1] + dy
                cut = shown[y : y + high, x : x + wide]
                if cut.shape != colors.shape:
                    continue
                off = float(np.abs(cut - colors)[solid].mean())
                if off < found[0]:
                    found = (off, n, (x, y))
        return found


def moved(before, now, most):
    """How far the street went over the screen from one frame to another, in screen pixels, to a tenth or so."""
    rows, columns = slice(60, 660), slice(120, 1160)
    axis = 1 if most[0] else 0
    reach = most[0] or most[1]
    mask = np.ones(before.shape[:2], bool)
    mask[220:480, 420:860] = False  # the two of them and what is over them
    offs = []
    for shift in range(-reach, reach + 1):
        there = np.roll(now, -shift, axis=axis)
        apart = np.abs(there - before).mean(axis=2)[rows, columns]
        offs.append(float(apart[mask[rows, columns]].mean()))
    at = int(np.argmin(offs))
    return at - reach


def main():
    parser = argparse.ArgumentParser(prog="drift.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--frames", type=Path, required=True, help="the folder of the movie writer's pictures")
    parser.add_argument("--art", type=Path, required=True, help="the parent's pictures in that build")
    parser.add_argument("--feet", type=Path, required=True, help="what feet.py wrote")
    parser.add_argument("--way", choices=list(VIEW), required=True, help="the way the parent walks")
    parser.add_argument("--from", type=int, required=True, dest="start", help="the first frame")
    parser.add_argument("--to", type=int, required=True, dest="end", help="the last frame")
    parser.add_argument("--pictures", type=int, required=True, help="how many pictures the walk has there")
    parser.add_argument("--out", type=Path, required=True, help="the JSON file to write")
    options = parser.parse_args()
    view, step = VIEW[options.way]
    axis = 0 if step[0] else 1
    table = json.loads(options.feet.read_text())["views"][view]["pictures"]
    shapes = Shapes(options.art, options.way, options.pictures)
    high, wide = shapes.made[0][1].shape
    first = screen(options.frames, options.start)
    # Where she is on the screen at first: the middle, less the look-ahead of the view. Then near where she was.
    off, picture, corner = np.inf, 0, (0, 0)
    for x, y in itertools.product(range(440, 760, 8), range(220, 400, 8)):
        near = shapes.best(first, (x, y), (0, 0))
        if near[0] < off:
            off, picture, corner = near
    off, picture, corner = shapes.best(first, corner, (8, 8))
    print(f"found at {corner}, {off:.1f} of 255 apart")
    key, key_view, gone = first, 0, []
    rows = []
    for n in range(options.start, options.end + 1):
        shown = screen(options.frames, n)
        off, picture, corner = shapes.best(shown, corner, (5, 5))
        # The street against the last key frame, so that nothing adds up over the frames between.
        far = moved(key, shown, (40, 0) if axis == 0 else (0, 40))
        seen = key_view + far
        if abs(far) > 28:
            key, key_view = shown, seen
        ground = (corner[0] + wide / 2 - seen, corner[1] + high - BELOW * ZOOM)[axis] if axis == 0 else corner[1] + high - BELOW * ZOOM - seen
        here = ground / ZOOM
        row = {"frame": n, "picture": picture, "apart": round(off, 1), "at": here * step[axis], "on screen": corner[axis]}
        gone.append(row["at"])
        for name, foot in table[picture * 32 // options.pictures].items():
            row[name] = here * step[axis] + foot["spot"][axis] * step[axis]
        rows.append(row)
    standings = []
    for name in "RL":
        for stands, group in itertools.groupby(rows, key=lambda row, name=name: name in row):
            if stands:
                standings.append([(row["frame"], row[name]) for row in group])
    whole = [s for s in standings if s[0][0] > options.start and s[-1][0] < options.end and len(s) > 5]
    even = np.polyfit(np.arange(len(gone)), gone, 1)
    told = {
        "standings": len(whole),
        "the foot strays over, px": [round(max(p for _n, p in s) - min(p for _n, p in s), 2) for s in whole],
        "the foot moves in one frame, px, at most": round(max(abs(b[1] - a[1]) for s in whole for a, b in itertools.pairwise(s)), 2),
        "the parent is off an even walk, px, at most": round(float(np.abs(np.array(gone) - np.polyval(even, np.arange(len(gone)))).max()), 2),
        "px a second": round(float(even[0]) * 60, 1),
        "pictures shown": len({row["picture"] for row in rows}),
        "worst likeness, of 255": max(row["apart"] for row in rows),
    }
    print(json.dumps(told))
    options.out.write_text(json.dumps(told | {"rows": rows}, indent=None) + "\n")


if __name__ == "__main__":
    main()
