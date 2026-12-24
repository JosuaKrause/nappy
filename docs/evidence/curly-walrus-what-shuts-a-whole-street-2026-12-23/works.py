"""The barriers at the two ends of a shut street, with their sign, and the roadworks between them.

The barriers are the barricades of the dug-up sidewalk (`pieces.py`), a higher one of three boards on the road, side by side from house
wall to house wall. On a street running up they stand in a line. On one running across a line of them would be seen from its end, as a
stroke with no stripes, so there they stand in a zigzag, each at an angle to whoever looks."""

import math
import random

from pieces import C, IRON, IRON_LIGHT, PIPE, PIPE_LIGHT, STONES, S, barricade, beam, blend, cone, flat, rock, turned
from street import (
    ACROSS_CURB, ACROSS_WALL, ASPHALT, ASPHALT_DARK, ASPHALT_LIGHT, EARTH, EARTH_DARK, EARTH_LIGHT, SLAB, SLAB_DARK, SLAB_LIGHT, UP_CURB, UP_WALL, crumbs, slab,
)  # fmt: skip

HIGH, LOW = 39.0, 28.0  # on the road and on a sidewalk
LETTERS = {
    "R": ("110", "101", "110", "101", "101"), "O": ("111", "101", "101", "101", "111"), "A": ("010", "101", "111", "101", "101"),
    "D": ("110", "101", "101", "101", "110"), "C": ("111", "100", "100", "100", "111"), "L": ("100", "100", "100", "100", "111"),
    "S": ("111", "100", "111", "001", "111"), "E": ("111", "100", "110", "100", "111"),
}  # fmt: skip


def sign(scene, at, turn=0.0, back=False):
    """The white plate that says that the road is closed, on two posts. A letter is three pixels wide and five high. `back` shows it from
    behind, as whoever comes from above sees it."""
    row = 1.0 / C

    def put(u, v, z):
        p, q = turned((u, v), turn)
        return at[0] + p, at[1] + q, z

    def plate(u0, u1, z0, z1, v0, v1, color):
        points = [put(u, v, z) for z in (z0, z1) for u, v in ((u0, v0), (u1, v0), (u1, v1), (u0, v1))]
        scene.add(points, [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], color)

    for u in (-9.0, 9.0):
        scene.thing(2.5, 1)
        plate(u - 1.2, u + 1.2, 0.0, 40.0, 0.6, 2.6, IRON_LIGHT)
        plate(u - 1.6, u + 1.6, 0.0, 1.6, -9.0, 11.0, IRON)
    low, high = 40.0, 40.0 + 17 * row
    scene.thing(4, 1)
    plate(-15.0, 15.0, low, high, 0.0, 0.8, "9aa09f" if back else "2f2c30")
    if back:
        for z in (low + 5, high - 5):
            scene.thing(1, 1)
            plate(-14.0, 14.0, z - 0.8, z + 0.8, 0.8, 1.4, IRON_LIGHT)
        return
    scene.thing(0, 0)
    plate(-14.0, 14.0, low + row, high - row, -0.3, 0.0, "f4f1e8")
    for n, word in enumerate(("ROAD", "CLOSED")):
        top, left = high - (3 + 7 * n) * row, -len(word) * 2.0
        for k, letter in enumerate(word):
            for j, line in enumerate(LETTERS[letter]):
                for i, on in enumerate(line):
                    if on == "1":
                        u, z = left + k * 4 + i, top - (j + 1) * row
                        plate(u, u + 1.0, z, z + row, -0.6, -0.3, "242126")


def barrier_up(scene, back=False):
    """Across a street running up, `back` the one at its upper end."""
    flat(scene)
    out = 1.0 if back else -1.0
    for a, b in ((-UP_WALL + 1, -UP_CURB - 1), (UP_CURB + 1, UP_WALL - 1)):
        barricade(scene, (a, 0.0), (b, 0.0), LOW, (0.1, 0.9))
    for a, b, lamp in ((-UP_CURB + 1, -1.0, 0.08), (1.0, UP_CURB - 1, 0.92)):
        barricade(scene, (a, 0.0), (b, 0.0), HIGH, (lamp,), 3)
    sign(scene, (0.0, out * 9.0), 0.0, back)


def barrier_across(scene):
    """Across a street running left to right, the same at either end."""
    flat(scene)
    count = 8
    long = 2 * (ACROSS_WALL - 1.5) / count
    for n in range(count):
        y = -ACROSS_WALL + 1.5 + n * long
        x = -14.0 if n % 2 else 14.0
        road = abs(y + long / 2) < ACROSS_CURB
        gap = 1.0
        barricade(scene, (x, y + gap), (-x, y + long - gap), HIGH if road else LOW, (0.5,) if n % 2 else (), 3 if road else 2)
    sign(scene, (-20.0, -22.0), math.radians(-24.0))


def barrier_across_straight(scene):
    """The same barricades in one straight line, as a crew sets them up: seen from its end."""
    flat(scene)
    count, gap = 8, 1.0
    long = 2 * (ACROSS_WALL - 1.5) / count
    for n in range(count):
        y = -ACROSS_WALL + 1.5 + n * long
        road = abs(y + long / 2) < ACROSS_CURB
        barricade(scene, (0.0, y + gap), (0.0, y + long - gap), HIGH if road else LOW, (0.12, 0.88), 3 if road else 2)
    sign(scene, (-20.0, -22.0), math.radians(-24.0))


def barrier_across_slats(scene, turn=22.0, over=9.0):
    """The same barricades one behind the other, each turned by `turn` degrees out of the row, and each reaching `over` past the next one's
    beginning, so that nobody gets through between two."""
    flat(scene)
    count = 8
    step = (2 * (ACROSS_WALL - 1.5) - over) / count
    x = (step + over) / 2 * math.tan(math.radians(turn))
    for n in range(count):
        y = -ACROSS_WALL + 1.5 + n * step
        road = abs(y + step / 2) < ACROSS_CURB
        barricade(scene, (-x, y), (x, y + step + over), HIGH if road else LOW, (0.5,) if n % 2 else (), 3 if road else 2)
    sign(scene, (-20.0, -22.0), math.radians(-24.0))


def ditch(scene, box, paved, seed=8, deep=22.0):
    """A trench with a main in it. `paved` says the colors of the ground broken off at a place (x, y)."""
    x0, x1, y0, y1 = box
    chance = random.Random(seed)
    corners = [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
    layers = ((0.0, -4.0, ASPHALT_DARK), (-4.0, -9.0, blend(EARTH_LIGHT, "b8a888", 0.4)), (-9.0, -15.0, EARTH), (-15.0, -deep, EARTH_DARK))
    sides = list(zip(corners, [*corners[1:], corners[0]], strict=True))
    for (ax, ay), (bx, by) in sides:
        for high, low, color in layers:
            scene.thing(0, 0)
            scene.add([(ax, ay, low), (bx, by, low), (bx, by, high), (ax, ay, high)], [(0, 1, 2, 3)], color)
    scene.thing(0, 1)
    scene.add([(x, y, -deep) for x, y in corners], [(0, 1, 2, 3)], blend(EARTH_DARK, EARTH, 0.4))
    for _ in range(110):
        size = chance.uniform(1.2, 3.0)
        scene.thing(1, 0.5)
        rock(scene, (chance.uniform(x0 + 3, x1 - 3), chance.uniform(y0 + 3, y1 - 3), -deep + size * 0.3), size, chance.choice((EARTH, EARTH_LIGHT, "8d8069")), chance)
    level = x1 - x0 > y1 - y0
    middle, first, last = ((y0 + y1) / 2 + 5.0, x0, x1) if level else ((x0 + x1) / 2 - 3.0, y0, y1)

    def on(t, z=-12.0):
        return (t, middle, z) if level else (middle, t, z)

    scene.thing(3.5, 1.5)
    scene.tube([on(first - 1), on(last + 1)], 6.4, "5f7682", 22)
    for t in range(int(first) + 26, int(last) - 10, 62):
        scene.thing(2.5, 1)
        scene.tube([on(t - 2.4), on(t + 2.4)], 8.2, IRON_LIGHT, 22)
    for (ax, ay), (bx, by) in sides:
        long = math.dist((ax, ay), (bx, by))
        ux, uy = (bx - ax) / long, (by - ay) / long
        at = 0.0
        while at < long - 1.0:
            step = min(chance.uniform(6.0, 14.0), long - at)
            inside = [chance.uniform(0.4, 4.8) for _ in range(3)]
            ring = [(at, -3.0), (at + step, -3.0), (at + step, inside[0]), (at + step * 0.55, inside[1]), (at, inside[2])]
            points = [(ax + ux * u - uy * v, ay + uy * u + ux * v, z) for z in (-3.4, 0.6) for u, v in ring]
            faces = [tuple(range(5))[::-1], tuple(range(5, 10)), *((k, (k + 1) % 5, 5 + (k + 1) % 5, 5 + k) for k in range(5))]
            scene.thing(1.5, 1)
            scene.add(points, faces, chance.choice(paved(ax + ux * (at + step / 2), ay + uy * (at + step / 2))))
            at += step


def mound(scene, at, half, high, color, seed, bits, count, sizes=(1.0, 3.4), rough=0.5, line=(4, 2)):
    """A heap on the ground with loose lumps on it."""
    chance = random.Random(seed)
    waves = [(chance.uniform(2, 5), chance.uniform(2, 5), chance.uniform(0, 6.28), chance.uniform(0.06, 0.13)) for _ in range(5)]
    n, m = 22, 34

    def up(u, v):
        r = min((abs(u) ** 2.3 + abs(v) ** 2.6) ** 0.5, 1.0)
        return high * (1 - r) ** 0.75 * (1 + sum(w * math.sin(a * u + b * v + p) for a, b, p, w in waves))

    def edge(a):
        return 1.0 + 0.07 * math.sin(3 * a + seed) + 0.05 * math.sin(7 * a + seed)

    points = [(at[0], at[1], up(0, 0))]
    for j in range(1, n + 1):
        for i in range(m):
            a = math.tau * i / m
            u, v = math.cos(a) * j / n, math.sin(a) * j / n
            z = up(u, v) + chance.uniform(-rough, rough) if j < n else 0.0
            points.append((at[0] + u * half[0] * edge(a), at[1] + v * half[1] * edge(a), max(z, 0.0)))
    faces = [(0, 1 + i, 1 + (i + 1) % m) for i in range(m)]
    faces += [(1 + j * m + i, 1 + (j + 1) * m + i, 1 + (j + 1) * m + (i + 1) % m, 1 + j * m + (i + 1) % m) for j in range(n - 1) for i in range(m)]
    scene.thing(*line)
    scene.add(points, faces, color, True)
    for _ in range(count):
        a, r, size = chance.uniform(0, math.tau), chance.uniform(0, 1.0) ** 0.6, chance.uniform(*sizes)
        u, v = r * math.cos(a), r * math.sin(a)
        scene.thing(1, 0.6)
        rock(scene, (at[0] + u * half[0], at[1] + v * half[1], up(u, v) + size * 0.15), size, chance.choice(bits), chance)
    return up


def pipes(scene, at, turn, long=52.0, r=5.6):
    """Three lengths of the new main, wedged."""
    for side, z in ((-r - 0.3, r), (r + 0.3, r), (0.0, r * 2.75)):
        a, b = (turned((u, side), turn) for u in (-long / 2, long / 2))
        ends = [(at[0] + a[0], at[1] + a[1], z), (at[0] + b[0], at[1] + b[1], z)]
        scene.thing(3.5, 1.5)
        scene.tube(ends, r, PIPE, 22)
        for t, out in ((0.0, -0.4), (1.0, 0.4)):
            x, y = (p + (q - p) * t for p, q in zip(ends[0][:2], ends[1][:2], strict=True))
            w = turned((out, 0.0), turn)
            scene.thing(1.5, 0.5)
            scene.tube([(x, y, z), (x + w[0], y + w[1], z)], r * 0.76, "2a2c30", 22)
        collar = turned((long / 2 - 5.0, side), turn), turned((long / 2, side), turn)
        scene.thing(2.5, 1)
        scene.tube([(at[0] + p[0], at[1] + p[1], z) for p in collar], r * 1.16, PIPE_LIGHT, 22)


def paved_up(x, _y):
    return (ASPHALT, ASPHALT_LIGHT, ASPHALT_LIGHT) if abs(x) < UP_CURB else (SLAB, SLAB_LIGHT, SLAB_DARK)


def paved_across(_x, y):
    return (ASPHALT, ASPHALT_LIGHT, ASPHALT_LIGHT) if abs(y) < ACROSS_CURB else (SLAB, SLAB_LIGHT, SLAB_DARK)


SOIL, ROAD = (EARTH_LIGHT, EARTH_LIGHT, EARTH_DARK, "b0a591"), (ASPHALT_LIGHT, ASPHALT, ASPHALT_DARK, STONES[1])


def taken_up(scene, spots, color, seed):
    """Pieces of the road's surface, stacked as the breaker left them."""
    chance = random.Random(seed)
    for n, (x, y) in enumerate(spots):
        for k in range(3):
            slab(scene, chance, (x + chance.uniform(-3, 3), y + chance.uniform(-3, 3)), (chance.uniform(9, 13), chance.uniform(8, 11)), chance.uniform(-0.5, 0.5) + n,
                 chance.uniform(0.02, 0.22), chance.uniform(0, 6.2), chance.choice(color), 4.0, 4.2 * k, 0.45)  # fmt: skip


def roadworks_up(scene):
    box = (-UP_WALL + 2, UP_WALL - 2, -26.0, 22.0)
    flat(scene, box)
    ditch(scene, box, paved_up)
    mound(scene, (-100.0, 58.0), (42.0, 32.0), 32.0, EARTH, 21, SOIL, 80)
    mound(scene, (-18.0, 56.0), (42.0, 29.0), 22.0, ASPHALT, 5, ROAD, 110, (1.6, 5.0))
    taken_up(scene, ((44.0, 46.0), (52.0, 72.0)), (ASPHALT_LIGHT, ASPHALT), 4)
    pipes(scene, (106.0, 50.0), 0.12)
    for x, y in ((-122.0, -40.0), (-78.0, -42.0), (-30.0, -41.0), (18.0, -42.0), (66.0, -40.0), (114.0, -42.0)):
        cone(scene, (x, y))
    ladder(scene, (74.0, 14.0, -21.0), (80.0, 32.0, 24.0))


def roadworks_across(scene):
    box = (-26.0, 24.0, -ACROSS_WALL + 2, ACROSS_WALL - 2)
    flat(scene, box)
    ditch(scene, box, paved_across)
    mound(scene, (60.0, 142.0), (34.0, 40.0), 32.0, EARTH, 21, SOIL, 80)
    mound(scene, (62.0, 20.0), (35.0, 46.0), 22.0, ASPHALT, 5, ROAD, 110, (1.6, 5.0))
    taken_up(scene, ((48.0, -52.0), (74.0, -46.0)), (ASPHALT_LIGHT, ASPHALT), 4)
    pipes(scene, (58.0, -134.0), math.pi / 2 + 0.06, 62.0)
    for y in (166.0, 120.0, 72.0, 24.0, -24.0, -72.0, -118.0, -160.0):
        cone(scene, (-42.0 + 3 * math.sin(y), y))
    ladder(scene, (-14.0, 52.0, -21.0), (-34.0, 58.0, 24.0))


def ladder(scene, foot, head):
    way = math.atan2(head[1] - foot[1], head[0] - foot[0]) + math.pi / 2
    side = (math.cos(way) * 5.0, math.sin(way) * 5.0)
    rails = [[(p[0] + k * side[0], p[1] + k * side[1], p[2]) for p in (foot, head)] for k in (-1, 1)]
    for a, b in rails:
        scene.thing(2.5, 1)
        scene.tube([a, b], 1.1, "e8b64a", 8)
    for n in range(1, 11):
        a, b = (tuple(p + (q - p) * n / 11 for p, q in zip(*rail, strict=True)) for rail in rails)
        scene.thing(1.5, 0.5)
        scene.tube([a, b], 0.8, "e8b64a", 7)


THINGS = {"barrier_up_near": barrier_up, "barrier_up_far": lambda scene: barrier_up(scene, True), "barrier_across_near": barrier_across,
          "barrier_across_far": barrier_across, "barrier_across_straight": barrier_across_straight,
          "barrier_across_slats": barrier_across_slats, "roadworks_up": roadworks_up, "roadworks_across": roadworks_across}  # fmt: skip
assert S < C and beam and crumbs
