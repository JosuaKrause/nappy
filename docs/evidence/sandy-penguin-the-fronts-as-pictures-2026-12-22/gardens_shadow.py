"""Draws the shadow of her two front gardens as a picture, from the outlines `make_front.py` writes.

    uv run python gardens_shadow.py --front DIR/front.json --out DIR

The outlines are the ones of `sandy-penguin-the-ground-2026-12-19/make_front.py`: its models pressed flat by the game's
sun, in pixels from the ground point of the western garden. The picture is made as the long shadows are
(`art/illustrated/long-shadows/`): sixteen points to a pixel each way, the share of a pixel the shadow covers as the
alpha of a white picture. DIR gets `her_gardens_shadow.png` and `shadow.json`, the ground point on it.
"""

import argparse
import json
import math
from pathlib import Path

from PIL import Image, ImageDraw

FINE = 16


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--front", type=Path, required=True, help="the front.json make_front.py wrote")
    parser.add_argument("--out", type=Path, required=True, help="the folder the picture goes to")
    options = parser.parse_args()
    shadow = json.loads(options.front.read_text())["shadow"]
    points = [point for outline in shadow["outlines"] for point in outline]
    west, north = (math.floor(min(point[k] for point in points)) for k in (0, 1))
    east, south = (math.ceil(max(point[k] for point in points)) for k in (0, 1))
    size = (east - west, south - north)
    fine = Image.new("L", (size[0] * FINE, size[1] * FINE), 0)
    draw = ImageDraw.Draw(fine)
    for outlines, tone in ((shadow["outlines"], 255), (shadow["gaps"], 0)):
        for outline in outlines:
            if len(outline) > 2:
                draw.polygon([((x - west) * FINE, (y - north) * FINE) for x, y in outline], fill=tone)
    made = Image.new("RGBA", size, (255, 255, 255, 0))
    made.putalpha(fine.resize(size, Image.Resampling.BOX))
    options.out.mkdir(parents=True, exist_ok=True)
    made.save(options.out / "her_gardens_shadow.png")
    (options.out / "shadow.json").write_text(json.dumps({"her_gardens_shadow": [-west, -north]}) + "\n")


if __name__ == "__main__":
    main()
