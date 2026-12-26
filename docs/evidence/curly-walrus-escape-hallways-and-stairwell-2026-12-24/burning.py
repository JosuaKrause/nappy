"""Makes the fire on the stairs from the burning building's: the flames, the smoke, the sparks, and the soot on the walls.

    uv run python burning.py --seen DIR --rooms DIR --out DIR

`--seen` holds the scenes `big`, `small` and `smoke` of `simulate.py` of `burning-building-fire-2026-12-14`, `--rooms` what
`render.py` wrote. The flames are those that burn in the house's windows, with their colors, their dark line, their steps and
their loop (`pixels.py` of that folder, used from there). Here they stand on the steps, one beside the other and in rows one
behind the other, each at its own moment, and those of a row run into one another.

Everything is on the stairwell's canvas, whose columns and rows `STAIR_CORNER` counts from the plan's. `fire_N` are the
eight pictures of the flames, ten a second, `smoke_N` the sixteen of the smoke, ten a second too, both cut to what they
need. The rails toward the eye that `render.py` wrote as one picture are written as two, `stairwell-burning-rails-upper-*`
and `-lower-*`, since the flames stand between them: before the upper flight's rail and behind the lower one's.
`places.json` says where the corners of all of these are. The room is written again with its soot, `stairwell-burning-*`.
"""

import argparse
import importlib.util
import json
import math
from pathlib import Path

import numpy as np
from PIL import Image

FIRST = Path(__file__).resolve().parent.parent / "burning-building-fire-2026-12-14"
spec = importlib.util.spec_from_file_location("pixels", FIRST / "pixels.py")
pixels = importlib.util.module_from_spec(spec)
spec.loader.exec_module(pixels)
drawn, FINE, TILE, FRAMES = pixels.drawn, pixels.FINE, pixels.TILE, pixels.FRAMES

STAIR_CORNER = (-23, 48)
ROOM = (274, 636)
FOOT, HEAD, MIDDLE = 252.0, 68.0, 192.0  # the lower flight's head and foot in columns, and how far it falls in rows
LANDING = 240.0  # the row of the middle landing's back edge
# The flames, in rows from the back of the flight to the front: how far to the front a row stands, and in it for each flame
# its column, the scene, the first moment, how much larger than the simulated one it is, how much higher, and whether it is
# turned round. Where the fire has only got to, down the flight, they are small; those at the back of the landing are low, so
# that none reaches her where the landing lets her stand.
ROWS = [
    (74.0, [(204, "small", 34, 1.3, 1.0, 0), (221, "big", 44, 1.4, 0.8, 1), (241, "big", 92, 1.6, 0.8, 0), (260, "small", 70, 1.7, 0.9, 1), (276, "small", 104, 1.5, 0.8, 0)]),
    (90.0, [(195, "small", 88, 1.2, 0.9, 1), (212, "big", 70, 1.4, 0.9, 0), (232, "big", 30, 1.7, 0.9, 1), (253, "big", 108, 1.7, 0.8, 0), (272, "big", 58, 1.6, 0.75, 1)]),
    (107.0, [(202, "small", 50, 1.4, 1.0, 0), (222, "big", 100, 1.7, 0.95, 1), (244, "big", 64, 1.9, 0.95, 0), (266, "big", 36, 1.8, 0.95, 0), (279, "small", 90, 1.3, 1.0, 1)]),
    (124.0, [(193, "small", 100, 1.1, 0.9, 0), (211, "small", 62, 1.5, 1.0, 1), (233, "small", 26, 1.7, 1.1, 0), (256, "small", 112, 1.7, 1.1, 1), (274, "small", 46, 1.7, 1.1, 0)]),
]  # fmt: skip
SILL = {"big": 0.16, "small": 0.13}  # how high the foot of the flame is in its scene
SMOKES = 16
BETWEEN_RAILS = 370  # a row of the canvas between the upper flight's rail and the lower one's, where neither has anything


def points(size, corner):
    """The fine points of a canvas of `size` in columns and rows of the plan."""
    y, x = np.mgrid[0 : size[1] * FINE, 0 : size[0] * FINE]
    return (x + 0.5) / FINE - corner[0], (y + 0.5) / FINE - corner[1]


def field(kept, box, now, across, above):
    rows, cols = now.shape
    fine = cols / (box[1][0] - box[0][0])
    return pixels.at_points(now, (across - box[0][0]) * fine - 0.5, rows - (above - box[0][2]) * fine - 0.5)


def falls(x):
    """How far the lower flight's floor lies under the landing's in rows, at a column."""
    return MIDDLE * (1.0 - ((x - HEAD) / (FOOT - HEAD)).clip(0, 1))


def flames(seen, n, rows, x, y):
    """The flames of `rows`, the nearer over the farther ones."""
    color, alpha = np.zeros((*x.shape, 3)), np.zeros(x.shape)
    for deep, row in rows:
        burns = np.zeros(x.shape)  # 1, 2 and 3 where a flame's three colors begin
        for column, scene, start, larger, tall, turned in row:
            kept, box = seen[scene]
            foot = LANDING + deep + falls(np.array(float(column))) + (column * 7) % 9 - 4  # no two stand on one line
            across = (x - column) / TILE / larger * (-1 if turned else 1)
            ragged = 1.3 * np.sin(x / 2.1 + math.tau * n / FRAMES) - 9.0 * ((x - column) / 11.0 / larger) ** 2
            up = foot + ragged - y  # over its foot, which is round
            found = field(kept, box, pixels.moment(kept, start, 2, n, "flame"), across, SILL[scene] + (foot - y) / TILE / larger / tall)
            found = np.where(up > -0.5, found, 0.0) * ((287.0 - x) / 5.0).clip(0, 1)  # the shaft's wall
            burns = np.maximum(burns, np.interp(found, (0.0, *pixels.STEPS[scene], 9.0), (0.0, 1.0, 2.0, 3.0, 9.0)))
        burning = burns > 1.0
        line = pixels.grown(burning, 3)
        color[line], alpha[line] = pixels.rgb(drawn.INK), 0.95
        for least, code in enumerate((drawn.RIM, drawn.MIDDLE, drawn.SPOT), 1):
            color[burns > least] = pixels.rgb(code)
        alpha[burning] = 1.0
    return color, alpha


def sparks(n, x, y, color, alpha):
    """Sparks that fly up from it, thinning out: each goes its whole way in the sixteen pictures of the smoke."""
    chance = np.random.default_rng(5)
    for k in range(26):
        at, high, phase, sway = chance.uniform(196, 280), chance.uniform(46, 150), chance.uniform(0, 1), chance.uniform(2, 7)
        t = (n / SMOKES + phase) % 1.0
        px = at - 14.0 * t + sway * math.sin(6.0 * t + k)
        py = LANDING + 84.0 + falls(np.array(px)) - 26.0 - high * t**0.85
        near = np.maximum(np.abs(x - px), np.abs(y - py)) < (0.75 if k % 3 else 0.5) * (1.0 - 0.35 * t)
        color[near] = pixels.rgb("#ffd98a" if t < 0.4 else "#f08a3c" if t < 0.75 else "#b0482a")
        alpha[near] = 1.0 - 0.6 * t**2


def smoke(seen, n, x, y):
    """The smoke: it leaves the flames, goes up the shaft before the wall, thinner the higher it is, and hangs under the
    ceiling, where it is lost to the left. Its own light is the fire's, low down."""
    kept, box = seen["smoke"]
    turn, share, start = math.tau * n / SMOKES, n / SMOKES, 132
    foot, high = 312.0, 352.0
    v = ((foot - y) / high).clip(0, 1)
    scale = 1.9
    above = 0.3 + (foot - y) / TILE / scale
    across = (x - 224.0 + 44.0 * v**1.4) / TILE / scale
    parts = []
    for name in ("cover", "light"):
        whole = kept[name]
        now = whole[start + 2 * n].astype(float) * (1 - share) + whole[start + 2 * n - 32].astype(float) * share
        parts.append(field(kept, box, now, across, above))
    cover, light = parts
    wavy = 5 * np.sin(x / 13.0 + turn) + 3 * np.sin(x / 6.1 - turn + 1)
    ends = np.minimum(((foot - 6 + wavy - y) / 40).clip(0, 1), np.minimum((x - 32) / 26, (288 - x) / 12).clip(0, 1))
    gone = ((4.3 - above + 0.12 * np.sin(x / 17.0 + turn)) / 1.5).clip(0, 1)  # before the simulated air ends
    amount = cover * ends * gone * (0.52 - 0.28 * v)
    # Under the ceiling it hangs in a bank whose lower edge rolls.
    ceiling = -38.0
    edge = 34.0 + 0.10 * (x - 60.0) + 6 * np.sin(x / 21.0 + turn) + 4 * np.sin(x / 11.0 - turn + 2) + 2 * np.sin(x / 4.7 + 2 * turn)
    bank = (1.0 - (y - ceiling) / np.maximum(edge + 14, 8)).clip(0, 1) ** 0.8
    amount = np.maximum(amount, 0.66 * bank * (y > ceiling) * ((x - 30) / 5).clip(0, 1) * ((290 - x) / 5).clip(0, 1))
    grays = pixels.tones((0.06 + 0.30 * light.clip(0, 1) + 0.10 * v).clip(0, 1))
    warm = ((0.30 - v) / 0.30).clip(0, 1)[..., None]
    color = grays * (1 - 0.5 * warm) + np.array([196.0, 92.0, 44.0]) * 0.5 * warm
    levels = 9
    alpha = np.round(amount.clip(0, 1) * levels) / levels
    return color, np.where(alpha > 0.06, alpha, 0.0)


def soot(x, y):
    """How dark the walls are with soot: a plume over each part of the fire, widest and thinnest at its top."""
    ragged = 5 * np.sin(x / 7.3 + 0.4) + 3 * np.sin(x / 3.1 + 2) + 4 * np.sin(y / 9.0) * np.sin(x / 11.0)
    made = np.zeros(x.shape)
    for middle, foot, high, wide, most in ((228.0, 330.0, 310.0, 52.0, 0.88), (274.0, 262.0, 190.0, 30.0, 0.62)):
        v = ((foot - y + ragged) / high).clip(0, 1)
        half = wide * (1.0 + 1.1 * v)
        beside = np.abs(x - middle + 16.0 * v + 0.5 * ragged * v) / half
        made = np.maximum(made, most * (1 - v) ** 0.8 * (1 - beside**2).clip(0, 1) ** 1.6 * (foot + 8 - y).clip(0, 8) / 8)
    return made


def averaged(color, alpha):
    return pixels.averaged(color, alpha)


def cut(loop):
    boxes = [one.getbbox() for one in loop]
    box = [min(b[0] for b in boxes), min(b[1] for b in boxes), max(b[2] for b in boxes), max(b[3] for b in boxes)]
    return [one.crop(box) for one in loop], box


def parted(rooms, out, places):
    """Writes the rails toward the eye as two pictures, the upper flight's and the lower one's, each cut to what it holds."""
    for flight, rows in (("upper", (0, BETWEEN_RAILS)), ("lower", (BETWEEN_RAILS, ROOM[1]))):
        name, kinds = f"rails-{flight}", ("power-out", "lamps-on", "firelight")
        whole = {}
        for sub in (".", "held"):
            for kind in kinds:
                made = Image.open(rooms / sub / f"stairwell-burning-rails-{kind}.png").convert("RGBA")
                if kind != "firelight" and made.getchannel("A").crop((0, BETWEEN_RAILS, ROOM[0], BETWEEN_RAILS + 1)).getbbox():
                    raise SystemExit(f"burning.py: a rail crosses row {BETWEEN_RAILS}, where the two are cut apart")
                whole[sub, kind] = made.crop((0, rows[0], ROOM[0], rows[1]))
        # One box for all of them: where the rail has no pixel, its light is not drawn either.
        boxes = [one.getbbox() for (_, kind), one in whole.items() if kind != "firelight"]
        box = [min(b[0] for b in boxes), min(b[1] for b in boxes), max(b[2] for b in boxes), max(b[3] for b in boxes)]
        for (sub, kind), one in whole.items():
            one.crop(box).save(out / sub / f"stairwell-burning-{name}-{kind}.png", optimize=True)
        places[name] = {"corner": [box[0], box[1] + rows[0]], "size": [box[2] - box[0], box[3] - box[1]], "pictures": 1}


def main():
    parser = argparse.ArgumentParser(prog="burning.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--seen", type=Path, required=True, help="the simulated fire")
    parser.add_argument("--rooms", type=Path, required=True, help="what render.py wrote")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    seen = {}
    for scene in ("big", "small", "smoke"):
        box = json.loads((options.seen / f"{scene}.json").read_text())["box"]
        seen[scene] = (dict(np.load(options.seen / f"{scene}.npz")), box)
    places = {}
    x, y = points(ROOM, STAIR_CORNER)
    loops = {
        "fire": [averaged(*flames(seen, n, ROWS, x, y)) for n in range(FRAMES)],
        "smoke": [averaged(*smoke(seen, n, x, y)) for n in range(SMOKES)],
        "sparks": [],
    }
    for n in range(SMOKES):
        color, alpha = np.zeros((*x.shape, 3)), np.zeros(x.shape)
        sparks(n, x, y, color, alpha)
        loops["sparks"].append(averaged(color, alpha))
    for name, loop in loops.items():
        kept, box = cut(loop)
        places[name] = {"corner": box[:2], "size": [box[2] - box[0], box[3] - box[1]], "pictures": len(kept)}
        for n, made in enumerate(kept):
            made.save(options.out / f"{name}_{n}.png", optimize=True)
    share = np.array(averaged(np.zeros((*x.shape, 3)), soot(x, y)), float)[..., 3] / 255.0
    walls = np.array(Image.open(options.rooms / "stairwell-burning-walls.png").convert("RGBA"), float)[..., 3] / 255.0
    share *= 0.35 + 0.65 * walls  # a wall takes all of it, and what stands before it a little
    for kind in ("power-out", "lamps-on", "firelight"):
        for folder in (options.rooms, options.rooms / "held"):
            made = np.array(Image.open(folder / f"stairwell-burning-{kind}.png").convert("RGBA"), float)
            made[..., :3] *= (1.0 - share)[..., None]
            where = options.out / ("held" if folder.name == "held" else "")
            where.mkdir(exist_ok=True)
            Image.fromarray(made.round().astype(np.uint8), "RGBA").save(where / f"stairwell-burning-{kind}.png", optimize=True)
    parted(options.rooms, options.out, places)
    (options.out / "places.json").write_text(json.dumps(places, indent=1) + "\n", encoding="utf-8")
    print(json.dumps(places))


if __name__ == "__main__":
    main()
