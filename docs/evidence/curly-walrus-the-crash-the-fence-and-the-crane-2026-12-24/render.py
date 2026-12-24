"""Renders what shuts a whole street, each a picture of its own, and its long shadow.

Run by Blender, with no window and nothing installed beside it, from the root of the repository:

    blender --background --factory-startup --threads 4 --python-exit-code 1 --python render.py -- --out DIR [--only NAME ...]

`DIR/NAME.png` is the picture at the game's size, `DIR/NAME_shadow.png` its shadow, and `DIR/things.json` says where on each the ground
point lies (the middle of the street) and what ground its foot covers, in pixels of the picture.
"""

import argparse
import json
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import pieces  # noqa: E402, F401  (sets where the others are found)
import bench  # noqa: E402
import crash  # noqa: E402
import crane  # noqa: E402
import fence  # noqa: E402
import works  # noqa: E402
from drawing import EDGE, FINE, Picture  # noqa: E402
from pieces import C, Rendered, S, Scene, save, thing_picture  # noqa: E402

THINGS = crash.THINGS | fence.THINGS | crane.THINGS | {name: works.THINGS[name] for name in ("barrier_across_far", "barrier_across_near")}
# How far below the middle of the street each is sorted among whoever walks: at the lower wall on a street running across, which it
# fills, and at its own front on one running up.
SORTED = {"crash_up": 16.0, "crash_across": 40.0}


def solid(scene):
    return [(p, f) for (_t, _c, _s, kind), (p, f) in scene.parts.items() if kind != "ground"]


def shadow_picture(scene, scratch):
    """The long shadow on the ground: every point falls half its height to the west and as far south, as the street's other shadows."""
    pressed = Scene()
    for points, faces in solid(scene):
        if max(z for _x, _y, z in points) > 0.0:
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
    parser.add_argument("--still", action="store_true", help="without the steam")
    options = parser.parse_args(argv)
    unknown = set(options.only or ()) - {*THINGS}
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
        save(small, out / f"{name}.png")
        shade, foot = shadow_picture(scene, out / "scratch")
        save(shade, out / f"{name}_shadow.png")
        points = [p for part, _f in solid(scene) for p in part]
        low = [(x, y) for x, y, z in points if 0.0 <= z < 3.0]
        xs, ys = zip(*low, strict=True)
        table[name] = {"foot": [int(v) for v in at], "shadow": [int(v) for v in foot],
                       "covers": [round(v, 1) for v in (min(xs), -max(ys) * S, max(xs), -min(ys) * S)],
                       "high": round(max(p[2] for p in points) * C, 1), "sort": SORTED.get(name, 118.0 if "_across" in name else 24.0)}  # fmt: skip
        if name in crash.VENTS and not options.still:
            table[name] |= {"moving": steaming(name, out), "what": "steam", "pictures": crash.LOOP}
        listed.write_text(json.dumps(table, indent=1) + "\n")
        print("made", name, table[name], flush=True)


def steaming(name, out):
    """The steam of a crash alone, `NAME_steam_00.png` and on, cut off where a car stands before it. Answers where the middle of the street is
    on those pictures."""
    x, y, z = crash.VENTS[name]
    west, low, canvas = int(x) - 40, int(bench.row(y, z)) - 14, (62, 62)
    for n in range(crash.LOOP):
        scene = Scene()
        crash.cars(scene, name)
        since = len(scene.lines)
        crash.steam(scene, name, n / crash.LOOP)
        renders = Rendered(scene, Scene(), west, low, canvas, out / "scratch")
        fine = Picture(renders, 4).fine.copy()
        where = renders.plain("where")[EDGE * FINE : -EDGE * FINE, EDGE * FINE : -EDGE * FINE]
        fine[~((where[..., 3] > 0.5) & (np.rint(where[..., 0]) >= since))] = 0.0
        small = bench.smaller(fine)
        small[..., 3] *= 0.7
        save(small, out / f"{name}_steam_{n:02d}.png")
    return [-west, canvas[1] + low]


if __name__ == "__main__":
    main()
