"""Renders a sandbox that two or three children play in, and its front plank for the game to draw before them.

    blender --background --factory-startup --threads 4 --python-exit-code 1 --python make_sandbox.py -- --out DIR --card

The scene, the light and the canvas are `render.py`'s of `sandy-penguin-the-parks-things-as-pictures-2026-12-22`, and the wood, the
sand and the corners to sit on those of the small sandbox in `square.py` of `sandy-penguin-the-streets-furniture-2026-12-19`. This one
is 80 by 64 px of ground, two and a half tiles by two. Each child brings a pail and what they dig (their own pictures), so what lies
in the sand besides is a spade and two cakes at the edge, out of their way.

`sandbox.png` is the whole of it. `sandbox_front.png` is the pixels of that picture which are the front plank's, on the same canvas, so
that laid over the whole again it changes nothing and lies over whoever kneels behind it.
"""

import itertools
import json
import random
import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "sandy-penguin-the-parks-things-as-pictures-2026-12-22"))

import numpy as np  # noqa: E402
import render  # noqa: E402

# isort: split
# `render` puts the folders of these two on the path.
import bench  # noqa: E402
import square  # noqa: E402

W, D = 40.0, 50.0  # half its size, in the model's px; the picture shows a depth at 0.64 of that
PLANK, HIGH, LEVEL = 3.4, 7.4, 3.0
CORNER = 11.0


def frame(scene, north=True):
    """The planks and the corners to sit on; the southern ones alone without `north`."""
    for y0, y1 in ((D - PLANK, D), (-D, -D + PLANK)):
        if y0 < 0 or north:
            scene.thing(3.5, 1)
            scene.box((-W, y0, 0), (W, y1, HIGH), square.WOOD, 0.5)
    for x0, x1 in ((-W, -W + PLANK), (W - PLANK, W)):
        if north:
            scene.thing(3.5, 1)
            scene.box((x0, -D + PLANK, 0), (x1, D - PLANK, HIGH), square.WOOD_DARK, 0.5)
    for sx, sy in itertools.product((-1, 1), repeat=2):
        if sy < 0 or north:
            scene.thing(3, 1)
            a, b = sx * (W + 0.6), sy * (D + 0.6)
            ends = ((a, b), (a - sx * CORNER, b), (a, b - sy * CORNER))
            points = [(*end, z) for end in ends for z in (HIGH, HIGH + 1.4)]
            scene.add(points, [(1, 3, 5), (0, 2, 3, 1), (2, 4, 5, 3), (4, 0, 1, 5)], square.WOOD_LIGHT)


def sandbox(scene):
    square.flat(scene)
    chance = random.Random(8)
    scene.thing(0, 1)
    scene.box((-W + 2, -D + 2, 0), (W - 2, D - 2, LEVEL + 0.2), square.SAND)
    scene.thing(0, 0)
    for _ in range(96):
        x, y = chance.uniform(-W + 7, W - 7), chance.uniform(-D + 7, D - 7)
        shade = chance.choice((square.SAND_LIGHT, square.SAND_LIGHT, square.SAND, square.SAND_DARK))
        scene.ball((x, y, LEVEL), (chance.uniform(1.5, 4.5), chance.uniform(1.5, 3.5), 0.9), shade, around=10, down=6)
    frame(scene)
    for x, y in ((-24.0, 32.0), (-16.0, 36.0)):
        scene.thing(2, 1)
        scene.turned((x, y, LEVEL + 0.6), [(3.6, 0.0), (2.8, 4.0), (2.4, 4.4)], square.SAND_DARK, 16)
    scene.thing(2, 1)
    scene.tube([(20, 30, 4.4), (27, 34, 4.9)], 0.6, square.PAINT, 7)
    scene.ball((29, 34.8, 4.4), (2.8, 2.0, 0.6), square.PAINT, around=10, down=6)


def front(out, samples):
    """Cuts the front plank out of the whole picture."""
    whole, plank = render.Scene(), render.Scene()
    sandbox(whole)
    square.flat(plank)
    frame(plank, north=False)
    west, east, low, high = bench.bounds(whole)
    size = (int(west) - 4, int(low) - 4, (int(east) + 4 - int(west) + 4, int(high) + 6 - int(low) + 4))
    picture = render.thing_picture(whole, out, samples, size)
    mask = render.thing_picture(plank, out, samples, size)[0]
    small, at = np.array(picture[0]), picture[2]
    render.save(small, out / "sandbox.png")
    small[mask[..., 3] < 0.5 * mask[..., 3].max()] = 0
    render.save(small, out / "sandbox_front.png")
    listed = out / "things.json"
    table = json.loads(listed.read_text())
    table["sandbox"]["foot"] = [int(v) for v in at]
    listed.write_text(json.dumps(table, indent=1) + "\n")
    print("made sandbox", small.shape, [int(v) for v in at], flush=True)


render.STANDING["sandbox"] = sandbox

if __name__ == "__main__":
    if "--only" not in sys.argv:
        sys.argv += ["--only", "sandbox"]
    render.main()
    front(Path(sys.argv[sys.argv.index("--out") + 1]).resolve(), 24)
