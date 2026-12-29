"""Lays captures of the running game (`in_the_game.gd` of the first version, `STAND=1`) out as rows of the four forms of a roadblock.

    uv run python sheet.py --out NAME.webp "A: words=DIR" "B: words=DIR" ... [--scale 0.5]
"""

import argparse
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[3]
FORMS = (("closing_roadblock-up", "shuts its street"), ("roadblock-up", "leaves the right sidewalk free"),
         ("closing_roadblock-across", "shuts its street"), ("roadblock-across", "leaves a sidewalk free"))  # fmt: skip
WIDE, HIGH, HEAD, GAP = 610, 440, 28, 8


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--scale", type=float, default=1.0)
    parser.add_argument("rows", nargs="+")
    options = parser.parse_args()
    sheet = Image.new("RGB", (4 * (WIDE + GAP) - GAP, len(options.rows) * (HIGH + HEAD + GAP)), (38, 36, 42))
    draw, font = ImageDraw.Draw(sheet), ImageFont.load_default(16)
    for r, row in enumerate(options.rows):
        says, folder = row.rsplit("=", 1)
        y = r * (HIGH + HEAD + GAP)
        for c, (form, what) in enumerate(FORMS):
            picture = Image.open(Path(folder) / f"stand-{form}.png").convert("RGB")
            across = form.endswith("across")  # there she stands left of the row, which is what is shown
            x = c * (WIDE + GAP)
            left, top = (picture.width - WIDE) // 2 + (150 if across else 0), 60 if across else 0
            sheet.paste(picture.crop((left, top, left + WIDE, top + HIGH)), (x, y + HEAD))
            draw.text((x + 6, y + 4), f"{says}: {what}" if c == 0 else what, (236, 232, 224), font)
    if options.scale != 1.0:
        sheet = sheet.resize((round(sheet.width * options.scale), round(sheet.height * options.scale)), Image.Resampling.BOX)
    sheet.save(options.out, quality=88, method=6)
    print(options.out.name, sheet.size, f"{options.out.stat().st_size / 1000:.0f} KB")


if __name__ == "__main__":
    main()
