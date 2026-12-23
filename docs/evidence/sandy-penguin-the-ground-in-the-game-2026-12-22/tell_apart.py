"""How far the alley's paving is from the road: the mean of each picture, in the open and in a house's shade.

    uv run python docs/evidence/sandy-penguin-the-ground-in-the-game-2026-12-22/tell_apart.py

Colors are CIE Lab; about 2 is the least the eye sees, 10 is plain. A shade is the game's (`Palette.SHADOW`).
"""

import math
import re
from pathlib import Path

from PIL import Image, ImageStat

ROOT = Path(__file__).resolve().parents[3]
FAMILY = ROOT / "art/illustrated/ground"
OLD = ROOT / "docs/evidence/sandy-penguin-the-ground-2026-12-19/renders/alley.png"


def shadow():
    line = re.search(r"^const SHADOW := Color\(([^)]*)\)", (ROOT / "src/palette.gd").read_text(), re.M)
    return [float(v) for v in line[1].split(",")]


def lab(rgb):
    line = [v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4 for v in rgb]
    rows = ((0.4124, 0.3576, 0.1805, 0.95047), (0.2126, 0.7152, 0.0722, 1.0), (0.0193, 0.1192, 0.9505, 1.08883))
    f = [sum(a * b for a, b in zip(row, line, strict=False)) / row[3] for row in rows]
    x, y, z = (v ** (1 / 3) if v > 0.008856 else 7.787 * v + 16 / 116 for v in f)
    return 116 * y - 16, 500 * (x - y), 200 * (y - z)


def mean(path):
    return [v / 255 for v in ImageStat.Stat(Image.open(path).convert("RGB")).mean]


def main():
    *dark, share = shadow()
    road, alley, before = (mean(p) for p in (FAMILY / "asphalt.png", FAMILY / "alley.png", OLD))
    for where, laid in (("open", 0.0), ("shade", share)):
        seen = {n: lab([a + (b - a) * laid for a, b in zip(c, dark, strict=True)]) for n, c in
                (("road", road), ("alley", alley), ("before", before), ("sidewalk", mean(FAMILY / "sidewalk.png")))}
        for other in ("road", "sidewalk"):
            for name in ("before", "alley"):
                one, two = seen[name], seen[other]
                print(f"{where:6} {name:7} to the {other:8} {math.dist(one, two):5.1f}  lighter by {one[0] - two[0]:5.1f}")


if __name__ == "__main__":
    main()
