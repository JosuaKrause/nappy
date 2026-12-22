"""Renders a park's paths: their straight lengths, the soft curves by which they go round a tree, and the round place in
three sizes.

    blender --background --factory-startup --threads 8 --python-exit-code 1 \
        --python docs/evidence/sandy-penguin-the-ground-in-the-game-2026-12-22/make_paths.py -- --out DIR --card

The gravel is that of `docs/evidence/sandy-penguin-the-ground-2026-12-19/`, its `pieces.py`; the largest place has the size of its
`clearing`. In the place of that model's rim of bricks a path here has a worn edge, as wide as feet have made it: no line of
it is straight, the gravel thins out into trodden earth, and a few stones lie beside it. `path_up` and `path_across` repeat every
`LONG` px. `path_up_56_e` runs up the picture and its lower end lies 56 px farther east than its upper one, `path_across_56_s` runs
across and its eastern end lies 56 px farther south; the lengths are those of `ParkPaths.CURVES`. A place is rendered twice,
closed all round (`round_SIZE`) and with a path leaving on each side (`round_SIZE_open`), into which it widens, and `family.py`
cuts the openings from the second, so that the game opens a place only where a path is. `--card` renders on the graphics card, as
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

HALF = 18.4  # half a path, before its edge wanders
LANE = (40, 42)  # the picture of a path running up is so wide, and that of one running across so high
LONG = 128
CURVES = {24: 72, 56: 112, 104: 152}  # how far aside, over what length
# How wide and how high half of each place is, and its picture, in px.
SIZES = {"large": (84.0, 60.0, 208), "middle": (64.0, 46.0, 176), "small": (46.0, 32.0, 144)}
SOFT = 18.0  # how softly a place widens into a path
EARTH = "8b7650"  # what the gravel thins out into


class Edge:
    """How far an edge wanders at each px along it, to and fro in long waves and ragged in short ones, the same again after
    `long` px."""

    def __init__(self, chance, long, slow=1.1, ragged=0.28):
        self.long = long
        # Whole waves, from 26 px long to 8 px, so the edge has no teeth at the game's size.
        short = [k for k in range(max(int(long / 26), 3), int(long / 8))]
        chosen = [*range(1, max(int(long / 40), 2) + 1), *chance.sample(short, min(9, len(short)))]
        slows = len(chosen) - min(9, len(short))
        self.waves = [
            (k, chance.uniform(0, math.tau), slow / slows**0.5 if n < slows else ragged / 2)
            for n, k in enumerate(chosen)
        ]

    def __call__(self, along):
        return sum(much * math.sin(math.tau * k * along / self.long + turn) for k, turn, much in self.waves)


def gravel(scene, chance, ring, inner, spots, beside):
    """Worn gravel inside `inner`, thinning into the earth of `ring`, with small stones on it and a few `beside` it."""
    scene.thing(0, 0)
    scene.shape(ring, EARTH, 0.25)
    scene.shape(inner, pieces.PATH, 0.3)
    colors = (pieces.PATH_LIGHT, pieces.PATH_DARK, pieces.PATH_LIGHT, "a58c62")
    for x, r in spots:
        scene.pebble(x, r, chance.uniform(0.5, 1.3), chance.choice(colors))
    for x, r in beside:
        scene.pebble(x, r, chance.uniform(0.5, 0.9), chance.choice((pieces.PATH_LIGHT, pieces.PATH, EARTH)))


def lane(upright, aside, hand):
    """A length of path. Upright it runs down the picture; `hand` is 1 where its far end lies toward the east or the south."""
    long = CURVES[aside] if aside else LONG
    wide = LANE[0 if upright else 1]
    size = (wide + aside, long) if upright else (long, wide + aside)

    def middle(along):
        """How far aside the path's middle is at `along`, and how steeply it goes there."""
        t = min(max(along / long, 0.0), 1.0)
        start = wide / 2 + (aside if hand < 0 else 0)
        return start + hand * aside * t * t * (3 - 2 * t), hand * aside * 6 * t * (1 - t) / long

    def at(along, over):
        """A point `over` px beside the middle at `along`, in the model, whose rows count up."""
        side, steep = middle(along)
        far = math.hypot(1.0, steep)
        x, y = side + over / far, along - over * steep / far
        return (x, size[1] - y) if upright else (y, size[1] - x)

    def build():
        scene, chance = ground.Ground(), random.Random(f"path {upright} {aside} {hand}")
        pieces.clear(scene, *size)
        edges = [Edge(chance, long) for _ in range(2)]
        thins = [Edge(chance, long, 0.5, 0.45) for _ in range(2)]
        steps = [k * 1.0 for k in range(-20, long + 21)]

        def ring(less):
            sides = []
            for n, hand_side in enumerate((-1, 1)):
                sides.append([
                    at(k, hand_side * (HALF + edges[n](k) - (max(1.3 + thins[n](k), 0.2) if less else 0.0)))
                    for k in steps
                ])  # fmt: skip
            whole = [*sides[0], *reversed(sides[1])]
            return whole if upright else whole[::-1]

        spots, beside = [], []
        for _ in range(int(900 * long / LONG)):
            along, over = chance.uniform(0, long), chance.uniform(-HALF + 2.5, HALF - 2.5)
            spots += [at(along + shift, over) for shift in ((-long, 0, long) if not aside else (0,)) if -10 < along + shift < long + 10]
        for _ in range(long // 9):
            along, over = chance.uniform(2, long - 2), chance.choice((-1, 1)) * chance.uniform(HALF - 1.0, HALF + 1.2)
            beside.append(at(along, over))
        gravel(scene, chance, ring(False), ring(True), spots, beside)
        return scene

    return build, size


def place(size, opened):
    wide, high, long = SIZES[size]
    chance = random.Random(f"place {size}")
    wander, thin = Edge(chance, math.tau * (wide + high) / 2, 1.3), Edge(chance, math.tau * (wide + high) / 2, 0.5, 0.45)

    def outside(x, r):
        """How far a point lies outside the place, below 0 inside; a path and the place run into each other softly."""
        far = math.hypot(x / wide, r / high)
        round_place = (far - 1.0) * math.hypot(x, r) / max(far, 1e-6)
        if not opened:
            return round_place
        both = min(abs(x), abs(r)) - HALF
        near = max(SOFT - abs(round_place - both), 0.0) / SOFT
        return min(round_place, both) - near * near * SOFT / 4

    def ring(less):
        """The edge as seen from the middle: along each line of sight the place ends once."""
        points = []
        count = 1400
        for k in range(count):
            a = math.tau * k / count
            along = a * (wide + high) / 2
            worn = wander(along) - (max(1.4 + thin(along), 0.2) if less else 0.0)
            near, far = 0.0, float(long)
            for _ in range(24):
                half = (near + far) / 2
                if outside(half * math.cos(a), half * math.sin(a)) < worn:
                    near = half
                else:
                    far = half
            points.append((long / 2 + near * math.cos(a), long / 2 + near * math.sin(a)))
        return points

    def build():
        scene, sown = ground.Ground(), random.Random(44)
        pieces.clear(scene, long, long)
        spots = []
        for _ in range(int(3400 * (long / 192) ** 2)):
            x, r = sown.uniform(-long / 2, long / 2), sown.uniform(-long / 2, long / 2)
            if outside(x, r) < -2.5:
                spots.append((long / 2 + x, long / 2 + r))
        gravel(scene, sown, ring(False), ring(True), spots, [])
        return scene

    return build


MADE = {f"round_{size}{'_open' if opened else ''}": (place(size, opened), (SIZES[size][2],) * 2)
        for size in SIZES for opened in (False, True)}  # fmt: skip
MADE |= {"path_up": lane(True, 0, 1), "path_across": lane(False, 0, 1)}
MADE |= {f"path_{'up' if upright else 'across'}_{aside}_{end}": lane(upright, aside, hand)
         for aside in CURVES for upright, ends in ((True, "ew"), (False, "sn")) for end, hand in zip(ends, (1, -1), strict=True)}  # fmt: skip

if __name__ == "__main__":
    make.PIECES.update(MADE)
    if "--only" not in sys.argv:
        sys.argv += ["--only", *MADE]
    make.main()
