"""Lays the pictures of the ramps on her steps side by side, each named in words.

    uv run python sheet.py --shots DIR --fronts DIR --out DIR

`--shots` has the six captures of the running game that the README's commands take (`none-on.png`, `none-beside.png`
and so on), `--fronts` the whole fronts `ramps.py --whole` renders (`front_none.png` and so on). OUT gets:

- `in-the-street.png`: the captures as they are on the screen, cut round her steps.
- `close.png`: the steps as the model has them, four times finer than the game draws, and under each the game's own
  pixels as large.
"""

import argparse
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

NAMES = {"none": "steps as now", "middle": "ramp in the middle", "side": "ramp at the side"}
# Where the middle of the steps' foot is on each capture of 1280 by 720.
FEET = {
    "on": {"none": (648, 396), "middle": (648, 394), "side": (593, 411)},
    "beside": {"none": (786, 323), "middle": (783, 323), "side": (791, 323)},
}
STREET = (310, 240, 250, 150)  # what is cut out of a capture, from that point: to the left, up, to the right, down
CLOSE = (180, 342, 180, 28)  # the same of the fine render, where the game has a quarter of it each way
FOOT = (672, 632)  # that point on the fine render
PAPER, INK, GAP, HEAD = "#1a191d", "#e8e2d6", 12, 40


def cut(picture, at, box):
    (x, y), (left, up, right, down) = at, box
    return picture.crop((x - left, y - up, x + right, y + down))


def grid(rows, heads):
    """Rows of pictures of one size, the names over the first."""
    wide, high = rows[0][1][0].size
    lines = [HEAD if name else GAP for name, _ in rows]
    sheet = Image.new("RGB", (3 * wide + 4 * GAP, 2 * HEAD + sum(lines) + len(rows) * high), PAPER)
    draw, big, small = ImageDraw.Draw(sheet), *(ImageFont.truetype("DejaVuSans.ttf", size) for size in (24, 18))
    for k, head in enumerate(heads):
        draw.text((GAP + k * (wide + GAP) + wide / 2, HEAD / 2 + 6), head, INK, big, "mm")
    y = HEAD
    for (name, pictures), line in zip(rows, lines, strict=True):
        draw.text((GAP, y + line / 2 + 4), name, INK, small, "lm")
        y += line
        for k, one in enumerate(pictures):
            sheet.paste(one, (GAP + k * (wide + GAP), y))
        y += high
    return sheet.crop((0, 0, sheet.width, y + GAP))


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    for name in ("shots", "fronts", "out"):
        parser.add_argument(f"--{name}", type=Path, required=True)
    options = parser.parse_args()
    shot = {
        (kind, where): Image.open(options.shots / f"{kind}-{where}.png").convert("RGB")
        for kind in NAMES
        for where in FEET
    }
    street = [
        (name, [cut(shot[kind, where], FEET[where][kind], STREET) for kind in NAMES])
        for name, where in (("She pushes the stroller up", "on"), ("She stands beside them", "beside"))
    ]
    grid(street, NAMES.values()).save(options.out / "in-the-street.png", optimize=True)
    fine = [cut(Image.open(options.fronts / f"front_{k}.png").convert("RGB"), FOOT, CLOSE) for k in NAMES]
    half = tuple(side // 2 for side in CLOSE)
    own = [cut(shot[k, "beside"], FEET["beside"][k], half) for k in NAMES]
    own = [one.resize(fine[0].size, Image.Resampling.NEAREST) for one in own]
    close = [("The model, four times finer than the game draws it", fine), ("The game's own pixels, as large", own)]
    grid(close, NAMES.values()).save(options.out / "close.png", optimize=True)


if __name__ == "__main__":
    main()
