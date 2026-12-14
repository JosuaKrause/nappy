"""Models the father with a chin that narrows, under the sideburn that grows out of his hair, and renders him.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python-exit-code 1 --python jaw.py -- --out DIR

It does what `sideburn.py` of the folder golden-magpie-father-sideburn-2026-12-14 does, replaces his jaw, his
nose and the shade of his neck, and then runs `father.py` of his own folder. Every other option is
`father.py`'s, and `--set NAME=VALUE` tries another value of a setting in `SET`.
"""

import runpy
import sys
from pathlib import Path

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
FATHER = EVIDENCE / "golden-magpie-blender-father-2026-12-14"
sys.path[:0] = [str(EVIDENCE / "golden-magpie-father-sideburn-2026-12-14"), str(Path(__file__).resolve().parent)]
import sideburn  # isort: skip  (it puts the folders of the figure on the path)
import father_figure
import numpy as np
from bob import between, settings
from figure import ROUND, Cloth, moved, ramp, toned

SET = {
    "JAW": 0.6,  # how far his jaw is the narrow one of `FACE`: 0 is the jaw before
    "NOSE_OUT": 1.4,  # 2.35: how far the nose stands out of the face
    "NOSE_AT": -0.3,  # -0.6: its height over the middle of the head
    "CHIN_OUT": 1.0,  # 0.9: how far the chin comes forward
    "NECK": 0.7,  # 0.76: the share of his skin's color his neck has, in the shade of his jaw
}
# Height over the middle of his head: how far his face reaches ahead, behind and aside.
FACE = [
    (-4.4, 1.9, 0.7, 0.7),
    (-4.1, 2.9, 0.4, 1.15),
    (-3.0, 3.4, -0.5, 1.85),
    (-1.6, 3.6, -2.0, 2.55),
    (-0.4, 3.65, -2.8, 3.15),
    (0.7, 3.65, -3.2, 3.35),
    (2.3, 3.2, -3.2, 3.15),
    (3.2, 2.5, -2.4, 2.5),
    (3.75, 1.5, -1.4, 1.6),
    (4.0, 0.4, -0.4, 0.4),
]


def face_laid():
    heights = np.linspace(father_figure.FACE_LOW, father_figure.FACE_HIGH, 64)
    ahead, behind, wide = between(father_figure.FACE, FACE, SET["JAW"])(heights).T
    cos, sin = [np.sign(v) * np.abs(v) ** 0.92 for v in (np.cos(ROUND), np.sin(ROUND))]
    rest = np.empty((len(heights), len(ROUND), 3))
    rest[..., 0] = ((ahead + behind) / 2.0)[:, None] + ((ahead - behind) / 2.0)[:, None] * cos
    rest[..., 1] = wide[:, None] * sin
    rest[..., 2] = heights[:, None]
    # His features as they were, but for the tip of the nose, which is shorter and higher, and the chin, which comes
    # further forward and is narrower: `bob.py` says why.
    front = np.cos(ROUND) > 0.0
    middle = np.exp(-((rest[..., 1] / 0.75) ** 2)) * front
    nose = SET["NOSE_OUT"] * np.exp(-(((heights - SET["NOSE_AT"]) / 0.75) ** 2)) + 0.95 * np.exp(-(((heights - 0.45) / 0.75) ** 2))
    rest[..., 0] += middle * (nose + 0.22 * np.exp(-(((heights + 2.2) / 0.4) ** 2)))[:, None]
    brow, chin = [np.exp(-((rest[..., 1] / wide) ** 2)) * front for wide in (2.0, 1.5)]
    rest[..., 0] += brow * 0.1 * np.exp(-(((heights - 1.5) / 0.5) ** 2))[:, None]
    rest[..., 0] += chin * SET["CHIN_OUT"] * np.exp(-(((heights + 3.4) / 0.7) ** 2))[:, None]
    return lambda stance: moved(rest + father_figure.HEAD, stance["head"])


def hair_laid(his=father_figure.hair_laid):
    """His hair, which under his skin lies deeper beside the jaw: at its old depth it comes through the narrower one."""
    rest = his()({"head": np.eye(4)}) - father_figure.HEAD
    heights = rest[..., 2]
    right, left = [v.reshape(heights.shape) for v in father_figure.FREE(heights.ravel()).T]
    degrees = ((np.arange(heights.shape[1]) * 360.0 / heights.shape[1] + 180.0) % 360.0 - 180.0)[None, :]
    within = np.minimum(degrees + right, left - degrees)  # in degrees; at 3 the hair is all the way under the skin
    rest[..., :2] *= (1.0 - 0.45 * SET["JAW"] * ramp(within, 3.0, 8.0) * ramp(-heights, 0.2, 1.2))[..., None]
    return lambda stance: moved(rest + father_figure.HEAD, stance["head"])


def surfaces(dress, far="L", his=father_figure.surfaces):
    made = his(dress, far)
    for part in made:
        if part.name == "neck":
            part.look = Cloth(toned(dress.skin, SET["NECK"]), 6.0, 6.0)
    return made


def dressed():
    """Puts his sideburn and everything here in the place of what `father_figure.py` has."""
    father_figure.face_look = sideburn.without_strokes(father_figure.face_look)
    father_figure.FREE = sideburn.free_of_hair
    father_figure.ear_laid = sideburn.further_back(father_figure.ear_laid)
    father_figure.face_laid, father_figure.hair_laid, father_figure.surfaces = face_laid, hair_laid, surfaces


if __name__ == "__main__":
    sys.argv = settings(sys.argv, SET)
    dressed()
    runpy.run_path(str(FATHER / "father.py"), run_name="__main__")
