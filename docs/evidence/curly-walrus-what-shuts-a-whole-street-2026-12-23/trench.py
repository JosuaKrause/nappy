"""The roadworks behind the barriers of a shut street, after the photos `docs/reference/street-dig-pipes-and-cables-01.jpg` and
`street-dig-fenced-01.jpg`: the street cut open from house wall to house wall, its layers in the cut, the old main and what else lies in it.

A place in the trench is (t, s, z): t along it from wall to wall, s across it, up to where the heap and the pieces of road lie, z up. So the
same trench lies across a street running up and across one running left to right. Why each thing is there: the rusty main is the one that is
dug up, the green one the new one, lying beside it as far as it is laid, and the lengths beside the trench are the rest of it. The conduits
and the cables were in the ground already; the cables are slung from the beams laid across, so that they do not hang loose."""

import math
import random
from dataclasses import dataclass

from pieces import BOARD, BOARD_DARK, BOARD_LIGHT, IRON_LIGHT, beam, blend, cone, flat, rock, turned
from street import ACROSS_CURB, ACROSS_WALL, ASPHALT, ASPHALT_LIGHT, SLAB, SLAB_DARK, SLAB_LIGHT, UP_CURB, UP_WALL, outline
from works import ladder, mound, taken_up

DEEP = 27.0
CONCRETE, CONCRETE_LIGHT, CONCRETE_DARK, GRANITE = "aaa294", "b7afa0", "978f82", "a9a49b"
SAND, SAND_LIGHT, SAND_DARK = "ad9066", "bda177", "94784f"
GRAVEL, GRAVEL_LIGHT, GRAVEL_DARK = "85827e", "9c9993", "6c6a69"
RUST, RUST_LIGHT, RUST_DARK, LIME = "8c573f", "a06a4b", "6f4335", "a8937a"
GREEN, GREEN_LIGHT, BLACK = "45705a", "55836a", "2d2b30"
CONDUIT, CONDUIT_DARK = "dcdad2", "b9bab6"
CABLES = ("d9642f", "d9642f", "3f6fa8", "e0b13e", "2d2b30", "d9642f", "2d2b30", "3f6fa8", "e0b13e", "2d2b30")
BAG, BAG_DARK, LOOP = "e6e2d8", "c9c5ba", "dd6a2c"
STONES_IN_SAND = (GRAVEL, GRAVEL_LIGHT, "b5a88f", SAND_DARK)


@dataclass(frozen=True)
class Cut:
    up: bool  # across a street running up, else across one running left to right
    s0: float
    s1: float

    @property
    def end(self):
        return (UP_WALL if self.up else ACROSS_WALL) - 1.5

    @property
    def curb(self):
        return UP_CURB if self.up else ACROSS_CURB

    def at(self, t, s, z=0.0):
        return (t, s, z) if self.up else (s, t, z)

    def way(self, turn):
        """An angle from the trench's own way, on the street."""
        return turn if self.up else math.pi / 2 - turn

    def tube(self, scene, points, radius, color, sides=14):
        scene.tube([self.at(*p) for p in points], radius, color, sides)

    def beam(self, scene, a, b, wide, thick, color):
        beam(scene, self.at(*a), self.at(*b), wide, thick, color)

    def box(self, scene, low, high, color, cut=0.0):
        scene.box(self.at(*low), self.at(*high), color, cut)


def edge(scene, chance, cut):
    """Both sides of the cut: the asphalt broken off, the pale concrete under it standing out farther, sand and stones below. At the curb its
    stone, and on the sidewalks the slabs on a thinner bed."""
    for rim, inward in ((cut.s1, -1.0), (cut.s0, 1.0)):

        def broken(t0, t1, least, most, low, high, color, line, rim=rim, inward=inward):
            ring = [(t0, rim), (t1, rim)]
            count = max(2, round((t1 - t0) / 5.0))
            ring += [(t1 + (t0 - t1) * k / count, rim + inward * chance.uniform(least, most)) for k in range(count + 1)]
            n = len(ring)
            scene.thing(*line)
            points = [cut.at(t, s, z) for z in (low, high) for t, s in ring]
            scene.add(points, [tuple(range(n))[::-1], tuple(range(n, 2 * n)), *((k, (k + 1) % n, n + (k + 1) % n, n + k) for k in range(n))], color)

        t = -cut.end
        while t < cut.end - 0.5:
            road = abs(t + 0.1) < cut.curb
            stop = next(v for v in (-cut.curb, cut.curb, cut.end) if v > t + 0.01)
            step = min(chance.uniform(15, 30), stop - t)
            if stop - t - step < 7:
                step = stop - t
            if road:
                broken(t, t + step, 0.8, 4.0, -4.2, 0.5, chance.choice((ASPHALT, ASPHALT_LIGHT, blend(ASPHALT, ASPHALT_LIGHT, 0.5))), (1.8, 1))
                broken(t, t + step, 5.0, 11.0, -13.5, -4.3, chance.choice((CONCRETE, CONCRETE_LIGHT, CONCRETE_LIGHT)), (2.2, 1))
            else:
                broken(t, t + step, 0.5, 3.5, -3.6, 0.5, chance.choice((SLAB, SLAB_LIGHT, SLAB_DARK)), (1.8, 1))
                broken(t, t + step, 3.5, 7.5, -8.5, -3.7, chance.choice((CONCRETE, CONCRETE_DARK, CONCRETE_LIGHT)), (2, 1))
            t += step
        for side in (-1, 1):  # the curb's stone, cut off with the rest
            scene.thing(2.2, 1.2)
            cut.box(scene, (side * cut.curb, rim, -16.0), (side * (cut.curb + 7.0), rim + inward * 6.0, 1.4), GRANITE, 0.6)
        count = int(2 * cut.end / 7)
        rows = ((2.5, -8.0), (4.5, -13.0), (6.0, -18.0), (8.5, -23.0), (13.0, -DEEP + 0.6))
        for (near, high), (far, low) in zip(rows, rows[1:], strict=False):
            points = [cut.at(-cut.end + 2 * cut.end * k / count, rim + inward * (d + chance.uniform(-1, 1)), z) for d, z in ((near, high), (far, low)) for k in range(count + 1)]
            scene.thing(0, 0.6)
            scene.add(points, [(k, k + 1, count + 2 + k, count + 1 + k) for k in range(count)], chance.choice((SAND, SAND_DARK, blend(SAND, GRAVEL, 0.4))))
        for _ in range(int(cut.end * 0.9)):
            share, size = chance.random(), chance.uniform(1.0, 3.0)
            scene.thing(0.8, 0.5)
            rock(scene, cut.at(chance.uniform(-cut.end + 3, cut.end - 3), rim + inward * (3.5 + 8 * share), -11.0 - 14 * share), size, chance.choice(STONES_IN_SAND), chance)
    for side in (-1, 1):  # at either end the foot of a house wall, of large stones
        for j in range(5):
            s = cut.s0 - (4 if j % 2 else 0)
            while s < cut.s1:
                a, b = max(s, cut.s0), min(s + 12, cut.s1)
                s += 12
                if b - a > 1:
                    scene.thing(1, 0.8)
                    cut.box(scene, (side * cut.end, a + 0.2, -6.0 * (j + 1) + 0.3), (side * (cut.end - 1.5), b - 0.2, -6.0 * j - 0.4), chance.choice((CONCRETE_DARK, "8a8176", "7d756c")))


def bottom(scene, chance, cut):
    """The ground at the bottom: light sand, gray gravel in patches, uneven."""
    waves = [(chance.uniform(0.02, 0.06), chance.uniform(0.03, 0.09), chance.uniform(0, 6.28)) for _ in range(4)]

    def patch(t, s):
        return sum(math.sin(a * t + b * s + p) for a, b, p in waves)

    n, m, wide = int(2 * cut.end / 6), 14, cut.s1 - cut.s0 - 14
    spots = [(-cut.end + 2 * cut.end * i / n, cut.s0 + 7 + wide * j / m) for j in range(m + 1) for i in range(n + 1)]
    points = [cut.at(t, s, -DEEP + 0.9 * math.sin(t * 0.13 + s * 0.2) + chance.uniform(-0.4, 0.4)) for t, s in spots]
    faces = {}
    for j in range(m):
        for i in range(n):
            k = j * (n + 1) + i
            value = patch(*spots[k])
            color = GRAVEL if value > 0.9 else SAND_LIGHT if value < -0.4 else SAND
            faces.setdefault(color, []).append((k, k + 1, k + n + 2, k + n + 1))
    scene.thing(0, 0)
    for color, sides in faces.items():
        scene.add(points, sides, color, True)
    for _ in range(int(cut.end * 9)):
        t, s = chance.uniform(-cut.end + 3, cut.end - 3), chance.uniform(cut.s0 + 6, cut.s1 - 6)
        stony = patch(t, s) > 0.8
        if not stony and chance.random() < 0.9:
            continue
        scene.thing(0, 0)
        rock(scene, cut.at(t, s, -DEEP + 0.5), chance.uniform(0.9, 2.0), chance.choice((GRAVEL, GRAVEL_LIGHT, GRAVEL_DARK) if stony else STONES_IN_SAND), chance)


def bolted(scene, cut, t, s, z, r, thick, color, bolts=10):
    """A flange round a pipe along the trench, with its bolts."""
    scene.thing(2.2, 1.2)
    cut.tube(scene, [(t - thick, s, z), (t + thick, s, z)], r, color, 24)
    for k in range(bolts):
        a = math.tau * (k + 0.5) / bolts
        scene.thing(0.6, 0.4)
        p, q = s + (r - 1.3) * math.cos(a), z + (r - 1.3) * math.sin(a)
        cut.tube(scene, [(t - thick - 1.4, p, q), (t + thick + 1.4, p, q)], 0.8, blend(color, "ffffff", 0.18), 6)


def old_main(scene, chance, cut, s, collars, r=9.0):
    """The thick rusty main that is dug up, in flakes of rust and lime."""
    z = -DEEP + r + 0.8
    scene.thing(3.5, 1.5)
    cut.tube(scene, [(-cut.end, s, z), (cut.end, s, z)], r, RUST, 28)
    for _ in range(int(cut.end / 4.2)):  # what flaked off or grew on it, on its upper side
        t, a, long, wide = chance.uniform(-cut.end + 8, cut.end - 8), chance.uniform(0.3, 2.9), chance.uniform(3, 11), chance.uniform(0.16, 0.42)
        ring = [(math.cos(k * math.tau / 9) * chance.uniform(0.7, 1.1), math.sin(k * math.tau / 9) * chance.uniform(0.7, 1.1)) for k in range(9)]
        points = [cut.at(t + u * long, s + (r + 0.2) * math.cos(a + v * wide), z + (r + 0.2) * math.sin(a + v * wide)) for u, v in ring]
        middle = cut.at(t, s + (r + 0.35) * math.cos(a), z + (r + 0.35) * math.sin(a))
        scene.thing(0, 0)
        scene.add([middle, *points], [(0, 1 + k, 1 + (k + 1) % 9) for k in range(9)], chance.choice((RUST_LIGHT, RUST_DARK, RUST_LIGHT, RUST_DARK, LIME)))
    for t in collars:
        bolted(scene, cut, t - 2.0, s, z, r + 3.0, 1.4, RUST_DARK, 14)
        bolted(scene, cut, t + 2.6, s, z, r + 3.0, 1.4, RUST, 14)
        scene.thing(2, 1)
        cut.tube(scene, [(t + 4, s, z), (t + 16, s, z)], r + 1.1, "4a4241", 28)


def new_main(scene, cut, s, start, stop, valve, side, apart, r=5.0):
    """The green one with its black wraps, laid on blocks, its valve of black iron and a branch off that, `apart` from it to one side. It
    ends open where it goes on tomorrow."""
    z = -DEEP + r + 4.5
    scene.thing(3, 1.4)
    cut.tube(scene, [(start, s, z), (stop, s, z)], r, GREEN, 22)
    for t in range(int(start) + 20, int(stop) - 6, 34):
        if abs(t - valve) < 16:
            continue
        scene.thing(1.6, 0.8)
        cut.tube(scene, [(t - 3.4, s, z), (t + 3.4, s, z)], r + 0.45, BLACK, 22)
        scene.thing(2, 1)
        cut.box(scene, (t + 9, s - 7, -DEEP), (t + 14, s + 7, z - r + 0.4), BOARD_DARK)
    way = 1.0 if stop < cut.end - 2 else 0.0
    if way:
        scene.thing(1.5, 0.8)
        cut.tube(scene, [(stop - 5, s, z), (stop, s, z)], r + 1.0, GREEN_LIGHT, 22)
        scene.thing(0.5, 0.5)
        cut.tube(scene, [(stop, s, z), (stop + 0.4, s, z)], r - 1.0, "1f2422", 18)
    for t in (valve - 9, valve + 9):
        bolted(scene, cut, t, s, z, r + 3.0, 1.5, BLACK, 10)
    scene.thing(3, 1.4)
    foot = cut.at(valve, s, z - 6)
    scene.turned(foot, [(7.5, 0), (8.2, 4), (8.2, 11), (6.6, 13.5)], BLACK, 24)
    scene.thing(2, 1)
    scene.turned((foot[0], foot[1], foot[2] + 13.5), [(8.8, 0), (8.8, 2.0)], blend(BLACK, "ffffff", 0.1), 24, False)
    for k in range(8):
        a = math.tau * k / 8
        scene.thing(0.6, 0.4)
        scene.turned((foot[0] + 6.8 * math.cos(a), foot[1] + 6.8 * math.sin(a), foot[2] + 15.5), [(1.1, 0), (1.1, 1.4)], IRON_LIGHT, 6, False)
    scene.thing(1.6, 0.8)
    scene.turned((foot[0], foot[1], foot[2] + 15.5), [(2.4, 0), (2.4, 3.0)], IRON_LIGHT, 6, False)
    turns = [k * math.pi / 10 for k in range(6)]
    bend = [(valve - 9 + 9 * math.cos(a), s + side * (apart - 9 + 9 * math.sin(a)), z - 1) for a in turns]
    scene.thing(2.5, 1.2)
    cut.tube(scene, [*bend, (valve - 34, s + side * apart, z - 1)], r - 0.8, GREEN, 20)
    scene.thing(1.6, 0.8)
    cut.tube(scene, [(valve - 34, s + side * apart, z - 1), (valve - 30, s + side * apart, z - 1)], r + 0.4, BLACK, 20)


def slung(scene, chance, cut, s, start, stop, beams, count=10):
    """Cables along the trench, slung by yellow ropes from the beams laid across it, and sagging between."""
    marks = [start, *beams, stop]

    def depth(t):  # into a wall at its end, and out of the ground where they are not dug free
        return -8.0 if t in beams else -15.0 if abs(t) >= cut.end else -DEEP - 5.0

    offs = [((k % 5) * 2.7 - 5.4 + chance.uniform(-0.6, 0.6), (k // 5) * 2.3) for k in range(count)]
    for k, (off, up) in enumerate(offs):
        points, sag, phase = [], chance.uniform(5.0, 8.5), chance.uniform(0, math.tau)
        for a, b in zip(marks, marks[1:], strict=False):
            first, last = (depth(v) for v in (a, b))
            for i in range(8):
                u = i / 8
                points.append((a + (b - a) * u, s + off + 1.6 * math.sin(phase + (a + (b - a) * u) * 0.035) * 4 * u * (1 - u), first + (last - first) * u + up - sag * 4 * u * (1 - u)))
        points.append((stop, s + off, depth(stop) + up))
        scene.thing(0.9, 0.7)
        cut.tube(scene, points, 1.35, CABLES[k % len(CABLES)], 8)
    for t in beams:
        ring = [(t + 0.6 * math.sin(a), s + 8.2 * math.cos(a), -1.5 + 9.4 * math.sin(a)) for a in (math.tau * k / 16 for k in range(17))]
        scene.thing(0.8, 0.5)
        cut.tube(scene, ring, 0.7, "e0b13e", 6)


def conduits(scene, chance, cut, bundles, reach, cable_s):
    """Bundles of thin white conduits out of the side of the cut, over the old main, and the cables that hang out of them."""
    for middle in bundles:
        for k in range(9):
            row, n = divmod(k, 5)
            t, z = middle + (n - 2 + row * 0.5) * 3.7, -4.6 + row * 3.0
            stop = reach + chance.uniform(-3, 3)
            scene.thing(1.2, 0.8)
            cut.tube(scene, [(t, cut.s1 + 1, z), (t, stop, z)], 1.75, CONDUIT if k % 4 else CONDUIT_DARK, 12)
            scene.thing(0, 0)
            cut.tube(scene, [(t, stop, z), (t, stop - 0.3, z)], 1.1, "57595c", 10)
            if k % 3 == 2:
                continue
            drift = chance.uniform(-12, 12)
            scene.thing(0.7, 0.5)
            cut.tube(scene, [(t + drift * u * u, stop + 2 + (cable_s - stop - 2) * u, z + 2.5 * u - 15 * u * u) for u in (0, 0.15, 0.3, 0.5, 0.7, 0.85, 1.0)], 0.75, BLACK, 7)


def shored(scene, chance, cut, start, stop):
    """Boards against the back of the cut, held by posts."""
    for j in range(3):
        color = chance.choice((BOARD, BOARD_LIGHT, blend(BOARD, BOARD_DARK, 0.5)))
        scene.thing(1.8, 1)
        cut.beam(scene, (start - chance.uniform(0, 4), cut.s1 - 12.5, -21.5 + j * 8.2), (stop + chance.uniform(0, 5), cut.s1 - 12.5, -21.5 + j * 8.2), 2.6, 7.6, color)
    for t in range(int(start) + 5, int(stop), 26):
        scene.thing(2.2, 1.2)
        cut.box(scene, (t, cut.s1 - 18.5, -DEEP), (t + 5.5, cut.s1 - 13.8, 3.5), BOARD_DARK)


def sheet(scene, chance, cut, t, s, half, z, turn, color, thick, grain=None):
    """A sheet lying over the trench: of plywood with its grain, or of steel with the holes it is lifted by."""
    ring = [turned(p, turn) for p in ((-half[0], -half[1]), (half[0], -half[1]), (half[0], half[1]), (-half[0], half[1]))]
    scene.thing(3, 1.6)

    def put(points, low, high, shade):
        outline(scene, points, low, high, shade, lambda p: cut.at(t + p[0], s + p[1], p[2]))

    put(ring, z, z + thick, color)
    top = z + thick
    if grain:
        for _ in range(9):
            u, v, long = chance.uniform(-0.8, 0.5) * half[0], chance.uniform(-0.85, 0.85) * half[1], chance.uniform(0.2, 0.7) * half[0]
            scene.thing(0, 0)
            put([turned(p, turn) for p in ((u, v), (u + long, v + 0.3), (u + long, v + 1.1), (u, v + 0.9))], top, top + 0.1, grain)
        return
    for u, v in ((-0.72, 0.0), (0.72, 0.0)):
        hole = [turned((u * half[0] + 2.2 * math.cos(a), v + 2.2 * math.sin(a)), turn) for a in (math.tau * k / 10 for k in range(10))]
        scene.thing(0, 0)
        put(hole, top, top + 0.1, "2b2729")
    for _ in range(9):
        u, v, a, b = chance.uniform(-0.8, 0.8) * half[0], chance.uniform(-0.8, 0.8) * half[1], chance.uniform(3, 7), chance.uniform(1, 2.6)
        spot = [turned((u + a * math.cos(w), v + b * math.sin(w)), turn) for w in (math.tau * k / 9 for k in range(9))]
        if all(abs(p) < half[0] - 1 and abs(q) < half[1] - 1 for p, q in (turned(p, -turn) for p in spot)):
            scene.thing(0, 0)
            put(spot, top, top + 0.05, chance.choice(("6f584e", "776f69")))


def across_it(scene, cut, beams, over=8.0):
    """Beams laid across the trench from ground to ground. `beams` are (t at the front, t at the back)."""
    for n, (a, b) in enumerate(beams):
        scene.thing(3, 1.4)
        cut.beam(scene, (a, cut.s0 - over, 3.2), (b, cut.s1 + over, 3.2), 7.0, 6.0, (BOARD, BOARD_LIGHT)[n % 2])


def bulk_bag(scene, at, turn, seed=3, half=13.5, high=21.0):
    """A big white bag of gravel for the bed of the new pipe, open, with the four orange loops a crane takes it by."""
    chance, around = random.Random(seed), 32
    corner = 0.42

    def ring(size, z, wave):
        points = []
        for k in range(around):
            a = math.tau * k / around
            c, s = math.cos(a), math.sin(a)
            u, v = (math.copysign(abs(w) ** corner, w) * size * (1 + wave * math.sin(3 * a + z)) for w in (c, s))
            x, y = turned((u, v), turn)
            points.append((at[0] + x, at[1] + y, z + wave * 14 * math.sin(2 * a + seed)))
        return points

    def skin(rings, color, line):
        scene.thing(*line)
        points = [p for r in rings for p in r]
        scene.add(points, [(j * around + k, j * around + (k + 1) % around, (j + 1) * around + (k + 1) % around, (j + 1) * around + k)
                           for j in range(len(rings) - 1) for k in range(around)], color, True)  # fmt: skip

    skin([ring(half * 0.93, 0.0, 0.0), ring(half * 1.06, 5.0, 0.01), ring(half * 1.05, 13.0, 0.015), ring(half * 0.97, high, 0.03)], BAG, (3.5, 1.5))
    skin([ring(half * 0.97, high, 0.03), ring(half * 0.86, high - 0.6, 0.03), ring(half * 0.84, high - 5, 0.02)], BAG_DARK, (0, 0.8))
    fill = ring(half * 0.86, high - 4.4, 0.0)
    scene.thing(0, 0.8)
    scene.add([(at[0], at[1], high - 1.0), *fill], [(0, 1 + k, 1 + (k + 1) % around) for k in range(around)], GRAVEL, True)
    for _ in range(60):
        u, v = turned((chance.uniform(-0.7, 0.7) * half, chance.uniform(-0.7, 0.7) * half), turn)
        scene.thing(0, 0)
        rock(scene, (at[0] + u, at[1] + v, high - 2.6), chance.uniform(0.9, 1.7), chance.choice((GRAVEL, GRAVEL_LIGHT, GRAVEL_DARK)), chance)
    for a in (0, 1, 2, 3):  # a seam down each corner and its loop, fallen outward or standing
        spot = math.pi / 4 + a * math.pi / 2
        side = (-math.sin(spot), math.cos(spot))
        r, out, top = half * 1.22, chance.uniform(1, 5), chance.uniform(5, 9)
        loop = [(r * math.cos(spot) + side[0] * 4.6 * math.cos(w) + math.cos(spot) * out * math.sin(w), r * math.sin(spot) + side[1] * 4.6 * math.cos(w) + math.sin(spot) * out * math.sin(w), high - 4 + (top + 4) * math.sin(w))
                for w in (math.pi * k / 10 for k in range(11))]  # fmt: skip
        scene.thing(1, 0.6)
        scene.tube([(at[0] + turned(p[:2], turn)[0], at[1] + turned(p[:2], turn)[1], p[2]) for p in loop], 1.25, LOOP, 8)


def lengths(scene, at, turn, long=52.0, r=5.0):
    """Three lengths of the new main that are still to be laid, on two boards."""
    for u in (-long * 0.3, long * 0.3):
        a, b = (turned((u, v), turn) for v in (-2.4 * r, 2.4 * r))
        scene.thing(2, 1)
        beam(scene, (at[0] + a[0], at[1] + a[1], 1.0), (at[0] + b[0], at[1] + b[1], 1.0), 4.0, 2.0, BOARD_DARK)
    for side, z in ((-r - 0.3, r + 2), (r + 0.3, r + 2), (0.0, r * 2.75 + 2)):

        def spot(u, side=side, z=z):
            x, y = turned((u, side), turn)
            return at[0] + x, at[1] + y, z

        scene.thing(3, 1.4)
        scene.tube([spot(-long / 2), spot(long / 2)], r, GREEN, 22)
        for u in (-long * 0.18, long * 0.22):
            scene.thing(1, 0.6)
            scene.tube([spot(u - 2.6), spot(u + 2.6)], r + 0.3, BLACK, 22)
        scene.thing(2, 1)
        scene.tube([spot(long / 2 - 5), spot(long / 2)], r + 0.9, GREEN_LIGHT, 22)
        for u, out in ((-long / 2, -0.4), (long / 2, 0.4)):
            scene.thing(0.8, 0.5)
            scene.tube([spot(u), spot(u + out)], r - 1.1, "1f2422", 20)


HEAP = (*STONES_IN_SAND, GRAVEL_LIGHT, "b9ad97")
STACK = (
    (0, 6, (28, 21), 0.12, 0.03, 0.0, 0.0, False), (3, 9, (24, 18), -0.22, 0.10, 0.6, 9.5, True), (-3, 13, (17, 13), 0.35, 0.16, 2.4, 22.0, False),
    (-17, -21, (20, 15), 0.10, 0.80, math.pi / 2 + 0.15, 0.0, True), (26, -15, (16, 13), -0.3, 0.62, math.pi / 2 + 0.7, 0.0, False, True),
)  # fmt: skip
PAIR = ((0, 0, (18, 14), 0.3, 0.05, 0.0, 0.0, False, True), (3, -8, (15, 12), -0.2, 0.55, math.pi / 2 + 0.3, 2.0, False))


def opened(scene, cut, seed):
    x, y = cut.at(cut.end + 0.5, 0.0)[:2]
    flat(scene, (-x, x, cut.s0, cut.s1) if cut.up else (cut.s0, cut.s1, -y, y))
    chance = random.Random(seed)
    edge(scene, chance, cut)
    bottom(scene, chance, cut)
    return chance


def roadworks_up(scene):
    cut = Cut(True, -54.0, 38.0)
    chance = opened(scene, cut, 8)
    old_main(scene, chance, cut, 10.0, (-62.0, 88.0))
    new_main(scene, cut, -25.0, -cut.end, 34.0, -84.0, 1, 13.0)
    conduits(scene, chance, cut, (-18.0, 8.0), 6.0, -10.0)
    shored(scene, chance, cut, -136.0, -50.0)
    slung(scene, chance, cut, -8.0, -52.0, cut.end, (-34.0, 62.0))
    across_it(scene, cut, ((-38.0, -31.0), (60.0, 66.0)))
    sheet(scene, chance, cut, -5.0, 33.0, (23.0, 15.0), 0.6, 0.06, BOARD, 1.3, BOARD_DARK)
    sheet(scene, chance, cut, 108.0, 34.0, (30.0, 21.0), 0.6, -0.05, "655d58", 1.8)
    ladder(scene, (40.0, 17.0, -26.0), (46.0, 41.0, 24.0))
    mound(scene, (-98.0, 74.0), (42.0, 30.0), 29.0, SAND, 21, HEAP, 90)
    taken_up(scene, (-12.0, 84.0), STACK, 5)
    taken_up(scene, (44.0, 76.0), PAIR, 4, 5)
    lengths(scene, (108.0, 74.0), 0.1)
    bulk_bag(scene, (106.0, 108.0), 0.25)
    for x, y in ((-122.0, -66.0), (-78.0, -68.0), (-26.0, -67.0), (18.0, -68.0), (76.0, -66.0), (118.0, -68.0)):
        cone(scene, (x, y))


def roadworks_across(scene):
    cut = Cut(False, -34.0, 32.0)
    chance = opened(scene, cut, 8)
    old_main(scene, chance, cut, 9.0, (-88.0, 118.0))
    new_main(scene, cut, -12.0, 12.0, cut.end, 120.0, -1, 10.0)
    conduits(scene, chance, cut, (18.0, 44.0), 4.0, -8.0)
    shored(scene, chance, cut, 84.0, 180.0)
    slung(scene, chance, cut, -8.0, -cut.end, 66.0, (-74.0, 0.0))
    across_it(scene, cut, ((-78.0, -70.0), (4.0, -4.0), (72.0, 72.0)))
    sheet(scene, chance, cut, 31.0, 27.0, (23.0, 16.0), 0.6, 0.06, BOARD, 1.3, BOARD_DARK)
    sheet(scene, chance, cut, -128.0, 28.0, (34.0, 20.0), 0.6, -0.05, "655d58", 1.8)
    ladder(scene, (-15.0, -36.0, -26.0), (-34.5, -31.0, 24.0))
    mound(scene, (76.0, 42.0), (36.0, 32.0), 29.0, SAND, 21, HEAP, 90)
    taken_up(scene, (76.0, -38.0), STACK, 5)
    lengths(scene, (68.0, -134.0), math.pi / 2 + 0.06, 62.0)
    bulk_bag(scene, (112.0, 140.0), 0.25)
    for y in (166.0, 124.0, 80.0, 32.0, -66.0, -112.0, -158.0):  # the sign stands in the gap
        cone(scene, (-50.0 + 2 * math.sin(y), y))


THINGS = {"roadworks_up": roadworks_up, "roadworks_across": roadworks_across}
