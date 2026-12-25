"""The burst water main: the road broken open and heaved up round the hole, the water that comes up out of it in gushes, and the sheet of it
from house wall to house wall. It moves: `LOOP` pictures of 50 ms and round again.

Every drop flies a path of its own that ends where it began a loop later, and the rings on the sheet run out from the hole, so the last
picture leads into the first."""

import math
import random

from drawing import S as SHARE
from pieces import barricade, blend, cone, flat
from street import ACROSS_CURB, ACROSS_WALL, ASPHALT, ASPHALT_DARK, ASPHALT_LIGHT, UP_CURB, UP_WALL, crumbs, slab
from works import LOW

LOOP = 24
DEEP, WATER, WATER_LIGHT, FOAM, WHITE = "3f6170", "567f8f", "7fa6b1", "c4dadd", "eef6f5"
GUSHES = 3  # to a loop


def edge(a, half, square, seed, t):
    """The rim of the sheet at the angle `a`, straight along the walls it runs against."""
    c, s = math.cos(a), math.sin(a)
    r = 1.0 / (abs(c / half[0]) ** square + abs(s / half[1]) ** square) ** (1 / square)
    wave = 1 + 0.035 * math.sin(5 * a + seed) + 0.03 * math.sin(9 * a + 2 * seed) + 0.008 * math.sin(math.tau * t + 3 * a)
    return r * wave


def sheet(scene, up, t):
    """The water on the ground: darker where it is deep, its rim a line of foam, rings of light on it."""
    wall = UP_WALL if up else ACROSS_WALL
    half = (wall + 14, 92.0) if up else (82.0, wall + 22)
    n = 96

    def ring(share, z, a0=0.0, a1=math.tau, m=n):
        out = []
        for k in range(m + (a1 - a0 < math.tau)):
            a = a0 + (a1 - a0) * k / m
            r = edge(a, half, 3.0, 1.7, t) * share
            x, y = r * math.cos(a), r * math.sin(a)
            x, y = (max(min(x, wall), -wall), y) if up else (x, max(min(y, wall), -wall))
            out.append((x, y, z))
        return out

    for share, z, color in ((1.0, 0.25, WATER_LIGHT), (0.965, 0.35, WATER), (0.55, 0.45, blend(WATER, DEEP, 0.5)), (0.36, 0.5, DEEP)):
        scene.thing(0, 0)
        scene.add(ring(share, z), [tuple(range(n))], color)
    chance = random.Random(4)
    for k in range(6):  # the rings, broken into arcs
        share = ((k + (t * GUSHES) % 1.0) / 6) ** 0.85
        if share < 0.2:
            continue
        scene.thing(0, 0)
        for arc in range(7):  # none over another, or both turn dark
            a0, long = math.tau * (arc + chance.uniform(0, 0.3)) / 7, math.tau / 7 * chance.uniform(0.25, 0.68)
            wide = 0.018 * (1.15 - share)
            inner, outer = ring(share * 0.95 - wide, 1.0, a0, a0 + long, 12), ring(share * 0.95 + wide, 1.0, a0, a0 + long, 12)
            points = [*inner, *outer]
            scene.add(points, [(13 + i, 13 + i + 1, i + 1, i) for i in range(12)], FOAM if share < 0.6 else WATER_LIGHT)


def gush(scene, t):
    """The water in the air: a thick stem that swells and sinks, and drops thrown off it."""
    beat = 0.5 + 0.5 * math.sin(math.tau * GUSHES * t)
    high = 66.0 + 13.0 * beat
    chance = random.Random(11)
    scene.thing(3, 1)
    sides, steps = 22, 16
    for tone, share, turn, lift in ((WATER_LIGHT, 1.0, 0.0, 0.0), (WHITE, 1.05, 0.4, 0.0), (FOAM, 1.04, 2.2, 0.0)):
        points = []
        for j in range(steps + 1):
            u = j / steps
            r = (10.5 - 3.0 * u + 9.0 * max(0.0, u - 0.62) ** 1.2) * share
            r *= 1 + 0.10 * math.sin(math.tau * (2.2 * u - GUSHES * 2 * t))
            for i in range(sides):
                a = math.tau * i / sides
                ripple = 1 + 0.09 * math.sin(4 * a + 9 * u - math.tau * GUSHES * t)
                points.append((r * ripple * math.cos(a), r * ripple * math.sin(a), -3 + high * u + lift))
        faces = [(j * sides + i, j * sides + (i + 1) % sides, (j + 1) * sides + (i + 1) % sides, (j + 1) * sides + i)
                 for j in range(steps) for i in range(sides)]  # fmt: skip
        if share == 1.0:
            scene.add(points, [*faces, tuple(range(steps * sides, (steps + 1) * sides))], tone, True)
        else:  # streaks that climb it
            shown = [f for n, f in enumerate(faces) if ((n % sides) * 3 + n // sides + int(turn * 5) - int(t * LOOP)) % 24 in (0, 1, 2)]
            scene.add(points, shown, tone, True)
    # the crown of it, and what falls back
    for n in range(230):
        a, far, born = chance.uniform(0, math.tau), chance.uniform(8, 62) * (0.6 + 0.4 * chance.random()), chance.random()
        size, tone = chance.uniform(1.2, 4.6), chance.choice((WATER_LIGHT, WATER_LIGHT, FOAM, FOAM, WHITE, WATER))
        turns = chance.choice((2, 3))  # flights to a loop
        s = (t * turns + born) % 1.0
        top = 60.0 + 26.0 * chance.random() + 8.0 * math.sin(math.tau * GUSHES * (t - s / turns))
        rise = 4 * s * (1 - s) if s > 0.5 else 0.72 + 0.28 * (4 * s * (1 - s))
        z = top * rise
        if z < size * 0.6:
            continue
        x, y = far * s * math.cos(a), far * s * math.sin(a)
        scene.thing(1.5 if size > 3 else 0.8, 0.4)
        scene.ball((x, y, z), (size * (1 - 0.35 * s), size * (1 - 0.35 * s), size * (1.35 - 0.3 * s)), tone, around=9, down=6)
    for n in range(26):  # where it lands
        a, far = chance.uniform(0, math.tau), chance.uniform(20, 62)
        s = (t * 3 + chance.random()) % 1.0
        x, y, r = far * math.cos(a), far * math.sin(a), 1.5 + 6.0 * s
        scene.thing(0, 0)
        points = [(x + q * math.cos(b), y + q * math.sin(b), 0.8) for q in (r, r - 1.5 * (1 - s) - 0.2) for b in (math.tau * k / 14 for k in range(14))]
        scene.add(points, [(k, (k + 1) % 14, 14 + (k + 1) % 14, 14 + k) for k in range(14)], WHITE if s < 0.5 else FOAM)


def broken_road(scene):
    """The road round the hole, its pieces pushed up by the water, their high sides toward it."""
    chance = random.Random(17)
    for ring, (count, out, lean) in enumerate(((9, 27.0, 0.62), (12, 47.0, 0.30))):
        for k in range(count):
            a = math.tau * (k + chance.uniform(-0.2, 0.2)) / count
            half = (chance.uniform(10, 14), chance.uniform(9, 13))
            color = chance.choice((ASPHALT_LIGHT, ASPHALT, blend(ASPHALT, ASPHALT_DARK, 0.4)))
            slab(scene, chance, (out * math.cos(a), out * math.sin(a)), half, a + chance.uniform(-0.4, 0.4), lean * chance.uniform(0.75, 1.25), a + math.pi,
                 color, 5.5 - ring, -3.0, chance.choice((0.4, 0.55, 0.3)))  # fmt: skip
    spots = [(r * math.cos(a), r * math.sin(a)) for a, r in ((chance.uniform(0, math.tau), chance.uniform(40, 74)) for _ in range(46))]
    crumbs(scene, chance, spots, (ASPHALT_LIGHT, ASPHALT, ASPHALT_DARK), (1.2, 3.6))


def burst(scene, up, t):
    flat(scene)
    sheet(scene, up, t)
    broken_road(scene)
    gush(scene, t)
    if up:
        for side in (-1, 1):
            a, b = sorted((side * (UP_CURB + 3), side * (UP_WALL - 1)))
            barricade(scene, (a, -4.0), (b, -4.0), LOW, (0.1, 0.9))
        for x in (-46.0, 46.0):
            cone(scene, (x, -58.0))
        return
    for side in (-1, 1):  # at an angle, or they would be seen from their ends
        low, high = sorted((side * (ACROSS_CURB + 4), side * (ACROSS_WALL - 2)))
        middle = (low + high) / 2
        barricade(scene, (-15.0, low), (15.0, middle - 1), LOW, (0.5,))
        barricade(scene, (15.0, middle + 1), (-15.0, high), LOW, (0.5,))
    for y in (-46.0, 46.0):
        cone(scene, (-60.0, y))


MOVING = {"burst_main_up": lambda scene, t: burst(scene, True, t), "burst_main_across": lambda scene, t: burst(scene, False, t)}
assert SHARE < 1
