"""Renders the broken water mains of `breaks.py`, each a picture of its own with its long shadow.

Run by Blender, with no window and nothing installed beside it, from the root of the repository:

    blender --background --factory-startup --threads 4 --python-exit-code 1 --python render.py -- --out DIR [--only NAME ...]

`DIR/NAME_00.png` and on are the pictures of a loop at the game's size, `DIR/NAME_shadow.png` the shadow that falls beside them, and
`DIR/things.json` says where on each the ground point lies (the middle of the street), in pixels of the picture.
"""

import argparse
import itertools
import json
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import breaks  # noqa: E402
import pieces  # noqa: E402, F401  (sets where the others are found)
import bench  # noqa: E402
import flow  # noqa: E402
from drawing import EDGE, FINE, INK, C, Picture, Renders, S, Scene, outlines, rgb, shifted, smaller  # noqa: E402
from kit import Rendered  # noqa: E402
from pieces import save  # noqa: E402

SHADOW = 0.22  # how much the game's shadows take of what they fall on
HALF = 2  # the water is painted in blocks of so many fine pixels
INNER = (slice(EDGE * FINE, -EDGE * FINE),) * 2


def light(numbers):
    return np.where(numbers <= 0.04045, numbers / 12.92, ((numbers + 0.055) / 1.055) ** 2.4)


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
        close = np.zeros(solid.shape)
        for far in range(1, 5):  # rings of half a pixel round whatever stands in the water
            for dy, dx in ((far, 0), (-far, 0), (0, far), (0, -far), (far, far), (far, -far), (-far, far), (-far, -far)):
                close = np.maximum(close, shifted(others, dy * 4, dx * 4, False) * (1.0 - far / 6.0))
        cut = (slice(HALF // 2, None, HALF),) * 2
        there = water[cut] | shifted(water, -HALF // 2, 0, False)[cut] | shifted(water, 0, -HALF // 2, False)[cut]
        u, v = (a[cut][there].astype(np.float32) for a in self.street.back(x, y))
        color, cover = np.zeros((*there.shape, 3)), np.zeros(there.shape)
        color[there], cover[there] = self.flood.paint(u, v, self.t, close[cut][there])
        color, cover = (np.repeat(np.repeat(a, HALF, axis=0), HALF, axis=1) for a in (color, cover))
        self.wet, self.colors, self.cover = water | wall, light(color), np.where(water, cover, 1.0)
        u, _v = self.street.back(x, y)
        lap = 7.0 + 4.0 * flow.noise(u / 12.0, u * 0.0 + 0.5, 60)
        reached = self.flood.reach(u, y) > 0
        self.cover[wall] = np.where(reached & (z < lap), 0.34, 0.0)[wall]
        self.colors[wall] = light(rgb(flow.TONES["damp"]))
        self.water = water


def shadow_mask(scene, west, low, canvas, scratch):
    """Where the long shadow of what stands there falls, half its height to the west and as far south."""
    pressed = Scene()
    for (_thing, color, _smooth, kind), (points, faces) in scene.parts.items():
        if kind != "ground" and color not in (flow.WATER, flow.WET) and max(z for _x, _y, z in points) > 0.0:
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
    parser.add_argument("--card", action="store_true", help="render on the graphics card, through CUDA")
    options = parser.parse_args(argv)
    Rendered.CARD = options.card
    out = options.out.resolve()
    (out / "scratch").mkdir(parents=True, exist_ok=True)
    listed = out / "things.json"
    table = json.loads(listed.read_text()) if listed.exists() else {}
    for name in options.only or breaks.THINGS:
        build, street = breaks.THINGS[name]
        scenes = {}
        for n in range(breaks.LOOP_PICTURES):
            if n % 4 == 0 or options.pictures is None or n in options.pictures:
                scene = Scene()
                scenes[n] = (scene, build(scene, street, n / breaks.LOOP_PICTURES))
        sides = [bench.bounds(scene) for scene, _flood in scenes.values()]
        west, low = int(min(b[0] for b in sides)) - 24, int(min(b[2] for b in sides)) - 24
        canvas = (int(max(b[1] for b in sides)) + 4 - west, int(max(b[3] for b in sides)) + 14 - low)
        for n in options.pictures if options.pictures is not None else range(breaks.LOOP_PICTURES):
            scene, flood = scenes[n]
            small, shade = pictured(scene, street, flood, n / breaks.LOOP_PICTURES, (west, low, canvas), out / "scratch", options.samples)
            save(small, out / f"{name}_{n:02d}.png")
            if n == 0:
                save(shade, out / f"{name}_shadow.png")
            print("made", name, n, canvas, flush=True)
        at = [-west, canvas[1] + low]
        table[name] = {"foot": at, "shadow": at, "pictures": breaks.LOOP_PICTURES, "sort": 118.0 if street.runs == "across" else 24.0}
        listed.write_text(json.dumps(table, indent=1) + "\n")


if __name__ == "__main__":
    main()
assert itertools
