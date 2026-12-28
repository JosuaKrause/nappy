"""What the shells have left in the road: a bowl one lane wide, dry or with water in it, and across a street that is shut a row of bowls
that have run into each other from house wall to house wall.

A bowl's side slopes at some 40 degrees and is four times as wide as it is deep. Under the broken edge of the street, asphalt on its bed
or a sidewalk's slabs on sand, lies earth, and most of that has slid down again. Round it the ground is heaved up into a rim of earth
with the street's plates on it, tilted outward, and past the rim lies what was thrown out.
"""

import math
import random

import beside  # noqa: F401
import numpy as np
from bench import area, simpler, traced
from breaks import ASPHALT, ASPHALT_EDGE, ASPHALT_LIGHT, SLAB, SLAB_DARK, SLAB_EDGE, SLAB_LIGHT, STREETS, painted_line, torn
from mathutils.geometry import tessellate_polygon
from pieces import blend, rock

CONCRETE, CONCRETE_DARK, SAND, SAND_DARK = "a9a295", "8c8578", "b39670", "9a7f5d"
GRAVEL, GRAVEL_LIGHT, CLAY, CLAY_DARK = "7d7468", "948a7b", "94684a", "805641"
EARTH, EARTH_LIGHT, EARTH_DARK, WET, DEEP = "7a5c45", "8d6d4f", "604636", "48362d", "372a27"
IRON, IRON_LIGHT, RUST = "6d5a4e", "8f7763", "8a5638"
MUD, MUD_LIGHT, SKY = "453b31", "655a48", "8f9c98"
CABLES = ("c9702f", "3f6ea5", "2d2a2e", "c9a53a")
FAR = 460.0


class Rough:
    """Smooth chance over the ground: the same place always answers the same, from -1 to 1."""

    def __init__(self, seed, scale):
        self.table, self.scale = np.random.default_rng(seed).uniform(-1.0, 1.0, (97, 97)), scale

    def __call__(self, u, v):
        a, b = np.asarray(u, float) / self.scale + 41.3, np.asarray(v, float) / self.scale + 37.7
        i, j = np.floor(a).astype(int), np.floor(b).astype(int)
        s, t = a - i, b - j
        s, t = s * s * (3 - 2 * s), t * t * (3 - 2 * t)
        at = lambda p, q: self.table[p % 97, q % 97]  # noqa: E731
        return (at(i, j) * (1 - s) + at(i + 1, j) * s) * (1 - t) + (at(i, j + 1) * (1 - s) + at(i + 1, j + 1) * s) * t


class Bowls:
    """Bowls that have run into each other in one street. `shells` are (where along the street, where across it, radius, how deep), `rim`
    how high the ground is heaved up round them, `cut` how thick the street lies on the earth."""

    def __init__(self, street, shells, seed, rim=9.5, cut=5.0, bed=6.0, wobble=0.2):
        self.street, self.shells, self.rim, self.cut, self.bed = street, shells, rim, cut, bed
        self.chance = random.Random(seed)
        self.small = min(r for _u, _v, r, _d in shells)
        self.bent, self.torn_edge = Rough(seed, self.small * 0.55), Rough(seed + 1, self.small * 0.16)
        self.slides, self.lumps, self.crumbs, self.patches = Rough(seed + 2, 17.0), Rough(seed + 3, 8.0), Rough(seed + 4, 3.1), Rough(seed + 5, 12.0)
        self.wobble = wobble
        self.edge = self.outline()

    def nearest(self, u, v):
        """How far from the middle of the bowl it lies deepest in a place is, 1 at the rim, and that bowl's radius and depth."""
        u, v = np.asarray(u, float), np.asarray(v, float)
        bend = 1.0 + self.wobble * self.bent(u, v) + 0.05 * self.torn_edge(u, v)
        shares = np.stack([np.hypot(u - a, v - b) / r * bend for a, b, r, _d in self.shells])
        lows = np.stack([-d * (1.0 - share**1.8) for share, (_a, _b, _r, d) in zip(shares, self.shells, strict=True)])
        which = lows.argmin(axis=0)
        table = np.array(self.shells)
        # The house's own wall stands in the ground: the bowls end before it.
        close = 1.0 + (np.abs(v) - (self.street.wall - 7.0)) / 14.0
        return np.maximum(shares.min(axis=0), close), lows.min(axis=0), table[which, 2]

    def outline(self):
        """The rim, a closed line of points (u, v), 3 units apart."""
        long, wide = max(abs(u) + r for u, _v, r, _d in self.shells) + 40, int(min(self.street.wall, max(abs(v) + r for _u, v, r, _d in self.shells) + 40))
        us, vs = np.meshgrid(np.arange(-long, long + 1), np.arange(-wide, wide + 1))
        mask = self.nearest(us, vs)[0] < 1.0
        loops = [[(x - long, y - wide) for x, y in loop] for loop, _inside in traced(mask) if abs(area(loop)) > 200]
        made = []
        for loop in loops:
            line = simpler(loop, 0.9)
            made.append([(p[0] + (q[0] - p[0]) * k / n, p[1] + (q[1] - p[1]) * k / n) for p, q in zip(line, [*line[1:], line[0]], strict=True)
                         for n in (max(1, round(math.dist(p, q) / 3.0)),) for k in range(n)])  # fmt: skip
        return max(made, key=len)

    def paved(self, v):
        return abs(v) > self.street.curb

    def outward(self, k, wide=3):
        """The way out of the bowls at the rim's point `k`."""
        n = len(self.edge)
        (a, b), (c, d) = self.edge[(k - wide) % n], self.edge[(k + wide) % n]
        long = math.dist((a, b), (c, d)) or 1.0
        way = ((d - b) / long, (a - c) / long)
        u, v = self.edge[k]
        back, on = self.nearest(u - way[0] * 4, v - way[1] * 4)[0], self.nearest(u + way[0] * 4, v + way[1] * 4)[0]
        return way if on >= back else (-way[0], -way[1])

    def inside(self, u, v):
        """How high the ground lies in the bowls."""
        share, low, _r = self.nearest(u, v)
        small = min(self.small / 50.0, 1.0)
        slid = np.clip(0.5 + 0.9 * self.slides(u, v), 0.0, 1.0)  # where the edge has crumbled down over the slope
        step = (self.cut + self.bed) * (1.0 - 0.75 * slid) * np.clip(1.5 - share * 0.5, 0.0, 1.0)
        flat = np.clip((share - 0.15) / 0.4, 0.25, 1.0)
        return low - step * np.clip((share - 0.35) / 0.65, 0.0, 1.0) + small * flat * (1.7 * self.lumps(u, v) + 1.1 * self.crumbs(u, v) + 2.2 * self.slides(u, v))

    def outside(self, u, v):
        """How high the earth lies that was heaved up and thrown out round them; under 0 the street is bare."""
        share, _low, r = self.nearest(u, v)
        away = np.maximum(share - 1.0, 0.0) * r
        reach = self.small * 0.26
        high = self.rim * (1.0 + 0.45 * self.slides(u, v)) * np.exp(-away / reach)
        return high + 0.35 * self.rim * self.lumps(u, v) * np.exp(-away / (2.4 * reach)) + 0.5 * self.crumbs(u, v) - 0.9 - away * 0.03

    def ground(self, scene):
        """The street round them, which is not in the picture."""
        street = [(-FAR, -FAR), (FAR, -FAR), (FAR, FAR), (-FAR, FAR)]
        loops = [[(*self.street.at(*p), 0.0) for p in ring] for ring in (street, self.edge)]
        flat = [p for ring in loops for p in ring]
        scene.thing(0, 9)
        scene.add(flat, [tuple(face) for face in tessellate_polygon(loops)], "a39788", kind="ground")

    def earth(self, scene, step=2.6):
        """The sides and the floor of the bowls, crumbled and slid."""
        us, vs = [p[0] for p in self.edge], [p[1] for p in self.edge]
        a, b = np.arange(min(us) - step, max(us) + 2 * step, step), np.arange(min(vs) - step, max(vs) + 2 * step, step)
        rng = np.random.default_rng(9)
        gu, gv = np.meshgrid(a, b)
        gu, gv = gu + rng.uniform(-0.8, 0.8, gu.shape), gv + rng.uniform(-0.8, 0.8, gv.shape)
        share, z = self.nearest(gu, gv)[0], self.inside(gu, gv)
        deepest = max(d for *_p, d in self.shells)
        scene.thing(0, 0)
        for j in range(gu.shape[0] - 1):
            for i in range(gu.shape[1] - 1):
                if share[j : j + 2, i : i + 2].min() > 1.12:
                    continue
                corners = [(j, i), (j, i + 1), (j + 1, i + 1), (j + 1, i)]
                for three in (corners[:3], [corners[0], *corners[2:]]):
                    spots = [(float(gu[c]), float(gv[c]), float(z[c])) for c in three]
                    u, v, low = (sum(p[k] for p in spots) / 3 for k in range(3))
                    scene.add([(*self.street.at(p, q), min(w, -0.4)) for p, q, w in spots], [(0, 1, 2)], self.tone(u, v, -low, deepest))

    def tone(self, u, v, down, deepest):
        """The color of the ground `down` under the street: sand and gravel, then clay and earth, wet and dark at the foot."""
        patch, crumb = float(self.patches(u, v)), float(self.crumbs(u, v))
        if crumb > 0.68:
            return CONCRETE_DARK if patch > 0 else GRAVEL
        thick = self.cut + self.bed
        slid = max(float(self.slides(u, v)), 0.0) * 0.12
        level = (down - thick * 0.5) / max(deepest - thick * 0.5, 1.0) + 0.10 * patch + 0.05 * crumb + slid
        ramp = (SAND if self.paved(v) else GRAVEL_LIGHT, SAND_DARK, CLAY if patch > 0.3 else EARTH_LIGHT, EARTH, EARTH_DARK, WET, DEEP)
        spot = min(max(level * 6.0 + 0.4, 0.0), 5.999)
        low = int(spot)
        return blend(ramp[low], ramp[low + 1], round((spot - low) * 3) / 3)

    def broken_edge(self, scene):
        """The street's own edge over the slope: its asphalt or slabs, and the bed under them. Where the edge has crumbled the earth hides it."""
        n, chance = len(self.edge), self.chance
        lifted = [max(float(self.outside(*p)) * 0.55, 0.0) for p in self.edge]
        ragged = [(chance.uniform(-0.9, 0.9), chance.uniform(-1.2, 1.2)) for _ in range(n)]
        ways = [self.outward(k) for k in range(n)]

        def at(k, down, back):
            u, v = self.edge[k]
            return (*self.street.at(u + ways[k][0] * back, v + ways[k][1] * back), lifted[k] - down)

        for low, high, line, tones in ((0.0, self.cut, 2.2, ((ASPHALT_EDGE, "383233"), (SLAB_EDGE, SLAB_DARK))),
                                       (self.cut, self.cut + self.bed, 0.0, ((GRAVEL, CONCRETE_DARK), (SAND_DARK, SAND)))):  # fmt: skip
            scene.thing(line, 0.8)
            for k in range(n):
                m = (k + 1) % n
                pair = tones[1] if self.paved(self.edge[k][1]) else tones[0]
                back = (0.0, 0.0) if low == 0 else (0.8, -2.0)
                quad = [at(k, low + (ragged[k][0] if low else 0), back[0]), at(m, low + (ragged[m][0] if low else 0), back[0]), at(m, high + ragged[m][1], back[1]), at(k, high + ragged[k][1], back[1])]
                scene.add(quad, [(0, 1, 2, 3)], pair[k // 3 % 2])

    def thrown_up(self, scene, reach=1.0):
        """The rim of earth round the bowls, thick at the edge and out in tongues."""
        n = len(self.edge)
        rings = []
        for off in (0.0, 1.5, 3.0, 4.6, 6.2, 8.0, 9.8, 11.8, 13.8, 16.0, 18.2, 20.6, 23.0, 25.6, 28.2, 31.0, 34.0, 37.0):
            ring = []
            for k in range(n):
                way, (u, v) = self.outward(k), self.edge[k]
                p, q = u + way[0] * off * reach, v + way[1] * off * reach
                q = max(min(q, self.street.wall - 0.4), 0.4 - self.street.wall)
                ring.append((p, q, float(self.outside(p, q))))
            rings.append(ring)
        scene.thing(1.0, 0)
        for near, far in zip(rings, rings[1:], strict=False):
            for k in range(n):
                m = (k + 1) % n
                quad = [near[k], near[m], far[m], far[k]]
                if max(p[2] for p in quad) <= 0.0:
                    continue
                u, v = quad[0][:2]
                crumb, patch = float(self.crumbs(u, v)), float(self.patches(u, v))
                color = CONCRETE_DARK if crumb > 0.6 else EARTH_LIGHT if crumb > 0.1 else SAND_DARK if patch > 0.35 else EARTH if crumb > -0.5 else EARTH_DARK
                scene.add([(*self.street.at(p, q), z) for p, q, z in quad], [(0, 1, 2), (0, 2, 3)], color)

    def plates(self, scene, reach, slope, gap=0.12, size=(3, 6)):
        """The street broken up round the rim and laid out over it, each plate with its broken edge up and leaning outward."""
        chance, n, k = self.chance, len(self.edge), 0
        wall = self.street.wall - 1
        while k < n:
            m = min(chance.randint(*size), n - k)
            points = [(self.edge[(k + i) % n], self.outward((k + i) % n, 5)) for i in range(m + 1)]
            k += m
            v0 = points[len(points) // 2][0][1]
            if chance.random() < gap or m < 2:
                continue
            walk, long = self.paved(v0), chance.uniform(*reach)
            start = chance.uniform(-2.5, 3.0)
            inner = [(u + w[0] * start, v + w[1] * start) for (u, v), w in points]
            out = [(u + w[0] * (start + long * chance.uniform(0.75, 1.15)), v + w[1] * (start + long * chance.uniform(0.75, 1.15))) for (u, v), w in points]
            ring = [(u, max(min(v, wall), -wall)) for u, v in (*inner, *out[::-1])]
            edge = self.street.curb + (3 if walk else 0)
            if self.street.curb < 900:
                ring = [(u, math.copysign(max(abs(v), edge), v0) if walk else max(min(v, edge), -edge)) for u, v in ring]
            if abs(area(ring)) < 25:
                continue
            self.plate(scene, ring, (sum(p[0] for p in inner) / len(inner), sum(p[1] for p in inner) / len(inner)),
                       (sum(p[0] for p in out) / len(out), sum(p[1] for p in out) / len(out)), chance.uniform(*slope), walk)  # fmt: skip

    def plate(self, scene, ring, mid, far, lean, walk):
        chance = self.chance
        way, long = (far[0] - mid[0], far[1] - mid[1]), math.dist(mid, far) or 1.0
        way = (way[0] / long, way[1] / long)
        thick = 3.6 if walk else 5.0
        foot = max(float(self.outside(*far)), 0.0)
        head = max(float(self.outside(*mid)), 0.0) * 0.6 + thick * 0.6
        high, twist = max(head, foot + lean * long), chance.uniform(-0.10, 0.10)
        lean = (high - foot) / long

        def height(u, v):
            along = (u - mid[0]) * way[0] + (v - mid[1]) * way[1]
            side = (u - mid[0]) * -way[1] + (v - mid[1]) * way[0]
            return max(high - lean * along + twist * side, 0.0) + 0.9

        ring = torn(ring, chance, 7.0, 0.9)
        n = len(ring)
        top = chance.choice((SLAB, SLAB_LIGHT, SLAB_DARK) if walk else (ASPHALT, ASPHALT, ASPHALT_LIGHT))
        points = [(*self.street.at(u, v), z) for low in (True, False) for u, v in ring for z in (max(height(u, v) - thick, 0.0) if low else height(u, v),)]
        scene.thing(2.8, 1.4)
        scene.add(points[n:], [tuple(range(n))], top)
        scene.add(points, [(k, (k + 1) % n, n + (k + 1) % n, n + k) for k in range(n)], SLAB_EDGE if walk else ASPHALT_EDGE)
        if not walk and self.street.curb < 900:
            painted_line(scene, self.street, ring, (-400.0, 400.0, -2.6, 2.6), height)

    def slope_at(self, u, v, d=3.0):
        """The plane that lies on the ground of the bowls at a place: its height and its fall both ways."""
        z = float(self.inside(u, v))
        return z, float(self.inside(u + d, v) - self.inside(u - d, v)) / (2 * d), float(self.inside(u, v + d) - self.inside(u, v - d)) / (2 * d)

    def slid(self, scene, count, size):
        """Pieces of the street that have slid down the slope and lie on it."""
        chance, n = self.chance, len(self.edge)
        for _ in range(count):
            k = chance.randrange(n)
            (u, v), way = self.edge[k], self.outward(k, 5)
            back, half = chance.uniform(size[1] * 0.9, self.small * 0.55), chance.uniform(*size)
            u, v = u - way[0] * back, v - way[1] * back
            if self.nearest(u, v)[0] > 0.95:
                continue
            walk = self.paved(v)
            turn, sides = chance.uniform(0, math.tau), chance.randint(4, 6)
            ring = [(u + half * chance.uniform(0.7, 1.2) * math.cos(turn + math.tau * i / sides), v + half * chance.uniform(0.7, 1.2) * math.sin(turn + math.tau * i / sides)) for i in range(sides)]
            z, du, dv = self.slope_at(u, v, half * 0.7)
            du, dv, thick = du * chance.uniform(0.6, 1.0), dv * chance.uniform(0.6, 1.0), (3.0 if walk else 4.2) * min(half / 6.0, 1.0)
            points = [(*self.street.at(p, q), z + 0.6 + thick * up + du * (p - u) + dv * (q - v)) for up in (0, 1) for p, q in ring]
            scene.thing(2.0, 1.2)
            scene.add(points[sides:], [tuple(range(sides))], chance.choice((SLAB, SLAB_LIGHT) if walk else (ASPHALT, ASPHALT_LIGHT)))
            scene.add(points, [(i, (i + 1) % sides, sides + (i + 1) % sides, sides + i) for i in range(sides)], SLAB_EDGE if walk else ASPHALT_EDGE)

    def stones(self, scene, count, reach, sizes=(0.7, 3.2), lumps=0.12):
        """Earth and broken road thrown out over the street, thick at the rim and thin away from it."""
        chance, n = self.chance, len(self.edge)
        for _ in range(count):
            k = chance.randrange(n)
            (u, v), way = self.edge[k], self.outward(k, 5)
            away = chance.random() ** 2.2 * reach
            p, q = u + way[0] * away + chance.uniform(-5, 5), v + way[1] * away + chance.uniform(-5, 5)
            if abs(q) > self.street.wall - 2 or self.nearest(p, q)[0] < 1.0:
                continue
            size = chance.uniform(*sizes) * (1.0 - 0.45 * away / reach) * (1.8 if chance.random() < lumps else 1.0)
            road = (ASPHALT, ASPHALT_EDGE) if not self.paved(q) else (SLAB, SLAB_DARK)
            scene.thing(1.2 if size > 2 else 0.8, 0.6)
            rock(scene, (*self.street.at(p, q), max(float(self.outside(p, q)), 0.0) + size * 0.4), size, chance.choice((EARTH, EARTH, EARTH_LIGHT, EARTH_DARK, SAND_DARK, CONCRETE_DARK, *road)), chance)  # fmt: skip

    def rolled_in(self, scene, count, sizes=(1.0, 3.6)):
        """What has rolled down the slopes again."""
        chance, n = self.chance, len(self.edge)
        for _ in range(count):
            k = chance.randrange(n)
            (u, v), way = self.edge[k], self.outward(k, 5)
            back = chance.uniform(3.0, self.small * 0.95)
            u, v = u - way[0] * back, v - way[1] * back
            if self.nearest(u, v)[0] > 0.97:
                continue
            size = chance.uniform(*sizes) * (0.6 + 0.5 * chance.random())
            road = (ASPHALT, ASPHALT_LIGHT) if not self.paved(v) else (SLAB, SLAB_LIGHT)
            scene.thing(1.0, 0.6)
            rock(scene, (*self.street.at(u, v), float(self.inside(u, v)) + size * 0.4), size, chance.choice((EARTH_LIGHT, EARTH, CONCRETE_DARK, CONCRETE, *road)), chance)

    def pool(self, scene, which, low, half):
        """Water standing at the foot of a bowl, `low` of the way down. The slope round it cuts its edge."""
        u, v, _r, deep = self.shells[which]
        level, chance = -deep * low, self.chance
        ring = [(u + half * math.cos(math.tau * k / 40), v + half * math.sin(math.tau * k / 40)) for k in range(40)]
        scene.thing(1.0, 0.8)
        scene.add([(*self.street.at(a, b), level) for a, b in ring], [tuple(range(40))], MUD)
        scene.thing(0, 0)
        for _ in range(5 + round(half / 4)):
            a, d = chance.uniform(0, math.tau), chance.uniform(0.0, 0.5) * half
            x, y = self.street.at(u + d * math.cos(a), v + d * math.sin(a))
            long = chance.uniform(0.10, 0.28) * half
            scene.add([(x - long, y, level + 0.1), (x, y - 1.0, level + 0.1), (x + long * 0.8, y + 0.2, level + 0.1), (x + 1, y + 1.3, level + 0.1)], [(0, 1, 2, 3)],
                      chance.choice((MUD_LIGHT, SKY, SKY)))  # fmt: skip

    def comes_out(self, v, down, side):
        """Where along the street something that lies `down` under it comes out of the slope, on the side `side` of the bowls."""
        for u in range(140, 0, -1):
            if self.nearest(side * u, v)[0] < 1.0 and float(self.inside(side * u, v)) < -down:
                return side * u
        return None


def pipe(scene, a, b, r, color=IRON, light=IRON_LIGHT):
    """A length of iron main from `a`, where it comes out of the ground, to `b`, where it is broken off, with a flange on it."""
    way = [q - p for p, q in zip(a, b, strict=True)]
    long = math.sqrt(sum(w * w for w in way))
    way = [w / long for w in way]

    def at(t):
        return tuple(p + w * t for p, w in zip(a, way, strict=True))

    for line, seam, start, end, wide, tone in ((2.5, 1.2, 0.0, long, 1.0, color), (2.0, 1.0, long * 0.6, long * 0.6 + 3.0, 1.4, light),
                                               (1.2, 0.8, long - 0.6, long + 0.15, 1.03, RUST), (0, 0, long, long + 0.4, 0.74, "1f1a1b")):  # fmt: skip
        scene.thing(line, seam)
        scene.tube([at(start), at(end)], r * wide, tone, 16)


def cable(scene, chance, a, b, sag, color, r=0.75):
    """A torn cable that hangs from `a` down to `b`."""
    path = []
    for n in range(9):
        t = n / 8
        path.append(tuple(p + (q - p) * t + (0 if k < 2 else -sag * math.sin(math.pi * t)) + chance.uniform(-0.4, 0.4) * (k < 2) for k, (p, q) in enumerate(zip(a, b, strict=True))))
    scene.thing(0.8, 0.5)
    scene.tube(path, r, color, 6)


class Lane:
    """The middle of one lane, for a bowl that lies in it either way the street runs."""

    wall, curb = 37.0, 999.0

    @staticmethod
    def at(u, v):
        return u, v


def lane_bowl(scene, seed, wet):
    """A bowl in one lane. It keeps to its lane, so that the other one stays open to a truck: 48 pixels deep on a street running across, 64
    wide on one running up."""
    made = Bowls(Lane, [(0.0, 0.0, 24.5, 12.0)], seed, 2.6, 2.4, 2.4, 0.2)
    made.ground(scene)
    made.earth(scene, 1.7)
    made.broken_edge(scene)
    made.thrown_up(scene, 0.42)
    chance = made.chance
    if wet:  # the pipe of a house's own, broken through, and its water in the bowl
        for side in (-1, 1):
            u = made.comes_out(4.0, 6.0, side)
            pipe(scene, (u + side * 7.0, 4.0 + side, -5.6), (u - side * 5.0, 4.0, -6.4), 1.9)
        made.pool(scene, 0, 0.66, 17.0)
    else:
        for k, color in enumerate(CABLES[:3]):
            cable(scene, chance, (-7.0 + k * 4.0, 21.0, -5.0), (-4.0 + 4.0 * k, 6.0 - 4 * k, float(made.inside(-4.0 + 4.0 * k, 6.0 - 4 * k)) + 0.8), 1.4, color, 0.55)
    made.slid(scene, 5, (2.6, 4.6))
    made.rolled_in(scene, 26, (0.7, 1.9))
    made.plates(scene, (6.0, 10.0), (0.22, 0.5), 0.24, (3, 5))
    made.stones(scene, 130, 13.0, (0.6, 1.9), 0.12)


# ------------------------------------------------------------------------------- across a street ---

# (where along the street, where across it, radius, how deep), none like another.
SHELLS = {
    "across": ((22.0, 134.0, 50.0, 25.0), (-20.0, 44.0, 74.0, 37.0), (34.0, -54.0, 50.0, 25.0), (-22.0, -128.0, 56.0, 28.0)),
    "up": ((-24.0, -98.0, 46.0, 23.0), (14.0, -10.0, 70.0, 35.0), (-30.0, 90.0, 52.0, 26.0)),
}


def street_row(scene, runs):
    street = STREETS[runs]
    made = Bowls(street, SHELLS[runs], 41 if runs == "across" else 43)
    made.ground(scene)
    made.earth(scene)
    made.broken_edge(scene)
    made.thrown_up(scene)
    chance = made.chance
    # The street's water main, under one side of the road and along it, and the cables' pipes under the other.
    main = (street.curb * 0.45, 19.0, 5.5)
    for side in (-1, 1):
        u = made.comes_out(main[0], main[1], side)
        if u is not None:
            pipe(scene, (*street.at(u + side * 14.0, main[0]), -main[1]), (*street.at(u - side * 11.0, main[0] + side), -main[1] - 1.5), main[2])
        for k in range(3):
            v = -street.curb * 0.55 - k * 6.0
            u = made.comes_out(v, 13.0, side)
            if u is None:
                continue
            a, b = (*street.at(u + side * 9.0, v), -12.6), (*street.at(u - side * (3.0 + k), v), -13.2)
            scene.thing(1.8, 1.0)
            scene.tube([a, b], 2.1, "d8d3c6", 12)
            p, q = u - side * (17.0 + 4 * k), v + 5 - 3 * k
            cable(scene, chance, b, (*street.at(p, q), float(made.inside(p, q)) + 1.0), 1.0, CABLES[(k + (side > 0)) % 4], 0.8)
    for n, (_u, _v, r, _deep) in enumerate(SHELLS[runs]):
        if r > 48:
            made.pool(scene, n, 0.9, r * 0.5)
    made.slid(scene, 26, (4.0, 9.0))
    made.rolled_in(scene, 190)
    made.plates(scene, (10.0, 34.0), (0.15, 0.6), 0.2, (3, 10))
    made.stones(scene, 560, 46.0, (0.7, 3.0), 0.12)


THINGS = {
    "lane_crater_dry": lambda scene: lane_bowl(scene, 5, False),
    "lane_crater_wet": lambda scene: lane_bowl(scene, 12, True),
    "craters_across": lambda scene: street_row(scene, "across"),
    "craters_up": lambda scene: street_row(scene, "up"),
}
