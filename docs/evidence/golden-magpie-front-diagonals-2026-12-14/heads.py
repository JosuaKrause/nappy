"""What the two new heads are made of: a skull with a face, hair laid over it, locks, and how a head is carried.

`her.py` and `his.py` beside this have the measures, taken from the large drawings the game's pictures were made from.
A height here is over the middle of the eyes, ahead is the way the head looks, and lengths are `figure.py`'s.
"""

import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(EVIDENCE / "golden-magpie-blender-mother-2026-12-13"))
import figure
import mother
from figure import COLUMNS, ROUND, curve, moved, ramp, tube

FINE = 144  # columns round the hair


def held(rest):
    """A surface that the head carries."""
    return lambda stance: moved(rest + figure.HEAD, stance["head"])


def skull(table, nose, chin, square=(1.0, 1.0)):
    """A head by its height: how far ahead, behind and aside. `nose` is how far out, how high and how long it is,
    `chin` how far out, how high, how broad and how blunt: 2 is round, more is square.
    `square` is how round the head is seen from above, at the jaw and from the eyes up: 1 is round, less is square."""
    heights = np.linspace(table[0][0], table[-1][0], 72)
    ahead, behind, wide = curve(table)(heights).T
    power = (square[0] + (square[1] - square[0]) * ramp(heights, -2.6, -0.4))[:, None]
    cos, sin = [np.sign(v) * np.abs(v) ** power for v in (np.cos(ROUND), np.sin(ROUND))]
    rest = np.empty((len(heights), COLUMNS, 3))
    rest[..., 0] = ((ahead + behind) / 2.0)[:, None] + ((ahead - behind) / 2.0)[:, None] * cos
    rest[..., 1] = wide[:, None] * sin
    rest[..., 2] = heights[:, None]
    front = np.cos(ROUND) > 0.0
    out, at, long = nose
    # The nose falls steeply under its tip and runs up into the brow over it.
    bridge = np.where(heights < at, np.exp(-(((heights - at) / 0.4) ** 2)), np.exp(-(((heights - at) / long) ** 2)))
    rest[..., 0] += np.exp(-((rest[..., 1] / 0.7) ** 2)) * front * (out * bridge)[:, None]
    far, low, broad, blunt = chin
    rest[..., 0] += np.exp(-(np.abs(rest[..., 1] / broad) ** blunt)) * front * (far * np.exp(-(((heights - low) / 1.1) ** 2)))[:, None]
    return rest


def hair(table, window, waves=0.03, tips=None, raised=None):
    """Hair over the skull. `window(heights, degrees)` says how far, in pixels, a place is inside a part free of hair."""
    rows = np.linspace(0.0, 1.0, 130)
    turns = (np.arange(FINE) * 2.0 * np.pi / FINE + np.pi) % (2.0 * np.pi) - np.pi
    height, ahead, behind, wide = curve(table)(rows).T
    cos, sin = np.cos(turns), np.sin(turns)
    swell = np.sin(6.0 * turns[None, :] + 4.0 * rows[:, None]) + 0.6 * np.sin(11.0 * turns[None, :] - 3.0 * rows[:, None] + 1.0)
    full = 1.0 + waves * swell * ramp(rows, 0.1, 0.5)[:, None]
    rest = np.empty((len(rows), FINE, 3))
    rest[..., 0] = ((ahead + behind) / 2.0)[:, None] + ((ahead - behind) / 2.0)[:, None] * cos * full
    rest[..., 1] = wide[:, None] * sin * full
    rest[..., 2] = height[:, None]
    if tips is not None:  # how much lower each place round ends
        rest[..., 2] -= tips(turns)[None, :] * ramp(rows, 0.6, 1.0)[:, None]
    if raised is not None:
        rest = rest + raised(rest)
    inside = window(rest[..., 2], np.degrees(turns)[None, :])
    rest[..., :2] *= (1.0 - 0.4 * ramp(inside, -0.2, 0.2))[..., None]
    return rest


def opening(table):
    """A window by its height: the degrees from straight ahead at which it begins on the right and ends on the left."""
    edges = curve(table)

    def inside(heights, degrees):
        right, left = [v.reshape(heights.shape) for v in edges(heights.ravel()).T]
        return np.minimum(degrees - right, left - degrees) * 3.8 * np.pi / 180.0

    return inside


def lock(places, thick, flat=0.6, left=(0.0, 1.0, 0.0)):
    """A lock of hair through the places, thickest a third of the way along and pointed at its end."""
    t = np.linspace(0.0, 1.0, 20)
    line = curve([(n / (len(places) - 1), *p) for n, p in enumerate(places)])(t)
    half = thick * np.clip(np.sin(np.pi * (0.25 + 0.75 * t) ** 1.3), 0.0, None) ** 0.6 + 0.01
    return tube(line, half * flat, half, left=left)


def neck(low, high, thick):
    """A neck from between the shoulders to under the skull, whichever way either is turned."""
    places = np.linspace(0.0, 1.0, 12)[:, None]

    def laid(stance):
        start, end = moved(np.array(low), stance["chest"]), moved(np.array(high) + figure.HEAD, stance["head"])
        return tube(start + (end - start) * places, np.full(12, thick), np.full(12, thick * 0.97))

    return laid


def carried(given):
    """Runs the older script with the head turned as `given` says, whatever it has of its own."""
    main = mother.main

    def placed():
        mother.HEAD_DOWN, mother.NECK_DOWN, mother.SKULL = given["HEAD_DOWN"], given["NECK_DOWN"], given["SKULL"]
        main()

    mother.main = placed
