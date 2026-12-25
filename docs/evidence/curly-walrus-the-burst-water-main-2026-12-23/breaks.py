"""Two designs of a water main that broke under a street, on a street running across the screen and on one running up it.

A, the road has sunk in: the ground is washed out from house wall to house wall, the asphalt lies in it in tilted sheets and the slabs
of both sidewalks have slid after it, and brown water wells up and runs off over everything.
B, it is still bursting: the road is torn open along a seam from house to house, its edges heaved up, and water shoots out of the seam.

One unit is 4 cm; x runs east, y north, z up, and (0, 0) is the middle of the street. `u` runs along a street and `v` across it.
"""

import math
import random

import numpy as np
from flow import LOOP, METER, WATER, WET, Flood
from pieces import S, blend, cone, flat, rock

ASPHALT, ASPHALT_LIGHT, ASPHALT_EDGE = "55504f", "615b59", "2d2827"
SLAB, SLAB_LIGHT, SLAB_DARK, SLAB_EDGE = "ab947a", "bba58a", "9a856c", "75634f"
CURB, DASH = "c0ab8f", "d6a548"
PAVING, PAVING_LIGHT, PAVING_DARK, PAVING_EDGE, JOINT = "ae9274", "b89b7b", "a08467", "76604b", "8a7057"  # a pedestrian street's
LOOP_PICTURES = 48
GRAVITY = 9.81 * METER  # units a second, each second


class Street:
    """A street: half its width from wall to wall and from curb to curb in units, and which way it runs. A `paved` one is a pedestrian
    street, paved from wall to wall, with no road and no curb."""

    def __init__(self, runs, wall, curb, long, paved=False):
        self.runs, self.wall, self.curb, self.long, self.paved = runs, wall, curb, long, paved

    def at(self, u, v):
        return (u, v) if self.runs == "across" else (v, u)

    def back(self, x, y):
        return (x, y) if self.runs == "across" else (y, x)


# A step up the screen is 0.64 of one across it, so what reaches along a street running up is longer in units.
STREETS = {"across": Street("across", 120.0 / S, 48.0 / S, 1.0), "up": Street("up", 144.0, 64.0, 1.3)}
STREETS |= {f"paved_{runs}": Street(runs, street.wall, street.curb, street.long, True) for runs, street in STREETS.items()}


# ---------------------------------------------------------------------------------- what breaks ---


def clipped(ring, point, normal):
    """The part of an outline on the side of a line that `normal` points away from."""
    out = []
    for p, q in zip(ring, [*ring[1:], ring[0]], strict=True):
        a, b = ((r[0] - point[0]) * normal[0] + (r[1] - point[1]) * normal[1] for r in (p, q))
        if a <= 0:
            out.append(p)
        if a * b < 0:
            t = a / (a - b)
            out.append((p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t))
    return out


def shards(seeds, box):
    """The ground in `box` (u0, u1, v0, v1) cracked round the `seeds`: an outline for each."""
    made = []
    for n, a in enumerate(seeds):
        ring = [(box[0], box[2]), (box[1], box[2]), (box[1], box[3]), (box[0], box[3])]
        for m, b in enumerate(seeds):
            if m != n and len(ring) > 2 and math.dist(a, b) < 160:
                ring = clipped(ring, ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2), (b[0] - a[0], b[1] - a[1]))
        made.append(ring if len(ring) > 2 else None)
    return made


def torn(ring, chance, step=9.0, rough=1.5):
    """An outline with the ragged edge of something broken."""
    out = []
    for p, q in zip(ring, [*ring[1:], ring[0]], strict=True):
        count = max(1, round(math.dist(p, q) / step))
        for k in range(count):
            t = k / count
            r = rough if k else 0.0
            out.append((p[0] + (q[0] - p[0]) * t + chance.uniform(-r, r), p[1] + (q[1] - p[1]) * t + chance.uniform(-r, r)))
    return out


def middle_of(ring):
    return sum(p[0] for p in ring) / len(ring), sum(p[1] for p in ring) / len(ring)


def sheet(scene, street, ring, height, thick, top, edge, line=3.5):
    """A piece of the ground with the outline `ring` (u, v), whose top lies at `height(u, v)`."""
    points = [(*street.at(u, v), height(u, v) - down) for down in (thick, 0.0) for u, v in ring]
    n = len(ring)
    scene.thing(line, 1.5)
    scene.add(points[n:], [tuple(range(n))], top)
    scene.add(points, [(k, (k + 1) % n, n + (k + 1) % n, n + k) for k in range(n)], edge)


def painted_line(scene, street, ring, box, height, color=DASH):
    """What of the strip `box` (u0, u1, v0, v1) runs over a sheet, laid on it: the yellow line, or a joint of the paving."""
    for point, normal in (((box[0], 0), (-1, 0)), ((box[1], 0), (1, 0)), ((0, box[2]), (0, -1)), ((0, box[3]), (0, 1))):
        ring = clipped(ring, point, normal)
        if len(ring) < 3:
            return
    scene.thing(0, 0)
    scene.add([(*street.at(u, v), height(u, v) + 0.12) for u, v in ring], [tuple(range(len(ring)))], color)


def joints(scene, street, ring, height):
    """The paving's joints on a piece of it: courses as wide as the street's, each half a stone on from the last."""
    deep, wide, thin = 10.7 / S, 24.0, 0.9
    corners = [street.at(u, v) for u, v in ring]
    x0, x1, y0, y1 = min(p[0] for p in corners), max(p[0] for p in corners), min(p[1] for p in corners), max(p[1] for p in corners)
    strips = []
    for row in range(math.floor(y0 / deep), math.ceil(y1 / deep)):
        strips.append((x0, x1, row * deep, row * deep + thin / S))
        first = math.floor(x0 / wide) + 0.5 * (row % 2)
        strips += [((first + k) * wide, (first + k) * wide + thin, row * deep, (row + 1) * deep) for k in range(math.ceil((x1 - x0) / wide) + 2)]
    for a, b, c, d in strips:
        painted_line(scene, street, ring, (a, b, c, d) if street.runs == "across" else (c, d, a, b), height, JOINT)


def leaning(middle, toward, slope, lift):
    """A tilted plane: `lift` high over `middle` and falling by `slope` toward the way `toward` points."""
    long = math.hypot(*toward) or 1.0
    way = (toward[0] / long, toward[1] / long)
    return lambda u, v: lift - slope * ((u - middle[0]) * way[0] + (v - middle[1]) * way[1])


def water(scene, street, flood, t, step=2.0):
    """The surface of the water, a net over all it reaches."""
    far = street.long * 206.0
    us, vs = np.arange(-far, far + step, step), np.linspace(-street.wall, street.wall, int(2 * street.wall / step))
    u, v = np.meshgrid(us, vs)
    z, wet = flood.swell(u, v, t), flood.reach(u, v) > -16.0
    keep = wet[:-1, :-1] | wet[1:, :-1] | wet[:-1, 1:] | wet[1:, 1:]
    used = np.zeros(u.shape, dtype=bool)
    for a, b in ((slice(-1), slice(-1)), (slice(1, None), slice(-1)), (slice(-1), slice(1, None)), (slice(1, None), slice(1, None))):
        used[a, b] |= keep
    number = np.cumsum(used.ravel()).reshape(u.shape) - 1
    x, y = street.at(u, v)
    points = np.stack([x[used], y[used], z[used]], axis=1)
    j, i = np.nonzero(keep)
    faces = np.stack([number[j, i], number[j, i + 1], number[j + 1, i + 1], number[j + 1, i]], axis=1)
    if street.runs == "up":
        faces = faces[:, ::-1]
    scene.thing(0, 0)
    scene.add(points.tolist(), faces.tolist(), WATER, True)
    if street.runs == "across":
        scene.thing(0, 0)
        w = street.wall - 0.4
        scene.add([(-far, w, 0.0), (far, w, 0.0), (far, w, 16.0), (-far, w, 16.0)], [(0, 1, 2, 3)], WET)


# ---------------------------------------------------------------------------------- A, sunk in ---


def flood_a(street):
    k = 1.0 if street.runs == "across" else 1.25
    wells = [(-10.0 * k, 26.0, 92.0, 17.0), (18.0 * k, -30.0, 74.0, 14.0), (4.0, street.curb + 34.0, 50.0, 10.0), (-8.0, -street.curb - 40.0, 50.0, 10.0)]
    return Flood(street.wall, street.curb, wells, (68.0, 50.0, 44.0), (26.0, 34.0, 38.0), street.long, 3, 0.03)


def ground_a(scene, street, flood):
    chance = random.Random(11)
    far = 128.0 * street.long
    road, curb = [], street.curb
    for i in range(-3, 4):
        for j in range(-2, 2):
            road.append((i * 36.0 * street.long + chance.uniform(-12, 12), (j + 0.5) * curb / 2 + chance.uniform(-9, 9)))
    for ring in shards(road, (-far, far, -curb + 1, curb - 1)):
        broken(scene, street, flood, ring, chance, (ASPHALT, ASPHALT, ASPHALT_LIGHT), ASPHALT_EDGE, 5.5, True)
    walk = street.wall - curb
    for side in (-1, 1):
        rows = max(2, round(walk / 44.0))
        seeds = [((i + 0.5 * (j % 2)) * 32.0 * street.long + chance.uniform(-4, 4), side * (curb + 7 + (j + 0.5) * (walk - 9) / rows + chance.uniform(-3, 3)))
                 for i in range(-4, 5) for j in range(rows)]  # fmt: skip
        low, high = sorted((side * (curb + 7), side * (street.wall - 1)))
        for ring in shards(seeds, (-far, far, low, high)):
            broken(scene, street, flood, ring, chance, (SLAB, SLAB_LIGHT, SLAB_DARK), SLAB_EDGE, 4.0, False)
        curbstones(scene, street, flood, side, chance)


def broken(scene, street, flood, ring, chance, tops, edge, thick, road):
    """A piece of the ground beside the hole, as it lies now: gone where the hole is deep, slid into the water at its edge, heaved a
    little behind that."""
    if ring is None:
        return
    mid = middle_of(ring)
    deep = float(flood.deep(np.array(mid[0]), np.array(mid[1])))
    if deep > 0.42 or deep < -0.34:
        return
    inward = (-math.copysign(1.0, mid[0] - float(flood.middle(np.array(mid[1])))), chance.uniform(-0.6, 0.6))
    size = max(math.dist(p, mid) for p in ring)
    small = [(mid[0] + (u - mid[0]) * 0.95, mid[1] + (v - mid[1]) * 0.95) for u, v in ring]
    if deep > -0.04:
        if chance.random() < 0.3:  # stood up by the water, its broken edge over the hole
            height = leaning(mid, inward, -chance.uniform(0.3, 0.5), chance.uniform(3.0, 7.0))
        else:
            slope = chance.uniform(0.28, 0.5)
            height = leaning(mid, inward, slope, 1.5 + slope * size * 0.25 - 7.0 * max(deep, 0.0))
    else:
        height = leaning(mid, inward, chance.uniform(0.03, 0.12), chance.uniform(0.6, 2.6))
    sheet(scene, street, torn(small, chance, 8.0, 1.6 if road else 0.8), height, thick, chance.choice(tops), edge)
    if road:
        painted_line(scene, street, small, (-400.0, 400.0, -2.6, 2.6), height)


def curbstones(scene, street, flood, side, chance):
    u, far = -128.0 * street.long, 128.0 * street.long
    while u < far:
        long = chance.uniform(34, 46)
        mid = (u + long / 2, side * (street.curb + 3.0))
        deep = float(flood.deep(np.array(mid[0]), np.array(mid[1])))
        u += long
        if not -0.4 < deep < 0.55:
            continue
        turn = 0.0 if deep < -0.1 else chance.uniform(-0.45, 0.45)
        c, s = math.cos(turn), math.sin(turn)
        ring = [(mid[0] + a * c - b * s, mid[1] + a * s + b * c) for a, b in ((-long / 2 + 1, -3.2), (long / 2 - 1, -3.2), (long / 2 - 1, 3.2), (-long / 2 + 1, 3.2))]
        inward = (-math.copysign(1.0, mid[0]), 0.0)
        lean = 0.0 if deep < -0.1 else chance.uniform(0.18, 0.4)
        sheet(scene, street, ring, leaning(mid, inward, lean, 2.5 if deep < -0.1 else 4.0 - 3 * deep), 7.0, CURB, blend(CURB, "6f5f4e", 0.45), 3.0)


def gravel(scene, street, flood, count, seed):
    """Stones and lumps of asphalt the water has carried out of the hole and left in the shallows."""
    chance = random.Random(seed)
    for _ in range(count):
        u, v = chance.uniform(-150, 150) * street.long, chance.uniform(-street.wall + 6, street.wall - 6)
        if float(flood.reach(np.array(u), np.array(v))) < 6 or float(flood.deep(np.array(u), np.array(v))) > -0.12:
            continue
        size = chance.uniform(1.0, 3.0) if chance.random() < 0.85 else chance.uniform(3.0, 5.0)
        lumps = (PAVING_DARK, PAVING_EDGE) if street.paved else (ASPHALT, ASPHALT_EDGE)
        scene.thing(1.5, 0.8)
        rock(scene, (*street.at(u, v), size * 0.4), size, chance.choice((*lumps, "8f8069", "a8977b", "6d5c47")), chance)


def cones(scene, street, spots):
    for u, v in spots:
        cone(scene, street.at(u, v))


def cone_spots(street, flood):
    """Cones at the water's edge, as somebody in a hurry has set them out."""
    made, k, w = [], street.curb, street.wall
    for end, v in ((-1, w - 52), (-1, k * 0.38), (-1, -k * 0.5), (-1, -w + 62), (1, w - 36), (1, k * 0.12), (1, -w + 78)):
        u = float(flood.middle(np.array(v)))
        while float(flood.reach(np.array(u), np.array(v))) > -9.0 or float(flood.deep(np.array(u), np.array(v))) > -0.62:
            u += end * 2.0
        made.append((u, v))
    return made


def sunk(scene, street, t):
    flood = flood_a(street)
    flat(scene, far=460.0)
    ground_a(scene, street, flood)
    gravel(scene, street, flood, 130, 5)
    cones(scene, street, cone_spots(street, flood))
    water(scene, street, flood, t)
    return flood


# ---------------------------------------------------------------------------------- B, bursting ---


def seam(street, v):
    """Where the road is torn open."""
    return street.long * (11.0 * math.sin(v / 31.0) + 5.0 * math.sin(v / 11.0 + 1.0))


def jets_b(street):
    """Where water shoots out: how far across, how high, how strong, and which way it leans along the street and across it."""
    k, w = street.curb, street.wall
    return [(w - 26, 40.0, 0.5, 4, -3), (k + 18, 62.0, 0.7, -5, 2), (k * 0.42, 104.0, 1.2, 6, 3), (-k * 0.3, 88.0, 1.0, -7, -4), (-k - 14, 58.0, 0.7, 5, -2),
            (-w + 30, 40.0, 0.5, -4, 2)]  # fmt: skip


def flood_b(street):
    wells = [(seam(street, v), v, 60.0 + 55.0 * strong, 9.0 + 8.0 * strong) for v, _h, strong, _a, _b in jets_b(street)]
    spread = (56.0, 56.0, 0.0) if street.paved else (58.0, 54.0, 34.0)
    return Flood(street.wall, street.curb, wells, (22.0, 17.0, 14.0), spread, street.long, 8, 0.0)


def ground_b(scene, street):
    """The broken edges on both sides of the seam, tilted up toward it."""
    chance = random.Random(23)
    walk = street.wall - street.curb
    cuts = [-street.wall + 1, -street.curb - walk * 0.62, -street.curb - walk * 0.3, -street.curb - 1, -street.curb * 0.5, 0.0, street.curb * 0.45, street.curb + 1,
            street.curb + walk * 0.33, street.curb + walk * 0.68, street.wall - 1]  # fmt: skip
    for end in (-1, 1):
        for n, (low, high) in enumerate(zip(cuts, cuts[1:], strict=False)):
            road = abs(low + high) / 2 < street.curb and not street.paved
            low, high = low + 1.0, high - 1.0
            reach = chance.uniform(38, 54) * (1.0 if road else 0.75) * street.long**0.5
            near = [(seam(street, v) + end * 9.0 * street.long, v) for v in (low, (low + high) / 2, high)]
            back = [(seam(street, v) * 0.4 + end * (9.0 + reach + chance.uniform(-6, 6)) * street.long**0.5, v) for v in (high - 2, (low + high) / 2 + 3, low + 2)]
            ring = [*near, *back]
            mid = middle_of(ring)
            slope = chance.uniform(0.32, 0.5) * (1.0 if road else 0.8)
            height = leaning(mid, (float(end), chance.uniform(-0.25, 0.25)), slope, slope * reach * 0.42)
            tops = (ASPHALT, ASPHALT_LIGHT) if road else (PAVING, PAVING_LIGHT, PAVING_DARK) if street.paved else (SLAB, SLAB_LIGHT, SLAB_DARK)
            edge = ASPHALT_EDGE if road else PAVING_EDGE if street.paved else SLAB_EDGE
            if road and n % 2:  # a sheet broken once more behind its edge
                half = [(near[k][0] + end * reach * 0.45, near[k][1]) for k in range(3)]
                sheet(scene, street, torn([*near, *half[::-1]], chance), height, 5.5, tops[0], ASPHALT_EDGE)
                ring = [*[(u + end * 2.5, v) for u, v in half], *back]
                slope *= 0.6
                height = leaning(mid, (float(end), 0.2), slope, slope * reach * 0.3)
            sheet(scene, street, torn(ring, chance, 8.0, 1.6 if road else 0.7), height, 5.5 if road else 4.0, chance.choice(tops), edge)
            if road:
                painted_line(scene, street, ring, (-400.0, 400.0, -2.6, 2.6), height)
            elif street.paved:
                joints(scene, street, ring, height)


SPRAY = ("e6e0d1", "d3cab6", "bcb098", "f1ede2")


def flight(top):
    """How long what is thrown `top` units up is in the air, in seconds."""
    return 2.0 * math.sqrt(2.0 * top / GRAVITY)


def spray(scene, street, flood, t):
    """The jets: ropes of water thrown up, each on its own way through the air, long and thick as it leaves the seam and torn to drops as it
    comes down. Each is in the air as long as its height takes and leaves the seam once in a loop; a part of them splash where they land."""
    chance, landing = random.Random(77), random.Random(41)
    scene.thing(0, 0)
    for jet, (v0, high, strong, lean_u, lean_v) in enumerate(jets_b(street)):
        n, flown = 0, 0.0
        while flown < 170 * strong * (1.7 if high > 60 else 1.0) * LOOP:  # so many are in the air at once
            core = n % 2 == 0
            n += 1
            born = chance.random()
            top = high * (chance.uniform(0.7, 1.05) if core else chance.uniform(0.3, 0.85))
            # The main pushes unevenly, in slow waves that reach each jet at a time of its own.
            top *= 1.0 + 0.20 * math.sin(math.tau * (born + 0.38 * jet)) + 0.08 * math.sin(2 * math.tau * (born + 0.23 * jet))
            lasts = flight(top)
            assert lasts < LOOP, "a flight closes in one loop, and what is left of it is the pause before the next"
            flown += lasts
            wide = 6.0 if core else 15.0
            out = (lean_u * 2.4 + chance.gauss(0, 1) * wide, lean_v * 2.4 + chance.gauss(0, 1) * wide)
            foot = (seam(street, v0) + chance.uniform(-2.5, 2.5), v0 + chance.uniform(-6, 6) * strong)
            color, thick = chance.choices(SPRAY, (5, 4, 2, 3))[0], chance.uniform(0.8, 1.25) * (0.75 + 0.35 * strong)

            def way(at, foot=foot, out=out, top=top):
                across = foot[1] + out[1] * at * 1.6
                if street.runs == "up":  # beside a street running up, the houses' roofs lie level with it on the picture
                    across = min(max(across, 3 - street.wall), street.wall - 3)
                return (foot[0] + out[0] * at * 1.6, across, 1.0 + top * 4 * at * (1 - at))

            splashes = landing.random() < 0.35
            age = ((t - born) % 1.0) * LOOP / lasts
            if age > 1.0:
                if splashes:
                    splash(scene, street, flood, way(1.0), (age - 1.0) * lasts, t, random.Random(f"{jet} {n}"))
                continue
            long = 0.10 * (1 - age) + 0.012
            path = []
            for m in range(6):
                u, v, z = way(max(age - long * m / 5, 0.0))
                path.append((*street.at(u, v), z))
            if math.dist(path[0], path[-1]) < 0.6:
                continue
            r = thick * (2.3 - 1.75 * min(age * 1.5, 1.0))
            scene.tube(path, [r * 0.55, r, r * 0.95, r * 0.75, r * 0.5, r * 0.15], color, 6)


def splash(scene, street, flood, at, since, t, chance):
    """What a drop throws up where it came down on water `since` seconds ago: a few small ones, and a ring that widens."""
    u, v, _z = at
    if since > 0.6 or float(flood.reach(np.array(u), np.array(v))) < 2.0:
        return
    # The stream takes it along.
    on_u, on_v = (float(p) * since for p in flood.pace(np.array(u), np.array(v)))
    u, v = u + on_u, v + on_v
    if abs(v) > street.wall - 6.0:  # against a house, where the foam of the wall is
        return
    level = float(flood.swell(np.array(u), np.array(v), t))
    color = chance.choice(SPRAY[:2])
    for _ in range(3):
        top, a, fast = chance.uniform(3.0, 8.0), chance.uniform(0, math.tau), chance.uniform(6.0, 18.0)
        lasts = flight(top)
        if since < lasts:
            path = []
            for back in (0.0, 0.035):
                s = max(since - back, 0.0)
                x, y = street.at(u + math.cos(a) * fast * s, v + math.sin(a) * fast * s)
                path.append((x, y, level + top * 4 * s / lasts * (1 - s / lasts)))
            if math.dist(*path) > 0.2:
                scene.tube(path, [0.75, 0.45], color, 5)
    if since < 0.3 and chance.random() < 0.5:
        r, thin = 1.2 + 7.0 * since, 0.4 * (1.0 - since / 0.4)
        ring = [(u + r * math.cos(k * math.tau / 10), v + r * math.sin(k * math.tau / 10)) for k in range(11)]
        scene.tube([(*street.at(a, b), level + 0.3) for a, b in ring], [thin] * 11, SPRAY[2], 4)


def bursting(scene, street, t):
    flood = flood_b(street)
    flat(scene, far=460.0)
    ground_b(scene, street)
    gravel(scene, street, flood, 160, 9)
    cones(scene, street, cone_spots(street, flood))
    water(scene, street, flood, t)
    spray(scene, street, flood, t)
    return flood


THINGS = {f"water_main_{letter}_{runs}": (build, STREETS[runs]) for letter, build in (("a", sunk), ("b", bursting)) for runs in STREETS if letter == "b" or not STREETS[runs].paved}
