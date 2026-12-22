"""Renders the rooms behind the houses' windows: more kinds of room, several looks of each, and every look twice, with its
lamp on and with it off, so that a window keeps its room when the light goes.

Run by Blender, with no window and nothing installed beside it, from the root of the repository:

    blender --background --factory-startup --threads 8 --python-exit-code 1 \
        --python rooms.py -- --out DIR [--only NAME ...] [--samples N] [--card] [--moving] [--list]

The window, its stone, its sashes, its bars and the rooms the family had are those of
`azure-lynx-all-the-fronts-2026-12-19`, run from there and changed in nothing but the cloth of its drawn curtains. A dark
picture is the lit one's model with its lamps taken out, and where only a dark room was modelled its lit picture is that
model with a lamp at the ceiling, over what the window shows. DIR gets NAME.png at the game's size, on the canvas and with the ground point
of every other window. `--moving` renders the frames of the windows that move instead, for the clip alone.
"""

import argparse
import math
import random
import sys
from pathlib import Path

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent / "sandy-penguin-the-fronts-as-pictures-2026-12-22")]

import missing  # noqa: E402, F401  (it adds the folders of the models)

import drawing  # noqa: E402
import houses  # noqa: E402
import kit  # noqa: E402
import make  # noqa: E402
import numpy as np  # noqa: E402
from drawing import blend, save  # noqa: E402
from fronts import (  # noqa: E402
    BRASS,
    BRASS_DARK,
    CARD,
    CREAM,
    FLOOR,
    IRON,
    SASH,
    TAU,
    WOOD,
    WOOD_DARK,
    WOOD_LIGHT,
    boards,
    hanging_lamp,
    room,
    tiles,
)

# What a room's lamp does to the colors it lights alone, where that is not the warm bulb of `drawing.WARM`: the white
# light of a bathroom, a desk's, and a television's.
WHITE, DESK, SCREEN = (1.03, 1.02, 0.93), (1.05, 0.99, 0.86), (0.80, 0.97, 1.20)
GREEN_SHADE = "3f8f68"  # the glass of the desk's lamp
OFF_SCREEN = "2f363b"  # a television that is off
MILK = "8d8a80"  # a lampshade or a globe with no light in it, as the doors and shops with the power out have it
SCREEN_COLORS = ("8fb6d8", "c8dff0", "6489b4", "a9d0d8")


class Room(houses.Window):
    """A window with one of the rooms below behind it. `step` is where a thing that moves stands, 0 to 1 of its way."""

    def __init__(self, scene, middle, floor, which, barred=False, step=0.0):
        self.which, self.step = which, step
        super().__init__(scene, middle, floor, "lit room", None, barred)

    def room(self):
        getattr(self, self.which)()

    # ------------------------------------------------ what rooms share ---

    def shell(self, walls, back, low=None, split=0.0, floor=None, stripes=0.0):
        """The room itself, `back` deep. The nearer its back wall, the more of that wall the window shows."""
        scene, level = self.scene, self.level
        x0, x1, top = -26.0, 26.0, level + FLOOR - 4.0
        room(
            scene, x0, x1, 5.5, back, level, top, walls, low or walls, split, floor or boards(x0, x1, 5.5, back, level)
        )
        if stripes:
            for k in range(12):
                x = x0 + 2 + 4.4 * k
                scene.thing(0, 0)
                scene.box((x, back - 0.15, level + split), (x + 1.8, back, top), blend(walls, "ffffff", stripes))
        self.back = back

    def drape(self, side, color, wide, tie=0.62, pull=0.55, foot=-8.0, y=8.2, sway=0.0, kind="cloth", folds=5.0):
        """A curtain from its rod at one side of the window, caught back at `tie` of its length, or hanging straight
        with no `pull`. `sway` is how far a draft moves its foot."""
        scene, half = self.scene, self.WIDE / 2
        rod, outer, low = self.z1 + 2.6, side * (half + 2.5), self.z0 + foot

        def cloth(u, v):
            caught = pull * math.exp(-(((v - tie) / 0.16) ** 2))
            x = outer - side * u * wide * (1.0 - caught - 0.10 * v * bool(pull)) - side * sway * v * v * (0.3 + 0.7 * u)
            deep = y + (1.25 - 1.2 * caught) * math.sin(TAU * u * folds + 2.2 * sway * v) + 0.35 * abs(sway) * v
            return (x, deep, rod - 0.4 + (low - rod) * v)

        scene.thing(3, 2)
        scene.sheet(50, 26, cloth, color, kind)
        if pull:
            scene.thing(2, 1)
            z = rod - 0.4 + (low - rod) * tie
            a, b = outer, outer - side * wide * 0.42
            scene.tube(
                [(a, 6.9, z + 0.6), ((a + b) / 2, 6.3, z - 0.3), (b, 7.0, z + 0.2)],
                0.55,
                blend(color, "000000", 0.25),
                8,
            )

    def rod(self):
        self.scene.thing(2, 1)
        half, z = self.WIDE / 2 + 5, self.z1 + 2.6
        self.scene.tube([(-half, 8.2, z), (half, 8.2, z)], 0.45, BRASS, 8)

    def shade(self, x, y, z, low, high, tall, cloth=("f0cf8e", "e3a752", "ffdf9c"), power=13.0):
        """A lampshade with its light, its foot `z` over the floor: `low` and `high` are its radii."""
        scene, z, n = self.scene, self.level + z, 24
        scene.thing(3, 2)
        for out, reach, color, kind in ((-0.15, math.pi, cloth[0], "shade"), (0.0, math.pi, cloth[1], "glow"),
                                        (0.1, 0.95, cloth[2], "glow")):  # fmt: skip
            turns = [-math.pi / 2 - reach + 2 * reach * k / n for k in range(n + 1)]
            points = [
                (x + (r + out) * math.cos(a), y + (r + out) * math.sin(a), h)
                for r, h in ((low, z), (high, z + tall))
                for a in turns
            ]
            scene.add(points, [(k, k + 1, n + 2 + k, n + 1 + k) for k in range(n)], color, False, kind)
        scene.lamp((x, y, z + tall * 0.4), power, 1.4)

    def framed(self, x, z, wide, high, paint, frame=BRASS_DARK):
        """A picture on the back wall: `paint` are its patches (left, foot, right, head in shares, color)."""
        scene, y, z = self.scene, self.back, self.level + z
        scene.thing(2, 2)
        scene.frame(x, x + wide, z, z + high, y - 1.3, y - 0.2, 0.9, frame, 0.2)
        for n, (a, b, c, d, color) in enumerate(paint):
            scene.thing(0, 0)
            scene.box((x + 0.8 + (wide - 1.6) * a, y - 0.5 - 0.03 * n, z + 0.8 + (high - 1.6) * b),
                      (x + 0.8 + (wide - 1.6) * c, y - 0.3, z + 0.8 + (high - 1.6) * d), color)  # fmt: skip

    # ------------------------------------------------ kitchens ---

    def kitchen_tiles(self):
        """A white kitchen: tiles, a blue counter with a kettle and jars, plates on a shelf, a lamp of white enamel."""
        scene, level = self.scene, self.level
        self.shell("b9cdcb", 27.0)
        for k in range(14):  # the joints of the tiles
            scene.thing(0, 0)
            scene.box((-26, 26.85, level + 5 * k), (26, 27, level + 5 * k + 0.5), "8fa7a8")
            scene.box((-26 + 5 * k, 26.85, level), (-25.5 + 5 * k, 27, level + 70), "8fa7a8")
        scene.thing(3, 2)
        scene.box((-24, 14, level), (24, 27, level + 20), "4f7791", 0.3)
        scene.thing(3, 2)
        scene.box((-24, 13, level + 20), (24, 27, level + 21.4), "e4dcc8", 0.3)
        scene.thing(3, 2)
        kettle = (-6.0, 19.0, level + 21.4)
        scene.turned(kettle, [(3.6, 0), (4.0, 1.6), (3.3, 4.6), (1.4, 6.0), (0.5, 6.4), (0.7, 7.2)], "3f5f74", 22)
        scene.tube([(-9.0, 18.6, level + 24), (-11.0, 18.4, level + 26.6)], [0.8, 0.45], "3f5f74", 8)
        scene.tube([(-3.2 - 2.8 * (1 + math.cos(a)), 19, level + 26.6 + 4 * math.sin(a)) for a in
                    [math.pi * k / 10 for k in range(11)]], 0.4, WOOD_DARK, 7)  # fmt: skip
        for k, (x, color) in enumerate(((3.6, "d9b36c"), (7.4, "8aa06a"), (11.0, "c98f5a"))):
            scene.thing(2, 2)
            scene.turned((x, 22, level + 21.4), [(1.6, 0), (1.6, 4.4 - 0.5 * k), (1.2, 5.0 - 0.5 * k)], color, 16)
            scene.turned((x, 22, level + 26.4 - 0.5 * k), [(1.4, 0), (1.4, 0.9)], WOOD_DARK, 14)
        scene.thing(3, 2)
        scene.box((-15, 22.6, level + 35), (15, 27, level + 36.4), WOOD_LIGHT, 0.2)
        for k in range(4):
            scene.thing(2, 2)
            scene.ball(
                (-9.4 + 6.2 * k, 25.4, level + 39.6), (2.9, 0.6, 3.2), ("f1ece0", "7fa3b8")[k % 2], around=22, down=12
            )
        self.enamel_lamp(5.0, 15.0, 49.0, "e2dfd2")

    def enamel_lamp(self, x, y, z, color):
        scene, z = self.scene, self.level + z
        scene.thing(3, 2)
        scene.tube([(x, y, z + 3), (x, y, self.level + FLOOR - 4)], 0.3, IRON, 6)
        scene.turned((x, y, z), [(5.4, 0), (4.6, 1.8), (1.6, 3.2), (0.9, 4.4)], color, 26)
        scene.thing(0, 0)
        scene.turned((x, y, z - 0.6), [(3.6, 0), (4.6, 0.5)], "ffe9b4", 22, kind="glow")
        scene.lamp((x, y, z - 2.0), 13.0, 1.6)

    def kitchen_cafe(self):
        """A half curtain in blue checks before the lower sash, and over it copper pans on their rail."""
        scene, level = self.scene, self.level
        self.shell("d3c8aa", 27.0)
        scene.thing(3, 2)
        scene.tube([(-20, 21, level + 47), (20, 21, level + 47)], 0.5, IRON, 8)
        for x, wide, high in ((-8.2, 3.9, 5.0), (-0.4, 3.1, 4.2), (7.0, 4.4, 5.6)):
            scene.thing(3, 2)
            scene.turned_out(
                (x, 21.6, level + 46 - high - wide),
                [(wide, 0), (wide, 1.4), (wide - 0.8, 1.8), (0.2, 1.4)],
                "94705a",
                24,
            )
            scene.tube([(x, 21, level + 46 - high), (x, 21, level + 47)], 0.5, "5a4a42", 7)
        for k in range(8):  # a bunch of herbs
            scene.thing(1, 1)
            scene.ball(
                (12.4 + 1.0 * math.sin(k * 2.1), 20.6, level + 44 - 1.1 * k),
                (1.3, 0.8, 1.0),
                ("6d8a55", "557048")[k % 2],
                around=10,
                down=6,
            )
        self.half_curtain(("6888ab", "e3e3dc"), 15.0)
        scene.lamp((0, 15, level + 62), 20.0, 2.0)

    def half_curtain(self, colors, high):
        """A curtain on a rod of its own across the lower sash."""
        scene, half, z = self.scene, self.WIDE / 2, self.z0 + high
        scene.thing(2, 1)
        scene.tube([(-half, 7.0, z), (half, 7.0, z)], 0.4, BRASS, 8)

        def cloth(u, v):
            return (-half + 2 * half * u, 7.0 + 0.8 * math.sin(TAU * u * 8), z - 0.2 - (high + 7) * v)

        scene.thing(3, 2)
        scene.sheet(120, 14, cloth, blend(*colors, 0.5), "shade")

        def before(left, wide, top, tall, out):
            """A piece of that curtain, `out` in front of it: a thread's band of the checks."""

            def shape(u, v):
                x, y, height = cloth(left + wide * u, top + tall * v)
                return (x, y - out, height)

            return shape

        for k in range(6):  # the checks, woven in: threads across and threads down
            scene.thing(0, 0)
            scene.sheet(120, 2, before(0.0, 1.0, 0.09 + 0.155 * k, 0.075, 0.25), colors[0], "shade")
        for k in range(8):
            scene.thing(0, 0)
            scene.sheet(8, 14, before(0.03 + 0.125 * k, 0.055, 0.0, 1.0, 0.5), blend(*colors, 0.92), "shade")

    # ------------------------------------------------ living rooms ---

    def living_sofa(self):
        """A blue sofa under a wide picture, on a green wall, with a lamp on a tall foot."""
        scene, level, blue = self.scene, self.level, "4f7294"
        self.shell("7f9c84", 31.0, "5f7a68", 12.0, stripes=0.08)
        self.rod()
        for side in (-1, 1):
            self.drape(side, "e0d6bd", 7.0)
        scene.thing(3, 2)
        scene.box((-17, 16, level + 2), (8, 29, level + 10), blend(blue, "000000", 0.18), 0.8)
        for x in (-15.8, -4.4):
            scene.thing(3, 2)
            scene.box((x, 15.6, level + 10), (x + 11.0, 26, level + 13), blend(blue, "ffffff", 0.14), 1.0)
        scene.thing(3, 2)
        scene.box((-17, 25.6, level + 8), (8, 29.6, level + 23), blue, 1.6)
        scene.thing(3, 2)
        scene.box((6.6, 15.4, level + 2), (10.0, 29, level + 15.4), blue, 1.2)
        for x, color in ((-9.0, "c3b48c"), (2.4, "e4ddca")):
            scene.thing(2, 2)
            scene.box((x - 3.2, 22.0, level + 13.0), (x + 3.2, 24.8, level + 19.6), color, 1.2)
        land = [
            (0, 0.0, 1, 1, "9db7bd"),
            (0, 0, 1, 0.45, "6f8a5a"),
            (0.55, 0.3, 1, 0.62, "56734f"),
            (0, 0, 0.5, 0.2, "b9a66a"),
        ]
        self.framed(-12.4, 28.0, 17.5, 11.0, land)
        scene.thing(3, 2)
        scene.tube([(10.6, 25, level), (10.6, 25, level + 36)], 0.5, BRASS_DARK, 8)
        self.shade(10.6, 25.0, 35.0, 4.6, 3.0, 7.0)

    def living_tv(self):
        """A television on its chest before a plum wall, the back of a sofa before it: its light is blue."""
        scene, level = self.scene, self.level
        self.shell("7a6a86", 29.0, "5c5068", 14.0)
        self.rod()
        for side in (-1, 1):
            self.drape(side, "6b6385", 7.5)
        scene.thing(3, 2)
        scene.box((-13, 20, level), (13, 28, level + 14), WOOD, 0.4)
        for x in (-6.4, 6.4):
            scene.thing(1, 1)
            scene.ball((x, 19.8, level + 9), (0.7, 0.5, 0.7), BRASS, around=10, down=6)
        scene.thing(3, 2)
        scene.box((-9.4, 21.4, level + 14.4), (9.4, 27, level + 31), "3a3438", 0.7)
        scene.thing(0, 0)
        patches = self.pictured(self.step)
        for n, (a, b, c, d, color) in enumerate(patches):
            scene.box(
                (-8.0 + 16 * a, 21.0 - 0.04 * n, level + 16.2 + 13 * b),
                (-8.0 + 16 * c, 21.3, level + 16.2 + 13 * d),
                color,
                kind="glow",
            )
        for x in (-4.6, 4.6):
            scene.thing(1, 1)
            scene.tube([(0, 25, level + 31), (x, 25.4, level + 39)], 0.28, "8f8d90", 6)
        scene.thing(3, 2)
        scene.box((-15, 9.4, level + 4), (5, 13.4, level + 19), "6f5f58", 1.6)
        bright = (15.0, 10.0, 17.0, 12.0)[round(self.step * 4) % 4]
        scene.lamp((0, 17.0, level + 24), bright, 3.0)

    @staticmethod
    def pictured(step):
        """What is on: four pictures, of which one is seen at a time."""
        a, b, c, d = SCREEN_COLORS
        return (
            ((0, 0, 1, 1, a), (0, 0, 1, 0.34, c), (0.55, 0.2, 0.8, 0.75, b)),
            ((0, 0, 1, 1, c), (0.1, 0, 0.45, 0.7, a), (0, 0.8, 1, 1, d)),
            ((0, 0, 1, 1, b), (0, 0, 1, 0.45, d), (0.2, 0.3, 0.4, 0.6, c)),
            ((0, 0, 1, 1, d), (0.5, 0, 1, 0.6, c), (0, 0, 0.3, 0.35, a)),
        )[round(step * 4) % 4]

    # ------------------------------------------------ bedrooms ---

    def bed(self, x0, x1, blanket, back, wood=WOOD, head=30.0):
        """A bed with its head at the back wall and its foot toward the window."""
        scene, level, middle = self.scene, self.level, (x0 + x1) / 2
        half = (x1 - x0) / 2
        scene.thing(3, 2)
        arch = [
            (middle + half * 1.06 * math.cos(a), level + head - 6 + 6 * math.sin(a))
            for a in [math.pi * k / 16 for k in range(17)]
        ]
        rim = [(middle - half * 1.06, level), (middle + half * 1.06, level), *arch]
        n = len(rim)
        points = [(x, back - 2.0, z) for x, z in rim] + [(x, back - 0.6, z) for x, z in rim]
        scene.add(points, [tuple(range(n)), *((k, (k + 1) % n, n + (k + 1) % n, n + k) for k in range(n))], wood)
        scene.thing(3, 2)
        scene.box((x0, 9, level + 3), (x1, back - 2, level + 13), "e2dccf", 1.2)
        for side in (-1, 1):
            scene.thing(2, 2)
            scene.box(
                (middle + side * half * 0.5 - half * 0.43, back - 9.4, level + 13.4),
                (middle + side * half * 0.5 + half * 0.43, back - 3.6, level + 16.4),
                "f3efe6",
                1.4,
            )
        scene.thing(3, 2)
        scene.box((x0 - 0.6, 8.4, level + 3), (x1 + 0.6, back - 12.0, level + 14.2), blanket, 1.6)
        scene.thing(2, 2)
        scene.box((x0 - 0.8, back - 13.6, level + 8), (x1 + 0.8, back - 10.6, level + 14.8), "efe9dc", 1.0)

    def bedroom_lamp(self):
        """A bed with a rounded head and a blue blanket, a small lamp beside it, on a lilac wall."""
        scene, level = self.scene, self.level
        self.shell("a597bd", 41.0, stripes=0.10)
        self.bed(-14.0, 6.0, "5c80b3", 41.0, head=25.0)
        scene.thing(3, 2)
        scene.box((7.6, 33, level), (16, 41, level + 13), WOOD_DARK, 0.4)
        scene.thing(2, 2)
        scene.turned((10.4, 35, level + 13), [(1.8, 0), (1.0, 1.6), (0.6, 5.0)], "e6dfcf", 16)
        self.shade(10.4, 35.0, 17.4, 3.7, 2.2, 5.6, power=14.0)
        self.rod()
        self.drape(-1, "c9bfd4", 6.5)
        self.drape(1, "c9bfd4", 6.5)

    def bedroom_sheer(self):
        """Thin white curtains hang straight, nearly closed, with the light behind them; between them a strip of
        blue wallpaper, and nothing that could be taken for somebody who stands there."""
        scene, level = self.scene, self.level
        self.shell("5b7fa6", 30.0, "dcd9cf", 13.0, stripes=0.08)
        self.rod()
        sway = 5.5 * math.sin(TAU * self.step)
        self.drape(-1, "ece6e6", 12.4, pull=0.0, kind="shade", folds=4.0, sway=max(sway, 0.0) if self.step else 0.0)
        self.drape(1, "ece6e6", 11.4, pull=0.0, kind="shade", folds=4.0, sway=sway if self.step else 0.0)
        scene.lamp((0, 17, level + 60), 24.0, 2.0)

    def bedroom_child(self):
        """A child's room: a round paper lamp, a string of small flags on a light blue wall, a chest with a boat on it."""
        scene, level = self.scene, self.level
        self.shell("8fb7cc", 28.0, "e2ddcd", 14.0)
        scene.thing(1, 1)
        line = [(-15 + 30 * k / 12, 27.4, level + 36 - 3.4 * math.sin(math.pi * k / 12)) for k in range(13)]
        scene.tube(line, 0.22, "e8e2d2", 5)
        for k in range(6):
            x, _y, z = line[1 + 2 * k]
            scene.thing(1, 1)
            scene.add(
                [(x - 1.9, 27.0, z), (x + 1.9, 27.0, z), (x, 27.0, z - 5.0)],
                [(0, 1, 2)],
                ("5f8a62", "f0e6c4", "4c6f9c")[k % 3],
            )
        scene.thing(3, 2)
        scene.box((-14, 17, level), (6, 27, level + 17), "e8dfca", 0.5)
        for z in (3, 10):
            scene.thing(1, 1)
            scene.box((-12.6, 16.8, level + z), (4.6, 17.0, level + z + 5.6), "cfc3a7", 0.3)
        scene.thing(2, 2)  # the boat
        hull = [(-9.4, 21, level + 19.8), (1.4, 21, level + 19.8), (-0.8, 21, level + 17.0), (-7.4, 21, level + 17.0)]
        scene.add(
            hull + [(x, y + 3.0, z) for x, y, z in hull],
            [(0, 1, 2, 3), (0, 4, 5, 1), (4, 7, 6, 5), (1, 5, 6, 2), (3, 7, 4, 0)],
            "4c6f9c",
        )
        scene.tube([(-4.0, 22.4, level + 19), (-4.0, 22.4, level + 30.6)], 0.35, WOOD_DARK, 6)
        scene.thing(2, 2)
        scene.add(
            [(-3.4, 22.2, level + 20.6), (1.8, 22.2, level + 20.6), (-3.4, 22.2, level + 30.0)], [(0, 1, 2)], "f3ecdb"
        )
        scene.add(
            [(-4.6, 22.2, level + 20.6), (-7.8, 22.2, level + 20.6), (-4.6, 22.2, level + 28.0)], [(0, 2, 1)], "f3ecdb"
        )
        hanging_lamp(scene, (7.4, 17.0, level + 45.0), level + FLOOR - 4, 15.0, 5.2)

    # ------------------------------------------------ studies and offices ---

    def study_map(self):
        """A desk with a green lamp and papers, and a wide map on a dark green wall."""
        scene, level = self.scene, self.level
        self.shell("55735f", 28.0, "6b4f36", 13.0)
        paint = [(0, 0, 1, 1, "8fb4bf"), (0.05, 0.3, 0.38, 0.9, "c9bd8a"), (0.2, 0.08, 0.36, 0.4, "a9b07a"),
                 (0.5, 0.45, 0.94, 0.92, "b9b98a"), (0.56, 0.1, 0.74, 0.55, "cdb98a"), (0.8, 0.12, 0.95, 0.3, "a9b07a")]  # fmt: skip
        self.framed(-14.0, 24.0, 25.0, 16.5, paint, "e6dcc2")
        scene.thing(3, 2)
        scene.box((-20, 10, level + 17.4), (20, 21, level + 19), WOOD, 0.3)
        for x, y, color in ((-7.4, 13.4, "f0eadb"), (-6.0, 14.6, "e4dccb"), (2.0, 13.0, "f0eadb")):
            scene.thing(1, 1)
            scene.box((x - 3.0, y - 2.2, level + 19), (x + 3.0, y + 2.6, level + 19.5), color)
        for k, color in enumerate(("46586b", "7f8f5c", "b08d4c")):
            scene.thing(1, 1)
            scene.box(
                (-12.4 + 0.4 * k, 16, level + 19 + 1.7 * k), (-6.0 - 0.3 * k, 20, level + 20.6 + 1.7 * k), color, 0.1
            )
        scene.thing(3, 2)
        scene.turned((6.0, 17.6, level + 19), [(2.6, 0), (2.4, 0.7), (0.6, 1.3), (0.6, 7.4)], BRASS, 18)
        scene.thing(3, 2)
        half = [(math.cos(a), math.sin(a)) for a in [math.pi * k / 10 for k in range(11)]]
        points = [(x, 17.0 + 2.4 * c, level + 25.4 + 3.6 * s) for x in (0.8, 11.2) for c, s in half]
        scene.add(
            points,
            [(k, k + 1, 12 + k, 11 + k) for k in range(10)] + [tuple(range(11)), tuple(range(21, 10, -1))],
            GREEN_SHADE,
            kind="glow",
        )
        scene.thing(0, 0)
        scene.box((1.0, 14.7, level + 25.0), (11.0, 19.2, level + 25.6), "ffeebc", kind="glow")
        scene.lamp((6.0, 15.0, level + 23.8), 6.0, 1.6)
        scene.lamp((-4.0, 14.0, level + 62), 9.0, 2.0)

    def office_blind(self):
        """A blind of level slats before the upper sash; under it a gray cabinet with folders and a typewriter, in white light."""
        scene, level, half = self.scene, self.level, self.WIDE / 2
        self.shell("c3cbca", 27.0)
        scene.thing(3, 2)
        scene.box((-15, 16, level), (-1, 27, level + 26), "7d8b93", 0.4)
        for z in (3, 14.4):
            scene.thing(1, 1)
            scene.box((-13.6, 15.7, level + z), (-2.4, 16.1, level + z + 10), "93a1a8", 0.3)
            scene.box((-9.6, 15.2, level + z + 6), (-6.4, 15.8, level + z + 7), "4d565b")
        for k, color in enumerate(("4c6f9c", "5f8a62", "4c6f9c", "c0a868", "46586b")):
            scene.thing(1, 1)
            scene.box((-13.4 + 2.3 * k, 18, level + 26), (-11.4 + 2.3 * k, 25, level + 34 - (k % 2)), color, 0.1)
        scene.thing(3, 2)
        scene.box((0, 10, level + 17), (22, 24, level + 18.6), WOOD_LIGHT, 0.3)
        scene.thing(2, 2)  # a typewriter with a sheet in it
        scene.box((2.6, 13, level + 18.6), (10.6, 19, level + 21.6), "41525c", 0.8)
        scene.thing(2, 2)
        scene.box((1.8, 17.4, level + 21.4), (11.4, 19.8, level + 24.0), "41525c", 0.7)
        scene.thing(1, 1)
        scene.box((4.2, 18.8, level + 23.6), (9.0, 19.2, level + 31.0), "f1ede2")
        scene.lamp((6.0, 12.0, level + 44), 5.0, 2.0)
        scene.lamp((0, 14, level + 62), 14.0, 2.0)
        z, foot = self.z1 - 1.0, (self.z0 + self.z1) / 2 + 1.0
        while z > foot:
            scene.thing(1, 1)
            x = half - 1.0
            scene.add(
                [(-x, 6.4, z), (x, 6.4, z), (x, 8.0, z + 1.1), (-x, 8.0, z + 1.1)],
                [(0, 1, 2, 3)],
                "e9e6da",
                kind="shade",
            )
            z -= 2.62
        for x in (-7, 7):
            scene.thing(0, 0)
            scene.tube([(x, 6.2, self.z1), (x, 6.2, foot)], 0.18, CARD, 5)

    # ------------------------------------------------ bathrooms ---

    def frosted(self, color, ribs=0, lattice=None):
        """Glass one cannot see through, a pane of it behind each sash, plain, ribbed or cut in lozenges."""
        scene, half = self.scene, self.WIDE / 2
        self.shell("dfe6e4", 24.0)
        scene.thing(0, 0)
        y, low, high = 6.0, self.z0 - 6, self.z1 + 3
        if not ribs:
            scene.box((-half - 1, y, low), (half + 1, y + 0.3, high), color, kind="shade")
        for k in range(ribs):
            a = -half + 2 * half * k / ribs
            wide = 2 * half / ribs
            scene.box((a, y, low), (a + wide * 0.62, y + 0.3, high), color, kind="shade")
            scene.box((a + wide * 0.62, y, low), (a + wide, y + 0.3, high), blend(color, "4a6068", 0.24), kind="shade")
        if lattice:
            for k in range(-3, 9):
                for lean in (-1, 1):
                    at = low + 7.6 * k
                    run = [
                        (-half, y - 0.25, at if lean > 0 else at + 26),
                        (half, y - 0.25, at + 26 if lean > 0 else at),
                    ]
                    scene.tube(run, 0.42, lattice, 4, kind="shade")
        scene.lamp((0, 21, self.z0 + 24), 34.0, 1.0)

    def bath_bottles(self):
        """Plain white glass, and at its foot the shades of two bottles and a cup."""
        self.frosted("dbdcdc")
        scene, z = self.scene, self.z0 - 0.5
        for x, wide, high in ((-6.6, 2.0, 9.0), (-1.6, 1.5, 6.4), (6.4, 1.9, 4.6)):
            scene.thing(0, 0)
            neck = [(wide, 0), (wide, high * 0.62), (wide * 0.42, high * 0.76), (wide * 0.42, high)]
            scene.turned((x, 7.6, z), neck if high > 5 else [(wide, 0), (wide * 1.1, high)], "6f7c82", 14)
            self.shade_on_the_pane(x, z, wide, high)

    def shade_on_the_pane(self, x, z, wide, high):
        """The dim shape a thing right behind the pane has by day too, when no lamp throws its shade."""
        scene = self.scene
        scene.thing(0, 0)
        scene.box((x - wide, 5.8, z), (x + wide, 5.95, z + high * 0.66), "a7afb3", kind="shade")
        if high > 5:
            scene.box(
                (x - wide * 0.45, 5.8, z + high * 0.66), (x + wide * 0.45, 5.95, z + high), "a7afb3", kind="shade"
            )

    def bath_towel(self):
        """Sea-green glass cut in lozenges, and the shade of a towel on its rail."""
        self.frosted("b4cfc8", lattice="9dbcb4")
        scene, z = self.scene, (self.z0 + self.z1) / 2 + 6
        scene.thing(0, 0)
        scene.box((1.6, 5.75, z - 20), (9.4, 5.9, z), "83a49d", kind="shade")
        scene.box((-10, 5.7, z), (11, 5.85, z + 1.0), "6f978f", kind="shade")
        scene.box((1.6, 7.0, z - 20), (9.4, 7.6, z), "83a49d")

    def bath_ribbed(self):
        """Ribbed glass and a white half curtain over the upper sash."""
        self.frosted("cdd6e0", ribs=9)
        scene, half = self.scene, self.WIDE / 2

        def valance(u, v):
            return (
                -half + 2 * half * u,
                5.4 + 0.5 * math.sin(TAU * u * 7),
                self.z1 + 1 - (13 + 1.3 * math.cos(TAU * u * 7)) * v,
            )

        scene.thing(3, 2)
        scene.sheet(90, 10, valance, "eef0ee", "shade")


class Cat(houses.Window):
    """The window with the cat, whose tail hangs before the sill and swings."""

    def __init__(self, scene, middle, floor, step):
        self.step = step
        super().__init__(scene, middle, floor, "dark blind")

    def cat(self, x, y):
        super().cat(x, y)
        swing, z = math.sin(TAU * self.step), self.z0 - 0.4
        path = [(x + 2.2, y - 1.0, z + 1.4), (x + 6.0, y - 1.6, z + 1.2), (x + 8.6, y - 1.6, z + 2.4 + 2.2 * swing),
                (x + 9.6 - 1.4 * swing, y - 1.6, z + 4.4 + 4.0 * swing)]  # fmt: skip
        self.scene.thing(2, 1)
        self.scene.tube(path, [1.0, 1.0, 0.9, 0.6], "b0703c", 9)


# ---------------------------------------------------------------------------------- the pictures ---

# The new rooms, and what light their lamp has.
LOOKS = {
    "kitchen_tiles": None,
    "kitchen_cafe": None,
    "bath_bottles": WHITE,
    "bath_towel": WHITE,
    "bath_ribbed": WHITE,
    "living_sofa": None,
    "living_tv": SCREEN,
    "bedroom_lamp": None,
    "bedroom_sheer": None,
    "bedroom_child": None,
    "study_map": DESK,
    "office_blind": DESK,
}
# The other light of each room the family had in one alone, and both or the dark one of those whose two were not one
# model: its name, what stands behind and before the window (`make.WINDOWS`), and the lamp at the ceiling a dark room
# gets, none where the lamps are off.
CEILING, BEHIND_THE_CLOTH = 24.0, 38.0  # drawn curtains hide the lamp, which hangs lower there
# The drawn curtains of `houses.py`, and the lighter linen they are here, lit and dark: the renderer keeps a cloth's own
# color, and with a lamp behind them the darker ones looked like brown wood.
DRAWN, LINEN = "8a7a78", "cdb3a2"
TWINS = {
    "dark_lamp": ("lit lamp", None, 0.0),
    "dark_kitchen": ("lit kitchen", None, 0.0),
    "dark_books": ("lit books", None, 0.0),
    "dark_blind": ("lit blind", None, 0.0),
    "dark_flowers_lamp": ("lit lamp", "flowers", 0.0),
    # The slats of the shutters stand level where the room behind is a lit one's, and so they do with its lamp off:
    # nobody closes them at the moment the light goes.
    "dark_shutters": ("lit books", "shutters", 0.0),
    "dark_drawn": ("dark drawn", None, 0.0),
    "dark_cooler": ("dark drawn", "cooler", 0.0),
    "lit_plant": ("dark plant", None, CEILING),
    "lit_cat": ("dark blind", None, CEILING),
    "lit_drawn": ("dark drawn", None, BEHIND_THE_CLOTH),
    "lit_flowers_cat": ("dark blind", "flowers", CEILING),
    "lit_cooler": ("dark drawn", "cooler", BEHIND_THE_CLOTH),
}
TALL_TWINS = {"tall_dark_lamp": ("lit lamp", 0.0), "tall_lit_plant": ("dark plant", CEILING)}


def without_light(scene):
    """The scene with its lamps off. A television's glass goes dark, and all other glowing glass as milk glass."""

    def unlit(color, _kind):
        if color in SCREEN_COLORS:
            return (OFF_SCREEN, "solid")
        return ("35694f" if color == GREEN_SHADE else MILK, "solid")

    kit.recolored(scene, unlit, ("glow",))
    del scene.lamps[:]
    return scene


def twin(kind, how, ceiling, barred):
    def build(scene):
        made = kind(scene, make.MIDDLE, 1, *how, barred=barred)
        kit.recolored(scene, lambda color, cloth: (LINEN if color == DRAWN else color, cloth), ("cloth",))
        if ceiling:
            hangs = 66.0 if ceiling == CEILING else 42.0
            scene.lamp((make.MIDDLE, 22.0, made.level + hangs), ceiling, 2.0)
        else:
            without_light(scene)

    return build


def parts():
    """Every picture made here: what builds it and where it lies, as `make.PARTS` has them, and its lamp's light."""
    made = {}
    for name, light in LOOKS.items():
        for lit in (True, False):
            for barred in (False, True):

                def build(scene, name=name, lit=lit, barred=barred):
                    Room(scene, make.MIDDLE, 1, name, barred)
                    if not lit:
                        without_light(scene)

                key = f"window_{'lit' if lit else 'dark'}_{name}{'_bars' if barred else ''}"
                made[key] = ((make.bay(build, make.WINDOW_HOLE), *make.WINDOW), light)
    for name, (within, before, ceiling) in TWINS.items():
        for barred in (False, True):
            build = twin(houses.Window, (within, before), ceiling, barred)
            made[f"window_{name}{'_bars' if barred else ''}"] = (
                (make.bay(build, make.WINDOW_HOLE), *make.WINDOW),
                None,
            )
    for name, (within, ceiling) in TALL_TWINS.items():
        build = twin(houses.TallWindow, (within, "balustrade"), ceiling, False)
        made[f"window_{name}"] = ((make.bay(build, make.TALL_HOLE), *make.WINDOW), None)
    return made


STEPS_OF = {"living_tv": 4, "bedroom_sheer": 8, "cat": 8}


def moving():
    """The frames of the windows that move, for the clip."""
    made = {}
    for name, count in STEPS_OF.items():
        for k in range(count):

            def build(scene, name=name, step=k / count):
                if name == "cat":
                    Cat(scene, make.MIDDLE, 1, step)
                else:
                    Room(scene, make.MIDDLE, 1, name, False, step)

            made[f"{name}_{k}"] = ((make.bay(build, make.WINDOW_HOLE), *make.WINDOW), LOOKS.get(name))
    return made


def rendered(part, light, out, samples):
    """One part's picture under its own lamp's light."""
    build, *where = part
    ordinary = drawing.WARM
    drawing.WARM = np.array(light) if light else ordinary
    try:
        return kit.Part(build(), *where, out, samples).small
    finally:
        drawing.WARM = ordinary


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, help="the folder the pictures go to")
    parser.add_argument("--only", nargs="*", help="these pictures alone")
    parser.add_argument("--samples", type=int, default=24, help="rays of light to a fine pixel")
    parser.add_argument("--card", action="store_true", help="render on the graphics card, through CUDA")
    parser.add_argument("--moving", action="store_true", help="render the frames of the windows that move")
    parser.add_argument("--list", action="store_true", help="name the pictures and render nothing")
    options = parser.parse_args(argv)
    made = moving() if options.moving else parts()
    if options.list:
        print("\n".join(made))
        return
    if options.out is None:
        parser.error("--out is needed")
    unknown = set(options.only or ()) - set(made)
    if unknown:
        parser.error(f"no such picture: {', '.join(sorted(unknown))}")
    kit.Rendered.CARD = options.card
    options.out.mkdir(parents=True, exist_ok=True)
    for name, (part, light) in made.items():
        if options.only is None or name in options.only:
            save(rendered(part, light, options.out, options.samples), options.out / f"{name}.png")
            print("made", name, flush=True)


if __name__ == "__main__":
    main()
