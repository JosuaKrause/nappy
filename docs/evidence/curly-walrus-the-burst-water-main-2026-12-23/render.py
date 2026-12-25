"""Renders the broken water mains of `breaks.py`, each a picture of its own with its long shadow.

Run by Blender, with no window and nothing installed beside it, from the root of the repository:

    blender --background --factory-startup --threads 4 --python-exit-code 1 --python render.py -- --out DIR [--only NAME ...]

`DIR/NAME_00.png` and on are the pictures of a loop at the game's size, `DIR/NAME_shadow.png` the shadow that falls beside them, and
`DIR/things.json` says where on each the ground point lies (the middle of the street), in pixels of the picture.
"""

import argparse
import json
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import breaks  # noqa: E402
import pieces  # noqa: E402, F401  (sets where the others are found)
import bench  # noqa: E402
import bpy  # noqa: E402
import drawing  # noqa: E402
import flow  # noqa: E402
from drawing import EDGE, FINE, INK, C, Picture, Renders, S, Scene, outlines, rgb, shifted, smaller  # noqa: E402
from kit import Rendered  # noqa: E402
from pieces import save  # noqa: E402

SHADOW = 0.22  # how much the game's shadows take of what they fall on
HALF = 2  # the water is painted in blocks of so many fine pixels
INNER = (slice(EDGE * FINE, -EDGE * FINE),) * 2


def light(numbers):
    return np.where(numbers <= 0.04045, numbers / 12.92, ((numbers + 0.055) / 1.055) ** 2.4)


def softened(light, things, facing, reach=3):
    """The light with its grain gone, as `drawing.softened` does it, on every second fine pixel: the mean of what lies around and shows the
    same thing and faces the same way."""
    total, count = light.copy(), np.ones_like(light)
    high, wide = light.shape
    ways = [(dy, dx) for dy in range(-reach, reach + 1) for dx in range(-reach, reach + 1) if 0 < dy * dy + dx * dx <= reach * reach]

    def band(low, up):
        for dy, dx in ways:
            y0, y1, x0, x1 = max(low, dy, 0), min(up, high + min(dy, 0)), max(dx, 0), wide + min(dx, 0)
            if y1 <= y0:
                continue
            here, there = (slice(y0, y1), slice(x0, x1)), (slice(y0 - dy, y1 - dy), slice(x0 - dx, x1 - dx))
            same = things[here] == things[there]
            same &= np.einsum("ijk,ijk->ij", facing[here], facing[there]) > 0.97
            total[here] += light[there] * same
            count[here] += same

    in_bands(band, high)
    return total / count


def in_bands(work, count, threads=2):
    """`work(from, to)` over `count` rows, two small pieces at a time."""
    edges = np.linspace(0, count, 12 * threads + 1).astype(int)
    with ThreadPoolExecutor(threads) as pool:
        list(pool.map(work, edges[:-1], edges[1:]))


drawing.softened = lambda light, _things, _facing: light  # `Flooded.light` has done it


class Flooded(Rendered):
    """The renders of a scene with water in it, which gets its colors here, point by point, by where on the street it is."""

    def flooded(self, street, flood, t):
        self.street, self.flood, self.t, self.cover = street, flood, t, None

    def plain(self, name):
        seen = super().plain(name)
        if name != "color":
            return seen
        if self.cover is None:
            self._paint(seen)
        seen = seen.copy()
        seen[self.wet, :3] = self.colors[self.wet]
        return seen

    def _shot(self, *how, **more):
        return super()._shot(*how, **more).astype(np.float32)

    def panes(self):
        """There is no glass here."""
        shape = (self.size[1] * FINE, self.size[0] * FINE)
        return np.zeros(shape, dtype=bool), np.zeros((*shape, 3))

    def light(self, name, samples):
        """The light on every second fine pixel, laid out on all of them: it falls in broad steps, and the lines are drawn finer."""
        if name == "lamps":
            return np.zeros((self.size[1] * FINE, self.size[0] * FINE))
        where, facing = super().plain("where"), super().plain("facing")
        solid = where[::2, ::2, 3] > 0.5
        things = np.where(solid, np.rint(where[::2, ::2, 0]), -1).astype(np.int32)
        facing = (facing[::2, ::2, :3] * 2.0 - 1.0).astype(np.float32)
        bpy.context.scene.render.resolution_percentage = 50
        made = softened(super().light(name, samples).astype(np.float32), things, facing)
        bpy.context.scene.render.resolution_percentage = 100
        return np.repeat(np.repeat(made, 2, axis=0), 2, axis=1)

    def _paint(self, seen):
        where = super().plain("where")
        solid = where[..., 3] > 0.5
        high, wide = solid.shape
        x = np.broadcast_to(self.west + (np.arange(wide) + 0.5) / FINE, solid.shape)
        rows = np.broadcast_to((self.foot + (high - np.arange(high) - 0.5) / FINE)[:, None], solid.shape)
        y = S * rows + C * (np.where(solid, where[..., 1], 2000.0) - 2000.0)
        z = (rows - S * y) / C
        water, wall = ((np.abs(seen[..., :3] - light(rgb(code))).max(axis=2) < 1e-3) & solid for code in (flow.WATER, flow.WET))
        others = solid & ~water & ~wall & (z > 0.4) & (z < 12.0)
        close = np.zeros(solid.shape, dtype=np.float32)
        for far in range(1, 5):  # rings of half a pixel round whatever stands in the water
            for dy, dx in ((far, 0), (-far, 0), (0, far), (0, -far), (far, far), (far, -far), (-far, far), (-far, -far)):
                close = np.maximum(close, shifted(others, dy * 4, dx * 4, False) * (1.0 - far / 6.0))
        cut = (slice(HALF // 2, None, HALF),) * 2
        there = water[cut] | shifted(water, -HALF // 2, 0, False)[cut] | shifted(water, 0, -HALF // 2, False)[cut]
        u, v = (a[cut][there].astype(np.float32) for a in self.street.back(x, y))
        color, cover = np.zeros((*there.shape, 3), dtype=np.float32), np.zeros(there.shape, dtype=np.float32)
        beside, tint, share = close[cut][there], np.zeros((len(u), 3), dtype=np.float32), np.zeros(len(u), dtype=np.float32)

        def band(a, b):
            tint[a:b], share[a:b] = self.flood.paint(u[a:b], v[a:b], self.t, beside[a:b])

        in_bands(band, len(u))
        color[there], cover[there] = tint, share
        color, cover = (np.repeat(np.repeat(a, HALF, axis=0), HALF, axis=1) for a in (color, cover))
        self.wet, self.colors, self.cover = water | wall, light(color).astype(np.float32), np.where(water, cover, 1.0).astype(np.float32)
        u, _v = self.street.back(x, y)
        lap = 7.0 + 4.0 * flow.noise(u / 12.0, u * 0.0 + 0.5, 60)
        reached = self.flood.reach(u, y) > 0
        self.cover[wall] = np.where(reached & (z < lap), 0.34, 0.0)[wall]
        self.colors[wall] = light(rgb(flow.TONES["damp"]))
        self.water = water


def shadow_mask(scene, west, low, canvas, scratch, drops=True):
    """Where the long shadow of what stands there falls, half its height to the west and as far south, with that of the `drops` or without."""
    none = (flow.WATER, flow.WET) if drops else (flow.WATER, flow.WET, *breaks.SPRAY)
    pressed = Scene()
    for (_thing, color, _smooth, kind), (points, faces) in scene.parts.items():
        if kind != "ground" and color not in none and max(z for _x, _y, z in points) > 0.0:
            pressed.add([(x - bench.FALL * max(z, 0), y - bench.FALL * max(z, 0) / S, 0.0) for x, y, z in points], faces, "ffffff")
    return Renders(pressed, Scene(), west, low, canvas, scratch).plain("color")[..., 3][INNER] > 0.5


def pictured(scene, street, flood, t, size, scratch, samples):
    """The picture at the game's size, and the shadow beside it."""
    west, low, canvas = size
    renders = Flooded(scene, bench.sky(), west, low, canvas, scratch)
    renders.flooded(street, flood, t)
    picture = Picture(renders, samples)
    where = renders.plain("where")
    solid = where[..., 3] > 0.5
    things = np.where(solid, np.rint(where[..., 0]), 0).astype(int)
    far = np.where(solid, where[..., 1], 9000.0)
    lines = outlines(things, far, scene.lines)[INNER]
    fine = picture.fine.copy()
    clear = picture.ground | (fine[..., 3] < 0.5)
    fine[..., 3] = np.where(lines, 1.0, renders.cover[INNER])
    fine[clear] = 0.0
    fine[clear & lines] = (*(rgb(INK) * 0.75), 1.0)
    fallen = shadow_mask(scene, west, low, canvas, scratch)
    on = fallen & ((renders.water[INNER] & ~lines))
    under = fine[..., 3:4] * (1 - SHADOW)
    whole = 1 - (1 - fine[..., 3:4]) * (1 - SHADOW)
    fine = np.where(on[..., None], np.dstack([fine[..., :3] * under / np.maximum(whole, 1e-6), whole[..., 0]]), fine)
    small = smaller(fine)
    # Beside the water it is a picture of its own, the same through the whole loop, so what moves has no part in it.
    fallen = shadow_mask(scene, west, low, canvas, scratch, False)
    shade = np.zeros((*fallen.shape, 4))
    shade[..., 3] = fallen & ~renders.water[INNER]
    shade = smaller(shade)
    shade[..., :3] = 1.0
    shade[..., 3] = np.where(small[..., 3] > 0.98, 0.0, shade[..., 3])
    return small, shade


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(prog="render.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder everything goes to")
    parser.add_argument("--only", nargs="*", choices=[*breaks.THINGS], help="these things alone")
    parser.add_argument("--pictures", nargs="*", type=int, help="these pictures of the loop alone")
    parser.add_argument("--samples", type=int, default=16, help="rays of light to a fine pixel")
    parser.add_argument("--tiles", type=int, default=2, help="render a picture in so many pieces side by side, which takes less memory")
    parser.add_argument("--card", action="store_true", help="render on the graphics card, through CUDA")
    options = parser.parse_args(argv)
    Rendered.CARD = options.card
    out = options.out.resolve()
    (out / "scratch").mkdir(parents=True, exist_ok=True)
    listed = out / "things.json"
    table = json.loads(listed.read_text()) if listed.exists() else {}
    for name in options.only or breaks.THINGS:
        build, street = breaks.THINGS[name]
        sides = []
        for n in range(0, breaks.LOOP_PICTURES, 6):
            scene = Scene()
            build(scene, street, n / breaks.LOOP_PICTURES)
            sides.append(bench.bounds(scene))
        # A canvas for all pictures of the loop, with room for the shadows and for a drop that flies higher between those four.
        west, low = int(min(b[0] for b in sides)) - 24, int(min(b[2] for b in sides)) - 24
        canvas = (int(max(b[1] for b in sides)) + 4 - west, int(max(b[3] for b in sides)) + 14 - low)
        for n in options.pictures if options.pictures is not None else range(breaks.LOOP_PICTURES):
            began, scene = time.time(), Scene()
            flood = build(scene, street, n / breaks.LOOP_PICTURES)
            cuts = [canvas[0] * k // options.tiles for k in range(options.tiles + 1)]
            tiles = [pictured(scene, street, flood, n / breaks.LOOP_PICTURES, (west + a, low, (b - a, canvas[1])), out / "scratch", options.samples)
                     for a, b in zip(cuts, cuts[1:], strict=False)]  # fmt: skip
            small, shade = (np.hstack(parts) for parts in zip(*tiles, strict=True))
            save(small, out / f"{name}_{n:02d}.png")
            if n == 0:
                save(shade, out / f"{name}_shadow.png")
            print("made", name, n, canvas, round(time.time() - began), "seconds", flush=True)
        at = [-west, canvas[1] + low]
        table[name] = {"foot": at, "shadow": at, "pictures": breaks.LOOP_PICTURES, "sort": 118.0 if street.runs == "across" else 24.0}
        listed.write_text(json.dumps(table, indent=1) + "\n")


if __name__ == "__main__":
    main()
