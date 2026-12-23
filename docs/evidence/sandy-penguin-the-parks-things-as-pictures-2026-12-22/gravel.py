"""Renders a park's gravel that the ground has no piece of: the wide round for the larger fountain, and the way in through a
hedge.

    blender --background --factory-startup --threads 4 --python-exit-code 1 --python gravel.py -- --out DIR --card

The gravel, its worn edge and the round places are `make_paths.py`'s of `sandy-penguin-the-ground-in-the-game-2026-12-22`,
which this runs with one size more, 256 by 176 px. A way in fills the whole gap between the two ends of the hedge for the
hedge's depth, with a row of dark setts where it leaves the sidewalk, and then narrows to a path. `family.py` cuts the pictures.
"""

import importlib.util
import math
import random
import sys
from pathlib import Path

sys.dont_write_bytecode = True
PATHS = Path(__file__).resolve().parent.parent / "sandy-penguin-the-ground-in-the-game-2026-12-22" / "make_paths.py"
spec = importlib.util.spec_from_file_location("make_paths", PATHS)
paths = importlib.util.module_from_spec(spec)
spec.loader.exec_module(paths)
ground, pieces = paths.ground, paths.pieces

paths.SIZES["wide"] = (128.0, 88.0, 296)
GAPS = {"n": 64, "s": 64, "w": 72, "e": 72}  # how wide a way in is on each side of a park, in px of the picture
THROUGH, LONG, BESIDE = 32, 76, 6  # the hedge's depth, the whole length, and the bare px at each side of the picture


def way_in(side):
    """Seen with the sidewalk past the picture's edge on `side`."""
    upright, gap = side in "ns", GAPS[side]
    size = (gap + 2 * BESIDE, LONG) if upright else (LONG, gap + 2 * BESIDE)

    def at(along, over):
        """A point `along` px in from the sidewalk and `over` px beside the middle, in the model, whose rows count up."""
        middle = gap / 2 + BESIDE
        x, r = (middle + over, LONG - along) if upright else (along, middle + over)
        return (size[0] - x if side == "e" else x, size[1] - r if side == "s" else r)

    def half(along):
        t = min(max((along - THROUGH) / (LONG - THROUGH), 0.0), 1.0)
        return gap / 2 + (paths.HALF - gap / 2) * t * t * (3 - 2 * t)

    def build():
        scene, chance = ground.Ground(), random.Random(f"way in {side}")
        pieces.clear(scene, *size)
        edges = [paths.Edge(chance, LONG) for _ in range(2)]
        thins = [paths.Edge(chance, LONG, 0.5, 0.45) for _ in range(2)]

        def ring(less):
            sides = []
            for n, hand in enumerate((-1, 1)):
                line = []
                for along in range(-12, LONG + 13):
                    worn = min(max((along - THROUGH + 8) / 14, 0.0), 1.0)  # between the posts the gravel ends at the hedge
                    rim = max(1.3 + thins[n](along), 0.2) if less else 0.0
                    line.append(at(along, hand * (half(along) + worn * (edges[n](along) - rim))))
                sides.append(line)
            whole = [*sides[0], *reversed(sides[1])]
            turn = sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(whole, [*whole[1:], whole[0]], strict=True))
            return whole if turn > 0 else whole[::-1]

        spots, beside = [], []
        for _ in range(1100):
            along = chance.uniform(0, LONG)
            spots.append(at(along, chance.uniform(-1, 1) * (half(along) - 2.5)))
        for _ in range(6):
            along = chance.uniform(THROUGH + 8, LONG - 2)
            beside.append(at(along, chance.choice((-1, 1)) * (half(along) + chance.uniform(-1.0, 1.2))))
        paths.gravel(scene, chance, ring(False), ring(True), spots, beside)
        count, deep = round(gap / (8 if upright else 6.5)), 6.0 if upright else 7.0
        level = [at(a, b) for a, b in ((0, -gap / 2), (0, gap / 2), (deep, gap / 2), (deep, -gap / 2))]
        xs, rs = zip(*level, strict=True)
        scene.thing(0, 0)
        scene.plane(min(xs), max(xs), min(rs), max(rs), "3f3b3f", 0.6)
        for k in range(count):
            a, b = -gap / 2 + gap * k / count + 0.4, -gap / 2 + gap * (k + 1) / count - 0.4
            xs, rs = zip(at(0.4, a), at(deep - 0.5, b), strict=True)
            scene.slab(min(xs), max(xs), min(rs), max(rs), chance.choice(("68636a", "6d686e", "635e65")), 1.1, 0.6, 0.35)
        return scene

    return build, size


MADE = {f"round_wide{end}": (paths.place("wide", bool(end)), (paths.SIZES["wide"][2],) * 2) for end in ("", "_open")}
MADE |= {f"way_in_{side}": way_in(side) for side in GAPS}

if __name__ == "__main__":
    paths.make.PIECES.update(MADE)
    if "--only" not in sys.argv:
        sys.argv += ["--only", *MADE]
    paths.make.main()
