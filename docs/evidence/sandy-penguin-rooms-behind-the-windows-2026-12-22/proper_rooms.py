"""Models whole rooms behind the houses' windows, and renders what one happens to see of them from the street.

Run by Blender, with no window and nothing installed beside it, from the root of the repository:

    blender --background --factory-startup --threads 8 --python-exit-code 1 \
        --python proper_rooms.py -- --out DIR [--only NAME ...] [--down N] [--windows] [--bars] [--samples N] [--card]

A room has its size, its floor, its walls, a ceiling, a door and its furniture where it stands in life, at true size: one
unit is 4 cm. Nothing is moved, turned, enlarged or lit for the window's sake. The window, its stone, its sashes, the
camera and the day are those of the family (`azure-lynx-all-the-fronts-2026-12-19`), and into the room one looks by fewer
degrees, as `kit.PartWithRoom` has it. For each window DIR gets window_lit_NAME.png and window_dark_NAME.png at the game's
size, a room's second window as NAME_other, and for each room room_NAME.png, the same model with its lamps on, seen with
the front wall, its curtains and the ceiling taken away; room_NAME.json says where on that picture the window's opening is.
"""

import argparse
import json
import math
import sys
from pathlib import Path

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent / "sandy-penguin-the-fronts-as-pictures-2026-12-22")]

import missing  # noqa: E402, F401  (it adds the folders of the models)

import bpy  # noqa: E402
import drawing  # noqa: E402
import houses  # noqa: E402
import kit  # noqa: E402
import make  # noqa: E402
import numpy as np  # noqa: E402
from bpy_extras.object_utils import world_to_camera_view  # noqa: E402
from drawing import EDGE, FINE, blend, save  # noqa: E402
from fronts import BAY, BRASS, BRASS_DARK, TAU, WOOD, WOOD_DARK, WOOD_LIGHT, across, boards, tiles  # noqa: E402
from mathutils import Vector  # noqa: E402

WHITE, SCREEN = (1.03, 1.02, 0.93), (0.80, 0.97, 1.20)  # what a bathroom's lamp and a television do to a color
INSIDE = 5.5  # where the room begins behind the wall's face
CEILING = 75.0  # three meters
ENAMEL, STEEL, MILK = "e6e4dc", "a9adae", "8d8a80"


class Bare(houses.Window):
    """The room's other window, a bay further on."""

    def room(self):
        pass


class Room(houses.Window):
    """A window with a whole room behind it. x runs from the window's middle, y from the wall's face into the house, and
    heights over the room's floor."""

    WEST, EAST, BACK = -31.0, 31.0, 95.0
    OTHER = 0  # how far off the room's other window is
    SKIRTING = 4.0
    LIGHT = None

    def __init__(self, scene, lit, barred=False):
        self.on, self.unseen, self.within_it = lit, set(), set()
        super().__init__(scene, make.MIDDLE, 1, "lit room", None, barred)
        if self.OTHER:
            first = scene.now + 1
            Bare(scene, make.MIDDLE + self.OTHER, 1, "lit room", None, barred)
            scene.dx, hung = make.MIDDLE + self.OTHER, scene.now + 1
            self.at_the_window()
            scene.dx = 0.0
            self.unseen.update(range(first, scene.now + 1))
            self.within_it.update(range(hung, scene.now + 1))

    def room(self):
        self.unseen.update(range(1, self.scene.now + 1))  # the stone and the sashes
        begun = self.scene.now + 1
        self.furnish()
        first = self.scene.now + 1
        self.at_the_window()
        self.unseen.update(range(first, self.scene.now + 1))
        self.within_it.update(range(begun, self.scene.now + 1))

    def at_the_window(self):
        """What hangs at each window of the room."""

    # ------------------------------------------------ shapes ---

    def box(self, x, y, z, color, cut=0.3, line=(3, 2), kind="solid"):
        """A box between two values of each of x, y and the height."""
        if line:
            self.scene.thing(*line)
        low, high = ((x[k], y[k], self.level + z[k]) for k in (0, 1))
        self.scene.box(low, high, color, cut, kind)

    def tube(self, path, radius, color, line=(2, 1), sides=10):
        self.scene.thing(*line)
        self.scene.tube([(x, y, self.level + z) for x, y, z in path], radius, color, sides)

    def turned(self, x, y, z, profile, color, line=(2, 1), kind="solid", squash=1.0):
        self.scene.thing(*line)
        self.scene.turned((x, y, self.level + z), profile, color, 24, kind=kind, squash=squash)

    def lamp(self, x, y, z, power, size=2.0):
        if self.on:
            self.scene.lamp((x, y, self.level + z), power, size)

    def glowing(self, x, y, z, profile, color):
        """The glass of a lamp, or its shade."""
        self.turned(x, y, z, profile, color if self.on else MILK, kind="glow" if self.on else "solid")

    # ------------------------------------------------ the shell ---

    def shell(self, walls, floor, door, trim="d9d2c2", hall=None):
        """Floor, three walls, ceiling, their skirting, and a doorway in the back wall from `door[0]` to `door[1]`. `hall`
        is the light in the hallway behind it; with none the door is shut. Each wall is a thing of its own, so that a line
        runs where two of them meet, as one runs along the skirting."""
        scene, west, east, back, (a, b) = self.scene, self.WEST, self.EAST, self.BACK, door
        high = 51.0
        near, top, floor_at = INSIDE - 0.7, self.level + CEILING, self.level - 1.0
        for x in (west, east):
            scene.thing(3, 4)
            scene.box((x - (x < 0) * 1.0, near, floor_at), (x + (x > 0) * 1.0, back + 1, top), walls)
        scene.thing(3, 4)
        for p, q, low in ((west - 1, a, 0.0), (b, east + 1, 0.0), (a, b, high)):
            scene.box((p, back, floor_at if not low else self.level + low), (q, back + 3, top), walls)
        scene.thing(3, 2)
        self.unseen.add(scene.now)
        scene.box((west - 1, near, top), (east + 1, back + 3, top + 1), "e8e3d6")
        scene.thing(2, 4)
        self.floor = scene.now
        scene.box((west - 1, near, self.level - 2), (east + 1, back + 30, floor_at), WOOD_DARK)
        floor(west, east, INSIDE - 0.4, back, self.level)(scene)
        scene.thing(2, 4)
        for x in (west, east - 0.8):
            scene.box((x, near, self.level), (x + 0.8, back, self.level + self.SKIRTING), trim, 0.2)
        for p, q in ((west, a - 2.4), (b + 2.4, east)):
            scene.box((p, back - 0.8, self.level), (q, back, self.level + self.SKIRTING), trim, 0.2)
        scene.thing(3, 2)
        scene.frame(
            a - 2.4, b + 2.4, self.level, self.level + high + 2.4, back - 0.9, back + 3, (2.4, 2.4, 0, 2.4), trim
        )
        if hall is None:
            self.leaf_shut(a, b, high, trim)
            return
        # The hallway, across the house, and the leaf that stands open into the room.
        scene.thing(3, 2)
        paper, far, top = blend(walls, "5c5146", 0.75), back + 28, self.level + 60.0
        scene.box((a - 30, far, floor_at), (b + 30, far + 1, top), paper)
        scene.box((a - 30, back + 3, top), (b + 30, far, top + 1), paper)
        for x in (a - 30, b + 30):
            scene.box((x, back + 3, floor_at), (x + 1, far, top), paper)
        boards(a - 30, b + 30, back, far, self.level)(scene)
        self.box((a - 1.6, a), (back - (b - a), back - 0.4), (0.3, high - 0.3), trim)
        self.box((a - 0.0, a + 1.2), (back - (b - a) + 1.4, back - (b - a) + 2.6), (24, 25.2), BRASS, 0.3, (1, 1))
        if hall:
            self.lamp((a + b) / 2, back + 15, 56, hall)

    def leaf_shut(self, a, b, high, paint):
        """A door with four panels, shut."""
        scene, y = self.scene, self.BACK
        self.box((a, b), (y - 0.3, y + 3), (-0.6, 0.5), "a9a596", 0.1, (1, 1))
        scene.thing(2, 2)
        scene.box((a, y + 0.6, self.level + 0.4), (b, y + 2.4, self.level + high), blend(paint, "ffffff", 0.2))
        middle = (a + b) / 2
        for p, q in ((a + 2.4, middle - 1.0), (middle + 1.0, b - 2.4)):
            for low, top in ((4.0, 21.0), (25.0, high - 3.0)):
                scene.thing(1, 1)
                scene.raised(p, q, self.level + low, self.level + top, y + 0.6, 0.5, 0.8, blend(paint, "6d7673", 0.22))
        scene.thing(1, 1)
        scene.ball((b - 1.6, y - 0.4, self.level + 23.5), (0.8, 0.8, 0.8), BRASS, around=12, down=8)

    # ------------------------------------------------ what more than one room has ---

    def boarding(self, x0, x1, high, paint, cap):
        """Upright boards along the back wall from its skirting to the height `high`, and the rail that ends them."""
        y, n = self.BACK, max(1, round((x1 - x0) / 4.4))
        for k in range(n):
            a, b = (x0 + (x1 - x0) * j / n for j in (k, k + 1))
            self.box((a, b), (y - 0.5, y), (self.SKIRTING, high), paint, 0.15, (0, 1))
        self.box((x0, x1), (y - 1.3, y), (high, high + 1.6), cap, 0.3, (2, 2))

    def picture(self, x, z, frame, paper, *fields):
        """A framed picture on the back wall. Each of `fields` is a flat of color in it, as shares of its width and its
        height."""
        y, (x0, x1), (z0, z1) = self.BACK, x, z
        self.box(x, (y - 1.2, y - 0.2), z, frame, 0.3, (3, 2))
        self.box((x0 + 1.4, x1 - 1.4), (y - 1.35, y - 1.1), (z0 + 1.4, z1 - 1.4), paper, 0, (0, 1))
        wide, high = x1 - x0 - 2.8, z1 - z0 - 2.8
        for n, ((a, b), (c, d), color) in enumerate(fields):
            where = (x0 + 1.4 + a * wide, x0 + 1.4 + b * wide), (z0 + 1.4 + c * high, z0 + 1.4 + d * high)
            self.box(where[0], (y - 1.45 - 0.05 * n, y - 1.2), where[1], color, 0, (0, 0))

    def bookcase(self, x0, x1, rows, middle=None):
        """Shelves of books at the back wall."""
        back, colors = self.BACK, ("7d5a4a", "4f6b5c", "46586b", "a08a54", "6f5a50", "8a7a62", "b8ac90")
        posts, high = (x0, x1) if middle is None else (x0, middle, x1), 1.6 + 9.6 * rows
        for x in posts:
            self.box((x - 0.5, x + 0.5), (back - 7.4, back), (0, high), WOOD_DARK, 0.1, (2, 1))
        for row in range(rows + 1):
            z = 1.6 + 9.6 * row
            self.box((x0, x1), (back - 7.4, back), (z - 1.0, z), WOOD_DARK, 0.1, (2, 1))
            x, k = x0 + 0.8, row * 3
            while row < rows and x < x1 - 3.0:
                wide, tall = 1.2 + 0.31 * (k * 7 % 4), 5.8 + 0.5 * (k * 5 % 5)
                if k % 11 != 10 and not (middle is not None and x < middle + 0.6 < x + wide + 0.6):
                    self.box((x, x + wide), (back - 6.4, back - 1), (z, z + tall), colors[k * 3 % 7], 0.1, (1, 1))
                x, k = x + wide + 0.12, k + 1

    def radiator(self):
        """Ribs of iron under the window."""
        for k in range(12):
            x = -12.0 + 2.05 * k
            self.box((x, x + 1.6), (6.8, 10.4), (2.6, 16.5), "cfcabb", 0.6, (1, 1))

    def stool(self):
        """The board under the window, inside."""
        half, z = self.WIDE / 2, self.z0 - self.level
        self.box((-half - 2, half + 2), (5.4, 8.6), (z - 1.2, z - 0.1), "d9d2c2", 0.3)

    def drape(self, side, color, wide, foot):
        """A curtain of cloth pushed to one side of the window, hanging straight from its rod to the height `foot`."""
        half, rod = self.WIDE / 2, self.z1 + 1.8

        def cloth(u, v):
            x = side * (half + 6.0) - side * wide * u * (0.94 + 0.06 * v)
            return (x, 9.6 + 1.1 * math.sin(TAU * u * 5.0 + side), rod + (self.level + foot - rod) * v)

        self.scene.thing(3, 2)
        self.scene.sheet(60, 20, cloth, color)

    def curtains(self, color, wide=9.5, foot=20.5):
        half, z = self.WIDE / 2 + 7.5, self.z1 + 1.8 - self.level
        self.tube([(-half, 9.6, z), (half, 9.6, z)], 0.5, BRASS_DARK)
        for side in (-1, 1):
            self.drape(side, color, wide, foot)

    def chair(self, x, y, turn, paint):
        """A wooden kitchen chair, 45 cm wide, whose sitter looks along `turn`, an angle from east."""
        scene, since = self.scene, len(self.scene.lines)
        self.box((x - 5.2, x + 5.2), (y - 5.4, y + 5.4), (10.6, 11.6), paint, 0.4)
        for a in (-4.4, 4.4):
            for b in (-4.6, 4.6):
                self.tube([(x + a, y + b, 0), (x + a * 0.94, y + b * 0.94, 10.8)], 0.55, paint, (1, 1), 8)
            self.tube([(x - 4.6, y + a, 11), (x - 6.0, y + a, 22)], 0.55, paint, (1, 1), 8)
        for b in (-2.2, 0.0, 2.2):
            self.tube([(x - 4.7, y + b, 11), (x - 5.8, y + b, 20.5)], 0.35, paint, (1, 1), 6)
        self.box((x - 6.6, x - 5.4), (y - 5.0, y + 5.0), (19.5, 22.5), paint, 0.3, (2, 1))
        kit.swung(scene, since, (x + scene.dx, y), turn)

    def table(self, x, y, high, wood, thick=1.2):
        """A table between two values of x and of y, on four legs."""
        for p in (x[0] + 1.6, x[1] - 1.6):
            for q in (y[0] + 1.6, y[1] - 1.6):
                self.box((p - 0.8, p + 0.8), (q - 0.8, q + 0.8), (0, high - thick), wood, 0.2, (2, 1))
        self.box((x[0] + 1, x[1] - 1), (y[0] + 1, y[1] - 1), (high - thick - 2.4, high - thick), wood, 0.1, (1, 1))
        self.box(x, y, (high - thick, high), blend(wood, "ffffff", 0.1), 0.3)

    def rug(self, x, y, field, border):
        self.box(x, y, (0.0, 0.35), border, 0.1, (2, 1))
        self.box((x[0] + 2.4, x[1] - 2.4), (y[0] + 2.4, y[1] - 2.4), (0.3, 0.42), field, 0, (1, 0))

    def ceiling_lamp(self, x, y, power, shade="f3e3b8"):
        """A globe of milk glass under the ceiling."""
        self.turned(x, y, CEILING - 2.6, [(1.6, 0), (3.0, 1.6), (3.0, 2.6)], BRASS_DARK)
        globe = [(4.2 * math.sin(math.pi * k / 10), -4.2 * math.cos(math.pi * k / 10)) for k in range(1, 10)]
        self.glowing(x, y, CEILING - 6.4, globe, shade)
        self.lamp(x, y, CEILING - 7.5, power, 4.0)


class Kitchen(Room):
    """A bay wide and 3.6 m deep. The sink is under the window, where the pipes come up, and the counter goes on along the
    east wall past the stove to the refrigerator; a small table for two stands at the west wall."""

    TOP, FRONT, CUPBOARD = 22.5, 21.0, "8fa5a0"

    def furnish(self):
        floor = lambda *where: tiles(*where, 7.75, ("d8d2c0", "8d9a94"))  # noqa: E731
        self.shell("d9d0b0", floor, (-28.0, -7.0), "e6e0cf", hall=0.0)
        west, east = self.WEST, self.EAST
        self.boarding(-4.6, east, 25.0, self.CUPBOARD, "e6e0cf")
        self.beside_the_door()
        self.counters()
        self.sink()
        # The stove, 60 cm wide, its hood, and the refrigerator behind it.
        self.box((14.6, east), (39.0, 54.0), (0, 22.6), ENAMEL, 0.4)
        self.box((14.2, 14.8), (41.0, 52.0), (4.0, 14.0), "4a4d50", 0.2, (1, 1))
        self.tube([(13.7, 41, 16.2), (13.7, 52, 16.2)], 0.35, STEEL, (1, 1), 8)
        self.box((15.6, east - 2), (40.0, 53.0), (22.6, 22.9), "55585a", 0.1, (1, 1))
        for x in (19.0, 26.0):
            for y in (43.2, 49.8):
                self.turned(x, y, 22.9, [(2.3, 0), (2.3, 0.5), (1.5, 0.5)], "3a3c3e", (1, 1))
        self.turned(26.0, 49.8, 23.4, [(2.2, 0), (2.8, 1.0), (2.6, 3.4), (1.2, 4.4), (0.5, 5.0)], "5f7f8d", (2, 1))
        self.hood(39.0, 54.0)
        self.box((12.6, east), (72.0, 90.0), (0.6, 44.0), "e3dfd2", 1.0)
        self.box((12.2, 12.7), (72.4, 89.6), (31.4, 32.0), "8f8c82", 0, (1, 1))
        for low, high in ((22, 30), (33.4, 39)):
            self.tube([(11.6, 74.4, low), (11.6, 74.4, high)], 0.45, STEEL, (1, 1), 8)
        # The table at the west wall, 60 by 80 cm, and its two chairs.
        self.table((west + 0.6, west + 16.4), (42.0, 62.0), 18.6, WOOD_LIGHT)
        self.turned(west + 6.0, 47.0, 18.6, [(1.0, 0), (1.5, 0.6), (1.4, 2.8), (1.1, 2.8)], "7f9cab", (1, 1))
        self.chair(west + 9.0, 34.0, math.pi / 2, WOOD)
        self.chair(west + 9.0, 70.0, -math.pi / 2, WOOD)
        self.ceiling_lamp(0.0, 50.0, 4.5)

    def beside_the_door(self):
        """The low cupboard between the door and the refrigerator, three tins on it, a calendar over it and a clock."""
        back = self.BACK
        self.box((-3.4, 10.6), (back - 10.0, back - 1.4), (1.6, 20.4), WOOD, 0.3)
        self.box((-4.0, 11.2), (back - 10.8, back - 1.4), (20.4, 21.6), WOOD_LIGHT, 0.3, (2, 1))
        for a in (-2.8, 3.9):
            self.box((a, a + 6.2), (back - 10.5, back - 10.0), (3.0, 19.4), blend(WOOD, "ffffff", 0.1), 0.2, (1, 1))
        for x, r, high in ((-0.6, 2.1, 7.4), (3.9, 1.8, 6.0), (7.8, 1.6, 4.8)):
            tin = [(r, 0), (r, high - 1.2), (r + 0.2, high - 1.2), (r + 0.2, high - 0.2), (0.5, high)]
            self.turned(x, back - 6.0, 21.6, tin, "f0ebdd", (2, 1))
        self.box((0.6, 8.6), (back - 0.5, back - 0.1), (30.0, 43.0), "f2efe6", 0, (2, 2))
        self.box((0.6, 8.6), (back - 0.6, back - 0.4), (36.6, 43.0), "6f93a0", 0, (0, 1))
        self.scene.thing(3, 2)
        self.scene.turned_out((3.6, back, self.level + 53.0), [(5.0, 0), (5.0, 1.4), (4.2, 1.6)], WOOD_DARK, 24)
        self.scene.thing(0, 0)
        self.scene.turned_out((3.6, back - 1.6, self.level + 53.0), [(4.2, 0), (4.2, 0.1)], "f2efe6", 24)

    def counters(self):
        east, west, top, front, paint = self.EAST, self.WEST, self.TOP, self.FRONT, self.CUPBOARD
        self.box((west, east), (INSIDE, front - 1), (2.4, 12), paint, 0)
        self.box((west, -9.5), (INSIDE, front - 1), (12, top - 1), paint, 0)
        self.box((9.5, east), (INSIDE, front - 1), (12, top - 1), paint, 0)
        self.box((west, east), (front - 1.2, front - 0.6), (2.4, top - 1), paint, 0)
        for k in range(4):  # the doors under it
            a = west + 1 + 11.2 * k
            self.box((a, a + 10.4), (front - 0.6, front), (3.2, top - 2), blend(paint, "ffffff", 0.12), 0.2, (1, 1))
        for y0, y1 in ((front - 1, 39.0), (54.0, 71.4)):  # along the east wall, before and after the stove
            self.box((east - 14.6, east), (y0, y1), (2.4, top - 1), paint, 0)
            self.box((east - 15.6, east), (y0, y1), (top - 1.2, top), "e2dbc8", 0.2, (2, 1))
            half = (y0 + y1) / 2
            for a, b in ((y0 + 1, half - 0.4), (half + 0.4, y1 - 1)):
                self.box((east - 15.2, east - 14.6), (a, b), (3.2, top - 2), blend(paint, "ffffff", 0.12), 0.2, (1, 1))
        for y0, y1 in ((12.0, 38.0), (55.0, 71.0)):  # the cupboards on the wall over it
            self.box((east - 8.2, east), (y0, y1), (36.0, 58.0), paint, 0.2)
            half = (y0 + y1) / 2
            for a, b in ((y0 + 0.5, half - 0.3), (half + 0.3, y1 - 0.5)):
                self.box((east - 8.8, east - 8.2), (a, b), (36.6, 57.4), blend(paint, "ffffff", 0.12), 0.2, (1, 1))
        for k in range(9):  # tiles on the wall between
            for z in (22.6, 27.0, 31.4):
                y = 21.5 + 5.6 * k
                self.box((east - 0.4, east), (y, y + 5.4), (z, z + 4.2), "e7e5da", 0.1, (0, 1))

    def sink(self):
        """A steel basin, 64 by 40 cm, let into the counter, its tap behind it, and the dishes left to dry beside it."""
        west, east, top, front, stone = self.WEST, self.EAST, self.TOP, self.FRONT, "e2dbc8"
        x0, x1, y0, y1 = -8.0, 8.0, 9.2, 19.0
        self.scene.thing(3, 2)
        for x, y in (((west, x0), (INSIDE, front)), ((x1, east), (INSIDE, front)), ((x0, x1), (INSIDE, y0)),
                     ((x0, x1), (y1, front))):  # fmt: skip
            self.box(x, y, (top - 1.2, top), stone, 0, None)
        self.scene.thing(2, 1)
        for x, y, z in (((x0, x1), (y0, y1), (top - 6, top - 5.6)), ((x0 - 0.4, x0), (y0, y1), (top - 6, top + 0.2)),
                        ((x1, x1 + 0.4), (y0, y1), (top - 6, top + 0.2)), ((x0, x1), (y0 - 0.4, y0), (top - 6, top + 0.2)),
                        ((x0, x1), (y1, y1 + 0.4), (top - 6, top + 0.2))):  # fmt: skip
            self.box(x, y, z, STEEL, 0, None)
        self.turned(0, 14.0, top - 5.6, [(1.1, 0), (1.1, 0.1)], "55585a", (1, 1))
        self.turned(0, 7.6, top, [(1.0, 0), (0.8, 1.2), (0.5, 1.6)], STEEL, (1, 1))
        neck = [
            (0, 7.6 + 2.6 * (1 - math.cos(a)), top + 6.4 + 2.6 * math.sin(a))
            for a in (math.pi * k / 8 for k in range(9))
        ]
        self.tube([(0, 7.6, top + 1), *neck, (0, 12.8, top + 5.0)], 0.5, STEEL, (2, 1))
        for side in (-1, 1):
            self.tube(
                [(side * 2.6, 7.6, top), (side * 2.6, 7.6, top + 1.4), (side * 3.8, 8.0, top + 1.8)],
                0.4,
                STEEL,
                (1, 1),
                8,
            )
        self.box((10.4, 21.6), (9.0, 19.2), (top, top + 0.5), "b9bdb6", 0.1, (2, 1))  # the rack
        for k in range(4):
            x = 12.2 + 2.2 * k
            self.scene.thing(1, 1)
            self.scene.ball((x, 14.0, self.level + top + 3.8), (0.4, 3.4, 3.4), "eeeae0", around=18, down=12)
        self.turned(-10.6, 8.4, top, [(0.9, 0), (0.9, 3.2), (0.4, 3.8), (0.4, 4.6)], "9dbb8c", (1, 1))  # the soap

    def hood(self, y0, y1):
        x, scene = self.EAST, self.scene
        scene.thing(3, 2)
        ring = [(x - 12, y0, 42), (x, y0, 42), (x, y1, 42), (x - 12, y1, 42)]
        head = [(x - 6, y0 + 4, 50), (x, y0 + 4, 50), (x, y1 - 4, 50), (x - 6, y1 - 4, 50)]
        faces = [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
        scene.add([(p, q, self.level + z) for p, q, z in ring + head], faces, STEEL)
        self.box((x - 6, x), (y0 + 4, y1 - 4), (50, CEILING), STEEL, 0.1)


class Bathroom(Room):
    """A bay wide and 2.8 m deep: the tub along the west wall, the toilet and the sink on the east one with its mirror and
    the lamp over it. The lower sash has frosted glass."""

    BACK, LIGHT = 76.0, WHITE

    def furnish(self):
        floor = lambda *where: tiles(*where, 3.9, ("dfe2df", "c3cccb"))  # noqa: E731
        self.shell("9fb9bd", floor, (-26.0, -6.0), "e3e3de")
        west, east, back = self.WEST, self.EAST, self.BACK
        for z in range(5):  # white tiles all round, 1.3 m high, and the band of darker ones that ends them
            low = self.SKIRTING + 5.6 * z
            for x in (west, east - 0.3):
                for j in range(12):
                    y = INSIDE + 5.9 * j
                    self.box((x, x + 0.3), (y, min(y + 5.75, back)), (low, low + 5.45), "e9ecea", 0, (0, 1))
            for a, b in ((west, -28.4), *((-3.6 + 5.8 * k, min(2.05 + 5.8 * k, east)) for k in range(6))):
                self.box((a, b), (back - 0.3, back), (low, low + 5.45), "e9ecea", 0, (0, 1))
        band = (self.SKIRTING + 28.0, self.SKIRTING + 29.6)
        for x in (west, east - 0.6):
            self.box((x, x + 0.6), (INSIDE, back), band, "47656c", 0.1, (2, 1))
        for a, b in ((west, -28.4), (-3.6, east)):
            self.box((a, b), (back - 0.6, back), band, "47656c", 0.1, (2, 1))
        self.tub()
        self.toilet()
        self.basin()
        self.box((-11.0, 3.0), (26.0, 46.0), (0, 0.6), "8fb0b4", 0.2, (2, 1))  # the mat before the tub
        self.towels()
        self.frosted()

    def towels(self):
        """Two on their rail on the back wall, a step from the sink."""
        y = self.BACK - 2.6
        self.tube([(-0.6, self.BACK, 29), (-0.6, y, 29), (18.6, y, 29), (18.6, self.BACK, 29)], 0.45, STEEL)
        for (a, b), foot, color in (((0.8, 8.2), 11.0, "4f8088"), ((10.0, 17.4), 14.0, "c3ae88")):
            self.box((a, b), (y - 0.9, y - 0.35), (foot, 29.7), color, 0.3, (2, 2))
            self.box((a, b), (y + 0.35, y + 0.9), (foot + 4, 29.7), color, 0.3, (1, 1))
            self.box((a, b), (y - 0.9, y + 0.9), (29.2, 30.0), color, 0.3, None)

    def tub(self):
        west, white, high = self.WEST, "eceeea", 14.0
        x0, x1, y0, y1 = west + 0.3, west + 18.3, 6.4, 48.0
        self.scene.thing(3, 2)
        for x, y, z in (((x0, x1), (y0, y1), (0, 3.4)), ((x0, x0 + 2), (y0, y1), (3.4, high)), ((x1 - 2, x1), (y0, y1), (3.4, high)),
                        ((x0, x1), (y0, y0 + 3), (3.4, high)), ((x0, x1), (y1 - 2.4, y1), (3.4, high))):  # fmt: skip
            self.box(x, y, z, white, 0.0, None)
        self.tube([(x0 + 8, y1 + 0.2, 20), (x0 + 8, y1 - 5, 20), (x0 + 8, y1 - 5, 18.6)], 0.6, STEEL)
        self.box((x0, x1), (y1, y1 + 1.4), (0, 48), "e9ecea", 0.1)  # the short wall its pipes are in
        self.tube([(x1 - 1, INSIDE, 50), (x1 - 1, y1 + 1, 50)], 0.45, STEEL)  # the rod, the curtain pushed to its end

        def cloth(u, v):
            return (x1 - 1 + 1.2 * math.sin(TAU * 6 * u), y1 - 0.6 - 9 * u, self.level + 49.6 - 41 * v)

        self.scene.thing(3, 2)
        self.scene.sheet(80, 12, cloth, "dfe7e6")

    def toilet(self):
        east, white = self.EAST, "eceeea"
        self.box((east - 5.6, east - 0.4), (17.0, 27.0), (15.0, 30.0), white, 0.6)
        self.turned(east - 11.4, 22.0, 0, [(3.2, 0), (2.8, 5), (4.4, 8.6), (4.7, 10)], white, (3, 2))
        self.turned(east - 11.4, 22.0, 10.0, [(4.9, 0), (4.9, 0.9), (4.2, 1.2)], "f4f5f2", (2, 1))
        self.box((east - 9, east - 5), (19, 25), (0, 10), white, 0.5)

    def basin(self):
        """The sink, its mirror with the lamp over it."""
        east, white = self.EAST, "eceeea"
        self.turned(east - 5.6, 50.0, 0, [(2.2, 0), (1.6, 6), (1.6, 17)], white, (3, 2))
        self.scene.thing(3, 2)
        self.box((east - 11.6, east - 0.4), (43.0, 57.0), (17.0, 21.4), white, 1.0, None)
        self.turned(east - 6.4, 50.0, 21.2, [(4.4, 0), (4.4, 0.3)], "c9d2d2", (1, 1))
        self.tube([(east - 1.6, 50, 21.4), (east - 1.6, 50, 24), (east - 4.4, 50, 24)], 0.45, STEEL, (1, 1))
        self.box((east - 1.2, east - 0.3), (43.0, 57.0), (29.0, 48.0), "a9c0c6", 0.2)
        self.box((east - 1.6, east - 0.2), (42.0, 58.0), (27.6, 28.6), STEEL, 0.2, (1, 1))
        self.turned(east - 2.6, 47.5, 28.6, [(0.8, 0), (0.9, 2.4)], "8fb0b4", (1, 1))
        self.box((east - 1.6, east - 0.3), (45.0, 55.0), (50.0, 52.4), STEEL, 0.2, (1, 1))
        color = "fbfaf0" if self.on else MILK
        self.box(
            (east - 3.6, east - 1.6), (45.4, 54.6), (50.2, 52.2), color, 0.5, (2, 1), "glow" if self.on else "solid"
        )
        self.lamp(east - 6.0, 50.0, 51.0, 7.0, 3.0)

    def frosted(self):
        """The glass of the lower sash. It lets nearly all light through and gives little of the day back, so with no lamp
        behind it, it is a dim gray, and a picture's thing has one color: hence two."""
        half, middle = self.WIDE / 2 - 2.4, (self.z0 + self.z1) / 2 - self.level
        self.scene.thing(0, 0)
        self.unseen.add(self.scene.now)
        z = (self.z0 - self.level + 1.4, middle - 0.4)
        self.box((-half, half), (4.62, 4.8), z, "e2ebea" if self.on else "82929a", 0, None, "shade")


class LivingRoom(Room):
    """Two bays wide and 4.1 m deep. The sofa stands at the west wall and looks across the room at the television on its
    chest at the east one; between them a rug and a low table. The television alone is on."""

    EAST, BACK, OTHER, LIGHT = 95.0, 108.0, 64, SCREEN

    def furnish(self):
        self.shell("8f9d8a", lambda *where: boards(*where), (62.0, 84.0), hall=0.0)
        west, east = self.WEST, self.EAST
        self.sofa()
        self.rug((-14.0, 46.0), (33.0, 83.0), "b0a894", "857b68")
        # The low table 45 cm before the sofa, 1.1 m by 55 cm.
        self.table((3.0, 17.0), (44.0, 71.0), 10.4, WOOD)
        self.box((5.0, 11.0), (50.0, 58.0), (10.4, 10.9), "b9b7a4", 0.1, (1, 1))
        self.turned(13.2, 63.0, 10.4, [(1.0, 0), (1.1, 2.4), (0.8, 2.4)], "d9d4c4", (1, 1))
        # The television, 1.1 m wide, on a chest at the east wall.
        self.box((east - 11, east - 0.6), (36.0, 78.0), (1.6, 13.0), WOOD, 0.4)
        for a in (37.0, 57.4):
            self.box((east - 11.5, east - 11), (a, a + 19.6), (3.0, 12.0), blend(WOOD, "ffffff", 0.08), 0.2, (1, 1))
        self.box((east - 7.4, east - 4.0), (50, 64), (13.0, 14.2), "2e3033", 0.3, (1, 1))
        self.box((east - 6.6, east - 5.2), (43.0, 71.0), (14.2, 30.6), "2e3033", 0.3)
        screen = "b4d2ea" if self.on else "2f363b"
        self.box(
            (east - 6.8, east - 6.5), (43.9, 70.1), (15.1, 29.8), screen, 0, (0, 0), "glow" if self.on else "solid"
        )
        for a in (49.0, 57.0, 65.0):
            self.lamp(east - 10.0, a, 22.0, 7.0, 5.0)
        # Shelves at the back wall, a picture over the sofa, a floor lamp in the corner behind it, which is off.
        self.bookcase(2.0, 34.0, 5, 18.0)
        # A wide picture between them and the lamp, and a small one by the door.
        hills = ((0.0, 1.0), (0.0, 0.42), "5e7360"), ((0.35, 1.0), (0.42, 0.6), "7f9180")
        self.picture((-19.0, -1.0), (24.0, 41.0), WOOD_DARK, "d9d6c6", *hills)
        self.picture((42.0, 55.0), (27.0, 44.0), WOOD_DARK, "ddd8c8", ((0.25, 0.75), (0.2, 0.8), "7d6a5c"))
        self.box((west, west + 0.9), (44.0, 70.0), (34.0, 50.0), WOOD_DARK, 0.2)
        self.box((west + 0.9, west + 1.1), (45.4, 68.6), (35.4, 48.6), "a9b7a8", 0, (0, 0))
        self.box((west + 0.9, west + 1.2), (45.4, 68.6), (35.4, 40.6), "6f8468", 0, (0, 0))
        self.turned(west + 9, 97, 0, [(4.4, 0), (4.2, 0.8), (0.7, 1.4), (0.5, 36)], BRASS_DARK)
        self.turned(west + 9, 97, 35, [(6.0, 0), (4.0, 8.0)], "d9cdb0")
        self.radiator()
        self.stool()

    def sofa(self):
        """Two meters and ten long, 88 cm deep, with two cushions to sit on."""
        west, blue = self.WEST + 0.8, "5c7690"
        y0, y1, soft = 30.0, 84.0, blend(blue, "ffffff", 0.14)
        self.box((west, west + 21), (y0 + 1, y1 - 1), (2.0, 7.6), blend(blue, "000000", 0.15), 0.5)
        self.box((west, west + 6.4), (y0 + 1, y1 - 1), (7.0, 21.0), blue, 1.6)
        for a, b in ((y0, y0 + 5.4), (y1 - 5.4, y1)):
            self.box((west, west + 21.6), (a, b), (2.0, 15.4), blue, 1.5)
        middle = (y0 + y1) / 2
        for a, b in ((y0 + 5.6, middle - 0.1), (middle + 0.1, y1 - 5.6)):
            self.box((west + 6.0, west + 22.0), (a, b), (7.4, 11.2), soft, 1.2)
            self.box((west + 5.0, west + 9.0), (a + 0.6, b - 0.6), (11.0, 21.6), soft, 1.6)
        self.box((west + 8.6, west + 12.4), (y1 - 16.4, y1 - 6.6), (11.2, 20.0), "c2b48e", 1.6)

    def at_the_window(self):
        self.curtains("c9c1ae")


class Bedroom(Room):
    """Two bays wide and 3.6 m deep. The bed's head is at the east wall, a small table with a lamp on either side of it, the
    wardrobe stands opposite and a chest of drawers at the back wall. The lamp nearer to the window is on."""

    WEST, OTHER = -95.0, -64

    def furnish(self):
        self.shell("a9b4bd", lambda *where: boards(*where), (-88.0, -67.0), hall=0.0)
        west, east, back = self.WEST, self.EAST, self.BACK
        self.rug((-34.0, 4.0), (26.0, 84.0), "b3a88f", "8c8370")
        self.bed()
        for y0, on in ((22.6, True), (75.4, False)):  # the two small tables
            self.box((east - 11, east - 0.6), (y0, y0 + 11), (1.6, 13.4), WOOD, 0.3)
            self.box((east - 11.5, east - 11), (y0 + 1, y0 + 10), (7.6, 12.4), blend(WOOD, "ffffff", 0.1), 0.2, (1, 1))
            x, y = east - 6, y0 + 5.5
            self.turned(x, y, 13.4, [(2.0, 0), (2.2, 1.4), (1.0, 4.6), (0.4, 6.0)], "8fa3a6")
            shade = [(4.0, 0), (2.6, 5.4)]
            if on:
                self.glowing(x, y, 18.6, shade, "f2d8a0")
                self.lamp(x, y, 21.0, 13.0, 2.4)
            else:
                self.turned(x, y, 18.6, shade, MILK)
        # The wardrobe, 1.6 m wide, and the chest of drawers.
        self.box((west + 0.6, west + 15), (24.0, 64.0), (2.0, 54.0), WOOD_LIGHT, 0.5)
        self.box((west + 0.6, west + 16), (23.4, 64.6), (54.0, 55.6), WOOD, 0.3)
        for a in (25.0, 44.4):
            self.box(
                (west + 15, west + 15.6), (a, a + 18.6), (4.0, 52.0), blend(WOOD_LIGHT, "ffffff", 0.12), 0.3, (1, 1)
            )
        self.box((-61, -29), (back - 12, back - 0.9), (1.6, 21.0), WOOD, 0.4)
        for z in (3.0, 9.0, 15.0):
            for a in (-60.0, -44.6):
                self.box((a, a + 14.6), (back - 12.5, back - 12), (z, z + 5.4), blend(WOOD, "ffffff", 0.1), 0.2, (1, 1))
        self.box((-55, -35), (back - 1.4, back - 0.4), (26, 50), WOOD_DARK, 0.3)
        self.box((-54, -36), (back - 1.6, back - 1.3), (27, 49), "a9c0c6", 0, (0, 0))
        # Behind the bed a low case of books, and a picture over it.
        self.bookcase(-16.0, -1.0, 2)
        shore = ((0.0, 1.0), (0.0, 0.3), "8a8f78"), ((0.0, 1.0), (0.3, 0.62), "5f7f8d")
        self.picture((-15.0, -2.0), (25.4, 41.0), WOOD_DARK, "dfdccd", *shore)
        self.radiator()
        self.stool()

    def bed(self):
        """1.5 by 2 m, the blanket turned back below the pillows, a quilt over its foot."""
        east, (y0, y1), blue = self.EAST, (36.0, 73.0), "6f87a3"
        self.box((east - 2.6, east - 0.6), (y0 - 1, y1 + 1), (0, 27.0), WOOD, 0.6)
        self.box((east - 52, east - 2), (y0, y1), (3.0, 7.0), WOOD, 0.4)
        self.box((east - 51, east - 2.6), (y0 + 0.5, y1 - 0.5), (7.0, 13.0), "e6e1d4", 1.2)
        for a in (y0 + 2, y0 + 19.6):
            self.box((east - 13.6, east - 3.2), (a, a + 15.4), (12.4, 16.6), "f1eee6", 1.9)
        self.box((east - 51.6, east - 20), (y0 - 0.4, y1 + 0.4), (5.4, 14.0), blue, 1.3)
        self.box((east - 21, east - 15.6), (y0 - 0.5, y1 + 0.5), (6.0, 14.5), "e9e5da", 1.2)
        self.box((east - 52.2, east - 36), (y0 - 0.9, y1 + 0.9), (4.6, 14.7), "c3b795", 1.2)

    def at_the_window(self):
        self.curtains("b9a99a")


ROOMS = {"kitchen": Kitchen, "bathroom": Bathroom, "living": LivingRoom, "bedroom": Bedroom}


def built(kind, lit, kept, barred=False):
    """The scene of a room, its windows `barred` on a ground floor; `kept` gets the room itself."""
    holes = [Room.hole(make.MIDDLE + off, 1) for off in {0, kind.OTHER}]

    def build(scene):
        kept.append(kind(scene, lit, barred))

    return kit.standing(build, BAY, 240, holes)


class Opened(kit.Rendered):
    """A room seen from before its house through an ordinary lens, its front wall with its windows and curtains, and its
    ceiling, there for the light and not for the eye."""

    def __init__(self, scene, room, size, scratch):
        self.room = room
        super().__init__(scene, across(), 0, 0, size, scratch)
        for made in self.objects:
            hidden = made["kind"] in ("wall", "ground", "far", "glass") or made.pass_index in room.unseen
            made.visible_camera = not hidden

    def _camera(self):
        super()._camera()
        room, camera = self.room, bpy.context.scene.camera
        wide = room.EAST - room.WEST
        middle = make.MIDDLE + (room.WEST + room.EAST) / 2
        reach = 1.2 * max(wide, 96.0)
        camera.location = (middle, INSIDE - reach, room.level + 84.0)
        look = Vector((middle, INSIDE + 0.36 * (room.BACK - INSIDE), room.level + 27.0)) - camera.location
        camera.rotation_euler = look.to_track_quat("-Z", "Y").to_euler()
        camera.data.type, camera.data.angle, camera.data.clip_start = "PERSP", math.radians(58.0), 1.0

    def opening(self):
        """Where the window's opening is on the picture, in shares from its west and its upper edge."""
        bpy.context.view_layer.update()
        room, (wide, high), found = self.room, self.size, []
        half = room.WIDE / 2
        for x, z in ((-half, room.z0), (half, room.z0), (half, room.z1), (-half, room.z1)):
            at = world_to_camera_view(bpy.context.scene, bpy.context.scene.camera, Vector((make.MIDDLE + x, INSIDE, z)))
            found.append([(at.x * wide - EDGE) / (wide - 2 * EDGE), ((1 - at.y) * high - EDGE) / (high - 2 * EDGE)])
        return found

    def panes(self):
        wide, high = (side * FINE for side in self.size)
        return np.zeros((high, wide), bool), np.zeros((high, wide, 3))


WINDOWS = {
    name + end: (kind, off)
    for name, kind in ROOMS.items()
    for end, off in (("", 0), ("_other", kind.OTHER))
    if off or not end
}


def window(name, lit, barred, out, down, samples):
    """The picture of one window, its room seen by an eye that looks down by `down` degrees."""
    kind, off = WINDOWS[name]
    _west, foot, size = make.WINDOW

    def build():
        kept = []
        return built(kind, lit, kept, barred), kept[0]

    return kit.PartWithRoom(build, off, foot, size, out, samples, down).small


def opened(name, out, samples):
    """The whole room, and where its window is on that picture."""
    kept = []
    scene = built(ROOMS[name], True, kept)
    scene.lines[kept[0].floor] = (0, 4)  # at so flat a look its boards would be dotted with lines
    renders = Opened(scene, kept[0], (150, 112), out)
    return kit.RoomPicture(renders, samples).fine, renders.opening()


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--only", nargs="*", choices=sorted(WINDOWS), help="these windows and their rooms alone")
    parser.add_argument("--down", type=float, default=kit.INTO_ROOMS, help="how many degrees one looks down into a room")
    parser.add_argument("--windows", action="store_true", help="the windows alone, no room seen whole")
    parser.add_argument("--bars", action="store_true", help="each window behind a ground floor's bars too")
    parser.add_argument("--samples", type=int, default=48, help="rays of light to a fine pixel")
    parser.add_argument("--card", action="store_true", help="render on the graphics card, through CUDA")
    options = parser.parse_args(argv)
    kit.Rendered.CARD, out = options.card, options.out
    out.mkdir(parents=True, exist_ok=True)
    ordinary = drawing.WARM
    for name, (kind, _off) in WINDOWS.items():
        if options.only and name not in options.only:
            continue
        drawing.WARM = np.array(kind.LIGHT) if kind.LIGHT else ordinary
        for lit in (True, False):
            for barred in (False, True) if options.bars else (False,):
                small = window(name, lit, barred, out, options.down, options.samples)
                save(small, out / f"window_{'lit' if lit else 'dark'}_{name}{'_bars' if barred else ''}.png")
        if name in ROOMS and not options.windows:
            fine, where = opened(name, out, options.samples)
            save(fine, out / f"room_{name}.png")
            (out / f"room_{name}.json").write_text(json.dumps(where))
        print("made", name, flush=True)


if __name__ == "__main__":
    main()
