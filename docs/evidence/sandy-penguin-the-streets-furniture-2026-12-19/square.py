"""What stands in parks and squares and on sidewalks: the bench, a fountain, a statue, a post, a bin, sacks of garbage,
litter, and the playground. The middle of a foot is at (0, 0, 0)."""

import itertools
import math
import random

from drawing import blend
from fronts import STONE, STONE_DARK, WOOD, WOOD_DARK, WOOD_LIGHT
from kit import swung
from stand import flat

TAU = math.tau
IRON, IRON_LIGHT, IRON_DARK = "43484a", "626a6b", "33383a"
BRONZE, BRONZE_LIGHT, BRONZE_DARK = "5b8778", "7ba593", "436659"
WATER, WATER_LIGHT, WATER_DARK = "5f8a9c", "8fb4bd", "4b7285"
PAINT, PAINT_DARK = "a65548", "83453c"  # the playground's red, dull from the sun
STEEL, STEEL_LIGHT = "8c9696", "b3bcb9"
SAND, SAND_LIGHT, SAND_DARK = "cdb98e", "dccaa2", "b7a278"
SACK, SACK_LIGHT, SACK_DARK = "3a4145", "525b5f", "2a3033"


def weathered(scene, r, z, seed, color, n=9, size=1.6, low=0.0):
    """Stains on a level round."""
    chance = random.Random(seed)
    for _ in range(n):
        a, d = chance.uniform(0, TAU), chance.uniform(low, r)
        points = [(d * math.cos(a) + size * chance.uniform(0.5, 1.2) * math.cos(TAU * k / 8),
                   d * math.sin(a) + size * chance.uniform(0.5, 1.2) * math.sin(TAU * k / 8), z) for k in range(8)]  # fmt: skip
        scene.add(points, [tuple(range(8))], color)


# ---------------------------------------------------------------------------------- the bench ---

HALF, ENDS, THICK = 24.0, 22.2, 0.9  # half its length, where its end frames stand, how thick a slat is
# The slats of the bench of `dappled-gecko-bench-from-the-side-2026-12-19`, to the unit, so that the people who sit on
# that one sit on this: the middle of each in the profile, its tilt in degrees and its width.
SEAT = [
    (6.4, 9.5, -24.0, 1.9),
    (3.9, 9.9, -2.0, 2.05),
    (1.4, 9.8, 5.0, 2.05),
    (-1.1, 9.6, 5.0, 2.05),
    (-3.6, 9.4, 5.0, 2.05),
]
BACK = [(-6.2, 13.4, 110.0, 2.2), (-7.2, 16.2, 110.0, 2.2), (-8.2, 18.9, 110.0, 2.2), (-9.2, 21.6, 112.0, 2.4)]


def slat(scene, x, z, tilt, wide, color):
    a = math.radians(tilt)
    c, s, w, t, cut = math.cos(a), math.sin(a), wide / 2, THICK / 2, 0.25
    ring = [(-w, -t), (w, -t), (w, t - cut), (w - cut, t), (-w + cut, t), (-w, t - cut)]
    points = [(x + c * u - s * v, y, z + s * u + c * v) for y in (-HALF, HALF) for u, v in ring]
    sides = [(k, (k + 1) % 6, 6 + (k + 1) % 6, 6 + k) for k in range(6)]
    scene.add(points, [*sides, tuple(range(6))[::-1], tuple(range(6, 12))], color)


def bench(scene, turn):
    """A bench of wood on three frames of cast iron, 1.92 m long, facing east before it is turned."""
    flat(scene)
    since = len(scene.lines)
    for n, (x, z, tilt, wide) in enumerate(SEAT + BACK):
        scene.thing(2.5, 1)
        slat(scene, x, z, tilt, wide, WOOD_LIGHT if n % 2 else WOOD)
    for y in (-ENDS, 0.0, ENDS):
        scene.thing(2, 1)
        for path, r in (([(6.6, 0.4), (5.6, 4.0), (5.6, 8.6)], 0.8), ([(5.6, 8.6), (2.0, 8.7), (-4.6, 8.3)], 0.6),
                        ([(-8.0, 0.4), (-6.2, 4.0), (-4.9, 8.4), (-6.8, 13.0), (-9.8, 21.4)], 0.8)):  # fmt: skip
            scene.tube([(x, y, z) for x, z in path], r, IRON, 8)
        for x in (6.6, -8.0):
            scene.box((x - 1.5, y - 1.2, 0.0), (x + 1.5, y + 1.2, 0.7), IRON, 0.15)
        scene.tube([(6.0, y, 4.6), (-5.8, y, 4.6)], 0.4, IRON, 6)
    scene.tube([(0.0, -ENDS, 4.6), (0.0, ENDS, 4.6)], 0.4, IRON, 6)
    for y in (-ENDS, ENDS):
        scene.thing(2, 1)
        path = [(-8.0, 15.8), (4.6, 16.2), (6.4, 15.6), (7.2, 14.0), (6.8, 12.0), (5.6, 8.8)]
        scene.tube([(x, y, z) for x, z in path], 0.85, IRON, 8)
        scene.box((-7.6, y - 1.3, 16.3), (5.2, y + 1.3, 17.2), IRON_LIGHT, 0.25)
    swung(scene, since, (0, 0), turn)


# ---------------------------------------------------------------------------------- the monuments ---


def ringed(scene, at, r0, r1, low, high, n, colors, seed):
    """A round wall of stones with a hollow in it."""
    chance = random.Random(seed)
    for k in range(n):
        a0, a1 = TAU * (k + 0.03) / n, TAU * (k + 0.97) / n
        turns = [a0 + (a1 - a0) * t / 3 for t in range(4)]
        ring = [(at[0] + r1 * math.cos(a), at[1] + r1 * math.sin(a)) for a in turns]
        ring += [(at[0] + r0 * math.cos(a), at[1] + r0 * math.sin(a)) for a in reversed(turns)]
        m = len(ring)
        points = [(x, y, low) for x, y in ring] + [(x, y, high) for x, y in ring]
        faces = [tuple(range(m, 2 * m)), *((i, (i + 1) % m, m + (i + 1) % m, m + i) for i in range(m))]
        scene.add(points, faces, chance.choice(colors))


def fountain(scene):
    """A round basin of stone, a column with a bowl in it, and water that springs up and runs over the bowl's rim."""
    flat(scene)
    scene.thing(4, 2)
    ringed(scene, (0, 0), 27.0, 32.0, 0.0, 3.0, 20, (STONE_DARK, blend(STONE_DARK, "000000", 0.05)), 2)
    ringed(
        scene,
        (0, 0),
        27.0,
        30.6,
        3.0,
        11.0,
        20,
        (STONE, STONE, blend(STONE, "ffffff", 0.08), blend(STONE, "000000", 0.06)),
        3,
    )
    scene.thing(3, 2)
    ringed(scene, (0, 0), 25.4, 32.0, 11.0, 14.0, 20, (blend(STONE, "ffffff", 0.14), blend(STONE, "ffffff", 0.2)), 4)
    scene.thing(0, 1)
    scene.turned((0, 0, 7.2), [(27.2, 0.0), (27.2, 0.8)], WATER, 48)
    for r, wide, color in ((22.5, 0.9, WATER_DARK), (16.2, 0.8, WATER_LIGHT), (11.6, 1.0, WATER_LIGHT)):
        scene.thing(0, 0)
        for k in range(11):
            if k % 4 != 3:
                a0 = TAU * k / 11 + r
                ring = [(r * math.cos(a0 + t * 0.09), r * math.sin(a0 + t * 0.09), 8.02) for t in range(6)]
                scene.tube(ring, [0.1, wide * 0.5, wide * 0.6, wide * 0.6, wide * 0.5, 0.1], color, 6)
    scene.thing(4, 1)
    scene.turned(
        (0, 0, 7.0), [(6.6, 0.0), (6.6, 3.0), (4.6, 4.6), (3.6, 9.0), (4.4, 15.0), (3.2, 20.0), (4.6, 23.0)], STONE, 24
    )
    scene.thing(4, 1)
    scene.turned((0, 0, 30.0), [(4.6, 0.0), (10.0, 2.0), (13.4, 5.4), (14.2, 7.6), (13.0, 7.8), (12.4, 6.6)], STONE, 32)
    scene.thing(0, 0)
    scene.turned((0, 0, 36.2), [(12.7, 0.0), (12.7, 0.6)], WATER, 32)
    for k in range(9):  # what runs over the rim
        a = TAU * (k + 0.5) / 9
        c, s = math.cos(a), math.sin(a)
        scene.thing(0, 0)
        path = [
            (13.2 * c, 13.2 * s, 37.8),
            (14.8 * c, 14.8 * s, 36.4),
            (15.6 * c, 15.6 * s, 30.0),
            (16.0 * c, 16.0 * s, 8.4),
        ]
        scene.tube(path, [0.5, 0.75, 0.6, 0.45], "a9c6cb" if k % 2 else "bfd6d8", 6)
        scene.ball((16.0 * c, 16.0 * s, 8.2), (1.9, 1.9, 0.7), "cfe0df", around=9, down=5)
    scene.thing(0.8, 0)
    scene.turned((0, 0, 36.6), [(1.6, 0.0), (1.0, 4.0), (1.1, 12.0), (1.9, 14.6), (0.1, 16.0)], "c6dbdc", 12)
    for k in range(7):
        a = TAU * k / 7 + 0.2
        path = [
            ((0.6 + 6.6 * t) * math.cos(a), (0.6 + 6.6 * t) * math.sin(a), 50.6 + 5 * t - 18.0 * t * t)
            for t in (0, 0.25, 0.5, 0.75, 1.0)
        ]
        scene.tube(path, [0.9, 0.75, 0.65, 0.5, 0.35], "cfe0df", 6)


def steps(scene, half, low, high, seed):
    """A step of slabs, level and square."""
    chance = random.Random(seed)
    n = 4
    for i, j in itertools.product(range(n), repeat=2):
        if 0 < i < n - 1 and 0 < j < n - 1 and half > 20:
            continue
        a, b = -half + 2 * half * i / n, -half + 2 * half * j / n
        tone = chance.choice((STONE, blend(STONE, "ffffff", 0.07), blend(STONE, "000000", 0.05)))
        scene.box((a + 0.15, b + 0.15, low), (a + 2 * half / n - 0.15, b + 2 * half / n - 0.15, high), tone, 0.5)


def statue(scene):
    """A woman of bronze gone green, one arm raised, a book in the other, on a pedestal of stone over two steps."""
    flat(scene)
    for half, low, high, seed in ((27.0, 0.0, 5.0, 1), (20.0, 5.0, 10.0, 2)):
        scene.thing(4, 1.5)
        steps(scene, half, low, high, seed)
    scene.thing(4, 2)
    scene.box((-12.5, -12.5, 10.0), (12.5, 12.5, 14.0), STONE_DARK, 0.8)
    scene.box((-11.2, -11.2, 14.0), (11.2, 11.2, 16.0), STONE, 0.6)
    scene.thing(4, 2)
    scene.box((-9.8, -9.8, 16.0), (9.8, 9.8, 42.0), blend(STONE, "ffffff", 0.08), 0.5)
    scene.frame(-8.4, 8.4, 18.0, 40.0, -10.3, -9.8, 1.2, STONE_DARK)
    scene.thing(2, 1)
    scene.box((-5.8, -10.9, 24.0), (5.8, -10.0, 34.0), "8a713f", 0.3)
    for z, w in ((31.6, 4.0), (29.4, 4.4), (27.2, 3.2)):
        scene.box((-w, -11.1, z), (w, -10.9, z + 0.7), "5f4d2c")
    scene.thing(4, 2)
    scene.box((-11.8, -11.8, 42.0), (11.8, 11.8, 44.6), STONE, 0.8)
    scene.box((-10.4, -10.4, 44.6), (10.4, 10.4, 46.2), STONE_DARK, 0.5)
    since = len(scene.lines)
    woman(scene)
    for key, (points, _faces) in scene.parts.items():
        if key[0] >= since:
            for k, (x, y, z) in enumerate(points):
                points[k] = (x, y, z + 46.2)


def woman(scene):
    scene.thing(4, 1)
    scene.turned((0, 0, 0), [(7.6, 0.0), (7.6, 2.2), (6.4, 2.8)], BRONZE_DARK, 24)
    folds, sides = [], 40
    profile = [(6.0, 2.8), (5.7, 8.0), (5.0, 16.0), (4.3, 23.0), (3.7, 27.0)]
    for r, z in profile:
        for k in range(sides):
            a = TAU * k / sides
            out = r * (1 + 0.10 * math.cos(9 * a + 0.4) * (1 - z / 34)) * (1.0 if abs(math.cos(a)) > 0.5 else 0.94)
            folds.append((out * math.cos(a), out * math.sin(a) * 0.86, z))
    scene._skin(folds, len(profile), sides, BRONZE, True, "solid", [0, len(profile) - 1])
    scene.thing(0, 0)
    for k, a in enumerate((-2.5, -2.05, -1.6, -1.15, -0.7)):  # the light on the folds
        path = [(r * 1.07 * math.cos(a), r * 1.07 * math.sin(a) * 0.86, z) for r, z in profile[:4]]
        scene.tube(path, 0.4, BRONZE_LIGHT if k % 2 else BRONZE_DARK, 6)
    scene.thing(3, 1)
    chest = [(3.7, 27.0), (4.0, 30.0), (4.6, 34.0), (4.7, 37.0), (3.0, 39.6), (1.6, 40.6), (1.5, 42.0)]
    scene.turned((0, 0, 0), chest, BRONZE, 24, squash=0.72)
    scene.tube(
        [(3.6 * math.cos(a), -0.4 + 2.9 * math.sin(a), 27.4) for a in (TAU * k / 20 for k in range(21))],
        0.6,
        BRONZE_DARK,
        6,
    )
    scene.thing(3, 1)
    scene.ball((0, -0.3, 45.4), (2.9, 3.1, 3.6), BRONZE, around=20, down=14)
    scene.ball((0, 1.2, 46.2), (3.3, 3.1, 3.5), BRONZE_DARK, around=18, down=12)
    scene.ball((0, 4.0, 45.4), (1.7, 1.6, 1.7), BRONZE_DARK, around=12, down=8)
    scene.thing(3, 1)  # the raised arm, its hand open
    scene.tube([(4.2, 0, 37.0), (8.2, -1.2, 42.6), (9.4, -2.0, 45.4)], [1.7, 1.4, 1.2], BRONZE, 12)
    scene.tube([(9.4, -2.0, 45.4), (10.2, -2.0, 51.0), (10.4, -2.0, 54.4)], [1.25, 1.0, 0.8], BRONZE_LIGHT, 12)
    scene.ball((10.5, -2.0, 55.8), (1.1, 0.8, 1.7), BRONZE_LIGHT, around=10, down=8)
    scene.thing(3, 1)  # the other, with the book
    scene.tube(
        [(-4.2, 0, 37.0), (-6.0, -0.8, 31.0), (-5.0, -3.4, 27.8), (-2.0, -4.6, 28.8)], [1.7, 1.4, 1.2, 1.0], BRONZE, 12
    )
    scene.thing(2, 1)
    scene.box((-4.4, -6.2, 27.2), (1.0, -4.6, 34.0), BRONZE_DARK, 0.3)
    scene.box((-4.0, -6.5, 27.6), (0.6, -6.1, 33.6), BRONZE_LIGHT, 0.2)


# ---------------------------------------------------------------------------------- posts and garbage ---


def bollard(scene):
    """A post of cast iron that shuts a street to cars: a foot, a groove with a pale band, a round head."""
    flat(scene)
    scene.thing(4, 2)
    scene.turned((0, 0, 0), [(4.8, 0.0), (4.8, 1.6), (4.0, 2.4), (3.7, 4.0), (3.4, 15.0)], IRON, 22)
    scene.turned((0, 0, 15.0), [(3.4, 0.0), (3.4, 2.6)], "b9b3a2", 22)
    scene.turned(
        (0, 0, 17.6),
        [(4.1, 0.0), (4.3, 0.8), (4.1, 1.6), (4.0, 3.2), (3.0, 5.0), (1.5, 6.0), (0.1, 6.3)],
        IRON_LIGHT,
        22,
    )


def bin_(scene):
    """A litter bin: slats of iron in a round, a steel can in it, a ring on top, half full."""
    flat(scene)
    scene.thing(4, 1)
    scene.turned((0, 0, 0), [(6.6, 0.0), (6.6, 1.4)], IRON_DARK, 24)
    scene.thing(0, 1)
    scene.turned((0, 0, 1.4), [(6.2, 0.0), (7.0, 20.0)], "2c3133", 24)
    scene.thing(1.5, 0)
    for k in range(18):
        a = TAU * k / 18
        c, s = math.cos(a), math.sin(a)
        scene.tube([(6.7 * c, 6.7 * s, 1.0), (7.4 * c, 7.4 * s, 12.0), (8.1 * c, 8.1 * s, 21.5)], 0.75, IRON_LIGHT, 6)
    scene.thing(3, 1)
    for k in range(24):
        a0, a1 = TAU * k / 24, TAU * (k + 1) / 24
        ring = [(r * math.cos(a), r * math.sin(a)) for r, a in ((6.4, a0), (9.0, a0), (9.0, a1), (6.4, a1))]
        points = [(x, y, 21.5) for x, y in ring] + [(x, y, 23.6) for x, y in ring]
        scene.add(points, [(4, 5, 6, 7), (1, 2, 6, 5), (3, 0, 4, 7)], IRON)
    scene.thing(0, 0)
    scene.turned((0, 0, 18.6), [(6.6, 0.0), (6.6, 0.2)], "23282a", 20)
    scene.ball((-2.2, -1.0, 19.6), (2.6, 2.0, 1.6), "d8d1bf", around=8, down=6)
    scene.ball((2.6, 1.6, 19.4), (2.2, 2.2, 1.5), "8f8168", around=8, down=6)


def sack(scene, at=(0.0, 0.0), size=1.0, seed=1, alone=True):
    """A sack of garbage, tied at its neck, slumped on its foot."""
    if alone:
        flat(scene)
    chance = random.Random(seed)
    scene.thing(4, 2)
    around, profile = (
        28,
        [(5.6, 0.0), (8.0, 1.2), (8.9, 4.6), (8.4, 9.0), (6.6, 13.0), (3.6, 16.0), (1.5, 17.6), (1.2, 18.4)],
    )
    waves = [(chance.randint(3, 8), chance.uniform(0, TAU), chance.uniform(0.02, 0.055)) for _ in range(4)]
    points = []
    for n, (r, z) in enumerate(profile):
        for k in range(around):
            a = TAU * k / around
            out = r * size * (1 + sum(w * math.cos(m * a + p + n * 0.35) for m, p, w in waves))
            points.append((at[0] + out * math.cos(a), at[1] + out * math.sin(a) * 0.95, z * size))
    scene._skin(points, len(profile), around, SACK, True, "solid", [0, len(profile) - 1])
    scene.thing(0, 0)
    for a0, low, high in ((-2.2, 0.35, 0.8), (-1.5, 0.45, 0.9), (-0.9, 0.3, 0.75)):  # folds that catch the light
        path = []
        for t in (low, (low + high) / 2, high):
            r = 8.9 * size * math.cos(1.25 * (t - 0.2)) * 1.02
            path.append((at[0] + r * math.cos(a0), at[1] + r * math.sin(a0) * 0.95, 16 * size * t))
        scene.tube(path, [0.2, 0.55, 0.2], SACK_LIGHT, 6)
    scene.thing(2, 1)
    scene.turned((at[0], at[1], 17.2 * size), [(1.7, 0.0), (1.7, 1.0)], "b59a6a", 10)
    for turn in (0.4, 2.0, 3.7, 5.2):
        tip = (at[0] + 3.0 * math.cos(turn), at[1] + 3.0 * math.sin(turn), 20.6 * size)
        scene.tube([(at[0], at[1], 18.0 * size), tip], [0.7, 0.25], SACK_LIGHT, 6)


def sacks(scene):
    """Five sacks thrown in a heap, one burst, with a box beside them."""
    flat(scene)
    scene.thing(3, 2)
    scene.box((10.5, -1.0, 0), (21.5, 9.0, 8.5), "a78c66", 0.3)
    scene.box((12.0, 0.5, 8.5), (20.0, 7.5, 8.7), "6d5a42")
    scene.add([(10.5, -1.0, 8.5), (21.5, -1.0, 8.5), (21.0, -4.6, 6.6), (11.0, -4.6, 6.6)], [(0, 1, 2, 3)], "b99d74")
    for x, y, size, seed in ((-13, 5, 0.95, 2), (0, 7, 1.1, 3), (8, -4, 0.85, 6), (-5, -5, 1.0, 5), (-18, -5, 0.8, 4)):
        sack(scene, (x, y), size, seed, False)


# ---------------------------------------------------------------------------------- litter ---


def litter(scene, what):
    """One thing that lies on the ground, at twice its true size, as today's are."""
    flat(scene)
    chance = random.Random(3)
    scene.thing(2, 1)
    if what == "newspaper":
        for n, (turn, dx, dy) in enumerate(((0.35, 0, 0), (0.15, 1.2, 1.5))):
            c, s, z = math.cos(turn), math.sin(turn), 0.15 + n * 0.5
            put = lambda x, y, z, c=c, s=s, dx=dx, dy=dy: (dx + x * c - y * s, dy + x * s + y * c, z)  # noqa: E731
            scene.add([put(-7, -5, z), put(0, -5, z + 0.8), put(7, -5, z), put(7, 5, z), put(0, 5, z + 0.8), put(-7, 5, z)],
                      [(0, 1, 4, 5), (1, 2, 3, 4)], ("cfc8b6", "dfd8c6")[n])  # fmt: skip
        scene.thing(0, 0)
        for k in range(5):
            y = -2.4 + 1.5 * k
            scene.add(
                [put(-6, y, 0.95), put(-1, y, 1.45), put(-1, y + 0.6, 1.45), put(-6, y + 0.6, 0.95)],
                [(0, 1, 2, 3)],
                "8f897c",
            )
        scene.add([put(1, -3, 1.4), put(6, -3, 0.95), put(6, 1.6, 0.95), put(1, 1.6, 1.4)], [(0, 1, 2, 3)], "a09a8c")
    elif what == "can":
        since = len(scene.lines) - 1
        scene.tube([(-3.4, 0, 2), (-3.0, 0, 2.2), (3.0, 0, 2.2), (3.4, 0, 2)], [1.6, 2.1, 2.1, 1.6], "7f93a0", 14)
        scene.tube([(-1.2, 0, 2.2), (1.0, 0, 2.2)], 2.16, "c9cbc2", 14)
        swung(scene, since, (0, 0), 0.5)
    elif what == "cup":
        since = len(scene.lines) - 1
        scene.tube([(-3.6, 0, 1.7), (3.0, 0, 2.4)], [1.6, 2.5], "d9d2c0", 14)
        scene.tube([(-1.6, 0, 1.92), (0.8, 0, 2.18)], [1.95, 2.3], "8b6f56", 14)
        scene.tube([(3.0, 0, 2.4), (3.3, 0, 2.42)], [2.1, 2.1], "5c4a3c", 14)
        swung(scene, since, (0, 0), -0.6)
    elif what == "apple":
        scene.ball((0, 0, 2.0), (1.5, 1.4, 2.0), "d9cfae", around=12, down=8)
        for z in (0.5, 3.6):
            scene.ball((0, 0, z), (2.4, 2.2, 0.9), "a2584a", around=12, down=6)
        scene.tube([(0, 0, 4.0), (0.8, 0, 5.6)], 0.35, "5c4636", 6)
    else:
        n = 14
        ring = [(6.4 * chance.uniform(0.6, 1.0) * math.cos(TAU * k / n), 4.8 * chance.uniform(0.6, 1.0) * math.sin(TAU * k / n),
                 chance.uniform(0.1, 1.6)) for k in range(n)]  # fmt: skip
        points = [*ring, (0.4, 0.3, 2.4)]
        scene.add(points, [(k, (k + 1) % n, n) for k in range(0, n, 2)], "b7b2a4")
        scene.add(points, [(k, (k + 1) % n, n) for k in range(1, n, 2)], "9c988c")


# ---------------------------------------------------------------------------------- the playground ---


def swing(scene):
    """The swings: two frames of round bars, a beam between them, two seats of rubber on chains."""
    flat(scene)
    half, top, deep = 34.0, 56.0, 17.0
    for sx in (-1, 1):
        for sy in (1, -1):
            scene.thing(4, 1)
            scene.tube([(sx * (half + 3), sy * deep, 0), (sx * half, 0, top)], 1.7, PAINT if sy < 0 else PAINT_DARK, 12)
            scene.turned((sx * (half + 3), sy * deep, 0), [(3.0, 0.0), (3.0, 0.8)], "7f7a70", 14)
        scene.thing(2.5, 1)
        scene.tube(
            [(sx * (half + 1.8), -deep * 0.6, top * 0.4), (sx * (half + 1.8), deep * 0.6, top * 0.4)],
            1.1,
            PAINT_DARK,
            10,
        )
    scene.thing(4, 1)
    scene.tube([(-half - 2.5, 0, top), (half + 2.5, 0, top)], 1.9, PAINT, 14)
    for x, off in ((-15.0, 0.0), (15.0, -2.6)):  # one seat still swings a little
        for dx in (-5.2, 5.2):
            scene.thing(1, 0)
            scene.tube([(x + dx, 0, top - 1.5), (x + dx, off, 15.4)], 0.5, "8d9291", 6)
            scene.turned((x + dx, 0, top - 2.8), [(1.0, 0.0), (1.0, 1.8)], IRON, 10)
        scene.thing(3, 1)
        path = [(x - 5.6, off, 15.6), (x - 3.0, off, 13.8), (x, off, 13.2), (x + 3.0, off, 13.8), (x + 5.6, off, 15.6)]
        points = [(a, b + w, z + t) for t in (0, 1.1) for w in (-2.4, 2.4) for a, b, z in path]
        n = len(path)
        faces = [(2 * n + k, 2 * n + k + 1, 3 * n + k + 1, 3 * n + k) for k in range(n - 1)]
        faces += [(k, k + 1, 2 * n + k + 1, 2 * n + k) for k in range(n - 1)]
        faces += [(n + k, 3 * n + k, 3 * n + k + 1, n + k + 1) for k in range(n - 1)]
        scene.add(points, faces, "3d4144")


def slide(scene):
    """The slide: a ladder to a small deck with rails, and a chute of steel down to the west."""
    flat(scene)
    deck, w = 34.0, 6.5
    for y in (w, -w):
        for x in (14.0, 25.0):
            scene.thing(3, 1)
            scene.tube([(x, y, 0), (x, y, deck + 15)], 1.1, "4f6f86", 10)
        scene.thing(2, 1)
        scene.tube([(14.0, y, deck + 15), (25.0, y, deck + 15)], 1.1, "4f6f86", 10)
        scene.tube([(14.0, y, deck + 8), (25.0, y, deck + 8)], 0.7, "4f6f86", 8)
    scene.thing(3, 1)
    scene.box((12.5, -w - 1, deck - 1.4), (26.5, w + 1, deck), WOOD, 0.3)
    for y in (w - 1, -w + 1):
        scene.thing(2.5, 1)
        scene.tube([(35.5, y, 0), (26.0, y, deck), (26.0, y, deck + 14)], 1.0, PAINT, 8)
    for k in range(1, 7):
        t = k / 7
        scene.thing(2, 0)
        scene.tube([(35.5 - 9.5 * t, -w + 1, deck * t), (35.5 - 9.5 * t, w - 1, deck * t)], 0.8, IRON_LIGHT, 8)
    path = [(13.5, deck), (9.5, deck - 2.4), (-18.0, 8.0), (-25.0, 4.4), (-34.0, 3.6)]
    n, half = len(path), 5.4
    scene.thing(4, 1)
    points = [(x, y, z + up) for y, up in ((-half, 3.6), (-half, 0), (half, 0), (half, 3.6)) for x, z in path]
    scene.add(points, [(n + k, n + k + 1, 2 * n + k + 1, 2 * n + k) for k in range(n - 1)], STEEL_LIGHT)
    for a in (0, 2):
        scene.add(
            points, [(a * n + k, a * n + k + 1, (a + 1) * n + k + 1, (a + 1) * n + k) for k in range(n - 1)], STEEL
        )
    for y in (-half, half):
        scene.thing(2, 0)
        scene.tube([(x, y, z + 3.8) for x, z in path], 0.9, PAINT, 8)
    scene.thing(2.5, 1)
    for y in (-4.4, 4.4):
        scene.tube([(-28.0, y, 0), (-28.0, y, 4.0)], 0.9, IRON, 8)
        scene.tube([(-6.0, y, 0), (-6.0, y, 16.0)], 0.9, IRON, 8)


def sandbox(scene):
    """The sandbox: four planks with corners to sit on, sand with the prints of hands, a pail, a spade and a cake."""
    flat(scene)
    w, d, chance = 27.0, 24.0, random.Random(8)
    scene.thing(0, 1)
    scene.box((-w + 2, -d + 2, 0), (w - 2, d - 2, 3.2), SAND)
    scene.thing(0, 0)
    for _ in range(34):
        x, y = chance.uniform(-w + 6, w - 6), chance.uniform(-d + 6, d - 6)
        scene.ball(
            (x, y, 3.0),
            (chance.uniform(1.5, 4.5), chance.uniform(1.5, 3.5), 0.9),
            chance.choice((SAND_LIGHT, SAND, SAND_DARK)),
            around=10,
            down=6,
        )
    for y0, y1 in ((d - 3, d), (-d, -d + 3)):
        scene.thing(3.5, 1)
        scene.box((-w, y0, 0), (w, y1, 7.4), WOOD, 0.5)
    for x0, x1 in ((-w, -w + 3), (w - 3, w)):
        scene.thing(3.5, 1)
        scene.box((x0, -d + 3, 0), (x1, d - 3, 7.4), WOOD_DARK, 0.5)
    for sx, sy in itertools.product((-1, 1), repeat=2):
        scene.thing(3, 1)
        a, b = sx * (w + 0.6), sy * (d + 0.6)
        points = (
            [(a, b, z) for z in (7.4, 8.8)]
            + [(a - sx * 10, b, z) for z in (7.4, 8.8)]
            + [(a, b - sy * 10, z) for z in (7.4, 8.8)]
        )
        scene.add(points, [(1, 3, 5), (0, 2, 3, 1), (2, 4, 5, 3), (4, 0, 1, 5)], WOOD_LIGHT)
    scene.thing(3, 1)
    scene.turned((-9, 4, 3.4), [(2.4, 0.0), (3.4, 6.0), (3.7, 6.0), (3.7, 6.6), (3.2, 6.6), (3.0, 5.0)], "5c7f97", 16)
    scene.tube(
        [(-9 + 3.4 * math.cos(a), 4 - 1.6, 9.6 + 3.2 * math.sin(a)) for a in (math.pi * k / 8 for k in range(9))],
        0.35,
        "d8d1bf",
        6,
    )
    scene.thing(2, 1)
    scene.turned((8, 5, 3.6), [(3.6, 0.0), (2.8, 4.0), (2.4, 4.4)], SAND_DARK, 16)
    scene.thing(2, 1)
    scene.tube([(3, -9, 4.4), (10, -6, 4.9)], 0.6, PAINT, 7)
    scene.ball((12, -5.2, 4.4), (2.8, 2.0, 0.6), PAINT, around=10, down=6)


def seesaw(scene):
    """The seesaw: a plank on an iron trestle, one end down, with two handles and a seat at each end."""
    flat(scene)
    lean, half = math.radians(13), 36.0
    c, s, up = math.cos(lean), math.sin(lean), 13.0
    for sy in (1, -1):
        scene.thing(3, 1)
        scene.tube([(-6, sy * 5, 0), (0, sy * 4, up), (6, sy * 5, 0)], 1.1, IRON, 10)
    scene.tube([(0, -5, up), (0, 5, up)], 1.4, IRON_LIGHT, 10)
    put = lambda a, y, z: (a * c - z * s, y, up + 1.4 + a * s + z * c)  # noqa: E731
    scene.thing(4, 1)
    points = [put(a, y, z) for z in (0.0, 1.8) for a, y in ((-half, -3.2), (half, -3.2), (half, 3.2), (-half, 3.2))]
    scene.add(
        points, [(3, 2, 1, 0), (4, 5, 6, 7), *((k, (k + 1) % 4, 4 + (k + 1) % 4, 4 + k) for k in range(4))], WOOD_LIGHT
    )
    for sx in (-1, 1):
        scene.thing(3, 1)
        points = [
            put(sx * a, y, z)
            for z in (1.8, 3.2)
            for a, y in ((half - 8, -3.8), (half - 0.5, -3.8), (half - 0.5, 3.8), (half - 8, 3.8))
        ]
        sides = [(k, (k + 1) % 4, 4 + (k + 1) % 4, 4 + k) for k in range(4)]
        scene.add(points, [(4, 5, 6, 7), *sides], "4f6f86")
        scene.thing(2, 1)
        scene.tube([put(sx * 23, 0, 1.8), put(sx * 23, 0, 8.6)], 0.8, IRON, 8)
        scene.tube([put(sx * 23, -3.6, 8.6), put(sx * 23, 3.6, 8.6)], 0.8, IRON_LIGHT, 8)


TURNS = {"south": -TAU / 4, "east": 0.0, "north": TAU / 4, "west": TAU / 2}
THINGS = {f"bench_{way}": (lambda s, t=turn: bench(s, t)) for way, turn in TURNS.items()}
THINGS |= {"fountain": fountain, "statue": statue, "bollard": bollard, "bin": bin_, "sack": sack, "sacks": sacks}
THINGS |= {"swing": swing, "slide": slide, "sandbox": sandbox, "seesaw": seesaw}
LITTER = ("apple", "bag", "can", "cup", "newspaper")
THINGS |= {f"litter_{what}": (lambda s, w=what: litter(s, w)) for what in LITTER}
