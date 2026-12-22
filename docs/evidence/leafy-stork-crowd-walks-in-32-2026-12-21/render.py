"""Renders the crowd's pedestrian walking in 32 pictures to a cycle of two steps, and the shadow of each, and says where its feet are.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python-exit-code 1 --python render.py -- --out DIR [--only WHAT]

The model, its two walks, the camera and the reduction to the game's size are those of `walkers.py` (teal-osprey), and the
shadows those of `shadows.py` (coral-hedgehog). Both are run from their own folders and asked for 32 pictures where they made 8,
so every fourth picture is one of theirs. It writes `pictures/walker_<view>_<layer>_<walk>_<0 to 31>.png`,
`shadows/walker_<way>_<walk>_<0 to 31>.png`, `shadows/shadows.json` and `feet.json`. The standing picture is written too.

`feet.json` has, for each walk, view and picture, the foot or feet that stand, on which end of the sole (`heel` or `ball`),
where that end is in the picture (`at`, in the game's pixels from the point the body stands over, y down) and `spot`: the
same, less the place that end has along a flat sole, so that a foot standing still has one spot on the ground however it
rolls over it. `--only` makes one of `pictures`, `shadows` and `feet`.
"""

import argparse
import json
import sys
from pathlib import Path

import bpy
from mathutils import Euler, Vector

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
WALKERS = EVIDENCE / "teal-osprey-modelled-pedestrians-2026-12-13"
SHADOWS = EVIDENCE / "coral-hedgehog-long-shadows-2026-12-14" / "shadows.py"
sys.path.insert(0, str(WALKERS))
import walkers  # noqa: E402

PICTURES = 32


def without_its_last_line(path, name):
    """`shadows.py` as a module: it calls its `main()` on its last line."""
    import ast
    import types

    tree = ast.parse(path.read_text(encoding="utf-8"), path.name)
    tree.body = tree.body[:-1]
    made = types.ModuleType(name)
    made.__file__ = str(path)
    exec(compile(tree, path.name, "exec"), made.__dict__)
    return made


def make_pictures(out):
    sys.argv = ["walkers.py", "--", "--out", str(out)]
    walkers.main()


def make_shadows(out):
    out.mkdir(parents=True, exist_ok=True)
    shadows = without_its_last_line(SHADOWS, "shadows")
    press = shadows.without_its_last_line(shadows.WALKER / "shadow.py", "shadow")
    shapes = shadows.walker_shadows(press, walkers, shadows.LENGTH)
    shadows.falls_south_west(press, shapes)
    report = {"length": shadows.LENGTH, "walker": shadows.render_all(press, shapes, out)}
    (out / "shadows.json").write_text(json.dumps(report, indent=1) + "\n")
    print(json.dumps(report))


def find_feet(out):
    walker = walkers.trial_model()
    told = {"pictures": PICTURES, "walks": {}}
    for walk in walkers.WALKS:
        walker.TABLE.clear()
        walker.TABLE.update(json.loads((walkers.TRIAL / f"walk_{walk}.json").read_text()))
        studio = walkers.Studio(walker)
        walker.key_walk(studio.rig, PICTURES)
        told["walks"][walk] = {}
        for view in walker.VIEWS:
            studio.rig.rotation_euler = Euler((0.0, 0.0, walker.heading(view)))
            ahead = walker.ground_seen(view).normalized()
            rows = []
            for frame in range(PICTURES):
                studio.scene.frame_set(frame)
                bpy.context.view_layer.update()
                soles = walker.sole_points(studio.rig)
                row = {}
                for name, start in (("R", 0.0), ("L", 4.0)):
                    phase = (8.0 * frame / PICTURES + start) % 8.0
                    if not walker.stands(phase):
                        continue
                    end, along = ("heel", walker.HEEL) if walker.told("sole", phase) > 0.0 else ("ball", walker.BALL)
                    at = walker.on_canvas(soles[name][end])
                    flat = walker.on_canvas(Vector((*(ahead * along), 0.0)))
                    row[name] = {"on": end, "at": [round(v, 4) for v in at], "spot": [round(a - f, 4) for a, f in zip(at, flat, strict=True)]}
                rows.append(row)
            told["walks"][walk][view] = {"cycle": round(walker.cycle_of(view), 4), "pictures": rows}
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps(told) + "\n")


def main():
    parser = argparse.ArgumentParser(prog="render.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder everything goes to")
    parser.add_argument("--only", choices=["pictures", "shadows", "feet"], help="one of the three alone")
    options = parser.parse_args(sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else [])
    out = options.out.resolve()
    walkers.FRAMES = PICTURES
    if options.only in (None, "feet"):
        find_feet(out / "feet.json")
    if options.only in (None, "pictures"):
        make_pictures(out / "pictures")
    if options.only in (None, "shadows"):
        make_shadows(out / "shadows")


main()
