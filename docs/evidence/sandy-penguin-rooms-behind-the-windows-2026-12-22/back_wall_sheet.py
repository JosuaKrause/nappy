"""Puts the rooms of `proper_rooms.py` beside what they were before their back walls were worked on: each room with its front
wall taken away, its window lit and dark before and after, large and at the game's size, and a front of three floors
under them. `--higher` makes a second sheet instead: that front beside one whose upper floor is looked into by another angle.

    uv run python docs/evidence/sandy-penguin-rooms-behind-the-windows-2026-12-22/back_wall_sheet.py \
        --before DIR --rooms DIR --out FILE [--higher DIR]
"""

import argparse
import json
from pathlib import Path

import sheet
from PIL import Image, ImageDraw, ImageFont
from proper_sheet import HIGH, WIDE, window
from sheet import INK, PAPER, Pictures, enlarged

ROOMS = {
    "kitchen": "Kitchen, the ceiling lamp on",
    "bathroom": "Bathroom, the lamp over the mirror on; the lower sash is frosted",
    "living": "Living room, the television on and no lamp",
    "bedroom": "Bedroom, one bedside lamp on",
}
# One home a floor, from the west; the middle column is the house's door and the stairs over it. Rooms with two windows
# have both.
COLUMNS = ("living", "living_other", None, "kitchen", "bathroom", "bedroom_other", "bedroom")
LIT = {(3, 0), (0, 1), (1, 1), (4, 1), (6, 1), (3, 2), (4, 2), (5, 2), (6, 2)}
SHARE, TIMES, STEP = 0.72, 4, 196


def front(pictures):
    sheet.FRONT = [[None, "drawn", "drawn"] if name is None else [name] * sheet.FLOORS for name in COLUMNS]
    return sheet.front(pictures, LIT)


def row(name, title, before, after, folder):
    room = Image.open(folder / f"room_{name}.png").convert("RGBA")
    room = room.resize((round(WIDE * SHARE), round(HIGH * SHARE)), Image.Resampling.LANCZOS)
    _left, over, _right, under = room.getbbox()
    room = room.crop((0, over, room.width, under))
    start = room.width + 30
    made = Image.new("RGBA", (start + 6 * STEP + 38, max(room.height + 60, 380)), PAPER)
    draw, font, small = ImageDraw.Draw(made), ImageFont.load_default(20), ImageFont.load_default(16)
    draw.text((16, 10), title, fill=INK, font=font)
    made.alpha_composite(room, (10, 44))
    corners = [
        (10 + x * room.width, 44 + y * round(HIGH * SHARE) - over)
        for x, y in json.loads((folder / f"room_{name}.json").read_text())
    ]
    for a, b in zip(corners, corners[1:] + corners[:1], strict=True):
        draw.line((a, b), fill=(255, 255, 255, 255), width=5)
        draw.line((a, b), fill=INK, width=2)
    shown = [
        (f"{light}, {words}", window(pictures, f"window_{light}_{name}"))
        for light in ("lit", "dark")
        for pictures, words in ((before, "before"), (after, "now"))
    ]
    if (folder / f"window_lit_{name}_other.png").exists():
        for light in ("lit", "dark"):
            shown.append((f"other window, {light}", window(after, f"window_{light}_{name}_other")))
    for k, (words, picture) in enumerate(shown):
        x = start + k * STEP + k // 2 * 14
        draw.text((x, 44), words, fill=INK, font=small)
        made.paste(enlarged(picture, TIMES), (x, 68))
        made.paste(picture, (x, 68 + 56 * TIMES + 10))
    return made


class Raised(Pictures):
    """The pictures of a front whose upper floor has those of another folder."""

    def __init__(self, rooms, higher):
        super().__init__(rooms)
        self.higher = Pictures(higher)

    def front(self):
        made, other = front(self), front(self.higher)
        upper = (0, 0, made.width, 14 + sheet.BAY)
        made.paste(other.crop(upper), upper[:2])
        return made


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--before", type=Path, required=True, help="the windows as they were, by the same names")
    parser.add_argument("--rooms", type=Path, required=True, help="the folder with the pictures of proper_rooms.py")
    parser.add_argument("--higher", type=Path, help="the windows of the upper floor, by another angle")
    parser.add_argument("--out", type=Path, required=True, help="the sheet's file")
    options = parser.parse_args()
    before, after = Pictures(options.before), Pictures(options.rooms)
    font = ImageFont.load_default(20)
    if options.higher:
        fronts = (
            ("Every floor looked into by 20 degrees", front(after)),
            ("The upper floor by 10 degrees, the others by 20", Raised(options.rooms, options.higher).front()),
        )
        head, rows = 10, []
    else:
        fronts = (("A front before", front(before)), ("The same front now", front(after)))
        head, rows = 72, [row(name, title, before, after, options.rooms) for name, title in ROOMS.items()]
    wide, high = fronts[0][1].size
    foot = head + sum(made.height for made in rows)
    made = Image.new("RGBA", (4 * wide + 48, foot + 3 * high + 90), PAPER)
    draw = ImageDraw.Draw(made)
    if rows:
        lines = (
            "Left: the whole room, its front wall, curtains and ceiling taken away; the game never draws this. The box is its window.",
            "Right: what one sees through that window by 20 degrees, four times as large and at the game's size.",
        )
        for n, line in enumerate(lines):
            draw.text((16, 10 + 28 * n), line, fill=INK, font=font)
    top = head
    for one in rows:
        made.paste(one, (0, top))
        top += one.height
    for k, (words, picture) in enumerate(fronts):
        draw.text((16 + k * (2 * wide + 16), foot), f"{words}, twice the game's size", fill=INK, font=font)
        made.paste(enlarged(picture, 2), (16 + k * (2 * wide + 16), foot + 28))
        made.paste(picture, (16 + k * (2 * wide + 16), foot + 2 * high + 40))
        draw.text((32 + wide + k * (2 * wide + 16), foot + 2 * high + 40), "at the game's size", fill=INK, font=font)
    made.convert("RGB").save(options.out, optimize=True)


if __name__ == "__main__":
    main()
