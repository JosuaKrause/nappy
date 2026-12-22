"""Renders the stone of the public buildings' fronts: the smooth wall of the lower floors with its foot, corners and the
line where the brick begins, three entrances that belong to the window above them, the heavy surrounds of windows, and
the reliefs of a bare wall, each whole and burnt.

Run by Blender, with no window and nothing installed beside it, from the root of the repository:

    blender --background --factory-startup --threads 8 --python-exit-code 1 \
        --python stone.py -- --out DIR [--only NAME ...] [--card]

The wall, the light and the camera are those of `azure-lynx-all-the-fronts-2026-12-19`, run from there and changed in
nothing. DIR gets NAME.png at the game's size, and with `--fine FOLDER` FOLDER/NAME.png eight times finer with the wall
it was rendered in, and `places_stone.json`: where each part's ground point is on its picture
and how many bays it takes, in the form of `places.json`.

One unit is 4 cm and one pixel across. x runs east from the middle of a part, y into the house, z up.
"""

import argparse
import itertools
import json
import math
import sys
from pathlib import Path

sys.dont_write_bytecode = True
RECORDS = Path(__file__).resolve().parent.parent
sys.path[:0] = [
    str(RECORDS / f"azure-lynx-{which}") for which in ("all-the-fronts-2026-12-19", "one-shop-one-door-2026-12-15")
]

import houses  # noqa: E402
import kit  # noqa: E402
import make  # noqa: E402
import numpy as np  # noqa: E402
from drawing import FINE, C, Picture, Renders, Scene, blend, save, smaller, up  # noqa: E402
from fronts import BAY, BEYOND, BRASS, BRASS_DARK, IRON, STEP, STONE, STONE_DARK, across, boards, room  # noqa: E402
from shut import CHAR, CHAR_DARK, CHAR_LIGHT, RAW  # noqa: E402

TAU = math.tau
LIGHTER = blend(STONE, "ffffff", 0.12)
FIELD = blend(STONE, STONE_DARK, 0.8)  # the ground of a relief, a little darker than what stands out of it
HOLLOW = blend(STONE_DARK, "2c2422", 0.4)
DEEP = blend(FIELD, "2c2422", 0.16)  # the ground of a small relief, where the dirt stays
SMOOTH = "c2b7a3"  # the wall of smooth stone, lighter than what is set before it
JOINT = "9a8f7e"
OAK, OAK_LIGHT, OAK_DARK = "6b4531", "7f563d", "4e3325"
FLOOR = 64
SOOTED = 0.62  # the share of its color that a stone of a burnt house has lost
WINDOW = (-13.0, 13.0, up(FLOOR + 20), up(FLOOR + 53))  # the hole of the window over a door, or in a surround


# ---------------------------------------------------------------------------------- shapes ---


def prism(scene, ring, y0, y1, color, kind="solid"):
    """A flat shape of points (x, z), counted either way round, from the depth `y0` in front to `y1` behind."""
    n = len(ring)
    points = [(x, y, z) for y in (y0, y1) for x, z in ring]
    faces = [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
    scene.add(points, [*faces, tuple(range(n))[::-1], tuple(range(n, 2 * n))], color, kind=kind)


def arc(middle, r, a0, a1, n=24):
    """Points (x, z) on a circle, from the angle `a0` to `a1` in degrees, 0 to the east and 90 up."""
    turns = [math.radians(a0 + (a1 - a0) * k / n) for k in range(n + 1)]
    return [(middle[0] + r * math.cos(a), middle[1] + r * math.sin(a)) for a in turns]


def curved(scene, middle, r0, r1, a0, a1, y0, y1, color, n=24):
    """A beam bent round `middle`, between two radii."""
    for k in range(n):
        a, b = a0 + (a1 - a0) * k / n, a0 + (a1 - a0) * (k + 1) / n
        prism(scene, [*arc(middle, r0, a, b, 1), *arc(middle, r1, b, a, 1)], y0, y1, color)


def arched(scene, half, spring, reach, top, y0, y1, color, n=20):
    """A flat stone `reach` to each side and `top` high, with an arched opening cut in it."""
    for side in (-1, 1):
        prism(scene, [(side * half, 0), (side * reach, 0), (side * reach, top), (side * half, top)], y0, y1, color)
    points = arc((0, spring), half, 180, 0, n)
    for (a, low), (b, next_low) in itertools.pairwise(points):
        prism(scene, [(a, low), (b, next_low), (b, top), (a, top)], y0, y1, color)


def spiral(x, z, r, turns=1.6, start=0.0, side=1, n=26):
    """Points (x, z) that wind in from the radius `r`, `side` -1 for the mirror image."""
    return [
        (x + side * r * (1 - 0.82 * k / n) * math.cos(start + TAU * turns * k / n),
         z + r * (1 - 0.82 * k / n) * math.sin(start + TAU * turns * k / n))
        for k in range(n + 1)
    ]  # fmt: skip


def taller(scene, since, z):
    """Stretches the things begun since the number `since` upward from the height `z`, so that what is round or a face
    shows on the picture as tall as it is wide, where the camera would press it flat."""
    for key, (points, _faces) in scene.parts.items():
        if key[0] >= since:
            points[:] = [(x, y, z + (h - z) / C) for x, y, h in points]


def line(points, y):
    return [(x, y, z) for x, z in points]


def leaves(scene, path, size, y, color, other):
    for k, (x, z) in enumerate(path):
        scene.ball((x, y, z), (size, size * 0.8, size), other if k % 2 else color, around=8, down=6)


def garland(scene, x0, x1, z, deep, y, thick):
    """A swag of leaves between two pegs, thickest in its middle."""
    scene.thing(3, 1)
    path = [(x0 + (x1 - x0) * k / 14, z - deep * (1 - (2 * k / 14 - 1) ** 2)) for k in range(15)]
    scene.tube(line(path, y), [0.8 + thick * math.sin(math.pi * k / 14) for k in range(15)], LIGHTER, 8)
    for k in range(2, 13, 2):
        x, over = path[k], thick * math.sin(math.pi * k / 14)
        scene.thing(1, 1)
        scene.ball((x[0], y - over * 0.8, x[1]), (1.2, 1.0, over * 0.9 + 0.5), STONE, around=8, down=6)


def fruit(scene, x, y, z, r, seed=0):
    """A heap of fruit and flowers."""
    scene.thing(4, 2)
    for k in range(9):
        a, far = TAU * (k * 0.618 + seed * 0.21), r * math.sqrt((k + 0.4) / 9)
        size = r * (0.36 + 0.06 * (k % 3))
        at = (x + far * math.cos(a), y - (1 - far / r) * r * 0.45, z + far * math.sin(a) * 0.86)
        scene.thing(1, 1)
        scene.ball(at, (size, size * 0.8, size), (LIGHTER, STONE_DARK, STONE)[k % 3], around=10, down=7)


def baluster(scene, x, y, z, high, r=2.1):
    shape = [(0.75, 0), (0.75, 0.06), (0.5, 0.1), (0.95, 0.26), (1.0, 0.36), (0.7, 0.55), (0.42, 0.78), (0.62, 0.84),
             (0.62, 0.9), (0.8, 0.93), (0.8, 1.0)]  # fmt: skip
    scene.thing(3, 1)
    scene.turned((x, y, z), [(r * a, high * b) for a, b in shape], LIGHTER, 16)


# ---------------------------------------------------------------------------------- the wall ---

COURSES = 4  # to a floor
JOINTS = (
    (0, 56, 128, 188),
    (30, 92, 160, 222),
    (8, 70, 134, 200),
    (44, 108, 172, 236),
)  # over four bays, by the course
TONES = (0.0, 0.05, -0.05, 0.02, -0.03, 0.07, 0.0, -0.07)


def smooth_wall(burnt=False):
    """A floor of large smooth blocks over four bays, whose joints meet when it is repeated either way."""
    scene, wide, high = Scene(), 4 * BAY, up(FLOOR)
    scene.thing(4, 2)
    dark = lambda color: blend(color, "241f1f", SOOTED) if burnt else color  # noqa: E731
    scene.box((-BEYOND, 0.0, -BEYOND), (wide + BEYOND, 5.0, high + BEYOND), dark(JOINT))
    tall = high / COURSES
    for n in range(-6, COURSES + 6):
        joints = JOINTS[n % COURSES]
        for turn in (-1, 0, 1):
            for k, a in enumerate(joints):
                b = joints[k + 1] if k + 1 < len(joints) else joints[0] + wide
                tone = TONES[(k * 3 + (n % COURSES) * 5) % len(TONES)]
                color = dark(blend(SMOOTH, "ffffff" if tone > 0 else "6f6a66", abs(tone) * 1.6))
                x = turn * wide
                scene.box(
                    (a + x + 0.35, -0.45, n * tall + 0.45), (b + x - 0.35, 0.6, (n + 1) * tall - 0.45), color, 0.2
                )
    return scene


def rounded_foot(scene, _middle):
    """The course at the wall's foot, a half round of stone in long blocks."""
    for k in range(-2, 3):
        scene.thing(4, 2)
        a = 32 + 64 * k
        ring = [(-0.45 - 4.2 * math.sin(math.radians(t)) ** 0.8, 5.6 - 5.6 * math.cos(math.radians(t)))
                for t in range(0, 181, 15)]  # fmt: skip
        scene.molding(a, a + 64, [(1, 0), *ring[1:], (1, 11.2)], STONE)


LINE = up(FLOOR - 6)


def ledge(scene, _middle):
    """The cornice that ends the stone: a band, a round under a drip and a slope on top."""
    scene.thing(5, 2)
    z, a, b = LINE, -2 * BAY, 3 * BAY
    scene.molding(a, b, [(1, z), (-1.4, z), (-1.4, z + 3.4), (1, z + 3.4)], STONE)
    scene.thing(4, 2)
    scene.molding(a, b, [(1, z + 3.4), (-2.0, z + 3.4), (-3.4, z + 4.6), (-3.8, z + 6.2), (-5.4, z + 6.8),
                         (-5.4, z + 9.6), (-4.2, z + 11.0), (1, z + 12.6)], LIGHTER)  # fmt: skip


def balustrade(scene, middle):
    """The line where the brick begins as a balustrade: posts on the lines between the bays and seven balusters under
    each window."""
    z, a, b = LINE, -2 * BAY, 3 * BAY
    scene.thing(5, 2)
    scene.molding(a, b, [(1, z), (-3.0, z), (-4.0, z + 1.4), (-4.0, z + 4.4), (-3.2, z + 5.2), (1, z + 5.2)], STONE)
    low, high = z + 5.2, z + 18.6
    scene.box((a, -0.9, low), (b, 1.0, high), blend(FIELD, "2c2422", 0.22))
    for bay in range(-1, 2):
        at = middle + bay * BAY
        for k in range(7):
            baluster(scene, at - 18.0 + 6.0 * k, -2.4, low, high - low)
        scene.thing(4, 2)
        scene.box((at + 22.5, -3.4, low), (at + 41.5, 0, high), STONE, 0.3)
        scene.thing(2, 1)
        scene.raised(at + 25.5, at + 38.5, low + 2.6, high - 2.6, -3.4, 0.7, 0.8, LIGHTER)
    scene.thing(5, 2)
    scene.molding(a, b, [(1, high), (-3.8, high), (-5.0, high + 1.0), (-5.0, high + 3.0), (-4.2, high + 3.8),
                         (1, high + 4.4)], LIGHTER)  # fmt: skip


def corner(side):
    """The stones of a house's corner, long and short by turns, a floor of them."""

    def build(scene, _middle):
        tall = up(FLOOR) / COURSES
        for n in range(-2, COURSES + 3):
            scene.thing(4, 2)
            wide = 15.0 if n % 2 == 0 else 10.5
            a, b = (0.0, wide) if side < 0 else (16.0 - wide, 16.0)
            # Beyond the corner it runs on, so that no end of a stone shows there.
            a, b = (a - 8, b) if side < 0 else (a, b + 8)
            z = up(FLOOR) + n * tall
            scene.raised(a, b, z + 0.5, z + tall - 0.5, -0.45, 2.0, 1.0, LIGHTER)

    return build


# ---------------------------------------------------------------------------------- windows ---


def frame_of_stone(scene, x, z0, z1, color=STONE):
    """The plain stone right round a window's hole, which covers the ends of the house's own lintel and sill."""
    for side in (-1, 1):
        a, b = sorted((side * 13.0, side * x))
        scene.box((a, -2.6, z0), (b, 1.0, z1), color, 0.3)


def sill(scene, half, z0, out=4.0):
    scene.thing(4, 2)
    scene.molding(-half, half, [(1, z0 - 7.6), (-2.8, z0 - 7.6), (-3.0, z0 - 4.6), (-out, z0 - 3.8), (-out, z0 - 1.0),
                                (-out + 0.9, z0 + 0.2), (1, z0 + 0.4)], LIGHTER)  # fmt: skip


def surround(pointed):
    """A window's frame of heavy blocks, long and short by turns, that reach into the brick at its sides, with a fan of
    stones over it in a pediment, pointed or round."""

    def build(scene, middle):
        scene.dx = middle
        _a, _b, z0, z1 = WINDOW
        tall = (z1 - z0) / 5
        for side in (-1, 1):
            for k in range(5):
                scene.thing(4, 2)
                wide, out = (24.0, 3.6) if k % 2 == 0 else (19.0, 3.0)
                a, b = sorted((side * 13.0, side * wide))
                scene.box((a, -out, z0 + k * tall + 0.15), (b, 1.0, z0 + (k + 1) * tall - 0.15), STONE, 0.7)
        sill(scene, 25.5, z0)
        # The fan: five stones that lean from a point below the window's head, the middle one a key.
        head, rise, half = z1 + 0.2, 12.0, 25.0
        apex, deep = (0.0, z1 - 26.0), 2.8

        def over(x):  # the height of the pediment's lower edge
            return head + (rise * (1 - abs(x) / half) if pointed else rise * math.sqrt(max(0.0, 1 - (x / half) ** 2)))

        scene.thing(2, 1)
        prism(
            scene,
            [(-half + 2, head), *((x, over(x) + 0.6) for x in range(-22, 23, 2)), (half - 2, head)],
            -1.6,
            1.0,
            FIELD,
        )
        cuts = (-19.0, -11.4, -4.0, 4.0, 11.4, 19.0)
        for k, (a, b) in enumerate(itertools.pairwise(cuts)):
            scene.thing(3, 2)
            key = k == 2
            z = head + (9.4 if key else 7.4 if k in (1, 3) else 3.4)
            share = (z - apex[1]) / (head - apex[1])
            ring = [(a * 0.86 + 0.25, head - (0.8 if key else 0)), (b * 0.86 - 0.25, head - (0.8 if key else 0)),
                    (b * 0.86 * share - 0.25, z), (a * 0.86 * share + 0.25, z)]  # fmt: skip
            prism(scene, ring, -deep - (1.2 if key else 0.0), 0.0, LIGHTER if key else STONE)
        scene.thing(4, 2)
        for side in (-1, 1):  # what the pediment rests on
            a, b = sorted((side * (half + 1.4), side * 18.4))
            scene.box((a, -4.4, head - 0.4), (b, 0.5, head + 2.4), LIGHTER, 0.3)
        scene.thing(4, 2)
        if pointed:
            for side in (-1, 1):
                prism(scene, [(side * (half + 2.2), head + 1.4), (0, head + rise - 0.2), (0, head + rise + 3.2),
                              (side * (half + 2.2), head + 4.6)], -5.0, 0.5, LIGHTER)  # fmt: skip
        else:
            r = (half**2 + (rise - 1) ** 2) / (2 * (rise - 1))
            turn = math.degrees(math.asin(half / r))
            curved(scene, (0, head + rise - r), r, r + 3.2, 90 + turn + 2, 90 - turn - 2, -5.0, 0.5, LIGHTER, 26)
        scene.dx = 0.0

    return build


def garlanded(scene, middle):
    """The frame of a ground floor's window under a carved garland and a small cornice on two scrolls. It reaches over
    the floor's line, so the wall over it has no band there."""
    scene.dx = middle
    _a, _b, z0, z1 = WINDOW
    scene.thing(4, 2)
    frame_of_stone(scene, 19.0, z0, z1)
    scene.thing(3, 1)
    scene.box((-19.0, -2.6, z1), (19.0, 1.0, z1 + 4.6), STONE, 0.3)
    for side in (-1, 1):
        scene.thing(2, 1)
        a, b = sorted((side * 14.6, side * 16.0))
        scene.box((a, -3.4, z0 + 1), (b, -2.0, z1 + 2.6), LIGHTER, 0.2)
    scene.box((-16.0, -3.4, z1 + 1.4), (16.0, -2.0, z1 + 2.8), LIGHTER, 0.2)
    sill(scene, 21.0, z0)
    scene.thing(3, 1)
    scene.box((-17.6, -1.6, z1 + 4.6), (17.6, 1.0, z1 + 15.0), FIELD)
    garland(scene, -15.0, 15.0, z1 + 13.0, 5.6, -3.0, 1.7)
    scene.thing(3, 1)
    scene.ball((0, -3.6, z1 + 12.6), (2.6, 1.8, 2.4), LIGHTER, around=12, down=8)
    for side in (-1, 1):
        scene.thing(4, 2)
        scene.tube(line(spiral(side * 19.4, z1 + 11.4, 3.0, 1.4, 1.6, side), -2.6), 1.2, LIGHTER, 7)
        scene.thing(3, 1)
        scene.tube(line([(side * 20.6, z1 + 8.6), (side * 21.0, z1 + 4.0), (side * 20.0, z1 - 1.0)], -2.0),
                   [1.6, 1.3, 0.5], STONE, 7)  # fmt: skip
    z = z1 + 15.0
    scene.thing(4, 2)
    scene.molding(
        -23.0, 23.0, [(1, z), (-3.0, z), (-3.8, z + 1.4), (-5.6, z + 2.0), (-5.6, z + 4.2), (1, z + 5.8)], LIGHTER
    )
    scene.dx = 0.0


# ---------------------------------------------------------------------------------- reliefs ---


def horns(scene, middle):
    """Two horns of plenty bound together on a panel sunk in the wall."""
    scene.dx = middle
    z0, z1 = up(FLOOR + 17), up(FLOOR + 53)
    scene.thing(4, 2)
    scene.box((-25, 1.6, z0), (25, 3.0, z1), FIELD)
    for side in (-1, 1):
        scene.thing(4, 2)
        path = [(side * x, z0 + z) for x, z in ((-5, 4.0), (1, 5.4), (7, 8.6), (12, 14.0), (14.6, 21.0), (15.0, 27.0))]
        scene.tube(line(path, 0.2), [1.2, 2.4, 3.6, 4.6, 5.4, 6.0], LIGHTER if side > 0 else STONE, 14)
        for k in (2, 3, 4):  # the bands of the horn
            x, z = path[k]
            scene.thing(1, 1)
            slope = (path[k + 1][0] - path[k - 1][0], path[k + 1][1] - path[k - 1][1])
            long = math.hypot(*slope)
            r = (3.8, 4.8, 5.6)[k - 2]
            px, pz = -slope[1] / long * r, slope[0] / long * r
            bow = [(x + px * t, 0.2 - r * math.sqrt(max(0.0, 1 - t * t)) - 0.2, z + pz * t) for t in
                   (-0.95, -0.6, 0, 0.6, 0.95)]  # fmt: skip
            scene.tube(bow, 0.6, STONE_DARK, 6)
        scene.thing(3, 1)
        scene.tube(line([(side * 8.6, z0 + 27.6), (side * 21.4, z0 + 27.6)], -1.4), 1.6, LIGHTER, 8)
        fruit(scene, side * 15.0, -0.8, z0 + 35.0, 7.6, side)
        for x, z, lean in ((23.0, 31.0, 1), (6.4, 32.0, -1)):  # leaves that hang over the rim
            scene.thing(2, 1)
            scene.ball((side * x, -0.6, z0 + z), (1.6, 1.2, 3.2), STONE, turn=lean * 0.4, around=8, down=6)
        scene.thing(3, 1)  # the ends of the ribbon
        tail = [(side * u, z0 + v) for u, v in ((3, 5), (9, 3.2), (13, 5.2), (17, 2.8), (22, 5.6))]
        scene.tube(line(tail, 0.4), [1.4, 1.2, 1.6, 1.3, 0.6], STONE, 7)
    scene.thing(3, 1)
    scene.box((-3.6, -4.0, z0 + 3.0), (3.6, 1.0, z0 + 9.0), LIGHTER, 1.0)
    curved(scene, (0, z0 + 14.0), 4.2, 7.0, 170, 10, -1.0, 1.6, STONE, 12)
    scene.dx = 0.0


HORNS_HOLE = (BAY / 2 - 24.0, BAY / 2 + 24.0, up(FLOOR + 17), up(FLOOR + 53))


def roundel(scene, middle):
    """A round relief: a winged figure in a long robe who holds a lyre over a low altar."""
    scene.dx = middle
    since, z, r = len(scene.lines), up(FLOOR + 35), 20.0
    scene.thing(4, 2)
    prism(scene, arc((0, z), r + 1.0, 0, 360, 40)[:-1], -1.0, 0.5, FIELD)
    scene.thing(4, 2)
    scene.tube(line(arc((0, z), r, 0, 360, 48), -1.4), 1.5, LIGHTER, 8)
    scene.thing(1, 1)
    scene.tube(line(arc((0, z), r - 3.4, 0, 360, 48), -1.2), 0.6, STONE, 6)
    y = -1.6
    for k in range(7):  # the wing, folded down behind her
        a, long = math.radians(-22 - 9.5 * k), 9.0 + 2.0 * k
        root = (2.4, z + 9.0 - 0.6 * k)
        tip = (root[0] + long * math.cos(a), root[1] + long * math.sin(a) + 1.0)
        middle_of = ((root[0] + tip[0]) / 2 + 1.6, (root[1] + tip[1]) / 2 + 1.6)
        scene.thing(2, 1)
        scene.tube(line([root, middle_of, tip], y - 0.1 * k), [1.5, 1.8, 0.8], LIGHTER if k % 2 else STONE, 7)
    scene.thing(3, 1)  # the robe, wider to its hem, with its folds
    for k in range(5):
        u = -3.4 + 1.7 * k
        fold = [(u * 0.7 - 0.6, z + 7.0), (u * 0.8, z - 2.0), (u * 1.35 + 0.6, z - 15.0)]
        scene.tube(line(fold, y - 1.0), [1.5, 1.6, 1.7], LIGHTER if k % 2 == 0 else STONE, 8)
    scene.thing(3, 1)
    scene.ball((-0.8, y - 1.4, z + 8.0), (3.4, 1.8, 3.4), LIGHTER, around=12, down=8)
    scene.thing(3, 1)
    scene.ball((-1.6, y - 1.6, z + 13.8), (2.4, 1.8, 2.9), LIGHTER, around=12, down=8)
    scene.thing(3, 1)
    scene.tube(line([(-1.8, z + 8.6), (-6.0, z + 5.4), (-9.0, z + 8.4)], y - 1.8), [1.3, 1.1, 0.9], LIGHTER, 7)
    scene.thing(2, 1)
    lyre = [(-7.6, z + 6.0), (-11.0, z + 8.4), (-11.0, z + 13.6)], [(-7.6, z + 6.0), (-6.4, z + 9.0), (-7.2, z + 14.4)]
    for bow in lyre:
        scene.tube(line(bow, y - 1.2), 0.8, STONE, 6)
    scene.thing(3, 1)
    scene.box((-13.0, y - 1.0, z - 13.0), (-7.0, 0, z - 1.6), STONE, 0.4)
    scene.box((-14.0, y - 1.6, z - 1.6), (-6.0, 0, z + 0.2), LIGHTER, 0.3)
    taller(scene, since, z)
    scene.dx = 0.0


# The two reliefs once more at the size they have in the photos against a window there (README.md, "How large the small
# ones are"), modelled anew: the same things of fewer and thicker shapes, since a line round every leaf and feather
# would fill them at that size. All of it is one stone, darker only where it lies deeper.
SMALL_RING = 11.0  # half the ring's width, over all
SMALL_PANEL = (11.0, 13.0)  # half the panel's width, and its height on the picture
SMALL_AT = FLOOR + 36.5  # the middle of both, at the middle of the windows beside them


def small_roundel(scene, middle):
    """The winged figure in her ring, as wide as a sheet of paper: a robe, a head, one wing, a lyre on an altar."""
    scene.dx = middle
    since, z, r, y = len(scene.lines), up(SMALL_AT), SMALL_RING - 1.0, -1.0
    scene.thing(3, 0)
    prism(scene, arc((0, z), r + 0.4, 0, 360, 40)[:-1], -0.6, 0.5, DEEP)
    scene.thing(3, 0)
    scene.tube(line(arc((0, z), r, 0, 360, 48), -1.0), 1.0, LIGHTER, 8)
    for k, (root, bow, tip) in enumerate((  # the wing: three feathers that part toward their ends
        ((2.0, 4.4), (6.6, 5.0), (8.2, -2.6)),
        ((2.0, 3.6), (5.0, 2.4), (6.2, -5.0)),
        ((1.8, 2.8), (3.4, 0.6), (4.2, -6.4)),
    )):  # fmt: skip
        feather = [(x, z + h) for x, h in (root, bow, ((bow[0] + tip[0]) / 2 + 0.5, (bow[1] + tip[1]) / 2), tip)]
        scene.thing(1, 0)
        scene.tube(line(feather, y - 0.2 * k), [0.9, 1.2, 0.9, 0.4], STONE, 8)
    scene.thing(2, 0)  # the robe, wide at its hem
    scene.tube(line([(-1.2, z + 4.0), (-1.0, z - 0.5), (-0.4, z - 6.4)], y - 1.6), [1.5, 1.6, 2.3], LIGHTER, 12)
    scene.thing(2, 0)
    scene.ball((-1.5, y - 2.0, z + 7.0), (1.7, 1.4, 1.8), LIGHTER, around=14, down=10)
    scene.thing(0, 0)
    scene.tube(line([(-1.4, z + 3.6), (-3.6, z + 1.8), (-5.4, z + 3.6)], y - 2.0), [0.9, 0.8, 0.7], LIGHTER, 8)
    for side in (-1, 1):
        bow = [(-5.6, z + 1.6), (-5.8 + side * 1.3, z + 3.4), (-5.8 + side * 1.0, z + 5.6)]
        scene.tube(line(bow, y - 1.0), 0.55, STONE, 7)
    scene.thing(1, 0)
    scene.box((-7.2, y - 1.4, z - 5.6), (-4.6, 0, z), STONE, 0.3)
    scene.box((-7.8, y - 1.8, z), (-4.2, 0, z + 1.2), LIGHTER, 0.2)
    taller(scene, since, z)
    scene.dx = 0.0


def small_horns(scene, middle):
    """The two horns of plenty on a sunk panel, as they stand over an opening: two thick horns that wind out of one
    knot, a rim to each and a heap of fruit on it."""
    scene.dx = middle
    half, tall = SMALL_PANEL
    z0, z1, k = up(SMALL_AT - tall / 2), up(SMALL_AT + tall / 2), half / 11.0
    scene.thing(3, 0)
    scene.box((-half - 1, 1.0, z0 - 1), (half + 1, 2.0, z1 + 1), DEEP)
    for side in (-1, 1):
        scene.thing(3, 0)
        path = [(side * x * k, z0 + h * k) for x, h in ((0.6, 3.6), (3.2, 2.8), (6.0, 4.2), (7.0, 8.4))]
        scene.tube(line(path, 0.0), [0.6 * k, 1.3 * k, 1.9 * k, 2.5 * k], STONE, 12)
        scene.thing(3, 0)  # the rim, and the fruit heaped on it
        scene.tube(line([(side * 4.4 * k, z0 + 9.2 * k), (side * 9.6 * k, z0 + 9.2 * k)], -1.8), 0.7 * k, LIGHTER, 8)
        for (x, h), r, tone in (((4.8, 12.0), 1.8, STONE), ((9.2, 12.0), 1.8, STONE), ((7.0, 13.2), 2.1, LIGHTER)):
            scene.thing(2, 0)
            scene.ball((side * x * k, -1.4, z0 + h * k), (r * k, r * k * 0.8, r * k), tone, around=12, down=9)
        scene.thing(2, 0)  # an end of the ribbon
        scene.tube(line([(side * 0.8 * k, z0 + 5.4 * k), (side * 2.6 * k, z0 + 8.2 * k)], 0.2), 0.7, STONE, 7)
    scene.thing(3, 0)
    scene.ball((0, -1.8, z0 + 3.8 * k), (1.5 * k, 1.4, 1.7 * k), LIGHTER, around=12, down=9)
    scene.dx = 0.0


def small_hole():
    half, tall = SMALL_PANEL
    return (BAY / 2 - half, BAY / 2 + half, up(SMALL_AT - tall / 2), up(SMALL_AT + tall / 2))


# ---------------------------------------------------------------------------------- entrances ---


def steps(scene, half, inner, deep):
    scene.thing(4, 2)
    scene.box((-half, -4.4, 0), (half, deep, 2.4), STEP, 0.4)
    scene.thing(3, 2)
    scene.box((-inner, 0.8, 2.4), (inner, deep, 4.8), blend(STEP, "ffffff", 0.08), 0.3)


def arched_door(scene, half, spring, y, burnt, foot=4.8):
    """What stands in an arched opening at the depth `y`: two leaves of dark wood with a pane behind iron in each, and a
    fan of glass over them. After a fire one leaf is gone, the other charred, and boards are nailed across."""
    wood, light, dark = (CHAR_LIGHT, CHAR, CHAR_DARK) if burnt else (OAK, OAK_LIGHT, OAK_DARK)
    top = spring - 1.0
    scene.thing(4, 2)  # the frame, and over the leaves its beam
    for side in (-1, 1):
        a, b = sorted((side * half, side * (half - 1.8)))
        scene.box((a, y - 0.8, foot), (b, y + 3.0, spring), dark)
    curved(scene, (0, spring), half - 1.8, half + 0.6, 180, 0, y - 0.8, y + 3.0, dark, 18)
    scene.box((-half, y - 1.0, top), (half, y + 2.6, top + 2.2), dark, 0.3)
    inner = half - 1.8
    if burnt:
        room(scene, -inner, inner, y + 4, y + 40, foot, spring + half, CHAR, CHAR_DARK, 0,
             boards(-inner, inner, y + 4, y + 40, foot))  # fmt: skip
        scene.thing(3, 2)
        scene.tube([(-10, y + 9, foot), (5, y + 24, foot + 46)], 1.6, CHAR_LIGHT, 4)
    else:
        scene.thing(0, 0)
        prism(scene, [(-half, foot), (half, foot), *arc((0, spring), half, 0, 180, 16)], y + 5.0, y + 6.0, "4a3b34")
        for k in range(5):  # the fan: five panes between its bars
            a, b = 180 - 36 * k - 2, 180 - 36 * (k + 1) + 2
            ring = [*arc((0, spring + 1.4), 4.0, a, b, 3), *arc((0, spring + 1.4), inner - 1.4, b, a, 5)]
            prism(scene, ring, y + 1.2, y + 1.7, "ffffff", kind="glass")
    scene.thing(1, 1)
    for k in range(1, 5):
        a = math.radians(180 - 36 * k)
        ends = [(r * math.cos(a), spring + 1.4 + r * math.sin(a)) for r in (3.4, inner)]
        scene.tube(line(ends, y + 0.6), 0.6, IRON, 6)
    scene.tube(line(arc((0, spring + 1.4), 3.8, 180, 0, 10), y + 0.6), 0.6, IRON, 6)
    for side in (-1, 1) if not burnt else (1,):
        a, b = sorted((side * 0.2, side * inner))
        scene.thing(3, 2)
        scene.box((a, y + 0.6, foot), (b, y + 2.4, top), wood, 0.2)
        a, b = a + 1.6, b - 1.6
        scene.panel(a, b, foot + 2.0, foot + 13.0, y - 0.4, 0.9, light, wood)
        if burnt:
            scene.panel(a, b, foot + 15.0, top - 4.0, y - 0.4, 0.9, light, dark)
            continue
        scene.frame(a, b, foot + 15.0, top - 2.0, y - 0.4, y + 1.0, 1.0, light, 0.2)
        scene.thing(0, 0)
        scene.box((a + 1, y + 0.3, foot + 16), (b - 1, y + 0.6, top - 3), "46525a")
        scene.glass(a + 1, b - 1, foot + 16.0, top - 3.0, y, lean=0.01 * side)
        scene.thing(1, 1)
        x = (a + b) / 2
        scene.tube(line([(x, foot + 16), (x, top - 3)], y - 0.6), 0.45, IRON, 6)
        for z in (foot + 20.5, top - 8.0):
            for way in (-1, 1):
                scene.tube(line(spiral(x + way * 1.9, z, 1.7, 1.0, math.pi, way, 12), y - 0.6), 0.35, IRON, 5)
        scene.thing(2, 1)
        scene.ball((side * 2.4, y - 0.8, foot + 22.0), (0.9, 0.8, 0.9), BRASS, around=10, down=7)
        scene.box((side * 2.4 - 0.7, y - 0.1, foot + 17.6), (side * 2.4 + 0.7, y + 0.4, foot + 24.0), BRASS_DARK)
    for k, (a, b) in enumerate((((-half, 40.0), (half, 43.0)), ((-half, 21.0), (half, 18.0)))) if burnt else ():
        kit.plank(scene, a, b, 6.0, y - 1.6, 1.0, RAW[k])


def broken_pediment(scene, middle, burnt=False):
    """The first way: an arched door in a wide stone frame under a round pediment that is broken in its middle, where a
    vase stands before the window above."""
    scene.dx = middle
    half, spring = 16.0, 52.0
    steps(scene, 24.0, 16.4, 9.0)
    arched_door(scene, half, spring, 5.0, burnt)
    scene.thing(4, 2)
    arched(scene, half, spring, 30.0, 80.0, -2.4, 6.0, STONE)
    for r, out, wide in ((17.6, 3.6, 1.5), (23.0, 3.0, 1.0)):  # the two rounds that follow the opening
        scene.thing(2, 1)
        path = [(-r, 6.0), *arc((0, spring), r, 180, 0, 24), (r, 6.0)]
        scene.tube(line(path, -out + wide * 0.6), wide, LIGHTER, 8)
    for side in (-1, 1):
        scene.thing(4, 2)
        a, b = sorted((side * 30.0, side * 36.0))
        scene.box((a, -1.6, 0), (b, 1.0, 80.0), blend(STONE, STONE_DARK, 0.35), 0.3)
        scene.thing(4, 2)
        a, b = sorted((side * 16.6, side * 37.0))
        scene.box((a, -4.2, 0), (b, 1.0, 6.0), STONE_DARK, 0.4)
        scene.thing(3, 1)  # a rosette in the corner over the arch, and a scroll at the frame's side
        scene.turned_out((side * 24.6, -2.4, 73.4), [(3.0, 0), (3.0, 1.0), (2.0, 1.4), (1.0, 2.0)], LIGHTER, 14)
        scene.thing(4, 2)
        scene.tube(line(spiral(side * 34.6, 74.0, 3.6, 1.4, 1.4, side), -2.6), 1.4, LIGHTER, 8)
        scene.thing(3, 1)
        scene.tube(line([(side * 36.6, 71.0), (side * 37.4, 63.0), (side * 35.6, 55.0), (side * 34.0, 50.0)], -2.2),
                   [1.8, 1.7, 1.2, 0.5], STONE, 8)  # fmt: skip
    garland(scene, -13.0, 13.0, 80.4, 3.8, -3.6, 1.6)
    scene.thing(4, 2)
    z = 80.0
    scene.molding(-40.0, 40.0, [(1, z), (-3.4, z), (-4.4, z + 1.8), (-6.4, z + 2.6), (-6.4, z + 5.4), (-5.4, z + 6.2),
                                (1, z + 7.4)], LIGHTER)  # fmt: skip
    foot, center, r = z + 6.8, (0.0, 80.6), 39.4
    for side in (-1, 1):  # the field in each half, and the bent beam over it that ends at the window
        scene.thing(3, 2)
        ends = [(x, center[1] + math.sqrt(max(0.0, r * r - x * x)) - 1.0) for x in range(16, 39, 2)]
        prism(scene, [(side * x, h) for x, h in ((16, foot), (37.6, foot), *reversed(ends))], -1.8, 1.0, FIELD)
        scene.thing(3, 1)
        inside = [(side * u, foot + v) for u, v in ((16.4, 13.0), (18.0, 7.0), (22.0, 3.4), (28.0, 2.2))]
        scene.tube(line(inside, -2.4), [1.2, 1.6, 1.4, 0.6], STONE, 8)
        a0, a1 = 9.0, 63.0
        if side < 0:
            a0, a1 = 180 - a0, 180 - a1
        for low, high, out, color in ((r - 4.2, r - 1.6, 4.4, STONE), (r - 1.6, r + 1.8, 6.6, LIGHTER)):
            scene.thing(4, 2)
            curved(scene, center, low, high, a0, a1, -out, 1.0, color, 18)
    scene.thing(4, 2)  # the wall in the gap up to the window's sill, and the vase on its foot
    scene.box((-16.4, -1.4, foot), (16.4, 1.0, up(FLOOR + 15)), FIELD)
    scene.thing(4, 2)
    scene.box((-4.6, -6.0, foot - 0.4), (4.6, -0.6, foot + 4.0), STONE, 0.4)
    scene.thing(4, 2)
    vase = [(2.6, 0), (2.8, 0.8), (1.4, 2.2), (1.6, 3.2), (4.4, 6.2), (5.4, 9.6), (5.0, 12.0), (3.6, 13.6), (4.2, 14.6)]
    scene.turned((0, -3.4, foot + 4.0), vase, LIGHTER, 24, squash=0.7)
    scene.thing(2, 1)
    scene.turned(
        (0, -3.4, foot + 18.4), [(3.8, 0), (3.8, 1.4), (2.6, 3.6), (1.0, 5.4), (0.1, 6.0)], STONE, 18, squash=0.7
    )
    for k in range(-2, 3):
        scene.thing(1, 1)
        scene.tube([(k * 1.0, -5.6, foot + 8.2), (k * 2.1, -7.0 + abs(k) * 0.5, foot + 14.0)], 0.5, STONE_DARK, 5)
    scene.dx = 0.0


def framed_above(scene, middle, burnt=False):
    """The second way: a low arched portico between two pilasters, and on it a second, smaller frame of stone round the
    window above, two columns and a pointed pediment, with scrolls and fruit at its sides."""
    scene.dx = middle
    half, spring, lift = 17.0, 49.0, 7.0
    steps(scene, 24.0, 17.4, 14.0)
    arched_door(scene, half, spring, 10.0, burnt)
    scene.thing(4, 2)
    arched(scene, half, spring, 26.0, 66.0 + lift, -1.8, 11.0, STONE)
    scene.thing(2, 1)
    path = [(-19.0, 5.0), *arc((0, spring), 19.0, 180, 0, 24), (19.0, 5.0)]
    scene.tube(line(path, -1.8), 1.3, LIGHTER, 8)
    for side in (-1, 1):  # the pilasters: a sunk field in the shaft, a foot, a capital of leaves
        x = side * 32.0
        scene.thing(4, 2)
        scene.box((x - 6.0, -3.6, 5.0), (x + 6.0, 1.0, 58.0 + lift), STONE, 0.3)
        for u in (-2.6, 0.0, 2.6):
            scene.thing(1, 1)
            scene.box((x + u - 0.6, -3.9, 9.0), (x + u + 0.6, -3.0, 55.0 + lift), STONE_DARK, 0.1)
        scene.thing(4, 2)
        scene.box((x - 7.2, -4.4, 0), (x + 7.2, 1.0, 5.4), STONE_DARK, 0.4)
        scene.thing(3, 1)
        scene.box((x - 6.8, -4.8, 58.0 + lift), (x + 6.8, 1.0, 60.0 + lift), LIGHTER, 0.3)
        for u in (-4.4, 0.0, 4.4):
            scene.ball((x + u, -4.4, 62.2 + lift), (2.1, 1.4, 2.6), LIGHTER, around=10, down=7)
        scene.box((x - 7.2, -5.2, 64.4 + lift), (x + 7.2, 1.0, 66.4 + lift), LIGHTER, 0.3)
        scene.thing(3, 1)
        scene.turned_out((side * 22.6, -1.8, 61.0 + lift), [(2.2, 0), (2.2, 0.8), (1.2, 1.6)], LIGHTER, 12)
    scene.thing(4, 2)
    scene.box((-39.0, -3.4, 66.0 + lift), (39.0, 1.0, 71.4 + lift), STONE, 0.3)
    for k in range(20):
        scene.thing(1, 1)
        x = -37.0 + 74.0 * (k + 0.5) / 20
        scene.box((x - 1.0, -4.8, 71.2 + lift), (x + 1.0, -1.0, 73.2 + lift), LIGHTER, 0.1)
    scene.thing(4, 2)
    z = 73.0 + lift
    scene.molding(-41.0, 41.0, [(1, z), (-5.0, z), (-6.6, z + 1.0), (-6.6, z + 3.4), (1, z + 4.6)], LIGHTER)
    scene.thing(3, 1)  # the hood that bends up over the arch, its field carved
    prism(
        scene, [(-19.0, 66.0 + lift), *arc((0, 58.8 + lift), 20.4, 159, 21, 20), (19.0, 66.0 + lift)], -5.0, 0.0, FIELD
    )
    garland(scene, -11.0, 11.0, 74.6 + lift, 4.0, -5.8, 1.4)
    scene.thing(4, 2)
    curved(scene, (0, 58.8 + lift), 20.4, 23.8, 162, 18, -7.2, 0.0, LIGHTER, 24)
    # The frame of the window above.
    _a, _b, z0, z1 = WINDOW
    foot = 77.0 + lift
    scene.thing(4, 2)
    scene.box((-28.0, -2.4, foot), (28.0, 1.0, z0 - 7.0), STONE, 0.3)
    for k in range(7):
        baluster(scene, -15.6 + 5.2 * k, -4.2, foot + 5.0, z0 - 7.0 - foot - 5.0, 1.9)
    sill(scene, 28.6, z0, 6.4)
    scene.thing(3, 2)
    frame_of_stone(scene, 27.0, z0, z1, FIELD)
    for side in (-1, 1):
        x = side * 20.6
        scene.thing(3, 2)
        scene.box((x - 3.6, -5.2, z0), (x + 3.6, -1.0, z0 + 2.4), LIGHTER, 0.2)
        scene.turned((x, -3.0, z0 + 2.4), [(2.9, 0), (2.5, 1.4), (2.6, 14), (2.2, z1 - z0 - 6.4)], LIGHTER, 20)
        scene.thing(2, 1)
        scene.box((x - 3.6, -5.6, z1 - 4.0), (x + 3.6, -1.0, z1 - 0.6), LIGHTER, 0.4)
    scene.thing(4, 2)
    scene.box((-27.0, -4.4, z1 - 0.6), (27.0, 1.0, z1 + 4.2), STONE, 0.3)
    head = z1 + 4.2
    scene.thing(2, 1)
    prism(scene, [(-25.0, head), (25.0, head), (0, head + 9.0)], -3.4, 0.5, FIELD)
    scene.thing(4, 2)
    for side in (-1, 1):
        slope = [(side * 28.4, head - 0.4), (0, head + 7.8), (0, head + 10.8), (side * 28.4, head + 2.4)]
        prism(scene, slope, -6.0, 0.5,
              LIGHTER)  # fmt: skip
    scene.thing(1, 1)
    scene.turned_out((0, -3.4, head + 3.4), [(1.7, 0), (1.7, 0.9), (0.8, 1.4)], LIGHTER, 12)
    for side in (-1, 1):  # at its sides a long scroll that leans on the frame, and a heap of fruit at its foot
        scene.thing(4, 2)
        body = [(side * u, foot + v) for u, v in ((28.6, 43.0), (29.6, 35.0), (31.6, 27.0), (34.0, 20.0), (35.0, 13.0))]
        scene.tube(line(body, -1.8), [1.6, 2.8, 3.4, 3.4, 3.0], STONE, 9)
        scene.thing(3, 1)
        scene.tube(line(spiral(side * 32.4, foot + 9.4, 4.4, 1.5, 0.6, side), -2.8), 1.4, LIGHTER, 8)
        fruit(scene, side * 37.6, -3.0, foot + 13.0, 6.2, side)
        scene.thing(3, 1)
        scene.tube(line(spiral(side * 29.6, foot + 44.0, 2.6, 1.2, 3.6, side, 14), -2.4), 1.0, LIGHTER, 7)
    scene.dx = 0.0


def face(scene, y, z):
    """The woman's head on its scroll, `z` where her chin is: a wreath on her parted hair and a veil that falls beside
    her cheeks, the bracket darker behind her. Under the camera her face is 11 px wide and 13 high, so her hair
    is the stone's own tone in its shade, never a color, and her eyes, nose and mouth are darker places in the stone
    with no line round them."""
    since, bracket, hair = len(scene.lines), blend(STONE_DARK, "2c2422", 0.34), blend(STONE_DARK, "2c2422", 0.26)
    pale, dim = blend(STONE, "ffffff", 0.34), blend(STONE, HOLLOW, 1.0)
    scene.thing(4, 2)
    scene.box((-10.6, -2.6, z - 5), (10.6, 1.0, z + 17.0), bracket, 0.5)
    scene.thing(3, 1)
    scene.box((-12.0, -6.0, z + 16.8), (12.0, 1.0, z + 18.4), LIGHTER, 0.4)
    scene.thing(3, 1)  # the scroll under her, with a volute at each end
    scene.tube([(-6.4, y - 0.6, z - 4.0), (6.4, y - 0.6, z - 4.0)], 1.7, STONE, 12)
    for side in (-1, 1):
        scene.thing(2, 1)
        scene.turned_out((side * 7.0, y - 1.8, z - 3.8), [(2.0, 0), (2.0, 0.8), (1.0, 1.1), (1.0, 1.6)], STONE, 14)
    scene.thing(0, 0)
    scene.tube([(0, y, z - 3.4), (0, y - 1.0, z + 4.0)], 3.0, dim, 12)
    for side in (-1, 1):  # the veil in two folds, wider to her shoulders
        for out, tone in ((0.0, STONE), (1.9, LIGHTER)):
            scene.thing(2, 1)
            fall = [(side * (5.4 + out * 0.6), z + 14.0), (side * (7.2 + out * 0.8), z + 9.0),
                    (side * (7.4 + out), z + 3.0), (side * (6.6 + out * 1.5), z - 2.4)]  # fmt: skip
            scene.tube(line(fall, y + 0.6 - out * 0.4), [1.4, 1.5, 1.6, 1.9], tone, 9)
    scene.thing(2, 0)
    scene.ball((0, y - 1.0, z + 9.4), (6.9, 3.6, 6.4), hair, around=24, down=14)
    for side in (-1, 1):  # her hair, down to the jaw
        lock = [(side * 0.1, z + 13.4, y - 5.8), (side * 2.9, z + 12.5, y - 6.2), (side * 5.5, z + 9.8, y - 5.6),
                (side * 6.5, z + 5.6, y - 4.6), (side * 5.8, z + 1.6, y - 4.0)]  # fmt: skip
        scene.tube([(x, d, h) for x, h, d in lock], [1.0, 1.4, 1.3, 1.1, 0.6], hair, 9)
    scene.thing(0, 0)
    for (x, h), (wide, tall), out, tone in (
        ((0, 7.8), (6.1, 6.4), 2.8, STONE), ((0, 3.0), (4.2, 4.4), 3.0, STONE),
        ((0.8, 8.0), (5.2, 6.0), 3.7, pale), ((0.5, 3.0), (3.4, 4.0), 4.0, pale),
    ):  # fmt: skip
        scene.ball((x, y - out, z + h), (wide, 3.6, tall), tone, around=26, down=18)
    for side in (-1, 1):
        scene.ball((side * 2.7 + 0.2, y - 7.2, z + 8.4), (1.35, 0.7, 0.8), dim, around=12, down=8)
    scene.ball((-0.7, y - 7.4, z + 6.6), (0.6, 0.6, 1.4), blend(pale, dim, 0.6), around=10, down=8)
    scene.ball((0.4, y - 7.6, z + 7.0), (0.7, 0.9, 1.8), blend(pale, "ffffff", 0.35), around=10, down=8)
    scene.ball((0.3, y - 7.8, z + 3.9), (1.6, 0.7, 0.55), dim, around=10, down=6)
    for side in (-1, 1):  # the wreath: leaves that lie over each other from her ears to a flower over the brow
        for k in range(5):
            a = math.radians(6 + 18.0 * k)
            at = (side * 7.4 * math.cos(a), y - 6.2 - 0.12 * k, z + 12.0 + 4.0 * math.sin(a))
            scene.thing(1, 1)
            scene.ball(at, (1.1, 1.2, 1.9), (LIGHTER, STONE)[k % 2], turn=side * (0.9 - a), around=9, down=7)
    scene.thing(1, 1)
    scene.ball((0, y - 7.2, z + 16.0), (1.7, 1.2, 1.4), LIGHTER, around=10, down=7)
    taller(scene, since, z)


def under_a_face(scene, middle, burnt=False):
    """The third: an arch of large blocks with a woman's head for its keystone, and over her a small balcony before the
    window above."""
    scene.dx = middle
    half, spring = 17.0, 42.0
    steps(scene, 24.0, 17.4, 14.0)
    arched_door(scene, half, spring, 10.0, burnt)
    scene.thing(3, 2)
    arched(scene, half + 0.6, spring, 34.0, 80.0, -0.8, 11.0, JOINT)
    for side in (-1, 1):
        for k in range(3):  # the blocks beside the opening, and the fan of blocks round the arch
            scene.thing(3, 2)
            a, b = sorted((side * half, side * (36.0 if k % 2 == 0 else 31.0)))
            scene.box((a, -2.6, 14.0 * k + 0.3), (b, 9.0, 14.0 * (k + 1) - 0.3), STONE, 0.6)
        for k in range(4):
            a0, a1 = 18.0 * k + 0.6, 18.0 * (k + 1) - 0.6
            scene.thing(3, 2)
            far = 36.0 if k == 0 else 33.0 if k == 1 else 32.0
            low = [(side * x, h) for x, h in arc((0, spring), half, a0, a1, 6)]
            a, b = math.radians(a0), math.radians(a1)
            top = 37.0
            high = [(min(far, top / max(math.sin(t), 0.01) * math.cos(t)), min(top, far * math.tan(t))) for t in (b, a)]
            outer = [(side * x, spring + h) for x, h in high]
            if k == 1:
                outer = [outer[0], (side * far, spring + min(top, far * math.tan(b))), outer[1]]
            prism(scene, [*low, *outer], -2.6, 9.0, STONE if k % 2 else LIGHTER)
    face(scene, -4.0, spring + half + 5.0)
    low = up(FLOOR + 6)
    for side in (-1, 1):  # the balcony's two brackets
        for k, (out, tall) in enumerate(((11.0, 3.4), (8.0, 7.0), (4.6, 11.0))):
            scene.thing(3, 1)
            a, b = side * 26.0 - 3.6, side * 26.0 + 3.6
            scene.box((a, -out, low - tall), (b, 1.0, low - tall + 3.8 + k * 0.2), STONE, 0.8)
    scene.thing(5, 2)
    scene.molding(
        -34.0, 34.0, [(1, low), (-11.4, low), (-13.0, low + 1.4), (-13.0, low + 4.0), (1, low + 4.4)], LIGHTER
    )
    foot, high = low + 4.2, 11.6
    for k in range(9):
        baluster(scene, -22.4 + 5.6 * k, -10.4, foot, high, 1.9)
    for side in (-1, 1):
        scene.thing(4, 2)
        scene.box((side * 29.4 - 3.4, -12.4, foot), (side * 29.4 + 3.4, -7.0, foot + high), STONE, 0.4)
        scene.thing(4, 2)
        a, b = sorted((side * 32.4, side * 30.0))
        scene.box((a, -8.0, foot + high), (b, 0.0, foot + high + 2.8), LIGHTER, 0.3)
        baluster(scene, side * 31.2, -4.0, foot, high, 1.6)
    scene.thing(4, 2)
    scene.box((-33.4, -13.2, foot + high), (33.4, -7.4, foot + high + 2.8), LIGHTER, 0.5)
    scene.dx = 0.0


# ---------------------------------------------------------------------------------- the parts ---


def burnt(build, share=SOOTED):
    """What a fire left of a thing of stone: its color gone black by `share`, its shape whole."""

    def blackened(scene, middle):
        since = len(scene.lines)
        build(scene, middle)
        houses.recolored(scene, lambda color, kind: (blend(color, "241f1f", share), kind), since=since)

    return blackened


def burnt_entrance(build):
    """The same of an entrance, whose charred door and new boards keep their own colors."""

    def blackened(scene, middle):
        build(scene, middle, True)
        houses.burnt_colors(scene, {*RAW, "8fa0a3", CHAR, CHAR_LIGHT, CHAR_DARK}, SOOTED)

    return blackened


MIDDLE = make.MIDDLE
WINDOW_AT = make.WINDOW_HOLE
ENTRANCES = {
    "entrance_vase": (broken_pediment, [(-16.0, 16.0, 0.0, 69.0)], 116),
    "entrance_framed": (framed_above, [(-17.0, 17.0, 0.0, 67.0), WINDOW], 142),
    "entrance_face": (under_a_face, [(-17.6, 17.6, 0.0, 60.0)], 100),
}
# Each part: what builds its scene, what shows at its picture's left and lower edges, its size, the row of its ground
# point, and how many bays it takes.
PARTS = {}


def several(build, holes, bays=1, rows=240):
    return lambda: kit.standing(build, bays * BAY, rows, holes)


for _end, _of in (("", lambda b: b), ("_burnt", burnt)):
    _foot, _ledge, _rail, _horns, _roundel = map(_of, (rounded_foot, ledge, balustrade, horns, roundel))
    _few, _ring = _of(small_horns), _of(small_roundel)
    PARTS[f"base{_end}"] = (several(lambda s, b=_foot: b(s, MIDDLE), []), 0, -4, (64, 16), 0, 1)
    PARTS[f"stone_ledge{_end}"] = (several(lambda s, b=_ledge: b(s, MIDDLE), []), 0, 54, (64, 20), 0, 1)
    PARTS[f"balustrade{_end}"] = (several(lambda s, b=_rail: b(s, MIDDLE), []), 0, 52, (64, 28), 0, 1)
    for _side, _name in ((-1, "west"), (1, "east")):
        _build = _of(corner(_side))
        PARTS[f"quoins_{_name}{_end}"] = (several(lambda s, b=_build: b(s, 0), []), 0, 64, (16, 64), 64, 0)
    for _name, _build in (("round", surround(False)), ("pointed", surround(True)), ("garland", garlanded)):
        _blocks = _of(_build)
        _made = several(lambda s, b=_blocks: b(s, MIDDLE), [WINDOW_AT])
        PARTS[f"surround_{_name}{_end}"] = (_made, 0, 72, (64, 72), 64, 1)
    PARTS[f"relief_horns{_end}"] = (several(lambda s, b=_horns: b(s, MIDDLE), [HORNS_HOLE]), 0, 76, (64, 48), 64, 1)
    PARTS[f"relief_roundel{_end}"] = (several(lambda s, b=_roundel: b(s, MIDDLE), []), 0, 76, (64, 48), 64, 1)
    _panel = [small_hole()]
    PARTS[f"relief_horns_small{_end}"] = (several(lambda s, b=_few: b(s, MIDDLE), _panel), 16, 90, (32, 24), 64, 0)
    PARTS[f"relief_roundel_small{_end}"] = (several(lambda s, b=_ring: b(s, MIDDLE), []), 16, 86, (32, 32), 64, 0)
    for _name, (_build, _holes, _high) in ENTRANCES.items():
        _made = burnt_entrance(_build) if _end else _build
        _cut = [(a + BAY, b + BAY, c, d) for a, b, c, d in _holes]
        PARTS[f"{_name}{_end}"] = (several(lambda s, b=_made: b(s, BAY), _cut, 2), 8, -12, (112, _high), 0, 2)


# Where a fire's smoke went up a burnt part's stone, over each of its openings (`smoked`).
WINDOW_HEAD = FLOOR + 53.0
SOOT = {
    "surround_round": ((MIDDLE, 13.0, WINDOW_HEAD, 0.0, 19.0),),
    "surround_pointed": ((MIDDLE, 13.0, WINDOW_HEAD, 0.0, 19.0),),
    "surround_garland": ((MIDDLE, 13.0, WINDOW_HEAD, 0.0, 19.0),),
    "entrance_vase": ((BAY, 16.0, 38.0, 12.0, 24.0),),
    "entrance_framed": ((BAY, 17.0, 34.0, 13.0, 22.0), (BAY, 13.0, WINDOW_HEAD, 0.0, 17.0)),
    "entrance_face": ((BAY, 17.0, 29.0, 13.0, 15.0),),
}
PLUMES = ((-0.42, 0.62, 0.8), (0.12, 0.7, 1.0), (0.66, 0.45, 0.7))  # each: its middle, half its width and its height


def smoked(fine, west, foot, openings):
    """Blackens a burnt part over its openings, on the stone and on the wall beside it, in three ragged steps like the
    soot over the family's burnt windows. Each opening is (its middle, half its width, how high its head begins, how
    much an arch lifts it there, how high the smoke went), in px on the picture."""
    rows, cols = fine.shape[:2]
    x = west + (np.arange(cols) + 0.5) / FINE
    high = (foot + (rows - np.arange(rows) - 0.5) / FINE)[:, None]
    for middle, half, head, arch, tall in openings:
        u = (x - middle) / half
        base = head + arch * np.sqrt(np.clip(1.0 - u**2, 0.0, 1.0))
        for level, (reach, share) in enumerate(((1.0, 0.8), (0.7, 0.68), (0.4, 0.6))):
            lift = np.zeros(cols)
            for at, wide, up_to in PLUMES:
                away = np.abs(u - at - 0.1 * np.sin(x * 0.4 + at * half)) / (wide * (1.0 - 0.1 * level))
                ragged = 0.9 + 0.1 * np.sin(x * 1.3 + at * half + level)
                lift = np.maximum(lift, up_to * (1.0 - np.minimum(away, 1.0) ** 1.4) * ragged)
            lift *= ((1.2 - np.abs(u)) / 0.35).clip(0.0, 1.0)
            sooty = (high >= base) & (high < base + tall * reach * lift)
            stone, wall = sooty & (fine[..., 3] >= 1.0), sooty & (fine[..., 3] < 1.0)
            fine[stone, :3] *= share
            fine[wall, 3] = 1.0 - (1.0 - fine[wall, 3]) * share
    return fine


def places(names):
    """Where each part stands, from its model: its ground point on its picture, how many bays it takes, and an
    entrance's door as a hole of the wall. The window over an entrance or in a surround is a part of its own."""
    rows = []
    for name in sorted(names):
        place = {"ground_point": [0, FLOOR], "bays": 4, "openings": []}
        if name in PARTS:
            _build, west, foot, size, row, bays = PARTS[name]
            middle = size[0] // 2 if "_small" in name else 0  # it stands on its middle, as a sheet does
            place = {"ground_point": [middle or -west, size[1] + foot - row], "bays": bays, "openings": []}
        whole = name.removesuffix("_burnt")
        if whole in ENTRANCES:
            a, b, low, high = ENTRANCES[whole][1][0]
            place["openings"] = [[round(v, 2) for v in (a + BAY, -high * C, b - a, (high - low) * C)]]
        rows.append(f" {json.dumps(name)}: {json.dumps(place)}")
    return "{\n" + ",\n".join(rows) + "\n}\n"


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder the parts go to")
    parser.add_argument("--fine", type=Path, help="a folder for the same eight times finer")
    parser.add_argument("--only", nargs="*", help="these parts alone")
    parser.add_argument("--samples", type=int, default=24, help="rays of light to a fine pixel")
    parser.add_argument("--card", action="store_true", help="render on the graphics card, through CUDA")
    options = parser.parse_args(argv)
    kit.Rendered.CARD = options.card
    walls = {"stone_wall": False, "stone_wall_burnt": True}
    names = [*walls, *PARTS]
    unknown = set(options.only or ()) - set(names)
    if unknown:
        parser.error(f"no such part: {', '.join(sorted(unknown))}")
    for folder in filter(None, (options.out, options.fine)):
        folder.mkdir(parents=True, exist_ok=True)
    for name in options.only or names:
        if name in walls:
            wide = Renders(smooth_wall(walls[name]), across(), 0, 0, (4 * BAY, FLOOR), options.out)
            whole = Picture(wide, options.samples).fine
            save(smaller(whole), options.out / f"{name}.png")
        else:
            build, west, foot, size, _row, _bays = PARTS[name]
            part = kit.Part(build(), west, foot, size, options.out, options.samples)
            whole = part.whole
            if name.endswith("_burnt"):
                smoked(part.fine, west, foot, SOOT.get(name.removesuffix("_burnt"), ()))
            save(smaller(part.fine), options.out / f"{name}.png")
        if options.fine:
            save(whole, options.fine / f"{name}.png")
        print("made", name, flush=True)
    (options.out / "places_stone.json").write_text(places([*walls, *PARTS]))
    print("made places_stone.json", flush=True)


if __name__ == "__main__":
    main()
