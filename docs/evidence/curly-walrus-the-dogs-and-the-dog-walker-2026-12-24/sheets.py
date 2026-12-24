"""Puts the captures of `street.gd` together into the pictures and clips of this record.

    uv run python sheets.py --shots DIR --out DIR [NAME ...]

Every picture is the running game's own screen, cut out, and beneath it or beside it the same pixels three times as large. A
clip has a picture every 50 ms, as fast as the game moves; one called `slow` shows the same pictures three times as slowly.
"""

import argparse
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[3]
PAGE, INK = (38, 36, 42), (236, 232, 224)
# What is kept of a capture, in the screen's pixels: the street at the game's size, and what is shown three times as large.
STILLS = {"all": ((590, 160, 1110, 440), (716, 304, 1086, 440))}
CLIPS = {}


def font(size):
    found = sorted((ROOT / "assets").rglob("*.ttf"))
    return ImageFont.truetype(str(found[0]), size) if found else ImageFont.load_default(size)


def large(picture, box, times=3):
    cut = picture.crop(box)
    return cut.resize((cut.width * times, cut.height * times), Image.Resampling.NEAREST)


def still(shots, out, name):
    street, near = STILLS[name]
    picture = Image.open(shots / f"{name}-0000.png").convert("RGB")
    above, below = picture.crop(street), large(picture, near)
    made = Image.new("RGB", (max(above.width, below.width), above.height + below.height + 56), PAGE)
    draw = ImageDraw.Draw(made)
    draw.text((6, 5), "As large as in the game", INK, font(16))
    made.paste(above, (0, 28))
    draw.text((6, above.height + 33), "Three times as large", INK, font(16))
    made.paste(below, (0, above.height + 56))
    path = out / f"dogs-{name}.png"
    made.save(path, optimize=True)
    print(path.name, made.size, path.stat().st_size, "bytes")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--shots", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("names", nargs="*")
    options = parser.parse_args()
    for name in options.names or [*STILLS, *CLIPS]:
        if name in STILLS:
            still(options.shots, options.out, name)


if __name__ == "__main__":
    main()
