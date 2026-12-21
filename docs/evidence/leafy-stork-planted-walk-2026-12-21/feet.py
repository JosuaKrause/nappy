"""Writes where the mother's shoes stand in each picture of her walk, as the pictures show it, from the model's own points.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python-exit-code 1 --python feet.py -- --out FILE [--frames 32] [--walk M]

It sets her up as `upright.py` (amber-tapir) does for a render, and in the place of rendering reads each shoe's sole. For
each view, picture and foot it says whether the foot stands and on which end of the sole (`heel`, `ball` or `toe`), where
that end is in the picture, in the game's pixels from the point she stands over with y down, and `spot`: the same, less
the place that end has along a flat sole. While a foot stands where it was put down, its spot stays on one place of the
ground whichever end it stands on. `--walk` takes her as `north.py` sets her up for that one.
"""

import argparse
import json
import runpy
import sys
from pathlib import Path

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
MODEL = EVIDENCE / "amber-tapir-her-torso-upright-2026-12-15" / "upright.py"
sys.path[:0] = [str(Path(__file__).resolve().parent), str(MODEL.parent), str(EVIDENCE / "golden-magpie-blender-mother-2026-12-13")]


def stood_on(gait, phase):
    """The end of the sole a standing foot turns about. Flat, that is the ball, which stays down the longest."""
    if gait.told("sole", phase) > 0.0:
        return "heel"
    return "toe" if gait.toes(phase) < 0.0 else "ball"


def main(mother, out, frames):
    ends = {"heel": ("foot", mother.HEEL), "ball": ("foot", mother.BALL), "toe": ("toes", mother.TOE)}
    gait = mother.Gait(Path(mother.__file__).resolve().parent / "walk.json")
    told = {"frames": frames, "views": {}}
    for view in mother.VIEWS:
        rows = []
        for frame in range(frames):
            stance, _told = mother.pose(gait, frame, frames)
            row = {}
            for name, start in (("R", 0.0), ("L", 4.0)):
                phase = (8.0 * frame / frames + start) % 8.0
                end = stood_on(gait, phase) if gait.stands(phase) else None
                if end is None:
                    continue
                part, along = ends[end]
                point = mother.np.array(stance[name][part] @ mother.Vector((along, 0.0, 0.0))) * (1.0, 1.0, mother.UPRIGHT)
                at = mother.Sight(view).seen(point)
                flat = mother.on_canvas(mother.turned(view) @ mother.Vector((along * mother.HER_SIZE, 0.0, 0.0)))
                row[name] = {"on": end, "at": [round(v, 4) for v in at], "spot": [round(a - f, 4) for a, f in zip(at, flat, strict=True)]}
            rows.append(row)
        cycle = mother.on_canvas(mother.turned(view) @ mother.Vector((gait.cycle * mother.HER_SIZE, 0.0, 0.0)))
        told["views"][view] = {"cycle": [round(v, 4) for v in cycle], "pictures": rows}
    out.write_text(json.dumps(told, indent=1) + "\n")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(prog="feet.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the JSON file to write")
    parser.add_argument("--frames", type=int, default=32, help="how many pictures the cycle is drawn in (32)")
    parser.add_argument("--walk", choices=["M", "N"], help="one of the two tries of north.py (her as the game has her)")
    options, rest = parser.parse_known_args(sys.argv[sys.argv.index("--") + 1 :])
    if options.walk:
        import north

        mother = north.modelled(options.walk)
    else:
        import mother
    mother.main = lambda: main(mother, options.out.resolve(), options.frames)
    sys.argv = [str(MODEL), "--", *rest]
    runpy.run_path(str(MODEL), run_name="__main__")
