"""Renders the washed-out street with its burst main.

Run by Blender, with no window and nothing installed beside it, from the root of the repository:

    blender --background --factory-startup --threads 4 --python-exit-code 1 --python render.py -- --out DIR [--only NAME ...] [--at K ...]

`DIR/NAME.png` is everything that stands still, `DIR/NAME_row0.png` and `DIR/NAME_row1.png` its two
rows of barricades alone, and `DIR/NAME_KK.png` the water alone at picture KK of the loop, both at the game's size. The water
has a canvas of its own, as large as the hole (`DIR/NAME_hole.png` is the hole with no water in it, which the water is cut out by), and
`DIR/things.json` says where on either canvas the middle of the street lies.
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
import spill  # noqa: E402
import washout  # noqa: E402
from pieces import S, Rendered, Scene, save, thing_picture  # noqa: E402


def canvas_of(scene):
    west, east, low, high = bench.bounds(scene)
    return int(west) - 3, int(low) - 3, (int(east) + 6 - int(west), int(high) + 6 - int(low))


def with_water(still, hole, when):
    """The still scene with the water in it. What the water adds are things of its own, so the still one is not touched."""
    scene = Scene()
    scene.parts, scene.lines, scene.now = dict(still.parts), dict(still.lines), still.now
    spill.water(scene, hole, when)
    return scene


def cut(wet, dry):
    """Of a picture with the water in it what is not the same without it."""
    other = np.abs(wet[..., :3] - dry[..., :3]).max(axis=2) > 0.045
    other |= np.abs(wet[..., 3] - dry[..., 3]) > 0.3
    beside = sum(np.roll(other, shift, axis=(0, 1)).astype(int) for shift in ((0, 1), (0, -1), (1, 0), (-1, 0)))
    out = wet.copy()
    out[~((other & (beside > 0)) | (beside > 2))] = 0.0
    return out


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(prog="render.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder everything goes to")
    parser.add_argument("--only", nargs="*", help="these pictures alone")
    parser.add_argument("--at", nargs="*", type=int, help="of the loop these pictures alone; none of them renders the still alone")
    parser.add_argument("--rows", nargs="*", type=int, default=[0, 1], help="the rows of barricades: 0, 1 or both")
    parser.add_argument("--moving", action="store_true", help="leave the still out")
    parser.add_argument("--samples", type=int, default=16, help="rays of light to a fine pixel")
    parser.add_argument("--card", action="store_true", help="render on the graphics card, through CUDA")
    options = parser.parse_args(argv)
    unknown = set(options.only or ()) - set(washout.THINGS)
    if unknown:
        parser.error(f"no such thing: {', '.join(sorted(unknown))}")
    Rendered.CARD = options.card
    out = options.out.resolve()
    (out / "scratch").mkdir(parents=True, exist_ok=True)
    listed = out / "things.json"
    table = json.loads(listed.read_text()) if listed.exists() else {}
    for name, hole in washout.THINGS.items():
        if options.only and name not in options.only:
            continue
        if not options.moving:
            scene = Scene()
            washout.still(scene, hole, options.rows)
            canvas = canvas_of(scene)
            small, _fine, at, _north = thing_picture(scene, out / "scratch", options.samples, canvas)
            save(small, out / f"{name}.png")
            table[name] = {"foot": [int(v) for v in at], "size": list(canvas[2])}
            for side in options.rows:  # either row of the barrier alone, since she passes behind the one and before the other
                row = Scene()
                washout.around(row, hole)
                washout.barred(row, hole, (side,))
                canvas = canvas_of(row)
                small, _fine, at, _north = thing_picture(row, out / "scratch", options.samples, canvas)
                save(small, out / f"{name}_row{side}.png")
                table[f"{name}_row{side}"] = {"foot": [int(v) for v in at], "size": list(canvas[2])}
        chosen = range(spill.PICTURES) if options.at is None else options.at
        if chosen:
            still = Scene()
            washout.still(still, hole, ())
            canvas = canvas_of(still)
            dry, _fine, at, _north = thing_picture(still, out / "scratch", options.samples, canvas)
            save(dry, out / f"{name}_hole.png")
            table[f"{name}_hole"] = {"foot": [int(v) for v in at], "size": list(canvas[2])}
            listed.write_text(json.dumps(table, indent=1) + "\n")
            for k in chosen:
                wet = thing_picture(with_water(still, hole, k / spill.PICTURES), out / "scratch", options.samples, canvas)[0]
                save(cut(wet, dry), out / f"{name}_{k:02d}.png")
                print("made", name, k, flush=True)
        listed.write_text(json.dumps(table, indent=1) + "\n")


if __name__ == "__main__":
    main()
