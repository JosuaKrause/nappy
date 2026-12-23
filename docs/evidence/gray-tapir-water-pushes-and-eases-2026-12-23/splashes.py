"""splashes.py <folder>: what rig.gd's touch records say about the splashes started in 60 seconds.

A pixel of the wall starts a splash when the moment its record holds changes. Starts near each other in place and time
are one splash. Run with numpy and scipy.
"""

import sys
from pathlib import Path

import numpy as np
from scipy import ndimage

PERIOD = {"today": 5.0, "a4": 4.0, "a45": 4.5, "a5": 5.0, "a6": 6.0, "b5": 5.0}
FRAMES, FIRST_SECOND = 3600, 40.0

for path in sorted(Path(sys.argv[1]).glob("*.touch")):
    name, foot = path.stem.split("-")
    # The record is one row high; a viewport is at least two, so only the first is read.
    raw = np.fromfile(path, np.uint8).reshape(FRAMES, -1, 384, 4)[:, 0].astype(np.int64)
    moment = (raw[..., 0] + 256 * raw[..., 1] + 65536 * raw[..., 2]) / 64.0
    there = raw[..., 3] > 0
    start = np.zeros((FRAMES, 384), bool)
    start[1:] = there[1:] & ((moment[1:] != moment[:-1]) | ~there[:-1])
    label = ndimage.label(ndimage.binary_dilation(start, structure=np.ones((13, 7))), np.ones((3, 3)))[0]
    splashes = np.array([place[0].start + 6 for place in ndimage.find_objects(label)])
    period = PERIOD[name]
    again, quarters = 0, np.zeros(4)
    for x in range(384):
        at = np.where(start[:, x])[0] / 60.0
        near = at[1:][np.diff(at) < 1.0]
        again += len(near)
        quarters += np.histogram((FIRST_SECOND + near) % period / period, bins=4, range=(0, 1))[0]
    print(f"{name:6s} {foot}: splashes a second {len(splashes) / 60:.2f}; "
          f"pixels starting again within 1 s {again / start.sum():.1%}, by quarter of the surge "
          + " ".join(f"{v:.0f}" for v in quarters))
    for what, when in (("splashes", splashes), ("pixels", np.where(start)[0])):
        first = np.exp(2j * np.pi * (FIRST_SECOND + when / 60.0) / period).mean()
        print(f"       {what} swing over the surge by {2 * abs(first):.0%} to either side of their mean, "
              f"most at {np.angle(first) / (2 * np.pi) % 1:.2f} of it (0 is the stop)")
