"""What stands on a roof, each built at its real size, 25 pixels to a meter, but for the water tower, which the player
has at a little under half of it. The middle of the foot is at (0, 0, 0)."""

import math
import random

from bench import flat
from drawing import Scene, blend, up
from fronts import BRASS, CREAM, IRON, IRON_LIGHT, STONE, WOOD, WOOD_DARK, WOOD_LIGHT, hanging_lamp

TAU = math.tau
ZINC, ZINC_LIGHT, ZINC_DARK = "9aa1a2", "b4bab9", "7c8385"
SHEET, SHEET_DARK = "b3ab9b", "948c7e"  # painted sheet metal, gone dull
LID, FRONT, FRONT_DARK, DUCT = "c4bcab", "8d8577", "756d61", "828b8d"  # a cooler's: pale above, dark toward the street
WELL, BLADE = "4c494d", "504d52"
RUST, RUST_DARK = "a0603a", "7d4a30"
BLACK = "262225"
CONCRETE, CONCRETE_DARK = "a59c8e", "8d8477"
BRICK, BRICK_LIGHT, BRICK_DARK, MORTAR = "8f5344", "9c604f", "7d473a", "a08a7a"
BUFF, BUFF_LIGHT, BUFF_DARK, BUFF_MORTAR = "b3a084", "bdab90", "a69376", "93836b"
TARRED = "4a4446"


def round_the(scene, middle, r, z, n, start=0.0):
    """Points on a level circle."""
    return [(middle[0] + r * math.cos(start + TAU * k / n), middle[1] + r * math.sin(start + TAU * k / n), z)
            for k in range(n)]  # fmt: skip


def rusted(scene, at, wide, high, seed=0, out=0.06, color=RUST):
    """A patch of rust on a face that looks at the street, its edge ragged. `at` is its upper left corner."""
    x, y, z = at
    chance = random.Random(seed)
    n = 6
    top = [(x + wide * k / n, y - out, z) for k in range(n + 1)]
    low = [(x + wide * k / n, y - out, z - high * chance.uniform(0.25, 1.0)) for k in range(n, -1, -1)]
    scene.add(top + low, [tuple(range(2 * n + 2))[::-1]], color)


def level_rust(scene, at, wide, deep, seed=0, color=RUST):
    """The same on a top."""
    chance = random.Random(seed)
    ring = [(at[0] + wide * chance.uniform(0.7, 1.1) * math.cos(TAU * k / 11),
             at[1] + deep * chance.uniform(0.7, 1.1) * math.sin(TAU * k / 11), at[2] + 0.05) for k in range(11)]  # fmt: skip
    scene.add(ring, [tuple(range(11))], color)


def bolts(scene, places, size=0.45, color=IRON_LIGHT):
    for x, y, z in places:
        scene.ball((x, y, z), (size, size * 0.6, size), color, around=8, down=6)


def bar(scene, a, b, wide, thick, color):
    """A board or a flat bar between two points that share their y, its wide side to the street."""
    (x0, y, z0), (x1, _y, z1) = a, b
    long = math.hypot(x1 - x0, z1 - z0)
    p, q = -(z1 - z0) / long * wide / 2, (x1 - x0) / long * wide / 2
    ring = [(x0 + p, z0 + q), (x0 - p, z0 - q), (x1 - p, z1 - q), (x1 + p, z1 + q)]
    points = [(x, y - thick / 2, z) for x, z in ring] + [(x, y + thick / 2, z) for x, z in ring]
    faces = [(0, 1, 2, 3), (7, 6, 5, 4), *((k, 4 + k, 4 + (k + 1) % 4, (k + 1) % 4) for k in range(4))]
    scene.add(points, faces, color)


def along(scene, a, b, wide, thick, color):
    """The same between two points that share their x, its wide side to the east and west."""
    (x, y0, z0), (_x, y1, z1) = a, b
    long = math.hypot(y1 - y0, z1 - z0)
    p, q = -(z1 - z0) / long * wide / 2, (y1 - y0) / long * wide / 2
    ring = [(y0 + p, z0 + q), (y0 - p, z0 - q), (y1 - p, z1 - q), (y1 + p, z1 + q)]
    points = [(x - thick / 2, y, z) for y, z in ring] + [(x + thick / 2, y, z) for y, z in ring]
    faces = [(0, 1, 2, 3), (7, 6, 5, 4), *((k, 4 + k, 4 + (k + 1) % 4, (k + 1) % 4) for k in range(4))]
    scene.add(points, faces, color)


def masonry(scene, x0, x1, y0, y1, z0, z1, colors, seed=1, holes=(), back=None, long=6.4, course=up(3.2)):
    """Walls of bricks: every brick of the side toward the street a stone of its own, mortar behind them. `holes` are
    (x0, x1, low, high) in that side, and `back` is the height of the far wall where that is another."""
    back = back or z1
    wall, light, dark, mortar = colors
    chance = random.Random(seed)
    xs = sorted({x0, x1, *(v for h in holes for v in h[:2])})
    zs = sorted({z0, z1, *(v for h in holes for v in h[2:])})
    for a, b in zip(xs, xs[1:], strict=False):
        for c, d in zip(zs, zs[1:], strict=False):
            if not any(p < (a + b) / 2 < q and r < (c + d) / 2 < s for p, q, r, s in holes):
                scene.box((a, y0, c), (b, y0 + 3.0, d), mortar)
    for a, b in ((x0, x0 + 2.0), (x1 - 2.0, x1)):
        outline = [(y0 + 3.0, z0), (y1, z0), (y1, back), (y0 + 3.0, z1)]
        points = [(x, y, z) for x in (a, b) for y, z in outline]
        sides = [(k, (k + 1) % 4, 4 + (k + 1) % 4, 4 + k) for k in range(4)]
        scene.add(points, [(3, 2, 1, 0), (4, 5, 6, 7), *sides], mortar)
    scene.box((x0, y1 - 2.0, z0), (x1, y1, back), mortar)
    for n in range(math.ceil((z1 - z0) / course)):
        low, high = z0 + n * course, min(z0 + (n + 1) * course - 0.65, z1)
        x = x0 - (long / 2 if n % 2 else 0.0)
        while x < x1:
            spans = [(max(x, x0), min(x + long - 0.6, x1))]
            for a, b, c, d in holes:
                if c < high - 0.4 and d > low + 0.4:
                    spans = [s for p, q in spans for s in ((p, min(q, a)), (max(p, b), q))]
            roll = chance.random()
            tone = light if roll < 0.14 else dark if roll < 0.3 else wall
            for p, q in spans:
                if q - p > 0.7 and high > low:
                    scene.box((p, y0 - 0.4 + chance.uniform(-0.12, 0.12), low), (q, y0 + 0.4, high), tone, 0.15)
            x += long


def flashing(scene, x0, x1, y0, y1, z=0.0, color="8b8f90"):
    """The collar of lead where a thing goes through the roof."""
    scene.thing(2, 1)
    y1 = min(y1, y0 + 5.0)  # the rest lies in the thing's own shade
    scene.box((x0 - 1.5, y0 - 2.2, z), (x1 + 1.5, y1, z + 0.5), color, 0.2)
    scene.box((x0 - 0.7, y0 - 0.7, z), (x1 + 0.7, y1, z + 2.0), color, 0.3)


# ---------------------------------------------------------------------------------- the water tower ---


class WaterTower:
    """A tank of staves on a timber stand. Its sizes are the first picture's of the planned corner with one section of
    the tank taken out, at the player's word: three hoops and two sections between them, 54 across, its top 103.1 up."""

    TOP, HOOPS, ROUND = 103.1, (50.5, 68.3, 87.7), 26.6
    FLOOR, HALF = 45.5, 22.4  # the tank's floor, and how far the posts stand from the middle

    def __init__(self, scene):
        flat(scene)
        self.scene = scene
        self.stand()
        self.tank()
        self.roof()
        self.pipes()
        self.ladder()

    def stand(self):
        scene, h = self.scene, self.HALF
        for sy in (1, -1):
            for sx in (-1, 1):
                x, y = sx * h, sy * h
                scene.thing(4, 2)
                scene.box((x - 4.0, y - 3.4, 0), (x + 4.0, y + 3.4, 3.6), CONCRETE, 0.4)
                scene.thing(3, 1)
                scene.box((x - 2.9, y - 2.6, 3.6), (x + 2.9, y + 2.6, 4.4), IRON)
                scene.box((x - 2.2, y - 2.2, 4.4), (x + 2.2, y + 2.2, 38.0), WOOD_DARK, 0.3)
                scene.box((x - 2.5, y - 2.5, 4.4), (x + 2.5, y + 2.5, 7.4), IRON, 0.2)  # the post's iron shoe
                scene.box((x - 2.5, y - 2.5, 34.0), (x + 2.5, y + 2.5, 36.0), IRON, 0.2)
        for sx in (-1, 1):  # the braces that run away from the street
            x = sx * h
            scene.thing(2, 1)
            along(scene, (x, -h, 9.0), (x, h, 33.0), 2.0, 1.2, "5e4530")
            along(scene, (x + 1.3, h, 9.0), (x + 1.3, -h, 33.0), 2.0, 1.2, "5e4530")
        for sy in (1, -1):
            y = sy * h - 2.7
            tone = ("5e4530", "674c36") if sy > 0 else (WOOD_DARK, "7a5b40")
            scene.thing(3, 2)
            bar(scene, (-h + 1.0, y, 9.0), (h - 1.0, y, 33.0), 2.6, 1.0, tone[0])
            scene.thing(3, 2)
            bar(scene, (h - 1.0, y - 1.1, 9.0), (-h + 1.0, y - 1.1, 33.0), 2.6, 1.0, tone[1])
            scene.thing(2, 1)
            scene.box((-2.4, y - 2.2, 18.8), (2.4, y - 1.6, 23.2), IRON, 0.2)
            bolts(scene, [(u, y - 2.3, v) for u in (-1.3, 1.3) for v in (19.8, 22.2)])
        # Two beams carry the joists, the joists the floor.
        for sy in (1, -1):
            scene.thing(4, 2)
            scene.box((-h - 5.5, sy * h - 2.4, 37.6), (h + 5.5, sy * h + 2.4, 41.6), WOOD_DARK, 0.3)
            bolts(scene, [(x, sy * h - 2.6, 39.6) for x in (-h, h)], 0.7)
        for k in range(8):
            x = -23.0 + 46.0 * k / 7
            scene.thing(2, 1)
            scene.box((x - 1.3, -h - 4.2, 41.6), (x + 1.3, h + 4.2, 44.4), ("7a5b40", WOOD_DARK)[k % 2], 0.2)
        scene.thing(3, 1)
        scene.turned((0, 0, 44.4), [(self.ROUND - 0.4, 0.0), (self.ROUND - 0.4, 1.4)], "5e4530", 48)

    def tank(self):
        scene, r, chance = self.scene, self.ROUND, random.Random(6)
        scene.thing(5, 2)
        staves = 46
        scene.turned((0, 0, self.FLOOR), [(r - 0.9, 0.0), (r - 0.9, self.TOP - self.FLOOR - 1)], "5e4530", 48)
        for n in range(staves):
            a0, a1 = TAU * (n + 0.05) / staves, TAU * (n + 0.95) / staves
            out = r + chance.uniform(-0.15, 0.15)
            ring = [(q * math.cos(a), q * math.sin(a)) for q, a in ((r - 1.2, a0), (out, a0), (out, a1), (r - 1.2, a1))]
            low, high = self.FLOOR - chance.uniform(0.0, 0.8), self.TOP - 1.0
            tone = ("8b6446", "96704f", "80593d", "8b6446", "9d7855", "876144", "78533a")[chance.randrange(7)]
            # The lowest part has drunk water for years.
            wet = low + chance.uniform(4.0, 13.0)
            for a, b, color in ((low, wet, blend(tone, "3b2a22", 0.28)), (wet, high, tone)):
                points = [(*p, a) for p in ring] + [(*p, b) for p in ring]
                faces = [(0, 1, 2, 3)[::-1], (4, 5, 6, 7), *((k, (k + 1) % 4, 4 + (k + 1) % 4, 4 + k) for k in range(4))]
                scene.add(points, faces, color)
        for n, z in enumerate(self.HOOPS):
            scene.thing(1, 1.5)
            scene.turned((0, 0, z), [(r, 0.0), (r + 0.55, 0.25), (r + 0.55, 1.95), (r, 2.2)], IRON, 60, smooth=False)
            a = -TAU / 4 + (-0.62, 0.2, -0.28)[n]  # where the hoop's two ends are drawn together by a bolt
            x, y = (r + 0.9) * math.cos(a), (r + 0.9) * math.sin(a)
            scene.box((x - 2.2, y - 0.6, z - 0.5), (x - 1.0, y + 0.8, z + 2.7), IRON_LIGHT, 0.2)
            scene.box((x + 1.0, y - 0.6, z - 0.5), (x + 2.2, y + 0.8, z + 2.7), IRON_LIGHT, 0.2)
            scene.tube([(x - 2.8, y - 0.3, z + 1.1), (x + 2.8, y - 0.3, z + 1.1)], 0.45, ZINC_LIGHT, 8)

    def roof(self):
        """A low cone of sheets, each lapped over the next with a standing seam, with a hatch and a cap."""
        scene, r, top = self.scene, self.ROUND + 0.6, self.TOP
        peak, n = top + 14.0, 14
        scene.thing(5, 2)
        for i in range(n):
            a0, a1 = TAU * i / n, TAU * (i + 1) / n
            rim = [(r * math.cos(a), r * math.sin(a)) for a in (a0, (a0 * 2 + a1) / 3, (a0 + 2 * a1) / 3, a1)]
            points = [(*p, top - 2.4) for p in rim] + [(*p, top) for p in rim] + [(0, 0, peak)]
            faces = [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (4, 5, 8), (5, 6, 8), (6, 7, 8)]
            scene.add(points, faces, (ZINC, "a6adad", "929a9b")[i % 3 if i < n - 1 else 1])
        for i in range(n):
            a = TAU * i / n
            scene.thing(0, 0)
            low, high = (r * math.cos(a), r * math.sin(a), top + 0.3), (1.4 * math.cos(a), 1.4 * math.sin(a), peak)
            scene.tube([low, high], [0.5, 0.35], ZINC_DARK, 6)
        # Rust that ran down from the cap.
        for i, (far, wide) in enumerate(((0.55, 0.09), (0.42, 0.07), (0.66, 0.06))):
            a = -TAU / 4 + (-0.9, 0.75, 0.12)[i]
            def on(share, turn, a=a):
                q = r * share
                return q * math.cos(a + turn), q * math.sin(a + turn), peak - (peak - top) * share + 0.25
            scene.add([on(0.1, -0.2), on(far, -wide), on(far * 1.08, 0.0), on(far, wide), on(0.1, 0.2)],
                      [(0, 1, 2, 3, 4)], blend(RUST, ZINC, 0.45))  # fmt: skip
        scene.thing(2, 1)
        scene.turned((0, 0, peak - 2.2), [(3.6, 0.0), (3.2, 1.6), (1.6, 2.6), (1.6, 4.4), (2.3, 4.8), (2.3, 5.4), (0.02, 6.8)],
                     ZINC_DARK, 20)  # fmt: skip
        # The hatch, shut, on the side of the ladder.
        a = -TAU / 4 + 0.72
        scene.thing(2, 1)
        ring = []
        for share, turn in ((0.86, -0.2), (0.86, 0.2), (0.46, 0.36), (0.46, -0.36)):
            q = r * share
            ring.append((q * math.cos(a + turn), q * math.sin(a + turn), peak - (peak - top) * share))
        points = [(x, y, z + lift) for lift in (0.1, 1.7) for x, y, z in ring]
        faces = [(4, 5, 6, 7), *((k, (k + 1) % 4, 4 + (k + 1) % 4, 4 + k) for k in range(4))]
        scene.add(points, faces, ZINC_LIGHT)
        x, y, z = (sum(p[k] for p in ring) / 4 for k in range(3))
        scene.tube([(x - 1.6, y - 2.2, z + 1.4), (x - 1.2, y - 2.6, z + 2.4), (x + 1.2, y - 2.6, z + 2.4), (x + 1.6, y - 2.2, z + 1.4)],
                   0.35, IRON, 6)  # fmt: skip

    def pipes(self):
        """The pipe that fills the tank, wrapped against the frost, and the one that runs over."""
        scene = self.scene
        scene.thing(3, 2)
        scene.turned((0, 0, 0), [(5.0, 0.0), (5.0, 1.2), (3.4, 2.4), (3.4, 40.0), (4.2, 44.4)], "8d8f8c", 18)
        for z in (9.0, 17.0, 25.0, 33.0):
            scene.turned((0, 0, z), [(3.4, 0.0), (3.7, 0.2), (3.7, 1.0), (3.4, 1.2)], ZINC_DARK, 18)
        a = -TAU / 4 - 1.02
        x, y = (self.ROUND + 1.6) * math.cos(a), (self.ROUND + 1.6) * math.sin(a)
        scene.thing(2, 1)
        scene.tube([(x * 0.9, y * 0.9, self.TOP - 6), (x, y, self.TOP - 6.6), (x, y, self.TOP - 9), (x, y, 47.0), (x - 0.4, y - 1.0, 44.0)],
                   1.1, IRON, 10)  # fmt: skip

    def ladder(self):
        scene = self.scene
        a = -TAU / 4 + 0.72
        x, y = (self.ROUND + 2.2) * math.cos(a), (self.ROUND + 2.2) * math.sin(a)
        along_x, along_y = -math.sin(a) * 3.2, math.cos(a) * 3.2
        scene.thing(2, 1)
        for k in (-1, 1):
            rail = [(x + k * along_x, y + k * along_y, 0.0), (x + k * along_x, y + k * along_y, self.TOP + 1.0),
                    (x * 0.86 + k * along_x, y * 0.86 + k * along_y, self.TOP + 5.4)]  # fmt: skip
            scene.tube(rail, 0.62, IRON, 8)
        z = 5.0
        while z < self.TOP:
            scene.tube([(x - along_x, y - along_y, z), (x + along_x, y + along_y, z)], 0.42, IRON_LIGHT, 6)
            z += 5.6


# ---------------------------------------------------------------------------------- brick ---


class Chimney:
    """A stack of bricks with a head that stands out course by course, a cap of cement, and a pot over each flue."""

    def __init__(self, scene, pots=3, wide=34.0, deep=15.0, high=30.0, seed=3):
        flat(scene)
        w, d = wide / 2, deep / 2
        flashing(scene, -w, w, -d, d)
        colors = (BRICK, BRICK_LIGHT, BRICK_DARK, MORTAR)
        scene.thing(5, 2)
        masonry(scene, -w, w, -d, d, 1.0, high - 7.8, colors, seed)
        for k, out in enumerate((1.0, 2.0)):
            z = high - 7.8 + k * 3.9
            scene.thing(4, 2)
            masonry(scene, -w - out, w + out, -d - out, d + out, z, z + 3.9, colors, seed + k + 1)
            scene.box((-w, -d, z), (w, d, z + 3.8), MORTAR)
        scene.thing(4, 2)
        w, d = w + 2.6, d + 2.6
        low = [(-w, -d), (w, -d), (w, d), (-w, d)]
        points = [(*p, high) for p in low] + [(*p, high + 1.8) for p in low]
        points += [(x * 0.86, y * 0.66, high + 3.4) for x, y in low]
        faces = [(k + i, k + (i + 1) % 4, k + 4 + (i + 1) % 4, k + 4 + i) for k in (0, 4) for i in range(4)]
        scene.add(points, [*faces, (8, 9, 10, 11), (3, 2, 1, 0)], STONE)
        step = wide / pots
        for n in range(pots):
            self.pot(scene, -wide / 2 + step * (n + 0.5), high + 3.0, n)

    @staticmethod
    def pot(scene, x, z, n):
        clay, dark = ("a9604a", "8c4c3b") if n % 2 == 0 else ("9d5842", "83473a")
        scene.thing(3, 2)
        scene.turned((x, 0, z - 0.4), [(5.0, 0.0), (4.4, 1.4)], CONCRETE_DARK, 18)  # the cement it is set in
        scene.thing(4, 2)
        profile = [(4.0, 0.0), (3.7, 1.4), (3.2, 8.6), (3.8, 9.2), (3.9, 11.4), (3.3, 12.0), (2.6, 12.0), (2.5, 5.0)]
        scene._skin([(x + r * math.cos(a), r * math.sin(a), z + h) for r, h in profile for a in
                     (TAU * i / 24 for i in range(24))], len(profile), 24, clay, True, "solid", [])  # fmt: skip
        scene.turned((x, 0, z + 10.4), [(2.6, 0.0), (2.6, 0.2)], BLACK, 18)
        scene.turned((x, 0, z + 1.5), [(3.75, 0.0), (4.05, 0.3), (4.0, 1.2), (3.65, 1.5)], dark, 24)


# ---------------------------------------------------------------------------------- glass ---


def well(scene, x0, x1, y0, y1, deep, walls=CREAM, low="7d8a78"):
    """The shaft under a skylight, its walls painted, its floor far down."""
    scene.thing(0, 1)
    z = -deep
    scene.box((x0 - 2, y1, z), (x1 + 2, y1 + 2, 0.4), walls)
    scene.box((x0 - 2, y0 - 2, z), (x0, y1 + 2, 0.4), walls)
    scene.box((x1, y0 - 2, z), (x1 + 2, y1 + 2, 0.4), walls)
    scene.box((x0 - 2, y0 - 2, z), (x1 + 2, y0, 0.4), walls)
    scene.box((x0 - 2, y0 - 2, z - 2), (x1 + 2, y1 + 2, z), "8a6a4c")
    scene.box((x0, y1 - 0.4, -19.0), (x1, y1, -10.5), low)
    scene.box((x0, y1 - 1.0, -10.8), (x1, y1, -9.8), blend(low, "ffffff", 0.25))


def stairs(scene, x0, x1, y, high, low):
    """A flight down along the north wall of a shaft, from its west end to the east, with its rail."""
    n = 9
    for k in range(n):
        a, b = x0 + (x1 - x0) * k / n, x0 + (x1 - x0) * (k + 1) / n
        z = high + (low - high) * k / n
        scene.thing(1, 1)
        scene.box((a, y - 8.0, z - 2.0), (b + 0.6, y, z), WOOD_LIGHT if k % 2 else WOOD, 0.15)
        scene.box((a, y - 7.0, z), (b, y - 1.4, z + 0.3), "8c4a40")  # its carpet
        scene.thing(1, 0)
        scene.tube([((a + b) / 2, y - 8.0, z), ((a + b) / 2, y - 8.0, z + 9.4)], 0.4, WOOD_DARK, 6)
    scene.thing(2, 1)
    scene.tube([(x0, y - 8.0, high + 9.6), (x1, y - 8.0, low + 9.6)], 0.85, "5a4231", 8)


class LongSkylight:
    """A lantern of glass over a staircase: a curb, two slopes of panes in their bars, a ridge, and the stairs under it."""

    def __init__(self, scene, broken=False):
        w, d, curb, ridge = 25.0, 18.0, 8.0, 21.0
        flat(scene, (-w + 4, w - 4, -d + 4, d - 4))
        flashing(scene, -w, w, -d, d)
        well(scene, -w + 4, w - 4, -d + 4, d - 4, 70.0)
        if not broken:
            stairs(scene, -w + 5, w - 5, d - 4.4, 1.0, -20.0)
            hanging_lamp(scene, (-3.0, -1.0, 1.0), ridge - 1.0, 0.10, 2.6)
        scene.thing(5, 2)
        self.curb(scene, w, d, curb)
        a, b = w - 2.4, d - 2.4
        for x in (-a, a):  # the two ends, each a triangle of sheet with a vent in it
            scene.thing(3, 2)
            lean = 4.5 if x < 0 else -4.5
            scene.add([(x, -b, curb), (x, b, curb), (x + lean, 0, ridge)], [(0, 1, 2)], ZINC)
        panes, n = [], 5
        for side in (1, -1):
            def on(x, t, side=side):
                inset = 4.5 * t
                return x * (a - inset) / a, side * b * (1 - t), curb + (ridge - curb) * t
            for k in range(n):
                x0, x1 = -a + 2 * a * k / n, -a + 2 * a * (k + 1) / n
                panes.append((on(x0, 0.02), on(x1, 0.02), on(x1, 0.97), on(x0, 0.97)))
            for k in range(n + 1):
                x = -a + 2 * a * k / n
                scene.thing(2, 1)
                p, q = on(x, 0.0), on(x, 1.0)
                scene.tube([(p[0], p[1], p[2] + 0.4), (q[0], q[1], q[2] + 0.4)], 0.85, ZINC_LIGHT, 8)
            scene.thing(2, 1)
            p, q = on(-a, 0.0), on(a, 0.0)
            scene.box((p[0] - 0.6, p[1] - 0.9, curb - 0.2), (q[0] + 0.6, p[1] + 0.9, curb + 1.3), ZINC_LIGHT, 0.2)
        for n, corners in enumerate(panes):
            glaze(scene, corners, broken and n)
        scene.thing(3, 1)
        scene.tube([(-a + 3.6, 0, ridge + 0.5), (a - 3.6, 0, ridge + 0.5)], 1.35, ZINC, 12)
        for x in (-12.0, 0.0, 12.0):
            scene.box((x - 1.2, -1.5, ridge - 0.5), (x + 1.2, 1.5, ridge + 2.1), ZINC_DARK, 0.3)

    @staticmethod
    def curb(scene, w, d, high):
        for x0, x1, y0, y1 in ((-w, w, -d, -d + 4), (-w, w, d - 4, d), (-w, -w + 4, -d + 4, d - 4), (w - 4, w, -d + 4, d - 4)):
            scene.box((x0, y0, 0.0), (x1, y1, high - 1.6), CONCRETE, 0.3)
            scene.box((x0 - 0.6 * (x0 == -w), y0 - 0.6 * (y0 == -d), high - 1.6),
                      (x1 + 0.6 * (x1 == w), y1 + 0.6 * (y1 == d), high), ZINC_LIGHT, 0.2)  # fmt: skip


def glaze(scene, corners, broken=False):
    """A pane between four corners, or what a fire left of it in its bars."""
    if broken is False:
        scene.thing(0, 0)
        low = [(x, y + 0.2, z - 0.5) for x, y, z in corners]
        n = len(corners)
        sides = [(k, n + k, n + (k + 1) % n, (k + 1) % n) for k in range(n)]
        faces = [tuple(range(n)), tuple(range(n, 2 * n))[::-1], *sides]
        scene.add([*corners, *low], faces, "ffffff", kind="glass")
        return
    chance = random.Random(40 + int(broken))
    n = len(corners)

    def at(k, t, deep):
        p, q = corners[k], corners[(k + 1) % n]
        middle = [sum(c[i] for c in corners) / n for i in range(3)]
        edge = [p[i] + (q[i] - p[i]) * t for i in range(3)]
        return tuple(e + (m - e) * deep for e, m in zip(edge, middle, strict=True))

    scene.thing(1, 0)
    for k in range(n):
        for _ in range(2):
            t = chance.uniform(0.05, 0.6)
            scene.add([at(k, t, 0.0), at(k, t + 0.35, 0.0), at(k, t + chance.uniform(0.05, 0.3), chance.uniform(0.35, 0.8))],
                      [(0, 1, 2)], "8aa0a6")  # fmt: skip


class PyramidSkylight:
    """A small skylight, four panes that meet in a point, over a landing."""

    def __init__(self, scene, broken=False):
        w, curb, peak = 15.0, 7.0, 19.0
        flat(scene, (-w + 3.4, w - 3.4, -w + 3.4, w - 3.4))
        flashing(scene, -w, w, -w, w)
        well(scene, -w + 3.4, w - 3.4, -w + 3.4, w - 3.4, 70.0, "cdb98f", "6f5a45")
        if not broken:
            scene.thing(2, 1)  # shelves with books along the wall
            for k, z in enumerate((-18.0, -9.0)):
                scene.box((-9.0, w - 6.2, z), (9.0, w - 3.4, z + 1.0), WOOD_DARK)
                chance, x = random.Random(k), -8.6
                while x < 8.0:
                    wide = chance.uniform(1.1, 2.0)
                    color = chance.choice(("8c4a40", "4d6657", "b08a52", "46586b", "a8907a"))
                    scene.box((x, w - 6.0, z + 1.0), (x + wide - 0.2, w - 3.6, z + chance.uniform(5.0, 6.6)), color)
                    x += wide
            hanging_lamp(scene, (3.0, 0.0, -1.0), peak - 2.0, 0.08, 2.3)
        scene.thing(5, 2)
        for x0, x1, y0, y1 in ((-w, w, -w, -w + 3.4), (-w, w, w - 3.4, w), (-w, -w + 3.4, -w + 3.4, w - 3.4), (w - 3.4, w, -w + 3.4, w - 3.4)):
            scene.box((x0, y0, 0.0), (x1, y1, curb), CONCRETE, 0.3)
        a = w - 1.4
        ring = [(-a, -a, curb + 0.4), (a, -a, curb + 0.4), (a, a, curb + 0.4), (-a, a, curb + 0.4)]
        top = (0.0, 0.0, peak)
        for k in range(4):
            p, q = ring[k], ring[(k + 1) % 4]
            scene.thing(2, 1)
            scene.tube([p, q], 1.0, ZINC_LIGHT, 8)
            scene.tube([p, top], 0.85, ZINC_LIGHT, 8)
        for k in range(4):
            glaze(scene, (ring[k], ring[(k + 1) % 4], top), broken and k + 1)
        scene.thing(2, 1)
        scene.turned((0, 0, peak - 0.8), [(2.0, 0.0), (1.7, 1.2), (0.6, 2.0), (0.02, 3.2)], ZINC, 14)


# ---------------------------------------------------------------------------------- the stairs' house ---


class StairHouse:
    """The little house over the stairs: brick, its roof of sheets falling away from the door as the stairs do."""

    WIDE, DEEP, FRONT_HIGH, BACK_HIGH = 56.0, 50.0, up(57), up(38)
    DOOR_WIDE, DOOR_HIGH = 26.0, up(48)  # the leaf's head where a house door's is, as today

    def __init__(self, scene):
        w, d = self.WIDE / 2, self.DEEP / 2
        flat(scene)
        flashing(scene, -w, w, -d, d)
        x0, x1, high = -19.0, -19.0 + self.DOOR_WIDE, self.DOOR_HIGH
        scene.thing(5, 2)
        colors = (BUFF, BUFF_LIGHT, BUFF_DARK, BUFF_MORTAR)
        masonry(scene, -w, w, -d, d, 0.0, self.FRONT_HIGH, colors, 5, [(x0 - 2, x1 + 2, 2.6, high + 2.6)], self.BACK_HIGH)
        self.inside(scene, x0, x1, -d + 3.0, d - 2.0)
        self.door(scene, x0, x1, -d, high)
        self.beside(scene, x1 + 9.0, -d)
        self.roof(scene, w, d)

    def inside(self, scene, x0, x1, y0, y1):
        scene.thing(2, 1)
        scene.box((x0 - 8, y1 - 3, -10), (x1 + 8, y1, self.BACK_HIGH), CREAM)
        scene.box((x0 - 8, y0, 0.0), (x1 + 8, y0 + 10, 2.0), "8a6a4c")
        for k in range(5):  # the rail of the stairs that go down behind the door
            scene.tube([(x0 + 3 + k * 5, y0 + 11, 2.0), (x0 + 3 + k * 5, y0 + 11, 22.0)], 0.5, IRON, 6)
        scene.tube([(x0, y0 + 11, 22.0), (x1, y0 + 11, 22.0)], 0.9, WOOD_DARK, 8)
        hanging_lamp(scene, ((x0 + x1) / 2 + 1, y0 + 9, 41.0), 58.0, 0.12, 3.0)

    def door(self, scene, x0, x1, y, high):
        scene.thing(3, 2)
        scene.box((x0 - 4.5, y - 5.0, 0.0), (x1 + 4.5, y, 2.6), CONCRETE, 0.4)  # the step
        scene.thing(3, 2)
        scene.frame(x0 - 2, x1 + 2, 2.6, high + 2.6, y - 1.0, y + 3.0, (2.0, 2.0, 0.0, 2.6), "5f6a6c", 0.25)
        scene.thing(3, 1)
        leaf, dark = "71807f", "5c6a6a"
        a, b, low = x0 + 8.0, x1 - 8.0, high * 0.56
        top = high * 0.88
        for p, q, r, s in ((x0, a, 2.8, high), (b, x1, 2.8, high), (a, b, 2.8, low), (a, b, top, high)):
            scene.box((p, y + 0.6, r), (q, y + 2.2, s), leaf)
        scene.panel(x0 + 2.6, x1 - 2.6, 7.0, low - 5.0, y + 0.2, 1.4, dark, leaf, 0.5)
        scene.thing(2, 1)
        scene.frame(a - 0.9, b + 0.9, low - 0.9, top + 0.9, y - 0.1, y + 1.0, 1.1, dark, 0.2)
        scene.glass(a, b, low, top, y + 1.0, 0.4, lean=0.01)
        scene.box((x0 + 1.5, y - 0.1, 3.2), (x1 - 1.5, y + 0.6, 6.2), ZINC)  # the plate at its foot
        for z in (10.0, 32.0, 54.0):
            scene.box((x0 - 0.7, y - 0.6, z), (x0 + 1.0, y + 0.6, z + 3.4), ZINC_DARK, 0.2)
        scene.thing(2, 1)
        scene.tube([(x1 - 4.0, y + 0.6, 27.0), (x1 - 4.0, y - 1.8, 27.0), (x1 - 4.0, y - 1.8, 33.0), (x1 - 4.0, y + 0.6, 33.0)],
                   0.6, ZINC_LIGHT, 8)  # fmt: skip
        scene.box((x1 - 4.9, y, 35.0), (x1 - 3.1, y + 0.7, 37.2), BRASS, 0.2)
        rusted(scene, (x0 + 1.0, y + 0.55, 12.0), 5.0, 3.6, 3)

    def beside(self, scene, x, y):
        """A lamp over a bucket, beside the door."""
        scene.thing(2, 1)
        scene.box((x - 2.2, y - 1.2, 52.0), (x + 2.2, y, 56.0), IRON, 0.2)
        scene.tube([(x, y - 1.0, 55.0), (x, y - 4.0, 56.5), (x, y - 5.4, 55.0)], 0.5, IRON, 8)
        scene.turned((x, y - 5.4, 51.0), [(3.4, 0.0), (2.0, 2.6), (0.8, 4.0), (0.02, 4.4)], "4d5b52", 18)
        scene.ball((x, y - 5.4, 51.0), (1.5, 1.5, 1.5), "e9dfc4")
        scene.thing(3, 2)
        scene.turned((x + 1.0, y - 5.0, 0.0), [(3.0, 0.0), (3.9, 7.0), (4.2, 7.2), (4.2, 7.9), (3.6, 7.9), (3.4, 4.0)], ZINC, 18)
        scene.tube([(x - 1.6, y - 5.0, 7.4), (x - 0.2, y - 6.6, 3.5), (x + 2.4, y - 6.6, 3.5), (x + 4.6, y - 5.0, 7.4)],
                   0.3, IRON, 6)  # fmt: skip

    def roof(self, scene, w, d):
        a, b = self.FRONT_HIGH, self.BACK_HIGH
        out = 3.2
        x0, x1, y0, y1 = -w - out, w + out, -d - out - 1.5, d + out

        def at(x, y, lift=0.0):
            return x, y, a + (b - a) * (y + d) / (2 * d) + 1.0 + lift

        scene.thing(5, 2)
        points = [at(x, y, lift) for lift in (0.0, 2.4) for x, y in ((x0, y0), (x1, y0), (x1, y1), (x0, y1))]
        faces = [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
        scene.add(points, faces, "6f6a6c")
        n = 8
        for k in range(n + 1):  # the seams where two sheets are folded together
            x = x0 + 0.5 + (x1 - x0 - 1.0) * k / n
            scene.thing(0, 1)
            scene.tube([at(x, y0 + 0.1, 2.6), at(x, y1, 2.6)], 0.6, "837d7e", 6)
        scene.thing(2, 1)
        scene.tube([at(x0 - 0.2, y0 - 1.0, 0.6), at(x1 + 0.2, y0 - 1.0, 0.6)], 1.3, ZINC, 10)  # its gutter
        for x, y, r in ((-12.0, 4.0, 4.0), (16.0, -12.0, 3.0)):
            ring = [(x + r * math.cos(TAU * k / 9) * (1 + 0.2 * (k % 2)), y + 1.5 * r * math.sin(TAU * k / 9)) for k in range(9)]
            scene.thing(0, 0)
            scene.add([at(*p, 2.46) for p in ring], [tuple(range(9))], blend(RUST, "6f6a6c", 0.4))


# ---------------------------------------------------------------------------------- machines ---


def ring(scene, at, profile, color, sides=32):
    """A thing turned on a lathe that is open at both ends: `profile` are (radius, height)."""
    x, y, z = at
    points = [(x + r * math.cos(TAU * k / sides), y + r * math.sin(TAU * k / sides), z + h) for r, h in profile for k in range(sides)]
    scene._skin(points, len(profile), sides, color, True, "solid", [])


def fan(scene, at, r, blades=4, turn=0.3, deep=7.0):
    """A fan seen from above in its round opening: a dark well whose far wall shows, dark blades down in it, and a small
    pale hub."""
    x, y, z = at
    scene.thing(1, 0)
    ring(scene, (x, y, z), [(r, -0.2), (r, -deep)], WELL)
    scene.turned((x, y, z - deep - 0.3), [(r, 0.0), (r, 0.3)], BLACK, 32)
    part = TAU / blades
    for k in range(blades):
        a = turn + part * k
        points = [(1.4, a), (r * 0.6, a - part * 0.10), (r * 0.92, a - part * 0.06), (r * 0.92, a + part * 0.22),
                  (r * 0.92, a + part * 0.46), (r * 0.6, a + part * 0.42), (1.4, a + part * 0.6)]  # fmt: skip
        lift = (0.0, 0.0, 0.0, 0.5, 1.0, 1.0, 1.0)
        scene.thing(0, 0)
        scene.add([(x + q * math.cos(b), y + q * math.sin(b), z - deep * 0.6 + e) for (q, b), e in zip(points, lift, strict=True)],
                  [tuple(range(7))], BLADE)  # fmt: skip
    scene.thing(0, 0)
    scene.turned((x, y, z - deep * 0.6), [(2.0, 0.0), (2.0, 1.8), (0.02, 2.2)], ZINC_LIGHT, 16)


def holed_top(scene, x0, x1, y0, y1, z0, z1, holes, color):
    """A level sheet with round openings: `holes` are (x, y, r)."""
    edges = [x0, *((a[0] + b[0]) / 2 for a, b in zip(holes, holes[1:], strict=False)), x1]
    for (x, y, r), a, b in zip(holes, edges, edges[1:], strict=False):
        n, inner, outer = 32, [], []
        corners = [math.atan2(q - y, p - x) % TAU for p in (a, b) for q in (y0, y1)]
        for t in sorted({*(TAU * k / n for k in range(n)), *corners}):
            c, s = math.cos(t), math.sin(t)
            reach = min((b - x) / c if c > 1e-9 else (a - x) / c if c < -1e-9 else 1e9,
                        (y1 - y) / s if s > 1e-9 else (y0 - y) / s if s < -1e-9 else 1e9)  # fmt: skip
            inner.append((x + r * c, y + r * s))
            outer.append((x + reach * c, y + reach * s))
        m = len(inner)
        points = [(*p, z) for z in (z0, z1) for ring in (inner, outer) for p in ring]
        faces = []
        for i in range(m):
            j = (i + 1) % m
            faces += [(2 * m + i, 3 * m + i, 3 * m + j, 2 * m + j), (m + i, m + j, 3 * m + j, 3 * m + i),
                      (i, 2 * m + i, 2 * m + j, j)]  # fmt: skip
        scene.add(points, faces, color)


def louvres(scene, x0, x1, y, z0, n, color, behind=BLACK):
    """Slats across an opening, each three rows of the picture over the last, tipped so that the rain runs off, and the
    dark of the machine between them."""
    step = up(3)
    scene.box((x0, y + 1.6, z0), (x1, y + 2.0, z0 + n * step), behind)
    for k in range(n):
        z = z0 + k * step
        points = [(x, q, r) for x in (x0, x1) for q, r in ((y - 0.5, z), (y - 0.5, z + 0.35), (y + 0.5, z + step * 0.55), (y + 0.5, z + step * 0.45))]
        faces = [(0, 1, 2, 3)[::-1], (4, 5, 6, 7), *((i, (i + 1) % 4, 4 + (i + 1) % 4, 4 + i) for i in range(4))]
        scene.add(points, faces, color)


class Condenser:
    """The outer half of a cooling machine: a dark box of slats under a pale lid that stands out over it, a fan down in
    the lid's round opening, on two rails."""

    def __init__(self, scene):
        flat(scene)
        lid, w, high = 12.4, 10.8, 25.0
        for y in (-8.0, 8.0):
            scene.thing(3, 2)
            scene.box((-14.0, y - 2.0, 0.0), (14.0, y + 2.0, 3.0), CONCRETE, 0.3)
        scene.thing(5, 2)
        scene.box((-w, -w, 3.0), (w, w, 5.4), FRONT_DARK, 0.3)
        scene.box((-w + 2, -w + 2.4, 5.0), (w - 2, w - 2, high - 8), BLACK)
        for x in (-w, w - 2.2):
            for y in (-w, w - 2.2):
                scene.box((x, y, 5.0), (x + 2.2, y + 2.2, high - 2.0), FRONT, 0.3)
        louvres(scene, -w + 2.2, w - 2.2, -w + 0.8, 5.8, 4, FRONT)
        scene.box((-w - 0.1, -w - 0.1, high - 5.4), (w + 0.1, -w + 2.4, high - 2.4), BLACK)  # the shade under the lid
        scene.thing(3, 2)
        holed_top(scene, -lid, lid, -lid, lid, high - 2.4, high, [(0.0, 0.0, 9.6)], LID)
        fan(scene, (0, 0, high), 9.6)
        scene.thing(2, 1)
        scene.box((3.4, -w - 0.5, 11.0), (8.4, -w + 0.4, 16.0), FRONT_DARK, 0.2)
        scene.box((4.2, -w - 0.7, 13.2), (7.6, -w - 0.4, 15.2), SHEET)
        rusted(scene, (-w + 0.2, -w - 0.1, 5.2), 6.0, 2.2, 4)
        scene.thing(2, 1)  # its two pipes, one in a black sleeve
        scene.tube([(-w + 1, 3, 9.0), (-15.4, 3, 9.0), (-15.4, 3, 0.2)], 1.1, TARRED, 8)
        scene.tube([(-w + 1, -1.5, 8.0), (-14.6, -1.5, 8.0), (-14.6, -1.5, 0.2)], 0.6, "b0714a", 8)


class AirHandler:
    """The large cooling machine: a dark cabinet two meters long on a frame, a door in its side, slats, a pale lid that
    stands out over it with two fans down in it, and the duct that brings the air down into the house."""

    def __init__(self, scene):
        flat(scene)
        w, d, low, high = 24.2, 13.8, 5.0, 35.0
        for x in (-22.0, -1.5, 19.0):
            scene.thing(3, 2)
            scene.box((x, -15.0, 0.0), (x + 3.0, 15.0, 2.2), CONCRETE, 0.3)
        scene.thing(3, 1)
        for y in (-15.0, 13.0):
            scene.box((-25.0, y, 2.2), (25.0, y + 2.0, low), IRON, 0.2)
        scene.thing(5, 2)
        scene.box((-w, -d + 3.0, low), (w, d, high - 9.0), FRONT)
        scene.box((-w, d - 1.0, high - 9.0), (w, d, high - 2.4), FRONT)
        scene.box((-w, -d + 1.0, high - 9.0), (w, -d + 1.6, high - 2.4), BLACK)
        scene.box((-w - 0.1, -d - 0.3, high - 5.4), (w + 0.1, -d + 1.6, high - 2.4), BLACK)  # the shade under the lid
        for x0, x1 in ((-w, -w + 1.6), (-6.0, -4.4), (w - 1.6, w)):
            scene.box((x0, -d, low), (x1, -d + 4.0, high - 2.4), FRONT, 0.2)
        scene.box((-w, -d, low), (w, -d + 4, low + 2.4), FRONT_DARK, 0.2)
        scene.thing(3, 1)  # the door to its inside
        scene.box((-w + 2.0, -d + 0.3, low + 3.0), (-6.4, -d + 3.4, high - 5.8), FRONT, 0.3)
        scene.panel(-w + 4.0, -8.4, low + 5.0, high - 7.8, -d + 0.2, 0.9, FRONT_DARK, FRONT, 0.4)
        scene.thing(2, 1)
        for z in (low + 6.0, high - 11.0):
            scene.box((-w + 1.2, -d - 0.5, z), (-w + 3.0, -d + 0.5, z + 2.6), ZINC_DARK, 0.2)
        scene.tube([(-9.0, -d + 0.2, 17.0), (-9.0, -d - 1.2, 17.0), (-9.0, -d - 1.2, 21.5), (-9.0, -d + 0.2, 21.5)], 0.5, IRON, 8)
        scene.thing(3, 1)
        scene.frame(-4.0, w - 1.8, low + 3.0, high - 5.6, -d - 0.2, -d + 2.0, 1.3, FRONT_DARK, 0.2)
        louvres(scene, -2.8, w - 3.0, -d + 0.8, low + 4.5, 5, FRONT)
        scene.thing(4, 2)
        holes = [(-12.4, 0.0, 10.4), (12.4, 0.0, 10.4)]
        holed_top(scene, -25.8, 25.8, -15.8, 15.8, high - 2.4, high, holes, LID)
        for (x, _y, r), turn in zip(holes, (0.2, 0.9), strict=True):
            fan(scene, (x, 0.0, high), r, 4, turn)
        rusted(scene, (4.0, -15.85, high - 0.2), 7.0, 2.1, 8)
        rusted(scene, (-w + 0.3, -d - 0.1, low + 2.2), 8.0, 2.0, 9)
        # The duct out of its side and down.
        scene.thing(4, 2)
        scene.box((w, -7.0, 11.0), (30.0, 7.0, 25.0), DUCT, 0.3)
        scene.thing(4, 2)
        scene.box((29.0, -7.6, 0.0), (42.0, 7.6, 24.6), DUCT, 0.5)
        scene.box((28.6, -8.2, 23.2), (42.6, 8.2, 25.0), ZINC_LIGHT, 0.2)
        scene.thing(2, 1)
        for z in (1.0, 12.0):
            scene.box((28.4, -8.2, z), (42.6, 8.2, z + 1.4), ZINC, 0.2)
        rusted(scene, (31.0, -7.7, 12.0), 8.0, 4.0, 12)


class Blower:
    """The fan that blows a kitchen's air out: a drum whose side is a snail's, its round mouth to the street, and a wheel
    of blades turning in it. `turn` is how far the wheel has gone."""

    def __init__(self, scene, turn=0.0):
        flat(scene)
        scene.thing(5, 2)
        scene.box((-16, -11, 0.0), (16, 11, 5.0), CONCRETE, 0.4)
        scene.thing(3, 2)
        scene.box((-14, -9.5, 5.0), (14, 9.5, 6.6), IRON, 0.2)
        x, z, r = 2.0, 19.5, 9.0  # the middle of its mouth
        n = 48
        outline = []
        for k in range(n):
            a = TAU * k / n
            c, s = math.cos(a), math.sin(a)
            q = 12.6 + 2.0 * (((a / TAU) + 0.75) % 1.0)
            if s < 0:  # its foot is square
                q = min(q * 1.6, (z - 6.6) / -s, 13.4 / abs(c) if abs(c) > 1e-6 else 1e9)
            outline.append((x + q * c, z + q * s))
        mouth = [(x + r * math.cos(TAU * k / n), z + r * math.sin(TAU * k / n)) for k in range(n)]
        front, back = -8.5, 8.5
        scene.thing(5, 2)
        points = [(p, front, q) for p, q in mouth] + [(p, front, q) for p, q in outline]
        points += [(p, back, q) for p, q in outline]
        ring = [(k, (k + 1) % n, n + (k + 1) % n, n + k) for k in range(n)]
        scene.add(points, [f[::-1] for f in ring], ZINC)
        scene.add(points, [(n + k, n + (k + 1) % n, 2 * n + (k + 1) % n, 2 * n + k) for k in range(n)], "a6adad", True)
        scene.add([(p, back, q) for p, q in outline], [tuple(range(n))], ZINC_DARK)
        scene.thing(2, 1)
        for y in (front, back - 1.2):  # the two seams of the drum
            path = [(x + (p - x) * 1.03, y, z + (q - z) * 1.03) for p, q in outline]
            scene.tube([*path, path[0]], 0.6, ZINC_LIGHT, 6)
        scene.thing(2, 1)
        for k in range(n):  # the inside of the mouth
            j = (k + 1) % n
            (a, b), (c, d) = mouth[k], mouth[j]
            scene.add([(a, front, b), (c, front, d), (c, 4.0, d), (a, 4.0, b)], [(0, 1, 2, 3)], ZINC_DARK)
        scene.add([(p, 4.0, q) for p, q in mouth], [tuple(range(n))], BLACK)
        scene.thing(2, 1)
        path = [(x + (p - x) * 1.04, front - 0.4, z + (q - z) * 1.04) for p, q in mouth]
        scene.tube([*path, path[0]], 1.0, ZINC_LIGHT, 8)
        for k in range(6):
            a = turn + TAU * k / 6
            scene.thing(1, 1)
            corners = [(1.6, a - 0.35, 1.0), (r * 0.9, a - 0.3, 1.5), (r * 0.9, a + 0.22, -3.0), (1.6, a + 0.35, -2.0)]
            scene.add([(x + q * math.cos(b), y, z + q * math.sin(b)) for q, b, y in corners], [(0, 1, 2, 3)], ZINC_LIGHT)
        scene.thing(1, 1)
        scene.turned_out((x, 1.0, z), [(2.6, 0.0), (2.6, 4.4), (1.4, 5.4)], IRON, 16)
        # The motor and its belt guard, at the west side.
        scene.thing(3, 2)
        scene.box((-15.5, -4.0, 6.6), (-12.0, 5.0, 15.0), "5c6f80", 0.5)
        rusted(scene, (-8.0, front - 0.1, 11.0), 6.0, 4.0, 5)
        rusted(scene, (9.6, front - 0.1, 10.4), 4.0, 3.2, 6)


class Mushroom:
    """A fan over a bathroom's shaft, as on the roofs of `docs/reference/firefighters-on-roof-01.jpg`: a plate on a curb,
    a dark slot all round with ribs in it, over it a wide flat hood, and on that the low drum of the motor."""

    ROUND = 15.0

    def __init__(self, scene):
        flat(scene)
        flashing(scene, -11, 11, -11, 11)
        scene.thing(4, 2)
        scene.box((-11, -11, 0.0), (11, 11, 4.4), CONCRETE, 0.4)
        scene.thing(2, 1)
        scene.box((-13, -13, 4.4), (13, 13, 5.8), ZINC_LIGHT, 0.3)
        r, low, high = self.ROUND, 5.8, 13.2
        scene.thing(2, 1)
        scene.turned((0, 0, low), [(r - 3.6, 0.0), (r - 3.6, high - low + 1.0)], BLACK, 32)
        for k in range(14):
            a = TAU * k / 14 + 0.11
            x, y = (r - 2.9) * math.cos(a), (r - 2.9) * math.sin(a)
            scene.tube([(x, y, low), (x, y, high + 0.6)], 0.6, ZINC_LIGHT, 6)
        scene.thing(5, 2)
        hood = [(r - 1.2, 0.0), (r, 0.0), (r, 1.5), (r - 1.6, 2.6), (r - 5.0, 4.0), (r - 6.6, 4.4)]
        scene.turned((0, 0, high), hood, ZINC, 40)
        for k in range(10):  # the seams of the hood
            a = TAU * k / 10 + 0.2
            path = [((q + 0.1) * math.cos(a), (q + 0.1) * math.sin(a), high + z + 0.1) for q, z in hood[2:]]
            scene.thing(0, 0)
            scene.tube(path, 0.32, ZINC_DARK, 5)
        scene.thing(4, 2)
        scene.turned((0, 0, high + 4.0), [(8.8, 0.0), (8.8, 0.8), (7.8, 1.0), (6.9, 5.4)], "8b9293", 28)
        scene.thing(1, 1)
        scene.turned((0, 0, high + 9.3), [(6.9, 0.0), (6.9, 0.7), (6.2, 0.9)], ZINC, 28)
        scene.thing(0, 0)
        ring = [(a, r + 0.1, high + 1.3) for a in (-1.15, -1.0, -0.85, -0.7)]
        ring += [(a, r + 0.1, high + z) for a, z in ((-0.7, 0.5), (-0.85, 0.1), (-1.0, 0.6), (-1.15, 0.2))]
        scene.add([(q * math.cos(t), q * math.sin(t), z) for t, q, z in ring], [tuple(range(8))], RUST)


class Flues:
    """Three pipes out of one plate: an open one, one under a hat, and one that bends down."""

    def __init__(self, scene):
        flat(scene)
        scene.thing(5, 2)
        scene.box((-15, -8, 0.0), (15, 8, 3.2), CONCRETE, 0.4)

        def collar(x, r):
            scene.thing(2, 1)
            scene.turned((x, 0, 3.0), [(r + 1.8, 0.0), (r + 1.5, 0.5), (r + 0.3, 3.0)], TARRED, 20)

        def band(x, r, z):
            scene.turned((x, 0, z), [(r, 0.0), (r + 0.45, 0.2), (r + 0.45, 1.4), (r, 1.6)], ZINC_DARK, 20)

        collar(-9.0, 3.3)
        scene.thing(4, 2)
        scene._skin([(-9.0 + r * math.cos(a), r * math.sin(a), h) for r, h in ((3.3, 4.0), (3.3, 37.0), (3.9, 37.4), (3.9, 40.6),
                     (3.1, 40.6), (3.1, 30.0)) for a in (TAU * i / 24 for i in range(24))], 6, 24, ZINC, True, "solid", [])  # fmt: skip
        scene.turned((-9.0, 0, 37.0), [(3.1, 0.0), (3.1, 0.2)], BLACK, 20)
        band(-9.0, 3.3, 20.0)
        collar(1.0, 2.7)
        scene.thing(4, 2)
        scene.turned((1.0, 0, 4.0), [(2.7, 0.0), (2.7, 25.0)], "a6adad", 24)
        band(1.0, 2.7, 15.0)
        for k in range(3):
            a = TAU * k / 3 - 0.6
            scene.tube([(1 + 2.5 * math.cos(a), 2.5 * math.sin(a), 28.0), (1 + 2.5 * math.cos(a), 2.5 * math.sin(a), 32.0)], 0.4, IRON, 6)
        scene.thing(4, 2)
        scene.turned((1.0, 0, 31.4), [(5.0, 0.0), (5.0, 0.5), (0.02, 4.4)], ZINC, 24)
        collar(10.0, 2.2)
        scene.thing(4, 2)
        path = [(10.0, 0, 4.0), (10.0, 0, 19.0)]
        path += [(10.0, -3.6 + 3.6 * math.cos(a), 19.0 + 3.6 * math.sin(a)) for a in (TAU * k / 16 for k in range(1, 8))]
        path += [(10.0, -7.2, 18.4), (10.0, -7.2, 16.6)]
        scene.tube(path, 2.2, ZINC, 20)
        band(10.0, 2.2, 11.0)
        scene.thing(0, 0)
        rusted(scene, (-10.8, -3.1, 20.0), 3.4, 6.0, 7, 0.4)


class PipeRun:
    """Two gas pipes that come out of the roof, run along on two stands, and go in again, with a valve and a meter."""

    def __init__(self, scene):
        flat(scene)
        for x in (-11.0, 11.0):
            scene.thing(3, 2)
            scene.box((x - 3.4, -8.0, 0.0), (x + 3.4, 8.0, 2.4), CONCRETE, 0.3)
            scene.thing(2, 1)
            for y in (-6.2, 6.2):
                scene.box((x - 0.8, y - 0.8, 2.4), (x + 0.8, y + 0.8, 18.6), IRON, 0.2)
            for z in (7.6, 16.4):
                scene.box((x - 0.8, -7.0, z), (x + 0.8, 7.0, z + 1.4), IRON, 0.2)
        for y, z, color in ((3.0, 20.4, "a98f5a"), (-3.0, 11.4, "b39a64")):
            def bend(x, way, y=y, z=z):
                return [(x + way * 3.0 * (1 - math.cos(a)), y, z - 3.0 + 3.0 * math.sin(a)) for a in (TAU * k / 24 for k in range(7))]
            end = 18.0
            path = [(-end, y, 0.2), *bend(-end, 1), *bend(end, -1)[::-1], (end, y, 0.2)]
            scene.thing(4, 2)
            scene.tube(path, 2.3, color, 18)
            scene.thing(1, 1)
            for x in (-14.0, -5.0, 14.0):
                scene.tube([(x - 0.8, y, z), (x + 0.8, y, z)], 3.2, blend(color, "000000", 0.18), 18)
            for x in (-end, end):
                scene.turned((x, y, 0.0), [(4.6, 0.0), (4.2, 0.6), (2.6, 2.4)], TARRED, 18)
        scene.thing(2, 1)  # the valve, its wheel to the street
        scene.box((1.2, -5.6, 8.8), (6.2, -0.4, 14.0), "8a6c3c", 0.8)
        scene.tube([(3.7, -5.0, 11.4), (3.7, -9.0, 11.4)], 0.6, IRON, 8)
        wheel = [(3.7 + 3.6 * math.cos(TAU * k / 20), -9.0, 11.4 + 3.6 * math.sin(TAU * k / 20)) for k in range(20)]
        scene.tube([*wheel, wheel[0]], 0.62, "a5473a", 8)
        for k in range(4):
            a = TAU * k / 4 + 0.4
            scene.tube([(3.7, -9.0, 11.4), (3.7 + 3.4 * math.cos(a), -9.0, 11.4 + 3.4 * math.sin(a))], 0.4, "a5473a", 6)
        scene.thing(2, 1)  # the meter on the upper pipe
        scene.tube([(-1.0, 3.0, 22.0), (-1.0, 3.0, 25.0)], 0.7, IRON, 8)
        scene.turned_out((-1.0, 4.2, 27.4), [(3.0, 0.0), (3.0, 2.4)], BRASS, 20)
        scene.turned_out((-1.0, 1.7, 27.4), [(2.3, 0.0), (2.3, 0.15)], CREAM, 20)


# ---------------------------------------------------------------------------------- ducts ---

WEST, EAST, SOUTH, NORTH = 1, 2, 4, 8  # a duct's neighbors, as the game counts them


class Duct:
    """A tile of a duct 50 cm wide, joined to its neighbors at the tile's edges. An end that joins nothing is a bend
    down with an open mouth, and every piece stands on feet."""

    LOW, HIGH, HALF, REACH = 7.0, 19.0, 6.2, 25.0  # half a tile's depth, in units, is 24.9

    def __init__(self, scene, links):
        flat(scene)
        low, high, h = self.LOW, self.HIGH, self.HALF
        ways = [way for way in (WEST, EAST, SOUTH, NORTH) if links & way]
        self.scene = scene
        # It runs on past the tile, where its neighbor's begins, and is cut there.
        runs = {WEST: (-60.0, 0.0, -h, h), EAST: (0.0, 60.0, -h, h), SOUTH: (-h, h, -90.0, 0.0), NORTH: (-h, h, 0.0, 90.0)}
        straight = links in (WEST | EAST, SOUTH | NORTH)
        self.feet(links)
        scene.thing(5, 2)
        for way in ways:
            x0, x1, y0, y1 = runs[way]
            scene.box((x0, y0, low), (x1, y1, high), ZINC)
        if not straight:
            scene.box((-h + 0.1, -h + 0.1, low + 0.1), (h - 0.1, h - 0.1, high - 0.1), ZINC)
        if not straight:
            self.knee(ways)
        self.joints(ways, straight)

    def feet(self, links):
        scene, h = self.scene, self.HALF
        places = []
        if links & (WEST | EAST):
            places += [(x, 0.0, True) for x in ((-9.0,) if links & WEST else ()) + ((9.0,) if links & EAST else ())]
        if links & (SOUTH | NORTH):
            places += [(0.0, y, False) for y in ((-14.0,) if links & SOUTH else ()) + ((14.0,) if links & NORTH else ())]
        for x, y, runs_across in places:
            a, b = (1.2, h + 1.6) if runs_across else (h + 1.6, 1.2)
            scene.thing(2, 1)
            for k in (-1, 1):
                p, q = (x, y + k * b) if runs_across else (x + k * a, y)
                scene.box((p - 2.2, q - 2.2, 0.0), (p + 2.2, q + 2.2, 1.4), CONCRETE, 0.2)
                scene.box((p - 0.8, q - 0.8, 1.4), (p + 0.8, q + 0.8, self.LOW), IRON, 0.1)
            scene.box((x - a - 0.8, y - b - 0.8, self.LOW - 1.2), (x + a + 0.8, y + b + 0.8, self.LOW), IRON, 0.1)

    def knee(self, ways):
        """Where a duct ends, turns or parts: a box a little wider than it, and at an end a hood over its mouth."""
        scene, h, low, high = self.scene, self.HALF + 0.9, self.LOW - 0.7, self.HIGH + 0.9
        scene.thing(3, 2)
        if len(ways) > 1:
            scene.box((-h, -h, low), (h, h, high), ZINC, 0.5)
            scene.thing(0, 1)
            scene.box((-h + 2.4, -h + 2.4, high), (h - 2.4, h - 2.4, high + 0.4), ZINC_LIGHT, 0.2)
            return
        # The hood leans away from the duct, its mouth turned down, with wire over it.
        (way,) = ways
        dx, dy = {WEST: (1, 0), EAST: (-1, 0), SOUTH: (0, 1), NORTH: (0, -1)}[way]
        a = self.HALF + 1.2

        def at(along_it, across, z):
            return dx * along_it - dy * across, dy * along_it + dx * across, z

        side = [(-3.0, low), (-3.0, high), (4.0, high), (10.0, high - 5.0), (10.0, low - 2.0), (4.5, low)]
        points = [at(p, w, z) for w in (-a, a) for p, z in side]
        n = len(side)
        faces = [tuple(range(n)), tuple(range(n, 2 * n))[::-1], *((k, n + k, n + (k + 1) % n, (k + 1) % n) for k in range(n))]
        scene.add(points, faces, ZINC)
        scene.thing(1, 1)
        b = a - 1.3
        mouth = [at(10.08, w, z) for w, z in ((-b, low - 0.8), (b, low - 0.8), (b, high - 6.2), (-b, high - 6.2))]
        scene.add(mouth, [(0, 1, 2, 3)], BLACK)
        for k in range(1, 5):
            w = -b + 2 * b * k / 5
            scene.tube([at(10.3, w, low - 0.8), at(10.3, w, high - 6.2)], 0.28, ZINC_LIGHT, 5)

    def joints(self, ways, straight):
        """The flanges two lengths are screwed together by, and rust under them."""
        scene, h = self.scene, self.HALF + 0.7
        low, high = self.LOW - 0.5, self.HIGH + 0.6
        for way in ways:
            for at in (0.0, 16.0) if straight and way in (EAST, NORTH) else (16.0,):
                k = 1 if way in (EAST, NORTH) else -1
                at *= k * (1.0 if way in (WEST, EAST) else 24.9 / 16.0)
                scene.thing(1, 1)
                if way in (WEST, EAST):
                    scene.box((at - 0.8, -h, low), (at + 0.8, h, high), ZINC_LIGHT, 0.2)
                else:
                    scene.box((-h, at - 1.0, low), (h, at + 1.0, high), ZINC_LIGHT, 0.2)
        scene.thing(0, 0)
        old = blend(RUST, ZINC, 0.35)
        if EAST in ways:
            rusted(scene, (11.6, -self.HALF, self.HIGH - 0.6), 3.6, 5.0, 21, color=old)
        if NORTH in ways:
            level_rust(scene, (-2.6, 20.4, self.HIGH), 2.6, 2.6, 8, old)
        if EAST in ways and not straight:
            level_rust(scene, (11.4, 1.8, self.HIGH), 2.6, 3.0, 5, old)


def made(build):
    """A scene with one thing in it."""
    scene = Scene()
    build(scene)
    return scene
