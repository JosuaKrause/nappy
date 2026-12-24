"""Her model with the baby in her arms in place of the stroller, for the pictures of these rooms alone.

In the escape she carries the baby, and no model of that is in the game yet: how she carries is the entry golden-magpie's to
show and the player's to say yes to. This is her body as the game has it (`upright.py`), with her walk, her size and her
colors, both arms round a bundle at her chest, so that the rooms are seen with her in them at her true size.

    blender --background --factory-startup --threads 4 --python-exit-code 1 --python carrying.py -- --out DIR --frames 16 --gait stand --gait walk

It takes `upright.py`'s options and writes what that writes; the stroller's pictures among it are not used.
"""

import runpy
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
UPRIGHT = Path(__file__).resolve().parent.parent / "amber-tapir-her-torso-upright-2026-12-15" / "upright.py"
sys.path.insert(0, str(UPRIGHT.parent))
import upright  # noqa: E402  isort: skip  (it puts the folders of the figure on the path)
import figure  # noqa: E402
import mother  # noqa: E402
from figure import Cloth, Surface, moved, toned, tube  # noqa: E402
from mathutils import Vector  # noqa: E402

BLANKET, CAP, SKIN = mother.BLANKET, "b9c6cb", "eab88f"
# Where her hands are, from her own middle as `figure.py` has it: one under the baby, the other on its back.
HANDS = {"R": (5.6, 1.2, 24.6), "L": (6.6, -0.6, 29.0)}
GRIPS = {"R": (0.2, 0.95, 0.1), "L": (0.1, -0.9, 0.35)}
plain_pose, plain_surfaces = mother.pose, figure.surfaces


def pose(gait, frame, frames):
    stance, told = plain_pose(gait, frame, frames)
    for name, side in (("R", -1.0), ("L", 1.0)):
        shoulder, hand = Vector(stance[name]["shoulder"]), stance["chest"] @ Vector(HANDS[name])
        elbow, _bend = mother.bend_to(shoulder, hand, mother.UPPER_ARM, mother.FORE_ARM, Vector((-0.4, side * 0.9, -1.0)))
        stance[name] |= {"elbow": np.array(elbow), "hand": np.array(hand), "grip": figure.unit(np.array(GRIPS[name]))}
    return stance, told


def egg(start, end, ahead, aside, rows=28):
    """An egg along the line from `start` to `end` on her chest, half as thick as `ahead` and `aside`."""
    t = np.linspace(0.0, np.pi, rows)
    along = (1.0 - np.cos(t)) / 2.0
    middles = np.array(start) + np.outer(along, np.array(end) - np.array(start))
    round_ = np.sin(t) ** 0.75 + 0.01
    rest = tube(middles, ahead * round_, aside * round_)
    return lambda stance: moved(rest, stance["chest"])


def surfaces(dress, far="L"):
    fold = Cloth(BLANKET, 14.0, 12.0)
    for a, b in (((40, 0.2), (80, 0.75)), ((330, 0.25), (300, 0.8)), ((10, 0.55), (350, 0.85))):
        fold.stroke(toned(BLANKET, 0.78), 0.6, a, b)
    line = toned(BLANKET, 0.45)
    # It lies upright against her, its seat on her right arm, its head at her left shoulder.
    return [
        *plain_surfaces(dress, far),
        Surface("bundle", "bundle", line, 0.85, fold, egg((4.7, -0.6, 22.6), (5.0, 0.8, 32.4), 2.7, 3.3)),
        Surface("baby", "baby", toned(SKIN, 0.5), 0.88, Cloth(SKIN, 6.0, 5.0), egg((4.6, 1.4, 31.0), (4.4, 1.8, 35.6), 2.0, 2.1)),
        Surface("cap", "baby", toned(CAP, 0.5), 0.85, Cloth(CAP, 6.0, 4.0), egg((4.9, 1.5, 32.6), (4.6, 1.9, 36.4), 2.3, 2.3)),
    ]


def main():
    sys.argv = upright.laid_settings(sys.argv)
    figure.COAT, figure.hood_laid = upright.COAT, upright.hood_laid
    mother.Gait, mother.WAIST = upright.Gait, upright.LAID["WAIST"]
    mother.pose, figure.surfaces = pose, surfaces
    mother.check = lambda *_: {}  # it asks whether her hands are on the stroller's bar
    mother.held = lambda *_: None
    sys.argv += ["--set", f"AHEAD={upright.LAID['AHEAD']}", "--set", f"HIGH={upright.LAID['HIGH']}"]
    runpy.run_path(str(upright.HEADS / "her.py"), run_name="__main__")


if __name__ == "__main__":
    main()
