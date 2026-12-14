"""Lays out the rendered parts and the car put together from them, and measures the split.

    uv run python sheet.py --parts DIR --trial-parts DIR --trial DIR --out DIR

Run from the repository root. `--parts` holds the parts as `parts.py` writes them, `--trial-parts`
the same from `parts.py --style trial`, and `--trial` is the trial's evidence folder. It writes
`sheet.png` into `--out` and prints how far the trial-style parts, put together in the trial's
paint, are from the trial's own pictures, and whether a lifted body uncovers the road.
"""

import argparse
import re
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

VIEWS = ["side", "front_diagonal", "front", "back_diagonal", "back"]
PARTS = ["body", "trim", "wheels"]
# The direction a car heads in, its view and whether that is mirrored (`CarLook.VIEW_BY_SECTOR`).
DIRECTIONS = [
    ("east", "side", False),
    ("south-east", "front_diagonal", False),
    ("south", "front", False),
    ("south-west", "front_diagonal", True),
    ("west", "side", True),
    ("north-west", "back_diagonal", True),
    ("north", "back", False),
    ("north-east", "back_diagonal", False),
]
TRIAL_PAINT = "8a6f60"
ROAD, PAGE, INK = "#4a474c", "#f2efe9", "#1c1a1e"
CELL, TIMES = (56, 50), 3


def paints():
    """The game's six, read from `Palette.CAR_PAINT`."""
    text = Path("src/palette.gd").read_text(encoding="utf-8")
    return re.findall(r'Color\("([0-9a-f]{6})"\)', text.split("const CAR_PAINT")[1].split("]\n")[0])


def part(folder, view, name):
    return Image.open(folder / f"car_{view}_{name}.png").convert("RGBA")


def tinted(picture, code):
    """The picture multiplied by a paint, as the game's `modulate` does."""
    *channels, alpha = picture.split()
    shares = [int(code[i : i + 2], 16) for i in (0, 2, 4)]
    toned = [c.point([round(v * s / 255) for v in range(256)]) for c, s in zip(channels, shares, strict=True)]
    return Image.merge("RGBA", [*toned, alpha])


def car(folder, view, paint, lift=0):
    """The car as `CarLook.draw_body()` draws it, its body and trim `lift` pixels up."""
    made = Image.new("RGBA", part(folder, view, "body").size)
    for name in PARTS:
        picture = part(folder, view, name)
        if name == "body":
            picture = tinted(picture, paint)
        made.alpha_composite(picture, (0, 0), (0, 0 if name == "wheels" else lift))
    return made


def distance(ours, theirs):
    """The largest difference of each pixel, in 255ths, its color weighted by its alpha."""
    apart = []
    for mine, other in zip(ours.get_flattened_data(), theirs.get_flattened_data(), strict=True):
        pairs = [(mine[i] * mine[3] / 255, other[i] * other[3] / 255) for i in range(3)]
        apart.append(max(abs(a - b) for a, b in [*pairs, (mine[3], other[3])]))
    return apart


def open_to_the_road(picture):
    """The share of road showing through the pixel that shows most of it, with the car solid within
    two pixels above it and below it."""
    alpha = picture.getchannel("A")
    most = 0
    for x in range(alpha.width):
        column = [alpha.getpixel((x, y)) for y in range(alpha.height)]
        for y, here in enumerate(column):
            if 255 in column[max(0, y - 2) : y] and 255 in column[y + 1 : y + 3]:
                most = max(most, 255 - here)
    return most / 255


def sheet(parts_folder):
    width = 170 + 8 * CELL[0] * TIMES + 20
    rows = len(PARTS) + 2
    page = Image.new("RGB", (width, 2 * 60 + 22 + (rows + len(paints())) * CELL[1] * TIMES + 60), PAGE)
    pen = ImageDraw.Draw(page)
    title, label = ImageFont.load_default(26), ImageFont.load_default(18)

    def row(top, name, cars):
        pen.text((14, top + CELL[1] * TIMES // 2), name, font=label, fill=INK, anchor="lm")
        strip = Image.new("RGBA", (len(cars) * CELL[0], CELL[1]), ROAD)
        for column, picture in enumerate(cars):
            at = (column * CELL[0] + (CELL[0] - picture.width) // 2, CELL[1] - 2 - picture.height)
            strip.alpha_composite(picture, at)
        big = strip.resize((strip.width * TIMES, strip.height * TIMES), Image.Resampling.NEAREST)
        page.paste(big.convert("RGB"), (170, top))

    top = 14
    pen.text((14, top), "The three parts of each view, and the car put together from them", font=title, fill=INK)
    top += 46
    for name in PARTS:
        row(top, name, [part(parts_folder, view, name) for view in VIEWS])
        top += CELL[1] * TIMES
    for name, lift in (("at rest", 0), ("lifted a pixel", 1)):
        row(top, name, [car(parts_folder, view, TRIAL_PAINT, lift) for view in VIEWS])
        top += CELL[1] * TIMES
    for column, view in enumerate(VIEWS):
        middle = 170 + (column + 0.5) * CELL[0] * TIMES
        pen.text((middle, top + 8), view.replace("_", " "), font=label, fill=INK, anchor="mt")
    top += 46
    pen.text((14, top), "The six paints in the eight directions", font=title, fill=INK)
    top += 46
    for paint in paints():
        cars = []
        for _name, view, mirrored in DIRECTIONS:
            picture = car(parts_folder, view, paint)
            cars.append(picture.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if mirrored else picture)
        row(top, paint, cars)
        top += CELL[1] * TIMES
    for column, (name, _view, _mirrored) in enumerate(DIRECTIONS):
        pen.text((170 + (column + 0.5) * CELL[0] * TIMES, top + 8), name, font=label, fill=INK, anchor="mt")
    return page.crop((0, 0, width, top + 36))


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--parts", type=Path, required=True, help="the parts parts.py wrote")
    parser.add_argument("--trial-parts", type=Path, required=True, help="the parts in the trial's style")
    parser.add_argument("--trial", type=Path, required=True, help="the trial's evidence folder")
    parser.add_argument("--out", type=Path, required=True, help="the folder sheet.png goes to")
    options = parser.parse_args()
    for view in VIEWS:
        theirs = Image.open(options.trial / f"car_{view}.png").convert("RGBA")
        apart = distance(car(options.trial_parts, view, TRIAL_PAINT), theirs)
        most, mean = max(apart), sum(apart) / len(apart)
        rest, lifted = (open_to_the_road(car(options.parts, view, TRIAL_PAINT, lift)) for lift in (0, 1))
        print(f"{view}: at most {most:.1f} and on average {mean:.2f} of 255 from the trial's picture; ", end="")
        print(f"the road shows through a pixel inside the car by at most {rest:.0%} at rest, {lifted:.0%} lifted")
    options.out.mkdir(parents=True, exist_ok=True)
    sheet(options.parts).save(options.out / "sheet.png", optimize=True)


if __name__ == "__main__":
    main()
