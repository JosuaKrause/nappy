"""Prints what the signs of the thought bubbles are made of: colors, line widths, the radii of arcs, and margins, in px of the world.

Run at the repository's root: `uv run python <this folder>/measure.py RAW`. RAW holds the PNGs that
`tools/svg-preview.sh --out RAW --scale 8 --png art/ui/thought_*.svg` writes; the margins are read off those, the rest off
the drawings. A margin is the least distance of the symbol from the inner edge of its sign: beside it, and under it.
Half of the rim's line lies under the white, so its width is halved.
"""
import re
import sys
from math import hypot
from pathlib import Path

from PIL import Image

NAMES = {"d2232a": "red", "1d5fb4": "blue", "7a4712": "brown", "1b1920": "ink", "fbf9f2": "white"}


def edges(kind, x, y):
    """How far (x, y), in the drawing's units, is from the sign's inner edge: at the sides, and at the foot."""
    if kind == "triangle":
        return min(((y - 7) * 23.8 - abs(x - 30) * 41) / hypot(41, 23.8), 99), 48 - y
    if kind == "square":
        return min(x - 1, 51 - x, y - 1), 51 - y
    if kind == "border":
        return min(x - 5.7, 46.3 - x, y - 5.7), 46.3 - y
    return 20 - hypot(x - 21, y - 21), 99


for file in sorted([*Path("art/ui").glob("thought_*.svg"), *Path("art/ui").glob("edge_*.svg")]):
    text = file.read_text()
    if "street sign" not in text and "cloud" not in file.stem and not file.stem.startswith("edge"):
        continue
    width, units = (float(re.search(p, text).group(1)) for p in (r'<svg[^>]* width="(\S+)"', r'viewBox="0 0 (\S+)'))
    k = width / 2 / units
    colors = sorted({NAMES.get(c, f"?{c}") for c in re.findall(r'"#(\w{6})"', text)})
    lines = sorted({(NAMES[c], round(float(w) * k / (1 + (NAMES[c] == "red")), 1)) for c, w in re.findall(r'stroke="#(\w{6})" stroke-width="([\d.]+)"', text)})
    rounds = [round(float(r) * k, 1) for r in re.findall(r' A([\d.]+) [^"]*" fill="none"', text)]
    row = f"{file.stem.removeprefix('thought_'):18} {'+'.join(colors):18} lines {', '.join(f'{c} {w}' for c, w in lines) or '-':46} arcs {', '.join(map(str, rounds)) or '-':9}"
    if "cloud" not in file.stem and not file.stem.startswith("edge"):
        kind = "triangle" if units == 60 else "border" if "brown" in colors else "square" if units == 52 else "disc"
        ink = (27, 25, 32) if kind == "triangle" else (251, 249, 242)
        picture = Image.open(Path(sys.argv[1]) / f"{file.stem}@8x.png").convert("RGBA")
        scale = picture.width / units
        pixels = picture.load()
        side = foot = 99.0
        for j in range(0, picture.height, 2):
            for i in range(0, picture.width, 2):
                r, g, b, a = pixels[i, j]
                if a == 255 and max(abs(r - ink[0]), abs(g - ink[1]), abs(b - ink[2])) < 12:
                    x, y = (i + 0.5) / scale, (j + 0.5) / scale
                    if kind == "border" and (abs(x - 26) > 18.8 or abs(y - 26) > 18.8):
                        continue
                    one, two = edges(kind, x, y)
                    side, foot = min(side, one), min(foot, two)
        row += f" {kind:8} margin {side * k:.1f}" + (f", foot {foot * k:.1f}" if foot < 90 else "")
    print(row)
