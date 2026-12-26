"""The shops of the city, open: what each sells and what its room looks like.

The front with its posts, its door and its window is `Shop` of `fronts.py`; `Storefront` here adds what the kinds
differ in: whether cloth hangs over the window or lamps reach out over a carved board, the color of the sign's board,
and a room that a kind may furnish for itself. A kind of shop is a `Wares` class and a `Look`.
"""

import math
from dataclasses import dataclass, replace

from drawing import blend, up
from fronts import (
    BRASS,
    BRASS_DARK,
    BREAD_SHOP,
    CARD,
    CREAM,
    CRUMB,
    CRUST,
    IRON,
    IRON_LIGHT,
    TAU,
    WOOD,
    WOOD_DARK,
    WOOD_LIGHT,
    Bread,
    Goods,
    RoomLook,
    Shop,
    ShopLook,
)
from kit import disc, recolored, slab

GLASS_BROWN, GLASS_GREEN, TIN = "7a4a2a", "5f7d5a", "9aa0a2"


@dataclass(frozen=True)
class Look(ShopLook):
    """A shop's colors, with those of its sign's board and of the light stripe of its awning."""

    board: str = ""
    pale: str = CREAM


class Wares(Goods):
    """What a shop sells, with the shapes that several kinds of shop need."""

    weighs = True  # a pair of scales stands on the counter

    def fit(self, shop):
        """Furnishes the room. A kind that returns False has the steps, the shelves and the counter of every shop."""
        return False

    def in_place_of_scales(self, x, y, z):
        """What stands at the counter's end in a shop that weighs nothing."""

    def frieze(self, x0, x1, y, z0, z1):
        """What is carved on the long board over a window that has no awning."""
        raise NotImplementedError

    # ------------------------------------------------ tins, jars, bottles, boxes ---

    def tin_can(self, x, y, z, r=1.5, high=3.6, label="b5473b"):
        scene = self.scene
        scene.thing(2, 1)
        scene.turned((x, y, z), [(r, 0), (r, high)], TIN, 18)
        scene.turned((x, y, z), [(r * 1.03, high * 0.14), (r * 1.03, high * 0.86)], label, 18)
        scene.turned((x, y, z + high * 0.36), [(r * 1.05, 0), (r * 1.05, high * 0.24)], CARD, 18)

    def jar(self, x, y, z, r=1.5, high=3.8, body="c9d0c8", lid="8d6b3d", label=CARD):
        scene = self.scene
        scene.thing(2, 1)
        scene.turned((x, y, z), [(r * 0.94, 0), (r, 0.4), (r, high * 0.76), (r * 0.8, high * 0.86)], body, 18)
        scene.turned((x, y, z + high * 0.84), [(r * 0.9, 0), (r * 0.94, high * 0.16)], lid, 18)
        if label:
            scene.turned((x, y, z + high * 0.22), [(r * 1.03, 0), (r * 1.03, high * 0.38)], label, 18)

    def bottle(self, x, y, z, r=1.1, high=6.2, glass=GLASS_BROWN, label=CARD, cork="c8a06a"):
        scene = self.scene
        scene.thing(2, 1)
        neck = high * 0.62
        shape = [(r * 0.92, 0), (r, 0.3), (r, neck * 0.86), (r * 0.42, neck * 1.12), (r * 0.38, high * 0.94)]
        scene.turned((x, y, z), shape, glass, 18)
        scene.turned((x, y, z + high * 0.92), [(r * 0.34, 0), (r * 0.34, high * 0.1)], cork, 10)
        if label:
            scene.turned((x, y, z + neck * 0.2), [(r * 1.04, 0), (r * 1.04, neck * 0.5)], label, 18)

    def package(self, x, y, z, wide, deep, high, color, band=CARD):
        scene = self.scene
        scene.thing(2, 1)
        scene.box((x - wide / 2, y - deep / 2, z), (x + wide / 2, y + deep / 2, z + high), color, 0.15)
        if band:
            low, top = z + high * 0.34, z + high * 0.66
            scene.box((x - wide / 2 - 0.06, y - deep / 2 - 0.08, low), (x + wide / 2 + 0.06, y, top), band)

    def row(self, x0, x1, step, put):
        """Calls `put(x, n)` for as many things `step` wide as stand between the two ends."""
        n = max(1, int((x1 - x0) // step))
        for k in range(n):
            put(x0 + (x1 - x0) * (k + 0.5) / n, k)


class Loaves(Bread, Wares):
    """The bread of the first shop, with a board for the window that has no awning."""

    def frieze(self, x0, x1, y, z0, z1):
        """Loaves between ears of wheat."""
        z, n = (z0 + z1) / 2, 4
        for k in range(n):
            x = x0 + (x1 - x0) * (k + 0.5) / n
            self.scene.thing(2, 1)
            self.scene.ball((x, y - 0.6, z), (3.6, 1.2, 1.9), CRUST, around=18, down=10)
            for cut in (-1, 0, 1):
                self.scene.ball((x + 1.6 * cut, y - 1.5, z + 0.5), (0.45, 0.4, 1.0), CRUMB, 0.4, around=10, down=6)
            for side in (-1, 1):
                self.scene.thing(1, 1)
                for m in range(3):
                    for lift in (-0.8, 0.8):
                        at = (x + side * (5.2 + 1.2 * m), y - 0.5, z + lift)
                        self.scene.ball(at, (0.85, 0.4, 0.5), BRASS, side * 0.5, around=8, down=5)


# ---------------------------------------------------------------------------------- the front ---


class Storefront(Shop):
    """A shop front 128 wide with its room. Without an `awning` the board over its window is carved with what it sells,
    and two lamps on bent arms reach out over it."""

    def __init__(self, scene, at, look, awning=True):
        self.cloth = awning
        super().__init__(scene, at, look)

    def inside(self):
        fitted = isinstance(self.goods, Wares) and self.goods.fit(self)
        if not fitted:
            super().inside()

    def scales(self, x, y, z):
        if getattr(self.goods, "weighs", True):
            super().scales(x, y, z)
        else:
            self.goods.in_place_of_scales(x, y, z)

    def sign(self):
        own = self.look
        board = getattr(own, "board", "")
        if board:  # the earlier shop paints its sign's board in its panels' color
            self.look = replace(own, panel=board)
        super().sign()
        self.look = own

    def awning(self):
        if self.cloth:
            pale = getattr(self.look, "pale", CREAM)
            if pale == CREAM:
                super().awning()
            else:
                self.pale_awning(pale)
            return
        scene, look = self.scene, self.look
        x0, x1, z0, z1, y = 48.6, 119.4, self.HEAD + 0.6, up(62.2), -2.2
        board = getattr(look, "board", "") or blend(look.panel, "000000", 0.15)
        scene.thing(4, 2)
        scene.box((x0 + 0.8, y, z0 + 0.8), (x1 - 0.8, -0.8, z1 - 0.8), blend(board, "000000", 0.08))
        scene.thing(4, 2)
        scene.frame(x0, x1, z0, z1, y - 0.8, -0.8, 1.1, BRASS, 0.3)
        self.goods.frieze(x0 + 1.4, x1 - 1.4, y, z0 + 1.4, z1 - 1.4)
        for x in (x0 + 13, x1 - 13):
            self.reaching_lamp(x)

    def pale_awning(self, pale):
        """The awning with another light stripe: its cream parts are taken over in `pale`."""
        first = len(self.scene.lines)
        super().awning()
        recolored(self.scene, lambda color, kind: (pale if color == CREAM else color, kind), since=first)

    def reaching_lamp(self, x):
        """A lamp on a bent arm over the board: a plate on the wall, the arm, and a shade of sheet metal. It is day, and
        it is off."""
        scene, z = self.scene, up(61)
        scene.thing(3, 2)
        scene.box((x - 1.1, -5.2, z + 3.0), (x + 1.1, -4.0, z + 6.0), IRON, 0.2)
        arm = [(x, -4.6, z + 4.6), (x, -8.0, z + 7.0), (x, -11.5, z + 6.6), (x, -13.0, z + 3.6)]
        scene.tube(arm, 0.42, IRON, 8)
        scene.thing(4, 2)
        shade = [(3.4, 0), (3.1, 0.7), (1.5, 2.3), (0.9, 3.4), (0.7, 4.0)]
        scene.turned((x, -13.0, z - 0.2), shade, blend(self.look.paint, "ffffff", 0.18), 24)


# ---------------------------------------------------------------------------------- fruit ---


FRUIT = {
    "apple": "b4463a",
    "green": "93a94e",
    "orange": "d98a38",
    "lemon": "dcc158",
    "tomato": "c4563a",
    "plum": "76507a",
    "pear": "aeb257",
    "potato": "a98a5c",
    "cabbage": "8fae6c",
}


class Fruit(Wares):
    """Crates of fruit that lean to the street, bananas on a hook, tins and jars on the shelves."""

    def one(self, kind, at, r):
        """One fruit; what it lies on is its middle's height less its own radius."""
        scene, (x, y, z) = self.scene, at
        color = blend(FRUIT[kind], self.chance.choice(("ffffff", "000000")), self.chance.uniform(0.0, 0.09))
        scene.thing(2, 2)
        if kind == "lemon":
            scene.ball(at, (r * 1.2, r * 0.86, r * 0.86), color, self.chance.uniform(-0.6, 0.6), around=14, down=9)
            return
        if kind == "pear":
            shape = [(0.2, -r), (r * 0.8, -r * 0.7), (r, 0), (r * 0.62, r * 0.8), (r * 0.36, r * 1.5), (0.1, r * 1.7)]
            scene.turned(at, shape, color, 14)
            return
        if kind == "cabbage":
            scene.ball(at, (r, r, r * 0.9), color, around=16, down=10)
            for k in range(4):  # the outer leaves, with their ribs
                a = -2.4 + k * 0.55
                spot = (x + r * 0.5 * math.cos(a), y + r * 0.5 * math.sin(a), z + r * 0.1)
                scene.thing(1, 1)
                scene.ball(spot, (r * 0.66, r * 0.5, r * 0.78), blend(color, "ffffff", 0.07 * k), a, around=12, down=8)
            return
        scene.ball(at, (r, r, r * (0.8 if kind == "tomato" else 0.94)), color, around=14, down=9)
        if kind in ("apple", "green"):
            scene.tube([(x, y - 0.1, z + r * 0.8), (x + 0.3, y - 0.2, z + r * 1.35)], 0.17, WOOD_DARK, 5)
        elif kind == "tomato":
            scene.ball((x, y, z + r * 0.8), (r * 0.5, r * 0.5, 0.2), FRUIT["cabbage"], around=8, down=5)

    def crate(self, x0, x1, y, z, kind, r=1.75, tilt=0.42, rows=4, deep=6.4):
        """A crate of slats that leans to the street, filled in a pack like the one they come in. `y` is its front."""
        scene = self.scene
        wide = x1 - x0
        half, c, s = wide / 2, math.cos(tilt), math.sin(tilt)
        middle = (x0 + x1) / 2

        def at(across, along, off):
            return (middle + across, y + along * c - off * s, z + along * s + off * c)

        def block(a, b, d, e, low, high, color):
            points = [at(u, v, w) for w in (low, high) for u, v in ((a, d), (b, d), (b, e), (a, e))]
            faces = [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
            scene.add(points, faces, color)

        scene.thing(3, 2)
        block(-half, half, 0, deep, -0.4, 0.2, WOOD_DARK)
        for low in (0.0, 1.5):  # two slats on each side
            for a, b, d, e in ((-half, half, -0.5, 0), (-half, half, deep, deep + 0.5)):
                block(a, b, d, e, low, low + 1.2, WOOD_LIGHT)
            for a, b in ((-half, -half + 0.5), (half - 0.5, half)):
                block(a, b, 0, deep, low, low + 1.2, WOOD)
        n = max(2, int((wide - 1.2) // (2 * r * 0.98)))
        step = (deep - 2 * r * 0.8) / max(1, rows - 1)
        for j in range(rows):
            for k in range(n - (j % 2)):
                across = (k - (n - 1 - (j % 2)) / 2) * (wide - 1.4) / n
                spot = at(across, r * 0.85 + step * j, 1.2 + r * 0.6 + 0.25 * (j % 2))
                self.one(kind, spot, r * self.chance.uniform(0.94, 1.04))

    def window(self, x0, x1, steps):
        (front, low), (behind, high) = steps
        front, behind = front - 2.8, behind - 3.0
        edges = [x0 + 0.4 + (x1 - x0 - 0.8) * k / 4 for k in range(5)]
        for k, kind in enumerate(("orange", "apple", "lemon", "green")):
            self.crate(edges[k] + 0.4, edges[k + 1] - 0.4, front, low, kind, rows=3, deep=5.0)
            self.ticket((edges[k] + edges[k + 1]) / 2 + 3.5, front - 0.4, low + 1.2)
        for k, (kind, r) in enumerate((("tomato", 1.6), ("cabbage", 3.0), ("plum", 1.4), ("pear", 1.6))):
            a, b = edges[k] + 0.4, edges[k + 1] - 0.4
            self.crate(a, b, behind, high, kind, r, rows=2 if r > 2.5 else 3, deep=6.0)
        self.bananas(x0 + 26.5, 14.0, 44.0)
        self.garlic(x0 + 5.0, 12.5, 46.0)

    def bananas(self, x, y, z):
        """A hand of bananas on a hook from the ceiling."""
        scene = self.scene
        scene.thing(2, 1)
        scene.tube([(x, y, z), (x, y, 78.0)], 0.18, IRON, 6)
        for k in range(7):
            a = math.pi * (0.95 + 0.183 * k) + 0.1
            path = []
            for t in range(7):
                s = t / 6
                out = 0.5 + 3.6 * math.sin(math.pi * s * 0.62)
                path.append((x + out * math.cos(a), y + out * 0.7 * math.sin(a), z - 8.4 * s + 0.4))
            scene.thing(2, 2)
            color = blend("dcbc4c", "ffffff", 0.1 * (k % 2))
            scene.tube(path, [0.3, 0.8, 1.05, 1.1, 1.0, 0.7, 0.28], color, 10)
        scene.ball((x, y, z + 0.2), (0.9, 0.9, 0.8), "8d7a3c", around=10, down=6)

    def garlic(self, x, y, z):
        """A braid of garlic."""
        scene = self.scene
        scene.thing(2, 1)
        scene.tube([(x, y, z - 14), (x, y, 78.0)], 0.3, "c2a874", 6)
        for k in range(6):
            for side in (-1, 1):
                scene.thing(2, 2)
                at = (x + side * 1.25, y - 0.6, z - 1.0 - 2.4 * k - (side > 0) * 1.1)
                scene.ball(at, (1.35, 1.3, 1.2), "ddd2bd", around=12, down=8)

    def shelf(self, x0, x1, y, z, row):
        if row % 3 == 0:  # sacks of meal and tins, the heavy things below
            colors = ("b5473b", "5b7848", "c58a3a", "496a80")
            self.row(x0, x1, 4.2, lambda x, n: self.tin_can(x, y, z, 1.8, 4.8, colors[(n // 3) % 4]))
        elif row % 3 == 1:
            colors = ("a8433a", "b9823a", "6f5a84", "7f8f45")
            self.row(x0, x1, 4.0, lambda x, n: self.jar(x, y, z, 1.7, 5.0, colors[(n // 2) % 4], "c9b27a"))
        else:
            greens = (GLASS_GREEN, "9b8a3a", GLASS_BROWN)
            self.row(x0, x1, 3.2, lambda x, n: self.bottle(x, y, z, 1.25, 7.6, greens[(n // 3) % 3]))

    def floor(self, x, y, z):
        """A sack of potatoes, its rim rolled down."""
        scene = self.scene
        scene.thing(3, 2)
        shape = [(4.6, 0), (5.4, 2.5), (5.2, 8.0), (4.6, 11.5), (5.5, 12.4), (5.4, 13.6), (4.4, 13.4), (4.0, 11)]
        scene.turned((x, y, z), shape, "b09868", 26, squash=0.85)
        for k in range(12):
            a, out = TAU * k * 0.382, 3.6 * math.sqrt((k + 0.4) / 12)
            spot = (x + out * math.cos(a), y + out * math.sin(a) * 0.85, z + 13.0 + (3.6 - out) * 0.35)
            self.one("potato", spot, 1.35)

    def counter(self, x0, x1, y, z):
        """Two pineapples and a melon."""
        scene = self.scene
        for x, high in ((x0 + 1.4, 5.0), (x1 - 0.6, 4.4)):
            scene.thing(2, 2)
            scene.turned((x, y, z), [(1.1, 0), (1.9, 1.2), (1.9, high - 1.4), (1.0, high)], "b98a3a", 16)
            for k in range(3):
                rings = [
                    (x + 1.95 * math.cos(TAU * n / 16), y + 1.95 * math.sin(TAU * n / 16), z + 1.3 + k)
                    for n in range(17)
                ]
                scene.tube(rings, 0.13, "8d6428", 4)
            for k in range(7):
                a = TAU * k / 7
                tip = (x + 1.9 * math.cos(a), y + 1.9 * math.sin(a), z + high + 3.0)
                scene.tube([(x, y, z + high - 0.3), tip], [0.6, 0.12], "6f8c4a", 5)
        scene.thing(2, 2)
        scene.ball(((x0 + x1) / 2 + 0.4, y - 0.8, z + 2.1), (2.6, 2.3, 2.1), "7d9a55", around=18, down=10)

    def leaf(self, at, long, turn, color):
        outline = [
            (0, 0),
            (long * 0.3, long * 0.24),
            (long * 0.7, long * 0.2),
            (long, 0),
            (long * 0.7, -long * 0.2),
            (long * 0.3, -long * 0.24),
        ]
        slab(self.scene, at, outline, 0.6, color, turn, cut=0.2)

    def carving(self, x0, x1, y, z0, z1):
        """A twig with leaves and cherries on either side."""
        middle, z = (x0 + x1) / 2, (z0 + z1) / 2
        for side in (-1, 1):
            self.scene.thing(2, 1)
            twig = [
                (middle + side * 7.2, y - 0.3, z - 0.6),
                (middle + side * 12, y - 0.4, z + 0.6),
                (middle + side * 17.4, y - 0.3, z - 0.2),
            ]
            self.scene.tube(twig, 0.28, "7a5a38", 6)
            for k, turn in ((0, 0.7), (1, -0.6), (2, 0.5)):
                at = (middle + side * (8.6 + 3.1 * k), y, z + 0.2)
                self.leaf(at, 3.6, turn if side > 0 else math.pi - turn, "6d8f55")
            for k in (0, 1):
                at = (middle + side * (11.6 + 2.6 * k), y - 0.7, z - 1.6)
                self.scene.ball(at, (1.1, 0.7, 1.1), FRUIT["apple"], around=12, down=8)

    def frieze(self, x0, x1, y, z0, z1):
        """A garland: apples, pears and lemons between leaves."""
        z, n = (z0 + z1) / 2, 11
        for k in range(n):
            x = x0 + (x1 - x0) * (k + 0.5) / n
            self.scene.thing(2, 1)
            for turn in (0.5, math.pi - 0.5, -0.5, math.pi + 0.5):
                self.leaf((x, y, z), 3.4, turn, "6d8f55")
            kind = ("apple", "lemon", "pear")[k % 3]
            self.scene.ball((x, y - 0.9, z), (1.7, 1.0, 1.7), FRUIT[kind], around=14, down=8)

    def sign(self, x, y, z):
        """An apple with its leaf."""
        scene = self.scene
        scene.thing(5, 2)
        shape = [(0.8, -3.2), (2.6, -2.8), (3.9, -0.4), (3.6, 1.8), (2.0, 2.9), (0.5, 2.4)]
        scene.turned((x, y, z), shape, FRUIT["apple"], 26, squash=0.7)
        scene.tube([(x, y, z + 2.2), (x + 0.5, y, z + 4.2)], 0.34, WOOD_DARK, 6)
        self.leaf((x + 0.5, y - 0.2, z + 3.4), 3.6, 0.35, "6d8f55")


# ---------------------------------------------------------------------------------- coffee ---


class Coffee(Wares):
    """A café: a ledge along the window with cakes, two tables with their chairs, a counter with the machine."""

    weighs = False

    def fit(self, shop):
        scene, level, back = self.scene, shop.LEVEL, shop.ROOM
        x0, x1 = shop.WINDOW
        light, middle, dark = shop.look.room.wood
        # The wall under the window, and the ledge of thick wood along the glass.
        scene.thing(3, 2)
        scene.box((x0 + 1, 3.0, level), (x1 - 1, 4.2, shop.RISER + 0.6), middle, 0.2)
        ledge = shop.RISER + 1.4
        scene.thing(3, 2)
        scene.box((x0 + 1, 3.0, ledge - 1.4), (x1 - 1, 9.4, ledge), light, 0.3)
        self.on_the_ledge(x0 + 1, x1 - 1, 6.2, ledge)
        scene.thing(2, 2)
        scene.box((10, 9, level), (28, 20, level + 0.5), "5a4a3c", 0.2)
        for x, y in ((58.5, 18.5), (76.0, 23.0)):
            self.table(x, y, level)
        self.chair(50.0, 22.5, level, -0.5)
        self.chair(66.4, 14.8, level, 2.6)
        self.chair(84.6, 18.6, level, 2.9)
        shop.shelves(50.0, 121.0, back, 2)
        shop.shelves(4.0, 19.0, back, 1)
        wall, a, b = back - 1.2, 33.4, 46.4
        scene.thing(3, 2)
        scene.frame(a - 2, b + 2, level, level + 56, wall - 1.4, back, (2, 2, 0, 2), light)
        scene.thing(3, 2)
        scene.panel(a, b, level, level + 24, wall - 1.4, 1.6, middle, dark)
        scene.panel(a, b, level + 24, level + 54, wall - 1.4, 1.6, middle, dark)
        shop.counter(93.0, 121.0, 27.0, level)
        for x, y, z in ((58.5, 18.0, 43.0), (76.0, 22.0, 44.0), (106.0, 25.0, 47.0), (21.0, 25.0, 50.0)):
            self.shaded_lamp(x, y, z, shop.CEILING)
        return True

    def shaded_lamp(self, x, y, z, ceiling):
        """A shade of enamel over a bulb, low on its cord."""
        scene = self.scene
        scene.thing(3, 2)
        scene.tube([(x, y, z + 5.4), (x, y, ceiling)], 0.22, IRON, 8)
        shade = [(5.2, 0), (4.9, 0.5), (2.6, 2.8), (1.4, 4.2), (1.2, 5.6)]
        scene.turned((x, y, z), shade, "3f5a4c", 30)
        scene.thing(2, 1)
        scene.ball((x, y - 0.6, z - 0.1), (2.3, 2.3, 1.9), "ffe0a0", kind="glow", around=24, down=14)
        scene.lamp((x, y, z - 2.4), 7.0, 1.6)

    def table(self, x, y, level):
        scene, z = self.scene, level + 18.6
        scene.thing(3, 2)
        scene.turned((x, y, level), [(4.2, 0), (3.6, 0.8), (0.9, 1.6), (0.8, 17.6)], IRON, 18)
        scene.thing(3, 2)
        scene.turned((x, y, z - 1.0), [(6.4, 0), (6.7, 0.5), (6.4, 1.0)], "a06e42", 34)
        self.cup(x - 2.6, y - 2.2, z)
        self.cup(x + 2.8, y + 0.8, z)
        scene.thing(2, 1)  # a small vase with a flower
        scene.turned((x - 0.2, y + 2.6, z), [(0.7, 0), (0.95, 1.2), (0.45, 2.6)], "5f7f86", 12)
        scene.tube([(x - 0.2, y + 2.6, z + 2.4), (x, y + 2.4, z + 5.0)], 0.14, "5b7848", 5)
        scene.ball((x, y + 2.4, z + 5.4), (0.95, 0.95, 0.8), "b4463a", around=10, down=6)

    def cup(self, x, y, z, color="e4dac6"):
        """A cup on its saucer, with coffee in it."""
        scene = self.scene
        scene.thing(2, 1)
        scene.turned((x, y, z), [(1.2, 0), (2.1, 0.3), (2.1, 0.45), (1.0, 0.35)], color, 18)
        scene.turned((x, y, z + 0.4), [(0.7, 0), (1.15, 0.8), (1.25, 1.9), (1.05, 1.9)], color, 18)
        scene.turned((x, y, z + 1.6), [(1.08, 0), (1.08, 0.1)], "5c3a22", 18)
        ear = [(x + 1.1 + 0.7 * math.sin(math.pi * k / 5), y, z + 0.9 + 1.1 * k / 5) for k in range(6)]
        scene.tube(ear, 0.18, color, 5)

    def chair(self, x, y, level, turn):
        """A chair of bent wood: four legs, a round seat, a hoop for the back with a smaller hoop in it."""
        scene, z = self.scene, level + 11.6
        c, s = math.cos(turn), math.sin(turn)
        scene.thing(2, 1)
        for a in (0.7, 2.4, 3.9, 5.5):
            foot = (x + 3.9 * math.cos(a + turn), y + 3.9 * math.sin(a + turn), level)
            scene.tube([foot, (x + 3.0 * math.cos(a + turn), y + 3.0 * math.sin(a + turn), z)], 0.42, WOOD_DARK, 6)
        scene.thing(2, 2)
        scene.turned((x, y, z - 0.4), [(3.9, 0), (4.1, 0.5), (3.8, 1.0)], "a2703f", 22)
        for wide, high in ((3.6, 12.4), (2.1, 9.4)):
            hoop = []
            for k in range(13):
                t = math.pi * k / 12
                across, up_ = wide * math.cos(t), high * math.sin(t) ** 0.6
                away = 3.4 + 0.10 * up_
                hoop.append((x - away * c - across * s, y - away * s + across * c, z + 0.4 + up_))
            scene.thing(2, 1)
            scene.tube(hoop, 0.46, WOOD_DARK, 7)

    def on_the_ledge(self, x0, x1, y, z):
        """Cakes on stands, a tray of buns, cups on their saucers, a card that says nothing."""
        self.cake(x0 + 9.0, y + 0.4, z, "7a4630", "d9c6a4")
        self.cup(x0 + 18.6, y - 1.0, z)
        self.tray(x0 + 29.5, y, z)
        scene = self.scene
        scene.thing(2, 1)  # the menu in its frame, on a foot
        slab(
            scene,
            (x0 + 41.5, y - 1.2, z + 3.6),
            [(-2.6, -3.4), (2.6, -3.4), (2.6, 3.4), (-2.6, 3.4)],
            0.5,
            WOOD_DARK,
            lean=0.2,
            cut=0.1,
        )
        slab(
            scene,
            (x0 + 41.5, y - 1.75, z + 3.6),
            [(-2.0, -2.8), (2.0, -2.8), (2.0, 2.8), (-2.0, 2.8)],
            0.1,
            CARD,
            lean=0.2,
        )
        self.cake(x0 + 51.0, y + 0.4, z, "c98f8a", "efe2cc")
        self.cup(x0 + 60.4, y - 1.0, z)
        self.cup(x0 + 66.0, y + 0.6, z)

    def cake(self, x, y, z, sides, top):
        """A cake with a slice out of it, on a stand."""
        scene = self.scene
        scene.thing(2, 2)
        stand = [(2.4, 0), (1.0, 0.7), (0.7, 2.0), (5.2, 2.6), (5.4, 3.0), (5.0, 3.1)]
        scene.turned((x, y, z), stand, "d6cdbb", 30, squash=0.75)
        r, low, high, cut = 4.3, z + 3.1, z + 6.4, 0.55
        n = 26
        turns = [-math.pi / 2 + 0.9 + cut + (TAU - 2 * cut) * k / n for k in range(n + 1)]
        ring = [(x + r * math.cos(a), y + r * 0.75 * math.sin(a)) for a in turns]
        points = [(p, q, h) for h in (low, high) for p, q in ring] + [(x, y, low), (x, y, high)]
        m = n + 1
        walls = [(k, k + 1, m + k + 1, m + k) for k in range(n)]
        walls += [(2 * m, 0, m, 2 * m + 1), (n, 2 * m, 2 * m + 1, m + n)]
        scene.thing(2, 2)
        scene.add(points, walls, sides)
        scene.add(points, [(m + k, m + k + 1, 2 * m + 1) for k in range(n)], top)
        for k in range(0, n, 3):
            p, q = ring[k]
            scene.ball(
                (x + (p - x) * 0.82, y + (q - y) * 0.82, high + 0.3), (0.6, 0.5, 0.55), "b4463a", around=8, down=6
            )

    def tray(self, x, y, z):
        scene = self.scene
        scene.thing(2, 2)
        scene.box((x - 7.6, y - 2.9, z), (x + 7.6, y + 2.9, z + 0.5), TIN, 0.2)
        for j in range(2):
            for k in range(5):
                at = (x - 5.8 + 2.9 * k, y - 1.3 + 2.6 * j, z + 1.3)
                scene.thing(2, 1)
                scene.ball(at, (1.35, 1.2, 1.1), ("c08a4c", "a9723a")[(j + k) % 2], flat=0.2, around=14, down=8)
                scene.ball((at[0], at[1], at[2] + 0.7), (0.8, 0.7, 0.5), "ead9b8", around=10, down=6)

    def shelf(self, x0, x1, y, z, row):
        if row % 2 == 0:
            colors = ("e4dac6", "c9b89a", "8fa3a0")
            self.row(x0, x1, 4.6, lambda x, n: self.mug(x, y, z, colors[(n // 2) % 3]))
        else:
            self.row(x0, x1, 4.4, lambda x, n: self.jar(x, y, z, 1.8, 6.2, "6b4226", "c8a06a"))

    def mug(self, x, y, z, color):
        scene = self.scene
        scene.thing(2, 1)
        scene.turned((x, y, z), [(1.3, 0), (1.5, 0.3), (1.5, 3.4), (1.25, 3.4), (1.2, 0.6)], color, 16)
        ear = [(x + 1.4 + 0.9 * math.sin(math.pi * k / 5), y, z + 0.8 + 1.9 * k / 5) for k in range(6)]
        scene.tube(ear, 0.22, color, 5)

    def floor(self, x, y, z):
        """Nothing: the tables stand there."""

    def counter(self, x0, x1, y, z):
        """A stack of saucers; the machine takes the rest."""
        for k in range(5):
            self.scene.thing(1, 1)
            self.scene.turned(((x0 + x1) / 2 - 1.5, y - 0.6, z + 0.4 * k), [(1.4, 0), (2.0, 0.3)], "e4dac6", 16)

    def in_place_of_scales(self, x, y, z):
        """The machine: a lying boiler of brass on a steel body, two handles, a pipe for steam, cups on its back."""
        scene = self.scene
        x += 1.0
        scene.thing(3, 2)
        scene.box((x - 6.0, y - 2.6, z), (x + 6.0, y + 3.0, z + 1.2), IRON, 0.3)
        scene.box((x - 5.6, y + 0.2, z + 1.2), (x + 5.6, y + 2.8, z + 9.0), TIN, 0.5)
        scene.thing(3, 2)
        scene.tube([(x - 5.8, y - 0.2, z + 7.6), (x + 5.8, y - 0.2, z + 7.6)], 2.2, BRASS, 18)
        for end in (-5.8, 5.8):
            scene.ball((x + end, y - 0.2, z + 7.6), (0.7, 2.2, 2.2), BRASS_DARK, around=16, down=10)
        for at in (-2.6, 2.6):
            scene.thing(2, 1)
            scene.turned((x + at, y - 1.8, z + 4.2), [(1.0, 0), (1.0, 1.2)], IRON_LIGHT, 12)
            scene.tube([(x + at, y - 2.2, z + 4.7), (x + at + 0.6, y - 5.0, z + 4.3)], 0.42, WOOD_DARK, 7)
            self.cup(x + at, y - 1.9, z + 1.2)
        scene.thing(2, 1)
        scene.tube(
            [(x + 5.6, y - 1.4, z + 7.0), (x + 6.6, y - 2.8, z + 5.0), (x + 6.4, y - 3.2, z + 2.2)], 0.28, TIN, 6
        )
        for k in range(4):
            self.mug(x - 4.2 + 2.8 * k, y + 1.4, z + 9.6, "e4dac6")

    def bean(self, at, turn, r=1.5):
        scene, (x, y, z) = self.scene, at
        scene.thing(2, 1)
        ring = [(x + p, y, z + q) for p, q in _turned_egg(r, turn)]
        back = [(p, y - 0.1, q) for p, _y, q in ring]
        n = len(ring)
        front = [(x + (p - x) * 0.62, y - 1.0, z + (q - z) * 0.62) for p, _y, q in ring]
        faces = [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)] + [tuple(range(n, 2 * n))]
        scene.add([*back, *front], faces, "8a5a34")
        c, s = math.cos(turn), math.sin(turn)
        scene.tube(
            [
                (x - r * 0.9 * c, y - 1.0, z - r * 0.9 * s),
                (x + 0.2 * s, y - 1.1, z - 0.2 * c),
                (x + r * 0.9 * c, y - 1.0, z + r * 0.9 * s),
            ],
            0.2,
            "4f3020",
            5,
        )

    def carving(self, x0, x1, y, z0, z1):
        """Three coffee beans on either side."""
        middle, z = (x0 + x1) / 2, (z0 + z1) / 2
        for side in (-1, 1):
            for k, turn in enumerate((0.5, -0.7, 0.4)):
                self.bean((middle + side * (9.0 + 3.8 * k), y, z + (0.6 if k % 2 else -0.4)), turn * side, 1.8)

    def frieze(self, x0, x1, y, z0, z1):
        """Cups in a row, each with its steam, and beans between them."""
        z, n = (z0 + z1) / 2, 7
        for k in range(n):
            x = x0 + (x1 - x0) * (k + 0.5) / n
            if k % 2:
                self.bean((x - 2.0, y, z + 0.4), 0.6)
                self.bean((x + 1.8, y, z - 0.5), -0.5)
                continue
            self.scene.thing(2, 1)
            shape = [(-1.7, -2.4), (1.7, -2.4), (2.5, 1.0), (-2.5, 1.0)]
            slab(self.scene, (x, y, z - 0.2), shape, 0.9, "efdcb2", cut=0.4)
            slab(self.scene, (x, y, z - 2.9), [(-3.4, -0.4), (3.4, -0.4), (3.0, 0.4), (-3.0, 0.4)], 0.9, "efdcb2")
            ear = [(x + 2.2 + 1.3 * math.sin(math.pi * m / 6), y - 0.4, z - 1.8 + 2.2 * m / 6) for m in range(7)]
            self.scene.tube(ear, 0.32, "efdcb2", 6)
            for side in (-0.9, 0.9):
                steam = [(x + side + 0.5 * math.sin(m * 1.5), y - 0.3, z + 1.4 + 0.5 * m) for m in range(5)]
                self.scene.tube(steam, 0.22, "efdcb2", 5)

    def sign(self, x, y, z):
        """A cup on its saucer."""
        scene = self.scene
        scene.thing(5, 2)
        shape = [(1.6, -2.4), (3.2, -1.2), (3.9, 1.0), (4.0, 2.4), (3.5, 2.4), (3.0, 0)]
        scene.turned((x - 0.6, y, z), shape, "efe2c4", 26, squash=0.75)
        scene.turned((x - 0.6, y, z + 1.6), [(3.5, 0), (3.5, 0.2)], "5c3a22", 26, squash=0.75)
        ear = [(x + 3.0 + 1.9 * math.sin(math.pi * k / 8), y, z - 0.9 + 2.6 * k / 8) for k in range(9)]
        scene.tube(ear, 0.55, "efe2c4", 8)
        scene.thing(4, 2)
        saucer = [(2.2, -3.2), (5.4, -2.7), (5.6, -2.3), (2.4, -2.5)]
        scene.turned((x - 0.6, y, z), saucer, "efe2c4", 30, squash=0.7)


def _turned_egg(r, turn, sides=16):
    c, s = math.cos(turn), math.sin(turn)
    egg = [(r * math.cos(TAU * k / sides), r * 0.68 * math.sin(TAU * k / sides)) for k in range(sides)]
    return [(a * c - b * s, a * s + b * c) for a, b in egg]


# ---------------------------------------------------------------------------------- medicine ---


CROSS_GREEN = "4f9a63"


def cross(r, arm=0.36):
    a = r * arm
    return [(-a, -r), (a, -r), (a, -a), (r, -a), (r, a), (a, a), (a, r), (-a, r), (-a, a), (-r, a), (-r, -a), (-a, -a)]


class Medicine(Wares):
    """A pharmacy: tall globes of colored water, a lit cross, white jars and brown bottles."""

    def globe(self, x, y, z, color, size=1.0):
        """A show globe: a foot, a round body of colored water, a neck with a smaller globe, a pointed stopper."""
        scene, k = self.scene, size
        scene.thing(3, 2)
        scene.turned(
            (x, y, z), [(2.6 * k, 0), (2.4 * k, 0.6 * k), (0.8 * k, 1.4 * k), (0.9 * k, 2.2 * k)], "c9d0cc", 24
        )
        water = [(0.9, 2.0), (2.8, 3.2), (3.7, 5.4), (3.3, 7.8), (1.6, 9.6)]
        scene.thing(3, 2)
        scene.turned((x, y, z), [(r * k, h * k) for r, h in water], color, 28)
        scene.turned((x, y, z), [(r * k, h * k) for r, h in ((1.6, 9.5), (0.9, 10.8), (0.9, 12.2))], "c9d0cc", 20)
        scene.turned((x, y, z), [(r * k, h * k) for r, h in ((1.3, 12.1), (1.5, 13.0), (0.7, 14.4), (0.1, 16.0))],
                     "d9dfdb", 18)  # fmt: skip
        # Where the light goes through, the water is brighter: a lens low on the side toward the eye.
        spot = (x - 1.0 * k, y - 2.9 * k, z + 5.0 * k)
        scene.thing(0, 0)
        scene.ball(spot, (1.7 * k, 0.9 * k, 1.8 * k), blend(color, "ffffff", 0.35), around=14, down=9)

    def window(self, x0, x1, steps):
        (front, low), (behind, high) = steps
        for x, color in ((x0 + 6.5, "b8433c"), (x0 + 21.0, "3f8f72"), (x1 - 21.0, "c99a38"), (x1 - 6.5, "41739c")):
            self.globe(x, behind + 0.6, high, color, 1.12)
        for x in (x0 + 13.8, x1 - 13.8):
            for k, dx in enumerate((-1.9, 1.9)):
                self.jar(x + dx, behind - 1.6 + 0.8 * k, high, 1.7, 6.2, "e6e3d8", "d9d5c8", "4d8f86")
        self.lit_cross((x0 + x1) / 2, behind - 0.4, high)
        self.mortar(x0 + 33.0, front + 0.2, low)
        x, colors = x0 + 4.0, ("4d8f86", "d98f8a", "dcc98a", "7fa3bf")
        for k in range(13):
            if x0 + 28.5 < x < x0 + 38.5:
                x = x0 + 40.0
            kind = k % 4
            if kind == 0:
                self.bottle(x, front + 0.4, low, 1.5, 6.6)
            elif kind == 1:
                self.package(x, front, low, 4.2, 2.6, 4.6, "ece8dc", colors[(k // 4) % 4])
            elif kind == 2:
                self.bottle(x, front + 0.6, low, 1.4, 5.8, "8fb3bd", CARD, "e6e3d8")
            else:
                self.jar(x, front, low, 1.8, 3.6, "e6e3d8", colors[(k // 3) % 4], None)
            x += 5.1
        for x in (x0 + 12, x1 - 12):
            self.ticket(x, front - 2.6, low)

    def lit_cross(self, x, y, z):
        """The cross of milk glass with its lamp in it, in a frame of steel, on a foot."""
        scene, at = self.scene, (x, y, z + 9.6)
        scene.thing(3, 2)
        scene.turned((x, y + 0.6, z), [(2.4, 0), (2.2, 0.5), (0.6, 1.0), (0.6, 4.0)], IRON, 18)
        slab(scene, at, cross(6.4), 1.4, "dfe5dd", cut=0.2)
        scene.thing(2, 1)
        slab(scene, (x, y - 1.4, z + 9.6), cross(5.5, 0.33), 0.5, "69c47f", kind="glow")
        scene.lamp((x, y - 4.2, z + 9.6), 1.6, 2.0)

    def mortar(self, x, y, z):
        scene = self.scene
        scene.thing(3, 2)
        shape = [(1.9, 0), (1.7, 0.6), (1.2, 1.2), (2.6, 2.6), (3.1, 5.0), (3.2, 5.4), (2.6, 5.4), (1.8, 3.4)]
        scene.turned((x, y, z), shape, "7f8a88", 26)
        scene.tube([(x - 0.4, y, z + 3.4), (x + 3.4, y - 0.6, z + 8.6)], [0.95, 0.5], "a9b0ab", 10)
        scene.ball((x + 3.5, y - 0.6, z + 8.8), (0.85, 0.85, 0.85), "a9b0ab", around=12, down=8)

    def shelf(self, x0, x1, y, z, row):
        if row % 2 == 0:
            labels = ("4d8f86", "b5645c", "7c8fae")
            self.row(x0, x1, 4.4, lambda x, n: self.jar(x, y, z, 1.9, 6.6, "e9e6dc", "cfcabc", labels[(n // 2) % 3]))
        else:
            glass = (GLASS_BROWN, GLASS_BROWN, "4f7c86")
            self.row(x0, x1, 3.5, lambda x, n: self.bottle(x, y, z, 1.4, 7.2, glass[(n // 4) % 3]))

    def floor(self, x, y, z):
        """A scale to stand on: a plate, a post and a round dial."""
        scene = self.scene
        scene.thing(3, 2)
        scene.box((x - 4.0, y - 5.0, z), (x + 4.0, y + 4.0, z + 2.2), IRON, 0.4)
        scene.box((x - 3.2, y - 4.4, z + 2.2), (x + 3.2, y + 1.2, z + 2.6), IRON_LIGHT, 0.1)
        scene.thing(3, 2)
        scene.box((x - 1.2, y + 1.6, z + 2.0), (x + 1.2, y + 3.6, z + 23.0), "e2ded2", 0.4)
        scene.thing(3, 2)
        scene.turned_out((x, y + 3.6, z + 26.0), [(4.2, 0), (4.2, 2.4), (3.6, 2.8)], "4d8f86", 28)
        scene.turned_out((x, y + 0.9, z + 26.0), [(3.4, 0), (3.4, 0.2)], CARD, 28)
        scene.tube([(x, y + 0.6, z + 26.0), (x + 1.8, y + 0.6, z + 28.0)], 0.28, "9c4a3e", 5)

    def counter(self, x0, x1, y, z):
        for k in range(3):
            x = x0 + 1.2 + 3.1 * k
            self.bottle(x, y - 0.4 + 0.5 * (k % 2), z, 1.1, 5.4, (GLASS_BROWN, "4f7c86", GLASS_BROWN)[k])

    def carving(self, x0, x1, y, z0, z1):
        """A sprig of laurel on either side."""
        middle, z = (x0 + x1) / 2, (z0 + z1) / 2
        for side in (-1, 1):
            self.scene.thing(2, 1)
            stem = [(middle + side * 7.4, y - 0.3, z - 1.0), (middle + side * 18.0, y - 0.3, z + 0.8)]
            self.scene.tube(stem, 0.26, BRASS, 6)
            for k in range(5):
                x = middle + side * (8.8 + 1.9 * k)
                for turn in (0.75, -0.55):
                    leaf = [(0, 0), (1.0, 0.65), (2.6, 0), (1.0, -0.65)]
                    slab(self.scene, (x, y - 0.1, z - 0.8 + 0.33 * k), leaf, 0.6, BRASS,
                         turn if side > 0 else math.pi - turn)  # fmt: skip

    def frieze(self, x0, x1, y, z0, z1):
        """Three crosses between mortars in relief."""
        z, n = (z0 + z1) / 2, 7
        for k in range(n):
            x = x0 + (x1 - x0) * (k + 0.5) / n
            self.scene.thing(2, 1)
            if k % 2:
                slab(self.scene, (x, y, z), cross(2.9), 1.0, "eef0e8", cut=0.3)
                continue
            bowl = [(-1.3, -2.6), (1.3, -2.6), (0.9, -1.6), (2.4, 0.6), (-2.4, 0.6), (-0.9, -1.6)]
            slab(self.scene, (x, y, z), bowl, 0.9, BRASS, cut=0.2)
            self.scene.tube([(x, y - 0.5, z + 0.4), (x + 2.2, y - 0.5, z + 2.8)], 0.4, BRASS, 6)

    def sign(self, x, y, z):
        """A green cross with a pale rim."""
        scene = self.scene
        scene.thing(5, 2)
        slab(scene, (x, y + 0.9, z), cross(4.9, 0.4), 1.8, "e7ebe2", cut=0.3)
        scene.thing(2, 1)
        slab(scene, (x, y - 0.9, z), cross(4.0, 0.36), 0.6, CROSS_GREEN, cut=0.2)


# ---------------------------------------------------------------------------------- signs ---


SIGN_YELLOW, SIGN_BLUE, SIGN_RED, SIGN_WHITE = "ddb23e", "4a7fa6", "b4463a", "e9e2d0"


def arrow(long, high):
    """An arrow that points east, its middle at (0, 0)."""
    a, b, h = long / 2, long * 0.06, high / 2
    return [(-a, -h * 0.42), (b, -h * 0.42), (b, -h), (a, 0), (b, h), (b, h * 0.42), (-a, h * 0.42)]


class Signs(Wares):
    """A sign maker's: an arrow, a blue disc with its bar, a warning triangle, a sheet of lines, pots of paint."""

    weighs = False

    def window(self, x0, x1, steps):
        (front, low), (behind, high) = steps
        scene = self.scene
        self.sheet_of_lines(x0 + 11.5, behind, high + 0.4)
        # The arrow on two pegs of its stand, the disc and the triangle on their feet.
        at = (x0 + 37.0, behind, high + 8.4)
        scene.thing(3, 2)
        slab(scene, at, arrow(22.0, 14.0), 1.2, "4b3a2a", lean=0.12, cut=0.15)
        scene.thing(0, 0)
        slab(scene, (at[0] - 0.2, at[1] - 1.25, at[2]), arrow(19.6, 11.2), 0.25, SIGN_YELLOW, lean=0.12)
        for x in (x0 + 31.0, x0 + 41.0):
            scene.thing(2, 1)
            scene.box((x - 0.6, behind + 0.4, high), (x + 0.6, behind + 1.6, high + 6.0), WOOD, 0.15)
        self.round_sign(x0 + 57.0, behind - 0.4, high + 7.0)
        self.triangle(x1 - 6.4, behind + 0.4, high + 5.2)
        colors = ("b4463a", "ddb23e", "4a7fa6", "6d8f55", "e9e2d0", "c27a38")
        for k in range(6):
            self.pot(x0 + 4.6 + 5.0 * k, front + (0.5 if k % 2 else -0.3), low, colors[k], k % 2 == 0)
        self.brushes(x0 + 36.4, front, low)
        self.rolls(x0 + 47.5, front, low)
        self.small_plates(x0 + 59.0, front - 0.6, low)

    def sheet_of_lines(self, x, y, z):
        """A painted sheet in its frame: a bar for its head and lines for its words, which say nothing."""
        scene, wide, high = self.scene, 9.6, 14.6
        scene.thing(3, 2)
        outline = [(-wide, 0), (wide, 0), (wide, high), (-wide, high)]
        slab(scene, (x, y, z), outline, 1.0, WOOD_DARK, lean=0.16, cut=0.2)
        inner = [(-wide + 1.1, 1.1), (wide - 1.1, 1.1), (wide - 1.1, high - 1.1), (-wide + 1.1, high - 1.1)]
        slab(scene, (x, y - 1.0, z), inner, 0.15, SIGN_WHITE, lean=0.16)
        scene.thing(0, 0)
        for k, (a, b, h, color) in enumerate((
            (-7.2, 7.2, 11.4, SIGN_RED), (-7.2, 4.0, 8.6, "57493f"), (-7.2, 6.4, 6.4, SIGN_RED),
            (-7.2, 2.4, 4.2, "57493f"), (-7.2, 5.2, 2.3, SIGN_RED),
        )):  # fmt: skip
            tall = 1.5 if k == 0 else 1.0
            slab(scene, (x, y - 1.2, z), [(a, h), (b, h), (b, h + tall), (a, h + tall)], 0.12, color, lean=0.16)

    def round_sign(self, x, y, z):
        scene = self.scene
        scene.thing(3, 2)
        scene.tube([(x, y + 0.8, z - 7.0), (x, y + 0.8, z)], 0.6, IRON, 8)
        slab(scene, (x, y, z), disc(5.6), 0.8, SIGN_WHITE, lean=0.1, cut=0.2)
        scene.thing(0, 0)
        slab(scene, (x, y - 0.85, z), disc(4.8), 0.2, SIGN_BLUE, lean=0.1)
        slab(scene, (x, y - 1.1, z), [(-3.2, -0.9), (3.2, -0.9), (3.2, 0.9), (-3.2, 0.9)], 0.15, SIGN_WHITE, lean=0.1)

    def triangle(self, x, y, z):
        scene = self.scene

        def three(r):
            return [(-r * 0.87, -r * 0.5), (r * 0.87, -r * 0.5), (0, r)]

        scene.thing(3, 2)
        scene.tube([(x, y + 0.6, z - 5.2), (x, y + 0.6, z)], 0.5, IRON, 8)
        slab(scene, (x, y, z), three(6.2), 0.8, SIGN_RED, lean=0.1, cut=0.2)
        scene.thing(0, 0)
        slab(scene, (x, y - 0.85, z), three(3.5), 0.2, SIGN_WHITE, lean=0.1)

    def pot(self, x, y, z, color, brush):
        """A tin of paint, open, with the color run over its rim, and a brush in it."""
        scene = self.scene
        scene.thing(2, 1)
        scene.turned((x, y, z), [(1.9, 0), (1.9, 4.0), (1.7, 4.0), (1.65, 3.5)], TIN, 20)
        scene.turned((x, y, z + 3.4), [(1.66, 0), (1.66, 0.12)], color, 20)
        scene.turned((x, y, z + 1.0), [(1.96, 0), (1.96, 1.9)], color, 20)
        scene.thing(0, 0)
        for a, long in ((-1.9, 1.5), (-1.3, 0.9)):
            spot = (x + 1.95 * math.cos(a), y + 1.95 * math.sin(a), z + 4.0)
            scene.tube([spot, (spot[0], spot[1] - 0.05, z + 4.0 - long)], [0.4, 0.28], color, 6)
        if brush:
            scene.thing(1, 1)
            scene.tube([(x + 0.4, y, z + 3.6), (x + 2.0, y - 0.4, z + 8.2)], [0.5, 0.3], WOOD_LIGHT, 7)

    def brushes(self, x, y, z):
        scene = self.scene
        scene.thing(2, 1)
        scene.turned((x, y, z), [(1.8, 0), (2.0, 3.8), (1.7, 3.8), (1.5, 0.6)], "5f7f86", 18)
        for k in range(6):
            a, color = TAU * k / 6, (WOOD, WOOD_LIGHT, "b4463a")[k % 3]
            foot, top = (x, y, z + 1.0), (x + 2.4 * math.cos(a), y + 1.6 * math.sin(a), z + 8.0 + k % 3)
            scene.thing(1, 1)
            scene.tube([foot, top], 0.26, color, 6)
            tip = tuple(q + (q - p) * 0.22 for p, q in zip(foot, top, strict=True))
            scene.tube([top, tip], [0.5, 0.2], "4b3a2a", 7)

    def rolls(self, x, y, z):
        """Rolled sheets in a heap."""
        for dx, h, color in ((-1.9, 1.1, "d9cfb6"), (1.9, 1.1, "c7bda4"), (0.0, 3.0, "e2d8c0")):
            self.scene.thing(2, 1)
            self.scene.tube([(x + dx - 3.0, y + 1.2, z + h), (x + dx + 3.4, y - 0.8, z + h)], 1.1, color, 14)
            self.scene.ball((x + dx + 3.5, y - 0.85, z + h), (0.2, 0.6, 0.6), "57493f", around=10, down=6)

    def small_plates(self, x, y, z):
        """Plates of enamel for doors, with a picture on each and no number."""
        for k, (color, mark) in enumerate(((SIGN_BLUE, SIGN_WHITE), ("5b7848", SIGN_WHITE), (SIGN_WHITE, SIGN_BLUE))):
            at = (x - 5.0 + 5.2 * k, y, z + 2.4)
            self.scene.thing(2, 1)
            slab(self.scene, at, [(-2.2, -2.2), (2.2, -2.2), (2.2, 2.2), (-2.2, 2.2)], 0.5, color, lean=0.3, cut=0.15)
            shape = (
                arrow(3.2, 2.4)
                if k == 0
                else disc(1.1, 14)
                if k == 1
                else [(-1.4, -0.4), (1.4, -0.4), (1.4, 0.4), (-1.4, 0.4)]
            )
            self.scene.thing(0, 0)
            slab(self.scene, (at[0], at[1] - 0.55, at[2]), shape, 0.1, mark, lean=0.3)

    def shelf(self, x0, x1, y, z, row):
        colors = ("b4463a", "ddb23e", "4a7fa6", "6d8f55", "c27a38", "76507a", "e9e2d0", "57493f")
        if row % 2 == 0:
            self.row(x0, x1, 4.8, lambda x, n: self.tin_can(x, y, z, 2.1, 5.2, colors[(n + 3 * row) % 8]))
            return

        def rolled(x, n):
            self.scene.thing(2, 1)
            self.scene.tube([(x, y + 2.0, z + 1.3), (x, y - 2.6, z + 1.3)], 1.3, colors[(n + 2) % 8], 14)
            self.scene.ball((x, y - 2.7, z + 1.3), (0.6, 0.15, 0.6), "3b2d32", around=10, down=6)

        self.row(x0, x1, 3.2, rolled)

    def floor(self, x, y, z):
        """Boards that lean on the shelves, cut and not yet painted, and one that is."""
        for k, (color, high) in enumerate(((WOOD_LIGHT, 26.0), (SIGN_WHITE, 21.0), (SIGN_RED, 15.0))):
            self.scene.thing(3, 2)
            at = (x - 2.5 + 2.2 * k, y + 5.0 - 2.4 * k, z)
            slab(self.scene, at, [(-4.5, 0), (4.5, 0), (4.5, high), (-4.5, high)], 0.8, color, lean=0.14, cut=0.15)

    def counter(self, x0, x1, y, z):
        """A plate half painted, lying flat, with a pot beside it."""
        x = (x0 + x1) / 2
        self.scene.thing(2, 1)
        self.scene.box((x - 3.6, y - 2.6, z), (x + 3.6, y + 2.4, z + 0.5), SIGN_WHITE, 0.15)
        self.scene.box((x - 3.0, y - 2.0, z + 0.5), (x + 0.6, y + 1.8, z + 0.6), SIGN_BLUE)

    def in_place_of_scales(self, x, y, z):
        self.brushes(x - 2.6, y, z)
        self.pot(x + 2.4, y - 0.6, z, SIGN_YELLOW, False)

    def brush_relief(self, x, y, z, side, long=8.0):
        scene = self.scene
        scene.thing(2, 1)
        scene.tube([(x, y - 0.4, z), (x + side * long * 0.62, y - 0.4, z + 0.5)], [0.3, 0.5], WOOD_LIGHT, 7)
        scene.box((x + side * long * 0.6, y - 1.0, z - 0.9), (x + side * long * 0.76, y, z + 1.9), TIN, 0.1)
        tip = [(0, -1.3), (long * 0.26, -0.7), (long * 0.3, 0.5), (0, 1.3)]
        slab(scene, (x + side * long * 0.76, y, z + 0.5), [(side * a, b) for a, b in tip][::side], 0.9, "3b2d32")

    def carving(self, x0, x1, y, z0, z1):
        """A brush on either side, its bristles away from the middle."""
        middle, z = (x0 + x1) / 2, (z0 + z1) / 2
        for side in (-1, 1):
            self.brush_relief(middle + side * 8.2, y, z - 0.6, side, 10.0)

    def frieze(self, x0, x1, y, z0, z1):
        """Shapes that signs are cut in: arrow, disc, square, triangle."""
        z, n = (z0 + z1) / 2, 7
        shapes = (arrow(8.4, 5.2), disc(2.6), [(-2.3, -2.3), (2.3, -2.3), (2.3, 2.3), (-2.3, 2.3)],
                  [(-2.9, -2.3), (2.9, -2.3), (0, 2.8)], disc(2.6), arrow(8.4, 5.2))  # fmt: skip
        colors = ("3b2d32", SIGN_BLUE, SIGN_WHITE, SIGN_RED, SIGN_BLUE, "3b2d32")
        for k, (shape, color) in enumerate(zip(shapes, colors, strict=True)):
            x = x0 + (x1 - x0) * (k + 1) / n
            self.scene.thing(2, 1)
            slab(self.scene, (x, y, z), shape, 0.9, color, cut=0.2)

    def sign(self, x, y, z):
        """An arrow of yellow enamel with a dark rim."""
        scene = self.scene
        scene.thing(5, 2)
        slab(scene, (x, y + 0.8, z), arrow(13.6, 8.4), 1.4, "3b2d32", cut=0.2)
        scene.thing(0, 0)
        slab(scene, (x - 0.2, y - 0.6, z), arrow(11.2, 5.8), 0.4, SIGN_YELLOW, cut=0.1)


# ---------------------------------------------------------------------------------- the kinds ---


BREAD = replace(BREAD_SHOP, goods=Loaves)
GROCER = Look("4d6a4b", "3a5139", "4d7a50", Fruit, RoomLook("c9c19c", "6f7a52", ("9a8a68", "b9aa86")), "e0d4b4")
CAFE = Look(
    "5f4234", "45302a", "94392f", Coffee,
    RoomLook("c79a62", "6b4a34", ("8a6238", "a57a4a"), ("8f6a45", "6f4e33", "4f3726")), "8e3b35",
)  # fmt: skip
PHARMACY = Look(
    "c9c4b6", "aaa598", "3f7f7a", Medicine,
    RoomLook("c8d2cb", "9fb3aa", ("b9c4bd", "8fa69d"), ("d9d5c8", "c2bdae", "9d998c")), "3f7f7a", "e6e2d6",
)  # fmt: skip
SIGN_SHOP = Look(
    "7d3a30", "5c2a24", "d3a13a", Signs, RoomLook("a8a39b", "5d5a60", ("6c6a70", "87848a")), "d9a93c", "43383c"
)

KINDS = {"bread": BREAD, "grocer": GROCER, "cafe": CAFE, "pharmacy": PHARMACY, "signs": SIGN_SHOP}
NAMES = {"bread": "Bread", "grocer": "Fruit", "cafe": "Café", "pharmacy": "Pharmacy", "signs": "Sign maker"}
