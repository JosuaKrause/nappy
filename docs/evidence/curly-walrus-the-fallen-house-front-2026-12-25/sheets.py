"""Puts the probe's captures together into the pictures of this record.

    uv run python sheets.py --shots DIR --out DIR --take NAME ... --as FILE [--say WORDS ...] [--cut LEFT TOP WIDE HIGH]

A NAME is a capture of `tests/probes/curly_walrus_the_fallen_house_front_shots.gd` without its `-upper` and `-lower`; the two are laid over
each other where they show the same ground. Several names stand side by side, each under its words. `--cut` is in pixels of the screen, as
large as they are shown.
"""

import argparse
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[3]
PAGE, INK = (38, 36, 42), (236, 232, 224)
STEP = 360  # how much further down the lower capture is, on the screen


def whole(shots, name):
    """The two captures of a place as one picture."""
    upper, lower = (Image.open(shots / f"{name}-{part}.png").convert("RGB") for part in ("upper", "lower"))
    both = Image.new("RGB", (upper.width, upper.height + STEP), PAGE)
    both.paste(upper, (0, 0))
    both.paste(lower.crop((0, STEP // 2, lower.width, lower.height)), (0, STEP + STEP // 2))
    return both


def font(size):
    found = sorted((ROOT / "assets").rglob("*.ttf"))
    return ImageFont.truetype(str(found[0]), size) if found else ImageFont.load_default(size)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--shots", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--take", nargs="+", required=True)
    parser.add_argument("--as", dest="named", required=True)
    parser.add_argument("--say", nargs="*", default=[])
    parser.add_argument("--cut", nargs=4, type=int, default=(140, 0, 1000, 1080))
    parser.add_argument("--quality", type=int, default=86)
    parser.add_argument("--times", type=int, default=1, help="how many times as large as on the screen")
    options = parser.parse_args()
    left, top, wide, high = options.cut
    head, gap = 28 if options.say else 0, 10
    sheet = Image.new("RGB", (len(options.take) * (wide + gap) - gap, high + head), PAGE)
    draw = ImageDraw.Draw(sheet)
    for n, name in enumerate(options.take):
        x = n * (wide + gap)
        sheet.paste(whole(options.shots, name).crop((left, top, left + wide, top + high)), (x, head))
        if n < len(options.say):
            draw.text((x + 6, 5), options.say[n], INK, font(15))
    sheet = sheet.resize((sheet.width * options.times, sheet.height * options.times), Image.Resampling.NEAREST)
    sheet.save(options.out / options.named, quality=options.quality, method=6)


if __name__ == "__main__":
    main()
