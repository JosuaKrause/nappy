"""Renders a park's gravel that the ground has no piece of: the wide round for the larger fountain, and the way in through a
hedge, on each side of a park.

    blender --background --factory-startup --threads 4 --python-exit-code 1 --python gravel.py -- --out DIR --card

The gravel, its worn edge and the round places are `make_paths.py`'s of `sandy-penguin-the-ground-in-the-game-2026-12-22`,
which this runs with one size more, 256 by 176 px. A way in is a strip that fills the
gap between the two gateposts, as deep as the hedge and a little deeper, with a row of dark setts where it leaves the sidewalk. A gap
is as wide as the city's tiles make it, so the strip is rendered with an end for each post and a middle that goes on into itself
(`strip_*`), and again with the path leaving it (`strip_*_open`); `family.py` cuts the four parts from those.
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
END, MIDDLE = 16, 64  # how long the strip's end at a post is and the middle that repeats, in px of the picture
WHOLE = END + MIDDLE + END
THROUGH, OVER, LONG = 32, 6, 76  # the hedge's depth, how far the gravel goes past it, and where the path is as wide as every path
MOUTH = 30  # half of what the path is wide where it leaves the strip


def way_in(side, opened):
    """Seen with the sidewalk past the picture's edge on `side`."""
    upright = side in "ns"
    size = (WHOLE, LONG) if upright else (LONG, WHOLE)

    def at(over, along):
        """A point `along` px in from the sidewalk and `over` px from the western or northern post, in the model, whose rows count up."""
        x, r = (over, LONG - along) if upright else (along, WHOLE - over)
        return (size[0] - x if side == "e" else x, size[1] - r if side == "s" else r)

    def build():
        scene, chance = ground.Ground(), random.Random(f"way in {side}")
        pieces.clear(scene, *size)
        edge, thin = paths.Edge(chance, MIDDLE, 0.8), paths.Edge(chance, MIDDLE, 0.5, 0.45)  # the same again where the middle repeats
        sides = [(paths.Edge(chance, LONG), paths.Edge(chance, LONG, 0.5, 0.45)) for _ in range(2)]

        def deep(over, less):
            """How far in the strip goes there: past the hedge, but at a post, round whose corner nobody walks."""
            free = min(over, WHOLE - over, 10.0) / 10.0
            round_the_post = math.sqrt(1 - (1 - free) ** 2)
            return THROUGH + round_the_post * (OVER + edge(over) - (max(1.3 + thin(over), 0.2) if less else 0.0))

        def half(along):
            t = min(max((along - THROUGH - OVER) / (LONG - THROUGH - OVER), 0.0), 1.0)
            return paths.HALF + (MOUTH - paths.HALF) * (1 - math.sqrt(1 - (1 - t) ** 2))

        def ring(less):
            lawn = [(over, deep(over, less)) for over in range(WHOLE + 1)]
            if opened:
                path = []
                for n, hand in enumerate((-1, 1)):
                    line = [(WHOLE / 2 + hand * (half(k) + sides[n][0](k) - (max(1.3 + sides[n][1](k), 0.2) if less else 0.0)), k)
                            for k in range(THROUGH + OVER, LONG + 13)]  # fmt: skip
                    path += line if hand < 0 else line[::-1]
                lawn = [p for p in lawn if p[0] < path[0][0]] + path + [p for p in lawn if p[0] > path[-1][0]]
            whole = [at(*p) for p in ((0, -12), *lawn, (WHOLE, -12))]
            turn = sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(whole, [*whole[1:], whole[0]], strict=True))
            return whole if turn > 0 else whole[::-1]

        spots, beside = [], []
        for _ in range(1100):
            over, along = chance.uniform(END, END + MIDDLE), chance.uniform(0, LONG)
            for shift in (-MIDDLE, 0, MIDDLE):
                if 1 < over + shift < WHOLE - 1 and (
                    along < deep(over + shift, True) - 1.5 or (opened and abs(over + shift - WHOLE / 2) < half(along) - 2.5)
                ):
                    spots.append(at(over + shift, along))
        paths.gravel(scene, chance, ring(False), ring(True), spots, beside)
        long, thick = (8.0, 6.0) if upright else (16 / 3, 7.0)
        level = [at(b, a) for a, b in ((0, 0), (0, WHOLE), (thick, WHOLE), (thick, 0))]
        xs, rs = zip(*level, strict=True)
        scene.thing(0, 0)
        scene.plane(min(xs), max(xs), min(rs), max(rs), "3f3b3f", 0.6)
        stones, colors = round(MIDDLE / long), ("68636a", "6d686e", "635e65")
        laid = [chance.choice(colors) for _ in range(stones)]
        for k in range(round(WHOLE / long)):
            xs, rs = zip(at(k * long + 0.4, 0.4), at((k + 1) * long - 0.4, thick - 0.5), strict=True)
            scene.slab(min(xs), max(xs), min(rs), max(rs), laid[k % stones], 1.1, 0.6, 0.35)
        return scene

    return build, size


MADE = {f"round_wide{end}": (paths.place("wide", bool(end)), (paths.SIZES["wide"][2],) * 2) for end in ("", "_open")}
MADE |= {f"strip_{side}{'_open' if opened else ''}": way_in(side, opened) for side in "nswe" for opened in (False, True)}

if __name__ == "__main__":
    paths.make.PIECES.update(MADE)
    if "--only" not in sys.argv:
        sys.argv += ["--only", *MADE]
    paths.make.main()
