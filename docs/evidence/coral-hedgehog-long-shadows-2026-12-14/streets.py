"""One street with the ovals and with the long shadows, from two recordings of the same run.

    uv run python streets.py --before DIR --after DIR --name NAME --out DIR
        [--still N] [--enlarged X Y W H] [--times N] [--part X Y W H] [--frames FIRST LAST]
        [--labels TEXT TEXT]

`--before` and `--after` hold the frames of a recording (`tools/record.sh`, 60 a second), numbered from
`0001.png`. Writes `NAME.png`, one frame of each at the size on screen, one over the other;
`NAME-enlarged.png`, `--enlarged` of each in screen pixels, `--times` as big, in hard pixels;
and with `--frames` `NAME.gif`, `--part` of each side by side at the size on screen, every sixth frame.
"""

import argparse
from pathlib import Path

from PIL import Image, ImageDraw

INK, PAPER, GAP, HEAD = "#2b2320", "#f2eee8", 8, 24
# Every sixth frame of 60 a second.
STEP, FRAME_MS = 6, 100


def part(folder, number, box):
    with Image.open(folder / f"{number:04d}.png") as picture:
        return picture.convert("RGB").crop(box)


def sheet(pictures, labels, stacked):
    width, height = pictures[0].size
    count = len(pictures)
    size = (width, (height + HEAD) * count) if stacked else (width * count + GAP * (count - 1), height + HEAD)
    made = Image.new("RGB", size, PAPER)
    pen = ImageDraw.Draw(made)
    for index, (picture, label) in enumerate(zip(pictures, labels, strict=True)):
        left, top = (0, index * (height + HEAD)) if stacked else (index * (width + GAP), 0)
        made.paste(picture, (left, top + HEAD))
        pen.text((left + 4, top + 4), label, fill=INK, font_size=15)
    return made


def small(picture):
    return picture.quantize(256, dither=Image.Dither.NONE)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--before", type=Path, required=True)
    parser.add_argument("--after", type=Path, required=True)
    parser.add_argument("--name", required=True)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--still", type=int, default=300)
    parser.add_argument("--enlarged", type=int, nargs=4, metavar=("X", "Y", "W", "H"), required=True)
    parser.add_argument("--times", type=int, default=2)
    parser.add_argument("--part", type=int, nargs=4, metavar=("X", "Y", "W", "H"), default=(440, 160, 400, 420))
    parser.add_argument("--frames", type=int, nargs=2, metavar=("FIRST", "LAST"))
    parser.add_argument("--labels", nargs=2, default=("Ovals", "Long shadows"))
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    folders = (options.before, options.after)

    whole = [part(folder, options.still, (0, 0, 1280, 720)) for folder in folders]
    small(sheet(whole, options.labels, stacked=True)).save(options.out / f"{options.name}.png", optimize=True)
    x, y, wide, high = options.enlarged
    size = (wide * options.times, high * options.times)
    pieces = [picture.crop((x, y, x + wide, y + high)) for picture in whole]
    grown = [piece.resize(size, Image.Resampling.NEAREST) for piece in pieces]
    small(sheet(grown, options.labels, stacked=False)).save(options.out / f"{options.name}-enlarged.png", optimize=True)
    if not options.frames:
        return
    x, y, wide, high = options.part
    box = (x, y, x + wide, y + high)
    sheets = [
        sheet([part(folder, number, box) for folder in folders], options.labels, stacked=False)
        for number in range(options.frames[0], options.frames[1], STEP)
    ]
    palette = sheets[0].quantize(64, dither=Image.Dither.NONE)
    flat = [made.quantize(palette=palette, dither=Image.Dither.NONE) for made in sheets]
    path = options.out / f"{options.name}.gif"
    flat[0].save(path, save_all=True, append_images=flat[1:], duration=FRAME_MS, loop=0, optimize=True)
    print(path.name, path.stat().st_size // 1000, "KB", len(sheets), "frames")


if __name__ == "__main__":
    main()
