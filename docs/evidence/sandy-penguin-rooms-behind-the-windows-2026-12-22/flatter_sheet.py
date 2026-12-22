"""Puts the windows of `flatter.py` beside each other: every room under the game's camera and with a flatter look into it,
lit and dark, and a front of three floors both ways.

    uv run python docs/evidence/sandy-penguin-rooms-behind-the-windows-2026-12-22/flatter_sheet.py --rooms DIR --out FILE
"""

import argparse
from pathlib import Path

import sheet
from PIL import Image, ImageDraw, ImageFont
from proper_sheet import window
from sheet import INK, PAPER, Pictures, enlarged

ROOMS = {"kitchen": "Kitchen", "bathroom": "Bathroom", "living": "Living room, television on", "bedroom": "Bedroom"}
LOOKS = {40: "40 degrees, today", 20: "20 degrees, our pick", 10: "10 degrees"}
# One home a floor, from the west; the middle column is the house's door and the stairs over it. Rooms with two windows
# have both.
COLUMNS = ("living", "living_other", None, "kitchen", "bathroom", "bedroom_other", "bedroom")
LIT = {(3, 0), (0, 1), (1, 1), (4, 1), (3, 2), (5, 2), (6, 2)}


def front(pictures, look):
    sheet.FRONT = [[None, "drawn", "drawn"] if name is None else [f"{name}_{look}"] * sheet.FLOORS for name in COLUMNS]
    return sheet.front(pictures, LIT)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--rooms", type=Path, required=True, help="the folder with the pictures of flatter.py")
    parser.add_argument("--out", type=Path, required=True, help="the sheet's file")
    options = parser.parse_args()
    pictures, fronts = Pictures(options.rooms), {}
    for look in (40, 20):
        fronts[look] = front(pictures, look)
    wide, high = fronts[40].size
    made = Image.new("RGBA", (4 * wide + 50, 86 + 4 * 352 + 3 * high + 130), PAPER)
    draw, font, small = ImageDraw.Draw(made), ImageFont.load_default(20), ImageFont.load_default(16)
    draw.text(
        (16, 10),
        "The same four rooms, nothing in them moved. Only how steeply one looks into them differs.",
        fill=INK,
        font=font,
    )
    draw.text((16, 38), "Wall, frame, sill and bars are under the game's camera everywhere.", fill=INK, font=font)
    for r, (name, title) in enumerate(ROOMS.items()):
        top = 80 + 352 * r
        draw.text((16, top), title, fill=INK, font=font)
        for k, light in enumerate(("lit", "dark")):
            for c, (look, words) in enumerate(LOOKS.items()):
                x, picture = 16 + k * 640 + c * 200, window(pictures, f"window_{light}_{name}_{look}")
                draw.text((x, top + 26), f"{light}, {words}", fill=INK, font=small)
                made.paste(enlarged(picture, 4), (x, top + 48))
                made.paste(picture, (x, top + 276))
    top = 86 + 4 * 352
    for k, look in enumerate((40, 20)):
        draw.text(
            (16 + k * (2 * wide + 16), top), f"A front, {LOOKS[look]}, twice the game's size", fill=INK, font=font
        )
        made.paste(enlarged(fronts[look], 2), (16 + k * (2 * wide + 16), top + 28))
        draw.text((16 + k * (wide + 16), top + 2 * high + 44), f"{LOOKS[look]}, the game's size", fill=INK, font=font)
        made.paste(fronts[look], (16 + k * (wide + 16), top + 2 * high + 72))
    made.convert("RGB").save(options.out, optimize=True)


if __name__ == "__main__":
    main()
