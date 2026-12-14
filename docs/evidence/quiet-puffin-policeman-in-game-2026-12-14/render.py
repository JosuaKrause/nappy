"""Renders the pictures and the long shadows of the policeman on foot that the game draws.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python-exit-code 1 --python render.py -- --out DIR

He is the model of `policeman.py` (quiet-puffin), and the hand he holds somebody with is laid on them as the
guard's is (`taking_hold()` of `guard.py`, quiet-puffin). This script runs both from their own folders and holds
no copy of them.

It writes `policeman/<pose>_<way>.png`, every one on the same canvas, and `long-shadows/policeman_<pose>_<way>.png`,
every one of those on another. A way is one of the eight he can face on the map, and none of them is a mirrored
picture of another. A pose he walks or runs in has its number from 0 to 7 at its end. A shadow is the model
pressed flat onto the ground along the light, as the crowd's people's are (`shadows.py`, coral-hedgehog): half his
height to the west and half to the south, white with the share of each pixel it covers as its alpha, for the game to
tint. `pictures.json` has both canvases and the pixel on each that is the ground under him.
"""

import argparse
import json
import math
import sys
from pathlib import Path

import bpy
import numpy as np

sys.dont_write_bytecode = True
FOLDERS = Path(__file__).resolve().parent.parent
MODEL = FOLDERS / "quiet-puffin-blender-policeman-2026-12-14"
sys.path[:0] = [str(MODEL), str(FOLDERS / "quiet-puffin-blender-guard-2026-12-14")]

import policeman as man  # noqa: E402

# The guard's script puts his own uniform and light on the policeman's shapes as it is read in; the policeman
# keeps his.
HIS_OWN = {name: getattr(man, name) for name in ("SLEEVE", "TROUSERS", "BLACK", "LIGHT")}
import guard  # noqa: E402

for his, value in HIS_OWN.items():
    setattr(man, his, value)

# How the game names the ways, and the view of the model each is.
WAYS = {
    "east": "side",
    "south-east": "front_diagonal",
    "south": "front",
    "south-west": "front_diagonal_west",
    "west": "side_west",
    "north-west": "back_diagonal_west",
    "north": "back",
    "north-east": "back_diagonal",
}
# The poses that stand still, by the game's names.
STILL = {"stand": "waiting", "alert": "alert", "lunge": "lunging"}
STRIDES = ("walk", "sprint", "hold")
# How far a point's shadow falls to the west, and as far to the south, for each pixel of its height: the crowd's.
LENGTH = 0.5
# Holding somebody, the baton hangs from the hand that does not hold them.
BATON_HOLDING = (0.5, 0.25, -1.0)


def stances():
    """Every stance of him, by the way he faces and the name of its picture."""
    made = {way: {} for way in WAYS}
    gaits = {name: man.Gait(MODEL / f"{name}.json", man.CYCLES[name]) for name in ("walk", "sprint")}
    for way, view in WAYS.items():
        for name, pose in STILL.items():
            made[way][f"{name}_{way}"] = man.stand(man.posed(pose, view))
        for stride in STRIDES:
            gait = gaits["sprint" if stride == "sprint" else "walk"]
            lean = {"mean lean": float(np.mean(gait.table["lean"]))}
            for frame in range(man.FRAMES):
                pose = gait.pose(frame, man.FRAMES) | lean
                if stride == "sprint":
                    pose |= {"baton": man.BATON_RUNNING, "feet": 1.3}
                if stride == "hold":
                    turned = guard.LEADING_TURN + 0.4 * pose["shoulder_turn"]
                    pose = guard.in_hand("leading", pose | {"shoulder_turn": turned, "baton": BATON_HOLDING}, view)
                stance = man.stand(pose)
                made[way][f"{stride}_{way}_{frame}"] = guard.taking_hold(stance, view) if stride == "hold" else stance
        made[way] = {name: man.steadied(stance, view) for name, stance in made[way].items()}
    return made


def canvas_round(boxes):
    """The smallest canvas of whole pixels that holds every box, and where the ground under him is on it."""
    left, top = (math.floor(min(box[n] for box in boxes) + 0.02) for n in (0, 1))
    right, bottom = (math.ceil(max(box[n] for box in boxes) - 0.02) for n in (2, 3))
    return (right - left, bottom - top), (-left, -top)


def press(shown):
    """Lays the figure as it stands flat where the light drops it, and hands back the box it covers."""
    reach = []
    for part in shown.parts:
        grid = shown.grids[part.name].copy()
        fall = LENGTH * np.maximum(grid[..., 2], 0.0)
        grid[..., 0] -= fall
        # The camera sees a step away from it at `DOWN` of its length.
        grid[..., 1] -= fall / man.DOWN
        grid[..., 2] = 0.0
        mesh = shown.meshes[part.name][0].data
        mesh.vertices.foreach_set("co", grid.astype(np.float32).ravel())
        mesh.update()
        reach.append(grid.reshape(-1, 3))
    points = np.concatenate(reach)
    xs, ys = points[:, 0], -points[:, 1] * man.DOWN
    return [float(v) for v in (xs.min(), ys.min(), xs.max(), ys.max())]


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="render.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the folder the two folders of pictures go to")
    options = parser.parse_args(given)
    out = options.out.resolve()
    for folder in ("policeman", "long-shadows"):
        (out / folder).mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    men = {far: man.Man(far) for far in "LR-"}
    scene = man.set_up()
    every = stances()

    def shown_from(view):
        shown = men["-" if view in ("front", "back") else "R" if view.endswith("_west") else "L"]
        for other in men.values():
            other.show(other is shown)
        return shown

    boxes, flat = [], []
    for way, view in WAYS.items():
        shown = shown_from(view)
        for name, stance in every[way].items():
            shown.stand(stance, view)
            boxes.append(shown.box())
            flat.append(press(shown))
            if -flat[-1][0] <= flat[-1][2] or flat[-1][3] <= -flat[-1][1]:
                raise SystemExit(f"{name}: its shadow does not fall to the south-west")
    report = {"pitch": man.PITCH, "length": LENGTH, "pictures": len(boxes)}
    for kind, its_boxes in (("policeman", boxes), ("long-shadows", flat)):
        canvas, anchor = canvas_round(its_boxes)
        report[kind] = {"canvas": canvas, "anchor": anchor}
    print(json.dumps(report))
    worst = 0.0
    for way, view in WAYS.items():
        shown = shown_from(view)
        for name, stance in every[way].items():
            shown.stand(stance, view)
            man.frame_up(scene, **{key: report["policeman"][key] for key in ("canvas", "anchor")})
            pixels, out_of_it, _head = man.picture(scene, shown, out)
            if out_of_it > 1.0:
                raise SystemExit(f"{name}: {out_of_it:.2f} px of a leg through the jacket")
            worst = max(worst, out_of_it)
            man.save(out / "policeman" / f"{name}.png", man.reduced(pixels, man.SCALE))
            press(shown)
            man.frame_up(scene, **{key: report["long-shadows"][key] for key in ("canvas", "anchor")})
            shown.show(True, marks=True)
            # One ray a pixel, so that a pixel is in the shadow or out of it.
            covered = (man.rendered(scene, out / "pass.png", 1, 0.01)[..., 3] > 0.5) * 1.0
            shown.show(True)
            high, wide = (v // man.SCALE for v in covered.shape)
            levels = np.rint(covered.reshape(high, man.SCALE, wide, man.SCALE).mean(axis=(1, 3)) * 255.0) / 255.0
            white = np.ones((high, wide, 3)) * (levels > 0)[..., None]
            man.save(out / "long-shadows" / f"policeman_{name}.png", np.dstack([white, levels]))
        print(f"{way}: done")
    report["of a leg through the jacket, at most"] = round(worst, 2)
    (out / "pictures.json").write_text(json.dumps(report, indent=1) + "\n")
    print(json.dumps(report))


if __name__ == "__main__":
    main()
