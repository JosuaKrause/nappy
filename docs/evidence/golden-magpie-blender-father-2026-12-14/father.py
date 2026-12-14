"""Models the father in Blender, pushing the mother's stroller, and renders him walking and running.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python father.py -- --out DIR

It runs `mother.py` of the folder beside this one with his measures and his figure in the place of hers: the
stroller, the camera, the light, the lines, the skeleton's rules and every check are the same code, so the
two parents cannot drift apart. `father_figure.py` has his shapes. His steps are hers, read from her tables,
with the few numbers of `STEPS` changed. The options are her script's, and one more, `--head-down DEGREES`,
which turns his head down by another angle than his own. The files' names are hers too: a picture of him is
`mother_<gait>_<view>_<n>` there.
"""

import sys
from pathlib import Path

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent / "golden-magpie-blender-mother-2026-12-13")]
import figure
import mother
from mathutils import Vector

import father_figure

# His skeleton where it is not hers: broader shoulders, the feet further apart, the neck and the head lower,
# since under shorter hair his face begins lower. From the shoulder to the middle of the hand he is 14.15 long.
# `HER_SIZE` is how large he stands in the scene beside these lengths, and `SET_BACK` how far behind the
# middle of his ground.
MEASURES = {
    "HER_SIZE": 0.95,
    "SET_BACK": 1.1,
    "HIP_WIDE": 2.15,
    "FEET_WIDE": 2.0,
    "NAPE": 33.0,
    "SKULL": 35.6,
    "SHOULDER": Vector((-0.1, 4.9, 31.2)),
    "SLEEVE_ROOT": Vector((-0.2, 2.2, 32.4)),
    "UPPER_ARM": 6.8,
    "FORE_ARM": 7.35,
    "GRIP_APART": 4.3,
    "HEAD_DOWN": 26.0,  # the steepest of the angles tried at which the face reads in both gaits
}
CANVAS = {
    "side": ((36, 46), (18, 44)),
    "front_diagonal": ((30, 50), (15, 44)),
    "front": ((16, 50), (8, 44)),
    "back_diagonal": ((30, 50), (15, 44)),
    "back": ((16, 50), (8, 44)),
}
CANVAS |= {f"{view}_west": CANVAS[view] for view in ("side", "front_diagonal", "back_diagonal")}
# What his steps add to hers, in degrees, by gait and column: he stands straighter, and his knee gives a little
# more as his weight comes down on it.
WEIGHT = [0.0, 3.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
STEPS = {"stand": {"lean": [-2.5]}, "walk": {"lean": [-2.5] * 8, "knee": WEIGHT}, "run": {"lean": [-3.0] * 8, "knee": WEIGHT}}


class Gait(mother.Gait):
    """Her cycle with what his adds to it."""

    def __init__(self, path):
        super().__init__(path)
        for column, added in STEPS.get(path.stem, {}).items():
            self.table[column] = [hers + his for hers, his in zip(self.table[column], added, strict=True)]


def replace(module, values):
    """Writes his values over the module's, and stops at a name that her script no longer has."""
    for name, value in values.items():
        if not hasattr(module, name):
            raise SystemExit(f"{module.__name__}.py has no {name} for the father to replace")
        setattr(module, name, value)


if __name__ == "__main__":
    if "--head-down" in sys.argv:  # his alone, to try an angle: her script does not know it
        at = sys.argv.index("--head-down")
        MEASURES["HEAD_DOWN"] = float(sys.argv[at + 1])
        del sys.argv[at : at + 2]
        # Less bowed he can be a pixel higher than the canvas of the angle that was taken.
        CANVAS = {view: ((wide, high + 1), (x, y + 1)) for view, ((wide, high), (x, y)) in CANVAS.items()}
    replace(figure, father_figure.SHAPES | {"MOTHER": father_figure.FATHER, "surfaces": father_figure.surfaces})
    replace(mother, MEASURES | {"HER_CANVAS": CANVAS, "Gait": Gait, "__doc__": __doc__})
    mother.main()
