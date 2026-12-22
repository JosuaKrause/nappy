"""Renders the carved stone of the public buildings: what fills the wall over a portico, the notched edge along the
wall's head and round the roof, the heads on their piers, the lions and the crouched eagles on the ledge, each whole
and burnt.

Run by Blender, with no window and nothing installed beside it, from the root of the repository:

    blender --background --factory-startup --threads 8 --python-exit-code 1 \
        --python carved.py -- --out DIR [--only NAME ...] [--card]

The wall, the ledge, the light and the camera are those of `azure-lynx-all-the-fronts-2026-12-19`, run from there and
changed in nothing. DIR gets NAME.png at the game's size, and with `--fine FOLDER` FOLDER/NAME.png eight times finer
with the wall it was rendered in. With no `--only` it gets `places_carved.json` too: where each part's ground point is
on its picture and how many bays it takes, in the form of `places.json`.

What is carved is after four photographs of `docs/reference/`: `facade-art-deco-heads-01.jpg` (the two heads, the ox
skull between garlands and wheels), `facade-terracotta-cornice-01.jpg` (the lions on the ledge, the wreaths round their
shields, the row of leaves) and `facade-art-deco-parapet-carvings-01.jpg` with `rooftop-eagle-parapet-01.jpg` (the
eagles, the upright panels, and the notched edge, a parapet of blocks with sloped covers and carved panels between).
"""

import argparse
import json
import math
import sys
from pathlib import Path

sys.dont_write_bytecode = True
RECORDS = Path(__file__).resolve().parent.parent
sys.path[:0] = [
    str(RECORDS / f"azure-lynx-{which}") for which in ("all-the-fronts-2026-12-19", "one-shop-one-door-2026-12-15")
]

import drawing  # noqa: E402
import houses  # noqa: E402
import kit  # noqa: E402
import make  # noqa: E402
from drawing import Scene, blend, save, smaller, up  # noqa: E402
from fronts import BAY, STONE, STONE_DARK  # noqa: E402
from mathutils import Vector  # noqa: E402

LIGHTER = blend(STONE, "ffffff", 0.10)
FIELD = blend(STONE, STONE_DARK, 0.75)  # the ground of a relief, a little darker than what stands out of it
HOLLOW = blend(STONE_DARK, "2c2422", 0.45)  # a socket, a nostril, an open mouth
FLOOR, HEAD = 64, 192  # the line of the floor a filling is rendered on, and the wall's head, in rows
LEDGE = make.LEDGE
TAU = math.tau


# ---------------------------------------------------------------------------------- shapes ---


def lofted(scene, at, rings, color, smooth=False):
    """A thing of cross sections: each ring is (height, [(x, how far out), ...]) with as many points as the others,
    counted round from the west. Flat faces between them, as a mason's chisel leaves them."""
    x0, y0, z0 = at
    n = len(rings[0][1])
    points = [(x0 + x, y0 - out, z0 + z) for z, ring in rings for x, out in ring]
    faces = [
        (k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i)
        for k in range(len(rings) - 1)
        for i in range(n)
    ]
    last = (len(rings) - 1) * n
    faces += [tuple(range(n))[::-1], tuple(range(last, last + n))]
    scene.add(points, faces, color, smooth)


def bulge(half, deep, flat=0.0):
    """A cross section that stands `deep` out of the wall in its middle and meets it `half` to each side; `flat` is the
    share of its width that is level in front."""
    return [(-half, 0.0), (-half * 0.8, deep * 0.6), (-half * max(flat, 0.35), deep), (half * max(flat, 0.35), deep),
            (half * 0.8, deep * 0.6), (half, 0.0)]  # fmt: skip


def beads(scene, path, radius, color):
    for x, y, z in path:
        scene.ball((x, y, z), (radius, radius * 0.8, radius), color, around=10, down=6)


def panel(scene, x0, x1, low, high, rim=3.2):
    """The stone field a filling is carved on: a frame, its ground sunk behind it, a foot and a head that stand out."""
    z0, z1 = up(low), up(high)
    scene.thing(5, 2)
    scene.box((x0, -1.4, z0), (x1, 1.0, z1), FIELD)
    scene.thing(3, 1)
    scene.frame(x0, x1, z0, z1, -3.0, 0.0, rim, STONE, 0.4)
    scene.thing(5, 2)
    scene.molding(x0 - 1.6, x1 + 1.6, [(1, z1 - 1), (-3.4, z1 - 1), (-5.0, z1 + 1.0), (-5.0, z1 + 2.8), (1, z1 + 3.6)],
                  LIGHTER)  # fmt: skip


# ---------------------------------------------------------------------------------- over the portico ---

WIDE = 53.0  # half of a filling, which leaves 11 px of its two bays bare on each side for a pier
LOW, HIGH = FLOOR + 5, FLOOR + 55


def backing(scene, plate):
    """The depth a relief is carved from: the ground of its framed plate, or the wall's own bricks."""
    if not plate:
        return -0.45
    panel(scene, -WIDE, WIDE, LOW, HIGH)
    return -1.4


def ox(scene, middle, plate=False):
    """An ox's skull hung with beads, a garland and a wheel on each side of it, on a framed `plate` or straight on the
    bricks, where it reaches a little wider and hangs from pegs of its own."""
    scene.dx = middle
    y, top, wide = backing(scene, plate), up(FLOOR + (50 if plate else 53)), 29.0 if plate else 33.0
    if not plate:  # what each garland hangs from
        for side in (-1, 1):
            scene.thing(4, 2)
            scene.turned_out((side * 52.0, y, top - 4.0), [(3.0, 0), (3.0, 3.0), (2.0, 4.2)], LIGHTER, 14)
    for side in (-1, 1):
        x, z = side * (34.0 if plate else 36.0), up(FLOOR + 38)
        scene.thing(4, 2)  # the wheel
        ring = [(x + 8.6 * math.cos(TAU * k / 28), y - 1.6, z + 8.6 * math.sin(TAU * k / 28)) for k in range(29)]
        scene.tube(ring, 1.9, STONE, 8)
        for k in range(8):
            a = TAU * (k + 0.5) / 8
            scene.tube([(x, y - 1.0, z), (x + 8 * math.cos(a), y - 1.0, z + 8 * math.sin(a))], 0.9, STONE, 6)
        scene.turned_out((x, y, z), [(3.6, 0), (3.6, 2.2), (2.4, 3.4), (1.0, 3.6)], LIGHTER, 14)
        # The garland, from the horn down under the wheel and up to its ribbon at the panel's edge.
        scene.thing(5, 2)
        path, thick = [], []
        for k in range(15):
            t = k / 14
            path.append((side * (19.0 + wide * t), y - 2.2, up(FLOOR + 45) - 33.0 * (1.0 - (2.0 * t - 1.0) ** 2)))
            thick.append(1.4 + 3.2 * math.sin(math.pi * t))
        scene.tube(path, thick, LIGHTER, 9)
        for k in range(2, 13):  # its bound leaves
            (px, py, pz), r = path[k], thick[k]
            scene.thing(2, 1)
            scene.ball((px, py - r * 0.55, pz), (1.5, 1.2, r * 0.8), STONE, around=8, down=6)
        scene.thing(3, 1)
        beads(scene, [(side * (19.0 + wide + 0.2), y - 1.4, top - 3.0 - 3.6 * k) for k in range(8)], 1.5, STONE)
    # The skull: a broad brow, sockets, the long muzzle and its two nostrils.
    for side in (-1, 1):
        scene.thing(4, 2)
        horn = [(side * u, y - 3.0 - 0.8 * v, top - 7.0 + w) for u, v, w in
                ((8, 0, 0), (13, 1, 0.4), (18, 1.4, 2.4), (21.5, 1.0, 6.4), (22.5, 0.4, 10.0))]  # fmt: skip
        scene.tube(horn, [2.8, 2.6, 2.0, 1.3, 0.5], LIGHTER, 8)
        scene.thing(3, 1)
        beads(scene, [(side * 14.0, y - 1.6, top - 11.0 - 3.4 * k) for k in range(8)], 1.4, STONE)
    scene.thing(5, 2)
    rings = [(0, bulge(3.8, 3.6, 0.5)), (4, bulge(5.6, 5.0, 0.5)), (10, bulge(5.0, 5.6, 0.4)),
             (20, bulge(6.4, 6.4, 0.4)),
             (29, bulge(10.6, 6.2, 0.6)), (35, bulge(10.8, 6.4, 0.7)), (41, bulge(8.6, 5.0, 0.7)),
             (43, bulge(6.4, 2.6, 0.6))]  # fmt: skip
    lofted(scene, (0, y, up(FLOOR + 17)), rings, LIGHTER)
    for side in (-1, 1):
        scene.thing(2, 1)
        scene.ball((side * 6.6, y - 5.2, up(FLOOR + 17) + 27.0), (2.8, 2.2, 3.4), HOLLOW, around=10, down=8)
        scene.ball((side * 2.4, y - 4.8, up(FLOOR + 17) + 5.0), (1.1, 1.4, 2.4), HOLLOW, around=8, down=6)
    scene.dx = 0.0


def lion(scene, x, y, z, r):
    """A lion's head as large as the radius `r` of its mane, looking out of the wall."""
    scene.thing(4, 2)
    scene.turned_out((x, y, z), [(r * 0.9, 0), (r, 1.2), (r * 0.86, 2.6)], STONE, 20)
    scene.thing(2, 1)
    for k in range(13):  # the locks of the mane
        a = math.pi * (-0.36 + 1.72 * k / 12)
        scene.ball((x + r * 0.84 * math.cos(a), y - 2.2, z + r * 0.84 * math.sin(a)), (r * 0.25, 1.6, r * 0.25), STONE,
                   around=8, down=6)  # fmt: skip
    scene.thing(3, 1)
    scene.ball((x, y - 3.0, z + r * 0.10), (r * 0.58, 3.4, r * 0.66), LIGHTER, around=14, down=10)
    for side in (-1, 1):
        scene.ball((x + side * r * 0.56, y - 3.2, z + r * 0.66), (r * 0.17, 1.4, r * 0.19), LIGHTER, around=8, down=6)
        scene.ball((x + side * r * 0.24, y - 6.4, z - r * 0.22), (r * 0.26, 2.0, r * 0.2), LIGHTER, around=10, down=8)
    scene.box((x - r * 0.13, y - 7.4, z - r * 0.12), (x + r * 0.13, y - 3.0, z + r * 0.46), LIGHTER, 0.5)
    scene.thing(1, 1)
    for side in (-1, 1):
        scene.ball((x + side * r * 0.3, y - 5.4, z + r * 0.26), (r * 0.13, 0.9, r * 0.1), HOLLOW, around=8, down=6)
    scene.ball((x, y - 5.6, z - r * 0.5), (r * 0.24, 1.6, r * 0.13), HOLLOW, around=10, down=6)


def wreath(scene, x, y, z, r):
    """A ring of leaves bound at four places, a shield in it."""
    scene.thing(4, 2)
    for k in range(20):
        a = TAU * k / 20
        for off, out in ((0.0, 1.8), (0.16, 2.8)):
            scene.ball((x + r * math.cos(a + off), y - out, z + r * math.sin(a + off)), (2.5, 1.6, 2.5),
                       STONE if out < 2 else LIGHTER, around=8, down=6)  # fmt: skip
    scene.thing(3, 1)
    for k in range(4):
        a = TAU * (k + 0.5) / 4
        scene.ball((x + r * math.cos(a), y - 3.0, z + r * math.sin(a)), (1.8, 2.4, 1.8), STONE_DARK, around=8, down=6)
    scene.thing(3, 2)
    h = r * 0.62
    shield = [(-h, h * 0.95), (-h, -h * 0.1), (-h * 0.6, -h * 0.8), (0, -h * 1.25), (h * 0.6, -h * 0.8), (h, -h * 0.1),
              (h, h * 0.95), (0, h * 0.75)]  # fmt: skip
    kit.slab(scene, (x, y, z), shield[::-1], 2.6, LIGHTER, cut=0.8)
    scene.box((x - 0.7, y - 3.2, z - h * 1.0), (x + 0.7, y - 2.0, z + h * 0.7), STONE)
    scene.box((x - h * 0.8, y - 3.2, z - 0.1), (x + h * 0.8, y - 2.0, z + 1.3), STONE)


def wreaths(scene, middle, plate=False):
    """A wreath round a shield on each side of a lion's head, on a framed `plate` with ribbons and a row of
    leaves, or straight on the bricks, larger, with swags between them and the ends of their bands under them."""
    scene.dx = middle
    y, z = backing(scene, plate), up(FLOOR + 34)
    for side in (-1, 1):
        if not plate:  # the ends of the band a wreath is tied with, under it, and a swag of leaves to the lion's mane
            for lean in (-1, 1):
                scene.thing(4, 2)
                tail = [(side * 35.0 + lean * u, y - 1.6, z - 14.0 - v) for u, v in ((1, 0), (5, 5), (9, 7), (14, 12))]
                scene.tube(tail, [1.6, 2.2, 2.0, 1.0], STONE, 7)
            scene.thing(4, 2)
            for k in range(7):
                t = k / 6
                leaf = (side * (9.0 + 20.0 * t), y - 1.8, z + 21.0 - 7.0 * math.sin(math.pi * t))
                scene.ball(leaf, (2.5, 1.8, 2.4), LIGHTER if k % 2 else STONE, around=8, down=6)
        wreath(scene, side * (32.0 if plate else 35.0), y, z, 14.5 if plate else 16.0)
        scene.thing(3, 1)
        ribbon = [
            (side * (12.0 + 6.0 * t), y - 1.4, z + 9.0 - 9.0 * math.sin(math.pi * t)) for t in (0, 0.25, 0.5, 0.75, 1)
        ]
        scene.tube(ribbon, 1.3, STONE, 7)
    lion(scene, 0.0, y, z + 3.0, 13.0 if plate else 15.0)
    for k in range(-8, 9) if plate else ():  # the leaves along its head
        scene.thing(2, 1)
        scene.ball((k * 5.8, y - 1.0, up(FLOOR + 50)), (2.3, 1.6, 2.8), STONE, around=8, down=6)
    scene.dx = 0.0


def eagle(scene, middle, plate=False):
    """An eagle on a ball: on a framed `plate` with an upright panel of leaves on each side of it, or straight on the
    bricks with its wings spread over the whole width and laurel under them, on a small ledge of its own."""
    scene.dx = middle
    y, foot, spread = backing(scene, plate), up(FLOOR + 18), 1.0 if plate else 1.62
    for side in (-1, 1):
        for x in (36.5, 45.0) if plate else ():  # two upright panels, a stem with leaves in each
            scene.thing(3, 1)
            scene.frame(side * x - 3.6, side * x + 3.6, up(FLOOR + 11), up(FLOOR + 50), y - 1.8, y, 1.0, STONE, 0.2)
            scene.thing(2, 1)
            for k in range(7):
                z = up(FLOOR + 15) + 6.6 * k
                for lean in (-1, 1):
                    scene.ball(
                        (side * x + lean * 1.1, y - 0.9, z), (1.1, 1.2, 2.4), LIGHTER, turn=0.0, around=8, down=6
                    )
        if not plate:  # a branch of laurel under the wing, from the ledge the bird stands on
            stem = [(side * (12.0 + 39.0 * t), y - 1.2, foot - 7.0 + 11.0 * t * t) for t in (0, 0.25, 0.5, 0.75, 1)]
            scene.thing(4, 2)
            scene.tube(stem, 1.2, STONE, 7)
            for k in range(9):
                t = (k + 0.5) / 9
                for lean in (-1, 1):
                    leaf = (side * (12.0 + 39.0 * t), y - 1.8, foot - 7.0 + 11.0 * t * t + lean * 2.4)
                    scene.ball(leaf, (2.6, 1.5, 1.9), LIGHTER, around=8, down=6)
        for k in range(7):  # the wing: its long feathers fan out from the shoulder
            t = k / 6
            a = math.radians(-78 + 100 * t)
            long = 19.0 + 9.0 * math.sin(math.pi * min(1.0, t * 0.8 + 0.2))
            root = (side * (6.0 + 2.0 * t), y - 2.6 + 0.2 * k, foot + 21.0 + 6.0 * t)
            tip = (root[0] + side * long * spread * math.cos(a), y - 1.2 + 0.1 * k, root[2] + long * math.sin(a) * 0.9)
            scene.thing(3, 1)
            scene.tube([root, tuple((p + q) / 2 for p, q in zip(root, tip, strict=True)), tip], [2.2, 2.7, 1.3],
                       LIGHTER if k % 2 else STONE, 7)  # fmt: skip
        scene.thing(3, 1)
        scene.ball((side * 8.5, y - 4.0, foot + 27.0), (5.0, 2.8, 4.6), LIGHTER, around=12, down=8)
        scene.thing(3, 1)
        scene.tube([(side * 3.4, y - 4.4, foot + 9.0), (side * 3.8, y - 5.4, foot + 1.0)], [2.6, 1.6], STONE, 8)
    if not plate:
        scene.thing(4, 2)
        scene.box((-13.0, y - 6.0, foot - 11.0), (13.0, 1.0, foot - 7.0), STONE, 0.5)
    scene.thing(4, 2)
    scene.ball((0, y - 2.0, foot - 3.0), (6.4, 4.4, 5.0), STONE, around=16, down=10)
    scene.thing(4, 2)
    body = [
        (4, bulge(3.6, 4.4)),
        (12, bulge(6.8, 7.0)),
        (22, bulge(7.6, 7.8)),
        (30, bulge(5.0, 6.6)),
        (35, bulge(3.8, 5.6)),
    ]
    lofted(scene, (0, y, foot), body, LIGHTER)
    scene.thing(4, 2)  # its head, turned to the west, and the beak
    scene.ball((-0.6, y - 5.0, foot + 38.0), (4.2, 3.8, 4.2), LIGHTER, around=12, down=9)
    beak = [(-3.6, y - 6.2, foot + 38.4), (-7.0, y - 6.6, foot + 37.4), (-7.8, y - 6.6, foot + 34.8)]
    scene.tube(beak, [1.9, 1.4, 0.4],
               STONE, 7)  # fmt: skip
    scene.dx = 0.0


# ---------------------------------------------------------------------------------- along the wall's head ---

NOTCH = 16.0  # a tooth of the notched edge and the gap beside it; a bay begins and ends in the middle of a gap


def tooth(scene, low, high, z, color=STONE):
    """One tooth of the notched edge, from the corner `low` to the corner `high`, (x, y), on the stone at the height
    `z`: a block with a groove down its face, a step in from it all round, and a smaller block under a sloped cover,
    as the piers of the photographed parapet end."""
    (a, c), (b, d) = low, high
    light, middle = blend(color, "ffffff", 0.08), (a + b) / 2
    scene.thing(4, 2)
    scene.box((a, c, z), (b, d, z + 5.4), color, 0.4)
    scene.thing(1, 1)
    scene.box((middle - 0.8, c - 0.15, z + 0.2), (middle + 0.8, c + 0.6, z + 4.8), blend(color, "2c2422", 0.4))
    scene.thing(3, 2)
    scene.box((a + 1.2, c + 1.2, z + 5.4), (b - 1.2, d - 0.6, z + 8.2), light, 0.3)
    scene.thing(2, 1)
    cover = [(d - 0.4, z + 8.2), (c + 1.0, z + 8.2), (c + 1.0, z + 8.6), (c + 2.4, z + 9.5), (d - 0.4, z + 9.5)]
    scene.molding(a + 0.9, b - 0.9, cover, light)


def teeth(scene, x0, x1, color=lambda _k: STONE, gone=()):
    """The teeth of the notched edge on the ledge, and between two of them a low panel with a carved boss."""
    z = up(LEDGE) + 11.2
    for k in range(math.floor(x0 / NOTCH), math.ceil(x1 / NOTCH)):
        stone = color(k)
        scene.thing(3, 1)
        scene.box((k * NOTCH - 3.4, -3.4, z), (k * NOTCH + 3.4, 0.4, z + 2.6), blend(stone, STONE_DARK, 0.5), 0.3)
        scene.thing(2, 1)
        scene.ball((k * NOTCH, -3.6, z + 1.4), (2.0, 1.0, 1.2), blend(stone, "ffffff", 0.08), around=10, down=6)
        if k not in gone:
            tooth(scene, (k * NOTCH + 3.4, -6.4), ((k + 1) * NOTCH - 3.4, 0.4), z, stone)


def notched(scene):
    houses.cornice(scene, -2 * BAY, 3 * BAY, LEDGE)
    teeth(scene, -2 * BAY, 3 * BAY)


def burnt_notched(seed, gone):
    """The same after a fire: the burnt ledge, the teeth black, and in the bay that is the part's own some gone."""

    def build(scene):
        houses.burnt_cornice(scene, -2 * BAY, 3 * BAY, LEDGE, seed)
        teeth(scene, -2 * BAY, 3 * BAY, lambda k: blend(STONE, "241f1f", (0.72, 0.82, 0.76, 0.86)[k % 4]), gone)

    return build


# ---------------------------------------------------------------------------------- round the roof ---

# The notched edge along a roof's two sides and its back. The roof lies level at the height 0 here, and its ground
# point is in px of the screen. A side is seen from above with the front of each tooth, the back from its inside.
# The stone is lit from the street, as all of a front is; the shade it throws on the roof is another light's, the
# one every other thing on a roof throws its shade by (`RoofSilhouettes.FALL`): 0.65 px to the west and 0.65 to the
# south for each px of height.
FALL = 0.65
ROOF_SUN = Vector((FALL * drawing.C, FALL * drawing.C / drawing.S, 1.0)).normalized()
TILE = 32
ACROSS = drawing.S  # the px on the screen of one unit of a level thing's depth
RISES = 9.2  # how far the ledge at the wall's head stands over the roof
LIP = 2 * TILE  # the row of the roof's end that the back is rendered at
DOWN = 24  # the rows of the roof under its end that a tile of the back and its shade take


def on_a_roof(build):
    """A scene with the level roof under what `build(scene)` adds, of which a picture keeps the shade alone, by the
    light of `ROOF_SUN`."""

    def built():
        scene = Scene()
        scene.shades_by = ROOF_SUN
        build(scene)
        scene.thing(0, 0)
        scene.box((-kit.BEYOND, -300.0, -1.0), (TILE + kit.BEYOND, 500.0, 0.0), kit.PLAIN, kind="wall")
        return no_line_along_the_head(scene)

    return built


def back_edge():
    """Where the back's outer face stands, so that its stone ends on the roof's last row."""
    return (LIP - RISES * drawing.C) / ACROSS


def side(scene, east, end=400.0, teeth_from=-6, teeth_to=14, foot=0):
    """The stone along one side, two teeth to a tile counted from the row `foot`, by itself far past the tile at both
    its ends."""
    x0, x1 = (TILE - 7.4, TILE) if east else (0.0, 7.4)
    scene.thing(4, 2)
    scene.box((x0, -200.0, 0.0), (x1, end, RISES), STONE)
    for k in range(teeth_from, teeth_to):
        middle = (foot + (k + 0.5) * NOTCH) / ACROSS
        tooth(scene, (x0 + 0.4, middle - 4.4), (x1 - 0.4, middle + 4.4), RISES)


def back(scene, first=-6, last=8):
    """The stone along the back, its teeth over those of the front, from the tooth `first` to before the tooth `last`.
    They end 8 px over the roof's last row."""
    outer = back_edge()
    west, east = max(first * NOTCH, -kit.BEYOND), min(last * NOTCH, TILE + kit.BEYOND)
    scene.thing(4, 2)
    scene.box((west, outer - 7.4, 0.0), (east, outer, RISES), STONE)
    for k in range(first, last):
        tooth(scene, (k * NOTCH + 3.4, outer - 7.0), ((k + 1) * NOTCH - 3.4, outer - 0.2), RISES)


def corner(scene, east):
    """The tile where a side and the back meet: both of them, and on their end a larger block with a tooth on it. A
    side's own tile goes on under it, tooth after tooth."""
    outer = back_edge()
    back(scene, *((-6, 1) if east else (1, 8)))
    side(scene, east, outer, -12, 0, LIP - DOWN)
    x0, x1 = (TILE - 12.6, TILE) if east else (0.0, 12.6)
    scene.thing(4, 2)
    scene.box((x0, outer - 12.6, 0.0), (x1, outer, RISES), STONE)
    if east:  # the back's stone between its last tooth and the block
        scene.box((NOTCH, outer - 7.4, 0.0), (x0, outer, RISES), STONE)
    else:
        scene.box((x1, outer - 7.4, 0.0), (NOTCH, outer, RISES), STONE)
    tooth(scene, (x0 + 0.2, outer - 12.0), (x1 - 0.2, outer - 0.2), RISES)


# ---------------------------------------------------------------------------------- the heads on their piers ---


def pier(scene, x, low, high):
    """The shaft under a head: a slab with a narrower one on it, a groove down each of its sides, in blocks."""
    z0, z1 = up(low), up(high)
    scene.thing(5, 2)
    scene.box((x - 9.0, -3.2, z0), (x + 9.0, 1.0, z1), STONE)
    scene.thing(3, 1)
    scene.box((x - 6.2, -6.2, z0), (x + 6.2, -3.0, z1), LIGHTER)
    scene.thing(2, 1)
    for row in range(math.ceil(low / 16) * 16, math.floor(high) + 1, 16):
        scene.box((x - 6.3, -6.3, up(row) - 0.3), (x + 6.3, -3.0, up(row) + 0.3), STONE_DARK)


def pier_on(scene, x):
    pier(scene, x, 0, 3 * FLOOR + 40)


def pier_foot(scene, x):
    """The lowest floor of a shaft, which ends on a bracket of three steps over the floor's line."""
    pier(scene, x, FLOOR + 15, 3 * FLOOR + 40)
    for k, (half, out, high) in enumerate(((9.6, 7.0, 4.0), (7.0, 5.0, 4.0), (4.2, 3.2, 4.0))):
        scene.thing(4, 2)
        top = up(FLOOR + 15) - 4.0 * k
        scene.box((x - half, -out, top - high), (x + half, 1.0, top), STONE, 0.4)


def helmeted(half, deep, back=0.0):
    """A cross section of the head: its middle `deep` out, its cheeks cut flat, all of it `back` toward the wall."""
    return [(-half, -back), (-half, deep * 0.45 - back), (-half * 0.52, deep * 0.9 - back), (0.0, deep - back),
            (half * 0.52, deep * 0.9 - back), (half, deep * 0.45 - back), (half, -back)]  # fmt: skip


def head(scene, x, visor):
    """A giant's head in a helmet, cut in flat faces, on the end of its pier and leaning back a little, so that its face
    is seen from above: in the `visor` one a plate with two empty holes is pushed up over the brow, the other's helmet
    is ribbed and comes down to the nose. Its eyes are hollows under the brow, and nothing on it has a color but the
    stone."""
    foot, y = up(HEAD - 10), -4.0
    scene.thing(5, 2)  # the bracket it ends on where no pier is under it, and the block behind it
    scene.box((x - 9.6, -8.0, foot), (x + 9.6, 1.0, foot + 4.0), STONE, 0.4)
    scene.thing(5, 2)
    scene.box((x - 8.4, -4.0, foot + 4.0), (x + 8.4, 1.0, foot + 33.0), STONE)
    z = foot + 4.0
    scene.thing(4, 1)
    face = [(0, helmeted(3.4, 9.0)), (4.5, helmeted(5.6, 10.6, 0.4)), (11, helmeted(6.8, 10.6, 1.4)),
            (23, helmeted(7.0, 10.6, 3.4))]  # fmt: skip
    lofted(scene, (x, y, z), face, LIGHTER)
    scene.thing(1, 1)
    scene.box((x - 2.7, y - 10.9, z + 5.6), (x + 2.7, y - 7.0, z + 6.7), HOLLOW)  # the mouth, a cut
    scene.thing(2, 1)
    nose = [(0, [(-2.0, 7.5), (0, 12.2), (2.0, 7.5)]), (10.0, [(-1.1, 6.5), (0, 8.8), (1.1, 6.5)])]
    lofted(scene, (x, y, z + 9.0), nose, STONE)
    for side in (-1, 1):  # the hollows of the eyes, and the stepped plaits beside the face
        scene.thing(1, 1)
        kit.slab(
            scene,
            (x + side * 3.6, y - 6.2, z + 16.2),
            [(-2.2, -1.1), (2.2, -1.1), (2.2, 1.1), (-2.2, 1.1)],
            2.4,
            HOLLOW,
        )
        for k in range(4):
            scene.thing(3, 1)
            low, half = z - 4.0 + 6.2 * k, 1.6 - 0.12 * k
            scene.box(
                (x + side * 8.8 - half, -7.0 + 0.6 * k, low), (x + side * 8.8 + half, -2.0, low + 5.6), STONE, 0.3
            )
    top = z + 19.5
    scene.thing(4, 2)
    if visor:
        lofted(scene, (x, y, top), [(0, helmeted(8.8, 12.6, 3.0)), (7.5, helmeted(9.0, 12.2, 4.0))], STONE)
        scene.thing(1, 1)
        for side in (-1, 1):
            scene.ball((x + side * 3.9, y - 8.6, top + 4.0), (1.7, 0.9, 1.1), HOLLOW, around=8, down=6)
        scene.thing(4, 1)
        lofted(scene, (x, y, top + 7.5), [(0, helmeted(8.4, 10.6, 4.0)), (3.0, helmeted(6.4, 8.0, 4.0))], LIGHTER)
    else:
        for k, (half, out) in enumerate(((8.8, 12.4), (8.6, 11.8), (7.6, 10.4))):
            scene.thing(3, 1)
            rib = [(0, helmeted(half, out, 3.0 + 0.5 * k)), (3.7, helmeted(half - 0.8, out - 0.9, 3.4 + 0.5 * k))]
            lofted(scene, (x, y, top + 3.7 * k), rib, LIGHTER if k % 2 else STONE)
        scene.thing(3, 1)
        scene.box((x - 1.3, y - 10.8, top - 1.6), (x + 1.3, y - 4.0, top + 9.6), STONE, 0.4)
    scene.thing(3, 1)
    scene.box((x - 2.6, y - 4.6, top + 9.0), (x + 2.6, 1.0, top + 12.6), STONE, 0.4)  # the block of its crest


# ---------------------------------------------------------------------------------- on the ledge and under it ---


def ledge_lion(scene, x):
    lion(scene, x, -5.0, up(HEAD + 1.0), 8.4)


def gargoyle(scene, x):
    """An eagle crouched on a carved base over the ledge, after the one on the corner of the photographed parapet: its
    wings folded and their shoulders drawn up behind its neck, their long feathers down to the base, its head bent
    forward with the hooked beak, its talons on the base's edge. It is turned to the west and a little to the street, so
    that the head and the beak stand clear of the body."""
    z = up(LEDGE) + 13.4
    for low, high, half, out in ((-3.0, 0.0, 12.0, 13.0), (-10.4, -3.0, 9.8, 10.6), (-13.4, -10.4, 7.0, 7.4)):
        scene.thing(4, 2)
        scene.box((x - half, -out, z + low), (x + half, 1.0, z + high), LIGHTER if low == -3.0 else STONE, 0.5)
    for k in range(-1, 2):  # the leaves carved on the base
        scene.thing(2, 1)
        scene.ball((x + 5.6 * k, -10.6, z - 6.7), (2.2, 0.9, 2.9), LIGHTER, around=12, down=8)

    turn = math.radians(62)
    ahead, aside = (-math.sin(turn), -math.cos(turn)), (math.cos(turn), -math.sin(turn))

    def at(u, v, high):
        """The point `u` ahead of the bird's middle, `v` to its side toward the street, `high` over the base."""
        u, v = u * 0.92 + 0.6, v * 0.92
        return (x + 1.6 + ahead[0] * u + aside[0] * v, -5.4 + ahead[1] * u + aside[1] * v, z + high * 0.92)

    def turned_ball(where, radii, color, around=16, down=10):
        scene.ball(at(*where), radii, color, turn=math.atan2(ahead[1], ahead[0]), around=around, down=down)

    for v in (-4.6, 4.6):  # the far wing, then all of the body, then the near one, each a fan of long feathers
        if v > 0:
            for foot in (-3.0, 3.0):
                scene.thing(3, 2)  # a thigh in its feathers, the foot and its talons over the edge
                turned_ball((3.0, foot, 7.0), (4.2, 3.2, 5.6), STONE)
                for k in (-1, 0, 1):
                    scene.thing(2, 1)
                    toe = [at(4.0, foot + 1.5 * k, 1.8), at(8.0, foot + 2.0 * k, 1.4), at(9.6, foot + 2.2 * k, -1.0)]
                    scene.tube(toe, [1.3, 1.2, 0.5], LIGHTER, 8)
            scene.thing(4, 2)
            scene.tube([at(-3, 0, 4), at(1, 0, 11), at(4.4, 0, 19), at(5.4, 0, 26), at(7.4, 0, 31)],
                       [4.6, 6.2, 6.0, 4.6, 4.0], LIGHTER, 16)  # fmt: skip
            for row, high in enumerate((24.0, 20.0, 16.0, 12.0)):  # rows of feathers down its breast
                for k in range(3):
                    scene.thing(1, 1)
                    round_it = math.radians(-10 + 34 * k + 17 * (row % 2))
                    out, middle = (5.0, 6.2, 6.4, 6.0)[row], (5.0, 4.2, 2.6, 1.2)[row]
                    where = (middle + out * math.cos(round_it), out * math.sin(round_it), high)
                    turned_ball(where, (1.2, 1.5, 2.2), STONE, 10, 8)
        for k in range(4):
            share = k / 3
            scene.thing(4, 3)
            top, low = (
                at(-1.6 - 2.0 * share, v, 27.0 - 1.0 * share),
                at(-1.0 - 11.5 * share, v * 0.9, 6.5 - 6.0 * share),
            )
            out = at(-0.8 - 8.6 * share, v * 1.3, 16.5)
            scene.tube([top, out, low], [2.8, 3.1, 0.9], FIELD if k % 2 else LIGHTER, 10)
        scene.thing(5, 3)  # the wing's shoulder, drawn up
        turned_ball((-2.2, v * 1.15, 25.6), (4.6, 2.9, 6.0), LIGHTER)
    # The head: a flat crown, the brow over a hollow eye, and the hooked beak.
    scene.thing(4, 2)
    turned_ball((9.0, 0, 32.4), (5.0, 3.9, 3.9), LIGHTER)
    scene.thing(3, 1)
    beak = [at(12.4, 0, 32.4), at(15.0, 0, 31.8), at(16.6, 0, 29.8), at(16.2, 0, 27.0)]
    scene.tube(beak, [2.7, 2.3, 1.6, 0.4], STONE, 10)
    scene.thing(1, 1)
    turned_ball((10.6, 3.3, 32.6), (1.8, 1.1, 1.5), HOLLOW, 10, 8)
    scene.thing(2, 1)
    scene.tube([at(8.0, 3.4, 34.8), at(11.0, 3.6, 34.8), at(13.4, 2.4, 33.8)], [0.8, 1.1, 0.7], STONE, 7)


# ---------------------------------------------------------------------------------- the parts ---


def burnt(build, share=0.62):
    """What a fire left of a thing of stone: its color gone black by `share`, its shape whole."""

    def blackened(scene, *where):
        since = len(scene.lines)
        build(scene, *where)
        houses.recolored(scene, lambda color, kind: (blend(color, "241f1f", share), kind), since=since)

    return blackened


def no_line_along_the_head(scene):
    """The wall ends at its head, where the ledge or the roof is, and no line is drawn along that end."""
    for wall in scene.things("wall"):
        scene.lines[wall] = (0, 0)
    return scene


def at_the_head(build, wide=BAY):
    return lambda: no_line_along_the_head(kit.standing(build, wide, HEAD, []))


FILLINGS = {"ox": ox, "wreaths": wreaths, "eagle": eagle}
MIDDLE = make.MIDDLE
# Each part: what builds its scene, what shows at its picture's left and lower edges, its size, the row of its ground
# point, and its ground point's place along the wall, the west end of its first bay or the middle of a thing that stands
# on the line between two bays.
PARTS = {}
for _name, _carve in FILLINGS.items():
    for _way, _plate in (("", False), ("_plate", True)):
        for _end, _of in (("", lambda b: b), ("_burnt", burnt)):
            _build = _of(lambda s, middle, c=_carve, p=_plate: c(s, middle, p))
            PARTS[f"over_portico_{_name}{_way}{_end}"] = (
                make.bay(lambda s, b=_build: b(s, BAY), None, 2 * BAY), 8, FLOOR + 2, (112, 60), FLOOR, 0
            )  # fmt: skip
PARTS["notched"] = (at_the_head(notched), 0, 180, (64, 36), HEAD, 0)
for _name, _seed, _gone in (("a", 3, (1,)), ("b", 8, ())):
    PARTS[f"notched_burnt_{_name}"] = (at_the_head(burnt_notched(_seed, _gone)), 0, 180, (64, 36), HEAD, 0)
for _end, _of in (("", lambda b: b), ("_burnt", burnt)):
    for _name, _visor in (("visor", True), ("ribbed", False)):
        PARTS[f"head_{_name}{_end}"] = (
            at_the_head(_of(lambda s, v=_visor: head(s, MIDDLE, v))), 16, HEAD - 24, (32, 64), HEAD, MIDDLE
        )  # fmt: skip
    PARTS[f"pier{_end}"] = (make.bay(_of(lambda s: pier_on(s, MIDDLE)), None), 16, FLOOR, (32, 64), FLOOR, MIDDLE)
    PARTS[f"pier_foot{_end}"] = (
        make.bay(_of(lambda s: pier_foot(s, MIDDLE)), None),
        16,
        FLOOR,
        (32, 64),
        FLOOR,
        MIDDLE,
    )
    PARTS[f"lion{_end}"] = (at_the_head(_of(lambda s: ledge_lion(s, MIDDLE))), 20, HEAD - 14, (24, 32), HEAD, MIDDLE)
    PARTS[f"gargoyle{_end}"] = (at_the_head(_of(lambda s: gargoyle(s, MIDDLE))), 12, HEAD - 26, (40, 68), HEAD, MIDDLE)
    # Round the roof: a tile of a side, a tile of the back and its two ends. A side's ground point is the south-west
    # corner of its tile, that of the back and of a corner is on the roof's last row, at the west end of its tile.
    for _name, _build, _foot, _wide in (
        ("notched_side_west", lambda s: side(s, False), 0, 16),
        ("notched_side_east", lambda s: side(s, True), 0, TILE),
        ("notched_back", back, LIP - DOWN, TILE),
        ("notched_corner_west", lambda s: corner(s, False), LIP - DOWN, TILE),
        ("notched_corner_east", lambda s: corner(s, True), LIP - DOWN, TILE),
    ):
        _line = LIP if _foot else 0
        PARTS[f"{_name}{_end}"] = (on_a_roof(_of(_build)), 0, _foot, (_wide, TILE), _line, 0)


class Carved:
    """One part's picture: the stone by the light of the fronts and, for what stands on a roof, the shade it throws
    there by the roof's own. The two renders are of one scene, so what is stone in the one is stone in the other; of a
    wall or a roof a picture has the shade alone, which is black."""

    def __init__(self, name, folder, samples):
        build, west, foot, size, _line, _along = PARTS[name]
        scene = build()
        part = kit.Part(scene, west, foot, size, folder, samples)
        self.whole, fine = part.whole, part.fine
        if hasattr(scene, "shades_by"):
            scene.sun = scene.shades_by
            level = ~fine[..., :3].any(axis=2)
            fine[level] = kit.Part(scene, west, foot, size, folder, samples).fine[level]
        self.small = smaller(fine)


def ground_point(name):
    """Where the part's ground point lies on its picture, from the picture's top left corner."""
    _build, west, foot, size, line, along = PARTS[name]
    return [round(along - west), size[1] + foot - line]


def bays(name):
    """How many bays of the wall the part takes; none for what stands on the line between two."""
    if name.startswith(("notched_side", "notched_back", "notched_corner")):
        return 0
    along = PARTS[name][5]
    return 0 if along else 2 if name.startswith("over_portico_") else 1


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
    unknown = set(options.only or ()) - set(PARTS)
    if unknown:
        parser.error(f"no such part: {', '.join(sorted(unknown))}")
    for folder in filter(None, (options.out, options.fine)):
        folder.mkdir(parents=True, exist_ok=True)
    for name in options.only or PARTS:
        part = Carved(name, options.out, options.samples)
        save(part.small, options.out / f"{name}.png")
        if options.fine:
            save(part.whole, options.fine / f"{name}.png")
        print("made", name, flush=True)
    if not options.only:
        rows = (
            f' "{name}": {json.dumps({"ground_point": ground_point(name), "bays": bays(name)})}'
            for name in sorted(PARTS)
        )
        (options.out / "places_carved.json").write_text("{\n" + ",\n".join(rows) + "\n}\n")
        print("made places_carved.json", flush=True)


if __name__ == "__main__":
    main()
