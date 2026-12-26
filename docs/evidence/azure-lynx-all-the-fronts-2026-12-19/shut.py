"""The shops when nobody sells: shut behind their shutters, boarded up, and burnt out."""

import itertools
import math
import random
from dataclasses import replace

from drawing import blend, up
from fronts import BRASS, CARD, IRON, IRON_LIGHT, Goods, RoomLook, Shop
from kit import plank, recolored, slab, soot
from shops import Look, Storefront

SHEET, SHEET_DARK, SHEET_LIGHT = "8f9496", "73787b", "a4a9aa"
SLAT = up(3.0)  # a slat of a shutter is 3 rows of the picture high
RAW = ("a58a63", "97794f", "b09870")  # boards that came from a yard


def faded(look, share=0.3):
    """A look whose paint has had a year of weather and no brush."""

    def worn(code):
        return blend(code, "86827a", share)

    board = getattr(look, "board", "")
    known = {"paint": worn(look.paint), "panel": worn(look.panel), "stripe": worn(look.stripe)}
    return replace(look, **known, board=worn(board)) if board else replace(look, **known)


class Weathered(Storefront):
    """A front whose signs the sun has bleached, with no awning."""

    def __init__(self, scene, at, look):
        super().__init__(scene, at, look, awning=False)

    def bleached(self, build):
        first = len(self.scene.lines)
        build()
        recolored(self.scene, lambda color, kind: (blend(color, "86827a", 0.24), kind), since=first)

    def sign(self):
        self.bleached(super().sign)

    def awning(self):
        self.bleached(super().awning)


# ---------------------------------------------------------------------------------- shutters ---


def slat_profile(z0, z1, y):
    """The face of a shutter from its foot to its head as points (y, z): slats bowed toward the street, each with a
    hollow where it hooks into the next."""
    points, n = [], round((z1 - z0) / SLAT)
    tall = (z1 - z0) / n
    for k in range(n):
        for share, out in ((0.0, 0.0), (0.14, 0.15), (0.2, 0.8), (0.45, 1.15), (0.75, 0.95), (0.94, 0.4)):
            points.append((y - out, z0 + (k + share) * tall))
    return [*points, (y, z1)]


def out_at(z, z0, z1, y):
    """The depth of the shutter's face at a height."""
    profile = slat_profile(z0, z1, y)
    for (a, p), (b, q) in itertools.pairwise(profile):
        if p <= z <= q:
            return a + (b - a) * (z - p) / max(q - p, 1e-6)
    return y


def shutter(scene, x0, x1, z0, z1, y, box=5.5):
    """A roller shutter let down: the box it rolls up in, its two rails, the curtain of slats, its bottom bar with two
    handles, and a hasp with its padlock."""
    scene.thing(4, 2)
    scene.box((x0 - 0.4, y - 3.4, z1 - box), (x1 + 0.4, y + 1.0, z1), SHEET_DARK, 0.3)
    scene.box(
        (x0 + 0.6, y - 3.55, z1 - box + 0.8), (x1 - 0.6, y - 3.3, z1 - 0.8), blend(SHEET_DARK, "ffffff", 0.08), 0.1
    )
    for a, b in ((x0 - 0.4, x0 + 1.4), (x1 - 1.4, x1 + 0.4)):
        scene.thing(3, 2)
        scene.box((a, y - 1.9, z0), (b, y + 0.6, z1 - box), SHEET_DARK, 0.2)
    profile = slat_profile(z0 + 2.4, z1 - box, y)
    scene.thing(3, 2)
    a, b, n = x0 + 1.4, x1 - 1.4, len(profile)
    points = [(x, p, z) for x in (a, b) for p, z in profile]
    scene.add(points, [(k, n + k, n + k + 1, k + 1) for k in range(n - 1)], SHEET)
    # The hollows between the slats, each a dark line of its own.
    tall = (z1 - box - z0 - 2.4) / round((z1 - box - z0 - 2.4) / SLAT)
    z = z0 + 2.4
    scene.thing(0, 0)
    while z < z1 - box - 0.5:
        scene.box((a, y - 0.28, z - 0.12), (b, y - 0.1, z + 0.42), "565b5f")
        z += tall
    scene.thing(3, 2)
    scene.box((a, y - 1.5, z0 + 0.2), (b, y + 0.2, z0 + 2.6), SHEET_LIGHT, 0.3)
    middle = (x0 + x1) / 2
    for side in (-1, 1):
        x = middle + side * (x1 - x0) * 0.3
        grip = [(x - 1.8, y - 1.5, z0 + 1.4), (x - 1.6, y - 2.4, z0 + 1.6), (x + 1.6, y - 2.4, z0 + 1.6)]
        scene.tube([*grip, (x + 1.8, y - 1.5, z0 + 1.4)], 0.35, IRON, 7)
    scene.thing(2, 1)
    scene.box((middle - 1.1, y - 1.9, z0 + 0.6), (middle + 1.1, y - 1.4, z0 + 4.4), IRON_LIGHT, 0.1)
    scene.thing(2, 2)
    ring = [
        (middle + 1.0 * math.cos(t), y - 2.2, z0 + 2.6 + 1.3 * math.sin(t)) for t in (0, 0.6, 1.2, 1.9, 2.5, math.pi)
    ]
    scene.tube(ring, 0.32, IRON, 7)
    scene.box((middle - 1.5, y - 2.9, z0 + 0.2), (middle + 1.5, y - 1.9, z0 + 2.8), BRASS, 0.25)


def sprayed(scene, way, z0, z1, y, box, color, wide=1.7):
    """A line of paint from a can along the points `way`, (x, z), on the slats of a shutter: it follows them in and out,
    and runs down a little where the hand stopped."""
    top, foot = z1 - box, z0 + 2.4
    scene.thing(0, 0)
    fine = []
    for (a, b), (c, d) in itertools.pairwise(way):
        n = max(2, round(math.dist((a, b), (c, d)) / 0.5))
        fine += [(a + (c - a) * k / n, b + (d - b) * k / n) for k in range(n)]
    dots = [*fine, way[-1]]

    def blot(x, z, r):
        rows = 5
        for k in range(rows):
            low, high = z - r + 2 * r * k / rows, z - r + 2 * r * (k + 1) / rows
            half = math.sqrt(max(r * r - ((low + high) / 2 - z) ** 2, 0.0))
            p, q = out_at(low, foot, top, y) - 0.06, out_at(high, foot, top, y) - 0.06
            band = [(x - half, p, low), (x + half, p, low), (x + half, q, high), (x - half, q, high)]
            scene.add(band, [(0, 1, 2, 3)], color)

    for x, z in dots:
        blot(x, z, wide / 2)
    for x, z in (way[0], way[-1]):
        for k in range(7):
            blot(x, z - 0.6 * k, wide * 0.2)


def scrawl(x0, x1, z, high, seed):
    """Loops, and a stroke back under them, as a hand writes when it writes nothing."""
    chance, n = random.Random(seed), 60
    waves, lean = 3 + seed % 3, chance.uniform(4.2, 6.0)
    phase, path = chance.uniform(0, 1.5), []
    for k in range(n + 1):
        t = k / n
        a = math.tau * waves * t + phase
        tall = high / 2 * (1 - 0.5 * t) * (1 + 0.25 * math.sin(3 * a + seed))
        path.append((x0 + (x1 - x0) * t + lean * math.cos(a), z + tall * math.sin(a)))
    x, y = path[-1]
    for k in range(1, 13):
        t = k / 12
        path.append((x - (x1 - x0) * 0.8 * t, y + (z - high * 0.72 - y) * min(1.0, 2.4 * t) + 1.2 * math.sin(5 * t)))
    return path


class ShutShop(Weathered):
    """A shop with its shutters down: one before the door and one before the window, its awning taken in."""

    BOX = 5.5

    def __init__(self, scene, at, look, spray, seed):
        self.spray, self.seed = spray, seed
        super().__init__(scene, at, look)

    def shell(self):
        """Behind the shutters there is nothing to see but the dark in their cracks."""
        self.scene.thing(0, 0)
        self.scene.box((1.0, 4.4, 0.0), (127.0, 5.0, up(63)), "2c2729")

    def inside(self):
        """Nor any light."""

    def door(self):
        scene, (x0, x1) = self.scene, self.DOOR
        scene.thing(4, 2)
        scene.box((x0 - 0.4, -4.4, 0), (x1 + 0.4, 8.0, self.LEVEL), "b3a48d", 0.4)
        shutter(scene, x0, x1, self.LEVEL, self.HEAD + 0.5, 1.6, self.BOX)

    def window(self):
        scene, look, (x0, x1) = self.scene, self.look, self.WINDOW
        foot, wide = self.RISER, (x1 - x0) / 3
        scene.thing(4, 2)
        scene.box((x0 - 0.6, -0.4, 0), (x1 + 0.6, 3.2, foot - 1), look.paint)
        scene.box((x0 - 0.4, -2.0, 0), (x1 + 0.4, 0, 1.8), "b9ac96", 0.3)
        for n in range(3):
            scene.thing(3, 2)
            a, b = x0 + n * wide + 0.2, x0 + (n + 1) * wide - 0.2
            scene.panel(a, b, 1.9, foot - 1.6, -1.6, 1.3, look.paint, look.panel)
        scene.thing(4, 2)
        shape = [(3, foot - 1.6), (-2.4, foot - 1.6), (-2.6, foot - 1.0), (-3.6, foot - 0.7), (-3.6, foot + 0.2)]
        scene.molding(x0 - 0.8, x1 + 0.8, [*shape, (-0.6, foot + 0.8), (3, foot + 0.8)], "b9ac96")
        low, high = foot + 0.8, self.HEAD + 0.5
        shutter(scene, x0, x1, low, high, 1.0, self.BOX)
        way = scrawl(x0 + 14, x0 + 50, up(30), 15.0, self.seed)
        sprayed(scene, way, low, high, 1.0, self.BOX, self.spray)


# ---------------------------------------------------------------------------------- boarded up ---


class Nothing(Goods):
    """An empty shop: bare shelves, a crate left on the floor, papers."""

    def window(self, x0, x1, steps):
        (_front, low), (behind, high) = steps
        self.scene.thing(2, 1)
        for k in range(5):
            x = x0 + 9 + 12.5 * k + 3 * math.sin(k * 2.1)
            y = behind - 8 + 2 * math.cos(k * 3.0)
            self.scene.box((x - 1.8, y - 1.2, low), (x + 1.8, y + 1.2, low + 0.15), CARD)
        del high

    def shelf(self, x0, x1, y, z, row):
        if row == 1:
            self.scene.thing(2, 1)
            self.scene.box((x0 + 3, y - 2, z), (x0 + 8, y + 2, z + 4), "8a7a60", 0.2)

    def floor(self, x, y, z):
        self.scene.thing(3, 2)
        self.scene.box((x - 4.5, y - 3.5, z), (x + 4.5, y + 3.5, z + 7), "7d6a4c", 0.3)

    def counter(self, x0, x1, y, z):
        """Nothing on it."""

    def carving(self, x0, x1, y, z0, z1):
        raise NotImplementedError

    def sign(self, x, y, z):
        raise NotImplementedError


class BoardedShop(Weathered):
    """A shop given up: a sheet of rough board over its door, planks over its window with gaps between them, and behind
    the gaps the empty room. Its sign still says what it sold."""

    def __init__(self, scene, at, look, seed):
        self.seed, self.empty = seed, Nothing(scene)
        super().__init__(scene, at, look)
        scene.dx = at
        self.planks()
        scene.dx = 0.0

    def inside(self):
        sold, lamps = self.goods, len(self.scene.lamps)
        self.goods = self.empty
        Shop.inside(self)
        self.goods = sold
        del self.scene.lamps[lamps:]  # they hang there, off
        recolored(self.scene, lambda _color, _kind: ("8d8a80", "solid"), kinds=("glow",))

    def till(self, x, y, z):
        """Taken away."""

    def scales(self, x, y, z):
        """Taken away."""

    def planks(self):
        scene, chance = self.scene, random.Random(self.seed)
        x0, x1 = self.WINDOW
        y, z = -1.2, self.RISER + 5.4
        n = 0
        while z < self.HEAD - 1.0:
            wide = chance.uniform(6.4, 7.8)
            a = (x0 + chance.uniform(-0.2, 0.8), z + chance.uniform(-0.9, 0.9))
            b = (x1 - chance.uniform(-0.2, 0.8), z + chance.uniform(-0.9, 0.9))
            short = n in (1, 4)  # two that were too short, each with its end in the window
            if short:
                b = (x0 + (x1 - x0) * chance.uniform(0.62, 0.8), b[1])
            plank(scene, a, b, wide, y, 1.0, RAW[(n + self.seed) % 3])
            z += wide + (3.6 if n % 2 else 2.4)
            n += 1
        # One post nailed up the planks, and across the door two sheets with a batten over their joint.
        x = x0 + (x1 - x0) * 0.36
        plank(scene, (x, self.RISER + 2.0), (x + 1.2, self.HEAD - 0.4), 5.0, y - 1.0, 1.0, RAW[(self.seed + 1) % 3])
        a, b = self.DOOR
        split = self.LEVEL + 33.0
        for low, high, tone in ((self.LEVEL + 0.8, split, "a8916a"), (split + 0.3, self.HEAD - 1.6, "9b835d")):
            scene.thing(4, 2)
            h = (high - low) / 2
            w = (b - a) / 2 + 1.0
            at = ((a + b) / 2, 0.6, low + h)
            slab(scene, at, [(-w, -h), (w, -h), (w, h), (-w, h)], 0.9, tone, 0.0, cut=0.15)
            scene.thing(0, 0)
            for k in range(6):  # the waves of the wood's peeled face
                at_x, long = a + 3 + 5.0 * k, (high - low) * 0.36
                bend = [(at_x + 0.8 * math.sin(k + t), -0.36, low + h + long * (t / 2 - 1)) for t in range(5)]
                scene.tube(bend, 0.16, blend(tone, "000000", 0.22), 5)
            scene.thing(1, 1)
            for p in (a + 0.6, (a + b) / 2, b - 0.6):
                for q in (low + 1.4, high - 1.4):
                    scene.ball((p, -0.4, q), (0.5, 0.25, 0.5), IRON, around=8, down=6)
        plank(scene, (a - 0.2, split + 0.6), (b + 0.2, split - 0.6), 5.6, -0.4, 1.0, RAW[self.seed % 3])
        plank(scene, (a + 1.0, self.LEVEL + 5.0), (b - 0.6, split - 5.0), 5.2, -0.4, 1.0, RAW[(self.seed + 2) % 3])


# ---------------------------------------------------------------------------------- burnt out ---


CHAR, CHAR_LIGHT, CHAR_DARK = "3a3433", "4c4441", "2a2626"
BURNT = Look(CHAR, CHAR_DARK, CHAR, Nothing, RoomLook("3d3735", "2f2a29", ("3a3532", "322d2b"),
             (CHAR_LIGHT, CHAR, CHAR_DARK)), "332d2c")  # fmt: skip


def shards(scene, x0, x1, z0, z1, y, seed, frames):
    """What is left of a pane in its frame: teeth of glass round the edge, none in the middle."""
    chance = random.Random(seed)
    wide, high = x1 - x0, z1 - z0
    for k in range(frames):
        side, t = k % 4, chance.random() * 0.8 + 0.1
        long = chance.uniform(0.14, 0.4) * min(wide, high)
        base = chance.uniform(0.10, 0.2)
        if side in (0, 1):
            x, way = x0 + wide * t, 1 if side == 0 else -1
            edge = z0 if side == 0 else z1
            points = [(x - wide * base, edge), (x + wide * base, edge), (x + chance.uniform(-2, 2), edge + way * long)]
        else:
            z, way = z0 + high * t, 1 if side == 2 else -1
            edge = x0 if side == 2 else x1
            points = [(edge, z - high * base), (edge, z + high * base), (edge + way * long, z + chance.uniform(-2, 2))]
        scene.thing(1, 0)
        scene.add([(x, y, z) for x, z in points] + [(x, y + 0.5, z) for x, z in points],
                  [(0, 1, 2), (5, 4, 3), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)], "8fa0a3")  # fmt: skip


def flames_left(scene, x0, x1, z, high, plumes):
    """Soot over an opening from `x0` to `x1`, its head at `z`: a plume over each of `plumes`, (middle, half its width,
    how high), drawn out thin by its own draft and darkest at the opening."""
    n = round((x1 - x0) / 1.5)
    for level, (reach, share) in enumerate(((1.0, 0.76), (0.72, 0.55), (0.42, 0.34))):
        edge = []
        for k in range(n + 1):
            x = x0 + (x1 - x0) * k / n
            inner = min(1.0, min(k, n - k) / 4)
            lift = 0.10 * inner
            for middle, half, tall in plumes:
                away = abs(x - middle - 1.5 * math.sin(x * 0.4 + middle)) / (half * (1.0 - 0.1 * level))
                if away < 1.0:
                    ragged = 0.9 + 0.1 * math.sin(x * 1.3 + middle + level)
                    lift = max(lift, tall * (1.0 - away**1.4) * ragged)
            edge.append((x, z + high * reach * lift))
        soot(scene, z, edge, share, 0.04 * level)


class BurntShop(Shop):
    """A shop after a fire: its wood charred, its glass gone but for teeth in the frames, its shelves fallen, the
    beams of its ceiling down in the room, two boards across the door, soot up the wall."""

    def __init__(self, scene, at):
        super().__init__(scene, at, BURNT)
        # What the fire did not eat it blackened: the stones, the sheet metal, the sills.
        spared = {*RAW, "8fa0a3", CHAR, CHAR_LIGHT, CHAR_DARK}

        def sooted(color, kind):
            own = color in spared or max(color[i : i + 2] for i in (0, 2, 4)) < "60"
            return (color if own else blend(color, "241f1f", 0.5), kind)

        recolored(scene, sooted)
        scene.dx = at
        plumes = ((23, 17, 0.8), (60, 15, 1.0), (84, 13, 0.6), (108, 16, 0.92))
        flames_left(scene, 1.0, 127.0, up(62.5), 40.0, plumes)
        scene.dx = 0.0

    def glassless(self, build):
        """What `build` makes, with its panes left out."""
        build()
        recolored(self.scene, lambda _color, _kind: None, kinds=("glass",))

    def door(self):
        scene, (x0, x1) = self.scene, self.DOOR
        self.glassless(super().door)
        gone = {CARD, "5f8a5a"}  # the card in the door, burnt
        recolored(scene, lambda color, kind: None if color in gone else (color, kind))
        shards(scene, x0 + 4.2, x0 + 19.8, 20.2, up(48) - 6.6, 3.6, 5, 5)
        plank(scene, (x0 - 0.2, 27.0), (x1 + 0.2, 22.6), 5.6, 0.4, 1.0, RAW[1])
        plank(scene, (x0 - 0.2, 45.0), (x1 + 0.2, 47.6), 5.6, 0.4, 1.0, RAW[0])

    def window(self):
        self.glassless(super().window)
        x0, x1 = self.WINDOW
        wide = (x1 - x0) / 3
        for n in range(3):
            a, b = x0 + n * wide + 0.8, x0 + (n + 1) * wide - 0.8
            shards(self.scene, a, b, self.RISER + 1.4, up(46), 1.0, 11 + n, 7)

    def inside(self):
        scene, level, (x0, x1) = self.scene, self.LEVEL, self.WINDOW
        scene.thing(3, 2)
        scene.box((x0 + 1, 3.0, level), (x1 - 1, 4.0, self.RISER), CHAR_DARK)
        # The shelves, down on one side; two beams from the ceiling; a heap of plaster and burnt boards.
        back = self.ROOM
        for k, (a, b, drop) in enumerate(((52, 86, 9.0), (52, 84, 5.0), (90, 120, -8.0), (88, 119, -4.0))):
            z = level + 8 + 9.0 * k
            scene.thing(3, 2)
            points = [
                (p, q, r) for q in (back - 7, back) for p, r in ((a, z), (b, z - drop), (b, z - drop + 1), (a, z + 1))
            ]
            faces = [(0, 1, 2, 3), (4, 7, 6, 5), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)]
            scene.add(points, faces, CHAR_LIGHT)
        for a, b in (((54, 16, level + 1), (100, 36, 66)), ((112, 12, level + 1), (84, 34, 62)),
                     ((14, 12, level + 1), (30, 36, 60))):  # fmt: skip
            scene.thing(4, 2)
            scene.tube([a, b], 1.9, CHAR_LIGHT, 4)
        chance = random.Random(8)
        for _k in range(46):
            x, y = chance.uniform(x0 + 2, x1 - 2), chance.uniform(6, 26)
            r = chance.uniform(1.2, 3.4)
            high = level + 8.0 * math.exp(-(((x - 84) / 22) ** 2)) * chance.random()
            scene.thing(2, 1)
            tone = chance.choice((CHAR, CHAR_LIGHT, "5a524d", CHAR_DARK, "6b625a"))
            scene.box((x - r, y - r * 0.7, level), (x + r, y + r * 0.7, high + r), tone, 0.4)
        for k in range(5):
            x = x0 + 6 + 15 * k
            scene.thing(2, 1)
            scene.tube(
                [(x, 8 + k, level + 2), (x + 9 - 4 * k, 12 + 2 * k, level + 12 + 2 * (k % 2))], 0.9, CHAR_DARK, 5
            )
        del x0, x1

    def sign(self):
        """The board hangs from one corner, its picture gone."""
        scene = self.scene
        scene.thing(4, 2)
        outline = [(-20, -4.4), (20, -4.4), (20, 4.4), (-20, 4.4)]
        slab(scene, (23.6, -1.4, self.HEAD + 3.0), outline, 1.4, "403836", -0.10, cut=0.3)
        scene.thing(2, 1)
        scene.tube([(6.5, -3.4, up(62)), (6.5, -3.4, self.HEAD + 8.0)], 0.3, IRON, 6)

    def awning(self):
        """The bar and one arm of the awning, bent, with rags of its cloth."""
        scene, x0, x1 = self.scene, 45.6, 122.4
        z0, z1 = up(60) - 1.6, up(54.6)
        scene.thing(4, 2)
        scene.box((x0 - 0.6, -5.6, z0 - 1.0), (x1 + 0.6, -1.6, z0 + 1.7), CHAR_LIGHT, 0.5)
        scene.thing(3, 2)
        bar = [
            (x0 - 0.8, -13.0, z1 - 1),
            (x0 + 24, -13.6, z1 - 3.2),
            (x0 + 48, -12.0, z1 - 8.0),
            (x1 - 6, -9.0, z1 - 15),
        ]
        scene.tube(bar, 0.5, IRON, 8)
        scene.tube([(x0 - 0.4, -3.4, 50.0), (x0 - 0.4, -9.0, 58.4), (x0 - 0.4, -13.0, z1 - 1)], 0.5, IRON, 8)
        chance = random.Random(6)
        for k in range(9):
            x = x0 + 3 + 8.2 * k
            wide, long = chance.uniform(1.6, 3.4), chance.uniform(4.0, 13.0)

            def rag(u, v, x=x, wide=wide, long=long, k=k):
                half = wide * (1 - 0.75 * v)
                return (
                    x + (2 * u - 1) * half + 0.8 * math.sin(v * 3 + k),
                    -5.8 - 1.2 * math.sin(v * 2.4),
                    z0 - 0.8 - long * v,
                )

            scene.thing(2, 1)
            scene.sheet(4, 6, rag, (CHAR, "4a3a36", "5a4038")[k % 3], thick=0.15)


SPRAYS = {"bread": "c9a13e", "grocer": "c0483c", "cafe": "5c8fb5", "pharmacy": "b5503f", "signs": "7ea35a"}
