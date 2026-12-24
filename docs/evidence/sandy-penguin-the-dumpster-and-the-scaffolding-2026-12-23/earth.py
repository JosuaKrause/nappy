"""The earth the digger moves: the loose bank he digs in, the clump each shovelful is, its flight and its place on the heap.

A clump is one body from the moment it breaks loose. It lies in the bank over the blade, comes up on it, flies as anything thrown does,
lies on the heap, and at last slides down it and into it while he rests. It is never made larger or smaller. What it leaves is a dent in the
bank, which loose earth fills again during the same rest, so that the round ends as it began. The bank is his and no part of the site's own
picture: with nobody there, nothing is dug.
"""

import math
import random
from dataclasses import dataclass

from digging import DEEP, EARTH, EARTH_DARK, heap_at
from mathutils import Matrix, Vector
from pieces import blend, rock

LOOSE, FRESH = blend(EARTH_DARK, EARTH, 0.65), "5c4230"
FALLS = 245.0 * 0.05**2  # what a thing thrown loses of its rise in each 50 ms, in units: 9.8 m/s² at 4 cm a unit
CLUMP = (4.2, 3.2, 2.4)  # half of its size along the blade, across it and over it
ON_BLADE = Vector((4.7, 0.0, 2.2))  # its middle from the blade's upper edge
DENT = 5.2
SLIDES, SINKS = 5.0, 4.6  # how far down the heap it slides at last, and how far into it


@dataclass(frozen=True)
class Shovelful:
    """When a clump breaks loose, leaves the blade and lands, when it and its dent begin and end to go, in pictures of 50 ms, and where."""

    breaks: int
    out: int  # the dent is as deep as it gets
    leaves: int
    lands: int
    settles: tuple
    fills: tuple
    dug: tuple  # x, y on the street
    to: tuple


def smooth(t):
    t = min(max(t, 0.0), 1.0)
    return t * t * (3.0 - 2.0 * t)


def lumpy(seed, radii, flat=0.35):
    """The points of a broken lump round (0, 0, 0), its lower side pressed level, and its faces."""
    chance, around, points = random.Random(seed), 9, []
    rings = (-0.75, -0.3, 0.2, 0.62, 0.92)
    for h in rings:
        for k in range(around):
            a, r = math.tau * k / around, math.sqrt(1 - h * h) * chance.uniform(0.86, 1.12)
            points.append((r * math.cos(a) * radii[0], r * math.sin(a) * radii[1], max(h * chance.uniform(0.9, 1.1), -1 + flat) * radii[2]))
    faces = [(j * around + k, j * around + (k + 1) % around, (j + 1) * around + (k + 1) % around, (j + 1) * around + k)
             for j in range(len(rings) - 1) for k in range(around)]  # fmt: skip
    return points, [*faces, tuple(range(around))[::-1], tuple(range((len(rings) - 1) * around, len(rings) * around))]


def placed(scene, points, faces, to, color):
    scene.add([tuple(to @ Vector(p)) for p in points], faces, color)


def bank_at(site, x, y, dents=()):
    """How high the loose earth lies on the trench's bottom, with `dents` of (x, y, how much of one) in it."""
    bx, by, wide, deep, high = site.bank
    r = math.hypot((x - bx) / wide, (y - by) / deep)
    z = high * (1.0 - smooth((r - 0.25) / 0.75)) * (1.0 + 0.10 * math.sin(0.9 * x + 0.4 * y) + 0.07 * math.sin(0.5 * x - 1.1 * y))
    for dx, dy, share in dents:
        off = math.hypot(x - dx, y - dy) / DENT
        z -= share * 5.4 * (1.0 - smooth(off)) if off < 1 else 0.0
    return max(z, -0.3)


def bank(scene, site, dents):
    bx, by, wide, deep, _high = site.bank
    x0, x1, y0, y1 = site.trench
    n = 44
    xs = [min(max(bx - wide + 2 * wide * k / n, x0), x1) for k in range(n + 1)]
    ys = [min(max(by - deep + 2 * deep * k / n, y0), y1) for k in range(n + 1)]
    points = [(x, y, bank_at(site, x, y, dents) - DEEP) for y in ys for x in xs]
    faces = [(j * (n + 1) + i, j * (n + 1) + i + 1, (j + 1) * (n + 1) + i + 1, (j + 1) * (n + 1) + i) for j in range(n) for i in range(n)]
    def fresh(face):  # what a shovelful laid bare is damp and dark, until loose earth has slid over it
        x, y, z = (sum(points[k][n] for k in face) / 4 for n in range(3))
        return bank_at(site, x, y) - DEEP - z > 1.1

    scene.thing(0, 0)
    scene.add(points, [face for face in faces if not fresh(face)], LOOSE, True)
    scene.add(points, [face for face in faces if fresh(face)], FRESH, True)
    chance = random.Random(17)
    for _ in range(20):
        a, r, size = chance.uniform(0, math.tau), chance.uniform(0.2, 0.95), chance.uniform(0.7, 1.7)
        x, y = bx + r * wide * math.cos(a), by + r * deep * math.sin(a)
        color = chance.choice((EARTH, FRESH, "a08a70"))
        if x0 + 2 < x < x1 - 2 and y0 + 2 < y < y1 - 2:
            scene.thing(0.6, 0.4)
            rock(scene, (x, y, bank_at(site, x, y, dents) - DEEP + 0.1), size, color, chance)


def lying(site, x, y, turn):
    """The place of a clump that lies on the heap at (x, y), leaning as the heap does there."""
    z = heap_at(site.heap, x, y)
    slope = Vector((heap_at(site.heap, x + 1, y) - z, heap_at(site.heap, x, y + 1) - z))
    up = Vector((-slope.x, -slope.y, 1.0)).normalized()
    ahead = Vector((math.cos(turn), math.sin(turn), 0.0))
    ahead = (ahead - up * ahead.dot(up)).normalized()
    to = Matrix((ahead, up.cross(ahead), up)).transposed().to_4x4()
    return Matrix.Translation(Vector((x, y, z)) + up * 0.9) @ to, slope


def clump_at(site, one, n, blade, turn):
    """Where a clump is at picture `n`, or nothing before it breaks loose and after the heap has it. `blade(n)` is the blade's place."""
    if n < one.breaks or n >= one.settles[1]:
        return None
    if n <= one.leaves:
        return blade(n) @ Matrix.Translation(ON_BLADE)
    rest, slope = lying(site, *one.to, turn)
    if n >= one.lands:
        gone = smooth((n - one.settles[0]) / (one.settles[1] - one.settles[0]))
        if gone > 0:
            down = -slope.normalized() * SLIDES * gone
            rest, _ = lying(site, one.to[0] + down.x, one.to[1] + down.y, turn)
        return Matrix.Translation((0.0, 0.0, -SINKS * gone)) @ rest
    start, long, t = blade(one.leaves) @ Matrix.Translation(ON_BLADE), one.lands - one.leaves, n - one.leaves
    a, b = start.to_translation(), rest.to_translation()
    at = a.lerp(b, t / long)
    at.z += 0.5 * FALLS * t * (long - t)
    return Matrix.Translation(at) @ start.to_quaternion().slerp(rest.to_quaternion(), t / long).to_matrix().to_4x4()


CRUMBS = ((3.0, 1.9, 1.5, 1.1), (-3.4, -1.2, 1.4, 1.3), (0.6, -2.6, 1.9, 0.9), (3.9, -0.8, 0.9, 1.0))  # on the clump, and how large
SPREAD = ((6.5, 2.0), (-5.0, 4.5), (1.5, -6.5), (7.5, -3.5))  # where each comes down, from where the clump does


def crumb_at(site, one, n, blade, turn, k):
    """The same for the crumbs that lie on a clump: they come off it in the air and go their own ways."""
    whole = clump_at(site, one, n, blade, turn)
    if whole is None:
        return None
    on = Vector(CRUMBS[k][:3])
    if n <= one.leaves:
        return whole @ on
    x, y = one.to[0] + SPREAD[k][0], one.to[1] + SPREAD[k][1]
    end = Vector((x, y, max(heap_at(site.heap, x, y), 0.0) + 0.5))
    late = one.lands + k % 2  # two of them a picture later than the clump
    if n >= late:
        gone = smooth((n - one.settles[0]) / (one.settles[1] - one.settles[0]))
        return end - Vector((0.0, 0.0, 2.6 * gone))
    start, long, t = blade(one.leaves) @ Matrix.Translation(ON_BLADE) @ on, late - one.leaves, n - one.leaves
    at = start.lerp(end, t / long)
    at.z += 0.5 * FALLS * t * (long - t)
    return at


def state(site, shovelfuls, n, blade, turn):
    """All of the earth at picture `n`, as plain numbers: the dents, the clumps and the crumbs."""
    dents, clumps, crumbs = [], [], []
    for one in shovelfuls:
        share = smooth((n - one.breaks) / (one.out - one.breaks)) * (1.0 - smooth((n - one.fills[0]) / (one.fills[1] - one.fills[0])))
        dents.append((*one.dug, round(share, 3)))
        whole = clump_at(site, one, n, blade, turn)
        clumps.append(None if whole is None else tuple(tuple(round(v, 3) for v in row) for row in whole))
        for k in range(len(CRUMBS)):
            at = crumb_at(site, one, n, blade, turn, k)
            crumbs.append(None if at is None else tuple(round(v, 3) for v in at))
    return tuple(dents), tuple(clumps), tuple(crumbs)


def lay(scene, site, earth):
    """Puts the earth, as `state()` has it, into a scene."""
    dents, clumps, crumbs = earth
    bank(scene, site, dents)
    for n, whole in enumerate(clumps):
        if whole is not None:
            scene.thing(2, 1.2)
            placed(scene, *lumpy(31 + n, CLUMP), Matrix(whole), FRESH)
    for n, at in enumerate(crumbs):
        if at is not None:
            scene.thing(0.8, 0.5)
            rock(scene, at, CRUMBS[n % len(CRUMBS)][3], FRESH, random.Random(50 + n))
