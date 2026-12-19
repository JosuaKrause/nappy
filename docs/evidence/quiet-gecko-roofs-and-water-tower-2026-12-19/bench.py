"""What the parts of a roof stand on: the shapes, the camera and the light of the fronts, and how a built thing becomes
a picture of its own with its shadow.

The camera, the light, the dark lines and the steps of the light are `drawing.py`'s in the folder
`azure-lynx-one-shop-one-door-2026-12-15`, and the bricks and the cutting of a part `kit.py`'s in the folder
`azure-lynx-all-the-fronts-2026-12-19`, run from there and changed in nothing.

One unit is 4 cm, one pixel across the picture; x runs east, y north, z up. A thing on a roof stands with the middle of
its foot at (0, 0, 0). A piece of the roof has the head of the front wall at y = 0 and z = 0, so that a point shows
`row()` rows over the line where the wall ends.
"""

import itertools
import math
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
sys.path[1:1] = [
    str(EVIDENCE / "azure-lynx-all-the-fronts-2026-12-19"),
    str(EVIDENCE / "azure-lynx-one-shop-one-door-2026-12-15"),
]

from drawing import EDGE, FINE, INK, C, Picture, Renders, S, Scene, linear, outlines, rgb, shifted, smaller  # noqa: E402
from kit import Rendered  # noqa: E402

FALL = 0.5  # a shadow falls half the height to the west, and as far south on the map: the people's and the cars'
MEMBRANE = "c8c8c8"  # stands for the roof's own color in a piece of the roof, and is taken out of its picture
SLACK = 0.3  # how far a shadow's outline may stand from the shadow, in pixels


def row(y, z):
    """The row of the picture a point shows at, counted up."""
    return y * S + z * C


def flat(scene, hole=None, far=260.0, color="a39788"):
    """The roof a thing stands on, which throws light back on it and is not in its picture. `hole` is an opening in it,
    (x0, x1, y0, y1)."""
    scene.thing(0, 9)
    a, b, c, d = hole or (0.0, 0.0, 0.0, 0.0)
    for x0, x1, y0, y1 in ((-far, far, -far, c), (-far, far, d, far), (-far, a, c, d), (b, far, c, d)):
        if x1 > x0 and y1 > y0:
            scene.box((x0, y0, -2.0), (x1, y1, 0.0), color, kind="ground")


def sky():
    """What the glass on a roof mirrors: a bright sky with the edges of clouds across it."""
    over = Scene()
    over.thing()

    def patch(points, color, z):
        over.add([(x, y, z) for x, y in points], [tuple(range(len(points)))], color)

    patch([(-3000, -3000), (3000, -3000), (3000, 3000), (-3000, 3000)], "8fa3ad", 420.0)
    for n in range(-14, 15):
        x = n * 62.0
        patch([(x, -900), (x + 17, -900), (x + 217, 900), (x + 200, 900)], "dfe6e6", 410.0)
        patch([(x + 24, -900), (x + 28, -900), (x + 228, 900), (x + 224, 900)], "dfe6e6", 410.0)
    return over


def bounds(scene):
    """What a thing covers in the picture: west, east, its lowest row and its highest."""
    xs, rows = [], []
    for (_thing, _color, _smooth, kind), (points, _faces) in scene.parts.items():
        if kind != "ground":
            for x, y, z in points:
                if z >= -0.5:
                    xs.append(x)
                    rows.append(row(y, z))
    return min(xs), max(xs), min(rows), max(rows)


def thing_picture(scene, scratch, samples, size=None):
    """A thing alone, at the game's size and finer, with the line round it whole. Answers too where its foot is on the
    picture, from its left and its upper edge. `size` is (west, foot, (wide, high)) where the picture's is given."""
    if size is None:
        west, east, low, high = bounds(scene)
        west, low = math.floor(west) - 2, math.floor(low) - 2
        size = (west, low, (math.ceil(east) + 2 - west, math.ceil(high) + 2 - low))
    west, low, canvas = size
    renders = Rendered(scene, sky(), west, low, canvas, scratch)
    picture = Picture(renders, samples)
    where = renders.plain("where")
    solid = where[..., 3] > 0.5
    things = np.where(solid, np.rint(where[..., 0]), 0).astype(int)
    far = np.where(solid, where[..., 1], 9000.0)
    inner = (slice(EDGE * FINE, -EDGE * FINE),) * 2
    lines = outlines(things, far, scene.lines)[inner]
    fine = picture.fine.copy()
    clear = picture.ground | (fine[..., 3] < 0.5)
    fine[clear] = 0.0
    fine[clear & lines] = (*(rgb(INK) * 0.75), 1.0)
    north = northing(renders, where, canvas)
    for dy, dx in itertools.product((-3, 0, 3), repeat=2):  # a line belongs to the nearer of the two things it parts
        north = np.where(lines, np.minimum(north, shifted(north, dy, dx, 9000.0)), north)
    return smaller(fine), fine, (-west, canvas[1] + low), north


def piece_picture(scene, scratch, samples, size=(32, 32)):
    """A piece of the roof on its tile: the stone as it is, and of the covering its shade and its lines alone, as black
    of so much strength, so that the roof's own color shows through."""
    renders = Rendered(scene, Scene(), 0, 0, size, scratch)
    picture = Picture(renders, samples)
    where = renders.plain("where")
    solid = where[..., 3] > 0.5
    things = np.where(solid, np.rint(where[..., 0]), 0).astype(int)
    far = np.where(solid, where[..., 1], 9000.0)
    kinds = renders.plain("color")[..., :3]
    inner = (slice(EDGE * FINE, -EDGE * FINE),) * 2
    lines = outlines(things, far, scene.lines)[inner]
    fine = picture.fine.copy()
    own = np.abs(kinds[inner] - np.array(linear(MEMBRANE))).max(axis=2) < 0.004
    share = np.clip((fine[..., :3] / rgb(MEMBRANE)).mean(axis=2), 0.0, 1.0)
    shade = own & ~lines
    fine[shade, :3] = 0.0
    fine[..., 3] = np.where(shade, np.where(picture.ground, 0.0, 1.0 - share), fine[..., 3])
    return smaller(fine)


def northing(renders, where, canvas):
    """How far north each fine pixel of the picture lies, for what is cut at a tile's edge."""
    high = canvas[1] * FINE
    inner = where[EDGE * FINE : -EDGE * FINE, EDGE * FINE : -EDGE * FINE, 1]
    rows = renders.foot + EDGE + (high - np.arange(high) - 0.5) / FINE
    # The camera stands 2000 off the plane through the model's origin that faces it.
    return S * rows[:, None] + C * (inner - 2000.0)


# ---------------------------------------------------------------------------------- the shadows ---


def shadow(scene, scratch):
    """The shadow a thing throws on the roof it stands on: the outlines round it and those of its gaps, points from the
    middle of its foot in pixels of the picture, down and to the right counted up."""
    pressed = Scene()
    for (_thing, _color, smooth, kind), (points, faces) in scene.parts.items():
        if kind == "ground" or max(z for _x, _y, z in points) <= 0.0:
            continue
        fallen = [(x - FALL * max(z, 0.0), y - FALL * max(z, 0.0) / S, 0.0) for x, y, z in points]
        pressed.add(fallen, faces, "ffffff", smooth)
    west, east, low, high = bounds(pressed)
    west, low = math.floor(west) - 1, math.floor(low) - 1
    canvas = (math.ceil(east) + 1 - west, math.ceil(high) + 1 - low)
    mask = Renders(pressed, Scene(), west, low, canvas, scratch).plain("color")[..., 3] > 0.5
    inner = mask[EDGE * FINE : -EDGE * FINE, EDGE * FINE : -EDGE * FINE]
    made = {"outlines": [], "gaps": []}
    for loop, inside in traced(inner):
        points = [(x / FINE + west, y / FINE - canvas[1] - low) for x, y in loop]
        if abs(area(points)) >= 1.5:  # less than that is a speck
            kept = simpler(points, SLACK)
            made["gaps" if inside else "outlines"].append([[round(x, 1), round(y, 1)] for x, y in kept])
    return made


def area(points):
    return sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(points, [*points[1:], points[0]], strict=True)) / 2.0


def traced(mask):
    """The loops round the solid patches of a mask, and whether each is a gap inside one."""
    framed = np.pad(mask, 1)
    ways = {}

    def edge(a, b):
        ways.setdefault(a, []).append(b)

    for y, x in np.argwhere(framed[1:, :] != framed[:-1, :]):
        a, b = (int(x) - 1, int(y)), (int(x), int(y))
        edge(*((a, b) if framed[y + 1, x] else (b, a)))
    for y, x in np.argwhere(framed[:, 1:] != framed[:, :-1]):
        a, b = (int(x), int(y) - 1), (int(x), int(y))
        edge(*((b, a) if framed[y, x + 1] else (a, b)))
    loops = []
    while ways:
        start = next(iter(ways))
        loop, at = [start], start
        while True:
            nexts = ways[at]
            at_next = nexts.pop()
            if not nexts:
                del ways[at]
            at = at_next
            if at == start:
                break
            loop.append(at)
        loops.append((loop, area(loop) < 0))
    return loops


def simpler(points, slack):
    """A closed loop with the points left out that lie within `slack` of the line between those kept."""
    far = max(range(len(points)), key=lambda k: math.dist(points[0], points[k]))
    halves = (points[: far + 1], [*points[far:], points[0]])
    return [p for half in halves for p in _thinned(half, slack)[:-1]]


def _thinned(line, slack):
    keep, stack = {0, len(line) - 1}, [(0, len(line) - 1)]
    while stack:
        a, b = stack.pop()
        if b - a < 2:
            continue
        (x0, y0), (x1, y1) = line[a], line[b]
        long = math.hypot(x1 - x0, y1 - y0) or 1e-9
        away = [abs((x1 - x0) * (y0 - y) - (x0 - x) * (y1 - y0)) / long for x, y in line[a + 1 : b]]
        worst = max(range(len(away)), key=away.__getitem__)
        if away[worst] > slack:
            k = a + 1 + worst
            keep.add(k)
            stack += [(a, k), (k, b)]
    return [line[k] for k in sorted(keep)]
