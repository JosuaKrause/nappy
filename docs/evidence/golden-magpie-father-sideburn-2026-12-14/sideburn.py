"""Renders the modelled father with a sideburn that grows out of his hair.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python-exit-code 1 --python sideburn.py -- --out DIR

It changes three things of `father_figure.py`, in the folder golden-magpie-blender-father-2026-12-14, and then
runs `father.py` of that folder as it is:

- the strokes painted on his cheeks in the color of his hair are gone;
- his hair itself comes down before the ear, one piece with the side of his head;
- his ear lies a little further back, behind it.

With `--no-sideburn` the strokes are only taken away. Every other option is `father.py`'s.
"""

import runpy
import sys
from pathlib import Path

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
FATHER = EVIDENCE / "golden-magpie-blender-father-2026-12-14"
sys.path[:0] = [str(FATHER), str(EVIDENCE / "golden-magpie-blender-mother-2026-12-13")]
import father_figure
import figure
import numpy as np
from father_figure import FINE, FREE
from mathutils import Matrix

# The sideburn by the height over the head's middle, in degrees from straight ahead: its edge to the face and
# its edge to the ear, which is 1.3 high and 1.3 low. Over the ear the second lies behind the hairline, so the
# side of his hair is whole there; at -1.2 the two meet, which is its tip, and under that they have crossed.
SIDEBURN = figure.curve(
    [
        (-1.6, 106.0, 82.0),
        (-1.2, 89.0, 89.0),
        (-0.7, 78.0, 95.0),
        (-0.2, 74.0, 95.0),
        (0.3, 71.0, 95.0),
        (0.8, 68.0, 95.0),
        (1.2, 69.0, 104.0),
        (1.8, 70.0, 125.0),
        (2.6, 76.0, 130.0),
    ]
)
SIDEBURN_TOP = 3.0  # over this the hairline is as it was
EAR_BACK = 0.8  # in the game's pixels
PAINTED = figure.toned(father_figure.FATHER.hair, 0.8)  # the color of the strokes on his cheeks


def free_of_hair(heights):
    """`FREE` with the sideburn in it: where his skin shows, as two edges for every point of the hair's grid.

    `hair_laid()` asks with the heights of its whole grid, a row of `FINE` columns after the other, and takes a
    point to be as far inside the free skin as the nearer edge is away. With a sideburn that skin is two
    pieces, the face before it and the ear behind it, so each point gets the edges that give it its distance
    from the nearer piece.
    """
    heights = np.asarray(heights)
    right, left = FREE(heights).T
    turns = (np.arange(FINE) * 360.0 / FINE + 180.0) % 360.0 - 180.0
    degrees = np.tile(turns, len(heights) // FINE)
    inside = np.minimum(degrees + right, left - degrees)
    to_face, to_ear = SIDEBURN(heights).T
    aside = np.abs(degrees)
    beside = np.maximum(to_face - aside, aside - to_ear)  # below nought on the sideburn
    inside = np.where(heights < SIDEBURN_TOP, np.minimum(inside, beside), inside)
    return np.stack([inside - degrees, inside + degrees], axis=1)


class Unpainted(figure.Cloth):
    """The cloth of his face, which takes no stroke in the color of his hair."""

    def stroke(self, code, *rest, **more):
        return self if code == PAINTED else super().stroke(code, *rest, **more)


def without_strokes(face_look):
    def look(dress):
        father_figure.Cloth = Unpainted
        made = face_look(dress)
        father_figure.Cloth = figure.Cloth
        return made

    return look


def further_back(ear_laid):
    back = Matrix.Translation((-EAR_BACK, 0.0, 0.0))

    def moved_ear(side):
        laid = ear_laid(side)
        return lambda stance: laid(stance | {"head": stance["head"] @ back})

    return moved_ear


if __name__ == "__main__":
    father_figure.face_look = without_strokes(father_figure.face_look)
    if "--no-sideburn" in sys.argv:
        sys.argv.remove("--no-sideburn")
    else:
        father_figure.FREE = free_of_hair
        father_figure.ear_laid = further_back(father_figure.ear_laid)
    runpy.run_path(str(FATHER / "father.py"), run_name="__main__")
