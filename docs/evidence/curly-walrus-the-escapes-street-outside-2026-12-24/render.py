"""Renders what the war has left on the escape's street, each a picture of its own, and its long shadow.

Run by Blender, with no window and nothing installed beside it, from the root of the repository:

    blender --background --factory-startup --threads 4 --python-exit-code 1 --python render.py -- --out DIR [--card] [--only NAME ...]

`DIR/NAME.png` is the picture at the game's size, `DIR/NAME_shadow.png` its shadow, and `DIR/things.json` says where on each the ground
point lies (the middle of the street, or of the lane) and what ground it covers, in pixels.
"""

import argparse
import json
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))

import beside  # noqa: E402, F401
import pieces  # noqa: E402, F401  (sets where the others are found)
import barricade  # noqa: E402
import bench  # noqa: E402
import collapsed  # noqa: E402
import craters  # noqa: E402
import house  # noqa: E402
from pieces import C, Rendered, S, Scene, save, thing_picture  # noqa: E402

THINGS = craters.THINGS | barricade.THINGS | collapsed.THINGS
SORTED = {"lane_crater_dry": 0.0, "lane_crater_wet": 0.0}


def shadow_picture(scene, scratch):
    """The long shadow on the ground: every point falls half its height to the west and as far south, as the street's other shadows.
    What is in a house, from the scene's `indoors` on, throws none."""
    pressed = Scene()
    for (thing, _c, _s, kind), (points, faces) in scene.parts.items():
        if kind != "ground" and max(z for _x, _y, z in points) > 0.0 and thing < getattr(scene, "indoors", 1e9):
            pressed.add([(x - bench.FALL * max(z, 0), y - bench.FALL * max(z, 0) / S, 0.0) for x, y, z in points], faces, "ffffff")
    west, east, low, high = bench.bounds(pressed)
    west, low = int(west) - 3, int(low) - 3
    size = (int(east) + 3 - west, int(high) + 3 - low)
    mask = bench.Renders(pressed, Scene(), west, low, size, scratch).plain("color")[..., 3] > 0.5
    e = bench.EDGE * bench.FINE
    fine = np.zeros((*mask[e:-e, e:-e].shape, 4))
    fine[..., 3] = mask[e:-e, e:-e]
    small = bench.smaller(fine)
    small[..., :3] = 1.0  # the game gives it the color of its shadows
    return small, (-west, size[1] + low)


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(prog="render.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder everything goes to")
    parser.add_argument("--only", nargs="*", help="these pictures alone")
    parser.add_argument("--samples", type=int, default=24, help="rays of light to a fine pixel")
    parser.add_argument("--card", action="store_true", help="render on the graphics card, through CUDA")
    options = parser.parse_args(argv)
    unknown = set(options.only or ()) - set(THINGS)
    if unknown:
        parser.error(f"no such thing: {', '.join(sorted(unknown))}")
    Rendered.CARD = options.card
    out = options.out.resolve()
    (out / "scratch").mkdir(parents=True, exist_ok=True)
    listed = out / "things.json"
    table = json.loads(listed.read_text()) if listed.exists() else {}
    for name, build in THINGS.items():
        if options.only and name not in options.only:
            continue
        scene = Scene()
        build(scene)
        small, _fine, at, _north = thing_picture(scene, out / "scratch", options.samples)
        if name in collapsed.GONE:  # over the street's wall the picture is no wider than what is gone of the front
            beside_it = np.abs(np.arange(small.shape[1]) + 0.5 - at[0]) > collapsed.GONE[name]
            small[: int(at[1] - collapsed.ACROSS_WALL * S) + 2, beside_it] = 0.0
            small[:10] = 0.0  # the line of the roof's far end
        save(small, out / f"{name}.png")
        shade, foot = shadow_picture(scene, out / "scratch")
        save(shade, out / f"{name}_shadow.png")
        points = [p for (_t, _c, _s, kind), (part, _f) in scene.parts.items() if kind != "ground" for p in part]
        xs, ys = zip(*[(x, y) for x, y, z in points if -1.0 <= z < 3.0], strict=True)
        table[name] = {"foot": [int(v) for v in at], "shadow": [int(v) for v in foot],
                       "covers": [round(v, 1) for v in (min(xs), -max(ys) * S, max(xs), -min(ys) * S)],
                       "high": round(max(p[2] for p in points) * C, 1), "sort": SORTED.get(name, 118.0 if "_across" in name else 24.0)}  # fmt: skip
        if name in collapsed.BITES:  # what is left of the house, over its roof
            house.DEEPEST = 112.0
            bite = collapsed.BITES[name]
            first = house.broken_open(scene, bite)
            small, over = house.broken_picture(scene, bite, first, out / "scratch", options.samples)
            save(small, out / f"{name}_roof.png")
            table[name]["roof"] = [int(v) for v in over]
        listed.write_text(json.dumps(table, indent=1) + "\n")
        print("made", name, small.shape, table[name], flush=True)


if __name__ == "__main__":
    main()
