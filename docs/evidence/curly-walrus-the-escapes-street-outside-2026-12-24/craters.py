"""What the shells have left in the road: a hole one lane wide, dry or with water in it, and across a street that is shut a row of holes
that have run into each other from house wall to house wall.

A hole is cut through what a street is made of: the road's asphalt on its concrete, or a sidewalk's slabs on sand, and earth under both. The
ground round it stands up in plates with the broken edge over the hole, and the earth lies thrown out over them.
"""

import math
import random

import beside  # noqa: F401
from breaks import ASPHALT, ASPHALT_EDGE, ASPHALT_LIGHT, SLAB, SLAB_DARK, SLAB_EDGE, SLAB_LIGHT, STREETS, painted_line, torn
from pieces import blend, rock

CONCRETE, CONCRETE_DARK, SAND, SAND_DARK = "a9a295", "8c8578", "b39670", "9a7f5d"
EARTH, EARTH_LIGHT, EARTH_DARK, DEEP = "7d5f47", "8a6b4c", "583f31", "37292a"
BOTTOM = "261d20"
GRAVEL, GRAVEL_LIGHT, CLAY, CLAY_DARK = "7d7468", "948a7b", "8a5a42", "744a37"
IRON, IRON_LIGHT, RUST = "6d5a4e", "8f7763", "8a5638"
MUD, MUD_LIGHT, SKY = "4d4436", "6a5f4a", "93a09b"
CABLES = ("c9702f", "3f6ea5", "2d2a2e", "c9a53a")


class Hole:
    """A hole with the outline `rim`, points (u, v) in turn, each with the place on the hole's own spine that it slopes down to, and how deep
    the hole is there. `dark` takes light from the earth in it: a small steep hole is in its own shadow."""

    def __init__(self, street, rim, down, deep, chance, dark=0.0):
        self.street, self.rim, self.down, self.deep, self.chance, self.dark = street, rim, down, deep, chance, dark

    def paved(self, v):
        return abs(v) > self.street.curb

    def at(self, n, share, low):
        """The point `share` of the way from the rim's point `n` to its spine, `low` of the way down."""
        (u, v), (a, b) = self.rim[n], self.down[n]
        return u + (a - u) * share, v + (b - v) * share, -self.deep(b) * low

    def ground(self, scene, far=460.0):
        """The street round the hole, which is not in the picture."""
        n = len(self.rim)
        out = []
        for u, v in self.rim:
            a = math.atan2(v, u)
            out.append((u + far * math.cos(a), v + far * math.sin(a)))
        points = [(*self.street.at(*p), 0.0) for p in (*self.rim, *out)]
        scene.thing(0, 9)
        scene.add(points, [(k, (k + 1) % n, n + (k + 1) % n, n + k) for k in range(n)], "a39788", kind="ground")

    def walls(self, scene):
        """Its sides: the cut edge of the street, layer by layer, and the earth below it down to the spine."""
        n, chance = len(self.rim), self.chance
        deep = [self.deep(b) for _a, b in self.down]
        thin = 0.55 if self.dark else 1.0  # a lane's road is laid thinner than the street's
        cut = [(5.0 * thin, 0.0), (9.0 * thin, 0.01), (13.0 * thin, 0.06)]
        rings = [[(*self.rim[k], 0.0) for k in range(n)]]
        for low, share in cut:
            rings.append([(*self.at(k, share + chance.uniform(0, 0.012), 0)[:2], -low + chance.uniform(-0.8, 0.8)) for k in range(n)])
        for share, low in ((0.13, 0.50), (0.24, 0.62), (0.36, 0.74), (0.48, 0.84), (0.62, 0.92), (0.78, 0.97), (1.0, 1.0)):
            ring = []
            for k in range(n):
                s = share + (chance.uniform(-0.05, 0.05) if share < 1 else 0)
                x, y, z = self.at(k, s, low)
                ring.append((x, y, min(z + chance.uniform(-0.07, 0.07) * deep[k] * (share < 1), -14.0 * thin)))
            rings.append(ring)
        tones = [None, None, None, (SAND, SAND_DARK), (EARTH_LIGHT, SAND_DARK), (EARTH_LIGHT, EARTH), (EARTH, EARTH_DARK), (EARTH_DARK, DEEP), (DEEP, BOTTOM),
                 (BOTTOM, BOTTOM)]
        for j in range(len(rings) - 1):
            scene.thing(2.5 if j == 0 else 0, 0.8 if j < 3 else 0)
            for k in range(n):
                m = (k + 1) % n
                walk = self.paved(self.rim[k][1])
                if j == 0:
                    color = SLAB_EDGE if walk else ASPHALT_EDGE
                elif j == 1:
                    color = blend(SAND_DARK, SLAB_EDGE, 0.3) if walk else chance.choice((CONCRETE, CONCRETE, CONCRETE_DARK))
                elif j == 2:
                    color = SAND if walk else chance.choice((CONCRETE_DARK, SAND))
                else:  # neighbors keep near one another, so that it is earth and no checkerboard
                    slow = 0.5 + 0.5 * math.sin(k * 0.83 + j * 1.7) * math.sin(k * 0.31 - j * 0.9)
                    pale, dark = tones[j][0], tones[j][-1]
                    color = blend(blend(pale, dark, min(max(slow + chance.uniform(-0.22, 0.22), 0.0), 1.0)), BOTTOM, min(self.dark * (j - 2) / 3, 1.0))
                quad = [(*self.street.at(a, b), z) for a, b, z in (rings[j][k], rings[j][m], rings[j + 1][m], rings[j + 1][k])]
                scene.add(quad, [(0, 1, 2, 3)], color)

    def strata(self, scene):
        """The steep side of a deep hole: the road's edge stands over it, and under it lie the layers one below the other, each a step farther in
        and darker, down to a floor in the dark."""
        n, chance = len(self.rim), self.chance
        phase = [chance.uniform(0, math.tau) for _ in range(3)]

        def ragged(k, j, much):
            a = math.tau * k / n
            return much * (math.sin(9 * a + phase[0] + 1.9 * j) + 0.7 * math.sin(17 * a + phase[1] - j) + chance.uniform(-0.6, 0.6))

        # (how far down it ends, how far in its foot stands, how far in the next one begins, colors on the road and on a sidewalk, its dark)
        layers = [(5.5, 0.0, -0.02, (ASPHALT_EDGE, "383233"), (SLAB_EDGE, SLAB_DARK), 0.0), (11.0, 0.0, 0.05, (CONCRETE, CONCRETE_DARK), (SAND_DARK, SAND), 0.18),
                  (16.0, 0.06, 0.10, (GRAVEL, GRAVEL_LIGHT), (GRAVEL, GRAVEL_LIGHT), 0.30), (23.0, 0.11, 0.17, (SAND, SAND_DARK), (SAND, SAND_DARK), 0.44),
                  (33.0, 0.19, 0.27, (CLAY, CLAY_DARK), (CLAY, CLAY_DARK), 0.62)]  # fmt: skip

        def ring(share, low, j, rough):
            made = []
            for k in range(n):
                u, v, _z = self.at(k, share + ragged(k, j, rough), 0)
                made.append((u, v, -low + (ragged(k, j + 3, 0.45) if low else 0.0)))
            return made

        def band(top, foot, tones, dark, line, seam):
            scene.thing(line, seam)
            for k in range(n):
                m = (k + 1) % n
                pair = tones[1] if self.paved(self.rim[k][1]) else tones[0]
                color = blend(blend(pair[0], pair[1], chance.random()), BOTTOM, dark)
                scene.add([(*self.street.at(a, b), z) for a, b, z in (top[k], top[m], foot[m], foot[k])], [(0, 1, 2, 3)], color)

        head, low = ring(0.0, 0.0, 0, 0.0), 0.0
        for j, (down, foot_in, next_in, road, walk, dark) in enumerate(layers):
            foot = ring(foot_in, down, j, 0.004 if j < 2 else 0.009)
            band(head, foot, (road, walk), dark, 2.5 if j == 0 else 1.6, 1.2)
            head, low = ring(next_in, down, j + 0.5, 0.004 if j < 1 else 0.012), down
            band(foot, head, (road, walk), dark + 0.08, 0, 0)
        for share, down, dark in ((0.42, 0.90, 0.72), (0.62, 0.96, 0.85), (1.0, 1.0, 0.95)):
            foot = [(*self.at(k, min(share + ragged(k, 7, 0.02 * (share < 1)), 1.0), 0)[:2], -max(self.deep(self.down[k][1]) * down, low) + (ragged(k, 5, 0.8) if share < 1 else 0)) for k in range(n)]
            band(head, foot, ((EARTH_DARK, DEEP), (EARTH_DARK, DEEP)), dark, 0, 0)
            head = foot

    def plates(self, scene, reach, slope, gap=0.12, size=(3, 6)):
        """The ground broken up round the rim, each plate with its broken edge up over the hole."""
        chance, n, k = self.chance, len(self.rim), 0
        while k < n:
            m = min(chance.randint(*size), n - k)
            near = [self.rim[(k + i) % n] for i in range(m + 1)]
            k += m
            v0 = near[len(near) // 2][1]
            if chance.random() < gap or max(abs(v) for _u, v in near) > self.street.wall - 2:  # none lies along a house
                continue
            walk, long = self.paved(v0), chance.uniform(*reach)
            out = []
            for i in range(m + 1):
                u, v = near[i]
                a, b = self.down[(k - m + i) % n]
                d = math.dist((u, v), (a, b)) or 1.0
                go = long * chance.uniform(0.75, 1.15)
                w = v + (v - b) / d * go
                out.append((u + (u - a) / d * go, max(min(w, self.street.wall - 1), 1 - self.street.wall)))
            w = self.street.wall - 1
            back = 2.5
            inner = [(u + (o[0] - u) * back / long, v + (o[1] - v) * back / long) for (u, v), o in zip(near, out, strict=True)]
            ring = [(u, max(min(v, w), -w)) for u, v in (*inner, *out[::-1])]
            # A sidewalk's plates keep off the road and the road's off a sidewalk, but for the curb between them.
            edge = self.street.curb + (3 if walk else 0)
            if self.street.curb < 900:
                ring = [(u, math.copysign(max(abs(v), edge), v0) if walk else max(min(v, edge), -edge)) for u, v in ring]
            mid = (sum(p[0] for p in inner) / len(inner), sum(p[1] for p in inner) / len(inner))
            far = (sum(p[0] for p in out) / len(out), sum(p[1] for p in out) / len(out))
            way = (far[0] - mid[0], far[1] - mid[1])
            size_ = math.hypot(*way) or 1.0
            way = (way[0] / size_, way[1] / size_)
            lean, twist = chance.uniform(*slope), chance.uniform(-0.12, 0.12)
            high = lean * long * 0.85

            def height(u, v, mid=mid, way=way, lean=lean, high=high, twist=twist):
                along = (u - mid[0]) * way[0] + (v - mid[1]) * way[1]
                side = (u - mid[0]) * -way[1] + (v - mid[1]) * way[0]
                return max(high - lean * along + twist * side, 0.0) + 0.6

            top = chance.choice((SLAB, SLAB_LIGHT, SLAB_DARK) if walk else (ASPHALT, ASPHALT, ASPHALT_LIGHT))
            self.sheet(scene, torn(ring, chance, 7.0, 0.9), height, 5.0 if not walk else 3.6, top, SLAB_EDGE if walk else ASPHALT_EDGE)
            if not walk and self.street.curb < 900:
                painted_line(scene, self.street, ring, (-400.0, 400.0, -2.6, 2.6), height)

    def sheet(self, scene, ring, height, thick, top, edge):
        """A plate, its foot never under the street."""
        n = len(ring)
        points = [(*self.street.at(u, v), z) for low in (True, False) for u, v in ring for z in (max(height(u, v) - thick, 0.0) if low else height(u, v),)]
        scene.thing(3.0, 1.4)
        scene.add(points[n:], [tuple(range(n))], top)
        scene.add(points, [(k, (k + 1) % n, n + (k + 1) % n, n + k) for k in range(n)], edge)

    def thrown(self, scene, count, reach, sizes=(0.7, 3.2), lumps=0.12, off=-2.0):
        """Earth and broken road thrown out over the street, thick at the rim and thin away from it."""
        chance, n = self.chance, len(self.rim)
        for _ in range(count):
            k = chance.randrange(n)
            (u, v), (a, b) = self.rim[k], self.down[k]
            d, away = math.dist((u, v), (a, b)) or 1.0, chance.random() ** 2.4 * reach + off
            p, q = u + (u - a) / d * away + chance.uniform(-4, 4), v + (v - b) / d * away + chance.uniform(-4, 4)
            if abs(q) > self.street.wall - 3:
                continue
            size = chance.uniform(*sizes) * (1.0 - 0.45 * away / reach)
            road = (ASPHALT, ASPHALT_EDGE) if not self.paved(q) else (SLAB, SLAB_DARK)
            color = chance.choice((EARTH, EARTH, EARTH_LIGHT, EARTH_DARK, SAND_DARK, CONCRETE_DARK, *road))
            if chance.random() < lumps:
                size *= 1.7
            high = 2.0 * max(1.0 - max(away, 0.0) / 14.0, 0.0)
            scene.thing(1.2 if size > 2 else 0.8, 0.6)
            rock(scene, (*self.street.at(p, q), high + size * 0.4), size, color, chance)

    def stains(self, scene, count, reach):
        """The dirt that lies between what was thrown out, in tongues away from the hole."""
        chance, n = self.chance, len(self.rim)
        for _ in range(count):
            k = chance.randrange(n)
            (u, v), (a, b) = self.rim[k], self.down[k]
            d, long, wide = math.dist((u, v), (a, b)) or 1.0, reach * chance.uniform(0.3, 0.7), chance.uniform(4.0, 8.0)
            out, side = ((u - a) / d, (v - b) / d), (-(v - b) / d, (u - a) / d)
            ring = []
            for t, w in ((0.0, -1.3), (0.3, -1.4), (0.6, -1.0), (0.85, -0.7), (1.0, 0.0), (0.85, 0.8), (0.55, 1.2), (0.25, 1.3), (0.0, 1.2)):
                w *= wide * chance.uniform(0.6, 1.2)
                p, q = u + out[0] * long * t + side[0] * w, v + out[1] * long * t + side[1] * w
                ring.append((*self.street.at(p, max(min(q, self.street.wall - 0.5), 0.5 - self.street.wall)), 0.25))
            scene.thing(0, 0)
            scene.add(ring, [tuple(range(len(ring)))], blend(EARTH, SLAB_DARK if self.paved(v) else ASPHALT, chance.uniform(0.62, 0.86)))

    def fallen_in(self, scene, count, sizes=(1.5, 4.5)):
        """What has rolled down its sides again."""
        chance, n = self.chance, len(self.rim)
        for _ in range(count):
            share = chance.uniform(0.2, 0.95)
            u, v, z = self.at(chance.randrange(n), share, 0.5 + 0.5 * min(share * 1.25, 1.0))
            size = chance.uniform(*sizes)
            scene.thing(1.0, 0.6)
            rock(scene, (*self.street.at(u, v), z + size * 0.5), size, chance.choice((ASPHALT, EARTH_LIGHT, EARTH, CONCRETE_DARK, CONCRETE, EARTH_DARK)), chance)

    def pool(self, scene, share, low, spine=None):
        """Water standing in it: its surface at `low` of its depth, with the sky in it."""
        chance, n = self.chance, len(self.rim)
        ring = [self.at(k, share + chance.uniform(-0.02, 0.02), 0)[:2] for k in range(n)]
        level = -max(self.deep(b) for _a, b in self.down) * low
        scene.thing(1.0, 0.8)
        scene.add([(*self.street.at(u, v), level) for u, v in ring], [tuple(range(n))], MUD)
        scene.thing(0, 0)
        for _ in range(spine or 7):
            k, t = chance.randrange(n), share + (1 - share) * chance.uniform(0.25, 0.9)
            u, v, _z = self.at(k, t, 0)
            x, y = self.street.at(u, v)
            long = chance.uniform(3, 8)
            scene.add([(x - long, y, level + 0.1), (x, y - 1.0, level + 0.1), (x + long * 0.8, y + 0.2, level + 0.1), (x + 1, y + 1.3, level + 0.1)], [(0, 1, 2, 3)],
                      chance.choice((MUD_LIGHT, SKY, SKY)))  # fmt: skip


def pipe(scene, a, b, r, broken=True, color=IRON, light=IRON_LIGHT):
    """A length of iron main from `a`, where it comes out of the ground, to `b`, where it is broken off, with a flange on it."""
    way = [q - p for p, q in zip(a, b, strict=True)]
    long = math.sqrt(sum(w * w for w in way))
    way = [w / long for w in way]

    def at(t):
        return tuple(p + w * t for p, w in zip(a, way, strict=True))

    scene.thing(2.5, 1.2)
    scene.tube([a, b], r, color, 16)
    scene.thing(2.0, 1.0)
    scene.tube([at(long * 0.45), at(long * 0.45 + 3.0)], r * 1.4, light, 16)
    if broken:
        scene.thing(1.2, 0.8)
        scene.tube([at(long - 0.6), at(long + 0.15)], r * 1.03, RUST, 16)
        scene.thing(0, 0)
        scene.tube([at(long), at(long + 0.4)], r * 0.74, "1f1a1b", 16)


def cable(scene, chance, a, b, sag, color, r=0.75):
    """A torn cable that hangs from `a` down to `b`."""
    path = []
    for n in range(9):
        t = n / 8
        path.append(tuple(p + (q - p) * t + (0 if k < 2 else -sag * math.sin(math.pi * t)) + chance.uniform(-0.4, 0.4) * (k < 2) for k, (p, q) in enumerate(zip(a, b, strict=True))))
    scene.thing(0.8, 0.5)
    scene.tube(path, r, color, 6)


def round_rim(chance, half, count=44, rough=0.10):
    """The outline of a hole a shell leaves, no true round."""
    waves = [(k, chance.uniform(0, math.tau), chance.uniform(0.3, 1.0) * rough) for k in (2, 3, 5)]
    ring = []
    for n in range(count):
        a = math.tau * n / count
        r = 1 + sum(w * math.sin(k * a + p) for k, p, w in waves) + chance.uniform(-0.04, 0.04)
        ring.append((half[0] * r * math.cos(a), half[1] * r * math.sin(a)))
    return ring


def puddle(scene, street, chance, at, half, level):
    """Water lying in the dark at the foot of one of the holes, with the sky in it."""
    ring = [(at[0] + u, at[1] + v) for u, v in round_rim(chance, half, 40, 0.13)]
    ring = [(u, max(min(v, street.wall - 1), 1 - street.wall)) for u, v in ring]
    scene.thing(1.0, 0.8)
    scene.add([(*street.at(u, v), level) for u, v in ring], [tuple(range(len(ring)))], MUD)
    scene.thing(0, 0)
    for _ in range(9):
        a, d = chance.uniform(0, math.tau), chance.uniform(0.0, 0.7)
        x, y = street.at(at[0] + half[0] * d * math.cos(a), max(min(at[1] + half[1] * d * math.sin(a), street.wall - 9), 9 - street.wall))
        long = chance.uniform(3, 8)
        scene.add([(x - long, y, level + 0.1), (x, y - 1.0, level + 0.1), (x + long * 0.8, y + 0.2, level + 0.1), (x + 1, y + 1.3, level + 0.1)], [(0, 1, 2, 3)],
                  chance.choice((MUD_LIGHT, SKY, SKY)))  # fmt: skip


class Lane:
    """The middle of one lane, for a hole that lies in it either way the street runs."""

    wall, curb = 37.0, 999.0

    @staticmethod
    def at(u, v):
        return u, v


def lane_hole(scene, seed, wet):
    """A hole in one lane. It keeps to its lane, so that the other one stays open to a truck: 48 pixels deep on a street running across, 64 wide
    on one running up."""
    chance = random.Random(seed)
    rim = round_rim(chance, (22.5, 26.0))
    hole = Hole(Lane, rim, [(0.0, 0.0)] * len(rim), lambda _v: 19.0, chance, 0.5)
    hole.ground(scene)
    hole.walls(scene)
    if wet:  # the pipe of a house's own, cut off on both sides, and its water in the hole
        pipe(scene, (-25.0, 9.0, -8.5), (-8.0, 7.0, -9.5), 2.6)
        pipe(scene, (25.0, 4.0, -8.0), (12.0, 5.0, -10.0), 2.6)
        hole.pool(scene, 0.20, 0.56, 9)
    else:
        for k, color in enumerate(CABLES[:3]):
            x = -9.0 + k * 5.0
            cable(scene, chance, (x, 25.0, -5.0 - k), (x + 5 - 6 * k, 6.0 - 4 * k, -17.5), 3.0, color, 0.6)
        scene.thing(2.0, 1.0)
        scene.tube([(-9.5, 27.0, -5.5), (-8.5, 20.0, -6.5)], 1.6, "d8d3c6", 12)
        hole.fallen_in(scene, 5, (1.2, 2.6))
    hole.plates(scene, (8.0, 11.5), (0.35, 0.85), 0.24, (3, 8))
    hole.stains(scene, 16, 12.0)
    hole.thrown(scene, 120, 11.0, (0.7, 2.2), 0.12, 2.0)


# ------------------------------------------------------------------------------- across a street ---


def row(scene, street, seed, shells):
    """Holes that have run into each other from house wall to house wall. `shells` are (where across the street, where along it, radius)."""
    chance = random.Random(seed)
    w, long = street.wall, street.long

    def half(v, side):
        best = 17.0 + 3 * math.sin(v / 9.0 + side)
        for at, off, r in shells:
            if abs(v - at) < r:
                best = max(best, math.sqrt(r * r - (v - at) ** 2) + side * off)
        return best * long

    count = 76
    vs = [-w + 0.6 + (2 * w - 1.2) * k / count for k in range(count + 1)]
    right = [(half(v, 1.0) + chance.uniform(-2.5, 2.5), v) for v in vs]
    left = [(-half(v, -1.0) + chance.uniform(-2.5, 2.5), v) for v in vs[::-1]]
    rim = [*right, *left]

    def middle(v):
        near = [(math.exp(-(((v - at) / r) ** 2) * 2.0), off) for at, off, r in shells]
        return sum(a * b for a, b in near) / (sum(a for a, _b in near) + 1e-6) * long

    down = [(middle(v) * 0.7, v) for _u, v in rim]

    def deep(v):
        return 40.0 + max((9.0 * r / 60.0 * max(1 - ((v - at) / r) ** 2, 0.0) for at, _off, r in shells), default=0.0)

    hole = Hole(street, rim, down, deep, chance)
    hole.ground(scene)
    hole.strata(scene)
    return hole, chance, middle


SHELLS = {"across": ((118.0, 8.0, 58.0), (22.0, -9.0, 66.0), (-78.0, 6.0, 57.0), (-158.0, -5.0, 42.0)), "up": ((-92.0, -5.0, 50.0), (2.0, 6.0, 60.0), (96.0, -3.0, 48.0))}


def street_row(scene, runs):
    street = STREETS[runs]
    hole, chance, middle = row(scene, street, 41 if runs == "across" else 43, SHELLS[runs])
    # The street's water main, under one side of the road and along it, and the cables' pipes under the other.
    v = street.curb * 0.52
    for end in (-1, 1):
        reach = 62.0 * street.long
        pipe(scene, (*street.at(end * reach, v), -21.0), (*street.at(end * 24.0 * street.long, v + 2 * end), -23.0), 6.5)
        for k in range(3):
            y = -street.curb * 0.62 - k * 6.0
            a, b = (*street.at(end * reach, y), -15.0), (*street.at(end * (38.0 - 4 * k) * street.long, y), -15.6)
            scene.thing(1.8, 1.0)
            scene.tube([a, b], 2.4, "d8d3c6", 12)
            cable(scene, chance, b, (*street.at(end * (17.0 - 5 * k) * street.long, y + 7 - 3 * k), -31.0), 2.0, CABLES[(k + (end > 0)) % 4], 0.9)
    for at, off, r in SHELLS[runs]:
        puddle(scene, street, chance, (off * street.long * 0.7, at), (0.44 * r * street.long, 0.46 * r), -(40.0 + 9.0 * r / 60.0) * 0.93)
    hole.fallen_in(scene, 46, (1.4, 4.0))
    hole.plates(scene, (15.0, 27.0), (0.25, 0.6), 0.14, (3, 7))
    hole.stains(scene, 26, 32.0)
    hole.thrown(scene, 420, 30.0, (0.7, 2.8), 0.1, 3.0)


THINGS = {
    "lane_crater_dry": lambda scene: lane_hole(scene, 5, False),
    "lane_crater_wet": lambda scene: lane_hole(scene, 12, True),
    "craters_across": lambda scene: street_row(scene, "across"),
    "craters_up": lambda scene: street_row(scene, "up"),
}
