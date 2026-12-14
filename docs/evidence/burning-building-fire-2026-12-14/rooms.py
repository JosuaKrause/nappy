"""Puts the fire of the room into the openings `parts.py` draws, and makes the smoke over a burning entrance.

    uv run --with numpy==2.3.5 python rooms.py --seen DIR --parts DIR --out DIR

Run from the repository root. `--seen` is what `simulate.py` wrote and `--parts` the drawings of `parts.py`, as
`tools/svg-preview.sh --scale 1` writes them. The fire is the one way B's flames are made of, by the same steps as in
`pixels.py`, looked at flattened so that it stays low, several of them side by side where an opening is wide, and cut
off where the opening ends. Each opening is a loop of eight pictures and closes as those flames do.
"""

import argparse
import importlib.util
import json
from pathlib import Path

import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent


def script(name):
    spec = importlib.util.spec_from_file_location(name, HERE / f"{name}.py")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


pixels, parts = script("pixels"), script("parts")
TILE, FINE, FRAMES = pixels.TILE, pixels.FINE, pixels.FRAMES
# The fires of each opening: which of its rooms it is in, the simulation and the first moment, where the middle of its
# foot is in the picture, and how much wider and higher than the simulated one it is drawn.
FIRES = {
    "window": [(0, "small", 40, (14.4, 24.0), (0.95, 0.5)), (0, "small", 94, (18.2, 24.0), (0.8, 0.36))],
    "window_tall": [(0, "small", 40, (14.2, 28.0), (1.02, 0.6)), (0, "small", 94, (18.6, 28.0), (0.86, 0.44))],
    "door": [(0, "big", 70, (13.0, 33.0), (0.9, 0.6)), (0, "small", 60, (19.6, 33.0), (1.0, 0.95))],
    "shop": [
        (0, "big", 96, (14.0, 34.0), (1.2, 0.5)),
        (1, "small", 50, (37.0, 29.0), (1.0, 0.5)),
        (1, "big", 54, (45.5, 29.0), (1.15, 0.38)),
        (1, "small", 100, (55.0, 29.0), (1.05, 0.56)),
    ],
}  # fmt: skip
# How much flame makes each color; a room is darker than the open wall, so it takes a little more.
STEPS = (0.1, 0.36, 0.62)
RED, GLOWING = "#4f1c14", "#7c2a17"
# The smoke over an entrance: the big column, drawn smaller. Its canvas and its foot, which stands on the opening's head.
SMOKE = ((56, 60), (21, 52), 0.5)


def points(size):
    """The middle of every fine point, in the picture's own pixels."""
    y, x = np.mgrid[0 : size[1] * FINE, 0 : size[0] * FINE]
    return (x + 0.5) / FINE, (y + 0.5) / FINE


def burning(name, n, seen):
    """What is seen of the room through an opening, with nothing round it."""
    (wide, high), up, openings = parts.ROOMS[name]
    x, y = points((wide, high))
    y = y - up
    flame, inside = np.zeros(x.shape), np.zeros(x.shape, bool)
    for at, (west, top, east, foot) in enumerate(openings):
        room = (x >= west) & (x < east) & (y >= top) & (y < foot)
        inside |= room
        for which, scene, start, (middle, low), (broad, tall) in FIRES[name]:
            if which != at:
                continue
            fields, box = seen[scene]
            rows, cols = fields["flame"].shape[1:]
            per_tile = cols / (box[1][0] - box[0][0])
            across = (x - middle) / TILE / broad
            above = 0.14 + (low - y) / TILE / tall
            found = pixels.at_points(
                pixels.moment(fields, start, 2, n, "flame"),
                (across - box[0][0]) * per_tile - 0.5,
                rows - (above - box[0][2]) * per_tile - 0.5,
            )
            flame = np.where(room, np.maximum(flame, found), flame)
    color = np.zeros((*x.shape, 3))
    color[:] = pixels.rgb(RED)
    # The room glows round the fire in it, so the glow moves as the flames do.
    color[pixels.blurred(flame, 3 * FINE) > 0.09] = pixels.rgb(GLOWING)
    for least, code in zip(STEPS, (pixels.drawn.RIM, pixels.drawn.MIDDLE, pixels.drawn.SPOT), strict=True):
        color[flame > least] = pixels.rgb(code)
    return pixels.averaged(color, np.where(inside, 1.0, 0.0))


def smoke(n, seen):
    """A thin column for an entrance, fading out on all sides of its canvas."""
    (wide, high), foot, scale = SMOKE
    _kind, start, stride, (west, up), _scale = pixels.LOOPS["smoke"]
    fields, box = seen["smoke"]
    rows, cols = fields["cover"].shape[1:]
    per_tile = cols / (box[1][0] - box[0][0])
    x, y = points((wide, high))
    above = up + (foot[1] - y) / TILE / scale
    across = west + (x - foot[0]) / TILE / scale - pixels.LEAN * np.maximum(0.0, above - up) ** 1.2
    cover, lit = (
        pixels.at_points(
            pixels.moment(fields, start, stride, n, part),
            (across - box[0][0]) * per_tile - 0.5,
            rows - (above - box[0][2]) * per_tile - 0.5,
        )
        for part in ("cover", "light")
    )
    v = ((foot[1] - y) / foot[1]).clip(0, 1)
    color = pixels.tones((0.03 + 0.34 * v + lit.clip(0, 1) * (0.1 + 0.3 * v)).clip(0, 1))
    low = high - 3 - y - 6 * ((x - foot[0]) / 13) ** 2
    ends = np.minimum(np.minimum(x, wide - x) / 9, np.minimum(y / 20, low / 11)).clip(0, 1)
    amount = cover * ends * (1 - 0.3 * v)
    alpha = np.select([amount > t for t in (0.76, 0.6, 0.44, 0.3, 0.16, 0.06)], (0.88, 0.7, 0.52, 0.35, 0.2, 0.09), 0.0)
    return pixels.averaged(color, alpha)


def softened(made):
    """A picture of the big smoke with its foot fading out down the wall, where `pixels.py` ends it in a line."""
    high, foot = made.height, pixels.drawn.LAYOUT["smoke"][1][1]
    share = [0.5 + 0.5 * np.cos(np.pi * np.clip((y - foot + 12) / (high - foot + 8), 0, 1)) for y in range(high)]
    seen = np.array(made, float)
    seen[..., 3] *= np.array(share)[:, None]
    return Image.fromarray(seen.round().astype(np.uint8), "RGBA")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--seen", type=Path, required=True, help="what simulate.py wrote")
    parser.add_argument("--parts", type=Path, required=True, help="the drawings of parts.py at 1x")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    seen = {}
    for scene in ("small", "big", "smoke"):
        box = json.loads((options.seen / f"{scene}.json").read_text())["box"]
        seen[scene] = (dict(np.load(options.seen / f"{scene}.npz")), box)
    for n in range(FRAMES):
        for name in parts.ROOMS:
            made = Image.open(options.parts / f"{name}_back@1x.png").convert("RGBA")
            made.alpha_composite(burning(name, n, seen))
            made.alpha_composite(Image.open(options.parts / f"{name}_front@1x.png").convert("RGBA"))
            made.save(options.out / f"{name}_{n}@1x.png")
        smoke(n, seen).save(options.out / f"door_smoke_{n}@1x.png")
        softened(pixels.picture("smoke", n, *seen["smoke"])).save(options.out / f"smoke_{n}@1x.png")
    print(f"{FRAMES * (len(parts.ROOMS) + 2)} pictures")


if __name__ == "__main__":
    main()
