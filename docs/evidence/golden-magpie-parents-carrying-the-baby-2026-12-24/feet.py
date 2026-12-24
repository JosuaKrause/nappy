"""Writes where each parent's shoes stand in each picture of the walk and of the run, as the pictures show it, from the
model's own points.

    blender --background --factory-startup --python-exit-code 1 --python feet.py -- --who mother --out FILE

The parent is set up as `carry.py` beside this file sets them up; their legs are the same pushing and carrying. For each of
the eight views, each picture of the walk (32) and of the run (16, of which every second is one of the 8 pushing) and each
foot that stands, `at` is the end of the sole it stands on (heel, ball or toe) in the game's pixels from the ground point,
y down, and `spot` is that less the place the end has along a flat sole: while a foot stands where it was put down, its spot
stays on one place of the ground whichever end it stands on.
"""

import argparse
import json
import runpy
import sys
from pathlib import Path

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
UPRIGHT = EVIDENCE / "amber-tapir-her-torso-upright-2026-12-15"
HEADS = EVIDENCE / "golden-magpie-front-diagonals-2026-12-14"
sys.path[:0] = [str(UPRIGHT), str(HEADS)]
import upright  # noqa: E402  isort: skip  (it puts the folders of the figure on the path)
import figure  # noqa: E402
import mother  # noqa: E402

PICTURES = {"walk": 32, "run": 16}


def stood_on(gait, phase):
    """The end of the sole a standing foot turns about. Flat, that is the ball, which stays down the longest."""
    if gait.told("sole", phase) > 0.0:
        return "heel"
    return "toe" if gait.toes(phase) < 0.0 else "ball"


def main(out, plain_gait):
    ends = {"heel": ("foot", mother.HEEL), "ball": ("foot", mother.BALL), "toe": ("toes", mother.TOE)}
    here = Path(mother.__file__).resolve().parent
    told = {}
    for name, count in PICTURES.items():
        gait = plain_gait(here / f"{name}.json")
        gait.name = name
        views = {}
        for view in mother.VIEWS:
            rows = []
            for frame in range(count):
                stance, _told = mother.pose(gait, frame, count)
                row = {}
                for foot, start in (("R", 0.0), ("L", 4.0)):
                    phase = (8.0 * frame / count + start) % 8.0
                    if not gait.stands(phase):
                        continue
                    end = stood_on(gait, phase)
                    part, along = ends[end]
                    point = mother.np.array(stance[foot][part] @ mother.Vector((along, 0.0, 0.0))) * (1.0, 1.0, mother.UPRIGHT)
                    at = mother.Sight(view).seen(point)
                    flat = mother.on_canvas(mother.turned(view) @ mother.Vector((along * mother.HER_SIZE, 0.0, 0.0)))
                    row[foot] = {"on": end, "at": [round(v, 4) for v in at], "spot": [round(a - f, 4) for a, f in zip(at, flat, strict=True)]}
                rows.append(row)
            views[view] = rows
        told[name] = {"ground": round(gait.cycle * mother.HER_SIZE, 4), "views": views}
    out.write_text(json.dumps(told) + "\n")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(prog="feet.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--who", choices=["mother", "father"], required=True)
    parser.add_argument("--out", type=Path, required=True)
    given = parser.parse_args(sys.argv[sys.argv.index("--") + 1 :])
    out = given.out.resolve()
    plain_gait = mother.Gait
    mother.main = lambda: main(out, plain_gait)
    if given.who == "mother":
        figure.COAT, figure.hood_laid = upright.COAT, upright.hood_laid
        mother.WAIST = upright.LAID["WAIST"]
        sys.argv = ["her.py", "--", "--set", f"AHEAD={upright.LAID['AHEAD']}", "--set", f"HIGH={upright.LAID['HIGH']}"]
        runpy.run_path(str(HEADS / "her.py"), run_name="__main__")
    else:
        sys.argv = ["his.py", "--"]
        runpy.run_path(str(HEADS / "his.py"), run_name="__main__")
