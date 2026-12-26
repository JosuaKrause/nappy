"""Renders the fallen front and the fallen wall for every side of a house, each a picture of its own at the game's size.

Run by Blender, with no window and nothing installed beside it, from the root of the repository:

    blender --background --factory-startup --threads 4 --python-exit-code 1 --python make.py -- --out DIR [--only NAME ...] [--card]

A name is `heap_<front|wall>_<side>_<brick>`, `gap_<front|wall>_<north|west|east>_<brick>`, `gap_front_<west|east>_<brick>_torn`,
`open_<front|wall>_<floors>_<brick>` or `window_<a|b|c>`; `<brick>` is the number of the wall's color in `Palette._WALLS`. `DIR/NAME.png` is the
picture, `DIR/heap_..._shadow.png` a heap's long shadow, and `DIR/things.json` says where on each its own point lies: of a heap the middle
of the street, of a gap the roof's edge in the middle of the gap, of an open front the foot of its middle, of a window the foot of its bay.
"""

import argparse
import importlib.util
import json
import math
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import fall  # noqa: E402, I001  (first: it puts the folders on the path that all of the next are found in)
# isort: split
import bench  # noqa: E402
import broken  # noqa: E402
import house  # noqa: E402
from bench import EDGE, FINE, Picture, Rendered, outlines, rgb, smaller  # noqa: E402
from drawing import INK, shifted  # noqa: E402
from pieces import save, thing_picture  # noqa: E402

FORMER = HERE.parent / "curly-walrus-what-shuts-a-whole-street-2026-12-23" / "render.py"
HALVES = {"front": (58.0, 40.0), "wall": (50.0, 34.0)}  # of a gap in a side wall: along the edge, and into the roof
TAIL = 64.0  # as far as the heap of a house of three floors, whose heap and gap do not meet


def shadow_of(scene, scratch):
    """The heap's long shadow, made as the other things' of a shut street are."""
    spec = importlib.util.spec_from_file_location("former", FORMER)
    former = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(former)
    return former.shadow_picture(scene, scratch)


def cut(scene, west, low, canvas, scratch, samples):
    """A picture with all that is `ground` in the scene left out, the dark line round the rest."""
    renders = Rendered(scene, bench.sky(), west, low, canvas, scratch)
    picture = Picture(renders, samples)
    where = renders.plain("where")
    solid = where[..., 3] > 0.5
    things = np.where(solid, np.rint(where[..., 0]), 0).astype(int)
    far = np.where(solid, where[..., 1], 9000.0)
    lines = outlines(things, far, scene.lines)[(slice(EDGE * FINE, -EDGE * FINE),) * 2]
    fine = picture.fine.copy()
    clear = picture.ground | (fine[..., 3] < 0.5)
    fine[clear] = 0.0
    near = ~clear
    for dy, dx in ((0, FINE), (0, -FINE), (FINE, 0), (-FINE, 0)):  # the line round the picture, and none where two hidden things meet
        near = near | shifted(~clear, dy, dx, False)
    fine[clear & lines & near] = (*(rgb(INK) * 0.75), 1.0)
    return fine


def made(name, out, options):
    """Makes one picture and answers its row of the table."""
    kind, *how = name.split("_")
    scratch = out / "scratch"
    if kind == "window":
        fine = cut(broken.window("abc".index(how[0]) + 3), 0, 0, (64, 64), scratch, options.samples)
        inside = np.zeros(fine.shape[:2], bool)
        inside[11 * FINE : 44 * FINE, 19 * FINE : 45 * FINE] = True
        fine[~inside] = 0.0
        save(smaller(fine), out / f"{name}.png")
        return {"foot": [0, 64]}
    what, part, brick = how[0], how[1], int(how[2])
    fall.paint(brick)
    broken.CURRENT[0] = brick
    house.BRICK, house.BRICK_LIGHT, house.BRICK_DARK = fall.bricks(brick)
    if kind == "heap":
        scene = fall.heap(part, what, brick)
        small, _fine, at, _north = thing_picture(scene, scratch, options.samples)
        save(small, out / f"{name}.png")
        shade, foot = shadow_of(scene, scratch)
        save(shade, out / f"{name}_shadow.png")
        return {"foot": [int(v) for v in at], "shadow": [int(v) for v in foot]}
    lived_in = what == "front"
    if kind == "open":
        scene = broken.Stories()
        floors = int(part)
        broken.south(scene, broken.Open(5 + floors, floors, lived_in))
        west, low, canvas = -100, -6, (200, 6 + 64 * floors + 40)
        save(smaller(cut(scene, west, low, canvas, scratch, options.samples)), out / f"{name}.png")
        return {"foot": [-west, canvas[1] + low]}
    if part == "north":
        bite = house.BITES[f"fallen_{what}_across"]
        scene = fall.heap(part, what, brick)
        small, at = house.broken_picture(scene, bite, house.broken_open(scene, bite), scratch, options.samples)
        save(small, out / f"{name}.png")
        return {"foot": [int(at[0]), int(at[1]) + 104]}
    half, deep = HALVES[what]
    gap = broken.Gap(7 if lived_in else 11, half, deep, lived_in, TAIL if name.endswith("torn") else 0.0)
    scene = fall.scene_of(part)
    broken.side(scene, gap)
    low = math.floor(64 - half - gap.tail - 12)
    canvas = (62, math.ceil(half * 2 + gap.tail + 24))
    west = -4 if part == "west" else -58
    fine = cut(scene, west, low, canvas, scratch, options.samples)
    save(smaller(fine), out / f"{name}.png")
    return {"foot": [-west, canvas[1] + low - 64]}


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(prog="make.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder everything goes to")
    parser.add_argument("--only", nargs="+", required=True, help="the pictures to make, by name")
    parser.add_argument("--samples", type=int, default=16, help="rays of light to a fine pixel")
    parser.add_argument("--card", action="store_true", help="render on the graphics card, through CUDA")
    options = parser.parse_args(argv)
    Rendered.CARD = options.card
    out = options.out.resolve()
    (out / "scratch").mkdir(parents=True, exist_ok=True)
    listed = out / "things.json"
    for name in options.only:
        row = made(name, out, options)
        table = json.loads(listed.read_text()) if listed.exists() else {}
        table[name] = row
        listed.write_text(json.dumps(dict(sorted(table.items())), indent=1) + "\n")
        print("made", name, row, flush=True)


if __name__ == "__main__":
    main()
