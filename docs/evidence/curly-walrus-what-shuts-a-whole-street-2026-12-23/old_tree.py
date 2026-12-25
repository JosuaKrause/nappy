"""Puts together the captures of the old linden: a stretch of two blocks with it standing and on the day it has fallen, and people and her
behind it and before it; and measures what it hides.

    uv run python old_tree.py --shots DIR --pictures DIR --out DIR
"""

import argparse
import json
from pathlib import Path

from PIL import Image

SPEED = 92.0  # her walk, px a second (`Tuning.WALK_SPEED`)


def stretch(shots, table, state):
    """The pieces of one stretch laid where they belong, as large as on the screen: two by two for a pixel of the world."""
    names = sorted(name for name in table if name.startswith(f"old_tree-{state}-"))
    low, high = ([edge(table[n][k] for n in names) for k in (0, 1)] for edge in (min, max))
    sheet = Image.new("RGB", (round((high[0] - low[0]) * 2) + 1280, round((high[1] - low[1]) * 2) + 720))
    for n in names:
        sheet.paste(Image.open(shots / f"{n}.png").convert("RGB"), tuple(round((table[n][k] - low[k]) * 2) for k in (0, 1)))
    return sheet


def hidden(pictures, name, back):
    """How long she is hidden behind a tree on her way along the sidewalk, her feet `back` px above its foot: seconds with half of her
    or more behind it, and with nine tenths or more. She is taken as 14 px wide and 40 high, and the stroller is not counted."""
    table = json.loads((pictures / "things.json").read_text())
    solid = Image.open(pictures / f"{name}.png").convert("RGBA").getchannel("A").point(lambda v: 255 * (v > 127))
    left, foot = table[name]["foot"]
    row, shares = foot - back, []
    for x in range(left - 90, left + 91):
        shares.append(solid.crop((x - 7, row - 40, x + 7, row)).histogram()[255] / 560.0)
    return [round(sum(s >= limit for s in shares) / SPEED, 2) for limit in (0.5, 0.9)]


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--shots", type=Path, required=True)
    parser.add_argument("--pictures", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--of", nargs=2, default=("0", "0"), help="which of the captures behind and before it")
    options = parser.parse_args()
    table = json.loads((options.shots / "old_tree.json").read_text())
    for state, named in (("standing", "one-old-linden-in-two-blocks"), ("fallen", "the-day-it-has-fallen")):
        stretch(options.shots, table, state).save(options.out / f"{named}.webp", quality=88, method=6)
    pair = Image.new("RGB", (1410, 640), (38, 36, 42))
    for k, state in enumerate(("behind", "before")):
        name = f"old_tree-{state}-{options.of[k]}"
        x, y = ((table[name][n + 2] - table[name][n]) * 2 for n in (0, 1))
        a, b = round(x) - 330, min(max(round(y) - 520, 0), 80)
        pair.paste(Image.open(options.shots / f"{name}.png").convert("RGB").crop((a, b, a + 700, b + 640)), (k * 710, 0))
    pair.save(options.out / "behind-and-before-the-old-linden.webp", quality=92, method=6)
    for name in ("old_tree_across", "small_tree"):
        for back in (12, 24, 36, 48, 58):
            print(name, f"{back} px behind its foot: half of her or more, nine tenths or more, seconds:", *hidden(options.pictures, name, back))


if __name__ == "__main__":
    main()
