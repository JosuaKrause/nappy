"""Turns what `simulate.py` saw of the simulated fire into pictures of the game: way B.

    uv run --with numpy==2.3.5 python pixels.py --seen DIR --out DIR

Run from the repository root. Each loop is eight moments of the simulation. A simulated fire never comes back to where
it was, so the loop is closed by blending: each moment is mixed with the one a whole loop earlier, the share growing
from none to all, and the last runs into the first. The mixing is done on the amounts of flame and smoke, before
anything is a color, so a picture holds no ghost of another: it has the edge of one flame.

Then the amounts become the game's few flat colors, three for the flame and a row of grays for the smoke, with the dark
line round the flame. The steps are cut four times finer than a pixel and averaged, which gives the soft edge that the
game's own drawings have. The canvases and their points are `drawn.py`'s, so either way stands in the other's place.
"""

import argparse
import importlib.util
import json
from pathlib import Path

import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
spec = importlib.util.spec_from_file_location("drawn", HERE / "drawn.py")
drawn = importlib.util.module_from_spec(spec)
spec.loader.exec_module(drawn)

TILE, FINE, FRAMES = 32, 4, drawn.FRAMES
# The picture, the simulation, the first moment, the moments between two pictures, where the sill or the ground is in
# the simulation (west to east and up, in tiles), and how much larger it is drawn.
LOOPS = {
    "flame_a": ("big", 60, 2, (0.0, 0.16), 1.0),
    "flame_b": ("big", 100, 2, (0.0, 0.16), 1.0),
    "flame_c": ("small", 80, 2, (0.0, 0.13), 1.0),
    "roof_fire": ("roof", 70, 2, (0.0, 0.03), 1.0),
    "smoke": ("smoke", 132, 4, (0.0, 0.3), 1.25),
}
# How far the column of smoke leans to the east, in tiles for the first tile up.
LEAN = 0.2
# How much flame there is to be seen for each of the three colors.
STEPS = {"big": (0.13, 0.42, 0.75), "small": (0.12, 0.38, 0.63), "roof": (0.13, 0.42, 0.95)}


def rgb(code):
    return np.array([int(code[i : i + 2], 16) for i in (1, 3, 5)], float)


def at_points(picture, x, y):
    """The picture at points between its own, and nothing outside it."""
    high, wide = picture.shape
    left, top = np.floor(x).astype(int), np.floor(y).astype(int)
    fx, fy, made = x - left, y - top, 0.0
    for across, down, share in (
        (left, top, (1 - fx) * (1 - fy)),
        (left + 1, top, fx * (1 - fy)),
        (left, top + 1, (1 - fx) * fy),
        (left + 1, top + 1, fx * fy),
    ):
        inside = (across >= 0) & (across < wide) & (down >= 0) & (down < high)
        made = made + share * np.where(inside, picture[down.clip(0, high - 1), across.clip(0, wide - 1)], 0.0)
    return made


def grown(mask, by):
    """The mask and everything within `by` points of it."""
    made, reach = mask.copy(), range(-by, by + 1)
    for dy in reach:
        for dx in reach:
            if dx * dx + dy * dy <= by * by + 1:
                made |= np.roll(mask, (dy, dx), (0, 1))
    return made


def blurred(picture, reach):
    """Each point the mean of what is round it."""
    for axis in (0, 1):
        padding = [(reach, reach) if a == axis else (0, 0) for a in (0, 1)]
        sums = np.cumsum(np.pad(picture, padding, mode="edge"), axis=axis)
        size = picture.shape[axis]
        picture = (np.take(sums, range(2 * reach, 2 * reach + size), axis) - np.take(sums, range(size), axis)) / (
            2 * reach
        )
    return picture


def averaged(color, alpha):
    """Fine points to pixels, a color counting as much as it covers."""
    high, wide = alpha.shape[0] // FINE, alpha.shape[1] // FINE
    parts = np.dstack([color * alpha[..., None], alpha]).reshape(high, FINE, wide, FINE, 4).mean((1, 3))
    parts[..., :3] /= np.maximum(parts[..., 3:], 1e-6)
    parts[..., 3] *= 255
    parts[parts[..., 3] < 4] = 0
    return Image.fromarray(parts.round().clip(0, 255).astype(np.uint8), "RGBA")


def tones(value):
    """The row of grays, in twelve steps."""
    row = np.array([rgb(drawn.tone(v / 11)) for v in range(12)])
    return row[(value * 12).astype(int).clip(0, 11)]


def moment(seen, start, stride, n, name):
    """One of the loop's eight moments, mixed with the one a loop earlier."""
    share, now = n / FRAMES, start + n * stride
    field = seen[name]
    return field[now].astype(float) * (1 - share) + field[now - FRAMES * stride].astype(float) * share


def picture(name, n, seen, box):
    kind, start, stride, (west, up), scale = LOOPS[name]
    (wide, high), foot = drawn.LAYOUT[name]
    amounts = {}
    rows, cols = seen["cover"].shape[1:]
    per_tile = cols / (box[1][0] - box[0][0])
    y, x = np.mgrid[0 : high * FINE, 0 : wide * FINE]
    across = west + ((x + 0.5) / FINE - foot[0]) / TILE / scale
    above = up + (foot[1] - (y + 0.5) / FINE) / TILE / scale
    if name == "smoke":  # the wind, which blew nobody's smoke apart in the simulation, leans the column here
        across -= LEAN * np.maximum(0.0, above - up) ** 1.2
    for part in ("flame", "cover", "light"):
        field = moment(seen, start, stride, n, part)
        amounts[part] = at_points(
            field, (across - box[0][0]) * per_tile - 0.5, rows - (above - box[0][2]) * per_tile - 0.5
        )
    v = (foot[1] - (y + 0.5) / FINE) / foot[1]
    cover, light = amounts["cover"], amounts["light"].clip(0, 1)
    if name == "smoke":
        # What is lit more than its surroundings is the near side of a lump. Low down that is the grain of the source.
        lumps = light - blurred(light, 11 * FINE)
        color = tones((0.04 + 0.5 * v + light * (0.16 + 0.34 * v) + lumps * 0.75 * (v / 0.4).clip(0, 1)).clip(0, 1))
        turn = np.pi * 2 * n / FRAMES
        # Four steps of smoke, none at the canvas's edges.
        curled = 0.05 * np.sin(x / FINE / 6.1 + turn) + 0.04 * np.sin(x / FINE / 13.0 - turn + 1)
        edge = np.minimum(
            1, np.minimum((0.93 - v + curled) / 0.25, np.minimum((x + 1) / FINE, wide - x / FINE) / 14)
        ).clip(0, 1)
        wavy = 4 * np.sin(x / FINE / 4.3 + turn) + 3 * np.sin(x / FINE / 7.9 - turn) + 2 * np.sin(x / FINE / 2.1)
        ragged = ((v * foot[1] + 13 + wavy) / 8).clip(0, 1)
        amount = cover * edge * ragged * (1 - 0.35 * v)
        alpha = np.select([amount > 0.74, amount > 0.52, amount > 0.32, amount > 0.16], [0.97, 0.78, 0.5, 0.24], 0.0)
        return averaged(color, alpha)
    color = tones((0.02 + 0.3 * light + 0.1 * v).clip(0, 1))
    edge = np.minimum((y + 1) / FINE / 10, np.minimum((x + 1) / FINE, wide - x / FINE) / 6).clip(0, 1)
    amount = cover * edge
    alpha = np.select([amount > 0.62, amount > 0.36, amount > 0.18], [0.92, 0.62, 0.3], 0.0)
    low, middle, spot = STEPS[kind]
    flame = amounts["flame"] * edge
    down = (y + 0.5) / FINE - foot[1]
    if kind == "roof":  # round at its foot, as what lies on the roof is
        down = down + 5.0 * (((x + 0.5) / FINE - foot[0]) / 11.0) ** 2 - 3.0
    flame[down > 0.5] = 0
    burning = flame > low
    line = grown(burning, 3)
    line[down > 1.2] = False
    color[line], alpha[line] = rgb(drawn.INK), 0.95
    for least, code in ((low, drawn.RIM), (middle, drawn.MIDDLE), (spot, drawn.SPOT)):
        color[flame > least] = rgb(code)
    alpha[burning] = 1.0
    return averaged(color, alpha)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--seen", type=Path, required=True, help="what simulate.py wrote")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    for name, (kind, *_rest) in LOOPS.items():
        if not (options.seen / f"{kind}.json").exists():
            continue
        seen = dict(np.load(options.seen / f"{kind}.npz"))
        box = json.loads((options.seen / f"{kind}.json").read_text())["box"]
        for n in range(FRAMES):
            picture(name, n, seen, box).save(options.out / f"{name}_{n}@1x.png")
        print(name, flush=True)


if __name__ == "__main__":
    main()
