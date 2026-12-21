"""Cuts the rig's screens into the two pictures of this folder.

    uv run python compose.py BEFORE_DIR AFTER_DIR OUT_DIR

BEFORE_DIR and AFTER_DIR hold `posted.png` and `off-1.png` to `off-3.png`, as `rig.gd` saves them.
Each is cropped to the 440 by 560 pixels round the south guard (the rig's camera looks at his
feet at 7 times), and set side by side with a caption.
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw

CROP = (420, 45, 860, 605)
GAP = 10
HEADER = 24


def cell(path: Path) -> Image.Image:
    return Image.open(path).convert("RGB").crop(CROP)


def sheet(rows: list[tuple[str, list[Path]]]) -> Image.Image:
    width = CROP[2] - CROP[0]
    height = CROP[3] - CROP[1]
    columns = max(len(paths) for _, paths in rows)
    out = Image.new("RGB", (columns * width + (columns - 1) * GAP,
                            len(rows) * (height + HEADER) + (len(rows) - 1) * GAP), "white")
    draw = ImageDraw.Draw(out)
    for row, (caption, paths) in enumerate(rows):
        top = row * (height + HEADER + GAP)
        draw.text((4, top + 6), caption, fill="black")
        for column, path in enumerate(paths):
            out.paste(cell(path), (column * (width + GAP), top + HEADER))
    return out


def main() -> None:
    before, after, out = (Path(argument) for argument in sys.argv[1:4])
    out.mkdir(parents=True, exist_ok=True)
    sheet([("before", [before / "posted.png"]), ("after", [after / "posted.png"])]) \
        .save(out / "posted-before-after.png", optimize=True)
    frames = ["posted.png", "off-1.png", "off-2.png", "off-3.png"]
    sheet([("before: posted, then three frames of the guard setting off",
            [before / name for name in frames]),
           ("after: the same frames", [after / name for name in frames])]) \
        .save(out / "setting-off.png", optimize=True)


main()
