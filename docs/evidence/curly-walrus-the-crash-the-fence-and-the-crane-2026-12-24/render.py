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
import crane  # noqa: E402
import fence  # noqa: E402
import works  # noqa: E402
from pieces import C, Rendered, S, Scene, save, thing_picture  # noqa: E402

THINGS = fence.THINGS | crane.THINGS | {name: works.THINGS[name] for name in ("barrier_across_far", "barrier_across_near")}
LOAD = "crane_load"
# The window of the load's pictures and of its shadow's, (west, foot, (wide, high)), wide enough for the whole swing.
LOAD_AT, LOAD_SHADE_AT = (-86, 26, (84, 252)), (-172, -40, (150, 140))


def solid(scene):
    return [(p, f) for (_t, _c, _s, kind), (p, f) in scene.parts.items() if kind != "ground"]


def shadow_picture(scene, scratch, size=None):
    """The long shadow on the ground: every point falls half its height to the west and as far south, as the street's other shadows. `size`
    is (west, foot, (wide, high)) where the picture's is given."""
    pressed = Scene()
    for points, faces in solid(scene):
        if max(z for _x, _y, z in points) > 0.0:
            pressed.add([(x - bench.FALL * max(z, 0), y - bench.FALL * max(z, 0) / S, 0.0) for x, y, z in points], faces, "ffffff")
    west, east, low, high = bench.bounds(pressed)
    west, low = int(west) - 3, int(low) - 3
    size = (west, low, (int(east) + 3 - west, int(high) + 3 - low)) if size is None else size
    west, low, size = size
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
    parser.add_argument("--every", type=int, default=1, help="of the load's loop only every so many-th picture")
    parser.add_argument("--first", type=int, default=0, help="the picture of the load's loop to begin with")
    options = parser.parse_args(argv)
    unknown = set(options.only or ()) - {*THINGS, LOAD}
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
                       "high": round(max(p[2] for p in points) * C, 1), "sort": 118.0 if "_across" in name else 24.0}  # fmt: skip
        listed.write_text(json.dumps(table, indent=1) + "\n")
        print("made", name, table[name], flush=True)
    if not options.only or LOAD in options.only:
        table[LOAD] = the_load(out, options.samples, options.first, options.every)
        listed.write_text(json.dumps(table, indent=1) + "\n")
        print("made", LOAD, table[LOAD], flush=True)


def the_load(out, samples, first, every):
    """What hangs from the crane, `crane_load_00.png` and on, each with its shadow as far as the crane's own, which stands still, does not
    lie there already. It belongs under the crane's picture: the arm is all that is before it. Answers where the middle of the street is."""
    west, low, canvas = LOAD_AT
    shade_west, shade_low, shade_canvas = LOAD_SHADE_AT
    still = Scene()
    THINGS["crane_across"](still)
    lies, _foot = shadow_picture(still, out / "scratch", LOAD_SHADE_AT)
    for n in range(first, crane.LOOP, every):
        scene = Scene()
        crane.load(scene, n / crane.LOOP)
        small, _fine, at, _north = thing_picture(scene, out / "scratch", samples, LOAD_AT)
        assert not (small[0, :, 3].any() or small[:, 0, 3].any() or small[:, -1, 3].any()), f"picture {n} reaches its window's edge"
        save(small, out / f"{LOAD}_{n:02d}.png")
        shade, foot = shadow_picture(scene, out / "scratch", LOAD_SHADE_AT)
        shade[..., 3] = np.clip(shade[..., 3] - lies[..., 3], 0.0, 1.0)
        save(shade, out / f"{LOAD}_shadow_{n:02d}.png")
    return {"foot": [-west, canvas[1] + low], "shadow": [-shade_west, shade_canvas[1] + shade_low], "pictures": crane.LOOP, "each_ms": 50}


if __name__ == "__main__":
    main()
