"""A clip of the running game out of the stills of `tests/probes/curly_walrus_two_men_shots.gd`, 50 ms a picture as they were taken.

    uv run python clip.py --stills DIR --start NAME --out FILE [--box LEFT TOP RIGHT BOTTOM]
"""

import argparse
from pathlib import Path

from PIL import Image

parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
parser.add_argument("--stills", type=Path, required=True)
parser.add_argument("--start", required=True, help="what the stills' names start with, <row>-<place>")
parser.add_argument("--out", type=Path, required=True)
parser.add_argument("--box", type=int, nargs=4, help="the part of each still that is kept")
options = parser.parse_args()
stills = [Image.open(one).convert("RGB") for one in sorted(options.stills.glob(f"{options.start}-[0-9]*.png"))]
if options.box:
    stills = [one.crop(options.box) for one in stills]
stills[0].save(options.out, save_all=True, append_images=stills[1:], duration=50, loop=0, quality=84, method=6)
print(options.out.name, len(stills), "pictures", options.out.stat().st_size, "bytes")
