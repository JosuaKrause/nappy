"""Lays the baby's cue in three ways side by side, calm and with a warning mark up, before and after.

    uv run python cue.py --calm DIR --before DIR --after DIR --out cue-with-a-mark.webp

Run from the repository root. Each folder holds what `--write-movie f.png` wrote while `cue.gd` drove the walk: `--calm`
without the mark, `--before` and `--after` with `--marked`; the frame numbers and her places on the screen are those
`cue.gd` printed.
"""

import argparse
import sys
from pathlib import Path

from PIL import Image

sys.path.insert(0, "tools")
from evidence_picture import save_still  # noqa: E402

# Frame and her feet on the screen, for south, south-south-east and south-east.
SHOTS = [(61, 640, 306), (103, 613, 287), (145, 545, 284)]
LEFT, TOP, WIDE, HIGH, GAP = 130, 180, 260, 230, 6


def main() -> None:
    parser = argparse.ArgumentParser(prog="cue.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--calm", type=Path, required=True)
    parser.add_argument("--before", type=Path, required=True)
    parser.add_argument("--after", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    options = parser.parse_args()
    rows = [options.calm, options.before, options.after]
    sheet = Image.new("RGB", (3 * WIDE + 2 * GAP, 3 * HIGH + 2 * GAP), (255, 255, 255))
    for row, folder in enumerate(rows):
        for column, (frame, x, y) in enumerate(SHOTS):
            with Image.open(folder / f"f{frame:08d}.png") as picture:
                cell = picture.convert("RGB").crop((x - LEFT, y - TOP, x - LEFT + WIDE, y - TOP + HIGH))
            sheet.paste(cell, (column * (WIDE + GAP), row * (HIGH + GAP)))
    save_still(sheet, options.out)


if __name__ == "__main__":
    main()
