"""Renders the crowd's pedestrian standing still with a small motion: a breath, the weight on either leg, the head turned.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python-exit-code 1 --python stands.py -- --out DIR

The model, the camera, the light, the lines and the reduction to the game's size are those of `walkers.py` (teal-osprey),
which this script runs from its own folder. The pose everything starts from is that script's standing one, and the picture
of it is written too, as `walker_<view>_<layer>_stand.png`, to be compared with the game's.

The coat is `walker_<view>_body_<pose>.png` and the rest `walker_<view>_trim_<pose><look>.png`, where the pose is `stand`,
`stand_on_left` or `stand_on_right` (the weight on that leg), each with `_out` after it for the breath let out, and the look is
nothing for ahead, `_looks_left` or `_looks_right`. One coat serves the three looks: `coats.json` says how far the figure put
together from it is from the figure rendered whole. From the side the weight on a leg does not show, so it has no picture.

Both soles stay where they are in every pose; the script stops if one moves.
"""

import argparse
import json
import math
import sys
from pathlib import Path

import bpy
import numpy as np
from mathutils import Euler, Matrix, Vector

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(EVIDENCE / "teal-osprey-modelled-pedestrians-2026-12-13"))
import walkers  # noqa: E402

# How far the chest sinks as the breath goes out, in the model's measure: one pixel of the picture. The standing pose has it
# up, and the canvas has no room for a head any higher.
BREATH = 1.0 / math.cos(math.radians(40.0))
# How far the hips go to the side with the weight on one leg, how far they sink, and how they and the shoulders tilt.
SWAY, SINK, ROLL, TILT = 1.3, 0.4, 4.0, -3.0
# How far the head turns to either side, in degrees.
LOOKS = {"": 0.0, "_looks_left": 32.0, "_looks_right": -32.0}
STANCES = {"stand": 0.0, "stand_on_left": 1.0, "stand_on_right": -1.0}
# A head turned from one of these views toward another is seen as from there, and takes the hair and the glasses that view has.
HEAD_OF = {("front_diagonal", "_looks_left"): "side", ("side", "_looks_right"): "front_diagonal"}
# The view in which the hips go away from the viewer and not across the picture.
NO_WEIGHT = ("side",)


def about(point, turned):
    return Matrix.Translation(point) @ turned @ Matrix.Translation(-point)


def hung(start, end):
    """The turn that takes a bone hanging straight down to one from `start` to `end`."""
    return Vector((0.0, 0.0, -1.0)).rotation_difference(end - start).to_matrix().to_4x4()


def posed(walker, still, sway, breath, look):
    """Every bone's move from rest, given `still`, the moves of the standing pose: the feet are where they are there."""
    turn, moves = walker.turn, dict(still)
    hips = still["pelvis"] @ Vector((0.0, 0.0, walker.HIP_REST))
    aside = Matrix.Translation((0.0, SWAY * sway, -SINK * abs(sway)))
    moves["pelvis"] = aside @ about(hips, turn("X", ROLL * sway)) @ still["pelvis"]
    waist_rest = Vector((0.0, 0.0, walker.HIP_REST + 2.0))
    waist, was = moves["pelvis"] @ waist_rest, still["chest"] @ waist_rest
    chest = Matrix.Translation((0.0, 0.0, breath)) @ about(waist, turn("X", TILT * sway)) @ Matrix.Translation(waist - was)
    for name in ("chest", "arm.R", "arm.L", "forearm.R", "forearm.L"):
        moves[name] = chest @ still[name]
    neck = Vector((0.0, 0.0, walker.NECK))
    moves["head"] = Matrix.Translation(moves["chest"] @ neck) @ turn("Z", look) @ Matrix.Translation(-neck)
    for side, across in (("R", -1.0), ("L", 1.0)):
        rest = Vector((0.0, across * walker.HIP_WIDE, walker.HIP_REST))
        ankle = still[f"foot.{side}"] @ Vector((0.0, across * walker.HIP_WIDE, walker.ANKLE))
        hip = moves["pelvis"] @ rest
        way = ankle - hip
        length = way.length
        if length >= walker.THIGH + walker.SHIN:
            raise SystemExit(f"the leg {side} is {length:.2f} long and does not reach")
        along = (walker.THIGH**2 - walker.SHIN**2 + length**2) / (2.0 * length)
        ahead = Vector((1.0, 0.0, 0.0))
        ahead = (ahead - way * (ahead.dot(way) / length**2)).normalized()
        knee = hip + way * (along / length) + ahead * math.sqrt(walker.THIGH**2 - along**2)
        moves[f"thigh.{side}"] = Matrix.Translation(hip) @ hung(hip, knee) @ Matrix.Translation(-rest)
        below = rest - Vector((0.0, 0.0, walker.THIGH))
        moves[f"shin.{side}"] = Matrix.Translation(knee) @ hung(knee, ankle) @ Matrix.Translation(-below)
    return moves


def over(body, trim):
    """The trim drawn over the coat, as the game draws the two."""
    a, b = trim[..., 3:], body[..., 3:]
    alpha = a + b * (1.0 - a)
    color = trim[..., :3] * a + body[..., :3] * b * (1.0 - a)
    return np.dstack([color, alpha])


def main():
    parser = argparse.ArgumentParser(prog="stands.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    options = parser.parse_args(sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else [])
    out = options.out.resolve()
    out.mkdir(parents=True, exist_ok=True)
    walker = walkers.trial_model()
    walker.TABLE.update(walkers.STANDING)
    apart = walkers.FEET_APART
    walker.standing_foot = lambda phase: (apart if phase < 4.0 else -apart, walker.ANKLE, 0.0, 0.0)
    still, legs, height = walker.pose(0, 1)
    poses = {("stand", "", ""): still}
    for stance, sway in STANCES.items():
        for breath, rise in (("", 0.0), ("_out", -BREATH)):
            for look, turned in LOOKS.items():
                poses.setdefault((stance, breath, look), posed(walker, still, sway, rise, turned))
    order = list(poses)
    walker.pose = lambda frame, _frames: (poses[order[frame]], legs, height)
    studio = walkers.Studio(walker)
    walker.key_walk(studio.rig, len(order))
    studio.fits(len(order))

    stood = None
    for number, name in enumerate(order):
        studio.scene.frame_set(number)
        bpy.context.view_layer.update()
        soles = [at for foot in walker.sole_points(studio.rig).values() for at in foot.values()]
        stood = stood or soles
        moved = max((one - other).length for one, other in zip(soles, stood, strict=True))
        if moved > 1e-3:
            raise SystemExit(f"{name}: a sole moves {moved:.4f}")

    show_head, report = studio.show_head, {}
    for view in walker.VIEWS:
        for number, (stance, breath, look) in enumerate(order):
            if view in NO_WEIGHT and STANCES[stance]:
                continue
            studio.show_head = lambda seen, look=look: show_head(HEAD_OF.get((seen, look), seen))
            made = studio.seen(view, walker.heading(view), number, out)
            if not look:
                coat = made["body"]
                walker.save(out / f"walker_{view}_body_{stance}{breath}.png", coat)
            else:
                off = np.abs(over(coat, made["trim"]) - over(made["body"], made["trim"])).max(axis=2) * 255.0
                report[f"{view} {stance}{breath}{look}"] = [round(float(off.max())), int((off > 8.0).sum())]
            walker.save(out / f"walker_{view}_trim_{stance}{breath}{look}.png", made["trim"])
    (out / "coats.json").write_text(json.dumps(report, indent=1) + "\n")
    print(json.dumps(report))


main()
