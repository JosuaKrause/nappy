"""Models the mother looking straight ahead, and renders her standing, walking and running.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python ahead.py -- --out DIR

It runs `mother.py` of the mother's folder beside this one with the values of `LOOK` in the place of hers.
Everything else is her script's: the stroller, the camera, the light, the gaits, the arms, the haircut and its
parting, the colors and every check. Her options work here too, and `--set NAME=VALUE` tries another value of
one of the settings below.
"""

import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "golden-magpie-blender-mother-2026-12-13"))
import figure
import mother

# What hangs on where she looks, and beside each what it is where she looks at the baby.
LOOK = {
    "HEAD_DOWN": 7.0,  # 28: how far her head is turned down, in degrees
    "NECK_DOWN": 8.5,  # 4: how far her neck goes forward over her lean, in degrees
    "NAPE": 31.0,  # 33.6: the height her neck turns at
    "NOSE_OUT": 1.5,  # 1.7: how far the nose stands out of the face
    "NOSE_AT": -0.7,  # -0.4: its height over the middle of the head
    "CHIN_OUT": 0.8,  # 1.0: how far the chin comes forward
    "NAPE_HAIR": 0.9,  # 1.4: how much longer her hair is behind
    "HEAD_UP": 0.2,  # 0: how much higher her head is, so that she is as high from the front as from the side
}
OF_THE_HEAD = ("HEAD_DOWN", "NECK_DOWN", "NAPE")


def at_rest(laid):
    """A surface of the head over the head's own middle, before the head is turned or moved."""
    return laid({"head": np.eye(4)}) - figure.HEAD


def held_by_head(rest):
    return lambda stance: figure.moved(rest + figure.HEAD, stance["head"])


def face_laid(hers=figure.face_laid):
    """Her face with the nose and the chin of a level head in the place of those of a bowed one."""
    rest = at_rest(hers())
    aside, heights, ahead = rest[..., 1], rest[..., 2], np.cos(figure.ROUND) > 0.0

    def bump(wide, at, high):
        return np.exp(-((aside / wide) ** 2) - ((heights - at) / high) ** 2) * ahead

    rest[..., 0] += LOOK["NOSE_OUT"] * bump(0.8, LOOK["NOSE_AT"], 0.85) - 1.7 * bump(0.8, -0.4, 0.85)
    rest[..., 0] += (LOOK["CHIN_OUT"] - 1.0) * bump(1.6, -3.0, 0.7)
    return held_by_head(rest)


def hair_laid(hers=figure.hair_laid):
    """Her hair, less long at the nape than where she looks down."""
    rest = at_rest(hers())
    rows, columns = rest.shape[:2]
    behind = np.clip(-np.cos(np.arange(columns) * 2.0 * np.pi / columns), 0.0, None)
    down = np.linspace(0.0, 1.0, rows)[:, None]
    rest[..., 2] += (1.4 - LOOK["NAPE_HAIR"]) * behind * figure.ramp(down, 0.55, 1.0)
    return held_by_head(rest)


def settings(given):
    """Takes `--set NAME=VALUE` out of the options into `LOOK`, and returns the options left for her script."""
    left = []
    words = iter(given)
    for word in words:
        if word != "--set":
            left.append(word)
            continue
        name, _, value = next(words, "").partition("=")
        if name not in LOOK or not value:
            raise SystemExit(f"--set takes NAME=VALUE, and NAME is one of {', '.join(LOOK)}")
        LOOK[name] = float(value)
    return left


if __name__ == "__main__":
    sys.argv = settings(sys.argv)
    for name in OF_THE_HEAD:
        if not hasattr(mother, name):
            raise SystemExit(f"mother.py has no {name} to replace")
        setattr(mother, name, LOOK[name])
    if "--head-down" in sys.argv:  # at another angle than her own she can be a pixel higher than her canvas
        mother.HER_CANVAS = {view: ((wide, high + 1), (x, y + 1)) for view, ((wide, high), (x, y)) in mother.HER_CANVAS.items()}
    figure.HEAD = figure.HEAD + (0.0, 0.0, LOOK["HEAD_UP"])
    figure.face_laid, figure.hair_laid = face_laid, hair_laid
    mother.__doc__ = __doc__
    mother.main()
