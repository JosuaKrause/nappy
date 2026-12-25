"""Puts captures of `in_the_game.gd` together: side by side into one picture, or one after the other into a clip of 50 ms a picture.

    uv run python sheets.py CAPTURE.png ... --out NAME.webp --box 340 100 940 560 [--says "left" "right"] [--clip] [--scale 3]
"""

import argparse
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[3]
PAGE, INK, GAP, HEAD = (38, 36, 42), (236, 232, 224), 10, 26


def side_by_side(pictures, says):
    wide = sum(picture.width + GAP for picture in pictures) - GAP
    sheet = Image.new("RGB", (wide, max(picture.height for picture in pictures) + (HEAD if says else 0)), PAGE)
    draw, x = ImageDraw.Draw(sheet), 0
    found = sorted((ROOT / "assets").rglob("*.ttf"))
    font = ImageFont.truetype(str(found[0]), 15) if found else ImageFont.load_default(15)
    for n, picture in enumerate(pictures):
        if says:
            draw.text((x + 6, 4), says[n], INK, font)
        sheet.paste(picture, (x, HEAD if says else 0))
        x += picture.width + GAP
    return sheet


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--box", type=int, nargs="+", required=True, help="the part of each capture: left, top, right, bottom; or four for each")
    parser.add_argument("--says", nargs="*", default=[], help="a line over each picture")
    parser.add_argument("--clip", action="store_true", help="a clip and no sheet")
    parser.add_argument("--scale", type=int, default=1)
    parser.add_argument("--quality", type=int, default=80)
    parser.add_argument("captures", type=Path, nargs="+")
    options = parser.parse_args()
    boxes = [options.box[n : n + 4] for n in range(0, len(options.box), 4)]
    shown = []
    for n, path in enumerate(options.captures):
        part = Image.open(path).convert("RGB").crop(boxes[n % len(boxes)])
        shown.append(part.resize((part.width * options.scale, part.height * options.scale), Image.Resampling.NEAREST))
    if options.clip:
        shown[0].save(options.out, save_all=True, append_images=shown[1:], duration=50, loop=0, quality=options.quality, method=4)
    else:
        side_by_side(shown, options.says).save(options.out, quality=90, method=6)
    print(options.out.name, shown[0].size, len(shown), f"{options.out.stat().st_size / 1000:.0f} KB")


if __name__ == "__main__":
    main()
