"""splashes.py <folder>: what rig.gd's records say about the splashes of 60 seconds.

A pixel of the wall starts a splash when the moment its touch record holds changes. Starts near each other in place and
time are one splash. How much white stands over the edge is read from the record of the edge and its splash, as
`sea_wall_water.gdshader` draws it. Run with numpy and scipy.
"""

import sys
from pathlib import Path

import numpy as np
from scipy import ndimage

PERIOD, FRAMES, FIRST_SECOND = 5.0, 3600, 40.0
# What the edge stands at most, and the splash at the least, in pixels; the tallest splash is the variant's.
CEILING, LEAST = 7.375, 2.5
MOST = {"today": 9.0, "slide": 9.0, "a": 10.5, "b": 10.5}


def by_quarter(values, phase):
    return " ".join(f"{values[(phase >= q / 4) & (phase < (q + 1) / 4)].mean():4.0f}" for q in range(4))


for path in sorted(Path(sys.argv[1]).glob("*.touch")):
    name, foot = path.stem.split("-")
    # A record is one row high; a viewport is at least two, so only the first is read.
    raw = np.fromfile(path, np.uint8).reshape(FRAMES, -1, 384, 4)[:, 0].astype(np.int64)
    moment = (raw[..., 0] + 256 * raw[..., 1] + 65536 * raw[..., 2]) / 64.0
    there = raw[..., 3] > 0
    start = np.zeros((FRAMES, 384), bool)
    start[1:] = there[1:] & ((moment[1:] != moment[:-1]) | ~there[:-1])
    label = ndimage.label(ndimage.binary_dilation(start, structure=np.ones((13, 7))), np.ones((3, 3)))[0]
    splashes = np.array([place[0].start + 6 for place in ndimage.find_objects(label)])
    again, quarters = 0, np.zeros(4)
    for x in range(384):
        at = np.where(start[:, x])[0] / 60.0
        near = at[1:][np.diff(at) < 1.0]
        again += len(near)
        quarters += np.histogram((FIRST_SECOND + near) % PERIOD / PERIOD, bins=4, range=(0, 1))[0]
    print(f"{name:6s} {foot}: splashes a second {len(splashes) / 60:.2f}; "
          f"pixels starting again within 1 s {again / start.sum():.1%}, by quarter of the surge "
          + " ".join(f"{v:.0f}" for v in quarters))
    for what, when in (("splashes", splashes), ("pixels", np.where(start)[0])):
        first = np.exp(2j * np.pi * (FIRST_SECOND + when / 60.0) / PERIOD).mean()
        print(f"       {what} started swing over the surge by {2 * abs(first):.0%} to either side of their mean, "
              f"most at {np.angle(first) / (2 * np.pi) % 1:.2f} of it (0 is the stop)")

    # The edge and its splash have a texel for every two pixels along the wall.
    now = np.fromfile(path.with_suffix(".now"), np.uint8).reshape(FRAMES, -1, 192, 4)[:, 0] / 255.0
    texel = (np.arange(384) + 0.5) / 2.0 - 0.5
    west = np.floor(texel).astype(int)
    between = lambda row: row[:, west % 192] * (1 - (texel - west)) + row[:, (west + 1) % 192] * (texel - west)
    edge = between((now[..., 0] * 255 + now[..., 1]) / 255 * CEILING)
    share = np.clip(edge / CEILING, 0, 1)
    high = (LEAST + (MOST[name] - LEAST) * share * np.sqrt(share)) * between(now[..., 2])
    area = high.sum(1)
    phase = (FIRST_SECOND + np.arange(FRAMES) / 60.0) % PERIOD / PERIOD
    first = (area * np.exp(2j * np.pi * phase)).sum() / area.sum()
    print(f"       white over the edge {area.mean():.0f} px2, swing {2 * abs(first):.0%}, by quarter of the surge "
          f"{by_quarter(area, phase)}")
    print(f"       pixels of wall with a splash 1.5 px high or more {by_quarter((high >= 1.5).sum(1), phase)}; "
          f"4 px or more {by_quarter((high >= 4.0).sum(1), phase)}")
