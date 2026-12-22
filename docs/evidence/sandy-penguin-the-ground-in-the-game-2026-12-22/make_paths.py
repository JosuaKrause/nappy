"""Renders what a park's paths need beside their straight lengths: the round place in three sizes, and the bends.

    blender --background --factory-startup --threads 8 --python-exit-code 1 \
        --python docs/evidence/sandy-penguin-the-ground-in-the-game-2026-12-22/make_paths.py -- --out DIR --card

The gravel and its rim are those of `docs/evidence/sandy-penguin-the-ground-2026-12-19/`, its `pieces.py`; the largest place has
the shape of its `clearing`. A place is rendered twice with the same gravel, closed all round (`round_SIZE`) and with a path
leaving on each side (`round_SIZE_open`), and `family.py` cuts the openings from the second, so that the game opens a place
only where a path is. `path_bend_ne` joins a path from the north to one from the east. `--card` renders on the graphics card, as
the pictures kept in `paths/` were.
"""

import math
import random
import sys
from pathlib import Path

sys.dont_write_bytecode = True
MODEL = str(Path(__file__).resolve().parent.parent / "sandy-penguin-the-ground-2026-12-19")
sys.path.insert(0, MODEL)

import ground  # noqa: E402

sys.path.insert(0, MODEL)  # `ground` puts folders with a `make.py` of their own before it

import make  # noqa: E402
import pieces  # noqa: E402

HALF = 20.0  # half a path
TIGHT = 4.0  # how far the inner side of a bend is from the point it turns round
# How wide and how high half of each place is, and its picture, in px.
SIZES = {"large": (84.0, 60.0, 192), "middle": (64.0, 46.0, 160), "small": (46.0, 32.0, 128)}
BEND = 96
STEPS = 24


def outline(wide, high, long, grow, opened):
    """The rim of a place in a picture `long` px a side, `grow` px wider, with a path leaving on each side where `opened`."""
    wide, high, lane, middle = wide + grow, high + grow * 0.7, HALF + grow, long / 2
    first, last = (math.asin(lane / high), math.acos(lane / wide)) if opened else (0.0, math.pi / 2)
    ring = []
    for sx, sr, back in ((1, 1, False), (-1, 1, True), (-1, -1, False), (1, -1, True)):
        arc = [first + (last - first) * k / STEPS for k in range(STEPS + 1)]
        part = [(wide * math.cos(a), high * math.sin(a)) for a in arc]
        if opened:
            part = [(long, lane), *part, (lane, long)]
        ring += [(middle + sx * x, middle + sr * r) for x, r in (reversed(part) if back else part)]
    return ring


def place(size, opened):
    wide, high, long = SIZES[size]

    def build():
        scene, chance = ground.Ground(), random.Random(44)
        pieces.clear(scene, long, long)
        middle, spots = long / 2, []
        for _ in range(int(3400 * (long / 192) ** 2)):
            x, r = chance.uniform(0, long), chance.uniform(0, long)
            on_a_path = opened and min(abs(x - middle), abs(r - middle)) < HALF - 2.5
            if math.hypot((x - middle) / (wide - 3), (r - middle) / (high - 2)) < 1 or on_a_path:
                spots.append((x, r))
        rims = [outline(wide, high, long, grow, opened) for grow in (-2.0, 0.0)]
        pieces.gravel(scene, chance, [tuple(rims)], spots)
        return scene

    return build


def bend(to):
    """A path that comes from the first side of `to`, n or s, and leaves by its second, e or w. The model's rows count up."""
    down, right = (-1 if to[0] == "s" else 1), (1 if to[1] == "e" else -1)
    middle, turn = BEND / 2, HALF + TIGHT

    def ring(grow):
        """The path's outline: out along its outer side and back along its inner one."""
        arcs = []
        for radius in (turn + HALF + grow, TIGHT - grow):
            arcs.append([(turn - radius * math.cos(a), turn - radius * math.sin(a))
                         for a in (math.pi / 2 * k / STEPS for k in range(STEPS + 1))])  # fmt: skip
        outer, inner = arcs
        whole = [(-HALF - grow, BEND), *outer, (BEND, -HALF - grow), (BEND, HALF + grow), *reversed(inner), (HALF + grow, BEND)]
        whole = [(middle + right * x, middle + down * r) for x, r in whole]
        return whole if right * down > 0 else whole[::-1]

    def build():
        scene, chance = ground.Ground(), random.Random(f"bend {to}")
        pieces.clear(scene, BEND, BEND)
        spots = []
        for _ in range(1400):
            x, r = chance.uniform(-HALF, middle), chance.uniform(-HALF, middle)
            far = math.hypot(x - turn, r - turn)
            on = TIGHT + 2.5 < far < turn + HALF - 2.5 if max(x, r) < turn else min(x, r) < HALF - 2.5
            if on and min(x, r) > -HALF + 2.5:
                spots.append((middle + right * x, middle + down * r))
        pieces.gravel(scene, chance, [(ring(-2.0), ring(0.0))], spots)
        return scene

    return build


MADE = {f"round_{size}{'_open' if opened else ''}": (place(size, opened), (SIZES[size][2],) * 2)
        for size in SIZES for opened in (False, True)}  # fmt: skip
MADE |= {f"path_bend_{to}": (bend(to), (BEND, BEND)) for to in ("ne", "nw", "se", "sw")}

if __name__ == "__main__":
    make.PIECES.update(MADE)
    if "--only" not in sys.argv:
        sys.argv += ["--only", *MADE]
    make.main()
