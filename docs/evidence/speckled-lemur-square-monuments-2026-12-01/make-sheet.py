"""Builds the review pictures of the quiet square's statue and fountain.

Usage: uv run python make-sheet.py RENDERS OUT_DIR

RENDERS holds tools/svg-preview.sh's raw renders at scales 1 and 3 of art/props/statue.svg,
art/props/fountain.svg, art/props/tree_a.svg and art/tiles/quiet_square.svg. OUT_DIR receives
options.png (the two drawings lettered A and B on the square's own paving at 3x, a park tree for
scale, and the same at native size below) and footing.png (the same 3x row with the footing traced:
the 26px circle her body is stopped by and the two by two tiles the map records as solid).
"""

import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

SCALE = 3
TILE = 32 * SCALE
FOOTING_RADIUS = 26
CENTRE_ABOVE_FOOT = 28


def paving(width: int, height: int, tile: Image.Image) -> Image.Image:
    sheet = Image.new("RGBA", (width, height))
    for y in range(0, height, tile.height):
        for x in range(0, width, tile.width):
            sheet.paste(tile, (x, y))
    return sheet


def stand(sheet: Image.Image, picture: Image.Image, centre_x: int, foot_y: int) -> None:
    sheet.alpha_composite(picture, (centre_x - picture.width // 2, foot_y - picture.height))


def row(renders: Path, scale: int, centres: list[int], foot_y: int, width: int,
        height: int) -> Image.Image:
    tile = Image.open(renders / f"quiet_square@{scale}x.png").convert("RGBA")
    sheet = paving(width, height, tile)
    for name, centre in zip(["statue", "fountain", "tree_a"], centres, strict=True):
        stand(sheet, Image.open(renders / f"{name}@{scale}x.png").convert("RGBA"), centre, foot_y)
    return sheet


def main() -> None:
    renders, out = Path(sys.argv[1]), Path(sys.argv[2])
    font = ImageFont.load_default(size=22)
    small = ImageFont.load_default(size=16)
    # Both footing centres stand on a tile corner, as a square's centre does.
    centres = [2 * TILE, 5 * TILE, 7 * TILE]
    footing_y = 3 * TILE
    foot_y = footing_y + CENTRE_ABOVE_FOOT * SCALE
    big = row(renders, SCALE, centres, foot_y, 8 * TILE, foot_y + 36)
    native = row(renders, 1, [c // SCALE for c in centres], 104, 8 * TILE, 112)

    options = Image.new("RGBA", (big.width, 44 + big.height + 30 + native.height), "#2b2a30")
    draw = ImageDraw.Draw(options)
    draw.text((centres[0], 22), "A: statue", font=font, fill="white", anchor="mm")
    draw.text((centres[1], 22), "B: fountain", font=font, fill="white", anchor="mm")
    draw.text((centres[2], 22), "park tree, for scale", font=small, fill="#c8c8c8", anchor="mm")
    options.alpha_composite(big, (0, 44))
    draw.text((8, 44 + big.height + 6), "the same at native size", font=small, fill="#c8c8c8")
    options.alpha_composite(native, (0, 44 + big.height + 30))
    options.convert("RGB").save(out / "options.png")

    footing = big.copy()
    draw = ImageDraw.Draw(footing)
    for centre in centres[:2]:
        r = FOOTING_RADIUS * SCALE
        draw.rectangle((centre - TILE, footing_y - TILE, centre + TILE, footing_y + TILE),
                       outline="#ffd23f", width=2)
        draw.line((centre, footing_y - TILE, centre, footing_y + TILE), fill="#ffd23f", width=1)
        draw.line((centre - TILE, footing_y, centre + TILE, footing_y), fill="#ffd23f", width=1)
        draw.ellipse((centre - r, footing_y - r, centre + r, footing_y + r), outline="#ff3b6b",
                     width=3)
    draw.text((8, 8), "red: the 26px circle that stops her; yellow: the 2x2 tiles the map records",
              font=small, fill="white")
    footing.convert("RGB").save(out / "footing.png")


if __name__ == "__main__":
    main()
