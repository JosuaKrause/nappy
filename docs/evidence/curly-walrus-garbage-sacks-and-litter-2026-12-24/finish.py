"""Makes of what `trash.py` rendered the pictures as the game would get them, and the table of their sizes.

    uv run python finish.py --renders DIR --out DIR

- `DIR/trash/<name>.png`: the sacks and heaps as rendered. A piece of litter lies on the ground and is drawn with it, so its small shadow is laid
  under it in the picture itself, at the strength the game gives every shadow (black at 0.22).
- `DIR/long-shadows/<name>.png`: the long shadow of each sack and heap, a white picture whose alpha is the share of a pixel the shadow covers, as
  the others in `art/illustrated/long-shadows/`.
- `DIR/trash.json`: for each its canvas, its ground point and what it covers of the ground; and the shadow's canvas and ground point.
"""

import argparse
import json
import math
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw

FINE = 16
STRENGTH = 0.22


def shade(told, canvas, foot):
    """The shadow on a canvas whose ground point is `foot`: how much of each pixel it covers."""
    big = Image.new("L", (canvas[0] * FINE, canvas[1] * FINE), 0)
    pen = ImageDraw.Draw(big)
    for kind, tone in (("outlines", 255), ("gaps", 0)):
        for loop in told[kind]:
            pen.polygon([((x + foot[0]) * FINE, (y + foot[1]) * FINE) for x, y in loop], fill=tone)
    return big.resize(canvas, Image.Resampling.BOX)


def around(told):
    xs, ys = zip(*(p for loop in told["outlines"] for p in loop), strict=True)
    left, up = math.floor(min(xs)) - 1, math.floor(min(ys)) - 1
    return (math.ceil(max(xs)) + 1 - left, math.ceil(max(ys)) + 1 - up), (-left, -up)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--renders", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    options = parser.parse_args()
    for folder in ("trash", "long-shadows"):
        (options.out / folder).mkdir(parents=True, exist_ok=True)
    table = {}
    for name, told in json.loads((options.renders / "parts.json").read_text()).items():
        picture, foot = Image.open(options.renders / f"{name}.png").convert("RGBA"), told["foot"]
        canvas, at = around(told["shadow"])
        if name.startswith("litter_"):
            left, up = max(0, at[0] - foot[0]), max(0, at[1] - foot[1])
            right = max(0, canvas[0] - at[0] - picture.width + foot[0])
            down = max(0, canvas[1] - at[1] - picture.height + foot[1])
            foot = [foot[0] + left, foot[1] + up]
            under = Image.new("RGBA", (picture.width + left + right, picture.height + up + down))
            under.putalpha(shade(told["shadow"], under.size, foot).point(lambda v: round(v * STRENGTH)))
            under.alpha_composite(picture, (left, up))
            box = under.getchannel("A").getbbox()
            picture, foot = under.crop(box), [foot[0] - box[0], foot[1] - box[1]]
        picture.save(options.out / "trash" / f"{name}.png")
        table[name] = {"canvas": list(picture.size), "anchor": foot, "covers": told["covers"], "high": told["high"]}
        if not name.startswith("litter_"):
            alpha = shade(told["shadow"], canvas, at)
            white = Image.new("L", canvas, 255)
            Image.merge("RGBA", (white, white, white, ImageChops.multiply(alpha, white))).save(options.out / "long-shadows" / f"{name}.png")
            table[name]["shadow"] = {"canvas": list(canvas), "anchor": list(at)}
    (options.out / "trash.json").write_text(json.dumps(table).replace('}, "', '},\n"') + "\n")


if __name__ == "__main__":
    main()
