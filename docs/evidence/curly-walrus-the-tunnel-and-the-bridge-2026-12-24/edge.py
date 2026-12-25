"""What the tunnel, the bridge and the city's edge are built of: where the shapes, the camera, the light, the trees and the quay's lamps come
from, one kind of cut stone for all of them, and how a wide picture is rendered window by window.

One unit is 4 cm, one pixel across the picture; x runs east, y north, z up. On the screen a unit of y is 0.64 pixels and a unit of z 0.77.
"""

import math
import random
import sys
from pathlib import Path

import bmesh
import numpy as np

sys.dont_write_bytecode = True
sys.path[1:1] = [str(Path(__file__).resolve().parent.parent / "sandy-penguin-the-streets-furniture-2026-12-19")]

from stand import C, S, Rendered, Scene, save, smaller, thing_picture  # noqa: E402, F401
from drawing import FINE, blend  # noqa: E402, F401

# The stone is the sidewalks' and the public buildings', gone gray with soot and rain.
STONE, STONE_LIGHT, STONE_DARK, STONE_DEEP = "a89c8a", "bfb3a0", "8d8273", "6d6459"
IRON, IRON_LIGHT, IRON_DARK = "474b4b", "666b69", "363839"
GLOW = "ffe9b0"
FONT = {
    "T": ("11111", "00100", "00100", "00100", "00100", "00100", "00100"), "U": ("10001", "10001", "10001", "10001", "10001", "10001", "01110"),
    "N": ("10001", "11001", "10101", "10101", "10011", "10001", "10001"), "E": ("11111", "10000", "10000", "11110", "10000", "10000", "11111"),
    "L": ("10000", "10000", "10000", "10000", "10000", "10000", "11111"), "O": ("01110", "10001", "10001", "10001", "10001", "10001", "01110"),
    "R": ("11110", "10001", "10001", "11110", "10100", "10010", "10001"), "H": ("10001", "10001", "10001", "11111", "10001", "10001", "10001"),
    "S": ("01111", "10000", "10000", "01110", "00001", "00001", "11110"), "B": ("11110", "10001", "10001", "11110", "10001", "10001", "11110"),
    "I": ("111", "010", "010", "010", "010", "010", "111"), "D": ("11110", "10001", "10001", "10001", "10001", "10001", "11110"),
    "G": ("01110", "10001", "10000", "10111", "10001", "10001", "01110"), " ": ("000",) * 7,
}  # fmt: skip


def hull(points):
    """The faces round a cloud of points, and the points that lie on it."""
    work = bmesh.new()
    for p in points:
        work.verts.new(p)
    bmesh.ops.convex_hull(work, input=work.verts)
    bmesh.ops.dissolve_limit(work, angle_limit=0.14, verts=work.verts, edges=work.edges)
    used = [v for v in work.verts if v.link_faces]
    number = {v: n for n, v in enumerate(used)}
    made = [tuple(v.co) for v in used], [tuple(number[v] for v in f.verts) for f in work.faces]
    work.free()
    return made


def block(scene, chance, at, half, color, turn=0.0, tip=0.0, corners=13):
    """A block of the mountain's rock, its corners broken off: `half` is half its width, depth and height, `tip` how the layers lie."""
    points = []
    for _ in range(corners):
        out = [chance.gauss(0, 1) for _ in range(3)]
        most = max(abs(v) for v in out)
        long = math.sqrt(sum(v * v for v in out))
        x, y, z = (v * (0.62 / most + 0.38 / long) * h for v, h in zip(out, half, strict=True))
        x, z = x * math.cos(tip) - z * math.sin(tip), x * math.sin(tip) + z * math.cos(tip)
        points.append((at[0] + x * math.cos(turn) - y * math.sin(turn), at[1] + x * math.sin(turn) + y * math.cos(turn), at[2] + z))
    scene.add(*hull(points), color)


def put(scene, built, at, size=1.0, turn=0.0):
    """Sets what another scene holds into this one, `size` times as large and turned."""
    c, s, number = math.cos(turn), math.sin(turn), {}
    for (thing, color, smooth, kind), (points, faces) in built.parts.items():
        if kind == "ground":
            continue
        if thing not in number:
            scene.thing(*built.lines[thing])
            number[thing] = scene.now
        scene.now = number[thing]
        scene.add([(at[0] + (x * c - y * s) * size, at[1] + (x * s + y * c) * size, at[2] + z * size) for x, y, z in points], faces, color, smooth, kind)
    for where, power, wide in built.lamps:
        scene.lamp(tuple(at[n] + where[n] * size for n in range(3)), power * size * size, wide)
    scene.now = len(scene.lines) - 1


def course(scene, chance, x0, x1, y0, y1, z0, z1, wide, colors, shift=0.0, line=2.2, seam=1.1, cut=0.7):
    """One course of cut stone from `x0` to `x1`, its joints `wide` apart; a stone at either end is cut to fit."""
    x = x0 + wide * shift
    cuts = [x0]
    while x < x1 - 5:
        if x > x0 + 5:
            cuts.append(x)
        x += wide * chance.uniform(0.86, 1.14)
    for a, b in zip(cuts, [*cuts[1:], x1], strict=True):
        scene.thing(line, seam)
        scene.box((a, y0 + chance.uniform(0, 0.5), z0), (b, y1, z1), chance.choice(colors), cut)


def words(scene, text, middle, y, top, color, across=1.0):
    """Letters five pixels wide and seven high, standing a little out of a wall, each on whole pixels of the picture."""
    row, wide = 1.0 / C, sum(len(FONT[letter][0]) + 1 for letter in text) - 1
    u = math.floor(middle - wide * across / 2)
    face = (y - 0.5) * S
    top = (round(face + top * C) - face) / C
    for letter in text:
        for j, line in enumerate(FONT[letter]):
            for i, on in enumerate(line):
                if on == "1":
                    scene.box((u + i * across, y - 0.5, top - (j + 1) * row), (u + (i + 1) * across, y, top - j * row), color)
        u += (len(FONT[letter][0]) + 1) * across


def name_plate(scene, text, y, bottom):
    """The plate both ways out carry their name on: dark metal with pale letters, its face at `y`, its lower edge at height `bottom`."""
    scene.thing(1.8, 0.9)
    scene.box((-56.0, y, bottom), (56.0, y + 1.0, bottom + 17.0), blend(STONE_DEEP, IRON_DARK, 0.35), 0.4)
    words(scene, text, 0.0, y, bottom + 13.5, "e9d9ae")


class Standing:
    """A tree or a bush rendered once and set into a wide picture wherever it grows, behind what stands before it there."""

    def __init__(self, build, size, scratch, samples):
        scene, held = Scene(), Scene()
        build(held)
        put(scene, held, (0.0, 0.0, 0.0), size)
        _small, self.fine, self.foot, _north = thing_picture(scene, scratch, samples)

    def into(self, fine, north, at, west, low, flip=False):
        """Draws it with its foot at `at` into the fine picture whose left and lower edges are `west` and `low`."""
        mine = self.fine[:, ::-1] if flip else self.fine
        foot = self.fine.shape[1] / FINE - self.foot[0] if flip else self.foot[0]
        left = round((at[0] - foot - west) * FINE)
        top = round(fine.shape[0] - (at[1] * S + at[2] * C - low + self.foot[1]) * FINE)
        a, b, c, d = max(left, 0), min(left + mine.shape[1], fine.shape[1]), max(top, 0), min(top + mine.shape[0], fine.shape[0])
        if a >= b or c >= d:
            return
        part = mine[c - top : d - top, a - left : b - left]
        here = (part[..., 3] > 0.5) & (at[1] - 5.0 < north[c:d, a:b])  # as a whole behind what stands before its foot
        fine[c:d, a:b][here] = part[here]
        north[c:d, a:b][here] = at[1] - 5.0

    def shade(self, fine, at, west, low, wide):
        """The ground under it is darker, more so to the west and the south."""
        x, row = (at[0] - 0.35 * wide - west) * FINE, fine.shape[0] - (at[1] * S + at[2] * C - 0.12 * wide - low) * FINE
        rows, columns = np.ogrid[: fine.shape[0], : fine.shape[1]]
        under = ((columns - x) / (wide * FINE)) ** 2 + ((rows - row) / (wide * 0.62 * FINE)) ** 2 < 1.0
        fine[under, :3] *= 0.74


def picture(scene, scratch, samples, size, window=(214, 200), plants=()):
    """The picture of a scene that is too wide for one render, put together from windows. `size` is (west, foot, (wide, high)), `plants` are
    (what stands, where, how wide its shade is, whether it is turned over)."""
    west, low, (wide, high) = size
    whole = np.zeros((high, wide, 4))
    for top in range(0, high, window[1]):
        for left in range(0, wide, window[0]):
            w, h = min(window[0], wide - left), min(window[1], high - top)
            foot = low + high - top - h
            near = within(scene, west + left - 40, west + left + w + 40, foot - 60, foot + h + 60)
            small, fine, _at, north = thing_picture(near, scratch, samples, (west + left, foot, (w, h)))
            for plant, at, spread, _flip in plants:
                plant.shade(fine, at, west + left, foot, spread)
            for plant, at, _spread, flip in plants:
                plant.into(fine, north, at, west + left, foot, flip)
            whole[top : top + h, left : left + w] = smaller(fine) if plants else small
            print("window", left, top, flush=True)
    return whole


def within(scene, west, east, low, high):
    """What of a scene is seen in a window or throws its shade into it."""
    near = Scene()
    near.lines, near.lamps = scene.lines, scene.lamps
    for key, (points, faces) in scene.parts.items():
        rows = [y * S + z * C for _x, y, z in points]
        if min(p[0] for p in points) < east and max(p[0] for p in points) > west and min(rows) < high and max(rows) > low:
            near.parts[key] = (points, faces)
    return near


def lowpass(chance, count, long):
    """A soft up and down along x that comes round after `long`: a function that gives -1 to 1."""
    waves = [(n, chance.uniform(0.4, 1.0) / n**0.6, chance.uniform(0, math.tau)) for n in range(1, count + 1)]
    whole = sum(a for _n, a, _p in waves) * 0.62
    return lambda x: max(-1.0, min(1.0, sum(a * math.sin(math.tau * n * x / long + p) for n, a, p in waves) / whole))


def dice(*seed):
    return random.Random(" ".join(map(str, seed)))
