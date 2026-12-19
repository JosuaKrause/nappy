"""Renders the pictures and the long shadows of the robber that the game draws.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python-exit-code 1 --python render.py -- --out DIR

He is the robber of `changed_robber.py` (quiet-puffin), the model of `robber.py` with the bag always under his left
arm. This script runs both from their own folders and holds no copy of them.

It writes `robber/<pose>_<way>.png`, every one on the same canvas, and `long-shadows/robber_<pose>_<way>.png`, every
one of those on another. A way is one of the eight he can face on the map. **The pictures of every pose but the run
with the bag are written for five ways and the game mirrors the three western ones**; this script renders those three
as well, lays the eastern ones mirrored over them and stops when a pixel differs. Mirrored, his left leg is his right
one, so a western picture of a gait is the eastern one half a cycle on. With the bag, which is on one side of him, he
is written all eight ways. The shadows are written all eight ways for every pose, since a mirrored one would fall
toward the light.

A pose he walks or runs in has its number from 0 to 7 at its end. A shadow is the model pressed flat onto the ground
along the light, as the policeman's and the crowd's people's are: half his height to the west and half to the south,
white with the share of each pixel it covers as its alpha, for the game to tint. `pictures.json` has both canvases,
the pixel on each that is the ground under him, and what the checks measured.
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
sys.path.insert(0, str(FOLDERS / "quiet-puffin-robber-changes-2026-12-14"))

import changed_robber  # noqa: E402, F401  (reading it in puts the changes onto the robber)
import robber  # noqa: E402

man = robber.base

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
# The western ways, and the eastern one each is the mirrored picture of.
MIRRORED = {"south-west": "south-east", "west": "east", "north-west": "north-east"}
# His poses by the game's names, and the model's. The last five are gaits.
POSES = {
    "stand": "waiting",
    "alert": "alert",
    "lunge": "lunging",
    "creep": "creep",
    "walk": "walk",
    "sprint": "sprint",
    "flee": "fleeing",
}
ONE_SIDED = {"flee"}
# How far a point's shadow falls to the west, and as far to the south, for each pixel of its height: the crowd's.
LENGTH = 0.5
# How far apart two colors may be, of 255, before a mirrored picture is another picture, and the paving the two are laid
# on to compare them: both as in `compose.py` beside `robber.py`.
SAME = 24.0
GROUND = np.array((0x9F, 0x8D, 0x78)) / 255.0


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


def apart(one, other):
    """The largest difference of any color of two pictures, of 255, each laid on the paving."""
    shown = [pixels[..., :3] * pixels[..., 3:] + GROUND * (1.0 - pixels[..., 3:]) for pixels in (one, other)]
    return float(np.abs(shown[0] - shown[1]).max() * 255.0)


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="render.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the folder the two folders of pictures go to")
    options = parser.parse_args(given)
    out = options.out.resolve()
    for folder in ("robber", "long-shadows"):
        (out / folder).mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    men = {}
    scene = man.set_up()

    def shown_from(view, pose):
        far = "-" if view in ("front", "back") else "R" if view.endswith("_west") else "L"
        kind = (far, "L" if pose in ONE_SIDED else "-")
        if kind not in men:
            men[kind] = man.Man(kind)
        for other in men.values():
            other.show(other is men[kind])
        return men[kind]

    every = [
        (way, view, pose, f"_{frame}" if len(rows) > 1 else "", frame, stance)
        for way, view in WAYS.items()
        for pose, his in POSES.items()
        for rows in [robber.stances(his, view)]
        for frame, stance in enumerate(rows)
    ]
    boxes, flat = [], []
    for way, view, pose, number, _frame, stance in every:
        shown = shown_from(view, pose)
        shown.stand(stance, view)
        boxes.append(shown.box())
        flat.append(press(shown))
        if -flat[-1][0] <= flat[-1][2] or flat[-1][3] <= -flat[-1][1]:
            raise SystemExit(f"{pose}_{way}{number}: its shadow does not fall to the south-west")
    # As wide to one side of him as to the other, so that a mirrored picture stands where he does.
    canvases = {"robber": man.whole(boxes), "long-shadows": canvas_round(flat)}
    report = {"pitch": man.PITCH, "length": LENGTH}
    for kind, (canvas, anchor) in canvases.items():
        report[kind] = {"canvas": canvas, "anchor": anchor}
    print(json.dumps(report))
    pictures, written = {}, 0
    for way, view, pose, number, frame, stance in every:
        shown = shown_from(view, pose)
        shown.stand(stance, view)
        man.frame_up(scene, *canvases["robber"])
        pixels, through, _head = man.picture(scene, shown, out)
        if through > 0.0:
            raise SystemExit(f"{pose}_{way}{number}: {through:.2f} px of a leg through the coat")
        pictures[pose, way, frame] = man.reduced(pixels, man.SCALE)
        if pose in ONE_SIDED or way not in MIRRORED:
            man.save(out / "robber" / f"{pose}_{way}{number}.png", pictures[pose, way, frame])
            written += 1
        press(shown)
        man.frame_up(scene, *canvases["long-shadows"])
        shown.show(True, marks=True)
        # One ray a pixel, so that a pixel is in the shadow or out of it.
        covered = (man.rendered(scene, out / "pass.png", 1, 0.01)[..., 3] > 0.5) * 1.0
        shown.show(True)
        high, wide = (v // man.SCALE for v in covered.shape)
        levels = np.rint(covered.reshape(high, man.SCALE, wide, man.SCALE).mean(axis=(1, 3)) * 255.0) / 255.0
        white = np.ones((high, wide, 3)) * (levels > 0)[..., None]
        man.save(out / "long-shadows" / f"robber_{pose}_{way}{number}.png", np.dstack([white, levels]))
    off = {}
    for (pose, way, frame), real in pictures.items():
        if pose in ONE_SIDED or way not in MIRRORED:
            continue
        frames = sum(1 for other in pictures if other[:2] == (pose, way))
        eastern = pictures[pose, MIRRORED[way], (frame + frames // 2) % frames]
        off[pose] = max(off.get(pose, 0.0), apart(real, eastern[:, ::-1]))
    if max(off.values()) > SAME:
        raise SystemExit(f"a western picture is not the eastern one mirrored: {off}")
    report |= {
        "pictures": written,
        "shadows": len(every),
        "a mirrored picture differs from the real one by at most, of 255": {
            pose: round(value, 1) for pose, value in off.items()
        },
    }
    (out / "pictures.json").write_text(json.dumps(report, indent=1) + "\n")
    print(json.dumps(report))


if __name__ == "__main__":
    main()
