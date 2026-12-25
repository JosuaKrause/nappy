"""The man with the leaf blower facing each of the four ways, in one clip, out of the stills of `tests/probes/curly_walrus_two_men_shots.gd`.

    uv run python four_ways.py --stills DIR --out DIR

Each still is a picture of the running game 50 ms after the one before it, and is shown for 50 ms.
"""

import argparse
from pathlib import Path

from PIL import Image

PLACES = ("upper", "lower", "left", "right")
WIDE, HIGH, GAP = 300, 200, 4

parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
parser.add_argument("--stills", type=Path, required=True)
parser.add_argument("--out", type=Path, required=True)
parser.add_argument("--at", type=int, nargs=8, default=(0,) * 8, help="the left upper corner of the part kept of each place's stills")
options = parser.parse_args()
rows = [[Image.open(one).convert("RGB") for one in sorted(options.stills.glob(f"leaf_blower-{place}-[0-9]*.png"))] for place in PLACES]
clip = []
for shown in zip(*rows, strict=True):
    whole = Image.new("RGB", (2 * WIDE + GAP, 2 * HIGH + GAP), "white")
    for n, still in enumerate(shown):
        left, top = options.at[2 * n : 2 * n + 2]
        whole.paste(still.crop((left, top, left + WIDE, top + HIGH)), (n % 2 * (WIDE + GAP), n // 2 * (HIGH + GAP)))
    clip.append(whole)
made = options.out / "leaf-blower-four-ways.webp"
clip[0].save(made, save_all=True, append_images=clip[1:], duration=50, loop=0, quality=84, method=6)
print(made.name, len(clip), "pictures", made.stat().st_size, "bytes")
