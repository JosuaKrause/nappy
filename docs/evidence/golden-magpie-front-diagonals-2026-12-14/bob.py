"""Models the mother with a chin that narrows, a fuller bob and a clear parting, and renders her standing, walking and running.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python-exit-code 1 --python bob.py -- --out DIR

It runs `mother.py` of the mother's folder with four things of its `figure.py` replaced: her face, her hair with
its loose locks, the marks of her eyes, nose and mouth, and the shade of her neck. Everything else is that folder's: the turn of her
head down to the baby, the body, the coat, the steps, the stroller, the camera, the light and every check. Her
options work here too, and `--set NAME=VALUE` tries another value of a setting in `SET`. The skull under the
parting is higher than the old hair, so JAW with PART, BACK and SIDE at 0 shows skin through it.
"""

import math
import sys
from dataclasses import replace
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(EVIDENCE / "golden-magpie-blender-mother-2026-12-13"))
import figure
import mother
from figure import COLUMNS, HEAD, ROUND, Cloth, curve, moved, ramp, toned, tube

SET = {
    "JAW": 1.0,  # how far her face is the narrow one: 0 is the face before
    "NOSE_OUT": 1.4,  # 1.7: how far the nose stands out of the face
    "NOSE_AT": 0.1,  # -0.4: its height over the middle of the head
    "CHIN_OUT": 1.3,  # 1.0: how far the chin comes forward
    "CHEEK": 0.5,  # how far the hair falls before her cheeks: 0 leaves them as free as before
    "PART": 1.0,  # how far the parting opens
    "BACK": 1.0,  # how much fuller the bob is behind
    "SIDE": 1.0,  # and at the sides
    "RAGGED": 1.0,  # how uneven its edge is
    "NECK": 0.7,  # 0.88: the share of her skin's color her neck has, in the shade of her jaw
    "MOUTH": 1.0,  # 0: her mouth as before, 1: a little fuller, 2: as red as in today's picture
}


def between(before, after, share):
    """A table that lies a share of the way from one to the other, read at the second's own places."""
    places = np.array([row[0] for row in after])
    old, new = before(places), np.array([row[1:] for row in after])
    return curve([(at, *row) for at, row in zip(places, old + (new - old) * share, strict=True)])


# Height over the middle of her head: how far her face reaches ahead, behind and aside. From the cheekbones it
# narrows to the chin, and over the forehead it is a whole skull, since the parting shows it up to the crown.
FACE = [
    (-4.45, 1.5, 0.9, 0.35),
    (-4.1, 2.4, 0.4, 0.7),
    (-3.0, 3.3, -0.6, 1.4),
    (-1.6, 3.65, -2.0, 2.25),
    (-0.4, 3.85, -2.9, 3.0),
    (0.6, 3.9, -3.4, 3.7),
    (2.4, 3.6, -3.3, 3.5),
    (3.5, 2.9, -2.6, 2.8),
    (4.2, 1.8, -1.8, 1.8),
    (4.6, 0.4, -0.4, 0.4),
]
FACE_HIGH = 4.6


def face_laid():
    heights = np.linspace(figure.FACE_LOW, FACE_HIGH, 60)
    ahead, behind, wide = between(figure.FACE, FACE, SET["JAW"])(heights).T
    rest = np.empty((60, COLUMNS, 3))
    rest[..., 0] = ((ahead + behind) / 2.0)[:, None] + ((ahead - behind) / 2.0)[:, None] * np.cos(ROUND)
    rest[..., 1] = wide[:, None] * np.sin(ROUND)
    rest[..., 2] = heights[:, None]
    # Bowed and seen from above at a slant, the tip of the nose lies as low in the picture as the chin and beside
    # it, and the two are the corners of a broad block. So it is a little shorter and higher, and the chin
    # comes further forward, which is down in the picture, and is narrow.
    middle = np.exp(-((rest[..., 1] / 0.8) ** 2)) * (np.cos(ROUND) > 0.0)
    nose = SET["NOSE_OUT"] * np.exp(-(((heights - SET["NOSE_AT"]) / 0.85) ** 2))
    rest[..., 0] += middle * (nose + 0.2 * np.exp(-(((heights + 2.5) / 0.4) ** 2)))[:, None]
    narrow = np.exp(-((rest[..., 1] / 1.2) ** 2)) * (np.cos(ROUND) > 0.0)
    rest[..., 0] += SET["CHIN_OUT"] * narrow * np.exp(-(((heights + 3.2) / 0.8) ** 2))[:, None]
    return lambda stance: moved(rest + HEAD, stance["head"])


# Share of the way down from the crown: height over the head's middle, how far ahead, behind, aside.
BOB = [
    (0.0, 4.9, 0.05, -0.05, 0.05),
    (0.06, 4.8, 1.5, -1.7, 1.6),
    (0.16, 4.25, 3.0, -3.3, 3.0),
    (0.3, 2.9, 3.85, -4.5, 4.1),
    (0.46, 1.1, 4.05, -5.0, 4.5),
    (0.62, -0.6, 3.95, -5.4, 4.7),
    (0.78, -2.0, 3.75, -5.6, 4.7),
    (0.9, -3.0, 3.2, -4.6, 4.0),
    (1.0, -3.8, 2.6, -2.7, 3.0),
]
# Where her face is free of hair, in degrees from straight ahead, by the height over the head's middle: on
# both sides the hair falls before the cheek.
CHEEKS = [
    (-6.0, -38.0, 44.0),
    (-2.5, -40.0, 46.0),
    (-0.8, -49.0, 53.0),
    (0.5, -63.0, 64.0),
    (1.5, -60.0, 66.0),
    (2.1, -46.0, 60.0),
    (2.7, -26.0, 54.0),
    (3.3, -2.0, 46.0),
    (3.8, 16.0, 38.0),
    (4.2, 26.0, 28.0),
    (6.0, 27.0, 27.4),
]
# The parting over her left eye, by how far ahead of the head's middle: its right and its left edge.
PARTING = [(0.3, 0.9, 1.3), (0.7, 0.1, 2.1), (1.5, -0.6, 2.7), (2.6, -0.9, 3.0), (3.4, -1.3, 3.2), (4.2, -2.0, 3.4), (5.0, -2.2, 3.4)]
# Loose locks, as `figure.LOCKS` has them: degrees round, share of the way down the hair, then how far the tip is
# out from the root, how far down, and how far on round.
LOCKS = ((196, 0.34, 0.6, 1.0, 0.9), (140, 0.5, 0.6, 1.3, 0.6), (262, 0.6, 0.6, 1.3, -0.6))
# The tufts that break the outline of the bob's dark edge: degrees round, share of the way down the hair where
# each leaves it, how far out of the hair its tip is, how far under its root, and half its thickness.
TUFTS = (
    (160, 0.7, 1.0, 1.9, 1.1),
    (186, 0.84, 1.3, 1.6, 1.1),
    (208, 0.72, 1.0, 1.9, 1.1),
    (234, 0.84, 1.2, 1.5, 1.1),
    (262, 0.72, 0.9, 1.6, 1.0),
    (134, 0.84, 1.2, 1.5, 1.1),
    (106, 0.72, 0.9, 1.6, 1.0),
)


def tuft_laid(turn, down, out, low, thick):
    """A short pointed tuft that lies in the hair and stands out of it at its tip."""
    height, ahead, behind, wide = curve(BOB)(down)[0]
    angle = math.radians(turn)
    away = np.array((math.cos(angle), math.sin(angle), 0.0))
    root = np.array(((ahead + behind) / 2.0 + (ahead - behind) / 2.0 * away[0], wide * away[1], height))
    t = np.linspace(0.0, 1.0, 12)[:, None]
    line = root + away * (out * t - 1.1 * (1.0 - t)) - np.array((0.0, 0.0, low)) * t**1.5
    half = SET["RAGGED"] * thick * np.sqrt(1.0 - t[:, 0] * 0.985)
    rest = tube(line, half, half * 1.1, left=(-away[1], away[0], 0.0))
    return lambda stance: moved(rest + HEAD, stance["head"])


def hair_laid():
    rows = np.linspace(0.0, 1.0, 110)
    turns = (np.arange(COLUMNS * 2) * math.tau / (COLUMNS * 2) + math.pi) % math.tau - math.pi
    height, ahead, _behind, _wide = between(figure.HAIR, BOB, 1.0)(rows).T
    behind = between(figure.HAIR, BOB, SET["BACK"])(rows)[:, 2]
    wide = between(figure.HAIR, BOB, SET["SIDE"])(rows)[:, 3]
    cos, sin = np.cos(turns), np.sin(turns)
    swell = 0.5 * np.sin(5.0 * turns[None, :] + 3.5 * rows[:, None] + 0.4) + 0.5 * np.sin(9.0 * turns[None, :] - 2.5 * rows[:, None])
    curls = np.sin(15.0 * rows[:, None] + 2.0 * np.sin(3.0 * turns[None, :])) * np.cos(2.0 * turns[None, :] + 0.5)
    waves = 1.0 + (0.075 * swell + 0.06 * curls) * ramp(rows, 0.02, 0.5)[:, None]
    tips = 0.95 * np.abs(np.sin(4.5 * turns + 0.5)) + 0.35 * np.sin(3.0 * turns + 1.0) - 0.1 + 1.4 * np.clip(-cos, 0.0, 1.0) - 0.6 * cos - 0.9 * sin * ramp(cos, -0.5, 0.5)
    rest = np.empty((len(rows), len(turns), 3))
    rest[..., 0] = (((ahead + behind) / 2.0)[:, None] + ((ahead - behind) / 2.0)[:, None] * cos) * waves
    full = 1.0 + (0.1 * np.clip(-sin, 0.0, 1.0) - 0.06 * np.clip(sin, 0.0, 1.0))[None, :] * ramp(rows, 0.2, 0.6)[:, None]
    rest[..., 1] = wide[:, None] * sin * waves * full
    rest[..., 2] = height[:, None] - tips[None, :] * ramp(rows, 0.55, 1.0)[:, None]
    # A little fuller behind on the left, so that she is as high going south-east as in the other seven.
    rest[..., 2] += 0.9 * (np.clip(-cos, 0.0, 1.0) * np.clip(sin, 0.0, 1.0))[None, :] * (ramp(rows, 0.14, 0.24) - ramp(rows, 0.3, 0.5))[:, None]
    shape = rest.shape[:2]
    right, left = between(figure.PART, CHEEKS, SET["CHEEK"])(rest[..., 2].ravel()).T
    degrees = np.degrees(turns)[None, :]
    within = np.minimum(degrees - right.reshape(shape), left.reshape(shape) - degrees) * 4.0 * math.pi / 180.0
    right, left = curve(PARTING)(rest[..., 0].ravel()).T
    parted = np.minimum(rest[..., 1] - right.reshape(shape), left.reshape(shape) - rest[..., 1])
    parted = np.where((rest[..., 0] > 0.3) & (rest[..., 2] > 1.0), parted, -9.0) * SET["PART"]
    # Within the two openings the hair sinks under the skin, in the parting toward the middle of the head.
    rest[..., :2] *= (1.0 - 0.45 * ramp(within, -0.22, 0.22))[..., None]
    rest *= (1.0 - 0.3 * ramp(parted, -0.2, 0.2) * (1.0 - ramp(within, -0.22, 0.22)))[..., None]
    return lambda stance: moved(rest + HEAD, stance["head"])


def marks(dress, hers=figure.marks):
    """Her eyes, nose and mouth: the mouth a little fuller than before, or with `MOUTH` at 2 as red as today's."""
    mouths = {0: {}, 1: {"fills": (0.9, 0.7)}, 2: {"fills": (1.0, 1.0), "color": "b4483b"}}
    return [replace(mark, **mouths[int(SET["MOUTH"])]) if mark.name == "mouth" else mark for mark in hers(dress)]


def surfaces(dress, far="L", hers=figure.surfaces):
    """Every part of her, and the tufts."""
    edge = {"group": "hair", "line": dress.hair_line, "shade": figure.SHADE["hair"], "turns_at": 0.05}
    tufts = [figure.Surface(f"tuft.{n}", look=Cloth(toned(dress.hair, 0.52), 4.0, 4.0), laid=tuft_laid(*tuft), **edge) for n, tuft in enumerate(TUFTS)]
    made = hers(dress, far) + tufts
    for part in made:
        if part.name == "neck":  # in the shade of her jaw, which sets her chin off
            part.look = Cloth(toned(dress.skin, SET["NECK"]), 6.0, 6.0)
    return made


def settings(given, table):
    """Takes `--set NAME=VALUE` out of the options into the table, and returns the options left for the older script."""
    left, words = [], iter(given)
    for word in words:
        if word != "--set":
            left.append(word)
            continue
        name, _, value = next(words, "").partition("=")
        if name not in table or not value:
            raise SystemExit(f"--set takes NAME=VALUE, and NAME is one of {', '.join(table)}")
        table[name] = float(value)
    return left


def dressed():
    """Puts her new head in the place of the old one."""
    figure.face_laid, figure.hair_laid, figure.marks, figure.LOCKS = face_laid, hair_laid, marks, LOCKS
    figure.surfaces = surfaces
    figure.FACE_HIGH = FACE_HIGH


if __name__ == "__main__":
    sys.argv = settings(sys.argv, SET)
    dressed()
    mother.__doc__ = __doc__
    mother.main()
