"""Models the father with a head made after the large drawing of him, and renders him standing, walking and running.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python-exit-code 1 --python his.py -- --out DIR

It runs `father.py` of the father's folder with another head and neck: everything else is that folder's. Every other
option is `father.py`'s, and `--set NAME=VALUE` tries another value of a setting in `SET`.
"""

import runpy
import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import heads  # isort: skip  (it puts the folder of the figure on the path)

FATHER = heads.EVIDENCE / "golden-magpie-blender-father-2026-12-14"
sys.path.insert(0, str(FATHER))
import father_figure
import figure
import numpy as np
from bob import settings
from figure import Cloth, Mark, Surface, ramp, toned, tube

SET = {
    "HEAD_DOWN": 12.0,  # how far his head is turned down to the baby, in degrees
    "NECK_DOWN": -2.0,  # how far his neck goes forward over the lean of his back: less than nothing, so it stands up
    "SKULL": 37.0,  # the height his head nods at, the top of his neck
    "AHEAD": 0.3,  # how far the middle of his head is ahead of his neck
    "HIGH": 39.25,  # the height of his eyes when he stands straight
    "FRONT": 0.5,  # how far his hair stands up over the forehead
    "JUTS": 0.5,  # and how far it comes forward there
}
# Height over his eyes: how far his face reaches ahead, behind and aside.
FACE = [
    (-4.4, 2.1, 1.1, 1.4),
    (-4.1, 2.75, 0.6, 2.1),
    (-2.9, 3.2, -0.5, 2.25),
    (-1.6, 3.5, -1.8, 2.5),
    (0.0, 3.3, -3.0, 2.65),
    (0.9, 3.45, -3.3, 2.55),
    (2.2, 3.35, -3.3, 2.6),
    (3.1, 3.0, -2.7, 2.4),
    (3.7, 2.2, -1.7, 1.8),
    (4.0, 0.6, -0.2, 0.4),
]
# Share of the way down from the crown: height over his eyes, how far ahead, behind, aside. Thick on top, round behind
# and close to the head at the nape.
HAIR = [
    (0.0, 4.15, 0.3, 0.2, 0.05),
    (0.08, 4.1, 2.0, -1.4, 1.6),
    (0.2, 3.65, 3.3, -2.8, 2.9),
    (0.34, 2.6, 3.85, -3.8, 3.5),
    (0.5, 1.2, 3.8, -4.2, 3.4),
    (0.66, -0.3, 3.6, -3.9, 3.15),
    (0.82, -1.7, 3.2, -3.1, 2.7),
    (1.0, -3.0, 2.4, -2.4, 2.1),
]
# His face and neck are free of hair as far round as this, the same on both sides. Between his face and his ear stays a
# sideburn, one piece with the hair over it.
SKIN = figure.curve(
    [(-6.0, 200.0), (-3.0, 180.0), (-2.6, 128.0), (-1.8, 114.0), (-1.2, 104.0), (-0.7, 78.0), (0.4, 69.0), (1.6, 67.0), (2.4, 60.0), (2.9, 50.0), (3.2, 30.0), (3.5, -5.0), (6.0, -60.0)]
)
EAR = (84.0, 110.0, 0.5)  # from and to how far round, and its top
LOCKS = (
    # The raised front: swept up out of the crown, forward and to his left.
    (((-0.6, -2.0, 3.5), (1.6, -2.3, 4.2), (3.4, -2.2, 4.1)), 0.75),
    (((-0.8, -1.2, 3.8), (1.5, -1.3, 4.75), (4.0, -0.9, 4.3)), 0.85),
    (((-0.8, -0.2, 3.8), (1.5, -0.1, 4.95), (4.2, 0.5, 4.5)), 0.95),
    (((-0.8, 0.8, 3.8), (1.5, 1.2, 4.9), (4.0, 1.9, 4.4)), 0.9),
    (((-0.6, 1.8, 3.5), (1.3, 2.6, 4.2), (2.8, 3.5, 4.1)), 0.75),
    # Tufts that break the round of the back.
    (((-1.0, -1.2, 3.8), (-2.6, -1.5, 3.6), (-4.0, -1.9, 2.9)), 0.6),
    (((-1.0, 1.0, 3.8), (-2.8, 1.2, 3.5), (-4.3, 1.6, 2.5)), 0.6),
)


def window(heights, degrees):
    aside = np.abs(degrees)
    round_ = 3.3 * np.pi / 180.0
    face = (SKIN(heights.ravel()).reshape(heights.shape) - aside) * round_
    low, high, top = EAR
    ear = np.minimum(np.minimum(aside - low, high - aside) * round_, top - heights)
    return np.maximum(face, ear)


def raised(rest):
    """The front of his hair stands up over the forehead and comes a little forward."""
    front = ramp(rest[..., 0], -0.5, 3.2) * ramp(rest[..., 2], 2.6, 3.5) * np.exp(-(((rest[..., 1] - 0.3) / 3.0) ** 4))
    return front[..., None] * np.array((SET["JUTS"], 0.0, SET["FRONT"]))


def hair_look(dress):
    dark, light = toned(dress.hair, 0.62), toned(dress.hair, 1.3)
    look = Cloth(dress.hair, 24.0, 12.0)
    # Cut short, and so darker, at the sides and the nape.
    look.band(dark, lambda degrees: 0.5 + 0.02 * np.sin(np.radians(degrees) * 9.0), 2.0)
    for start, middle, end in ((10, 8, 5), (40, 46, 50), (75, 88, 94), (110, 124, 130), (150, 158, 162), (190, 190, 190), (228, 222, 218), (262, 252, 246), (300, 290, 284), (335, 338, 342)):
        look.stroke(dark, 0.45, (start, 0.06), (middle, 0.28), (end, 0.5))
    for start, middle in ((25, 28), (60, 68), (95, 108), (135, 142), (172, 174), (210, 206), (246, 238), (318, 314)):
        look.stroke(light, 0.8, (start, 0.1), (middle, 0.34))
    return look


def lock_look(dress):
    look = Cloth(dress.hair, 4.0, 5.0)
    look.stroke(toned(dress.hair, 1.3), 0.8, (70, 0.2), (60, 0.85))
    for at in (180, 0):
        look.stroke(toned(dress.hair, 0.62), 0.45, (at, 0.1), (at, 0.95))
    return look


def ear_laid(side):
    """An ear that lies close to the head."""
    rows = np.linspace(0.0, np.pi, 22)
    line = np.stack([-0.7 - 0.35 * np.cos(rows), np.full(22, side * 2.85), -0.45 - 1.15 * np.cos(rows)], axis=1)
    size = np.sin(rows) ** 0.7
    return heads.held(tube(line, 0.8 * size + 0.01, 0.4 * size + 0.01))


def marks(dress):
    made = []
    for name, side in (("R", -1.0), ("L", 1.0)):
        eye = {"at": tuple(figure.EYE_AT * (1.0, side, 1.0)), "way": (0.85, 0.5 * side, 0.0), "least": 0.0}
        made.append(Mark(f"eye.{name}", figure.EYE, below=0.0, **eye))
        made.append(Mark(f"brow.{name}", toned(dress.hair, 0.85), below=-1.0, fills=(1.35, 0.6), hangs=0.12, **eye))
    nose = Mark("nose", "d08a58", (3.4, -0.3, -1.5), below=1.0, fills=(0.8, 0.5))
    mouth = Mark("mouth", "96553f", (3.3, 0.0, -2.5), below=2.0, wide=2, least=0.3, fills=(0.9, 0.35), hangs=-0.1)
    return [*made, nose, mouth]


def surfaces(dress, far="L", his=father_figure.surfaces):
    made = [part for part in his(dress, far) if part.name.split(".")[0] not in ("face", "hair", "neck", "lock", "ear", "eye", "brow", "nose", "mouth")]
    skin, shade = figure.FACE_LINE, figure.SHADE
    made += [
        Surface("neck", "neck", dress.skin_line, 1.0, Cloth(toned(dress.skin, 0.78), 6.0, 6.0), heads.neck((-0.4, 0.0, 31.0), (-0.6, 0.0, -2.0), 1.85)),
        Surface(
            "face", "face", skin, shade["skin"], Cloth(dress.skin, 20.0, FACE[-1][0] - FACE[0][0]), heads.held(heads.skull(FACE, (1.0, -1.35, 0.9), (1.2, -3.8, 2.1, 4.0), (0.7, 1.0))), turns_at=-0.25
        ),
        Surface("hair", "hair", dress.hair_line, shade["hair"], hair_look(dress), heads.held(heads.hair(HAIR, window, raised=raised)), turns_at=0.05),
    ]
    made += figure.marked(marks(dress), skin)
    for name, side in (("R", -1.0), ("L", 1.0)):
        made.append(Surface(f"ear.{name}", f"ear.{name}", dress.skin_line, shade["skin"], father_figure.ear_look(dress), ear_laid(side), turns_at=-0.3))
    made += [Surface(f"lock.{n}", "hair", dress.hair_line, shade["hair"], lock_look(dress), heads.held(heads.lock(*one, flat=0.7)), turns_at=0.0) for n, one in enumerate(LOCKS)]
    return made


if __name__ == "__main__":
    sys.argv = settings(sys.argv, SET)
    father_figure.surfaces, father_figure.marks = surfaces, marks
    father_figure.SHAPES |= {"EYE_AT": np.array((3.05, 1.35, 0.0)), "HEAD": np.array((SET["AHEAD"], 0.0, SET["HIGH"]))}
    heads.carried(SET)
    runpy.run_path(str(FATHER / "father.py"), run_name="__main__")
