"""Prints what the signs of the thought bubbles are made of: colors, line widths, the radii of arcs, and margins, in px of the world.

Run at the repository's root: `uv run python <this folder>/measure.py RAW`. RAW holds the PNGs that
`tools/svg-preview.sh --out RAW --scale 8 --png art/ui/thought_*.svg` writes; the margins are read off those, the rest off
the drawings. A margin is the least distance of the symbol from the inner edge of its sign: beside it, and under it.
Half of the rim's line lies under the white, so its width is halved. Each width is printed with its name in `draw.py`; a symbol
taken over from an official sign is a filled outline and has no width of its own to print.

Before that it prints how thin a line may be: how much of its darkness a black line on white keeps in the small and in the blurred
picture of `tools/glance_sheet.py`, laid where the small picture's pixels meet it worst.
"""
import re
import sys
from math import hypot
from pathlib import Path

from PIL import Image, ImageDraw

import draw

sys.path.insert(0, "tools")
from glance_sheet import blurred, small  # noqa: E402

WIDTHS = {getattr(draw, name): name for name in ("RIM", "OUTLINE", "EDGE", "FINE", "THIN", "LINE", "BODY")}
NAMES = {"fcd116": "yellow", "e8b64a": "costs", "8f2f38": "ends", "d2232a": "red", "1d5fb4": "blue", "7a4712": "brown", "1b1920": "ink", "fbf9f2": "white"}


def width(line):
    """A width of a line, with its name."""
    near = min(WIDTHS, key=lambda known: abs(known - line))
    return f"{line:.1f} {WIDTHS[near]}" if abs(near - line) < 0.06 else f"{line:.1f}"


def edges(kind, x, y):
    """How far (x, y), in the drawing's units, is from the sign's inner edge: at the sides, and at the foot."""
    if kind == "triangle":
        return min(((y - 7) * 23.8 - abs(x - 30) * 41) / hypot(41, 23.8), 99), 48 - y
    if kind == "square":
        return min(x - 1, 51 - x, y - 1), 51 - y
    if kind == "border":
        return min(x - 5.7, 46.3 - x, y - 5.7), 46.3 - y
    return 20 - hypot(x - 21, y - 21), 99


def kept(width):
    """The share of its darkness that a line `width` px of the world wide keeps, small and blurred."""
    scale, least = 26, [1.0, 1.0]
    for shift in range(0, scale, 2):
        strip = Image.new("L", (24 * scale, 4 * scale), 255)
        ImageDraw.Draw(strip).rectangle((10 * scale + shift, 0, 10 * scale + shift + round(width * scale) - 1, 4 * scale), fill=0)
        # One px of the world is 13/12 of a CSS px on the phone the pictures are rendered for.
        for i, look in enumerate((small, blurred)):
            least[i] = min(least[i], 1 - look(strip, scale * 12 / 13).crop((0, 2 * scale, 24 * scale, 2 * scale + 1)).getextrema()[0] / 255)
    return least


for w in (1.2, 1.6, draw.FINE, draw.THIN, draw.LINE):
    print(f"a line of {w} px ({WIDTHS.get(w, 'not used in a sign')}) keeps {kept(w)[0]:.0%} small and {kept(w)[1]:.0%} blurred")
for file in sorted([*Path("art/ui").glob("thought_*.svg"), *Path("art/ui").glob("edge_*.svg")]):
    text = file.read_text()
    if "street sign" not in text and "cloud" not in file.stem and not file.stem.startswith("edge"):
        continue
    wide, units = (float(re.search(p, text).group(1)) for p in (r'<svg[^>]* width="(\S+)"', r'viewBox="0 0 (\S+)'))
    k = wide / 2 / units
    colors = sorted({NAMES.get(c, f"?{c}") for c in re.findall(r'"#(\w{6})"', text)})
    lines = sorted({(NAMES[c], width(float(w) * k / (1 + (NAMES[c] == "red")))) for c, w in re.findall(r'stroke="#(\w{6})" stroke-width="([\d.]+)"', text)})
    rounds = [round(float(r) * k, 1) for r in re.findall(r' A([\d.]+) [^"]*" fill="none"', text)]
    row = f"{file.stem.removeprefix('thought_'):18} {'+'.join(colors):18} lines {', '.join(f'{c} {w}' for c, w in lines) or '-':64} arcs {', '.join(map(str, rounds)) or '-':9}"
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
