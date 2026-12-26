"""What a fire leaves standing on a roof: the chimneys, the two skylights, the house over the stairs and the water tower.

The machines, the pipes and the ducts are not here: on a burnt roof nothing of them is drawn.
"""

import math
import random

import kit
import things
from bench import flat
from drawing import blend

TAU = math.tau
SOOT = "1f1a1b"
CHAR, CHAR_DARK, CHAR_LIGHT, EMBERED = "2f2827", "262021", "3d3431", "5b4436"  # wood: burnt through, and where some is left
ASH = "57504c"  # what lies on the ends of burnt wood
BARE, BARE_DARK, SCALE = "6b5f59", "4a4242", "7a4c36"  # sheet metal, its paint burnt off; and its rust


def sooted(scene, share, steps=6):
    """Blackens every face by the soot that `share(x, y, z)` says lies at its middle, none at 0 and all at 1."""
    for key in [k for k in scene.parts if k[3] == "solid"]:
        thing, color, smooth, kind = key
        points, faces = scene.parts.pop(key)
        for face in faces:
            middle = [sum(points[i][a] for i in face) / len(face) for a in range(3)]
            black = round(min(max(share(*middle), 0.0), 1.0) * steps) / steps
            into, sides = scene.parts.setdefault((thing, blend(color, SOOT, black), smooth, kind), ([], []))
            sides.append(tuple(range(len(into), len(into) + len(face))))
            into.extend(points[i] for i in face)


def out_of_light(scene):
    """Takes the panes and the lamps away."""
    kit.recolored(scene, lambda _color, _kind: None, kinds=("glass", "glow"))
    del scene.lamps[:]


def moved(scene, where):
    """Puts every point at `where(x, y, z)`."""
    for points, _faces in scene.parts.values():
        points[:] = [where(*p) for p in points]


# ---------------------------------------------------------------------------------- brick ---


class Chimney(things.Chimney):
    """The stack stands: brick does not burn. The flames stood at its east end, and of its pots one is broken off."""

    def __init__(self, scene, pots=3, wide=34.0, deep=15.0, high=30.0, seed=3):
        super().__init__(scene, pots, wide, deep, high, seed)
        half = wide / 2

        def lies(x, _y, z):
            edge = -0.25 + 0.75 * z / high + 0.2 * math.sin(z * 1.7 + x * 0.6)  # how far from its east end it was in the flames
            return max(0.9 - max(edge - x / half, 0.0) * 1.0, 0.45, 0.85 - z / 5.0)

        sooted(scene, lies)

    @staticmethod
    def pot(scene, x, z, n):
        if n != 1:
            things.Chimney.pot(scene, x, z, n)
            return
        sides, chance = 18, random.Random(5)
        scene.thing(4, 2)
        tops = [chance.uniform(2.0, 5.4) for _ in range(sides)]
        ring = [(math.cos(TAU * i / sides), math.sin(TAU * i / sides)) for i in range(sides)]
        points = [(x + r * c, r * s, z + (top if high else 0.0)) for r, high in ((3.9, 0), (3.5, 1), (2.6, 1), (2.6, 0))
                  for (c, s), top in zip(ring, tops, strict=True)]  # fmt: skip
        scene._skin(points, 4, sides, "a9604a", False, "solid", [])
        scene.turned((x, 0, z), [(2.6, 0.0), (2.6, 0.2)], things.BLACK, sides)


# ---------------------------------------------------------------------------------- glass ---


def frame_of(scene, build, curb, sag, middle, reach):
    """A skylight after the fire: no glass but some splinters, the shaft under it black, its bars black too and sunk by
    `sag` round the point `middle` on it, `reach` far."""
    build(scene, broken=True)
    out_of_light(scene)

    def bent(x, y, z):
        if z <= curb + 0.2:
            return x, y, z
        near = math.exp(-(((x - middle[0]) / reach) ** 2 + ((y - middle[1]) / (reach * 1.6)) ** 2))
        return x + 2.4 * near, y - 1.2 * near, z - min(sag * near, z - curb)

    moved(scene, bent)

    def lies(x, _y, z):
        if z < 0.0:
            return 1.0
        return 0.42 if z > curb - 1.7 else 0.5 + 0.25 * math.sin(x * 0.5)

    sooted(scene, lies)


def long_skylight(scene):
    frame_of(scene, things.LongSkylight, 8.0, 12.0, (7.0, 0.0), 10.0)


def small_skylight(scene):
    frame_of(scene, things.PyramidSkylight, 7.4, 9.0, (2.5, -2.0), 8.0)


# ---------------------------------------------------------------------------------- the stairs' house ---


class StairHouse(things.StairHouse):
    """The walls with the fire's soot over the door, the upper half of the door gone, and of the roof the rafters and a
    few sheets that curled up."""

    def __init__(self, scene):
        super().__init__(scene)
        out_of_light(scene)
        d, head = self.DEEP / 2, self.DOOR_HIGH
        middle = -19.0 + self.DOOR_WIDE / 2

        def lies(x, y, z):
            if y > -d + 1.5:
                return 0.55
            over = max(z - head * 0.62, 0.0)  # it came out under the lintel and went up, wider as it rose
            aside = max(abs(x - middle) - self.DOOR_WIDE / 2 - over * 0.34, 0.0)
            plume = (1.0 if over else 0.0) * max(1.0 - aside / 9.0, 0.0)
            return max(plume, 0.18 + 0.12 * math.sin(x * 0.37 + z * 0.21), 0.55 - z / 18.0)

        sooted(scene, lies)

    def inside(self, scene, x0, x1, y0, y1):
        w = self.WIDE / 2 - 2.0
        scene.thing(2, 1)
        scene.box((-w, y0 + 6.0, 0.0), (w, y1, 24.0), "171314")  # the dark of the stairs
        scene.box((x0 - 8, y0, 0.0), (x1 + 8, y0 + 6.0, 1.5), "1d1819")
        scene.thing(3, 2)  # a rafter that fell across the doorway
        scene.tube([(x0 - 3, y0 + 4.5, 5.0), (x1 + 3, y0 + 3.0, 36.0)], 1.7, CHAR_LIGHT, 6)

    def door(self, scene, x0, x1, y, high):
        scene.thing(3, 2)
        scene.box((x0 - 4.5, y - 5.0, 0.0), (x1 + 4.5, y, 2.6), things.CONCRETE, 0.4)  # the step
        scene.thing(3, 2)
        scene.frame(x0 - 2, x1 + 2, 2.6, high + 2.6, y - 1.0, y + 3.0, (2.0, 2.0, 0.0, 2.6), CHAR_LIGHT, 0.25)
        scene.thing(4, 2)  # what is left of the leaf
        tops = (34.0, 37.0, 31.0, 33.0, 25.0, 27.0, 20.0, 22.0, 15.0)
        n, wide = len(tops) - 1, x1 - x0 - 1.0
        for k in range(n):
            a, b = x0 + wide * k / n, x0 + wide * (k + 1) / n
            points = [(x, q, z) for q in (y + 0.6, y + 2.2) for x, z in ((a, 2.8), (b, 2.8), (b, tops[k + 1]), (a, tops[k]))]
            sides = [(i, (i + 1) % 4, 4 + (i + 1) % 4, 4 + i) for i in range(4)]
            scene.add(points, [(0, 1, 2, 3), (7, 6, 5, 4), *sides], "566160" if k % 3 else "4a5454")
        scene.thing(2, 1)
        for z in (10.0, 30.0):
            scene.box((x0 - 0.7, y - 0.6, z), (x0 + 4.0, y + 0.6, z + 2.4), BARE, 0.2)

    def beside(self, scene, x, y):
        scene.thing(2, 1)  # the lamp's arm, hanging
        scene.box((x - 2.2, y - 1.2, 52.0), (x + 2.2, y, 56.0), BARE_DARK, 0.2)
        scene.tube([(x, y - 1.0, 54.0), (x + 1.0, y - 3.4, 51.0), (x + 1.2, y - 3.6, 45.0)], 0.6, BARE_DARK, 8)

    def roof(self, scene, w, d):
        a, b, out = self.FRONT_HIGH, self.BACK_HIGH, 3.2

        def at(x, y, lift=0.0):
            return x, y, a + (b - a) * (y + d) / (2 * d) + 1.0 + lift

        ends = (-d - out, -d - 1.0, -d - out, 2.0, -d - out, -d - out)  # where each rafter still begins
        for k, y0 in enumerate(ends):
            x = -w + 3.0 + (2 * w - 6.0) * k / (len(ends) - 1)
            scene.thing(3, 2)
            points = [at(p, q, r) for q in (y0, d + out) for p, r in ((x - 1.5, -3.4), (x + 1.5, -3.4), (x + 1.5, 0), (x - 1.5, 0))]
            sides = [(i, (i + 1) % 4, 4 + (i + 1) % 4, 4 + i) for i in range(4)]
            scene.add(points, [(0, 1, 2, 3), (7, 6, 5, 4), *sides], (CHAR_LIGHT, EMBERED, CHAR_LIGHT)[k % 3])
        scene.thing(3, 2)
        for y in (-d * 0.35, d * 0.5):  # two boards across them
            scene.box((-w - 1.0, y - 1.8, at(0, y)[2]), (w * (0.35 if y < 0 else 1.0), y + 1.8, at(0, y)[2] + 1.2), CHAR_LIGHT, 0.2)
        # The sheets that are left, each curled up where it came loose.
        for x0, x1, y0, y1, curl in ((-w - out, -w + 11.0, -d - out, d + out, 7.0), (w - 9.0, w + out, -2.0, d + out, 9.0),
                                     (-w + 11.0, -w + 18.0, 6.0, d + out, 5.0)):  # fmt: skip
            scene.thing(4, 2)
            n = 8
            rows = [(y0 + (y1 - y0) * k / n, 1.4 + curl * max(0.0, 1.0 - k / 3.2) ** 2) for k in range(n + 1)]
            points = [at(x, y, lift + t) for t in (0.0, 0.7) for y, lift in rows for x in (x0, x1)]
            m = 2 * (n + 1)
            faces = [(2 * k, 2 * k + 1, 2 * k + 3, 2 * k + 2) for k in range(n)]
            faces += [(m + p, m + q, m + r, m + s) for p, q, r, s in faces]
            faces += [(0, m, m + 1, 1), *((2 * k + e, 2 * k + 2 + e, m + 2 * k + 2 + e, m + 2 * k + e) for k in range(n) for e in (0, 1))]
            scene.add(points, faces, "a39a94")
            scene.thing(0, 0)
            for k in (3, 5):
                x = x0 + (x1 - x0) * 0.4
                patch = [at(x + p, rows[k][0] + q, rows[k][1] + 0.9) for p, q in ((-3, -2), (2, -3), (4, 1), (1, 4), (-2, 3))]
                scene.add(patch, [tuple(range(5))], SCALE)


# ---------------------------------------------------------------------------------- the water tower ---


class WaterTower(things.WaterTower):
    """The stand, black; the staves burnt down unevenly, lowest toward the street, so that one sees into the tank; its
    roof of sheets fallen into it; its hoops slid down, with nothing to hold."""

    def __init__(self, scene):
        flat(scene)
        self.scene = scene
        self.stand()
        wood = {things.WOOD_DARK: CHAR, "5e4530": CHAR_DARK, "674c36": CHAR_LIGHT, "7a5b40": CHAR_LIGHT}
        kit.recolored(scene, lambda color, kind: (wood.get(color, color), kind))
        self.tank()
        self.roof()
        self.hoops()
        self.pipe()

        def lies(_x, _y, z):
            return 0.3 if z < 4.4 else 0.0

        sooted(scene, lies)

    @staticmethod
    def top(a):
        """How high the staves still stand, by the way they face."""
        toward = math.cos(a + TAU / 4 - 0.35)  # 1 where the tank looks to the street, a little to the east
        return 76.0 - 17.0 * toward + 5.0 * math.sin(3 * a + 1.0)

    def tank(self):
        scene, r, chance = self.scene, self.ROUND, random.Random(6)
        scene.thing(4, 2)
        scene.turned((0, 0, self.FLOOR), [(r - 1.4, 0.0), (r - 1.4, 1.5)], "1a1516", 48)
        scene.thing(5, 2)
        staves = 46
        for n in range(staves):
            a0, a1 = TAU * (n + 0.06) / staves, TAU * (n + 0.94) / staves
            out, low = r + chance.uniform(-0.3, 0.3), self.FLOOR - chance.uniform(0.0, 0.8)
            ring = [(q * math.cos(a), q * math.sin(a)) for q, a in ((r - 1.5, a0), (out, a0), (out, a1), (r - 1.5, a1))]
            tall = self.top((a0 + a1) / 2) + chance.uniform(-5.0, 4.0)
            if chance.random() < 0.15:
                tall -= 9.0
            sound, end = low + chance.uniform(3.0, 10.0), tall - chance.uniform(1.0, 2.4)
            tone = (CHAR, CHAR_LIGHT, CHAR_DARK, "352d2b", CHAR)[chance.randrange(5)]
            for a, b, color in ((low, sound, EMBERED), (sound, end, tone), (end, tall, ASH)):
                tip = chance.uniform(0.4, 1.8) if color == ASH else 0.0
                points = [(*p, a) for p in ring] + [(*p, b - (tip if k in (0, 1) else 0.0)) for k, p in enumerate(ring)]
                sides = [(k, (k + 1) % 4, 4 + (k + 1) % 4, 4 + k) for k in range(4)]
                scene.add(points, [(3, 2, 1, 0), (4, 5, 6, 7), *sides], color)

    def roof(self):
        """The cone of sheets, which went down into the tank in one piece: aslant, some of its sheets gone."""
        scene, n, r, peak = self.scene, 14, 22.5, 13.0
        c, s = math.cos(0.42), math.sin(0.42)

        def at(x, y, z):  # it leans to the south-east
            u, v = (x - y) / math.sqrt(2), (x + y) / math.sqrt(2)
            u, z = u * c + z * s, z * c - u * s
            return (u + v) / math.sqrt(2) - 1.0, (v - u) / math.sqrt(2) + 2.0, z + 60.0

        tones = ("857a73", "746963", "6a5f59", "7d726b")
        for i in range(n):
            if i in (2, 8, 9, 12):
                continue
            a0, a1 = TAU * i / n, TAU * (i + 1) / n
            ends = [(r * math.cos(a), r * math.sin(a)) for a in (a0, (2 * a0 + a1) / 3, (a0 + 2 * a1) / 3, a1)]
            curl = (0.0, 2.2, 0.6, 3.0)[i % 4]  # the rim of a sheet that came loose stands up
            rim = [at(*ends[0], 0.0), at(*ends[1], curl), at(*ends[2], curl * 0.7), at(*ends[3], 0.0)]
            top = at(0.0, 0.0, peak)
            scene.thing(1, 1)
            points = [*rim, top, *((x, y, z - 0.8) for x, y, z in (*rim, top))]
            scene.add(points, [(0, 1, 4), (1, 2, 4), (2, 3, 4), (6, 5, 9), (7, 6, 9), (8, 7, 9), (0, 5, 6, 1), (1, 6, 7, 2), (2, 7, 8, 3)], tones[i % 4])
            scene.thing(0, 0)
            scene.tube([at(*ends[0], 0.5), at(0.0, 0.0, peak + 0.4)], 0.45, BARE_DARK, 6)
            if i % 3 == 1:
                middle = (a0 + a1) / 2
                patch = [(0.95, -0.12), (0.97, 0.1), (0.7, 0.09), (0.45, 0.02), (0.66, -0.08)]
                scene.add([at(r * q * math.cos(middle + t), r * q * math.sin(middle + t), peak * (1 - q) + curl * max(q - 0.5, 0.0) + 0.6)
                           for q, t in patch], [(0, 1, 2, 3, 4)], "6e4637")  # fmt: skip
        scene.thing(2, 1)
        scene.ball(at(0.0, 0.0, peak), (2.6, 2.6, 2.0), BARE_DARK)

    def hoops(self):
        for z, tilt, way, r in ((49.5, 0.0, 0.0, 27.4), (53.0, 0.10, -0.9, 28.0), (46.5, -0.13, 0.5, 28.6)):
            path = []
            for k in range(49):
                a = TAU * k / 48
                path.append((r * math.cos(a), r * math.sin(a), z + r * tilt * math.cos(a - way)))
            self.scene.thing(1, 1.5)
            self.scene.tube(path, 0.95, "70635c", 8)

    def pipe(self):
        scene = self.scene
        scene.thing(3, 2)
        scene.turned((0, 0, 0), [(5.0, 0.0), (5.0, 1.2), (3.0, 2.4), (3.0, 44.0)], BARE_DARK, 18)
        a = -TAU / 4 + 0.72  # the ladder, torn off over the stand
        x, y = (self.ROUND + 2.2) * math.cos(a), (self.ROUND + 2.2) * math.sin(a)
        across, along = -math.sin(a) * 3.2, math.cos(a) * 3.2

        def off(z):
            return max(z - 40.0, 0.0) ** 2 * 0.012

        scene.thing(2, 1)
        for k in (-1, 1):
            rail = [(x + k * across + off(z), y + k * along - off(z) * 0.4, z) for z in (0.0, 20.0, 40.0, 46.0, 52.0, 58.0 + 3 * k)]
            scene.tube(rail, 0.62, BARE_DARK, 8)
        for n in range(10):
            z = 5.0 + 5.6 * n
            p, q = x + off(z), y - off(z) * 0.4
            scene.tube([(p - across, q - along, z), (p + across, q + along, z)], 0.42, BARE, 6)


THINGS = {
    "chimney_burnt": Chimney,
    "chimney_small_burnt": lambda s: Chimney(s, 2, 22.0, 15.0, 25.0, 8),
    "skylight_long_burnt": long_skylight,
    "skylight_small_burnt": small_skylight,
    "stair_house_burnt": StairHouse,
    "water_tower_burnt": WaterTower,
}
