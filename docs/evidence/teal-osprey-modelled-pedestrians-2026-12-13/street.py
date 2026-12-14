"""The same street before and after, from two captures of the game, each a burst of frames.

    uv run python street.py --bursts BEFORE_DIR AFTER_DIR --out DIR

Writes `street-before.png` and `street-after.png`, one whole frame of each burst, and
`street-walking.gif`, a part of each burst side by side, played at the burst's own pace. All are at the
size on screen, one picture pixel to one screen pixel.
"""

import argparse
import json
from pathlib import Path

from PIL import Image, ImageDraw

INK, PAPER, GAP, HEAD = "#2b2320", "#f2eee8", 8, 22
STILL = 11
WALKING = (850, 60, 1250, 600)
LABELS = ("Before", "After")


def beside(pictures):
    width, height = pictures[0].size
    sheet = Image.new("RGB", (width * 2 + GAP, height + HEAD), PAPER)
    pen = ImageDraw.Draw(sheet)
    for index, (picture, label) in enumerate(zip(pictures, LABELS, strict=True)):
        left = index * (width + GAP)
        sheet.paste(picture, (left, HEAD))
        pen.text((left + 4, 4), label, fill=INK, font_size=14)
    return sheet


def part(path, box):
    with Image.open(path) as picture:
        return picture.convert("RGB").crop(box)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--bursts", type=Path, nargs=2, required=True, metavar="DIR")
    parser.add_argument("--out", type=Path, required=True)
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)

    frames = [sorted(folder.glob("frame-*.png")) for folder in options.bursts]
    for name, burst in zip(("street-before.png", "street-after.png"), frames, strict=True):
        with Image.open(burst[STILL]) as picture:
            picture.convert("RGB").save(options.out / name, optimize=True)
    sheets = [beside([part(path, WALKING) for path in pair]) for pair in zip(*frames, strict=False)]
    palette = sheets[0].quantize(128, dither=Image.Dither.NONE)
    flat = [sheet.quantize(palette=palette, dither=Image.Dither.NONE) for sheet in sheets]
    seconds = json.loads((options.bursts[1] / "burst.json").read_text())["duration_seconds"]
    flat[0].save(
        options.out / "street-walking.gif",
        save_all=True,
        append_images=flat[1:],
        duration=round(seconds * 1000 / len(sheets)),
        loop=0,
        optimize=True,
    )
    for name in ("street-before.png", "street-after.png", "street-walking.gif"):
        print(name, (options.out / name).stat().st_size // 1000, "KB", len(sheets), "frames")


if __name__ == "__main__":
    main()
