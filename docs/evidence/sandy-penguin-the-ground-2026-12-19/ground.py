"""What every piece of the ground stands on: how a model of it becomes a picture, and the shapes the pieces share.

The camera, the light and its steps are `drawing.py`'s, in the folder `azure-lynx-one-shop-one-door-2026-12-15`, and the
graphics card is asked for as `kit.py` of `azure-lynx-all-the-fronts-2026-12-19` does; both are run from there, unchanged.

A unit is 4 cm, one pixel across the picture. The camera looks down 40 degrees, so a unit of depth shows at 0.643 of a
pixel and a tile of 32 by 32 pixels is 32 units wide and 49.8 deep. Places are given here as the picture has them: `x`
pixels from its west edge and `r` rows up from its lower one, on the level `z` 0.

Two kinds of picture come out. A **floor** covers its tiles whole and meets itself at all four edges: what is on it is
built again past each edge. A **piece** lies on a floor and is clear where nothing of it is seen. How a shape of a piece
is drawn goes by its kind: "ground" and "bare" are clear, "soot" darkens what is under it by the gray it is given in.
"""

import itertools
import math
import random
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
sys.path[:0] = [
    str(EVIDENCE / "azure-lynx-all-the-fronts-2026-12-19"),
    str(EVIDENCE / "azure-lynx-one-shop-one-door-2026-12-15"),
]

from drawing import EDGE, FINE, INK, C, S, Scene, outlines, rgb, seen, smaller, softened, stepped  # noqa: E402
from kit import Rendered  # noqa: E402

TILE = 32
DROP = 3.0 / C  # the road lies so much lower than the sidewalk, 16 cm: three rows of curb are seen
FACE = 3  # those rows
BEYOND = 24  # so many pixels past its edges a floor is built on


def deep(r):
    """The depth that shows `r` rows up, on the level 0."""
    return r / S


class Ground(Scene):
    """A scene whose places are the picture's. What is clear or only darkens is a thing of its own for each kind, since a
    picture is cut by what thing is seen."""

    APART = ("ground", "bare", "soot")

    def __init__(self):
        super().__init__()
        self.apart = {}
        for kind in self.APART:
            self.thing(0, 0)
            self.apart[kind] = self.now

    def add(self, points, faces, color, smooth=False, kind="solid"):
        now = self.now
        self.now = self.apart.get(kind, now)
        super().add(points, faces, color, smooth, kind)
        self.now = now

    def plane(self, x0, x1, r0, r1, color, z=0.0, kind="solid"):
        corners = [(x0, deep(r0), z), (x1, deep(r0), z), (x1, deep(r1), z), (x0, deep(r1), z)]
        self.add(corners, [(0, 1, 2, 3)], color, kind=kind)

    def slab(self, x0, x1, r0, r1, color, top=0.0, thick=1.0, cut=0.3, kind="solid"):
        self.box((x0, deep(r0), top - thick), (x1, deep(r1), top), color, cut, kind)

    def shape(self, ring, color, z=0.0, kind="solid"):
        """A level flat with the corners `ring`, each (x, r), in order against the clock."""
        self.add([(x, deep(r), z) for x, r in ring], [tuple(range(len(ring)))], color, kind=kind)

    def pebble(self, x, r, size, color, kind="solid", high=0.35):
        self.ball((x, deep(r), 0.0), (size, size, size * high), color, kind=kind, around=8, down=6)


def blob(chance, x, r, wide, high, corners=14, rough=0.25):
    """The corners of a patch with an uneven edge, round the point (x, r)."""
    turns = [math.tau * (k + chance.uniform(-0.3, 0.3)) / corners for k in range(corners)]
    reach = [chance.uniform(1.0 - rough, 1.0 + rough * 0.4) for _ in range(corners)]
    return [(x + wide * f * math.cos(a), r + high * f * math.sin(a)) for a, f in zip(turns, reach, strict=True)]


def everywhere(x, r, wide, high, reach=0.0):
    """A place of a floor `wide` by `high` pixels, and the same place past each edge it is near enough to be seen at."""
    for dx, dr in itertools.product((-wide, 0, wide), (-high, 0, high)):
        a, b, far = x + dx, r + dr, BEYOND + reach
        if -far < a < wide + far and -far < b < high + far:
            yield a, b


class Made:
    """The picture of a scene, in fine pixels and at the game's size."""

    def __init__(self, scene, size, scratch, samples, floor=False):
        renders = Rendered(scene, Scene(), 0, 0, size, scratch)
        color, where = renders.plain("color"), renders.plain("where")
        solid = color[..., 3] > 0.5
        things = np.where(solid, np.rint(where[..., 0]), 0).astype(int)
        far = np.where(solid, where[..., 1], 9000.0)
        facing = renders.plain("facing")[..., :3] * 2.0 - 1.0
        light = softened(renders.light("day", samples), things, facing)
        own = seen(color[..., :3])
        made = own * stepped(light)[..., None]
        lines = outlines(things, far, scene.lines)
        made = np.where(lines[..., None], made * 0.45 + rgb(INK) * 0.3, made)
        alpha = solid.astype(float)
        if not floor:
            clear, sooty = (
                np.isin(things, [n for kind in kinds for n in scene.things(kind)]) & solid
                for kinds in (("ground", "bare"), ("soot",))
            )
            alpha = np.where(clear, 0.0, np.where(sooty, 1.0 - own.mean(axis=2), alpha))
            made = np.where(sooty[..., None], 0.0, made)
        inner = (slice(EDGE * FINE, -EDGE * FINE),) * 2
        self.fine = np.dstack([np.clip(made, 0.0, 1.0), alpha])[inner]
        self.small = smaller(self.fine)


# ---------------------------------------------------------------------------------- the floors ---

ASPHALT = "4a474c"
GRIT = ("4e4b50", "46434a", "524f54", "434046", "4c4a50")
SLAB, SLAB_LIGHT, SLAB_DARK = "978876", "9a8b79", "938472"
JOINT = "7d7060"


def grit(scene, chance, wide, high, count, colors, sizes, on=lambda _x, _r: True):
    """Small stones that stand out of a floor a little, each again past the edges."""
    for _ in range(count):
        x, r = chance.uniform(0, wide), chance.uniform(0, high)
        size, color = chance.uniform(*sizes), chance.choice(colors)
        if on(x, r):
            for a, b in everywhere(x, r, wide, high):
                scene.pebble(a, b, size, color)


def asphalt(tiles=8):
    """The road: grit of five near shades in tar, and stretches a shade lighter or darker."""
    scene, chance, long = Ground(), random.Random(3), tiles * TILE
    scene.thing(0, 0)
    scene.plane(-BEYOND, long + BEYOND, -BEYOND, long + BEYOND, ASPHALT, -0.05)
    for n in range(26):
        x, r = chance.uniform(0, long), chance.uniform(0, long)
        ring = blob(chance, 0, 0, chance.uniform(14, 44), chance.uniform(8, 22))
        color = chance.choice(("4c494e", "48454a"))
        level = -0.045 + n * 0.0015
        for a, b in everywhere(x, r, long, long, 44):
            scene.shape([(a + p, b + q) for p, q in ring], color, level)
    grit(scene, chance, long, long, tiles * tiles * 190, GRIT, (0.4, 1.15))
    return scene


# The joints of the sidewalk: slabs 1.28 m wide and 1.24 deep. A street and the block after it are 608 pixels one way and
# 560 the other, so both lengths of a slab go into them whole and a street's joints lie at the same places everywhere.
ROWS = (0, 20)
FIRST = 14  # so that on the sidewalk north of a road a joint falls on the one behind the curb


def slabs(scene, chance, wide, high, columns, rows, tones, joint, gap=1.0, bond=0.0, thick=0.5, cut=0.25, first=0):
    """Slabs in a grid: `columns` their width, `rows` the joints over one period, `bond` how far every second row is
    shifted, `first` the row of the lowest joint. Each has a shade of its own out of `tones`, and the same one past the edges."""
    scene.thing(0, 0)
    scene.plane(-BEYOND, wide + BEYOND, -BEYOND, high + BEYOND, joint, -thick * 0.9)
    period, along = rows[-1], round(wide / columns)
    lines = [(first + k * period + a, first + k * period + b) for k in range(high // period) for a, b in itertools.pairwise(rows)]
    for n, (low, top) in enumerate(lines):
        for k in range(along):
            tone = chance.choice(tones)
            x = k * columns + (bond if n % 2 else 0.0)
            for a, b in everywhere(x, low, wide, high, columns):
                scene.slab(a + gap, a + columns, b + gap, b + top - low, tone, 0.0, thick, cut)


def sidewalk(tiles=8, high=10 * TILE):
    """Cast slabs, each a shade of its own, with trodden spots and fine grit."""
    scene, chance, long = Ground(), random.Random(11), tiles * TILE
    area = long * high // TILE**2
    tones = [SLAB] * 9 + [SLAB_LIGHT] * 4 + [SLAB_DARK] * 4
    slabs(scene, chance, long, high, 32, ROWS, tones, JOINT, first=FIRST)
    grit(scene, chance, long, high, area * 26, (SLAB_DARK, SLAB_LIGHT, "8d7e6d"), (0.4, 0.9))
    for _ in range(area // 2):  # trodden gum
        x, r = chance.uniform(0, long), chance.uniform(0, high)
        ring = blob(chance, 0, 0, chance.uniform(0.8, 1.5), chance.uniform(0.5, 0.9), 9)
        for a, b in everywhere(x, r, long, high):
            scene.shape([(a + p, b + q) for p, q in ring], "857766", 0.02)
    return scene


COBBLES = ("85837b", "7d7c74", "8d8a81", "757570", "827c73", "85837b")


def cobbles(scene, chance, x0, columns, high, tones=COBBLES, whole=True):
    """Rows of worn granite cobbles, half a stone on from each other. Each has a size, a shade and a height of its own.
    They are a floor that goes on past its sides, or not `whole`, a strip that goes on past its ends alone."""
    wide, step = 8.0, 32 / 5
    for n in range(round(high / step)):
        offs = [chance.uniform(-0.9, 0.9) for _ in range(columns)]
        for k in range(columns):
            color, lift, low, top = chance.choice(tones), chance.uniform(-0.5, 0.0), chance.uniform(0.2, 0.7), chance.uniform(0.2, 0.7)
            east = offs[(k + 1) % columns]
            x = x0 + k * wide + (wide / 2 if n % 2 else 0.0)
            again = [(x, n * step + way * high) for way in (-1, 0, 1)]
            for a, b in everywhere(x, n * step, columns * wide, high, wide) if whole else again:
                scene.slab(a + offs[k] + 0.45, a + wide + east - 0.45, b + low, b + step - top, color, lift, 1.6, 1.1)


def alley(tiles=4):
    """Pale cobbles, rounded by wear, with dirt between them, and moss in places."""
    scene, chance, long = Ground(), random.Random(5), tiles * TILE
    scene.thing(0, 0)
    scene.plane(-BEYOND, long + BEYOND, -BEYOND, long + BEYOND, "474541", -0.95)
    for n in range(9):
        ring = blob(chance, 0, 0, chance.uniform(8, 20), chance.uniform(5, 12))
        x, r = chance.uniform(0, long), chance.uniform(0, long)
        for a, b in everywhere(x, r, long, long, 24):
            scene.shape([(a + p, b + q) for p, q in ring], "4a5440", -0.94 + n * 0.002)
    cobbles(scene, chance, 0.0, tiles * 4, long)
    return scene


BRICKS = ("84695c", "8a6f61", "7d6357", "8f7566", "84695c", "78665e")


def alley_of_brick(tiles=4):
    """A try: old brick laid in a herringbone, a brick eight pixels by four."""
    scene, chance, long, side = Ground(), random.Random(6), tiles * TILE, 4
    scene.thing(0, 0)
    scene.plane(-BEYOND, long + BEYOND, -BEYOND, long + BEYOND, "4e4541", -0.6)
    for x, r in itertools.product(range(long // side), repeat=2):
        lies = (x - r) % 4
        if lies in (0, 3):
            wide, high = (2 * side, side) if lies == 0 else (side, 2 * side)
            color, lift = chance.choice(BRICKS), chance.uniform(-0.3, 0.0)
            for a, b in everywhere(x * side, r * side, long, long, 2 * side):
                scene.slab(a + 0.3, a + wide - 0.3, b + 0.3, b + high - 0.3, color, lift, 1.0, 0.4)
    return scene


def alley_of_concrete(tiles=4):
    """A try: an alley's whole width of cast slabs that fall to a gutter of cobbles down the middle."""
    scene, chance, wide, high = Ground(), random.Random(7), 2 * TILE, tiles * TILE
    scene.thing(0, 0)
    scene.plane(-BEYOND, wide + BEYOND, -BEYOND, high + BEYOND, "45433f", -0.8)
    for k in range(-1, high // 32 + 1):
        for x0, x1 in ((-BEYOND, 23.5), (40.5, wide + BEYOND)):
            tone = ("75746f", "7a7974", "70706b", "777570")[(k * 3 + (x0 > 0) * 2) % 4]
            scene.slab(x0, x1, k * 32 + 0.5, k * 32 + 31.5, tone, 0.0, 0.8, 0.3)
    cobbles(scene, chance, 24.0, 2, high, ("5f605c", "666762", "585955"), whole=False)
    grit(scene, chance, wide, high, 260, ("6c6b67", "807f7a"), (0.4, 0.9), lambda x, _r: not 20 < x < 44)
    return scene


def flags(seed, columns, rows, tones, joint, tiles=4, bond=0.0, gap=1.0, specks=12, cut=0.25):
    """A floor of slabs like the sidewalk's, for the places that are not a street."""

    def build():
        scene, chance, long = Ground(), random.Random(seed), tiles * TILE
        slabs(scene, chance, long, long, columns, rows, tones, joint, gap, bond, cut=cut)
        grit(scene, chance, long, long, tiles * tiles * specks, tones, (0.4, 0.9))
        return scene

    return build


def hexagons(tiles=4):
    """Six-sided pavers as New York's parks have them, two to a tile across and four rows up."""
    scene, chance, long = Ground(), random.Random(8), tiles * TILE
    scene.thing(0, 0)
    scene.plane(-BEYOND, long + BEYOND, -BEYOND, long + BEYOND, "50575e", -0.45)
    half, row = 8.0, 8.0
    ring = [(0, row * 2 / 3), (-half, row / 3), (-half, -row / 3), (0, -row * 2 / 3), (half, -row / 3), (half, row / 3)]
    for n in range(tiles * 4):
        for k in range(tiles * 2):
            color = chance.choice(("5c636b", "5c636b", "5e656d", "5a6169"))
            for a, b in everywhere(k * 16 + (8 if n % 2 else 0), n * row, long, long, 16):
                corners = [(a + x * 0.95, b + r * 0.94) for x, r in ring]
                scene.shape(corners, color)
    grit(scene, chance, long, long, tiles * tiles * 8, ("565d65", "626970"), (0.4, 0.8))
    return scene
