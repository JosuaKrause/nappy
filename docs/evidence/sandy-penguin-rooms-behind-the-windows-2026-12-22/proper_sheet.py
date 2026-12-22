"""Puts the rooms of `proper_rooms.py` on one sheet: each room with its front wall taken away, and beside it its window
with the lamps on and off, four times as large in hard pixels and at the game's own size.

    uv run python docs/evidence/sandy-penguin-rooms-behind-the-windows-2026-12-22/proper_sheet.py --rooms DIR --out FILE
"""

import argparse
import json
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont
from sheet import INK, PAPER, Pictures, bricks, enlarged

ROOMS = (
    ("kitchen", "Kitchen, the ceiling lamp on", "Seen: the sink, the tiled floor"),
    (
        "bathroom",
        "Bathroom, the lamp over the mirror on; the lower sash is frosted",
        "Seen: the floor, over frosted glass",
    ),
    ("living", "Living room, the television on and no lamp", "Seen: its light on the rug and low table"),
    ("bedroom", "Bedroom, one bedside lamp on", "Seen: the bed across, a strip of rug"),
)
WIDE, HIGH, TIMES = 800, 597, 4


def window(pictures, name):
    wall = bricks(pictures, 46, 56)
    wall.alpha_composite(pictures(name).crop((9, 5, 55, 61)))
    return wall


def row(pictures, folder, name, title, sight):
    room = Image.open(folder / f"room_{name}.png").convert("RGBA").resize((WIDE, HIGH), Image.Resampling.LANCZOS)
    _left, over, _right, under = room.getbbox()
    room = room.crop((0, over, WIDE, under))
    made = Image.new("RGBA", (WIDE + 2 * 200 + 30, room.height + 70), PAPER)
    draw, font, small = ImageDraw.Draw(made), ImageFont.load_default(20), ImageFont.load_default(15)
    made.alpha_composite(room, (10, 40))
    draw.text((16, 10), title, fill=INK, font=font)
    corners = [(10 + x * WIDE, 40 + y * HIGH - over) for x, y in json.loads((folder / f"room_{name}.json").read_text())]
    for a, b in zip(corners, corners[1:] + corners[:1], strict=True):
        draw.line((a, b), fill=(255, 255, 255, 255), width=5)
        draw.line((a, b), fill=INK, width=2)
    draw.text((WIDE + 25, 40), sight, fill=INK, font=small)
    for k, light in enumerate(("lit", "dark")):
        x, small_one = WIDE + 25 + k * 200, window(pictures, f"window_{light}_{name}")
        draw.text((x, 70), light, fill=INK, font=small)
        made.paste(enlarged(small_one, TIMES), (x, 92))
        draw.text((x, 328), "at the game's size", fill=INK, font=small)
        made.paste(small_one, (x, 350))
    return made


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--rooms", type=Path, required=True, help="the folder with the pictures of proper_rooms.py")
    parser.add_argument("--out", type=Path, required=True, help="the sheet's file")
    options = parser.parse_args()
    pictures = Pictures(options.rooms)
    rows = [row(pictures, options.rooms, *room) for room in ROOMS]
    head = 58
    sheet = Image.new("RGBA", (rows[0].width, head + sum(r.height for r in rows)), PAPER)
    draw, font = ImageDraw.Draw(sheet), ImageFont.load_default(16)
    for y, line in (
        (10, "Left: the whole room, its front wall, curtains and ceiling taken away. The game never draws this."),
        (32, "The outlined box is where the window is. Right: what the game's camera sees through it, from above."),
    ):
        draw.text((16, y), line, fill=INK, font=font)
    for n, made in enumerate(rows):
        sheet.paste(made, (0, head + sum(r.height for r in rows[:n])))
    sheet.convert("RGB").save(options.out, optimize=True)


if __name__ == "__main__":
    main()
