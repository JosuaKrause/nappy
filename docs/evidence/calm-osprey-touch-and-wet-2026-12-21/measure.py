"""Reads what `wall_rig.gd` wrote: `measure.py <folder> [frames]`, run with numpy and scipy.

Lines: a white line touches where three neighboring pixels of the water, a line's width under the edge, are all white by
0.6, as in `sea_wall_touch.gdshader`, and lies there until they are under 0.3. How soon does the splash over it rise, and did one begin with no line?
Wet stone: a plain record of when each pixel was last half covered or more, against the wall's picture.
"""

import sys
from pathlib import Path

import numpy as np
from scipy import ndimage

folder, frames = Path(sys.argv[1]), int(sys.argv[2]) if len(sys.argv) > 2 else 1500
CEILING, ROW = 7.375, 24
EIGHT = np.ones((3, 3))


def read(name: str) -> np.ndarray:
    return np.fromfile(folder / name, np.uint8).reshape(frames, -1, 384 if name != "now.rgba" else 192, 4) / 255


wall, now = read("bands.rgba"), read("now.rgba")[:, 0]
white = np.clip((read("water.rgba")[..., 0] - 0.129) / (0.8694 - 0.129), 0, 1)
rows = wall.shape[1]
splash = np.maximum(wall[..., 2].sum(1) - wall[..., 1].sum(1), 0)

# The edge over each pixel, between the two texels of its record.
stood = (now[..., 0] * 255 + now[..., 1]) / 255 * CEILING
at = (np.arange(384) + 0.5) / 2 - 0.5
west = np.floor(at).astype(int)
edge = stood[:, west % 192] * (1 - at + west) + stood[:, (west + 1) % 192] * (at - west)
down = np.clip(ROW - edge + 1.25 - 0.5, 0, 46.9)
upper, share, frame = down.astype(int), down % 1, np.arange(frames)[:, None]
three = []
for aside in (-1, 0, 1):
    x = (np.arange(384) + aside) % 384
    three.append(white[frame, upper, x] * (1 - share) + white[frame, upper + 1, x] * share)
least = np.minimum.reduce(three)
line, lying = np.zeros((frames, 384), bool), np.zeros(384, bool)
for t in range(frames):
    lying = (least[t] >= 0.6) | (lying & (least[t] >= 0.3))
    line[t] = lying

label, _ = ndimage.label(line, EIGHT)
found = [(i + 1, o) for i, o in enumerate(ndimage.find_objects(label)) if 100 <= o[0].start <= frames - 100]
for wide in (3, 6, 10):
    rises, lines = dict.fromkeys((2, 6, 18, 60), 0), 0
    for i, place in found:
        t = place[0].start
        if place[1].stop - place[1].start + 2 < wide:
            continue
        lines += 1
        x = np.where(label[t] == i)[0]
        was = splash[t - 1, x].max()
        for within in rises:
            rises[within] += int(was > 1.5 or splash[t : t + within + 1][:, x].max() >= was + 0.15)
    print(f"lines {wide} px wide or more: {lines}; the splash over one rises within so many frames: {rises}")
seen, _ = ndimage.label(splash > 0.5, EIGHT)
begun = lineless = 0
for i, place in enumerate(ndimage.find_objects(seen)):
    t = place[0].start
    if t < 100 or place[1].stop - place[1].start < 3:
        continue
    x = np.where(seen[t] == i + 1)[0]
    begun += 1
    lineless += int(not line[t - 15 : t + 1][:, np.arange(x.min() - 8, x.max() + 9) % 384].any())
print(f"splashes that stand apart: {begun}; with no line near them in the quarter second before: {lineless}")

SECONDS, HOLD, DARKNESS = 20.0, 0.8, 0.35
last = np.full((rows, 384), -1e9)
worst, missing, extra, gaps, shades = 0.0, 0, 0, 0, []
for t in range(frames):
    drawn, dark = wall[t, ..., 2], wall[t, ..., 3]
    wet = np.clip((SECONDS - (t - last) / 60) / (SECONDS - HOLD), 0, 1) ** 3
    if t >= frames // 2:
        p = np.pad(np.pad(wet, ((1, 1), (0, 0)), "edge"), ((0, 0), (1, 1)), "wrap")
        around = (2 * wet + p[1:-1, 2:] + p[1:-1, :-2] + p[2:, 1:-1] + p[:-2, 1:-1]) / 6
        due = around * DARKNESS * (1 - drawn)
        worst = max(worst, float(np.abs(due - dark).max()))
        missing += int(((due > 0.012) & (dark < 0.004)).sum())
        extra += int(((due == 0) & (dark > 0.004)).sum())
        gaps += int(((np.cumsum(wet > 0, 0) > 0) & (wet == 0) & (drawn < 0.5))[: rows - 1].sum())
        shades.append(np.where(drawn < 0.3, dark / (1 - np.minimum(drawn, 0.98)), np.nan))
    last[drawn >= 0.5] = t
print(f"wet stone: most off {worst:.4f}, missing {missing}, where nothing was {extra}, dry under wet {gaps}")
for name, part in (("lowest 8 px", slice(rows - 9, rows - 1)), ("8 to 17 px up", slice(1, rows - 9))):
    shade = np.array(shades)[:, part]
    shade = shade[~np.isnan(shade)]
    print(f"{name}: visibly wet {np.mean(shade > 0.02):.0%}, over half the most {np.mean(shade > DARKNESS / 2):.0%}")
