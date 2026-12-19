"""Measures how far a modelled parent's upper body leans as seen from the side: the joints, and apart from them the clothes' outline.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python-exit-code 1 --python measure.py -- --of SCRIPT --out FILE [SCRIPT's own --set options]

`--of` is the script that models the parent: `her.py` or `his.py` of the folder of the heads, or `upright.py` beside
this. That script sets up its figure as it does for a render, and in the place of rendering this lays every surface for
each picture going east and reads the numbers off it. A lean is in degrees from straight up, and more than nothing is forward,
the way the parent walks:

- `joints`: from the middle between the hips to the middle between the shoulders, which is the spine of the pose.
- `head`: from the middle between the shoulders to the middle of the head, in pixels ahead.
- `back`, `front`, `middle`: the outline of what is worn on the body without the arms, from the hem to the shoulder
  blades and the chest: its edge behind, its edge ahead, and halfway between the two.
- `lower back`, `upper back`: the edge behind from the hem to the waist, and from the waist to the shoulder blades. A straight
  back has the same lean in both; the further the upper one is behind the lower, the more the outline is bent back.
- `back, no hood`, `upper back, no hood`: the same edge behind with her hood left out; the father has no hood, and his collar counts as part of him.
- `elbow`: how far the arms are bent, in degrees, the mean of the two.
- `hem ahead of chest`: how many pixels the edge ahead reaches further at the hem than at the chest.

`places` are the points those lines go through, in pixels ahead of the ground point and over it, for `show.py`.
"""

import argparse
import json
import math
import runpy
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
HEADS = EVIDENCE / "golden-magpie-front-diagonals-2026-12-14"
sys.path[:0] = [str(Path(__file__).resolve().parent), str(HEADS), str(EVIDENCE / "golden-magpie-blender-mother-2026-12-13")]
import figure  # noqa: E402
import mother  # noqa: E402

WORN = ("coat", "overshirt", "shirt", "hood", "collar")


def seen(points):
    """Points in the picture from the side: how far ahead, and how high over the ground."""
    scene = mother.into_scene(points)
    return np.stack([scene[..., 0], scene[..., 1] * mother.DOWN + scene[..., 2] * mother.UPRIGHT], axis=-1)


def edges(grids, names):
    """The edge behind and the edge ahead of the named surfaces in each row of one pixel, by the row's middle."""
    points = np.concatenate([seen(grids[name]).reshape(-1, 2) for name in names if name in grids])
    rows = np.floor(points[:, 1]).astype(int)
    return {int(row) + 0.5: (points[rows == row, 0].min(), points[rows == row, 0].max()) for row in np.unique(rows)}


def lean(low, high):
    """The lean of the line through two places, in degrees."""
    return math.degrees(math.atan2(high[0] - low[0], high[1] - low[1]))


def measured(parent, stance):
    parent.stand(stance, "side")
    stance = mother.steadied(stance, "side")
    hips, shoulders = (seen((stance["L"][joint] + stance["R"][joint]) / 2.0) for joint in ("hip", "shoulder"))
    head = seen(np.array(stance["head"] @ mother.Vector(figure.HEAD)))
    worn, bare = edges(parent.grids, WORN), edges(parent.grids, [name for name in WORN if name != "hood"])
    hem = min(worn) + 2.0  # over the hem's round edge
    high = math.floor(shoulders[1]) + 0.5
    chest, blades = high - 2.0, high  # the blades are where the hood lies, the chest as high as her upper arm's middle
    waist = math.floor((hem + blades) / 2.0) + 0.5
    back, front = lean((worn[hem][0], hem), (worn[blades][0], blades)), lean((worn[hem][1], hem), (worn[chest][1], chest))
    centers = [(sum(worn[row]) / 2.0, row) for row in (hem, blades)]
    behind = [(worn[row][0], row) for row in (hem, waist, blades)]
    places = {"joints": [list(map(float, at)) for at in (hips, shoulders, head)], "behind": [list(map(float, at)) for at in behind]}
    return {
        "joints": lean(hips, shoulders),
        "head": head[0] - shoulders[0],
        "back": back,
        "lower back": lean((worn[hem][0], hem), (worn[waist][0], waist)),
        "upper back": lean((worn[waist][0], waist), (worn[blades][0], blades)),
        "back, no hood": lean((bare[hem][0], hem), (bare[blades][0], blades)),
        "upper back, no hood": lean((bare[waist][0], waist), (bare[blades][0], blades)),
        "front": front,
        "middle": lean(*centers),
        "hem ahead of chest": worn[hem][1] - worn[chest][1],
    }, places


def main(out):
    parent, here = mother.Parent(figure.MOTHER, "L"), Path(mother.__file__).resolve().parent
    found = {}
    for name in ("stand", "walk", "run"):
        gait = mother.Gait(here / f"{name}.json")
        rows, places = [], []
        for frame in range(8 if gait.cycle else 1):
            stance, told = mother.pose(gait, frame, 8)
            row, at = measured(parent, stance)
            rows.append(row | {"elbow": (told["L"]["elbow"] + told["R"]["elbow"]) / 2.0})
            places.append(at)
        found[name] = {"pictures": [{k: round(float(v), 1) for k, v in row.items()} for row in rows]}
        found[name] = {"mean": {k: round(float(np.mean([row[k] for row in rows])), 1) for k in rows[0]}} | found[name] | {"places": places}
        print(name, found[name]["mean"])
    out.write_text(json.dumps(found, indent=1) + "\n")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(prog="measure.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--of", type=Path, required=True, help="the script that models the parent")
    parser.add_argument("--out", type=Path, required=True, help="the JSON file to write")
    options, rest = parser.parse_known_args(sys.argv[sys.argv.index("--") + 1 :])
    mother.main = lambda: main(options.out)
    sys.path.insert(0, str(options.of.resolve().parent))
    sys.argv = [str(options.of), "--", *rest]
    runpy.run_path(str(options.of), run_name="__main__")
