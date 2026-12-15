"""Models a shop front and a house door with their rooms behind them, at people's scale, and renders them.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python-exit-code 1 --python fronts.py -- --out DIR [--only NAME ...]

Sizes are the plan's: a floor of 64 pixels of the picture, a bay of 64, a shop of two bays, a door whose opening is 54
high and 32 wide and the head of its leaf at 48. `drawing.py` beside this file has the shapes, the camera and the light.

A shop is made from a `ShopLook`: the colors of its front, those of its room in a `RoomLook`, and the `Goods` it sells,
which fill its window, its shelves and its counter and are what its sign shows. Another shop is another `ShopLook`, and
for a new kind of shop another class of `Goods`. A house door is made from a `DoorLook`, its colors. There is one of
each here.

For each picture DIR gets NAME.png, the front alone at the game's size on a transparent ground, and for
the shop and the door alone NAME_fine.png, eight times finer.
"""

import argparse
import itertools
import math
import random
import sys
from dataclasses import dataclass
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))

from drawing import C, Picture, Renders, S, Scene, blend, save, smaller, up  # noqa: E402

FLOOR = up(64)  # a floor's height, in units
BAY = 64
BEYOND = 96  # the house and its sidewalk run on so far past a picture, since what lies beyond its edge gives light too
TAU = math.tau

# The colors of the rough fronts, where they have the thing.
STONE, STONE_DARK, STEP, PLINTH = "b9ac96", "a09380", "b3a48d", "87796b"
IRON, IRON_LIGHT = "4b4348", "6a6266"
BRASS, BRASS_DARK = "d0a44c", "a88238"
SASH = "a2988a"
CREAM = "cfc3a7"
WOOD, WOOD_LIGHT, WOOD_DARK = "8b6c4b", "a3825c", "6b4f36"
CRUST, CRUST_LIGHT, CRUST_DARK, CRUMB = "b9803f", "cc9a58", "9a6530", "e6c88e"
WICKER, WICKER_DARK = "b08a52", "8d6b3d"
CARD = "e8dfc8"


@dataclass(frozen=True)
class Brick:
    wall: str
    light: str
    dark: str
    mortar: str


OCHER = Brick("b09a7c", "b8a386", "a58f71", "9c876b")


@dataclass(frozen=True)
class DoorLook:
    paint: str
    panel: str
    runner: str  # the carpet on the stairs behind it


GREEN_DOOR = DoorLook("45604f", "38503f", "8c4a40")


# ---------------------------------------------------------------------------------- the wall ---


def ground(scene, x0, x1):
    """The sidewalk before the house in slabs 16 by 16 pixels, each a stone of its own."""
    scene.thing(0, 2)
    chance = random.Random(4)
    scene.box((x0, -100 / S, -2.0), (x1, 3.0, -0.2), "817361", kind="ground")
    for row in range(6):
        for n in range(x0 // 16 - 2, x1 // 16 + 1):
            x = n * 16 + (8 if row % 2 else 0)
            a, b = max(x, x0), min(x + 15.2, x1)
            if b > a:
                tone = chance.choice(("968774", "968774", "9a8b78", "918270"))
                far, near = -(row * 16) / S, -(row * 16 + 15.2) / S
                scene.box((a, near, -1.0), (b, far, 0.0), tone, 0.12, kind="ground")


def wall(scene, x0, x1, rows, holes, brick, seed):
    """The wall from `x0` to `x1`, `rows` pixels high, with its holes cut: mortar 5 deep, and in it every brick as a
    stone of its own that stands a little more or less out of it. Nine bricks go to a bay, so that the joints of one
    piece of wall meet those of the next. `holes` are (x0, x1, low, high), the last two as heights."""
    scene.thing(4, 2)
    high, chance, long = up(rows), random.Random(seed), BAY / 9
    xs = sorted({x0, x1, *(min(max(v, x0), x1) for hole in holes for v in hole[:2])})
    zs = sorted({0.0, high, *(min(v, high) for hole in holes for v in hole[2:])})

    def open_at(x, z):
        return any(a < x < b and c < z < d for a, b, c, d in holes)

    for a, b in itertools.pairwise(xs):
        for c, d in itertools.pairwise(zs):
            if not open_at((a + b) / 2, (c + d) / 2):
                scene.box((a, 0.0, c), (b, 5.0, d), brick.mortar)
    course = up(3)
    for n in range(round(high / course)):
        z0, z1 = n * course, (n + 1) * course - up(0.55)
        x = (math.floor(x0 / long) - (0.5 if n % 2 else 0.0)) * long
        while x < x1:
            spans = [(max(x, x0), min(x + long - 0.7, x1))]
            for a, b, c, d in holes:
                if c < z1 - 0.4 and d > z0 + 0.4:
                    spans = [s for p, q in spans for s in ((p, min(q, a)), (max(p, b), q))]
            roll = chance.random()
            tone = brick.light if roll < 0.12 else brick.dark if roll < 0.28 else brick.wall
            out = 0.45 + chance.uniform(-0.18, 0.18)
            for p, q in spans:
                if q - p > 0.7:
                    scene.box((p, -out, z0), (q, 0.6, z1), tone, 0.16)
            x += long


def joint(scene, x0, x1, top, color):
    """The upper edge of a stone that stands out of the wall: a lip whose back falls away from the eye. The bricks stand
    out of their mortar, so where the stone's top ran on to the wall its line would jump at every joint between them.
    `top` is the height at which the stone meets the wall."""
    scene.molding(x0, x1, [(-1.35, top - 1.5), (-1.35, top + 1.2), (0.6, top - 0.5), (0.6, top - 1.5)], color)


def plinth(scene, x0, x1):
    """The foot of the wall in blocks of stone with a sloped top."""
    scene.thing(4, 2)
    wide = (x1 - x0) / max(1, round((x1 - x0) / 15))
    for n in range(round((x1 - x0) / wide)):
        a, b = x0 + n * wide, x0 + (n + 1) * wide
        z = up(8)
        scene.molding(a, b, [(1, 0), (-1.5, 0), (-1.5, z), (-0.4, z + 1.2), (1, z + 1.2)], PLINTH)
        joint(scene, a, b, z + 1.2, PLINTH)


def course(scene, x0, x1, row, high=3.0):
    """A course of stone along the wall, its foot `row` pixels up: a drip under it and a slope on top."""
    scene.thing(5, 2)
    z, t = up(row), up(high)
    shape = [
        (1, z),
        (-1.4, z),
        (-1.4, z + t * 0.25),
        (-2.0, z + t * 0.4),
        (-2.0, z + t * 0.85),
        (-0.6, z + t),
        (1, z + t),
    ]
    scene.molding(x0, x1, shape, STONE)
    joint(scene, x0, x1, z + t, STONE)


def room(scene, x0, x1, y0, y1, z0, z1, walls, low, split, floor):
    """A closed room behind a wall: its floor, its ceiling and three walls, painted `low` up to the height `split` with
    a rail there and `walls` over it. `floor(scene)` lays the floor."""
    scene.thing(3, 2)
    thick = 1.0
    scene.box((x0 - thick, y1, z0 - thick), (x1 + thick, y1 + thick, z1), walls)
    scene.box((x0 - thick, y0, z0 - thick), (x0, y1, z1), walls)
    scene.box((x1, y0, z0 - thick), (x1 + thick, y1, z1), walls)
    scene.box((x0 - thick, y0, z1), (x1 + thick, y1 + thick, z1 + thick), "d6cbb2")
    scene.box((x0, y0, z0 - 2 * thick), (x1, y1, z0 - 0.3), WOOD_DARK)
    if split:
        scene.box((x0, y1 - 0.5, z0), (x1, y1, z0 + split), low)
        n = round((x1 - x0) / 5.0)
        for k in range(1, n):  # the boards of the lower wall
            x = x0 + (x1 - x0) * k / n
            scene.box((x - 0.15, y1 - 0.65, z0 + 2), (x + 0.15, y1 - 0.4, z0 + split), blend(low, "000000", 0.25))
        scene.thing(2, 1)
        scene.box((x0, y1 - 1.3, z0 + split), (x1, y1, z0 + split + 1.0), blend(low, "ffffff", 0.12), 0.2)
        scene.box((x0, y1 - 1.1, z0), (x1, y1, z0 + 2.0), blend(low, "000000", 0.12), 0.2)
    scene.thing(2, 0)
    floor(scene)


def tiles(x0, x1, y0, y1, z, size, colors):
    """A floor of square tiles in two colors."""

    def lay(scene):
        for i in range(math.ceil((x1 - x0) / size)):
            for j in range(math.ceil((y1 - y0) / size)):
                a, c = x0 + i * size, y0 + j * size
                scene.box(
                    (a, c, z - 0.6), (min(a + size, x1) - 0.12, min(c + size, y1) - 0.12, z), colors[(i + j) % 2], 0.06
                )

    return lay


def boards(x0, x1, y0, y1, z, wide=3.4):
    """A floor of boards that run into the house."""

    def lay(scene):
        for i in range(math.ceil((x1 - x0) / wide)):
            a = x0 + i * wide
            tone = (WOOD, WOOD_LIGHT, WOOD, "826344")[i * 7 % 4]
            scene.box((a, y0, z - 0.6), (min(a + wide, x1) - 0.14, y1, z), tone, 0.06)

    return lay


def between(a, b, share):
    """The point so far along the way from one to the other."""
    return tuple(p + (q - p) * share for p, q in zip(a, b, strict=True))


def hanging_lamp(scene, at, ceiling, power, wide=3.5):
    """A lamp on its cord: a globe of milk glass, lit from within, in a collar of brass. `at` is the globe's middle."""
    x, y, z = at
    scene.thing(3, 2)
    scene.tube([(x, y, z + wide + 1.4), (x, y, ceiling)], 0.22, IRON, 8)
    scene.turned((x, y, ceiling - 1.4), [(0.4, 0), (1.8, 0.7), (1.8, 1.4)], BRASS)
    scene.turned((x, y, z + wide * 0.86), [(wide * 0.56, 0), (wide * 0.56, 0.8), (0.7, 1.7), (0.5, 2.4)], BRASS, 20)
    scene.thing(3, 2)
    scene.ball(at, (wide,) * 3, "eebd6c", kind="glow", around=32, down=20)
    # Where one looks straight at the glass it is brightest: a second ball that comes out of the first toward the eye.
    near = (x, y - wide * 0.5 * C, z + wide * 0.5 * S)
    scene.ball(near, (wide * 0.74,) * 3, "ffe3a8", kind="glow", around=32, down=20)
    scene.lamp(at, power, 1.6)


# ---------------------------------------------------------------------------------- bread ---


class Goods:
    """What a shop sells, and so what tells in its picture what kind of shop it is. A kind of shop is one class of
    these, and a `Shop` asks it for the six things below and nothing else. `z` is always what a thing lies or stands
    on."""

    def __init__(self, scene):
        self.scene, self.chance = scene, random.Random(9)

    def window(self, x0, x1, steps):
        """In the window, on its two steps, the front one first: (how far into the house its middle is, its height)."""
        raise NotImplementedError

    def shelf(self, x0, x1, y, z, row):
        """Along one board of the shelves on the back wall; `row` counts them from the floor up."""
        raise NotImplementedError

    def floor(self, x, y, z):
        """What stands on the floor beside the counter."""
        raise NotImplementedError

    def counter(self, x0, x1, y, z):
        """Between the till and the scales."""
        raise NotImplementedError

    def carving(self, x0, x1, y, z0, z1):
        """What is carved on the sign's board, whose face is at `y`. Before its middle hangs the sign itself."""
        raise NotImplementedError

    def sign(self, x, y, z):
        """What hangs out over the door."""
        raise NotImplementedError

    # ------------------------------------------------ what any of them lies in ---

    def basket(self, x, y, z, r, high, squash=1.0):
        """A wicker basket: stakes with withies woven round them, and a rolled rim."""
        scene = self.scene
        scene.thing(3, 2)
        scene.turned(
            (x, y, z), [(r * 0.8, 0), (r * 0.94, high), (r * 0.8, high), (r * 0.7, 0.5)], WICKER_DARK, 28, squash=squash
        )
        stakes = 18
        rings = max(2, round(high / 0.85))
        for ring in range(rings):
            h, at = (ring + 0.5) * high / rings, r * (0.83 + 0.14 * (ring + 0.5) / rings)
            path = []
            for k in range(stakes * 2 + 1):
                a = TAU * k / (stakes * 2)
                weave = 0.16 * math.cos(a * stakes + math.pi * ring)
                path.append((x + (at + weave) * math.cos(a), y + (at + weave) * math.sin(a) * squash, z + h))
            scene.tube(path, high / rings * 0.46, WICKER if ring % 2 else blend(WICKER, "ffffff", 0.14), 6)
        rim = [(x + r * math.cos(TAU * k / 30), y + r * math.sin(TAU * k / 30) * squash, z + high) for k in range(31)]
        scene.tube(rim, 0.42, WICKER, 8)

    def ticket(self, x, y, z):
        """A price ticket on its pin. Nothing is written on it."""
        self.scene.thing(2, 1)
        self.scene.box((x - 1.5, y - 0.1, z + 1.4), (x + 1.5, y + 0.1, z + 3.2), CARD, 0.1)
        self.scene.tube([(x, y + 0.1, z), (x, y + 0.1, z + 1.6)], 0.12, IRON, 6)

    def board(self, x, y, z, wide, long, tilt):
        """A board with a low rim that leans toward the street, its front edge at `y` and its middle at `x`. What it
        returns turns a place on it (across from its middle, up from its front edge, off its face) into a point."""

        def at(across, along, off=0.0):
            return (
                x + across,
                y + along * math.cos(tilt) - off * math.sin(tilt),
                z + along * math.sin(tilt) + off * math.cos(tilt),
            )

        def slab(a, b, c, d, low, high, color):
            points = [at(u, v, w) for w in (low, high) for u, v in ((a, c), (b, c), (b, d), (a, d))]
            faces = [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
            self.scene.add(points, faces, color)

        half = wide / 2
        self.scene.thing(3, 2)
        slab(-half, half, 0, long, -0.6, 0.0, CREAM)  # lined with paper
        for a, b, c, d in ((-half, half, -0.6, 0), (-half, half, long, long + 0.6)):
            slab(a, b, c, d, -0.6, 0.8, WOOD)
        for a, b in ((-half - 0.6, -half), (half, half + 0.6)):
            slab(a, b, -0.6, long + 0.6, -0.6, 0.8, WOOD)
        return at


class Bread(Goods):
    """Loaves, rolls, croissants and a tart."""

    def crust(self):
        return self.chance.choice((CRUST, CRUST, CRUST_LIGHT, "ad7537"))

    def batard(self, x, y, z, long=7.4, turn=0.0):
        """A long loaf with three cuts across its back, opened in the oven."""
        self.scene.thing(3, 2)
        color = self.crust()
        self.scene.ball((x, y, z + 1.25), (long / 2, 1.9, 1.75), color, turn, 0.28)
        for k in (-1, 0, 1):
            away = k * long * 0.24
            at = (x + away * math.cos(turn), y + away * math.sin(turn), z + 2.45 - 0.22 * abs(k))
            self.scene.ball(at, (0.5, 1.35, 0.62), CRUMB, turn + 0.5, around=12, down=8)

    def boule(self, x, y, z, r=3.0):
        """A round loaf with a cross cut into it."""
        self.scene.thing(3, 2)
        self.scene.ball((x, y, z + r * 0.62), (r, r * 0.95, r * 0.8), blend(self.crust(), CRUST_DARK, 0.35), 0, 0.22)
        for turn in (0.7, 0.7 + math.pi / 2):
            self.scene.ball((x, y, z + r * 1.28), (r * 0.62, 0.35, r * 0.2), CRUMB, turn, around=12, down=8)

    def tin(self, x, y, z, long=6.4):
        """A loaf from a tin: straight sides under a domed top that has split along."""
        self.scene.thing(3, 2)
        color = self.crust()
        self.scene.box((x - long / 2, y - 1.8, z), (x + long / 2, y + 1.8, z + 2.6), color, 0.4)
        self.scene.ball((x, y, z + 2.5), (long / 2 + 0.2, 2.1, 1.4), blend(color, CRUST_DARK, 0.4))
        self.scene.ball((x, y, z + 3.6), (long / 2 - 0.8, 0.45, 0.45), CRUMB, around=12, down=8)

    def baguette(self, a, b, r=0.95):
        """A baguette from one end to the other, with its cuts."""
        self.scene.thing(3, 2)
        n = 10
        path = [tuple(p + (q - p) * k / n for p, q in zip(a, b, strict=True)) for k in range(n + 1)]
        self.scene.tube(
            path, [r * math.sin(math.pi * (0.12 + 0.76 * k / n)) ** 0.5 for k in range(n + 1)], self.crust()
        )
        for k in (2, 4, 6, 8):
            x, y, z = path[k]
            self.scene.ball((x, y - r * 0.6, z + r * 0.62), (r * 0.75, r * 0.3, r * 0.4), CRUMB, 0.5, around=10, down=6)

    def roll(self, x, y, z, r=1.5):
        self.scene.thing(2, 2)
        self.scene.ball((x, y, z + r * 0.55), (r, r, r * 0.8), self.crust(), 0, 0.2, around=14, down=8)
        self.scene.ball((x, y, z + r * 1.2), (r * 0.7, 0.22, r * 0.16), CRUMB, 0.5, around=8, down=6)

    def croissant(self, at, across, along, r=2.9):
        """A roll of dough bent to a crescent, its horns down, in seven turns of which each laps over the next.
        `at` is the board it lies on."""
        self.scene.thing(3, 2)
        color, turns = blend(CRUST, "d08a3c", 0.5), 7

        def spot(t):
            a = math.pi * (-0.14 + 1.28 * t)
            return at(across + r * math.cos(a), along + r * 0.92 * math.sin(a), 0.9)

        def thick(t):
            return 0.42 + 0.88 * math.sin(math.pi * t) ** 1.2

        path, radii = [], []
        for k in range(turns):
            for part in (0.02, 0.3, 0.7, 0.98):
                t = (k + part) / turns
                middle = 1.0 - 0.18 * abs(part - 0.5) * 2
                path.append(spot(t))
                radii.append(thick(t) * middle)
        self.scene.tube(path, radii, color, 14)
        for k in range(1, turns):  # the edge of each turn, baked darker
            t = k / turns
            self.scene.tube([spot(t - 0.008), spot(t + 0.008)], thick(t) * 0.97, CRUST_DARK, 14)

    def tart(self, x, y, z, r=2.4):
        """An open tart of berries on a plate."""
        self.scene.thing(3, 2)
        self.scene.turned((x, y, z), [(r * 0.7, 0), (r * 1.25, 0.35), (r * 1.25, 0.5), (r * 0.7, 0.4)], CARD)
        self.scene.turned((x, y, z + 0.4), [(r * 0.85, 0), (r, 1.0), (r * 0.86, 1.0), (r * 0.84, 0.6)], CRUST_LIGHT)
        self.scene.turned((x, y, z + 0.4), [(r * 0.85, 0.1), (r * 0.85, 0.75)], "8e3a34")
        for k in range(9):
            a, out = TAU * k * 0.382, r * 0.75 * math.sqrt((k + 0.4) / 9)
            self.scene.ball(
                (x + out * math.cos(a), y + out * math.sin(a), z + 1.3), (0.42,) * 3, "b24a3c", around=8, down=6
            )

    # ------------------------------------------------ where it lies ---

    def window(self, x0, x1, steps):
        """Loaves in front, baskets and a board of croissants behind."""
        (front, low), (behind, high) = steps
        x = x0 + 5.5
        for k in range(8):
            if k in (2, 5):
                self.boule(x, front, low, 2.9)
            else:
                self.batard(x, front, low, 7.2, self.chance.uniform(-0.15, 0.15))
            x += (x1 - x0 - 11.0) / 7.0
        for x in (x0 + 12, x0 + 39, x1 - 14):
            self.ticket(x, front - 2.6, low)
        self.basket(x0 + 7.5, behind, high, 5.6, 3.0, 0.62)
        for k in range(11):
            a, out = TAU * k * 0.382, 3.8 * math.sqrt((k + 0.4) / 11)
            self.roll(x0 + 7.5 + out * math.cos(a), behind + out * math.sin(a) * 0.6, high + 2.0 + (3.8 - out) * 0.3)
        at = self.board(x0 + 23.7, behind - 3.2, high, 19.4, 11.6, math.radians(50))
        for across in (-4.9, 4.9):
            for along in (2.4, 8.0):
                self.croissant(at, across, along)
        for k in range(3):
            self.tin(x0 + 39 + 5.4 * k, behind, high, 4.6)
        self.tart(x1 - 18, behind, high, 2.5)
        self.basket(x1 - 8, behind, high, 5.6, 3.0, 0.62)
        for k in range(6):
            self.batard(x1 - 11.4 + 1.5 * k, behind + (0.8 if k % 2 else -0.9), high + 2.1, 5.6, 1.25)

    def shelf(self, x0, x1, y, z, row):
        kind = ("boule", "tin", "batard", "tin", "boule")[row % 5]
        step = {"tin": 7.2, "boule": 6.6, "batard": 8.2}[kind]
        n = int((x1 - x0) // step)
        for k in range(n):
            getattr(self, kind)(x0 + (x1 - x0) * (k + 0.5) / n, y, z)

    def floor(self, x, y, z):
        """A tall basket of baguettes."""
        self.basket(x, y, z, 5.0, 12.0)
        for k in range(8):
            a = TAU * k / 8
            foot = (x + 1.6 * math.cos(a), y + 1.6 * math.sin(a), z + 3)
            self.baguette(foot, (x + 4.6 * math.cos(a), y + 3.4 * math.sin(a), z + 21 + (k * 5 % 4)))

    def counter(self, x0, x1, y, z):
        x = (x0 + x1) / 2
        self.basket(x, y, z, 3.8, 2.4, 0.7)
        for k in range(7):
            a, out = TAU * k * 0.382, 2.5 * math.sqrt((k + 0.4) / 7)
            self.roll(x + out * math.cos(a), y + out * math.sin(a) * 0.7, z + 1.7 + (2.5 - out) * 0.3, 1.3)

    def carving(self, x0, x1, y, z0, z1):
        """Two ears of wheat that lean away from the middle."""
        middle, z = (x0 + x1) / 2, (z0 + z1) / 2
        for side in (-1, 1):
            self.scene.thing(2, 1)
            stalk = [(middle + side * 7.4, y - 0.3, z - 1.4), (middle + side * 17.6, y - 0.3, z + 0.6)]
            self.scene.tube(stalk, 0.25, BRASS, 6)
            for k in range(6):
                x = middle + side * (9.4 + 1.5 * k)
                for lift in (-1.0, 1.0):
                    at = (x, y - 0.5, z - 0.9 + 0.3 * k + lift)
                    self.scene.ball(at, (1.05, 0.5, 0.62), BRASS, side * 0.5, around=10, down=6)

    def sign(self, x, y, z):
        """A loaf, carved, with its cuts."""
        self.scene.thing(5, 2)
        self.scene.ball((x, y, z), (5.6, 2.3, 2.7), CRUST)
        for k in (-1, 0, 1):
            self.scene.ball((x + 2.6 * k, y - 1.1, z + 1.35), (0.65, 1.3, 1.35), CRUMB, 0.45, around=12, down=8)


# ---------------------------------------------------------------------------------- the shop ---


@dataclass(frozen=True)
class RoomLook:
    """The colors of a shop's room: the plaster, the boards under it, the two tiles of the floor, and the wood of its
    shelves and counter, light, middle and dark."""

    walls: str
    boards: str
    tiles: tuple[str, str]
    wood: tuple[str, str, str] = (WOOD_LIGHT, WOOD, WOOD_DARK)


@dataclass(frozen=True)
class ShopLook:
    """What tells one shop from another: the paint of its wood and its panels, the stripe of its awning, what it sells
    and its room."""

    paint: str
    panel: str
    stripe: str
    goods: type[Goods]
    room: RoomLook


BREAD_SHOP = ShopLook("7c4238", "643329", "9c4a3e", Bread, RoomLook("d3c19c", "8a6a4a", ("a8573f", "c2ae8c")))


class Shop:
    """A shop front 128 wide with its room. Its door is on the west and its window on the east."""

    WIDE = 2 * BAY
    ROOM = 41.0  # how far into the house its back wall is
    LEVEL = 2.0  # its floor over the sidewalk
    CEILING = up(64) - 4.0
    DOOR = (7.0, 39.0)  # the opening, 32 wide
    WINDOW = (47.0, 121.0)
    RISER = up(10)  # the window's sill
    HEAD = up(54)

    def __init__(self, scene, at, look):
        self.scene, self.look = scene, look
        self.goods = look.goods(scene)
        scene.dx = at
        self.shell()
        self.wood()
        self.door()
        self.window()
        self.inside()
        self.sign()
        self.awning()
        scene.dx = 0.0

    @classmethod
    def hole(cls, at):
        return (at, at + cls.WIDE, 0.0, up(63))  # to a joint of the bricks; the molding covers it

    # ------------------------------------------------ outside ---

    def shell(self):
        look = self.look.room

        def floor(scene):
            tiles(3, 125, 8.0, self.ROOM, self.LEVEL, 6.0, look.tiles)(scene)

        room(self.scene, 3, 125, 2.5, self.ROOM, self.LEVEL, self.CEILING, look.walls, look.boards, 13.0, floor)

    def wood(self):
        """Posts, the band over the openings, the molding over that, and the panels under the window."""
        scene, look = self.scene, self.look
        light = blend(look.paint, "ffffff", 0.10)
        for x0, x1 in ((0.0, 6.6), (39.4, 46.6), (121.4, 128.0)):
            scene.thing(5, 2)
            scene.box((x0 + 0.3, -1.6, 0), (x1 - 0.3, 4.0, up(62)), look.paint)
            scene.panel(x0 + 0.5, x1 - 0.5, 9.0, 62.0, -3.0, 1.2, look.paint, look.panel)
            scene.box((x0 + 0.3, -3.0, 62.0), (x1 - 0.3, 0, up(55)), look.paint, 0.15)
            scene.thing(4, 2)
            scene.box((x0, -3.8, 0), (x1, 0, 7.6), STONE, 0.35)
            scene.molding(x0 + 0.1, x1 - 0.1, [(0, 7.6), (-3.8, 7.6), (-3.1, 9.2), (0, 9.2)], STONE)
            foot = 66.5  # the head of the post
            shape = [
                (0, foot),
                (-3.0, foot),
                (-3.4, foot + 1),
                (-3.4, foot + 2),
                (-4.2, foot + 3.2),
                (-4.2, foot + 4.6),
            ]
            scene.molding(x0 - 0.2, x1 + 0.2, [*shape, (0, foot + 4.6)], light)
        # The band, in a long panel over the window and a short one for the sign.
        scene.thing(5, 2)
        scene.box((0, -0.8, self.HEAD), (128, 4.0, up(63)), look.paint)
        for x in (0.0, 127.0):
            scene.box((x, -1.4, 0), (x + 1.0, 4.0, self.HEAD), look.paint)
        scene.frame(0.5, 127.5, self.HEAD + 0.2, up(61.5), -1.8, -0.8, 1.2, look.paint)
        # The molding over it, under a cover of sheet metal.
        scene.thing(5, 2)
        z = up(59.7)
        shape = [(0, z), (-1.4, z), (-1.7, z + 1.0), (-2.5, z + 1.6), (-3.2, z + 2.6), (-4.2, z + 2.8), (-4.2, z + 4.2)]
        scene.molding(0.0, 128.0, [*shape, (-1.8, z + 4.9), (0, z + 5.1)], light)
        for n in range(26):  # the small blocks under it
            x = 2.2 + n * 4.94
            scene.box((x - 0.8, -2.5, z - 0.2), (x + 0.8, -0.6, z + 1.3), look.paint, 0.1)
        scene.thing(3, 1)
        scene.molding(0.0, 128.0, [(0, z + 5.0), (-1.6, z + 4.8), (-1.6, z + 5.3), (0, z + 5.8)], "8b9094")
        joint(scene, 0.0, 128.0, z + 5.8, "8b9094")  # the metal, turned up against the wall

    def door(self):
        """The step, the frame with the light over the door and the narrow one beside it, and the leaf itself."""
        scene, look, (x0, x1) = self.scene, self.look, self.DOOR
        y = 4.0  # the leaf stands back from the wall
        head = (up(48) * 1.0) - y * 0.84  # shows 48 up
        post, light = 30.6, blend(look.paint, "ffffff", 0.10)
        scene.thing(4, 2)
        scene.box((x0 - 0.4, -4.4, 0), (x1 + 0.4, 8.0, self.LEVEL), STEP, 0.4)
        scene.box((x0 - 0.2, -4.4, self.LEVEL - 0.3), (x1 + 0.2, -3.2, self.LEVEL + 0.05), STONE_DARK, 0.15)
        scene.thing(4, 2)
        scene.frame(x0 - 0.4, x1 + 0.4, self.LEVEL, self.HEAD + 0.5, y - 2.4, y + 2.4, (1.6, 1.6, 0, 1.2), look.paint)
        scene.box((post - 0.8, y - 1.6, self.LEVEL), (post + 0.8, y + 1.8, head), look.paint, 0.2)
        shape = [(y + 1.8, head), (y - 1.8, head), (y - 2.8, head + 0.8), (y - 2.8, head + 1.6), (y + 1.8, head + 2.0)]
        scene.molding(x0 + 1.0, x1 - 1.0, shape, light)
        # The light over the door, in three panes.
        a, b, c = x0 + 1.2, x1 - 1.2, head + 2.0
        for n in range(3):
            scene.thing(0, 0)
            p, q = a + (b - a) * n / 3, a + (b - a) * (n + 1) / 3
            scene.glass(p, q, c, self.HEAD, y, lean=0.01 * (n - 1))
            if n:
                scene.thing(3, 1)
                scene.box((p - 0.35, y - 0.6, c), (p + 0.35, y + 0.9, self.HEAD), look.paint, 0.1)
        # The narrow light beside it over its panel.
        scene.thing(3, 2)
        scene.panel(post + 0.8, x1 - 1.2, self.LEVEL + 0.4, 18.0, y - 0.6, 1.2, look.paint, look.panel)
        scene.frame(post + 0.8, x1 - 1.2, 18.0, head, y - 0.6, y + 0.8, 0.9, look.paint)
        scene.thing(0, 0)
        scene.glass(post + 1.5, x1 - 1.9, 18.8, head - 0.7, y, lean=0.012)
        scene.thing(2, 1)
        scene.box((x0 + 1.2, y - 0.8, self.LEVEL), (x1 - 1.2, y + 2.4, self.LEVEL + 0.8), BRASS_DARK, 0.2)
        self.leaf(x0 + 1.4, post - 1.0, self.LEVEL + 0.2, head - 0.3, y)

    def leaf(self, x0, x1, z0, z1, y):
        """The leaf: its frame, a panel with a plate of brass to kick, glass over it, its hinges, its handle and the
        card."""
        scene, look = self.scene, self.look
        side, rail, front = 2.5, 17.0, y - 1.0
        scene.thing(4, 2)
        scene.frame(x0, x1, z0, z1, front, y + 1.0, (side, side, 0.1, 2.8), look.panel, 0.25)
        scene.box((x0 + side, front, rail), (x1 - side, y + 1.0, rail + 2.6), look.panel, 0.25)
        scene.box((x0 + side, front, z0), (x1 - side, y + 1.0, z0 + 2.2), look.panel, 0.2)
        scene.panel(
            x0 + side, x1 - side, z0 + 2.2, rail, front + 0.4, 0.9, blend(look.panel, "ffffff", 0.08), look.paint
        )
        scene.thing(2, 2)
        scene.box((x0 + 0.8, front - 0.22, z0 + 0.5), (x1 - 0.8, front, z0 + 5.4), BRASS_DARK, 0.1)
        for x in (x0 + 1.5, x1 - 1.5):
            for z in (z0 + 1.2, z0 + 4.7):
                scene.ball((x, front - 0.25, z), (0.22, 0.18, 0.22), BRASS, around=8, down=6)
        a, b, c, d = x0 + side, x1 - side, rail + 2.6, z1 - 2.8
        scene.thing(2, 1)
        scene.frame(a, b, c, d, front + 0.2, y + 0.8, 0.6, blend(look.panel, "ffffff", 0.14))
        scene.thing(0, 0)
        scene.glass(a + 0.3, b - 0.3, c + 0.3, d - 0.3, y, bevel=1.1)
        # The bar across the glass to push, and the handle with its plate and its keyhole.
        scene.thing(3, 2)
        hand = x1 - 1.25
        scene.box((hand - 0.65, front - 0.2, rail + 1.0), (hand + 0.65, front, rail + 13.0), BRASS_DARK, 0.1)
        scene.tube(
            [(hand, front, rail + 4.5), (hand, front - 1.5, rail + 4.8), (hand, front - 1.6, rail + 8.0),
             (hand, front - 1.5, rail + 11.2), (hand, front, rail + 11.5)], 0.42, BRASS, 10,
        )  # fmt: skip
        scene.ball((hand, front - 0.2, rail + 2.4), (0.3, 0.15, 0.42), IRON, around=8, down=6)
        for z in (z0 + 8, (z0 + z1) / 2 + 2, z1 - 6):
            scene.thing(2, 1)
            scene.tube([(x0 - 0.1, front - 0.35, z - 1.7), (x0 - 0.1, front - 0.35, z + 1.7)], 0.42, BRASS_DARK, 10)
            for end in (-1.9, 1.9):
                scene.ball((x0 - 0.1, front - 0.35, z + end), (0.36, 0.36, 0.36), BRASS, around=8, down=6)
        # The card in the glass on its string: green for open, with no word on it.
        x, z = (a + b) / 2, c + 17.0
        scene.thing(3, 2)
        scene.tube([(x - 3.0, y - 0.5, z), (x, y - 0.4, z + 4.6), (x + 3.0, y - 0.5, z)], 0.14, CARD, 6)
        scene.box((x - 4.2, y - 0.75, z - 4.6), (x + 4.2, y - 0.45, z + 0.2), CARD, 0.12)
        scene.box((x - 3.5, y - 0.85, z - 3.9), (x + 3.5, y - 0.7, z - 0.5), "5f8a5a", 0.06)

    def window(self):
        """The panels under the window, its sill, its frame with a bar across and two upright, and its panes."""
        scene, look, (x0, x1) = self.scene, self.look, self.WINDOW
        foot = self.RISER
        scene.thing(4, 2)
        scene.box((x0 - 0.6, -0.4, 0), (x1 + 0.6, 3.2, foot - 1), look.paint)
        scene.box((x0 - 0.4, -2.0, 0), (x1 + 0.4, 0, 1.8), STONE, 0.3)
        wide = (x1 - x0) / 3
        for n in range(3):
            scene.thing(3, 2)
            scene.panel(
                x0 + n * wide + 0.2, x0 + (n + 1) * wide - 0.2, 1.9, foot - 1.6, -1.6, 1.3, look.paint, look.panel
            )
        scene.thing(4, 2)
        shape = [(3, foot - 1.6), (-2.4, foot - 1.6), (-2.6, foot - 1.0), (-3.6, foot - 0.7), (-3.6, foot + 0.2)]
        scene.molding(x0 - 0.8, x1 + 0.8, [*shape, (-0.6, foot + 0.8), (3, foot + 0.8)], STONE)
        bar = up(46)
        scene.thing(4, 2)
        scene.frame(x0 - 0.4, x1 + 0.4, foot + 0.6, self.HEAD + 0.4, -0.6, 2.8, (1.7, 1.7, 1.0, 1.2), look.paint, 0.25)
        for n in (1, 2):
            x = x0 + n * wide
            scene.box((x - 0.75, -0.6, foot + 1), (x + 0.75, 2.6, self.HEAD), look.paint, 0.25)
        scene.box((x0, -0.7, bar), (x1, 2.6, bar + 1.5), look.paint, 0.25)
        for n in range(3):
            a, b = x0 + n * wide + 0.75, x0 + (n + 1) * wide - 0.75
            scene.thing(0, 0)
            scene.glass(a, b, foot + 1.2, bar + 0.2, 1.0, lean=(0.010, -0.004, 0.014)[n])
            for k in range(3):  # the small panes over the bar
                p, q = a + (b - a) * k / 3, a + (b - a) * (k + 1) / 3
                scene.thing(0, 0)
                scene.glass(p, q, bar + 1.3, self.HEAD - 0.6, 1.0, lean=0.02 * (k - 1))
                if k:
                    scene.thing(2, 1)
                    scene.box((p - 0.3, 0.2, bar + 1.3), (p + 0.3, 1.9, self.HEAD - 0.6), look.paint, 0.1)

    # ------------------------------------------------ inside ---

    def inside(self):
        scene, goods, (x0, x1) = self.scene, self.goods, self.WINDOW
        level, back = self.LEVEL, self.ROOM
        # The window's steps, boxed in under them.
        low, high = self.RISER + 0.9, self.RISER + 5.6
        scene.thing(3, 2)
        scene.box((x0 + 1, 3.0, level), (x1 - 1, 9.6, low), self.look.room.wood[0], 0.2)
        scene.thing(3, 2)
        scene.box((x0 + 1, 9.6, level), (x1 - 1, 17.0, high), self.look.room.wood[0], 0.2)
        goods.window(x0 + 1, x1 - 1, ((6.4, low), (13.3, high)))
        # The mat inside the door.
        scene.thing(2, 2)
        scene.box((10, 9, level), (28, 20, level + 0.5), "5a4a3c", 0.2)
        # The door at the back, shut, in its frame, clear of the boards on the wall.
        light, middle, dark = self.look.room.wood
        wall, a, b = back - 1.2, 33.4, 46.4
        scene.thing(3, 2)
        scene.frame(a - 2, b + 2, level, level + 56, wall - 1.4, back, (2, 2, 0, 2), light)
        scene.thing(3, 2)
        scene.box((a, wall - 0.9, level), (b, wall - 0.2, level + 54), dark)
        for low_, high_ in ((3.5, 20.5), (26.5, 50.0)):
            scene.panel(a + 1.6, b - 1.6, level + low_, level + high_, wall - 1.6, 0.8, middle, dark, 0.6)
        scene.box((a + 0.2, wall - 1.6, level + 20.5), (b - 0.2, wall - 0.4, level + 26.5), middle, 0.15)
        scene.thing(2, 1)
        scene.ball((b - 2.0, wall - 2.4, level + 23.5), (0.9, 0.8, 0.9), BRASS)
        self.shelves(4.0, 19.0, back, 1)
        self.shelves(50.0, 121.0, back, 2)
        self.counter(84.0, 121.0, 21.0, level)
        goods.floor(76.0, 28.5, level)
        hanging_lamp(scene, (59.4, 14.5, 36.6), self.CEILING, 7.0)
        hanging_lamp(scene, (104.0, 20.0, 45.0), self.CEILING, 7.0)
        hanging_lamp(scene, (21.0, 25.0, 50.0), self.CEILING, 8.0)

    def shelves(self, x0, x1, back, parts):
        """Open shelves along the back wall, with a post between their `parts`."""
        scene, level, deep = self.scene, self.LEVEL, 6.5
        light, middle, dark = self.look.room.wood
        scene.thing(3, 2)
        scene.box((x0, back - 0.6, level), (x1, back, level + 62), dark)
        posts = [x0 + (x1 - x0) * n / parts for n in range(parts + 1)]
        for x in posts:
            scene.box((x - 0.7, back - deep, level), (x + 0.7, back, level + 62), middle, 0.2)
        for row in range(5):
            z = level + 3.0 + 10.2 * row
            scene.thing(3, 2)
            scene.box((x0, back - deep - 0.3, z - 1.1), (x1, back, z), light, 0.2)
            for a, b in itertools.pairwise(posts):
                self.goods.shelf(a + 1, b - 1, back - deep * 0.55, z, row)

    def counter(self, x0, x1, y, level):
        """The counter in panels under a thick top, with the till and the scales on it and what the shop sells between
        them."""
        scene, high, deep = self.scene, 20.5, 7.0
        _light, middle, dark = self.look.room.wood
        scene.thing(3, 2)
        scene.box((x0 + 0.6, y - deep / 2 + 1.6, level), (x1, y + deep / 2 - 0.6, level + high), middle)
        n = 4
        for k in range(n):
            a, b = x0 + 0.6 + (x1 - x0 - 0.6) * k / n, x0 + 0.6 + (x1 - x0 - 0.6) * (k + 1) / n
            scene.panel(a, b, level + 2, level + high, y - deep / 2 + 0.6, 1.2, middle, dark)
        scene.thing(3, 2)
        scene.box((x0, y - deep / 2 - 0.4, level + high), (x1, y + deep / 2, level + high + 1.5), "c7b598", 0.35)
        top = level + high + 1.5
        self.till(x0 + 8.4, y, top)
        self.goods.counter(x0 + 15.2, x1 - 13.8, y, top)
        self.scales(x1 - 8.0, y, top)

    def scales(self, x, y, z):
        """A pair of scales: a foot, a column, a beam on it, and from each end of the beam a pan on three chains."""
        scene, high = self.scene, 8.6
        scene.thing(3, 2)
        scene.turned((x, y, z), [(2.1, 0), (2.1, 0.5), (0.8, 1.2), (0.5, 2.4), (0.45, high), (0.8, high + 0.6)], IRON)
        scene.thing(3, 2)
        scene.tube([(x - 3.9, y, z + high - 0.5), (x, y, z + high + 0.2), (x + 3.9, y, z + high - 0.5)], 0.4, BRASS, 8)
        for side in (-3.9, 3.9):
            low = z + 1.7
            scene.thing(1, 1)
            for k in range(3):
                a = TAU * (k / 3 + 0.08)
                foot = (x + side + 1.8 * math.cos(a), y + 1.8 * math.sin(a), low + 0.7)
                scene.tube([(x + side, y, z + high - 0.6), foot], 0.1, IRON, 5)
            scene.thing(2, 2)
            scene.turned((x + side, y, low), [(0.5, 0), (1.7, 0.4), (2.0, 0.9), (1.8, 0.9), (0.4, 0.3)], BRASS)
        for k in range(3):  # the weights
            at = (x - 1.9 + 1.9 * k, y - 3.0, z)
            scene.turned(at, [(0.8 - 0.18 * k, 0), (0.8 - 0.18 * k, 1.5 - 0.3 * k)], BRASS_DARK, 12)

    def till(self, x, y, z):
        """An old till: a drawer in its foot, a sloped bank of keys, the window with its flags, a crank at the side."""
        scene = self.scene
        scene.thing(3, 2)
        scene.box((x - 5, y - 3.2, z), (x + 5, y + 3.4, z + 2.6), "5b4632", 0.25)
        scene.box((x - 4.4, y - 3.45, z + 0.5), (x + 4.4, y - 3.1, z + 2.2), "6f573f", 0.1)
        scene.tube([(x - 1, y - 3.8, z + 1.4), (x + 1, y - 3.8, z + 1.4)], 0.3, BRASS, 8)
        side = [(y - 2.8, z + 2.6), (y - 2.6, z + 4.0), (y + 0.6, z + 7.0), (y + 3.0, z + 7.0), (y + 3.0, z + 2.6)]
        scene.molding(x - 4.4, x + 4.4, side, IRON)
        for row in range(3):
            for k in range(5):
                at = (x - 3.2 + 1.6 * k, y - 2.1 + 1.05 * row, z + 4.45 + 0.98 * row)
                scene.turned(at, [(0.5, 0), (0.5, 0.5)], CARD if (row, k) != (1, 4) else "9c4a3e", 10)
        scene.thing(3, 2)
        scene.box((x - 4.0, y + 1.0, z + 7.0), (x + 4.0, y + 2.8, z + 10.4), BRASS, 0.4)
        scene.box((x - 3.1, y + 0.8, z + 7.8), (x + 3.1, y + 1.1, z + 9.6), CARD, 0.05)
        scene.tube([(x + 4.4, y + 1, z + 5), (x + 5.6, y + 1, z + 5), (x + 5.6, y - 1.4, z + 6.2)], 0.28, IRON_LIGHT, 8)
        scene.ball((x + 5.6, y - 1.7, z + 6.3), (0.6, 0.6, 0.6), "5b4632")

    # ------------------------------------------------ on the wall ---

    def sign(self):
        """A board in its frame over the door, carved with what the shop's goods say, and what it sells hung out from it
        on an iron arm."""
        scene, look = self.scene, self.look
        x0, x1, z0, z1, y = 3.0, 43.6, self.HEAD + 0.6, up(62.2), -2.6
        middle = (x0 + x1) / 2
        scene.thing(5, 2)
        scene.box((x0 + 0.8, y, z0 + 0.8), (x1 - 0.8, -0.8, z1 - 0.8), blend(look.panel, "000000", 0.15))
        scene.thing(4, 2)
        scene.frame(x0, x1, z0, z1, y - 1.0, -0.8, 1.2, BRASS, 0.35)
        self.goods.carving(x0 + 1.2, x1 - 1.2, y, z0 + 1.2, z1 - 1.2)
        scene.thing(3, 1)
        z, out = z1 + 0.4, y - 4.6
        scene.tube(
            [(middle, -0.8, z), (middle, out - 1.4, z), (middle, out - 2.0, z + 0.9), (middle, out - 1.2, z + 1.2)],
            0.4,
            IRON,
            8,
        )
        for side in (-2.6, 2.6):
            links = 4
            for k in range(links):
                low = z - 2.4 + 2.4 * k / links
                a = 0.5 if k % 2 else 0.0
                x = middle + side * (1 - 0.95 * (k + 0.5) / links)
                ring = [
                    (
                        x + 0.4 * math.cos(TAU * n / 10) * math.cos(a),
                        out + 0.4 * math.cos(TAU * n / 10) * math.sin(a),
                        low + 0.3 + 0.5 * math.sin(TAU * n / 10),
                    )
                    for n in range(11)
                ]
                scene.tube(ring, 0.13, IRON_LIGHT, 6)
        self.goods.sign(middle, out, z - 4.6)

    def awning(self):
        """Striped cloth from its roller under the molding out to a bar on two iron arms. It sags between its seams, and
        its hem hangs in scallops that the wind has moved."""
        scene, look = self.scene, self.look
        x0, x1 = 45.6, 122.4
        y0, z0, y1, z1 = -4.6, up(60) - 1.6, -14.6, up(54.6)
        scene.thing(4, 2)
        scene.box((x0 - 0.6, -6.6, z0 - 1.0), (x1 + 0.6, -1.6, z0 + 1.7), blend(look.paint, "ffffff", 0.06), 0.5)
        scene.tube([(x0 + 0.2, y0 - 0.4, z0 - 0.2), (x1 - 0.2, y0 - 0.4, z0 - 0.2)], 1.1, CREAM, 12)
        stripes = 13

        def stripe(u):
            return look.stripe if int(u * stripes) % 2 == 0 else CREAM

        def cloth(u, v):
            share = (u * stripes) % 1.0
            sag = (1.6 * math.sin(math.pi * share) + 0.5) * math.sin(math.pi * v)
            return (x0 + (x1 - x0) * u, y0 + (y1 - y0) * v, z0 + 0.8 + (z1 - z0 - 0.8) * v - sag)

        def hem(u, v):
            share = (u * stripes) % 1.0
            long = 3.4 + 1.5 * math.sin(math.pi * share) ** 0.7
            wave = 0.55 * math.sin(TAU * u * stripes * 0.5 + 0.6) * v + 0.35 * math.sin(TAU * u * 3.1) * v
            return (x0 + (x1 - x0) * u, y1 - 0.35 - wave, z1 - long * v)

        scene.thing(4, 2)
        scene.sheet(stripes * 12, 20, cloth, stripe)
        scene.thing(4, 2)
        scene.sheet(stripes * 10, 5, hem, stripe)
        scene.thing(2, 1)
        binding = [hem(k / 130, 1.0) for k in range(131)]
        scene.tube([(x, y - 0.05, z) for x, y, z in binding], 0.2, blend(look.stripe, "000000", 0.2), 5)
        scene.thing(3, 1)
        scene.tube([(x0 - 0.8, y1, z1), (x1 + 0.8, y1, z1)], 0.45, IRON, 8)
        for x, inward in ((x0 - 0.4, 1), (x1 + 0.4, -1)):  # an arm at either end, and the plate it turns on
            scene.thing(4, 2)
            scene.box((x - 1.1, -3.9, 47.0), (x + 1.1, -3.0, 53.0), IRON, 0.2)
            scene.tube([(x, -4.2, 50.0), (x, -9.0, 58.4), (x, y1, z1)], 0.5, IRON, 8)
            scene.ball((x, -9.0, 58.4), (0.8, 0.8, 0.8), IRON_LIGHT, around=10, down=8)
            scene.tube([(x, -9.0, 58.4), (x + inward * 0.1, -4.0, 62.0)], 0.3, IRON, 6)


# ---------------------------------------------------------------------------------- the house door ---


class HouseDoor:
    """A house's door in a bay of its own: an opening 32 wide whose middle is at `middle`, with the hall behind it."""

    OPEN = up(54)
    DEEP = 5.0  # how far the leaves stand back from the wall
    LEVEL = 2.0

    def __init__(self, scene, middle, look):
        self.scene, self.look = scene, look
        scene.dx = middle
        self.hall()
        self.leaves()
        self.stone()
        self.beside()
        scene.dx = 0.0

    @classmethod
    def hole(cls, middle):
        return (middle - 16.0, middle + 16.0, 0.0, cls.OPEN)

    def hall(self):
        """Tiles, boards up the walls, a staircase that starts on the right with its post and rail, a lantern, a door at
        the far end."""
        scene, level, back = self.scene, self.LEVEL, 66.0
        x0, x1, top = -16.5, 24.0, FLOOR - 4.0

        def floor(scene):
            tiles(x0, x1, 6.5, back, level, 8.2, ("8d7a64", "b5a486"))(scene)

        room(scene, x0, x1, 5.0, back, level, top, "b9a27c", "6f553f", 24.0, floor)
        # The walls of the opening, plastered, from the leaves to the room.
        scene.thing(3, 1)
        for side in (-1, 1):
            scene.box((side * 16.0, self.DEEP + 1.5, 0), (side * 17.0, 6.6, self.OPEN), "b9a27c")
        # The stairs: each step with its nose, a carpet held by a rod of brass. The rail
        # swings out to its post, so that the first balusters and the open ends of the steps show beside it.
        first, rise, run = 29.0, 4.0, 6.0
        red, shade = blend(self.look.runner, "ffffff", 0.08), blend(self.look.runner, "000000", 0.42)
        west, carpet = 5.8, 8.5
        steps = range(math.ceil((back - 1 - first) / run))
        rail = [(4.1, first - 2.2, level + 22.6)]
        for n in steps:
            y, z = first + run * n, level + rise * (n + 1)
            deep = min(y + run, back)
            scene.thing(3, 2)
            scene.box((west, y, level), (x1, deep, z - 0.8), CREAM)
            scene.thing(3, 2)
            scene.box((west - 0.5, y - 0.9, z - 0.8), (x1, deep, z), WOOD_LIGHT, 0.2)
            scene.thing(2, 1)
            scene.box((carpet, y - 1.1, z - 0.9), (x1 - 3.0, deep, z + 0.25), red, 0.15)
            scene.box((carpet, y - 0.25, z - rise), (x1 - 3.0, y, z - 0.9), shade)
            scene.tube([(carpet - 0.4, y - 0.5, z - rise + 0.5), (x1 - 2.4, y - 0.5, z - rise + 0.5)], 0.22, BRASS, 6)
            at, tall = (west + 0.5, y + 1.5, z), 18.6
            scene.thing(2, 1)
            turned = [(0.5, 0), (0.5, 3), (0.28, 3.6), (0.6, 7), (0.28, 11), (0.45, 13), (0.45, tall)]
            scene.turned(at, turned, CREAM, 12)
            rail.append((at[0], at[1], z + tall + 0.4))
        # The post at its foot, square, with a flat cap, and the rail that runs up from it.
        scene.thing(3, 2)
        x, y = rail[0][:2]
        scene.box((x - 1.5, y - 1.5, level), (x + 1.5, y + 1.5, level + 4), WOOD_DARK, 0.2)
        scene.box((x - 1.1, y - 1.1, level + 4), (x + 1.1, y + 1.1, level + 24), WOOD_DARK, 0.2)
        scene.thing(3, 2)
        scene.box((x - 1.7, y - 1.7, level + 24), (x + 1.7, y + 1.7, level + 25.2), WOOD, 0.3)
        scene.thing(3, 2)
        scene.tube(rail, 0.75, WOOD, 10)
        # The far door; on the left a narrow table with the mail on it, and beyond it a stand with two umbrellas.
        scene.thing(3, 2)
        scene.frame(-15.4, -0.6, level, level + 54, back - 1.6, back - 0.4, (1.6, 1.6, 0, 1.8), CREAM)
        scene.panel(-13.8, -2.2, level, level + 26, back - 1.4, 2.0, "8a765c", "77654e")
        scene.panel(-13.8, -2.2, level + 26, level + 52, back - 1.4, 2.0, "8a765c", "77654e")
        scene.thing(3, 2)
        scene.box((-16.4, 18, level + 17), (-9.4, 31, level + 18.2), WOOD, 0.2)
        for y in (19, 30):
            scene.tube([(-10.2, y, level), (-10.2, y, level + 17)], [0.35, 0.65], WOOD, 8)
        for k in range(3):
            x, y, z = -13.6 + 0.6 * k, 21 + 1.9 * k, level + 18.2 + 0.25 * k
            scene.thing(1, 1)
            scene.box((x, y, z), (x + 3.4, y + 2.6, z + 0.25), "c4b795")
        self.umbrellas(-7.5, 37.0, level)
        scene.thing(2, 2)  # a mat
        scene.box((-12, 8, level), (12, 17, level + 0.5), "5f4c3c", 0.2)
        self.lantern((0.0, 15.0, 53.0), top)

    def umbrellas(self, x, y, z):
        """A drum of sheet iron with a rolled rim, and in it two rolled umbrellas, their crooks up."""
        scene, high, r = self.scene, 10.0, 2.9
        scene.thing(3, 2)
        scene.turned((x, y, z), [(r, 0), (r, high), (r - 0.3, high), (r - 0.3, 1.0)], "8a8378", 28)
        for h in (high * 0.72, high):
            ring = [(x + r * math.cos(TAU * k / 28), y + r * math.sin(TAU * k / 28), z + h) for k in range(29)]
            scene.tube(ring, 0.3, "a39b8d", 8)
        for lean, color in ((-1.0, "8e3f38"), (1.0, "3d5573")):
            foot, top = (x - lean * 0.9, y, z + 1.0), (x + lean * 1.6, y, z + 17.0)
            scene.thing(3, 2)  # the cloth, rolled: a point below, and its loose ends where the stick comes out
            cloth = [between(foot, top, t) for t in (0.0, 0.25, 0.6, 0.86, 0.9)]
            scene.tube(cloth, [0.2, 0.75, 1.15, 1.35, 0.3], color, 12)
            scene.thing(2, 1)
            a, b = between(foot, top, 0.88), between(foot, top, 1.15)
            bend = [
                (b[0] + lean * (1.05 - 1.05 * math.cos(t)), y, b[2] + 1.05 * math.sin(t))
                for t in (0.5, 1.1, 1.7, 2.3, 2.9, 3.5)
            ]
            scene.tube([a, b, *bend], 0.42, WOOD_DARK, 8)

    def lantern(self, at, ceiling):
        """The hall's lamp: a cage of brass with six panes of milk glass on a chain."""
        scene, (x, y, z), r, high = self.scene, at, 4.0, 7.5
        scene.thing(0, 0)
        scene.turned(at, [(r * 0.72, 0.4), (r * 0.94, high - 0.4)], "ffe3a6", 6, smooth=False, kind="glow")
        scene.lamp((x, y, z + high / 2), 15.0, 2.6)
        scene.thing(3, 2)
        for k in range(6):
            a = TAU * k / 6
            scene.tube(
                [
                    (x + r * 0.76 * math.cos(a), y + r * 0.76 * math.sin(a), z),
                    (x + r * math.cos(a), y + r * math.sin(a), z + high),
                ],
                0.26,
                BRASS,
                6,
            )
        for rr, h in ((r * 0.78, 0.0), (r * 1.02, high)):
            ring = [(x + rr * math.cos(TAU * k / 6), y + rr * math.sin(TAU * k / 6), z + h) for k in range(7)]
            scene.tube(ring, 0.36, BRASS, 6)
        scene.turned((x, y, z + high), [(r, 0), (r * 0.4, 1.8), (0.5, 2.4)], BRASS, 6, smooth=False)
        scene.tube([(x, y, z + high + 2), (x, y, ceiling)], 0.25, BRASS_DARK, 6)

    def leaves(self):
        """The frame, the light over the door, and two leaves, each a panel under a lock rail under beveled glass."""
        scene, look, y, level = self.scene, self.look, self.DEEP, self.LEVEL
        head = up(48) - y * 0.84  # shows 48 up
        light = blend(look.paint, "ffffff", 0.12)
        scene.thing(4, 2)
        scene.frame(-16, 16, level, self.OPEN, y - 1.6, y + 1.6, (1.2, 1.2, 0, 1.0), look.paint, 0.2)
        shape = [(y + 1.6, head), (y - 1.6, head), (y - 2.6, head + 0.8), (y - 2.6, head + 1.5), (y + 1.6, head + 1.9)]
        scene.molding(-15, 15, shape, light)
        low = head + 1.9
        for n in range(3):
            a, b = -14.8 + 29.6 * n / 3, -14.8 + 29.6 * (n + 1) / 3
            scene.thing(0, 0)
            scene.glass(a, b, low, self.OPEN - 1.0, y, lean=0.015 * (n - 1))
            if n:
                scene.thing(3, 1)
                scene.box((a - 0.4, y - 0.8, low), (a + 0.4, y + 0.8, self.OPEN - 1.0), look.paint, 0.12)
        for side in (-1, 1):
            a, b = sorted((side * 0.12, side * 14.7))
            self.leaf(a, b, level + 0.3, head - 0.2, y, side)
        scene.thing(2, 1)  # the strip that covers where they meet, half round
        scene.tube([(0, y - 1.35, level + 0.6), (0, y - 1.35, head - 0.4)], 0.5, light, 10)

    def leaf(self, x0, x1, z0, z1, y, side):
        scene, look = self.scene, self.look
        front, post, rail = y - 1.2, 2.2, 22.5
        soft = blend(look.paint, "ffffff", 0.12)
        scene.thing(4, 2)
        scene.frame(x0, x1, z0, z1, front, y + 1.0, (post, post, 3.0, 3.0), look.paint, 0.25)
        scene.box((x0 + post, front, rail), (x1 - post, y + 1.0, rail + 5.4), look.paint, 0.2)
        scene.panel(x0 + post, x1 - post, z0 + 3.0, rail, front + 0.5, 0.9, soft, look.panel, 1.0)
        a, b, c, d = x0 + post, x1 - post, rail + 5.4, z1 - 3.0
        scene.thing(2, 1)
        scene.frame(a, b, c, d, front + 0.2, y + 0.8, 0.6, soft)
        scene.thing(0, 0)
        scene.glass(a + 0.3, b - 0.3, c + 0.3, d - 0.3, y, bevel=1.3)
        # A knob on its rose beside the middle, a keyhole under it on the right leaf, and there the letter slot.
        hand, z = side * 1.45, rail + 3.2
        scene.thing(2, 1)
        scene.turned_out(
            (hand, front, z), [(0.85, 0), (0.85, 0.25), (0.35, 0.4), (0.35, 0.9), (0.85, 1.3), (0.6, 1.8)], BRASS
        )
        if side > 0:
            scene.ball((hand, front - 0.05, z - 2.4), (0.28, 0.15, 0.45), IRON, around=8, down=6)
            scene.thing(2, 2)
            m = (a + b) / 2
            scene.box((m - 4.0, front - 0.25, rail + 1.2), (m + 4.0, front, rail + 4.2), BRASS_DARK, 0.1)
            flap = [
                (front - 0.3, rail + 3.6),
                (front - 0.7, rail + 3.4),
                (front - 1.0, rail + 1.8),
                (front - 0.5, rail + 1.8),
            ]
            scene.molding(m - 3.2, m + 3.2, flap, BRASS)
        for at in (z0 + 7, (z0 + z1) / 2 + 4, z1 - 6):
            scene.thing(2, 1)
            x = side * 14.9
            scene.tube([(x, front - 0.3, at - 1.6), (x, front - 0.3, at + 1.6)], 0.4, BRASS_DARK, 8)

    def stone(self):
        """The stones round the opening, the hood on its two brackets, and the step."""
        scene = self.scene
        for side in (-1, 1):
            z, n = up(6), 0
            scene.thing(4, 2)
            a, b = sorted((side * 15.6, side * 22.4))
            scene.box((a, -3.2, 0), (b, 3.0, z), STONE, 0.4)
            scene.molding(a + 0.2, b - 0.2, [(0, z), (-3.2, z), (-2.2, z + 1.2), (0, z + 1.2)], STONE)
            z += 1.2
            while z < self.OPEN - 1:  # the jamb in blocks, every second one wider
                tall = min(7.4, self.OPEN - z)
                a, b = sorted((side * 16.0, side * (22.0 if n % 2 else 20.8)))
                scene.thing(4, 2)
                scene.box((a, -2.0, z), (b, 4.0, z + tall - 0.35), STONE, 0.4)
                z, n = z + tall, n + 1
        top = self.OPEN
        scene.thing(4, 2)
        scene.box((-22.4, -1.8, top), (22.4, 4.0, top + 8.0), STONE, 0.3)
        scene.panel(-14.5, 14.5, top + 0.8, top + 6.6, -2.8, 1.0, STONE, STONE_DARK)
        for side in (-1, 1):  # a bracket: a scroll, its face fluted
            scene.thing(4, 2)
            x = side * 18.8
            curve = [(0, top - 5)]
            for k in range(13):
                t = k / 12
                curve.append((-2.0 - 3.2 * t**1.6 - 0.8 * math.sin(math.pi * t * 2), top - 5 + 11.6 * t))
            scene.molding(x - 1.7, x + 1.7, [*curve, (0, top + 6.6)], STONE)
            scene.thing(2, 1)
            for off in (-0.9, 0.0, 0.9):
                ridge = [(x + off, y - 0.1, z) for y, z in curve[2:12]]
                scene.tube(ridge, 0.24, STONE_DARK, 6)
            scene.tube([(x - 2.0, -2.4, top - 4.6), (x + 2.0, -2.4, top - 4.6)], 0.9, STONE, 12)
        scene.thing(5, 2)
        z = top + 6.6
        shape = [(0, z), (-5.4, z), (-5.4, z + 0.9), (-6.2, z + 1.7), (-6.8, z + 1.9), (-6.8, z + 3.6)]
        scene.molding(-25.0, 25.0, [*shape, (0, z + 5.0)], STONE)
        for n in range(11):  # the teeth under it
            x = -14.0 + 2.8 * n
            scene.box((x - 0.8, -4.6, z - 1.0), (x + 0.8, -1.4, z + 0.2), STONE, 0.1)
        scene.thing(3, 1)
        scene.molding(-25.0, 25.0, [(0, z + 4.9), (-1.6, z + 4.6), (-1.6, z + 5.1), (0, z + 6.0)], "8b9094")
        joint(scene, -25.0, 25.0, z + 6.0, "8b9094")  # the metal, turned up against the wall
        scene.thing(4, 2)
        scene.box((-19.5, -7.4, 0), (19.5, 0, self.LEVEL), STEP, 0.4)
        scene.box((-15.9, -0.2, 0), (15.9, self.DEEP + 2.0, self.LEVEL + 0.05), STEP)

    def beside(self):
        """The scraper for boots on the left; on the right the bells, one a flat, with a little lamp over them."""
        scene = self.scene
        scene.thing(3, 2)
        x0, x1, y = -30.0, -24.0, -3.4
        scene.box((x0 - 1.4, y - 1.8, 0), (x1 + 1.4, y + 1.8, 0.9), STONE_DARK, 0.3)
        for x in (x0, x1):
            scene.tube([(x, y, 0.8), (x, y, 6.0)], 0.5, IRON, 8)
            scroll = [
                (x + (0.9 - 0.06 * k) * math.sin(0.55 * k), y, 6.9 - (0.9 - 0.06 * k) * math.cos(0.55 * k))
                for k in range(11)
            ]
            scene.tube(scroll, 0.3, IRON, 6)
        scene.box((x0, y - 0.3, 3.0), (x1, y + 0.3, 4.6), IRON_LIGHT, 0.12)
        x, z0, z1 = 26.6, 28.0, 45.0
        scene.thing(3, 2)
        scene.box((x - 2.5, -1.3, z0), (x + 2.5, 0.2, z1), BRASS_DARK, 0.3)
        for n in range(5):
            z = z0 + 2.2 + 3.1 * n
            scene.thing(1, 1)
            scene.turned_out((x + 1.2, -1.3, z), [(0.8, 0), (0.8, 0.3), (0.5, 0.45), (0.5, 0.8)], CARD, 12)
            scene.box((x - 1.9, -1.45, z - 0.65), (x - 0.1, -1.25, z + 0.65), CARD, 0.05)
        scene.thing(3, 2)
        scene.molding(x - 3.0, x + 3.0, [(0, z1), (-2.6, z1), (-2.8, z1 + 0.6), (0, z1 + 2.0)], BRASS_DARK)
        joint(scene, x - 3.0, x + 3.0, z1 + 2.0, BRASS_DARK)


# ---------------------------------------------------------------------------------- the windows ---


class SashWindow:
    """A window 26 by 33 over a sill 20 up its floor: two sashes, the upper before the lower, and a room behind it.
    `lit` has a lamp on, the blind half down and the curtains drawn back; the other is dark behind its curtains."""

    WIDE, LOW, HIGH = 26.0, 20, 53

    def __init__(self, scene, middle, floor, lit):
        self.scene, self.lit = scene, lit
        self.z0, self.z1, self.level = up(floor * 64 + self.LOW), up(floor * 64 + self.HIGH), up(floor * 64) + 1.5
        scene.dx = middle
        self.stone()
        self.sashes()
        self.room()
        scene.dx = 0.0

    @classmethod
    def hole(cls, middle, floor):
        return (middle - cls.WIDE / 2, middle + cls.WIDE / 2, up(floor * 64 + cls.LOW), up(floor * 64 + cls.HIGH))

    def stone(self):
        scene, half, z0, z1 = self.scene, self.WIDE / 2, self.z0, self.z1
        scene.thing(4, 2)
        sill = [(4, z0 - 4.6), (-1.6, z0 - 4.6), (-1.6, z0 - 3.4), (-3.2, z0 - 2.8), (-3.2, z0 - 1.0), (-0.4, z0 + 0.3)]
        scene.molding(-half - 3.4, half + 3.4, [*sill, (4, z0 + 0.3)], STONE)
        for a, b in (
            (-half - 3.4, -half),
            (half, half + 3.4),
        ):  # its ends slope up to a lip of their own, as in `joint`
            end = [(-3.2, z0 - 1.0), (-1.35, z0 + 0.8), (0.6, z0 - 0.6), (0.6, z0 - 1.6)]
            scene.molding(a, b, end, STONE)
        for side in (-1, 1):  # the little blocks it rests on
            scene.box(
                (side * (half - 1) - 1.6, -2.2, z0 - 7.4), (side * (half - 1) + 1.6, 0, z0 - 4.6), STONE_DARK, 0.4
            )
        # The lintel: a long stone either side of a key.
        for side in (-1, 1):
            a, b = sorted((side * 2.9, side * (half + 3.4)))
            scene.thing(4, 2)
            scene.box((a, -2.3, z1), (b, 4.0, z1 + 6.4), STONE, 0.4)
            joint(scene, a, b, z1 + 6.4, STONE)
        scene.thing(4, 2)
        key = [(-2.4, z1 - 0.6), (2.4, z1 - 0.6), (3.2, z1 + 7.6), (-3.2, z1 + 7.6)]
        scene.add(
            [(x, -3.1, z) for x, z in key] + [(x, 2.0, z) for x, z in key],
            [(0, 1, 2, 3), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)],
            STONE,
        )
        joint(scene, -3.2, 3.2, z1 + 7.6, STONE)

    def sashes(self):
        """The box the sashes slide in, the upper one before the lower, each of two panes, and the catch."""
        scene, half, z0, z1 = self.scene, self.WIDE / 2, self.z0, self.z1
        middle = (z0 + z1) / 2
        scene.thing(4, 2)
        scene.frame(-half, half, z0 - 0.2, z1, 1.0, 5.4, (1.1, 1.1, 0.8, 1.0), blend(SASH, "000000", 0.12), 0.15)
        for low, high, y, lean in ((middle - 0.6, z1 - 0.8, 1.6, 0.012), (z0 + 0.4, middle + 0.8, 3.5, -0.008)):
            a, b = -half + 1.0, half - 1.0
            scene.thing(3, 2)
            scene.frame(a, b, low, high, y, y + 1.5, (1.5, 1.5, 1.7, 1.4), SASH, 0.2)
            scene.box((-0.45, y + 0.1, low), (0.45, y + 1.4, high), SASH, 0.12)
            for side in (-1, 1):
                p, q = sorted((side * 0.4, side * (half - 2.4)))
                scene.thing(0, 0)
                scene.glass(p, q, low + 1.4, high - 1.2, y + 0.6, lean=lean * side)
        scene.thing(2, 1)
        scene.ball((0, 3.2, middle + 1.2), (1.1, 0.5, 0.5), BRASS, around=10, down=6)
        for side in (-5, 5):  # the two lifts on the lower sash
            scene.tube(
                [
                    (side - 1.1, 3.4, z0 + 1.4),
                    (side - 0.8, 2.9, z0 + 1.2),
                    (side + 0.8, 2.9, z0 + 1.2),
                    (side + 1.1, 3.4, z0 + 1.4),
                ],
                0.24,
                BRASS,
                6,
            )

    def room(self):
        scene, half, level = self.scene, self.WIDE / 2, self.level
        x0, x1, back, top = -26.0, 26.0, 52.0, self.level + FLOOR - 4.0
        walls, low = ("b98f62", "8d6a48") if self.lit else ("7d8a8a", "5f6a6c")
        room(scene, x0, x1, 5.5, back, level, top, walls, low, 13.0, boards(x0, x1, 5.5, back, level))
        for k in range(12):  # the paper on the wall, in stripes
            x = x0 + 2 + 4.4 * k
            scene.thing(0, 0)
            scene.box((x, back - 0.15, level + 14), (x + 1.6, back, top), blend(walls, "ffffff", 0.10))
        rod = self.z1 + 2.6
        scene.thing(2, 1)
        scene.tube([(-half - 5, 8.2, rod), (half + 5, 8.2, rod)], 0.45, BRASS, 8)
        self.curtain(-1, rod)
        self.curtain(1, rod)
        if self.lit:
            self.blind()
            self.table_with_lamp(4.6, 17.0)
            self.picture(-12.0, back, level + 20)
            self.chair(-4.6, 33.0, "8c4a40", 0.78)
        else:
            self.chair(4.5, 22.0, "4f5d58")
            self.plant(-5.5, 10.5)
            self.picture(6.0, back, level + 20)

    def curtain(self, side, rod):
        """A curtain in folds, caught back at a third of its height by a band."""
        scene, half, z0 = self.scene, self.WIDE / 2, self.z0
        color = "c9a37a" if self.lit else "8f8a86"
        outer, wide = side * (half + 2.5), 9.5 if self.lit else 12.5
        foot = z0 - 8.0
        tie = 0.62

        def cloth(u, v):
            pull = math.exp(-(((v - tie) / 0.16) ** 2))
            reach = wide * (1.0 - 0.55 * pull - 0.10 * v)
            x = outer - side * u * reach
            y = 8.2 + (1.25 - 0.7 * pull) * math.sin(TAU * u * 5.0) + 0.6 * pull * math.sin(math.pi * u)
            return (x, y, rod - 0.4 + (foot - rod) * v)

        scene.thing(3, 2)
        scene.sheet(50, 26, cloth, color)
        scene.thing(2, 1)
        z = rod - 0.4 + (foot - rod) * tie
        a, b = outer, outer - side * wide * 0.42
        scene.tube(
            [(a, 6.9, z + 0.6), ((a + b) / 2, 6.3, z - 0.3), (b, 7.0, z + 0.2)], 0.55, blend(color, "000000", 0.25), 8
        )

    def blind(self):
        """A blind on its roller, pulled half down, with a lath in its hem and a cord with a ring."""
        scene, half, z1 = self.scene, self.WIDE / 2, self.z1
        y, foot = 6.2, (self.z0 + self.z1) / 2 + 5.0
        scene.thing(2, 1)
        scene.tube([(-half + 0.6, y + 0.6, z1 - 0.6), (half - 0.6, y + 0.6, z1 - 0.6)], 0.9, CREAM, 12)

        def hanging(u, v):
            x = -half + 1.2 + (2 * half - 2.4) * u
            return (x, y + 0.25 * math.sin(math.pi * v), z1 - 0.8 + (foot - z1) * v)

        scene.sheet(12, 8, hanging, "dccfae", "shade", 0.1)
        scene.thing(2, 1)
        scene.box((-half + 1.0, y - 0.35, foot - 1.0), (half - 1.0, y + 0.35, foot + 0.1), "b9a682", 0.15)
        scene.tube([(0, y - 0.1, foot - 1.0), (0, y - 0.1, foot - 4.4)], 0.13, CARD, 6)
        ring = [(0.7 * math.sin(TAU * k / 12), y - 0.1, foot - 5.1 + 0.7 * math.cos(TAU * k / 12)) for k in range(13)]
        scene.tube(ring, 0.18, CARD, 6)

    def table_with_lamp(self, x, y):
        """A round table, on it a lamp with a shade of cloth, a cup and a book."""
        scene, z = self.scene, self.level + 17.0
        scene.thing(3, 2)
        scene.turned((x, y, z - 1.0), [(7.2, 0), (7.6, 0.5), (7.2, 1.0)], WOOD, 32)
        scene.turned((x, y, self.level), [(3.4, 0), (2.0, 1.4), (0.9, 4), (1.3, 9), (0.8, 16)], WOOD_DARK, 16)
        scene.thing(3, 2)
        scene.turned((x, y, z), [(2.0, 0), (2.0, 0.5), (0.8, 1.2), (1.7, 3.6), (0.7, 5.8), (0.4, 7.8)], "5f7f86", 18)
        # The shade: cloth that the light comes through, and on it what one sees, brightest in the middle.
        low, high, r0, r1 = z + 7.4, z + 13.4, 4.1, 2.3
        scene.thing(3, 2)
        n = 24
        for out, reach, color, kind in (
            (-0.15, math.pi, "f0cf8e", "shade"),
            (0.0, math.pi, "e3a752", "glow"),
            (0.1, 0.95, "ffdf9c", "glow"),
        ):
            turns = [-math.pi / 2 - reach + 2 * reach * k / n for k in range(n + 1)]
            points = [
                (x + (r + out) * math.cos(a), y + (r + out) * math.sin(a), h)
                for r, h in ((r0, low), (r1, high))
                for a in turns
            ]
            scene.add(points, [(k, k + 1, n + 2 + k, n + 1 + k) for k in range(n)], color, False, kind)
        for r, h in ((r0 + 0.1, low), (r1 + 0.1, high)):
            hem = [(x + r * math.cos(TAU * k / 30), y + r * math.sin(TAU * k / 30), h) for k in range(31)]
            scene.tube(hem, 0.25, "b5763c", 6, kind="glow")
        scene.lamp((x, y, z + 9.6), 13.0, 1.4)
        scene.thing(2, 2)
        cup, white = (x - 6.9, y + 0.4, z), "c6bba2"
        scene.turned(cup, [(1.4, 0), (2.3, 0.3), (2.3, 0.5), (1.0, 0.4)], white, 20)
        scene.thing(2, 2)
        scene.turned(cup, [(0.8, 0.4), (1.4, 1.4), (1.55, 2.9), (1.35, 2.9), (1.3, 2.5)], white, 20)
        ear = [(cup[0] - 1.3 - 0.9 * math.sin(math.pi * k / 6), cup[1], z + 1.2 + 1.3 * k / 6) for k in range(7)]
        scene.tube(ear, 0.2, white, 6)
        scene.thing(1, 1)
        scene.turned((cup[0], cup[1], z + 2.5), [(1.35, 0), (1.35, 0.1)], "6b4226", 20)  # the tea in it
        scene.thing(2, 2)
        scene.box((x + 2.3, y - 0.8, z), (x + 5.8, y + 2.6, z + 0.9), "8c4a40", 0.1)

    def chair(self, x, y, color, size=1.0):
        """An armchair that faces the window: a seat with its cushion, two arms, a rounded back."""
        scene, z, k = self.scene, self.level, size
        scene.thing(3, 2)
        under = blend(color, "000000", 0.18)
        scene.box((x - 7 * k, y - 5 * k, z + 2 * k), (x + 7 * k, y + 7 * k, z + 9 * k), under, 0.8 * k)
        scene.thing(3, 2)
        seat = blend(color, "ffffff", 0.14)
        scene.box((x - 4.8 * k, y - 5.6 * k, z + 9 * k), (x + 4.8 * k, y + 4 * k, z + 12 * k), seat, k)
        for at in (x - 6 * k, x + 6 * k):
            scene.thing(3, 2)
            scene.box((at - 1.6 * k, y - 5.4 * k, z + 2 * k), (at + 1.6 * k, y + 6 * k, z + 14 * k), color, 0.8 * k)
            scene.tube([(at, y - 5.6 * k, z + 14 * k), (at, y + 5 * k, z + 14 * k)], 1.9 * k, color, 14)
        scene.thing(3, 2)
        scene.box((x - 6.4 * k, y + 4 * k, z + 8 * k), (x + 6.4 * k, y + 7.6 * k, z + 22 * k), color, 1.4 * k)
        scene.tube([(x - 5.4 * k, y + 5.8 * k, z + 22 * k), (x + 5.4 * k, y + 5.8 * k, z + 22 * k)], 2 * k, color, 14)

    def picture(self, x, back, z):
        scene = self.scene
        scene.thing(2, 2)
        scene.frame(x - 5, x + 5, z, z + 8, back - 1.2, back - 0.2, 1.0, BRASS_DARK, 0.25)
        scene.box((x - 4.2, back - 0.5, z + 0.8), (x + 4.2, back - 0.3, z + 7.2), "8fa3a0")
        scene.ball((x - 1, back - 0.5, z + 1.2), (3.0, 0.2, 2.4), "64785a", around=14, down=8)

    def plant(self, x, y):
        """A plant in its pot on the sill inside."""
        scene, z = self.scene, self.z0 - 1.0
        scene.thing(3, 2)
        scene.box((-11.8, 6.0, z - 1.0), (11.8, 12.6, z), SASH, 0.2)
        scene.turned((x, y, z), [(1.7, 0), (2.3, 3.4), (2.7, 3.5), (2.7, 4.3), (2.1, 4.3), (2.0, 3.6)], "a5624a", 18)
        chance = random.Random(5)
        for k in range(15):
            a, out, high = TAU * k * 0.382, 1.4 + 3.0 * ((k * 7) % 5) / 5, 6.0 + 5.5 * chance.random()
            tip = (x + out * math.cos(a), y + out * 0.7 * math.sin(a), z + high)
            scene.thing(1, 1)
            scene.tube([(x, y, z + 3.6), ((x + tip[0]) / 2, (y + tip[1]) / 2, z + high * 0.75), tip], 0.16, "4f6b43", 5)
            scene.ball(tip, (1.5, 0.9, 0.6), ("6d8a55", "5b7848", "7f9a61")[k % 3], a, around=10, down=6)


# ---------------------------------------------------------------------------------- the pictures ---


def across():
    """What stands before the house, seen in its glass: its sidewalk in the house's own shade, and over it the strip of
    sun the gap beside the house lets through, the sunlit half by the curb, the road with its line, the far side."""
    street = Scene()
    street.thing()

    def patch(points, code, z):
        street.add([(x, -row / S, z) for x, row in points], [tuple(range(len(points)))], code)

    west, east = -700, 900
    patch([(west, 0), (east, 0), (east, 32), (west, 32)], "6d6254", -0.9)
    patch([(west, 32), (east, 32), (east, 61), (west, 61)], "b8a88f", -0.9)
    patch([(west, 61), (east, 61), (east, 64), (west, 64)], "d2c3a8", -0.9)
    patch([(west, 64), (east, 64), (east, 128), (west, 128)], "3f3c41", -0.9)
    patch([(west, 128), (east, 128), (east, 192), (west, 192)], "b8a88f", -0.9)
    for n in range(-10, 14):
        x = n * 64 + 6
        patch([(x, 0), (x + 11, 0), (x - 21, 32), (x - 32, 32)], "b8a88f", -0.8)
        patch([(x + 15, 0), (x + 18, 0), (x - 14, 32), (x - 17, 32)], "b8a88f", -0.8)
        patch([(x + 30, 84), (x + 46, 84), (x + 12, 118), (x - 4, 118)], "77716c", -0.8)
        patch([(x + 51, 84), (x + 55, 84), (x + 21, 118), (x + 17, 118)], "77716c", -0.8)
    return street


def the_shop():
    scene = Scene()
    ground(scene, -BEYOND, 2 * BAY + BEYOND)
    Shop(scene, 0, BREAD_SHOP)
    plinth(scene, -BEYOND, 0)
    plinth(scene, 2 * BAY, 2 * BAY + BEYOND)
    wall(scene, -BEYOND, 2 * BAY + BEYOND, 96, [Shop.hole(0)], OCHER, 5)
    return scene


def the_door():
    scene, west, east = Scene(), -BEYOND, 2 * BAY + BEYOND
    ground(scene, west, east)
    HouseDoor(scene, 64, GREEN_DOOR)
    holes = [HouseDoor.hole(64)]
    for middle, lit in ((32, False), (96, True)):
        SashWindow(scene, middle, 1, lit)
        holes.append(SashWindow.hole(middle, 1))
    plinth(scene, west, 42)
    plinth(scene, 86, east)
    course(scene, west, east, 127)
    wall(scene, west, east, 150, holes, OCHER, 6)
    return scene


def the_front():
    """The piece of the corner's house with the shop and the door in it: four bays, two floors."""
    scene, west, east = Scene(), -BEYOND, 4 * BAY + BEYOND
    ground(scene, west, east)
    Shop(scene, 64, BREAD_SHOP)
    HouseDoor(scene, 224, GREEN_DOOR)
    holes = [Shop.hole(64), HouseDoor.hole(224)]
    for middle, floor, lit in ((32, 0, False), (32, 1, False), (96, 1, True), (160, 1, False), (224, 1, True)):
        SashWindow(scene, middle, floor, lit)
        holes.append(SashWindow.hole(middle, floor))
    plinth(scene, west, 64)
    plinth(scene, 192, 202)
    plinth(scene, 246, east)
    course(scene, west, east, 127)
    wall(scene, west, east, 150, holes, OCHER, 5)
    return scene


# Each picture: what is in it, what shows at its left and lower edges, and its width and height.
PICTURES = {
    "shop": (the_shop, -8, -14, (144, 94)),
    "door": (the_door, 0, -14, (128, 144)),
    "front": (the_front, 0, -62, (256, 192)),
}


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--only", nargs="*", choices=list(PICTURES), help="these pictures alone")
    parser.add_argument("--samples", type=int, default=96, help="rays of light to a fine pixel")
    options = parser.parse_args(argv)
    options.out.mkdir(parents=True, exist_ok=True)
    for name, (build, west, foot, size) in PICTURES.items():
        if options.only and name not in options.only:
            continue
        picture = Picture(Renders(build(), across(), west, foot, size, options.out), options.samples)
        if name != "front":
            save(picture.fine, options.out / f"{name}_fine.png")
        save(smaller(picture.part()), options.out / f"{name}.png")
        print("made", name)


if __name__ == "__main__":
    main()
