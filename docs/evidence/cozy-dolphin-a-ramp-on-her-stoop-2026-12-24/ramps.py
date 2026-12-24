"""Renders her home's front with a stroller ramp on the steps to her door, and cuts the game's picture of the steps out.

Run by Blender, with no window and nothing installed beside it, from the root of the repository:

    blender --background --factory-startup --threads 4 --python-exit-code 1 --python ramps.py -- --out DIR \
        [--only none middle side] [--whole] [--samples N] [--card]

DIR gets `steps_none.png`, `steps_middle.png` and `steps_side.png`, each on the canvas of the game's `her_steps.png`:
the steps as they are, a ramp in the middle of them, and one along their eastern side. `--whole` renders the whole front
and keeps it four times finer than the game as `front_*.png`; without it only the part round the steps is rendered.

The front is that of `sandy-penguin-the-ground-2026-12-19/front.py`, run from there and changed in nothing but its
steps. A unit is 4 cm. The ramp is brownstone, let into the steps: it begins at the sidewalk's edge and ends in the joint
between the landing's two flags. It rises 1.08 m over 2.16 m, 1 in 2 or 27 degrees, a little gentler than the steps' own
29. That is as gentle as the depth of the steps allows with a landing left before the door. It is 88 cm wide between its
curbs, and the game's stroller is about 55 cm wide over its wheels.
"""

import argparse
import itertools
import math
import random
import sys
from pathlib import Path

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "sandy-penguin-the-ground-2026-12-19"))

import front  # noqa: E402
from drawing import blend, save  # noqa: E402
from front import (  # noqa: E402
    BROWN,
    BROWN_DARK,
    BROWN_LIGHT,
    EAST,
    RISE,
    RISER,
    SILL,
    STEPS,
    TREAD,
    TRODDEN,
    WALL,
    WEST,
)

CLEAR, CURB = 22.0, 2.8  # how wide the ramp is between its curbs, and a curb: 88 cm and 11
RUN = 54.0  # how far back it goes: to the joint between the landing's flags, 54 cm before the door's own step
PROUD = 1.8  # how high a curb stands over the steps' noses
STONES = 3  # the slabs the ramp is laid of
MIDDLE = (WEST + EAST) / 2
GROOVE = "94705c"  # hardly darker than the stone: any darker, they read as painted arrows
PLACES = {  # the ramp between its curbs, and the sides that have a curb: at the side the stoop's own wall is the other
    "none": None,
    "middle": (MIDDLE - CLEAR / 2, MIDDLE + CLEAR / 2, (-1, 1)),
    "side": (EAST - CLEAR, float(EAST), (-1,)),
}


def flights(place):
    """The spans of x that are steps."""
    if place is None:
        return [(float(WEST), float(EAST))]
    x0, x1, sides = place
    spans = [(float(WEST), x0 - CURB), (x1 + (CURB if 1 in sides else 0.0), float(EAST))]
    return [(a, b) for a, b in spans if b - a > 1.0]


def steps(scene, place):
    """The steps of `front.steps()` where no ramp is: the same slabs, noses and flecks, each flight worn in its middle."""
    chance, half = random.Random(12), (EAST - WEST) / 2
    scene.belongs("steps", "ground")
    scene.box((WEST, -2.0, -1.0), (EAST, 3.0, 0.05), BROWN_DARK)
    for k in range(STEPS):
        front_, top = k * TREAD, (k + 1) * RISE
        back = WALL + 1 if k == STEPS - 1 else front_ + TREAD + 3.0
        spans = flights(place)
        if place and k == STEPS - 1:  # the landing: its back flag is whole
            slab(scene, k, (WEST, EAST), RUN, back, top, False)
            back = RUN
        for span in spans:
            slab(scene, k, span, front_, back, top, True)
        whole = WALL + 1 if k == STEPS - 1 else back
        for _ in range(7 if k < STEPS - 1 else 20):
            x, y = chance.uniform(-half, half), chance.uniform(front_ + 2.5, whole - 1)
            color = chance.choice((TRODDEN[0], BROWN_DARK, TRODDEN[1]))
            spot = MIDDLE + x
            inside = [s for s in spans if s[0] + 1 < spot < s[1] - 1]
            on_back = place and k == STEPS - 1 and y > RUN + 1.5
            low = top - (0.0 if on_back or not inside else hollow(spot, inside[0]))
            if not (inside or on_back):
                chance.uniform(0.4, 1.0)  # as many draws as a fleck takes, so the others stay where they are
                continue
            front.fleck(scene, chance, spot, y, low + 0.03, color)
    joint = (STEPS - 1) * TREAD
    scene.thing(0, 0)
    scene.box((WEST, joint + 14.5, SILL - 0.3), (EAST, joint + 15.2, SILL + 0.04), BROWN_DARK)


def hollow(x, span):
    """How far a flight is trodden down there."""
    share = (span[1] - span[0]) / (EAST - WEST)
    return front.worn((x - (span[0] + span[1]) / 2) / share, 0.65 * max(share, 0.5))


def slab(scene, k, span, y, back, top, nosed):
    x0, x1 = span
    scene.thing(0, 0)
    if not nosed:
        scene.box((x0, y, top - RISE - 0.5), (x1, back, top), BROWN[k % 3])
        return
    scene.box((x0, y + 1.3, top - RISE - 0.5), (x1, back, top - 1.6), RISER)
    pieces = 28 if x1 - x0 == EAST - WEST else max(8, round((x1 - x0) * 28 / (EAST - WEST)))
    xs, rings = [x0 + (x1 - x0) * i / pieces for i in range(pieces + 1)], []
    for x in xs:
        low = top - hollow(x, span)
        nose = [(y + 0.9 - 0.9 * math.sin(a), low - 0.8 + 0.8 * math.cos(a)) for a in (0.0, 0.8, 1.57, 2.4, 3.14)]
        rings.append([(x, *p) for p in [(back, top), (y + 3.0, low), *nose, (y + 3.0, top - 1.7)]])
    n, points, groups = len(rings[0]), [p for ring in rings for p in ring], {}
    share, middle = (x1 - x0) / (EAST - WEST), (x0 + x1) / 2
    for i in range(pieces):
        for j in range(n - 1):
            aside = ((xs[i] + xs[i + 1]) / 2 - middle) / share
            tone = blend(BROWN[k % 3], TRODDEN[1], 0.5 * math.exp(-((aside / 15.0) ** 2)))
            tone = blend(tone, "ffffff", 0.10) if 1 <= j <= 2 else tone
            groups.setdefault(tone, []).append((i * n + j, i * n + j + 1, (i + 1) * n + j + 1, (i + 1) * n + j))
    for tone, faces in groups.items():
        scene.add(points, [f[::-1] for f in faces], tone)


def ramp(scene, place):
    """Slabs of brownstone with a joint between them, scored aslant from both sides so that a shoe holds, rubbed lighter
    where the wheels run, between curbs that climb with the steps' noses."""
    x0, x1, sides = place
    chance, slope, long = random.Random(29), SILL / RUN, RUN / STONES
    middle, pieces = (x0 + x1) / 2, 22
    for k in range(STONES):
        a, b = max(0.5, k * long + 0.12), (k + 1) * long - 0.12
        scene.thing(0, 0)
        scene.molding(x0, x1, [(a, 0), (a, a * slope - 0.6), (b, b * slope - 0.6), (b, 0)], RISER)
        scene.thing(0, 0)
        for i in range(pieces):
            p, q = x0 + (x1 - x0) * i / pieces, x0 + (x1 - x0) * (i + 1) / pieces
            aside = abs((p + q) / 2 - middle)
            track = math.exp(
                -(((aside - 6.0) / 2.6) ** 2)
            )  # the wheels of the game's stroller run 6 units off its middle
            tone = blend(blend(BROWN[k % 3], TRODDEN[0], 0.35), TRODDEN[1], 0.7 * track)
            sheet(scene, p, q, a, b, slope, 0.0, tone)
        for _ in range(6):
            x, y, r = chance.uniform(x0 + 1.5, x1 - 1.5), chance.uniform(a + 1, b - 1), chance.uniform(0.35, 0.8)
            ring = [(x + r * math.cos(math.tau * i / 7), y + r * math.sin(math.tau * i / 7)) for i in range(7)]
            points = [(u, v, v * slope + 0.03) for u, v in ring]
            scene.add(points, [tuple(range(7))], chance.choice((BROWN_DARK, TRODDEN[1])))
    scored(scene, x0, x1, middle, slope)
    for side in sides:
        curb(scene, *((x0 - CURB, x0) if side < 0 else (x1, x1 + CURB)))


def sheet(scene, x0, x1, a, b, slope, lift, tone):
    points = [
        (x0, a, a * slope + lift),
        (x1, a, a * slope + lift),
        (x1, b, b * slope + lift),
        (x0, b, b * slope + lift),
    ]
    scene.add(points, [(0, 1, 2, 3)], tone)


def scored(scene, x0, x1, middle, slope, apart=6.0, wide=0.6, back=3.6):
    """Grooves that run from both edges up to the middle."""
    scene.thing(0, 0)
    y = 1.5
    while y + back < RUN - 1.0:
        for edge in (x0 + 1.2, x1 - 1.2):
            low, high = (edge, y), (middle, y + back)
            points = [
                (*p, p[1] * slope + 0.05) for p in (low, high, (high[0], high[1] + wide), (low[0], low[1] + wide))
            ]
            scene.add(points, [(0, 1, 2, 3) if edge < middle else (3, 2, 1, 0)], GROOVE)
        y += apart


def curb(scene, x0, x1):
    """A curb of the coping's stone: a square block at its foot, then stones that climb with the noses
    and lie level over the landing's front flag."""
    climb = (STEPS - 1) * TREAD
    at = lambda y: RISE + PROUD + min(y, climb) * RISE / TREAD  # noqa: E731
    marks = [3.6, 15.7, 27.8, climb, RUN]
    for k, (a, b) in enumerate(itertools.pairwise(marks)):
        scene.thing(2.6, 2.2)
        profile = [(a + 0.2, 0), (a + 0.2, at(a)), (b - 0.2, at(b)), (b - 0.2, 0)]
        scene.molding(x0, x1, profile, (BROWN_LIGHT, "aa866f")[k % 2])
    scene.thing(3, 2.4)
    scene.box((x0 - 0.5, 0.0, 0), (x1 + 0.5, 3.8, at(3.6) + 0.9), BROWN_LIGHT, 0.4)


def built(place):
    was = front.steps

    def made(scene):
        steps(scene, place)
        if place:
            ramp(scene, place)

    if place:
        front.steps = made
    try:
        return front.built("stone", "fence")
    finally:
        front.steps = was


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--only", nargs="*", choices=PLACES, default=list(PLACES))
    parser.add_argument("--whole", action="store_true", help="the whole front too, four times finer than the game")
    parser.add_argument("--samples", type=int, default=24, help="rays of light to a fine pixel")
    parser.add_argument("--card", action="store_true", help="render on the graphics card, through CUDA")
    options = parser.parse_args(argv)
    front.Rendered.CARD = options.card
    options.out.mkdir(parents=True, exist_ok=True)
    if not options.whole:
        front.CANVAS = (WEST - 24, -12, (112, front.ROWS + 42))
    for name in options.only:
        cut = front.Cut(built(PLACES[name]), options.out, options.samples, not options.whole)
        save(cut.piece("steps")[0], options.out / f"steps_{name}.png")
        save(front.halved(cut.piece("steps")[1]), options.out / f"steps_{name}_fine.png")
        if options.whole:
            save(front.halved(cut.whole), options.out / f"front_{name}.png")
        print("made", name, flush=True)


if __name__ == "__main__":
    main()
