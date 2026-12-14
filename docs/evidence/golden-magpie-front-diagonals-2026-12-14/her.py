"""Models the mother with a head made after the large drawing of her, and renders her standing, walking and running.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python-exit-code 1 --python her.py -- --out DIR

It runs `mother.py` of the mother's folder with another head, neck and hood's opening: everything else is that
folder's. Her options work here too, and `--set NAME=VALUE` tries another value of a setting in `SET`.
"""

import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import heads  # isort: skip  (it puts the folder of the figure on the path)
import figure
import mother
import numpy as np
from bob import settings
from figure import Cloth, Mark, Surface, toned

SET = {
    "HEAD_DOWN": 12.0,  # how far her head is turned down to the baby, in degrees
    "NECK_DOWN": -3.0,  # how far her neck goes forward over the lean of her back: less than nothing, so it stands up
    "SKULL": 38.6,  # the height her head nods at, the top of her neck
    "AHEAD": 0.4,  # how far the middle of her head is ahead of her neck
    "HIGH": 41.1,  # the height of her eyes when she stands straight
    "TAIL": 0.0,  # 1 for a ponytail in place of the bob
}
# Height over her eyes: how far her face reaches ahead, behind and aside.
FACE = [
    (-4.35, 2.3, 1.2, 0.7),
    (-4.1, 2.8, 0.6, 1.4),
    (-3.3, 3.45, -0.5, 2.05),
    (-2.2, 3.7, -1.8, 2.95),
    (-1.0, 3.65, -3.0, 3.45),
    (0.2, 3.65, -3.6, 3.45),
    (1.0, 3.9, -3.8, 3.4),
    (2.2, 3.8, -3.6, 3.1),
    (3.1, 3.3, -2.8, 2.7),
    (3.8, 2.4, -1.8, 2.0),
    (4.1, 1.2, -0.5, 0.9),
    (4.2, 0.6, 0.0, 0.3),
]
# Share of the way down from the crown: height over her eyes, how far ahead, behind, aside.
HAIR = [
    (0.0, 4.6, 0.3, 0.2, 0.05),
    (0.07, 4.55, 2.0, -1.3, 1.6),
    (0.17, 4.05, 3.3, -2.8, 2.8),
    (0.3, 2.9, 4.05, -4.1, 3.75),
    (0.44, 1.4, 4.2, -4.7, 4.2),
    (0.58, -0.2, 4.05, -4.8, 4.35),
    (0.72, -1.6, 3.7, -4.3, 4.15),
    (0.86, -2.8, 3.1, -3.4, 3.4),
    (1.0, -3.6, 2.5, -2.6, 2.5),
]
# Her face looks out from under the parting, over her left eye: the hair sweeps down from it across the forehead to her
# right cheek, and falls before her left one.
WINDOW = heads.opening(
    [
        (-6.0, -92.0, 94.0),
        (-2.6, -88.0, 90.0),
        (-1.5, -84.0, 94.0),
        (-0.5, -79.0, 98.0),
        (0.4, -71.0, 96.0),
        (1.2, -55.0, 86.0),
        (1.9, -34.0, 74.0),
        (2.6, -6.0, 60.0),
        (3.3, 14.0, 56.0),
        (3.9, 27.0, 53.0),
        (4.4, 36.0, 49.0),
        (4.7, 42.0, 43.0),
        (7.0, 60.0, 0.0),
    ]
)
LOCKS = (
    # The big one from the parting across her forehead to the side of her right eye and down to the cheek.
    (((1.0, 1.3, 4.5), (3.1, 0.1, 4.0), (3.2, -1.8, 2.7), (1.9, -3.3, 1.25), (0.9, -3.8, -0.65), (0.4, -3.5, -2.8)), 0.8),
    # One over her right ear, and one that falls before her left.
    (((-0.2, -2.9, 2.9), (-1.2, -4.0, 0.7), (-1.6, -4.1, -1.6), (-1.1, -3.5, -3.4)), 0.95),
    (((1.2, 2.7, 3.5), (0.4, 4.3, 1.8), (-0.3, 4.7, -0.4), (-0.6, 4.1, -2.9)), 0.8),
    # Pointed strands behind, flicked out a little over the hood.
    (((-2.6, -2.8, 1.4), (-3.5, -3.8, -0.6), (-3.5, -4.0, -1.8), (-3.6, -4.6, -2.6)), 0.8),
    (((-3.9, -1.5, 1.2), (-4.7, -1.7, -0.8), (-4.1, -1.6, -2.6), (-3.2, -1.3, -3.9)), 0.9),
    (((-4.0, 0.3, 1.2), (-4.9, 0.4, -0.9), (-4.1, 0.3, -2.9), (-2.8, 0.2, -4.8)), 1.1),
    (((-3.9, 1.9, 1.2), (-4.5, 2.1, -0.8), (-3.9, 1.9, -2.6), (-3.2, 1.6, -3.9)), 0.9),
    (((-2.6, 2.8, 1.4), (-3.4, 3.8, -0.6), (-3.4, 4.0, -1.8), (-3.5, 4.6, -2.6)), 0.8),
)

# The ponytail: the same three for hair drawn back over the ears, close to the head below and gathered low at the nape.
BACK_HAIR = [
    (0.0, 4.6, 0.3, 0.2, 0.05),
    (0.07, 4.55, 2.0, -1.4, 1.6),
    (0.17, 4.05, 3.3, -2.9, 2.75),
    (0.3, 2.9, 4.0, -4.1, 3.6),
    (0.44, 1.4, 4.1, -4.5, 3.95),
    (0.58, -0.1, 4.0, -4.5, 4.0),
    (0.72, -1.4, 3.6, -4.1, 3.8),
    (0.86, -2.5, 3.0, -3.5, 3.0),
    (1.0, -3.3, 2.4, -2.8, 2.0),
]
BACK_WINDOW = heads.opening(
    [
        (-6.0, -175.0, 175.0),
        (-3.2, -150.0, 150.0),
        (-2.6, -118.0, 118.0),
        (-1.8, -92.0, 98.0),
        (-0.5, -79.0, 92.0),
        (0.4, -71.0, 88.0),
        (1.2, -55.0, 80.0),
        (1.9, -34.0, 72.0),
        (2.6, -6.0, 60.0),
        (3.3, 14.0, 56.0),
        (3.9, 27.0, 53.0),
        (4.4, 36.0, 49.0),
        (4.7, 42.0, 43.0),
        (7.0, 60.0, 0.0),
    ]
)
BACK_LOCKS = (
    # The sweep over her forehead, drawn on over her right ear to the nape, and the hair over her left ear.
    (((1.0, 1.3, 4.5), (3.1, 0.1, 4.0), (3.2, -1.8, 2.7), (1.7, -3.4, 1.2), (-0.6, -3.9, -0.8), (-3.2, -2.2, -2.2)), 0.85),
    (((1.0, 2.9, 3.3), (0.4, 3.8, 1.7), (-0.9, 4.0, -0.6), (-3.3, 2.2, -2.1)), 0.85),
    # Loose hair at the crown.
    (((0.6, -1.6, 4.0), (-1.4, -2.0, 4.1), (-3.2, -2.1, 2.6)), 0.7),
    (((0.4, 1.4, 4.0), (-1.8, 1.5, 4.0), (-3.8, 1.5, 2.3)), 0.7),
    # The tail: one body, and curls that turn out of it to both sides.
    (((-3.7, 0.0, -1.3), (-5.2, 0.4, -1.8), (-5.9, -0.3, -3.5), (-5.6, 0.4, -5.4), (-5.4, 0.0, -7.0)), 1.45),
    (((-4.2, -0.5, -1.4), (-5.3, -1.6, -2.4), (-5.6, -1.2, -3.7), (-5.0, -2.1, -4.7)), 0.8),
    (((-4.2, 0.6, -1.4), (-5.3, 1.7, -2.9), (-5.6, 1.1, -4.3), (-5.1, 2.0, -5.4)), 0.8),
    (((-5.0, -0.2, -1.5), (-6.5, 0.1, -2.6), (-6.2, -0.2, -4.0), (-7.0, 0.1, -5.0)), 0.8),
    (((-5.4, -0.3, -4.0), (-5.6, -1.2, -5.2), (-5.2, -0.7, -6.2), (-5.4, -1.5, -7.0)), 0.7),
)


def tips(turns):
    return 0.25 * np.sin(8.0 * turns) + 0.2 * np.sin(5.0 * turns + 1.0) + 0.5 - 1.1 * np.abs(np.sin(turns))


def hair_look(dress):
    dark, light = toned(dress.hair, 0.58), toned(dress.hair, 1.4)
    look = Cloth(dress.hair, 28.0, 14.0)
    look.band(toned(dress.hair, 0.6), lambda degrees: 0.62 + 0.04 * np.sin(np.radians(degrees) * 9.0), 2.0)
    for start, middle, end in ((20, 50, 70), (40, 90, 105), (60, 125, 140), (110, 165, 176), (200, 205, 200), (250, 236, 226), (300, 268, 256), (345, 300, 282)):
        look.stroke(dark, 0.7, (start, 0.08), (middle, 0.4), (end, 0.75))
    for start, middle in ((55, 78), (150, 160), (225, 228), (280, 262), (330, 300)):
        look.stroke(light, 0.9, (start, 0.16), (middle, 0.4))
    return look


def lock_look(dress):
    look = Cloth(dress.hair, 5.0, 7.0)
    look.band(toned(dress.hair, 0.72), 0.6, 2.0)  # in the shade of the hair over it
    for at in (0, 180):
        look.stroke(toned(dress.hair, 0.62), 0.35, (at, 0.1), (at, 0.9))
    look.stroke(toned(dress.hair, 1.3), 0.5, (70, 0.15), (60, 0.5))
    return look


def marks(dress):
    made = []
    for name, side in (("R", -1.0), ("L", 1.0)):
        eye = {"at": tuple(figure.EYE_AT * (1.0, side, 1.0)), "way": (0.85, 0.5 * side, 0.0), "least": 0.0}
        made.append(Mark(f"eye.{name}", figure.EYE, below=0.0, **eye))
        made.append(Mark(f"brow.{name}", toned(dress.hair, 0.75), below=-1.0, fills=(1.6, 0.45), hangs=0.12, **eye))
    nose = Mark("nose", "c98050", (3.8, -0.3, -1.5), below=1.0, fills=(0.8, 0.5))
    mouth = Mark("mouth", dress.lips, (3.7, 0.0, -2.6), below=2.0, wide=2, least=0.3, fills=(0.9, 0.5), hangs=-0.12)
    return [*made, nose, mouth]


def surfaces(dress, far="L", hers=figure.surfaces):
    table, window, locks = (BACK_HAIR, BACK_WINDOW, BACK_LOCKS) if SET["TAIL"] else (HAIR, WINDOW, LOCKS)
    made = [part for part in hers(dress, far) if part.name not in ("face", "hair", "neck") and not part.name.startswith("lock.")]
    skin, shade = figure.FACE_LINE, figure.SHADE
    high = FACE[-1][0] - FACE[0][0]
    made += [
        Surface("neck", "neck", dress.skin_line, 1.0, Cloth(toned(dress.skin, 0.8), 6.0, 6.0), heads.neck((-0.4, 0.0, 31.5), (-0.9, 0.0, -1.5), 1.6)),
        Surface("face", "face", skin, shade["skin"], Cloth(dress.skin, 21.0, high), heads.held(heads.skull(FACE, (1.0, -1.35, 0.9), (0.35, -3.7, 1.0))), turns_at=-0.25),
        Surface("hair", "hair", dress.hair_line, shade["hair"], hair_look(dress), heads.held(heads.hair(table, window, tips=None if SET["TAIL"] else tips)), turns_at=0.05),
    ]
    made += [Surface(f"lock.{n}", "hair", dress.hair_line, shade["hair"], lock_look(dress), heads.held(heads.lock(*one)), turns_at=0.0) for n, one in enumerate(locks)]
    return made


if __name__ == "__main__":
    sys.argv = settings(sys.argv, SET)
    figure.surfaces, figure.marks = surfaces, marks
    figure.EYE_AT = np.array((3.3, 1.45, 0.0))
    figure.HEAD = np.array((SET["AHEAD"], 0.0, SET["HIGH"]))
    heads.carried(SET)
    mother.__doc__ = __doc__
    mother.main()
