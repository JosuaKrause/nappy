"""The houses' fronts: doors, windows, fire escapes, the portico, her own door with its two front yards, and the stone
that runs along a wall."""

import itertools
import math
import random

from drawing import C, S, blend, up
from fronts import (
    BAY,
    BRASS,
    BRASS_DARK,
    CARD,
    FLOOR,
    GREEN_DOOR,
    IRON,
    IRON_LIGHT,
    SASH,
    STEP,
    STONE,
    STONE_DARK,
    TAU,
    WOOD_DARK,
    DoorLook,
    HouseDoor,
    SashWindow,
    boards,
    hanging_lamp,
    joint,
    room,
)
from kit import disc, plank, recolored, slab, swung
from mathutils import Vector
from shut import CHAR, CHAR_DARK, CHAR_LIGHT, RAW, flames_left, shards

# ---------------------------------------------------------------------------------- doors ---

DOORS = {
    "green": GREEN_DOOR,
    "black": DoorLook("45424b", "35323a", "8c4a40"),
    "blue": DoorLook("46586b", "394859", "7d6a3f"),
}
HERS = DoorLook("74402f", "5c3226", "6d5a3c")  # the brown red of her door today, and of no other
BARS = "8f8b90"  # the iron of a ground floor's bars, gray paint on it
CAGE_FRONT, CAGE_TOP = "a5a1a5", "7c787d"  # the same, of the box of bars round a machine
# The sun of a window with bars: as much before the wall as `drawing.LIGHT`, and to the east, so that a round bar has a
# side in the sun and one in the shade and throws its shade to the west, as all on the sidewalk does.
SIDE_SUN = Vector((0.6, -0.45, 0.66)).normalized()
PAPER, PRINT, STAMP = "e9e2cf", "3a3640", "b23a35"  # the notices of the posters


def notice(scene, x, y, z, wide, high, turn=0.0):
    """A printed notice: a bar for its head, gray lines, a red stamp with a solid middle. `at` is its middle."""
    w, h = wide / 2, high / 2
    scene.thing(2, 1)
    slab(scene, (x, y, z), [(-w, -h), (w, -h), (w, h), (-w, h)], 0.18, PAPER, turn)
    scene.thing(0, 0)

    def mark(a, b, c, d, color):
        slab(
            scene, (x, y - 0.2, z), [(a * w, c * h), (b * w, c * h), (b * w, d * h), (a * w, d * h)], 0.06, color, turn
        )

    mark(-0.78, 0.78, 0.52, 0.8, PRINT)
    for row, long in ((0.28, 0.5), (0.06, 0.7), (-0.16, 0.1), (-0.38, 0.0), (-0.6, 0.1)):
        mark(-0.78, long, row - 0.06, row + 0.06, "8a857a")
    scene.thing(0, 0)
    r, at = min(w, h) * 0.36, (x + 0.46 * w, y - 0.22, z - 0.42 * h)
    for size, color in ((r, STAMP), (r * 0.68, PAPER), (r * 0.36, STAMP)):
        slab(scene, at, disc(size, 18), 0.05 + 0.02 * (r - size), color)


class HomeDoor(HouseDoor):
    """Her own door. `opened` has both its leaves swung in, and after the raid it is `sealed`: a notice on one leaf and
    two strips of paper from the other over its frame, cut where the door has been opened since."""

    def __init__(self, scene, middle, opened=False, sealed=False):
        self.opened, self.sealed = opened, sealed
        super().__init__(scene, middle, HERS)

    def leaf(self, x0, x1, z0, z1, y, side):
        scene, since = self.scene, len(self.scene.lines)
        super().leaf(x0, x1, z0, z1, y, side)
        if self.sealed:
            front = y - 1.5
            if side < 0:
                notice(scene, (x0 + x1) / 2 + 0.2, front, z0 + 41.0, 11.0, 15.0, -0.03)
            else:
                for z in (z0 + 33.0, z0 + 52.0):
                    self.strip(x1 - 5.2, x1 + 0.1, front, z - 0.7)
        if self.opened:
            swung(scene, since, (scene.dx + side * 14.9, y), side * -1.36)

    def strip(self, a, b, y, z):
        """One half of a strip of paper, with the half of its stamp that is on it."""
        scene = self.scene
        scene.thing(2, 1)
        scene.box((a, y - 0.12, z - 1.5), (b, y + 0.1, z + 1.5), PAPER)
        scene.thing(0, 0)
        scene.box((a + 1.4, y - 0.18, z - 0.9), (a + 3.4, y - 0.1, z + 0.9), STAMP)

    def leaves(self):
        super().leaves()
        scene, light = self.scene, blend(self.look.paint, "ffffff", 0.12)
        if self.opened:  # the strip that covers where the leaves meet goes with one of them
            at = {round(scene.dx + 0.5 * math.cos(TAU * k / 10), 2) for k in range(10)}
            for key in [k for k in scene.parts if k[1] == light]:
                points, _faces = scene.parts[key]
                if points and all(round(p[0], 2) in at or abs(p[0] - scene.dx) <= 0.51 for p in points):
                    del scene.parts[key]
        if self.sealed:
            y = self.DEEP - 1.6
            for z in (self.LEVEL + 33.3, self.LEVEL + 52.3):  # the halves on the frame
                self.strip(15.0, 20.4, y - 1.9, z)
                scene.box((15.0, y - 1.9, z - 1.5), (15.2, y, z + 1.5), PAPER)


class SteelDoor:
    """The door of a workshop or a store: a leaf of steel sheet in a steel frame, hinges as long as a hand, a pane with
    wire in it, a bar to push, a lamp in a cage over it, a sill painted yellow and black."""

    OPEN, DEEP, LEVEL = up(54), 5.0, 2.0
    STEEL, STEEL_DARK, STEEL_LIGHT = "63727a", "4d5a62", "7b8a91"

    def __init__(self, scene, middle):
        self.scene = scene
        scene.dx = middle
        self.store()
        self.frame()
        self.leaf()
        self.over()
        scene.dx = 0.0

    @classmethod
    def hole(cls, middle):
        return (middle - 16.0, middle + 16.0, 0.0, cls.OPEN)

    def store(self):
        """What one sees through the small pane: racks with crates under a lamp."""
        scene, level = self.scene, self.LEVEL
        room(scene, -20, 24, 7.0, 50.0, level, FLOOR - 4, "8d8f8a", "6f7470", 20.0, boards(-20, 24, 7, 50, level))
        for k in range(3):
            z = level + 14.0 * k
            scene.thing(3, 2)
            scene.box((-18, 40, z + 12.6), (22, 49, z + 14), IRON_LIGHT, 0.1)
            for n in range(4):
                scene.thing(2, 1)
                scene.box(
                    (-16 + 9.4 * n, 41, z), (-8.4 + 9.4 * n, 48, z + 6.5 + (n * 5 + k * 3) % 4), RAW[(n + k) % 3], 0.2
                )
        hanging_lamp(scene, (2.0, 22.0, 46.0), FLOOR - 4, 9.0, 3.0)

    def frame(self):
        scene, y, level = self.scene, self.DEEP, self.LEVEL
        scene.thing(4, 2)
        scene.box((-19.5, -5.4, 0), (19.5, 8, level), "a39c90", 0.4)
        scene.thing(0, 0)  # the stripes on its nose, slanted
        for k in range(10):
            x = -19.0 + 3.9 * k
            for a, color in ((x, "d0a53a"), (x + 1.95, "3b363a")):
                points = [
                    (a, -5.46, 0.15),
                    (a + 1.95, -5.46, 0.15),
                    (a + 2.95, -5.46, level - 0.1),
                    (a + 1.0, -5.46, level - 0.1),
                ]
                scene.add([(min(p, 19.4), q, r) for p, q, r in points], [(0, 1, 2, 3)], color)
        scene.thing(5, 2)
        head = self.OPEN
        scene.frame(-20.0, 20.0, 0, head + 5.0, -2.2, 4.0, (4.0, 4.0, 0, 5.0), self.STEEL_DARK, 0.4)
        scene.thing(2, 1)
        for side in (-1, 1):
            for z in (8.0, 24.0, 40.0, 56.0):
                scene.ball((side * 18.0, -2.3, z), (0.7, 0.5, 0.7), self.STEEL_LIGHT, around=10, down=6)
        scene.thing(3, 1)
        scene.frame(-16.0, 16.0, level, head, y - 1.8, y + 1.8, (1.2, 1.2, 0, 1.2), self.STEEL_DARK, 0.2)

    def leaf(self):
        scene, y, z0, z1 = self.scene, self.DEEP, self.LEVEL + 0.4, up(48)
        front, x0, x1 = y - 1.0, -14.6, 14.6
        a, b, c, d = -4.2, 8.6, z0 + 33.0, z0 + 49.0  # the pane
        scene.thing(4, 2)
        scene.frame(x0, x1, z0, z1, front, y + 1.0, (a - x0, x1 - b, c - z0, z1 - d), self.STEEL, 0.3)
        scene.box((x0 - 0.2, y - 1.4, z1 + 0.4), (x1 + 0.2, y + 1.2, self.OPEN - 1.0), self.STEEL_DARK, 0.2)
        scene.thing(2, 1)
        scene.frame(a - 1.2, b + 1.2, c - 1.2, d + 1.2, front - 0.6, y, 1.4, self.STEEL_LIGHT, 0.2)
        for k in range(1, 6):  # the wire in the glass
            x = a + (b - a) * k / 6
            scene.tube([(x, y + 0.3, c), (x, y + 0.3, d)], 0.13, "565e62", 4)
        for k in range(1, 7):
            z = c + (d - c) * k / 7
            scene.tube([(a, y + 0.3, z), (b, y + 0.3, z)], 0.13, "565e62", 4)
        scene.thing(0, 0)
        scene.glass(a, b, c, d, y - 0.2, lean=0.01)
        # The ribs pressed into the sheet, the bar, the plate to kick, the hinges, the lock.
        for k in range(3):
            x = x0 + 4.0 + 10.6 * k
            scene.thing(2, 1)
            scene.raised(x - 3.2, x + 3.2, z0 + 9.0, z0 + 22.0, front, 0.7, 0.8, blend(self.STEEL, "ffffff", 0.06))
        scene.thing(2, 2)
        scene.box((x0 + 0.8, front - 0.25, z0 + 0.6), (x1 - 0.8, front, z0 + 7.0), self.STEEL_LIGHT, 0.1)
        scene.thing(3, 2)
        rail = [
            (x0 + 3, front, z0 + 27),
            (x0 + 3, front - 2.2, z0 + 27),
            (x1 - 3, front - 2.2, z0 + 27),
            (x1 - 3, front, z0 + 27),
        ]
        scene.tube(rail, 0.7, "b3b7b3", 10)
        scene.thing(2, 2)
        scene.box((x1 - 3.4, front - 0.5, z0 + 29.0), (x1 - 0.8, front, z0 + 34.0), BRASS_DARK, 0.15)
        for z in (z0 + 6.0, z0 + 30.0, z1 - 6.0):
            scene.thing(3, 2)
            scene.box((x0 - 1.0, front - 0.9, z - 1.5), (x0 + 6.5, front, z + 1.5), self.STEEL_DARK, 0.2)
            scene.tube([(x0 - 0.6, front - 0.8, z - 2.4), (x0 - 0.6, front - 0.8, z + 2.4)], 0.75, self.STEEL_LIGHT, 10)

    def over(self):
        """The sheet that keeps the rain off, and the lamp in its cage under it."""
        scene, z = self.scene, self.OPEN + 7.0
        scene.thing(4, 2)
        scene.molding(-23, 23, [(0, z), (-7.6, z - 2.4), (-7.6, z - 1.2), (0, z + 1.6)], self.STEEL)
        for side in (-1, 1):
            scene.tube([(side * 21.5, -0.4, z - 6.0), (side * 21.5, -7.0, z - 2.0)], 0.6, IRON, 8)
        scene.thing(3, 2)
        scene.box((23.6, -1.6, 44.0), (29.0, 0.2, 50.0), self.STEEL_LIGHT, 0.3)  # a bell push, and a lock box under it
        scene.ball((26.3, -1.8, 47.0), (1.2, 0.7, 1.2), STAMP, around=14, down=8)
        scene.box((24.2, -1.3, 34.0), (28.4, 0.2, 40.0), IRON, 0.3)


def burnt_colors(scene, spared=(), share=0.62):
    """What stood through a fire, blackened: `share` is how much of its color went."""

    def sooted(color, kind):
        own = color in spared or max(color[i : i + 2] for i in (0, 2, 4)) < "60"
        return (color if own else blend(color, "241f1f", share), kind)

    recolored(scene, sooted)


class BurntDoor(HouseDoor):
    """A house door after a fire: the hall black behind it, one leaf gone and one charred, three boards across."""

    def __init__(self, scene, middle):
        super().__init__(scene, middle, DoorLook(CHAR, CHAR_DARK, CHAR_LIGHT))
        recolored(scene, lambda _color, _kind: None, kinds=("glass", "glow"))
        del scene.lamps[:]
        burnt_colors(scene)
        scene.dx = middle
        for k, (a, b) in enumerate((((-17, 60.0), (17, 63.0)), ((-17, 34.0), (17, 30.0)), ((-17, 14.0), (17, 17.0)))):
            plank(scene, a, b, 6.2, -2.4, 1.1, RAW[k])
        flames_left(scene, -24.0, 24.0, self.OPEN + up(7.6), 26.0, ((-9, 13, 0.8), (8, 15, 1.0)))
        scene.dx = 0.0

    def hall(self):
        scene = self.scene
        room(
            scene,
            -16.5,
            24.0,
            5.0,
            40.0,
            self.LEVEL,
            FLOOR - 4,
            CHAR,
            CHAR_DARK,
            0,
            boards(-16.5, 24, 5, 40, self.LEVEL),
        )
        for a, b in (((-10, 12, 3), (14, 30, 52)), ((14, 10, 3), (2, 34, 46))):
            scene.thing(3, 2)
            scene.tube([a, b], 1.6, CHAR_LIGHT, 4)

    def leaf(self, x0, x1, z0, z1, y, side):
        if side > 0:
            super().leaf(x0, x1, z0, z1, y, side)
            shards(self.scene, x0 + 2.6, x1 - 2.6, 28.6, z1 - 3.4, y, 4, 5)


class Portico:
    """The way in of a public house: two columns in an opening of their own, a pediment over them, and behind them a
    porch with steps, a coffered ceiling and a pair of wooden doors."""

    HALF, HEAD, DEEP = 38.0, up(58), 22.0

    def __init__(self, scene, middle):
        self.scene = scene
        scene.dx = middle
        self.steps()
        self.porch()
        self.doors()
        for side in (-1, 1):
            self.column(side * 29.5)
        self.entablature()
        scene.dx = 0.0

    @classmethod
    def hole(cls, middle):
        return (middle - cls.HALF, middle + cls.HALF, 0.0, cls.HEAD + 14.0)

    def steps(self):
        scene = self.scene
        for k, (y, high) in enumerate(((-4.6, 2.4), (0.6, 4.8), (5.8, 7.2))):
            scene.thing(4, 2)
            half = self.HALF + (3.0 if k == 0 else 0.0)
            scene.box((-half, y, 0), (half, self.DEEP + 8, high), STEP if k % 2 else blend(STEP, "ffffff", 0.08), 0.4)

    def porch(self):
        scene, h, d = self.scene, self.HALF, self.DEEP
        scene.thing(3, 2)
        for side in (-1, 1):
            scene.box((side * h, 0.0, 0), (side * (h + 2), d + 6, self.HEAD + 14), "a89c86")
            scene.thing(3, 2)
            scene.frame(side * h - 0.3, side * h + 0.3, 16, 66, 4, d - 3, 2.0, STONE, 0.2)
        # The back wall in smooth blocks, cut for the door.
        rows = 7
        for k in range(rows):
            z0, z1 = 7.2 + 9.4 * k, 7.2 + 9.4 * (k + 1) - 0.5
            for a, b in ((-h, -26.6), (-26.4, -18), (18, 26.4), (26.6, h)):
                scene.thing(2, 1)
                scene.box((a, d, z0), (b, d + 4, z1), blend("b4a992", "000000", 0.04 * ((k + int(abs(a))) % 3)), 0.25)
        scene.thing(2, 1)
        scene.box((-h, d, 7.2 + 9.4 * rows), (h, d + 4, self.HEAD + 14), "b4a992")
        scene.thing(3, 2)
        scene.box((-h, 0, self.HEAD + 12), (h, d, self.HEAD + 14), "9d917b")

    def doors(self):
        """Two leaves of dark wood in a stone frame, each of three panels, rings of brass, a fanlight over them."""
        scene, y, z0 = self.scene, self.DEEP, 7.4
        top = z0 + up(48) - 1
        scene.thing(4, 2)
        scene.frame(-19.5, 19.5, z0, top + 12.0, y - 2.0, y + 5, (3.5, 3.5, 0, 3.0), STONE, 0.4)
        scene.thing(3, 1)
        scene.box((-16, y + 0.4, top), (16, y + 2.4, top + 1.6), WOOD_DARK, 0.2)
        scene.box((-16, y + 6, z0), (16, y + 7, top + 12), "5c4a3a")
        for k in range(5):
            a, b = -15.6 + 6.24 * k, -15.6 + 6.24 * (k + 1)
            scene.thing(0, 0)
            scene.glass(a + 0.3, b - 0.3, top + 1.8, top + 8.8, y + 1.4, lean=0.01 * (k - 2))
        for side in (-1, 1):
            a, b = sorted((side * 0.15, side * 15.9))
            scene.thing(4, 2)
            scene.box((a, y + 0.6, z0), (b, y + 2.4, top), "7b5236", 0.2)
            for low, high in ((2.0, 17.0), (19.0, 39.0), (41.0, top - z0 - 2.0)):
                scene.panel(a + 1.8, b - 1.8, z0 + low, z0 + high, y - 0.4, 1.0, "8a5f40", "6f4930")
            scene.thing(2, 1)
            ring = [(side * 3.0 + 1.5 * math.cos(t), y - 1.0, z0 + 29.0 + 1.6 * math.sin(t)) for t in
                    (TAU * k / 14 for k in range(15))]  # fmt: skip
            scene.tube(ring, 0.36, BRASS, 7)
            scene.ball((side * 3.0, y - 0.8, z0 + 30.8), (0.9, 0.7, 0.9), BRASS_DARK, around=12, down=8)

    def column(self, x):
        scene, y, foot, r = self.scene, 5.0, 4.8, 5.0
        top = self.HEAD - 1.0
        scene.thing(5, 2)
        scene.box((x - 7.0, y - 7.0, foot), (x + 7.0, y + 7.0, foot + 2.6), STONE, 0.3)
        scene.turned(
            (x, y, foot + 2.6),
            [(6.6, 0), (7.0, 0.7), (6.6, 1.4), (5.6, 1.9), (5.6, 2.4), (6.0, 2.9), (5.4, 3.5)],
            STONE,
            36,
        )
        shaft = [(r * (1.0 - 0.13 * (k / 8) ** 1.8), foot + 6 + (top - 6.4 - foot - 6) * k / 8) for k in range(9)]
        scene.thing(5, 2)
        n, points = 48, []
        for radius, z in shaft:  # its sixteen flutes
            for k in range(n):
                a = TAU * k / n
                cut = radius * (1.0 - (0.07 if k % 3 == 1 else 0.0))
                points.append((x + cut * math.cos(a), y + cut * math.sin(a), z))
        faces = [
            (j * n + k, j * n + (k + 1) % n, (j + 1) * n + (k + 1) % n, (j + 1) * n + k)
            for j in range(len(shaft) - 1)
            for k in range(n)
        ]
        scene.add(points, faces, "c3b7a1")
        scene.thing(4, 2)
        z = top - 6.4
        scene.turned((x, y, z), [(4.4, 0), (4.9, 0.5), (4.4, 1.0), (4.4, 1.8), (6.2, 3.6)], STONE, 36)
        scene.box((x - 6.8, y - 6.8, z + 3.6), (x + 6.8, y + 6.8, z + 6.4), STONE, 0.3)

    def entablature(self):
        """The beam over the columns, its teeth, and the pediment with its medallion."""
        scene, h, z = self.scene, self.HALF + 4.0, self.HEAD - 1.0
        scene.thing(5, 2)
        scene.box((-h, -3.0, z), (h, 4.0, z + 3.4), STONE, 0.3)
        scene.box((-h + 0.4, -2.4, z + 3.4), (h - 0.4, 4.0, z + 8.4), blend(STONE, "000000", 0.05), 0.2)
        for side in (-1, 1):
            scene.box((side * h, -3.0, z - 2.0), (side * (self.HALF - 1.4), 4.0, z + 8.4), STONE, 0.2)
        n = 22
        for k in range(n):
            x = -h + 2 + (2 * h - 4) * (k + 0.5) / n
            scene.thing(2, 1)
            scene.box((x - 1.1, -4.2, z + 8.2), (x + 1.1, -1.0, z + 10.0), STONE, 0.1)
        scene.thing(5, 2)
        low, high, out = z + 10.0, 13.0, -6.4
        scene.molding(
            -h - 2, h + 2, [(0, low), (out + 1, low), (out, low + 1.0), (out, low + 2.2), (0, low + 2.8)], STONE
        )
        foot = low + 2.4
        scene.thing(4, 2)
        tri = [(-h + 3, foot), (h - 3, foot), (0, foot + high - 3)]
        slab(scene, (0, -0.6, 0), tri, 0.6, STONE_DARK)
        for side in (-1, 1):  # the two slopes, each a beam with its cover of metal
            a, b = (side * (h + 2.6), foot - 0.2), (0.0, foot + high)
            beam = [(a, 0.0), (b, 0.0), ((0.0, b[1] + 2.8), 0.0), ((a[0], a[1] + 2.0), 0.0)]
            ring = [p for p, _d in beam]
            scene.thing(4, 2)
            slab(scene, (0, 0, 0), ring, -out, STONE, cut=0.0)
            scene.thing(2, 1)
            metal = [(a[0], a[1] + 2.0), (0.0, b[1] + 2.8), (0.0, b[1] + 3.6), (a[0], a[1] + 2.8)]
            slab(scene, (0, 0.4, 0), metal, -out + 0.6, "8b9094")
        scene.thing(3, 2)
        scene.turned_out((0, -1.0, foot + 4.4), [(3.0, 0), (3.0, 1.0), (2.2, 1.3), (2.2, 0.9), (1.5, 1.2)], STONE, 24)


# ---------------------------------------------------------------------------------- windows ---


def striped_room(window, walls, low):
    """A window's room with paper in stripes over boards."""
    scene, level = window.scene, window.level
    x0, x1, back, top = -26.0, 26.0, 52.0, level + FLOOR - 4.0
    room(scene, x0, x1, 5.5, back, level, top, walls, low, 13.0, boards(x0, x1, 5.5, back, level))
    for k in range(12):
        x = x0 + 2 + 4.4 * k
        scene.thing(0, 0)
        scene.box((x, back - 0.15, level + 14), (x + 1.6, back, top), blend(walls, "ffffff", 0.10))
    rod = window.z1 + 2.6
    scene.thing(2, 1)
    scene.tube([(-window.WIDE / 2 - 5, 8.2, rod), (window.WIDE / 2 + 5, 8.2, rod)], 0.45, BRASS, 8)
    return back, rod


class Window(SashWindow):
    """A sash window of the houses. `within` is what stands behind it and `before` what hangs before it. A window of a
    ground floor is `barred`, whatever else it has."""

    def __init__(self, scene, middle, floor, within, before=None, barred=False):
        self.within, self.before, self.row = within, before, floor * 64 + self.LOW
        super().__init__(scene, middle, floor, within.startswith("lit"))
        scene.dx = middle
        if before:
            getattr(self, before)()
        if barred:
            self.bars(before)
        scene.dx = 0.0

    def room(self):
        kind = self.within.split(" ")[1]
        if kind in ("lamp", "plant"):
            super().room()
            return
        getattr(self, f"with_{kind}")()

    def sashes(self):
        """Over a machine that cools the room the lower sash is pushed up, and its foot rests on the machine."""
        if self.before != "cooler":
            super().sashes()
            return
        scene, half, z0, z1 = self.scene, self.WIDE / 2, self.z0, self.z1
        middle, rest = (z0 + z1) / 2, self.shown(self.MACHINE[1], self.MACHINE[2]) + 0.1
        scene.thing(4, 2)
        scene.frame(-half, half, z0 - 0.2, z1, 1.0, 5.4, (1.1, 1.1, 0.8, 1.0), blend(SASH, "000000", 0.12), 0.15)
        a, b = -half + 1.0, half - 1.0
        for low, high, y in ((middle - 0.6, z1 - 0.8, 1.6), (rest, rest + middle + 0.4 - z0, 3.5)):
            scene.thing(3, 2)
            scene.frame(a, b, low, min(high, z1 - 0.4), y, y + 1.5, (1.5, 1.5, 1.7, 1.4), SASH, 0.2)
            scene.box((-0.45, y + 0.1, low), (0.45, y + 1.4, min(high, z1 - 0.4)), SASH, 0.12)
            for side in (-1, 1):
                p, q = sorted((side * 0.4, side * (half - 2.4)))
                scene.thing(0, 0)
                scene.glass(p, q, low + 1.4, min(high, z1 - 0.4) - 1.2, y + 0.6, lean=0.01 * side)

    def shown(self, rows, y):
        """The height at which a thing that stands at the depth `y` shows `rows` rows over the window's opening."""
        return (self.row + rows - y * S) / C

    # ------------------------------------------------ rooms ---

    def with_kitchen(self):
        """A lamp over a laid table, a stove with a pot behind."""
        scene, level = self.scene, self.level
        back, rod = striped_room(self, "a8ab83", "77805f")
        self.curtain(-1, rod)
        self.curtain(1, rod)
        z = level + 17.0
        scene.thing(3, 2)
        scene.box((-9, 11, z - 1.2), (11, 24, z), "d8ceb8", 0.3)
        scene.thing(0, 0)
        for i, j in itertools.product(range(8), range(5)):  # the cloth's checks
            if (i + j) % 2:
                scene.box((-9 + 2.5 * i, 11 + 2.6 * j, z), (-6.5 + 2.5 * i, 13.6 + 2.6 * j, z + 0.05), "b4584a")
        for x, y in ((-5, 14.5), (6, 20)):
            scene.thing(2, 1)
            scene.turned((x, y, z), [(1.4, 0), (2.6, 0.4), (2.6, 0.6), (1.2, 0.5)], "e6dfcf", 20)
        scene.thing(2, 2)
        scene.turned((2.6, 15.6, z), [(1.4, 0), (2.4, 0.8), (3.0, 2.2), (2.7, 2.2), (2.0, 1.2)], "5f7f86", 22)
        for k in range(5):
            a = TAU * k / 5
            scene.thing(1, 1)
            at = (2.6 + 1.4 * math.cos(a), 15.6 + 1.4 * math.sin(a), z + 2.4)
            scene.ball(at, (1.15, 1.15, 1.1), ("c4563a", "d98a38", "93a94e")[k % 3], around=12, down=8)
        scene.thing(3, 2)
        scene.box((-18, back - 12, level), (-3, back, level + 20), "d6d1c3", 0.4)
        scene.thing(2, 2)
        scene.turned((-9, back - 6, level + 20), [(2.6, 0), (2.8, 3.6), (2.5, 3.6)], "4d7aa0", 20)
        hanging_lamp(scene, (1.0, 18.0, level + 36.0), level + FLOOR - 4, 15.0, 3.2)

    def with_books(self):
        """Shelves of books to the ceiling, a lamp on the table."""
        scene, level = self.scene, self.level
        back, rod = striped_room(self, "9c7a58", "6b4f36")
        self.curtain(-1, rod)
        self.curtain(1, rod)
        chance, colors = random.Random(21), ("8c4a40", "4f6b5c", "46586b", "b08d4c", "6f5a50", "93644a", "c0b08c")
        for row in range(4):
            z = level + 2 + 10.4 * row
            scene.thing(3, 2)
            scene.box((-22, back - 7, z - 1.2), (22, back, z), WOOD_DARK, 0.2)
            x = -21.0
            while x < 20:
                wide, high = chance.uniform(1.2, 2.4), chance.uniform(6.4, 8.8)
                scene.thing(1, 1)
                scene.box((x, back - 5.6, z), (x + wide, back - 0.6, z + high), chance.choice(colors), 0.1)
                x += wide + 0.12
        self.table_with_lamp(-3.6, 18.0)
        self.chair(8.6, 30.0, "4f6b5c", 0.8)

    def with_blind(self):
        """The blind down to a hand over the sill."""
        scene = self.scene
        _back, _rod = striped_room(self, *(("b98f62", "8d6a48") if self.lit else ("7d8a8a", "5f6a6c")))
        half, z1, y = self.WIDE / 2, self.z1, 6.2
        foot = self.z0 + (9.0 if self.lit else 17.0)

        def hanging(u, v):
            return (-half + 1.2 + (2 * half - 2.4) * u, y + 0.25 * math.sin(math.pi * v), z1 - 0.8 + (foot - z1) * v)

        scene.thing(2, 1)
        scene.sheet(12, 12, hanging, "dccfae", "shade", 0.1)
        scene.thing(2, 1)
        scene.box((-half + 1.0, y - 0.35, foot - 1.0), (half - 1.0, y + 0.35, foot + 0.1), "b9a682", 0.15)
        scene.tube([(0, y - 0.1, foot - 1.0), (0, y - 0.1, foot - 3.4)], 0.13, CARD, 6)
        if self.lit:
            self.table_with_lamp(5.0, 18.0)
        else:
            self.cat(-4.4, 9.0)

    def cat(self, x, y):
        """A cat that sits on the sill inside and looks out."""
        scene, z, fur = self.scene, self.z0 - 0.4, "b0703c"
        scene.thing(3, 2)
        scene.box((-11.8, 6.0, z - 1.0), (11.8, 12.6, z), SASH, 0.2)
        scene.thing(3, 2)
        scene.turned((x, y, z), [(2.6, 0), (3.0, 1.6), (2.5, 4.6), (1.6, 6.8), (1.1, 8.0)], fur, 20, squash=0.8)
        scene.tube(
            [(x + 2.4, y - 0.6, z + 0.6), (x + 5.0, y - 1.4, z + 0.6), (x + 6.4, y - 1.0, z + 1.4)],
            [0.8, 0.7, 0.4],
            fur,
            8,
        )
        scene.ball((x, y - 0.6, z + 9.0), (2.0, 1.8, 1.7), fur, around=18, down=12)
        for side in (-1, 1):
            ear = [
                (x + side * 0.6, y - 0.6, z + 10.2),
                (x + side * 1.9, y - 0.6, z + 9.9),
                (x + side * 1.5, y - 0.5, z + 12.2),
            ]
            scene.add([*ear, (x + side * 1.2, y + 0.2, z + 10.2)], [(0, 1, 2), (1, 3, 2), (3, 0, 2)], fur)
            scene.thing(0, 0)
            scene.ball((x + side * 0.75, y - 2.2, z + 9.3), (0.42, 0.2, 0.42), "d9c25a", around=10, down=6)
            scene.thing(3, 2)

    def with_drawn(self):
        """The curtains drawn."""
        scene = self.scene
        _back, rod = striped_room(self, "7d8a8a", "5f6a6c")
        half, foot = self.WIDE / 2, self.z0 - 8.0
        for side in (-1, 1):

            def cloth(u, v, side=side):
                x = side * (half + 2.5 - (half + 3.0) * u)
                return (x, 8.2 + 1.1 * math.sin(TAU * u * 6.0 + side), rod - 0.4 + (foot - rod) * v)

            scene.thing(3, 2)
            scene.sheet(60, 20, cloth, "8a7a78")

    # ------------------------------------------------ before the window ---

    def bars(self, before=None):
        """The grille of wrought iron of a ground floor: five round bars and three or four rails. Its foot bellies out;
        behind a box of flowers, which hangs on it, it is straight; a machine that cools the room stands in a cage."""
        if before == "cooler":
            self.cage()
        elif before == "flowers":
            self.grille([(0.02, 1.9), (0.97, 1.9)], (0.02, 0.34, 0.66, 0.95))
        else:
            wall = 2.8 if before == "shutters" else 1.9
            belly = [(t / 8, wall + 3.4 * math.sin(math.pi * min(1.0, t / 5))) for t in range(9)]
            self.grille([(0.02 + 0.95 * s, out) for s, out in belly], (0.02, 0.31, 0.66, 0.95))

    def grille(self, profile, rails, color=BARS, bent=()):
        """Five bars from the foot of the window to its head, and rails across them. `profile` says how far out of the
        wall they stand, as points (share of the window's height, distance), and `rails` at which shares a rail runs.
        `bent` are the bars the heat bent: (which, how far to the side). A bar is two pixels of the picture wide, one
        in the sun and one in its own shade, so that it is seen to be round, and a rail is one; both stand in the
        middle of their pixels, since between two they would be a haze. They have no line round them, and are of a gray
        between a dark room and a lit one."""
        self.scene.sun = SIDE_SUN
        scene, z0, high, half, bent = self.scene, self.z0, self.z1 - self.z0, self.WIDE / 2 - 1.0, dict(bent)
        for k in range(5):
            x, path = -half + half / 2 * k, []
            for share, out in profile:
                aside = bent.get(k, 0.0) * math.sin(math.pi * min(max(share, 0.0), 1.0))
                path.append((x + aside, -out, z0 + high * share))
            scene.thing(0, 0)
            scene.tube(path, 1.0, color, 12)
        for share in rails:
            out = next(
                p + (q - p) * (share - a) / (b - a) for (a, p), (b, q) in itertools.pairwise(profile) if share <= b
            )
            row = (z0 + high * share) * C - out * S
            z = (math.floor(row) + 0.5 + out * S) / C
            scene.thing(0, 0)
            scene.tube([(-half, -0.4, z), (-half, -out, z), (half, -out, z), (half, -0.4, z)], 0.6, color, 8)

    def cage(self):
        """The grille of a window with a machine in it: a box of bars that stands out of the wall round the machine,
        with a front, a top, a floor and two sides, and over it the flat grille. One sees its front and, from above, its
        top, darker than the front; its depth to the side shows in the shade it throws on the wall. Its corners are
        as thick as the bars of the flat grille, and the bars between are thin, for the machine to be seen. At the seam
        lies a bar as thick and of the same iron as the grille's, as wide as the box: the grille's bars end in it, and
        the box's top hangs from it. Like them it stands in the middle of its two rows of pixels."""
        scene, (foot, head, y), out = self.scene, self.MACHINE, 10.0
        low, high, half = self.shown(foot, y) - 2.2, self.shown(head, y) + 2.6, 15.0
        flat = 1.9  # how far out of the wall the flat grille stands
        seam = (round(high * C - flat * S) + flat * S) / C
        self.grille([((seam - self.z0) / (self.z1 - self.z0), flat), (0.97, flat)], (0.95,))
        scene.thing(0, 0)
        scene.tube([(-half, -flat, seam), (half, -flat, seam)], 1.0, BARS, 12)
        for x in (-half, -8.5, -2.5, 2.5, 8.5, half):
            thick = 1.0 if abs(x) == half else 0.55
            scene.thing(0, 0)
            for z in (low, high):
                scene.tube([(x, -0.4, z), (x, -out, z)], thick, CAGE_TOP, 8)
            scene.thing(0, 0)
            scene.tube([(x, -out, low), (x, -out, high)], thick, CAGE_FRONT, 8)
        for z, depth, thick, color in (
            (low, 0.6, 0.6, CAGE_TOP),  # along the wall; the top has the seam there
            (low, out, 1.0, CAGE_FRONT),
            (high, out, 1.0, CAGE_FRONT),
        ):
            scene.thing(0, 0)
            scene.tube([(-half, -depth, z), (half, -depth, z)], thick, color, 8)
        for side in (-half, half):
            scene.thing(0, 0)
            scene.tube([(side, -0.4, (low + high) / 2), (side, -out, (low + high) / 2)], 0.6, CAGE_FRONT, 8)

    def flowers(self):
        """A box of geraniums on the sill outside."""
        scene, z = self.scene, self.z0 - 0.6
        scene.thing(3, 2)
        scene.box((-11.4, -7.0, z - 0.4), (11.4, -2.4, z + 4.0), "8a5a40", 0.3)
        chance = random.Random(13)
        for k in range(30):
            x, y = chance.uniform(-10.6, 10.6), chance.uniform(-6.6, -2.8)
            high = z + chance.uniform(4.2, 7.0)
            scene.thing(1, 1)
            scene.ball((x, y, high), (1.5, 1.2, 0.8), ("5f7f4a", "6d8d55", "4f6f42")[k % 3], k * 1.1, around=10, down=6)
        for k in range(11):
            x, y = -10.0 + 2.0 * k, chance.uniform(-6.8, -3.4)
            high = z + chance.uniform(7.6, 9.8)
            scene.thing(1, 1)
            scene.tube([(x, y, z + 4), (x, y, high)], 0.16, "5f7f4a", 5)
            for a in range(5):
                at = (x + 0.75 * math.cos(a * 1.26), y + 0.6 * math.sin(a * 1.26), high + 0.2 * (a % 2))
                scene.ball(at, (0.8, 0.8, 0.7), ("c24a44", "d0645a")[k % 2], around=8, down=6)

    MACHINE = (-3, 10, -4.4)  # the rows its front's foot and head show at, over the window's foot, and where it stands

    def cooler(self):
        """A machine that cools the room, in the opening under the lower sash: a pale case whose front is slats and a
        small panel beside them, a top with two seams, darker than the front since it is the front one knows it by,
        panels in folds that close the opening at its sides, and two struts under it."""
        scene, (foot, head, y) = self.scene, self.MACHINE
        z0, z1, dark = self.shown(foot, y), self.shown(head, y), "4a4d50"
        scene.thing(4, 2)
        scene.box((-9.0, y, z0), (9.0, 4.2, z1 - 0.5), "e2ded2", 0.3)
        scene.thing(3, 0)
        scene.box((-9.0, y + 0.3, z1 - 0.5), (9.0, 4.2, z1), "6d6c67")
        scene.thing(0, 0)
        for x in (-4.5, 4.5):
            scene.box((x - 0.5, y + 1.6, z1), (x + 0.5, 3.4, z1 + 0.05), "54544f")
        # A slat is a row of the picture high, with a dark row between each two.
        scene.box((-8.0, y - 0.05, self.shown(foot + 1, y)), (4.0, y + 0.2, self.shown(head - 1, y)), dark)
        for row in range(foot + 2, head - 1, 2):
            at = y - 0.3
            scene.box((-8.0, at, self.shown(row, at)), (4.0, y, self.shown(row + 1, at)), "cfccc0")
        scene.box((5.4, y - 0.1, self.shown(head - 5, y)), (7.6, y + 0.1, self.shown(head - 2, y)), dark)
        for side in (-1, 1):
            for k in range(3):  # the folds of the panels
                a, b = sorted((side * (9.0 + k), side * (10.0 + k)))
                scene.thing(0, 0)
                scene.box((a, 2.6 + 0.5 * (k % 2), self.z0 + 0.4), (b, 4.4, z1 - 0.3), ("a9a492", "7f7b6e")[k % 2])
            scene.thing(2, 1)
            scene.tube([(side * 6.5, -0.3, self.z0 - 9.0), (side * 6.5, y + 0.8, z0)], 0.6, IRON, 7)

    def shutters(self):
        """Two shutters with their slats, closed over the window. Where a lamp is on their slats stand level, and its
        light comes out between them."""
        scene, half, z0, z1 = self.scene, self.WIDE / 2, self.z0, self.z1
        paint = "5f7d76"
        dark = blend(paint, "000000", 0.25)
        for side in (-1, 1):
            a, b = sorted((side * 0.15, side * (half + 0.2)))
            scene.thing(4, 2)
            scene.frame(a, b, z0 + 0.4, z1 + 0.2, -1.7, -0.3, (1.7, 1.7, 2.0, 1.8), paint, 0.2)
            middle = (z0 + z1) / 2
            scene.box((a + 1.7, -1.7, middle - 0.9), (b - 1.7, -0.3, middle + 0.9), paint, 0.2)
            for low, high in ((z0 + 2.4, middle - 0.9), (middle + 0.9, z1 - 1.6)):
                n = 7
                for k in range(n):
                    z = low + (high - low) * (k + 0.5) / n
                    drop = 0.15 if self.lit else 1.15
                    scene.thing(1, 1)
                    slat = ((-1.55, z - drop), (-0.35, z + drop), (-0.35, z + drop + 0.45), (-1.55, z - drop + 0.45))
                    points = [(x, y, h) for x in (a + 1.5, b - 1.5) for y, h in slat]
                    faces = [(0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0), (0, 1, 2, 3), (7, 6, 5, 4)]
                    scene.add(points, faces, blend(paint, "ffffff", 0.08))
            for z in (z0 + 5, z1 - 5):
                scene.thing(1, 1)
                x = side * half
                scene.box((x - 1.6, -2.1, z - 0.6), (x + 1.6, -1.6, z + 0.6), IRON, 0.1)
        scene.thing(2, 1)
        scene.box((-1.6, -2.3, (z0 + z1) / 2 - 0.5), (1.6, -1.6, (z0 + z1) / 2 + 0.5), BRASS_DARK, 0.1)
        scene.thing(1, 1)
        scene.box((-0.3, -1.9, z0 + 0.6), (0.3, -1.2, z1), dark)

    def sealed(self):
        """Three boards over the window and the notice on them, as at the neighbor's."""
        scene, half, z0, z1 = self.scene, self.WIDE / 2, self.z0, self.z1
        for k, (s, turn) in enumerate(((0.2, 0.9), (0.52, -0.7), (0.82, 0.8))):
            z = z0 + (z1 - z0) * s
            plank(scene, (-half - 4.6, z - turn), (half + 4.6, z + turn), 8.6, -3.4, 1.2, RAW[k])
        notice(scene, 1.0, -4.9, (z0 + z1) / 2 + 1.0, 14.0, 18.0, 0.04)


class TallWindow(Window):
    """A window that reaches down to a foot from the floor, with a rail before it."""

    LOW, HIGH = 11, 55

    def balustrade(self):
        scene, half, z = self.scene, self.WIDE / 2 + 1.4, self.z0
        scene.thing(3, 1)
        for h in (1.6, 14.6):
            scene.tube(
                [(-half, -0.2, z + h), (-half, -4.4, z + h), (half, -4.4, z + h), (half, -0.2, z + h)], 0.55, IRON, 8
            )
        n = 10
        for k in range(n + 1):
            x = -half + 2 * half * k / n
            scene.thing(1, 1)
            scene.tube([(x, -4.4, z + 1.6), (x, -4.4, z + 14.6)], 0.3, IRON, 6)
            if k % 2:
                ring = [
                    (x + 0.9 * math.cos(TAU * t / 10), -4.4, z + 8.0 + 1.5 * math.sin(TAU * t / 10)) for t in range(11)
                ]
                scene.tube(ring, 0.26, IRON, 5)


RUST = "8a6450"


def burnt_window(kind, high=24.0, barred=False):
    """A window of one kind after a fire: no sash but what is left of its frame, black behind it, soot over it as `high`
    as there is wall for it. Under the roof that is little: there it runs out on the ledge. The bars of a ground floor
    stand yet, rusty, two of them bent by the heat."""

    class Burnt(kind):
        def room(self):
            scene, level = self.scene, self.level
            room(scene, -26, 26, 5.5, 40, level, level + FLOOR - 4, CHAR, CHAR_DARK, 0, boards(-26, 26, 5.5, 40, level))
            for a, b in (((-9, 10, 2), (8, 30, 46)), ((10, 12, 2), (-2, 36, 52))):
                scene.thing(3, 2)
                scene.tube([(a[0], a[1], level + a[2]), (b[0], b[1], level + b[2])], 1.5, CHAR_LIGHT, 4)

        def sashes(self):
            scene, half, z0, z1 = self.scene, self.WIDE / 2, self.z0, self.z1
            scene.thing(4, 2)
            scene.frame(-half, half, z0 - 0.2, z1, 1.0, 5.4, (1.6, 1.6, 1.4, 1.4), CHAR, 0.2)
            scene.thing(3, 2)
            middle = (z0 + z1) / 2
            slab(
                scene,
                (-4.0, 3.0, middle + 0.6),
                [(-8, -0.8), (7, -0.8), (8.6, 0.2), (6, 0.9), (-8, 0.8)],
                1.4,
                CHAR,
                -0.07,
            )
            scene.box((-0.5, 2.0, middle + 1), (0.5, 3.4, z1 - 1), CHAR, 0.1)
            shards(scene, -half + 1.5, half - 1.5, z0 + 1.2, middle, 2.6, 7, 8)
            shards(scene, -half + 1.5, half - 1.5, middle + 2, z1 - 1.4, 2.0, 9, 6)

    def build(scene, middle, floor):
        made = Burnt(scene, middle, floor, "dark burnt")
        burnt_colors(scene, ("8fa0a3",))
        scene.dx = middle
        if barred:
            belly = [(0.02 + 0.95 * t / 8, 1.9 + 3.4 * math.sin(math.pi * min(1.0, t / 5))) for t in range(9)]
            made.grille(belly, (0.02, 0.31, 0.66, 0.95), RUST, ((2, -1.6), (3, 1.3)))
        flames_left(scene, -18, 18, made.z1 + 7.4, high, ((-5, 12, 0.8), (6, 12, 1.0)))
        scene.dx = 0.0
        return made

    return build


# ---------------------------------------------------------------------------------- the fire escape ---


RAIL, RAIL_LIGHT = "474a52", "5d616a"


def ladder(scene, sides, path, step):
    """A ladder of iron: its two sides at the widths `sides` follow the `path` of points (y, z), with a rung at every
    `step` of the path's first, straight length."""
    for x in sides:
        scene.thing(3, 1)
        scene.tube([(x, y, z) for y, z in path], 0.85, RAIL_LIGHT, 8)
    (y0, z0), (y1, z1) = path[:2]
    long = math.dist(path[0], path[1])
    for k in range(1, math.ceil(long / step)):
        t = (k - 0.5) * step / long
        scene.thing(2, 1)
        at = (y0 + (y1 - y0) * t, z0 + (z1 - z0) * t)
        scene.tube([(sides[0], *at), (sides[1], *at)], 0.6, RAIL, 6)


class FireEscape:
    """One floor of a fire escape, its floor right under the window sills: a balcony of iron bars on two brackets over
    the house's floor line `row`, and with a `flight` the steep stair that goes down from it to the balcony one floor
    below, before the wall between the windows. The lowest has a `drop`, the ladder to the sidewalk, drawn up."""

    HALF, OUT, HIGH = 46.0, 19.0, 30.0  # half its length, how far it stands out, its rail
    SILL = 16  # its floor over the house's floor line, in rows: the lower edge of a window's sill
    STAIR = (-15.8, -6.6)  # the two sides of a flight
    HEAD, FOOT = 23.0, -21.0  # where it begins and ends
    HATCH = (3.0, 26.0)  # where it comes up through the floor

    def __init__(self, scene, middle, row, flight, pot, drop=False):
        self.scene, self.z = scene, up(row + self.SILL)
        scene.dx = middle
        self.hatch = self.HATCH if flight else None
        if flight:
            in_front_of(scene, row - 64, False)
            self.flight()
        self.floor()
        self.rail()
        self.brackets()
        if drop:
            self.drop()
        if pot:
            self.pot(-37.0, -13.0)
        scene.dx = 0.0

    def floor(self):
        """Flat bars on edge with gaps one sees the house through, in a frame of angle iron."""
        scene, h, z = self.scene, self.HALF, self.z
        for y0, y1 in ((-self.OUT, -self.OUT + 1.6), (-1.9, -0.5)):
            scene.thing(3, 1)
            scene.box((-h, y0, z - 2.6), (h, y1, z), RAIL_LIGHT, 0.2)
        for side in (-1, 1):
            scene.thing(3, 1)
            scene.box((side * h, -self.OUT, z - 2.6), (side * (h - 1.4), -0.5, z), RAIL_LIGHT, 0.2)
        scene.thing(0, 0)  # no lines round the bars, or the floor is one dark band
        n = 6
        for k in range(1, n):
            y = -self.OUT + 1.2 + (self.OUT - 2.6) * k / n
            runs = [(-h + 1, h - 1)]
            if self.hatch and self.STAIR[0] < y < self.STAIR[1]:
                runs = [(-h + 1, self.hatch[0]), (self.hatch[1], h - 1)]
            for a, b in runs:
                scene.box((a, y - 0.3, z - 0.7), (b, y + 0.3, z - 0.1), RAIL)
        for x in range(-40, 41, 8):
            if not (self.hatch and self.hatch[0] < x < self.hatch[1]):
                scene.box((x - 0.4, -self.OUT + 1, z - 2.0), (x + 0.4, -1, z - 1.2), RAIL)
        if self.hatch:
            (a, b), (near, far) = self.hatch, self.STAIR
            scene.thing(2, 1)
            for p, q in (((a, near), (a, far)), ((b, near), (b, far)), ((a, far), (b, far))):
                scene.tube([(*p, z - 0.8), (*q, z - 0.8)], 0.6, RAIL_LIGHT, 6)

    def rail(self):
        scene, h, y, z, high = self.scene, self.HALF - 0.6, -self.OUT + 0.7, self.z, self.HIGH
        corners = [(-h, -1.0), (-h, y), (h, y), (h, -1.0)]
        for up_, r in ((high, 0.85), (high * 0.5, 0.45), (2.6, 0.45)):
            scene.thing(3, 1)
            scene.tube([(a, b, z + up_) for a, b in corners], r, RAIL_LIGHT if up_ == high else RAIL, 8)
        for k in range(17):
            x = -h + 2 * h * k / 16
            scene.thing(2, 1)
            thick = 0.8 if k % 8 == 0 else 0.42
            scene.tube([(x, y, z), (x, y, z + high)], thick, RAIL, 7)
        for side in (-1, 1):
            for k in range(1, 4):
                at = y + (-1.0 - y) * k / 4
                scene.thing(2, 1)
                scene.tube([(side * h, at, z), (side * h, at, z + high)], 0.42, RAIL, 6)

    def brackets(self):
        scene, z = self.scene, self.z - 2.6
        for x in (-44.6, 44.6):  # their feet end just over the stone over the windows below
            scene.thing(3, 1)
            scene.tube([(x, -1.0, z - 19.0), (x, -self.OUT + 2.0, z)], 0.95, RAIL, 8)
            scene.box((x - 1.0, -1.4, z - 21.0), (x + 1.0, -0.4, z), RAIL_LIGHT, 0.2)
            curl = [
                (x, -3.4 - 2.2 * math.cos(t), z - 4.6 + 2.2 * math.sin(t)) for t in (TAU * k / 12 for k in range(13))
            ]
            scene.tube(curl, 0.4, RAIL, 6)

    def flight(self):
        """Two strings of plate with treads of bars between them, and a rail on each side."""
        scene, z1, (near, far) = self.scene, self.z, self.STAIR
        z0 = z1 - FLOOR
        head, foot = (self.HEAD, z1), (self.FOOT, z0)
        n = 11
        for y in self.STAIR:
            scene.thing(3, 1)
            ring = [
                (head[0] + 2.2, head[1]),
                (head[0] - 2.2, head[1]),
                (foot[0] - 2.2, foot[1]),
                (foot[0] + 2.2, foot[1]),
            ]
            slab(scene, (0, y + 0.35, 0), ring, 0.7, RAIL_LIGHT)
        for k in range(1, n):
            t = k / n
            x, z = head[0] + (foot[0] - head[0]) * t, head[1] + (foot[1] - head[1]) * t
            scene.thing(1, 1)
            for a in (-2.6, -0.4, 1.8):
                scene.box((x + a, near + 0.2, z - 0.5), (x + a + 1.4, far - 0.2, z + 0.3), RAIL)
        way = (foot[0] - head[0], foot[1] - head[1])
        for y in self.STAIR:
            scene.thing(2, 1)
            top, low = 0.04, 0.97
            a = (head[0] + way[0] * top, y, head[1] + way[1] * top + 20.0)
            b = (head[0] + way[0] * low, y, head[1] + way[1] * low + 20.0)
            scene.tube([a, b], 0.7, RAIL_LIGHT, 8)
            for t in (0.06, 0.28, 0.5, 0.72, 0.95):
                x, z = head[0] + way[0] * t, head[1] + way[1] * t
                scene.tube([(x, y, z), (x, y, z + 20.0)], 0.45, RAIL, 6)

    def drop(self):
        """The ladder that is let down to the sidewalk, drawn up beside the balcony's west end in the two guides that
        hold it: three meters, which let down end 1.2 m over the ground."""
        scene, z, y = self.scene, self.z, -self.OUT + 4.0
        ladder(scene, (-57.6, -49.4), [(y, z - 5.0), (y, z + 70.0)], 7.5)
        for at in (2.6, self.HIGH):
            scene.thing(2, 1)
            for x0, x1, off in ((-58.6, -self.HALF, -1.2), (-58.6, -self.HALF, 1.2)):
                scene.tube([(x0, y + off, z + at), (x1, y + off, z + at)], 0.45, RAIL_LIGHT, 6)

    def pot(self, x, y):
        """A plant in its pot, set out for the sun."""
        scene, z = self.scene, self.z
        scene.thing(3, 2)
        scene.turned((x, y, z), [(2.9, 0), (3.9, 5.8), (4.4, 6.0), (4.4, 7.4), (3.6, 7.4), (3.4, 6.2)], "b06a4c", 22)
        chance = random.Random(3)
        for k in range(26):
            a, out = TAU * k * 0.382, 4.6 * math.sqrt((k + 0.5) / 26)
            tip = (x + out * math.cos(a), y + out * 0.8 * math.sin(a), z + 9.0 + 5.5 * chance.random() + (4.6 - out))
            scene.thing(1, 1)
            scene.tube([(x, y, z + 6.6), tip], 0.22, "4f6b43", 5)
            scene.ball(tip, (1.9, 1.4, 1.0), ("6d8a55", "5b7848", "7f9a61")[k % 3], a, around=10, down=7)


def in_front_of(scene, row, flight):
    """Cuts out of a part what the balcony over the floor line `row` hides of it, a balcony that is a picture of its own
    and is laid first: it stands here as the sidewalk does, seen and then taken away, and has no shade and no lines."""
    since = len(scene.lines)
    balcony = object.__new__(FireEscape)
    balcony.scene, balcony.z = scene, up(row + FireEscape.SILL)
    balcony.hatch = FireEscape.HATCH if flight else None
    balcony.floor()
    balcony.rail()
    recolored(scene, lambda color, _kind: (color, "ground"), since=since)
    scene.hiding = range(since, len(scene.lines))
    for thing in scene.hiding:  # its lines are in its own picture
        scene.lines[thing] = (0, 0)


class RoofLadder:
    """The ladder from the top balcony, whose house floor line is `row`, to the roof `rows` up the wall: it stands
    between the two windows, clear of the roof's ledge, and its sides bend over the ledge and down to the roof."""

    MIDDLE, HALF, OUT = -9.0, 4.1, 9.6

    def __init__(self, scene, middle, row, rows):
        scene.dx = middle
        in_front_of(scene, row, True)
        foot, head, r = up(row + FireEscape.SILL), up(rows), 12.0
        straight = [(-self.OUT, foot), (-self.OUT, head + 10.0)]
        ladder(scene, (self.MIDDLE - self.HALF, self.MIDDLE + self.HALF), straight, 7.5)
        for side in (-1, 1):  # the sides go on as two hooks to hold on to, which spread a little
            path = [(self.HALF, -self.OUT, head + 10.0)]
            for k in range(13):
                t = math.pi * k / 12
                out = self.HALF + 1.2 + 2.6 * k / 12
                path.append((out, -self.OUT + r - r * math.cos(t), head + 17.0 + r * 0.8 * math.sin(t)))
            path.append((self.HALF + 3.8, -self.OUT + 2 * r, head))
            scene.thing(3, 1)
            scene.tube([(self.MIDDLE + side * x, y, z) for x, y, z in path], 0.85, RAIL_LIGHT, 8)
        for z in (foot + 24.0, foot + 52.0):  # what holds it to the wall
            for side in (-1, 1):
                x = self.MIDDLE + side * self.HALF
                scene.thing(2, 1)
                scene.tube([(x, -self.OUT, z), (x, -0.4, z)], 0.5, RAIL, 6)
        scene.dx = 0.0


# ---------------------------------------------------------------------------------- stone and iron ---


def pipe(scene, x, rows):
    """A rain pipe from the roof's edge to the sidewalk, in lengths that fit into each other, held by clamps."""
    scene.thing(3, 1)
    scene.tube([(x, -3.0, 5.0), (x, -3.0, up(rows))], 1.7, IRON, 14)
    scene.tube([(x, -3.0, 6.0), (x, -3.6, 3.0), (x, -7.0, 1.4)], 1.7, IRON, 14)
    for row in range(16, rows, 64):
        z = up(row)
        scene.thing(2, 1)
        scene.turned((x, -3.0, z), [(1.7, 0), (2.4, 0.4), (2.4, 3.2), (1.8, 3.6)], IRON_LIGHT, 16)
        scene.box((x - 3.4, -1.0, z + 1.0), (x + 3.4, -0.3, z + 2.4), IRON_LIGHT, 0.1)


def cornice(scene, x0, x1, row):
    """The stone at the wall's head: a band, teeth, and a ledge that stands out over them."""
    z = up(row)
    scene.thing(5, 2)
    scene.molding(x0, x1, [(1, z), (-1.4, z), (-1.4, z + 3.0), (-2.2, z + 3.4), (-2.2, z + 4.6), (1, z + 4.6)], STONE)
    for k in range(math.floor(x0 / 4), math.ceil(x1 / 4)):
        scene.thing(2, 1)
        scene.box((4 * k + 0.7, -5.2, z + 4.4), (4 * k + 3.3, -1.0, z + 7.0), STONE, 0.15)
    scene.thing(5, 2)
    shape = [(1, z + 7), (-5.6, z + 7), (-5.8, z + 7.8), (-7.2, z + 8.8), (-7.2, z + 11.2), (1, z + 11.8)]
    scene.molding(x0, x1, shape, STONE)


STONES = 4  # the stones of a burnt ledge or band in a bay; a bay begins and ends on a joint, so any two of them meet


def burnt_stones(scene, x0, x1, seed, build):
    """What runs along a burnt wall, stone by stone, each as black as the fire left it: `build(a, b, color, bite)`
    makes the stone from `a` to `b`. The `bite` is what broke out of it, (middle, half its width, how deep), and is None
    but for two stones of the bay that is the part's own."""
    long = BAY / STONES
    chance = random.Random(seed)
    shares = [chance.uniform(0.7, 0.86) for _ in range(STONES)]
    broken = chance.randrange(STONES)
    large, small = (chance.uniform(5.0, 11.0), 4.6, 4.4), (chance.uniform(4.0, 12.0), 2.4, 2.2)
    bites = {broken: large, (broken + 2) % STONES: small}
    for k in range(round(x0 / long), round(x1 / long)):
        a = k * long
        bite = bites.get(k) if 0 <= k < STONES else None
        color = blend(STONE, "241f1f", shares[k % STONES])
        build(a, a + long, color, bite and (a + bite[0], *bite[1:]))


def bitten(scene, a, b, shape, color, bite, front):
    """A stone with the profile `shape` from `a` to `b`, broken back from its face `front` where a bite is out of it,
    the break ragged and blacker than the rest."""
    if not bite:
        scene.molding(a, b, shape, color)
        return
    middle, half, deep = bite
    lo, hi = max(a, middle - half), min(b, middle + half)
    scene.molding(a, lo, shape, color)
    scene.molding(hi, b, shape, color)
    n = max(3, round((hi - lo) / 0.8))
    top = max(z for _y, z in shape)
    for k in range(n):
        x0, x1 = lo + (hi - lo) * k / n, lo + (hi - lo) * (k + 1) / n
        gone = deep * (1.0 - abs((x0 + x1) / 2 - middle) / half * 0.55) * (0.86 + 0.14 * math.sin(5.1 * k + middle))
        cut = [(max(y, front + gone), min(z, top - gone * 0.55)) for y, z in shape]
        scene.molding(x0, x1, cut, blend(color, "1c1818", 0.35))


def burnt_cornice(scene, x0, x1, row, seed):
    """The stone at the wall's head after a fire: black, each stone in its own shade, teeth gone, a piece broken out of
    the ledge."""
    z, chance = up(row), random.Random(seed + 40)
    gone = set(chance.sample(range(1, 15), 4))

    def band(a, b, color, _bite):
        scene.thing(5, 2)
        shape = [(1, z), (-1.4, z), (-1.4, z + 3.0), (-2.2, z + 3.4), (-2.2, z + 4.6), (1, z + 4.6)]
        scene.molding(a, b, shape, color)

    def ledge(a, b, color, bite):
        scene.thing(5, 2)
        shape = [(1, z + 7), (-5.6, z + 7), (-5.8, z + 7.8), (-7.2, z + 8.8), (-7.2, z + 11.2), (1, z + 11.8)]
        bitten(scene, a, b, shape, color, bite, -7.2)

    burnt_stones(scene, x0, x1, seed, band)
    for k in range(math.floor(x0 / 4), math.ceil(x1 / 4)):
        if k in gone:
            continue
        scene.thing(2, 1)
        scene.box((4 * k + 0.7, -5.2, z + 4.4), (4 * k + 3.3, -1.0, z + 7.0), blend(STONE, "241f1f", 0.8), 0.15)
    burnt_stones(scene, x0, x1, seed, ledge)


def burnt_course(scene, x0, x1, row, seed, high=3.0):
    """The band of stone at a floor's line after a fire, the one of the first house but stone by stone."""
    z, t = up(row), up(high)
    shape = [
        (1, z), (-1.4, z), (-1.4, z + t * 0.25), (-2.0, z + t * 0.4), (-2.0, z + t * 0.85), (-0.6, z + t), (1, z + t),
    ]  # fmt: skip

    def stone(a, b, color, bite):
        scene.thing(5, 2)
        bitten(scene, a, b, shape, color, bite and (*bite[:2], 1.7), -2.0)
        joint(scene, a, b, z + t, color)

    burnt_stones(scene, x0, x1, seed, stone)


def burnt_pipe(scene, x, rows):
    """The rain pipe after a fire: black, with rust on it, bent between its clamps, which hang aslant."""
    black, rust = "2f2a2b", "5c4034"

    def at(row):
        share = (row % FLOOR) / FLOOR  # a floor's length begins and ends where the next one takes it up
        return x + 1.5 * math.sin(math.tau * share) * math.sin(math.pi * share)

    scene.thing(3, 1)
    for row in range(8, rows, 4):
        tone = rust if (row // 4) % 16 in (5, 6, 11) else black
        scene.tube([(at(row), -3.0, up(row)), (at(row + 4), -3.0, up(row + 4))], 1.7, tone, 14)
    scene.tube([(at(8), -3.0, up(8)), (x, -3.0, 6.0), (x, -3.6, 3.0), (x, -7.0, 1.4)], 1.7, black, 14)
    for row in range(16, rows, 64):
        z, here = up(row), at(row)
        scene.thing(2, 1)
        scene.turned((here, -3.0, z), [(1.7, 0), (2.4, 0.4), (2.4, 3.2), (1.8, 3.6)], "463c3b", 16)
        slab(scene, (here, -0.3, z + 1.7), [(-3.4, -0.7), (3.4, -0.7), (3.4, 0.7), (-3.4, 0.7)], 0.7, "463c3b", 0.3)


# ---------------------------------------------------------------------------------- her front yards ---


class FrontYard:
    """The walled yard on one side of her doorstep, two bays wide and as deep as two tiles: a brick wall with a cap of
    stone round it, a hedge behind it, beds along the house. `side` is -1 for the one in the west."""

    WIDE, DEEP, HIGH = 128.0, 99.6, up(29)
    BRICKS = ("976f55", "a27a5f", "8a644c")

    def __init__(self, scene, at, side):
        self.scene, self.side, self.chance = scene, side, random.Random(31 + side)
        scene.dx = at
        self.ground()
        self.bed()
        (self.bench if side < 0 else self.bins)()
        self.walls()
        self.hedge()
        scene.dx = 0.0

    def ground(self):
        scene, chance = self.scene, self.chance
        scene.thing(0, 2)
        scene.box((0, -self.DEEP, -2), (self.WIDE, 0, 1.0), "63754a")
        for _k in range(210):  # tufts, a little lighter and darker
            x, y = chance.uniform(4, self.WIDE - 6), chance.uniform(-self.DEEP + 16, -18)
            scene.thing(0, 0)
            color = chance.choice(("6c7f50", "5a6c43", "728656"))
            for a in (-0.7, 0.0, 0.7):
                scene.tube([(x + a, y, 0.9), (x + a * 1.8, y - 0.3, 2.8)], [0.45, 0.1], color, 4)
        for k in range(7):  # flat stones across the grass, along the house
            scene.thing(1, 1)
            x = 10 + 18.6 * k
            scene.turned(
                (x, -24 - 1.5 * math.sin(k * 2.0), 0.9), [(6.4, 0), (6.2, 0.6)], "a3977f", 9, smooth=False, squash=0.8
            )

    def bed(self):
        """Earth along the house, with flowers and two round bushes."""
        scene, chance = self.scene, self.chance
        scene.thing(2, 1)
        scene.box((3, -13, 0), (self.WIDE - 3, -0.6, 1.6), "5f4a39", 0.4)
        for x in (16.0, 64.0, 112.0):
            self.bush(x, -7.0, 6.4, 60)
        for k in range(34):
            x = chance.uniform(6, self.WIDE - 6)
            if min(abs(x - b) for b in (16, 64, 112)) < 8:
                continue
            y, high = chance.uniform(-11.5, -3), chance.uniform(4.5, 8.0)
            scene.thing(1, 1)
            scene.tube([(x, y, 1.6), (x, y, high)], 0.22, "5f7f4a", 5)
            for a in (-1.0, 1.0):
                scene.ball((x + a, y, high * 0.5), (1.1, 0.6, 0.4), "6d8d55", a * 0.5, around=8, down=5)
            color = ("c9584c", "d9b84c", "d9d0bf", "8a6aa0")[k % 4]
            scene.ball((x, y, high + 0.4), (1.35, 1.35, 0.9), color, around=10, down=6)

    def bush(self, x, y, r, n):
        scene, chance = self.scene, self.chance
        scene.thing(3, 2)
        scene.ball((x, y, r * 0.95), (r * 0.9, r * 0.8, r * 0.9), "47603a", around=18, down=12)
        for k in range(n):
            a, b = TAU * k * 0.382, math.acos(1 - 1.5 * (k + 0.5) / n)
            at = (
                x + r * math.sin(b) * math.cos(a),
                y + r * 0.9 * math.sin(b) * math.sin(a),
                r * 0.95 + r * math.cos(b),
            )
            scene.ball(at, (1.7, 1.5, 1.1), chance.choice(("5b7848", "6a8753", "4f6b40")), a, around=8, down=6)

    def hedge(self):
        """The clipped hedge behind the front wall."""
        scene, chance, y = self.scene, self.chance, -self.DEEP + 13.0
        scene.thing(4, 2)
        scene.box((6, y - 5.0, 0), (self.WIDE - 6, y + 5.0, self.HIGH + 5.0), "47603a", 1.5)
        for _k in range(620):
            x = chance.uniform(6, self.WIDE - 6)
            if chance.random() < 0.62:
                at = (x, chance.uniform(y - 5, y + 5), self.HIGH + 5.0)
            else:
                at = (x, y - 5.0, chance.uniform(self.HIGH - 4, self.HIGH + 5))
            tone = chance.choice(("5b7848", "6a8753", "4f6b40", "5b7848", "789560"))
            scene.ball(at, (1.8, 1.4, 1.0), tone, chance.uniform(0, 3), around=8, down=6)

    def brick_run(self, x0, x1, y, high):
        """A stretch of the wall's face, brick by brick."""
        scene, long, tall = self.scene, BAY / 9, up(3.2)
        rows = round(high / tall)
        for n in range(rows):
            x = x0 - (long / 2 if n % 2 else 0)
            while x < x1:
                a, b = max(x, x0), min(x + long - 0.7, x1)
                if b - a > 0.7:
                    tone = self.BRICKS[self.chance.choice((0, 0, 0, 1, 2))]
                    scene.box((a, y - 0.45, n * high / rows), (b, y + 0.6, (n + 1) * high / rows - 0.7), tone, 0.16)
                x += long

    def walls(self):
        scene, w, d, h = self.scene, self.WIDE, self.DEEP, self.HIGH
        thick, cap = 5.2, 3.0
        for x0, x1, y0, y1 in ((0, thick, -d, -0.4), (w - thick, w, -d, -0.4), (0, w, -d, -d + thick)):
            scene.thing(4, 2)
            scene.box((x0, y0, 0), (x1, y1, h), "8a6a52")
        scene.thing(4, 2)
        self.brick_run(0, w, -d, h)
        for x0, x1, y0, y1 in ((0.0, thick + 1, -d + thick, -0.4), (w - thick - 1, w, -d + thick, -0.4)):
            n = 6
            for k in range(n):
                scene.thing(3, 1)
                a, b = y0 + (y1 - y0) * k / n, y0 + (y1 - y0) * (k + 1) / n
                scene.box((x0, a, h), (x1, b - 0.3, h + cap), STONE, 0.4)
        n = 10
        for k in range(n):
            scene.thing(3, 1)
            a, b = w * k / n, w * (k + 1) / n
            scene.box((a, -d - 1.2, h), (b - 0.3, -d + thick + 1, h + cap), STONE, 0.4)
        # A post at either end of the front, with a ball on it. Its stone ends where the yard does, so that nothing of
        # it stands before the house beside it.
        for x in (5.4, w - 5.4):
            scene.thing(4, 2)
            scene.box((x - 4.9, -d - 1.6, 0), (x + 4.9, -d + 6.4, h + 3.0), "94705a", 0.3)
            scene.thing(4, 2)
            scene.box((x - 5.4, -d - 2.6, h + 3.0), (x + 5.4, -d + 7.4, h + 6.0), STONE, 0.4)
            scene.thing(4, 2)
            scene.turned((x, -d + 2.4, h + 6.0), [(1.8, 0), (1.4, 0.8)], STONE, 16)
            scene.ball((x, -d + 2.4, h + 9.4), (3.2, 3.2, 3.2), STONE, around=22, down=14)

    def bench(self):
        """A garden bench with its back to the house."""
        scene, x, y = self.scene, 40.0, -42.0
        for a in (-14.0, 14.0):
            scene.thing(2, 1)
            scene.tube(
                [(x + a, y - 5, 0), (x + a, y - 5, 10.6), (x + a, y + 4.4, 11.4), (x + a, y + 6.6, 22)], 0.7, IRON, 8
            )
            scene.tube([(x + a, y + 4.4, 0), (x + a, y + 4.4, 11.4)], 0.7, IRON, 8)
        for k in range(4):
            scene.thing(2, 1)
            scene.box((x - 16, y - 5.6 + 2.6 * k, 10.8), (x + 16, y - 3.6 + 2.6 * k, 11.8), "7d9a7a", 0.2)
        for k in range(3):
            scene.thing(2, 1)
            z = 14.4 + 3.0 * k
            scene.box((x - 16, y + 4.8 + 0.6 * k, z), (x + 16, y + 5.8 + 0.6 * k, z + 2.0), "7d9a7a", 0.2)

    def bins(self):
        """Two cans for the house's rubbish with their lids, and a can to water the flowers."""
        scene = self.scene
        for x, y in ((86.0, -38.0), (98.0, -40.0)):
            scene.thing(4, 2)
            ribs = []
            for k in range(9):
                ribs += [(4.4 + 0.07 * k, 1.7 * k), (4.75 + 0.07 * k, 1.7 * k + 0.6), (4.4 + 0.07 * k, 1.7 * k + 1.2)]
            scene.turned((x, y, 0), ribs, "8f9496", 28)
            scene.thing(4, 2)
            scene.turned((x, y, 15.2), [(5.7, 0), (5.7, 1.0), (3.6, 2.4), (0.6, 2.9)], "a4a9aa", 28)
            scene.tube([(x - 1.5, y, 17.6), (x - 1.2, y, 19.4), (x + 1.2, y, 19.4), (x + 1.5, y, 17.6)], 0.4, IRON, 7)
        x, y = 48.0, -44.0
        scene.thing(3, 2)
        scene.turned((x, y, 0), [(3.6, 0), (3.6, 6.0), (3.0, 6.6), (2.6, 6.6)], "4d7aa0", 22)
        scene.tube([(x + 3.2, y, 1.6), (x + 8.0, y - 0.6, 7.4)], [0.8, 0.55], "4d7aa0", 8)
        scene.ball((x + 8.3, y - 0.6, 7.7), (1.3, 1.3, 0.9), "456d8f", around=12, down=8)
        scene.tube([(x - 3.2, y, 1.6), (x - 5.6, y, 5.2), (x - 2.4, y, 9.6), (x + 1.4, y, 6.8)], 0.42, "4d7aa0", 7)
