"""The first sheet of him: the old drawing, the man in the game before, and the new one, on one street of the game.

    uv run python first.py --pictures DIR --old DIR --street FILE --out DIR

`--pictures` is what `render.py` writes, `--old` the old drawings as PNG at the size the game baked them (`yeller_front.png`, `_side`, `_back`).
`--street` is a still of a street with nobody on it, taken in the running game.
"""

import argparse
import json
from pathlib import Path

from PIL import Image, ImageDraw

BEFORE = Path(__file__).resolve().parent.parent / "curly-walrus-the-shouting-man-and-the-leaf-blower-2026-12-24"
WAYS = ("south", "east", "north")
OLD = {"south": "yeller_front", "east": "yeller_side", "north": "yeller_back"}


def street(empty):
    """A still of the running game with nobody on its street."""
    return Image.open(empty).convert("RGBA")


def lay(ground, picture, at, anchor, dark=False):
    made = Image.open(picture).convert("RGBA")
    if dark:
        shade = Image.new("RGBA", made.size, (0, 0, 0, 255))
        shade.putalpha(made.getchannel("A").point(lambda v: round(v * 0.22)))
        made = shade
    made = made.resize((made.width * 2, made.height * 2), Image.Resampling.NEAREST)
    ground.alpha_composite(made, (round(at[0] - 2 * anchor[0]), round(at[1] - 2 * anchor[1])))


def man(ground, pictures, way, pose, n, at, canvas):
    shadow = pictures / "long-shadows" / f"shouter_{pose}_{way}_{n // 2}.png"
    if shadow.exists():
        lay(ground, shadow, at, canvas["shadow"]["anchor"], True)
    lay(ground, pictures / "shouter" / f"{pose}_{way}_{n}.png", at, canvas["anchor"])


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--pictures", type=Path, required=True)
    parser.add_argument("--old", type=Path, required=True)
    parser.add_argument("--street", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--feet", type=int, default=0, help="how far down the cut his feet stand, in its pixels")
    options = parser.parse_args()
    ground = street(options.street)
    feet = options.feet or ground.height // 2
    told = json.loads((options.pictures / "shouter.json").read_text())
    was = json.loads((BEFORE / "pictures" / "shouter.json").read_text())
    band = (0, max(0, feet - 120), 420, feet + 40)
    rows = []
    for name in ("old drawing", "before", "new"):
        row = ground.copy()
        for spot, way in enumerate(WAYS):
            at = (80 + 130 * spot, feet)
            if name == "old drawing":
                lay(row, options.old / f"{OLD[way]}.png", at, (13, 44))
            elif name == "before":
                man(row, BEFORE / "pictures", way, "walk", 10, at, was)
            else:
                man(row, options.pictures, way, "rant", (5, 38, 5)[spot], at, told)
        row = row.crop(band)
        ImageDraw.Draw(row).text((6, 4), name, fill="white", stroke_width=2, stroke_fill="black")
        rows.append(row)
    sheet = Image.new("RGB", (rows[0].width, sum(row.height + 6 for row in rows) - 6), (38, 36, 42))
    for n, row in enumerate(rows):
        sheet.paste(row.convert("RGB"), (0, n * (row.height + 6)))
    sheet.save(options.out / "old-drawing-before-and-new.png")


if __name__ == "__main__":
    main()
