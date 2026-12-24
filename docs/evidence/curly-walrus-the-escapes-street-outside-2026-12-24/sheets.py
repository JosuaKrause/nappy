"""Puts the captures of `shots.gd` together: she beside each thing as large as on the screen, and each once three times as large.

    uv run python sheets.py --shots DIR --out DIR [--only NAME ...]
"""

import argparse
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[3]
PAGE, INK = (38, 36, 42), (236, 232, 224)
SAYS = {
    "across-upper": "street across, she is on the upper sidewalk", "across-lower": "street across, she is on the lower sidewalk",
    "up": "street up, she comes from below", "up-from-above": "street up, she comes from above",
}  # fmt: skip
WHOLE = (160, 0, 1120, 720)
# The sheets: the captures side by side, and the part of the screen each shows.
SHEETS = {
    "craters-shut-the-street-across": (("craters-across-upper", "craters-across-lower"), WHOLE),
    "craters-shut-the-street-up": (("craters-up", "craters-up-from-above"), WHOLE),
    "crater-in-one-lane": (("lane_crater_dry-up", "lane_crater_wet-up"), (240, 60, 880, 480)),
    "barricade-street-across": (("barricade-across-upper", "barricade-across-lower"), WHOLE),
    "barricade-street-up": (("barricade-up", "barricade-up-from-above"), WHOLE),
    "collapsed-house-street-across": (("collapsed-across-upper", "collapsed-across-lower"), WHOLE),
    "collapsed-house-street-up": (("collapsed-up", "collapsed-up-from-above"), WHOLE),
}
CLOSE = {
    "crater-in-one-lane-close": ("lane_crater_dry-up", (400, 150, 700, 380)), "craters-close-street-up": ("craters-up", (140, 0, 760, 380)),
    "craters-close-street-across": ("craters-across-lower", (560, 0, 1120, 440)),
    "barricade-close-street-up": ("barricade-up", (140, 60, 760, 420)), "barricade-close-street-across": ("barricade-across-upper", (560, 180, 1000, 720)),
    "collapsed-house-close-street-across": ("collapsed-across-upper", (560, 0, 1120, 460)), "collapsed-house-close-street-up": ("collapsed-up", (420, 0, 1060, 400)),
}  # fmt: skip


def font(size):
    found = sorted((ROOT / "assets").rglob("*.ttf"))
    return ImageFont.truetype(str(found[0]), size) if found else ImageFont.load_default(size)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--shots", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--only", nargs="*")
    options = parser.parse_args()

    def shot(name, box):
        return Image.open(options.shots / f"{name}.png").convert("RGB").crop(box)

    for name, (shown, box) in SHEETS.items():
        if options.only and name not in options.only:
            continue
        gap, head, wide, high = 10, 26, box[2] - box[0], box[3] - box[1]
        sheet = Image.new("RGB", (len(shown) * (wide + gap) - gap, high + head), PAGE)
        draw = ImageDraw.Draw(sheet)
        for n, taken in enumerate(shown):
            says = SAYS[taken.split("-", 1)[1]]
            if "lane" in taken:
                says = "a cable torn out of the wall" if "dry" in taken else "a pipe torn off, and its water"
            draw.text((n * (wide + gap) + 6, 4), says, INK, font(15))
            sheet.paste(shot(taken, box), (n * (wide + gap), head))
        sheet.save(options.out / f"{name}.webp", quality=90, method=6)
    for name, (taken, box) in CLOSE.items():
        if options.only and name not in options.only:
            continue
        near = shot(taken, box)
        near.resize((near.width * 3, near.height * 3), Image.Resampling.NEAREST).save(options.out / f"{name}.webp", quality=85, method=6)


if __name__ == "__main__":
    main()
