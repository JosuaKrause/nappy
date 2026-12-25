"""Lays the captures of `tests/probes/curly_walrus_garbage_in_game.gd` side by side, as large as on the screen.

    uv run python sheets.py --out <file.webp> --box X0,Y0,X1,Y1 --columns N <capture.png>...
"""

import argparse

from PIL import Image

GAP = 6

parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
parser.add_argument("--out", required=True, help="the sheet, a .webp")
parser.add_argument("--box", required=True, help="the part of each capture that is shown, X0,Y0,X1,Y1")
parser.add_argument("--columns", type=int, required=True)
parser.add_argument("captures", nargs="+")
args = parser.parse_args()
x0, y0, x1, y1 = (int(n) for n in args.box.split(","))
wide, high = x1 - x0, y1 - y0
rows = -(-len(args.captures) // args.columns)
sheet = Image.new("RGB", (args.columns * (wide + GAP) - GAP, rows * (high + GAP) - GAP), "white")
for n, name in enumerate(args.captures):
    with Image.open(name) as capture:
        part = capture.convert("RGB").crop((x0, y0, x1, y1))
    sheet.paste(part, (n % args.columns * (wide + GAP), n // args.columns * (high + GAP)))
sheet.save(args.out, quality=90, method=6)
