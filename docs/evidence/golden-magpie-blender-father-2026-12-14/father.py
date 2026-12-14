"""Models the father in Blender, pushing the mother's stroller, and renders him walking and running.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python father.py -- --out DIR

It runs `mother.py` of the folder beside this one with his measures and his figure in the place of hers: the
stroller, the camera, the light, the lines, the skeleton's rules and every check are the same code, so the
two parents cannot drift apart. `father_figure.py` has his shapes. His steps are hers, read from her tables,
with the few numbers of `STEPS` changed. The options are her script's, and so are the files' names: a
picture of him is `mother_<gait>_<view>_<n>` there.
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
# since under shorter hair his face begins lower. From the shoulder to the middle of the hand he is 14.3 long.
# `HER_SIZE` is how large he stands in the scene beside these lengths, and `SET_BACK` how far behind the
# middle of his ground.
MEASURES = {
    "HER_SIZE": 0.95,
    "SET_BACK": 0.8,
    "HIP_WIDE": 2.15,
    "FEET_WIDE": 2.0,
    "NAPE": 33.0,
    "SKULL": 35.6,
    "SHOULDER": Vector((-0.4, 4.9, 31.2)),
    "SLEEVE_ROOT": Vector((-0.4, 2.2, 32.4)),
    "UPPER_ARM": 6.9,
    "FORE_ARM": 7.4,
    "GRIP_APART": 4.3,
}
WIDER = {"front": ((20, 54), (10, 48)), "back": ((20, 54), (10, 48))}
# What of her steps is changed for him, by gait and column.
STEPS = {"walk": {}, "run": {}}


class Gait(mother.Gait):
    """Her cycle with his changes."""

    def __init__(self, path):
        super().__init__(path)
        self.table |= STEPS.get(path.stem, {})


def replace(module, values):
    """Writes his values over the module's, and stops at a name that her script no longer has."""
    for name, value in values.items():
        if not hasattr(module, name):
            raise SystemExit(f"{module.__name__}.py has no {name} for the father to replace")
        setattr(module, name, value)


if __name__ == "__main__":
    replace(figure, father_figure.SHAPES | {"MOTHER": father_figure.FATHER, "surfaces": father_figure.surfaces})
    replace(mother, MEASURES | {"HER_CANVAS": mother.HER_CANVAS | WIDER, "Gait": Gait, "__doc__": __doc__})
    mother.main()
