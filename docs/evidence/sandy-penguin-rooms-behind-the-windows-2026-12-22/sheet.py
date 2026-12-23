"""Puts the rooms together for a person to look at: every room opened and through each of its windows, and a row of two houses
with other windows and with these.

    uv run python docs/evidence/sandy-penguin-rooms-behind-the-windows-2026-12-22/sheet.py \
        --opened DIR --before DIR --out DIR

`--opened` has what `rooms.py --opened` rendered, `--before` the windows of the family as they were before the rooms. The
windows and the rest of a front are taken from `art/illustrated/house-fronts/`. Everything but the opened rooms is in the
game's own pixels, enlarged in hard ones.
"""

import argparse
import json
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFont

FAMILY = Path(__file__).resolve().parents[3] / "art/illustrated/house-fronts"
BAY, FLOORS, TIMES = 64, 3, 4
PAPER, INK = (241, 238, 231, 255), (40, 36, 44, 255)
COLORS = ((176, 40, 40, 255), (30, 84, 170, 255), (20, 120, 60, 255), (140, 50, 150, 255))
WALLS = ((176, 138, 92), (150, 84, 70))
ROOMS = {
    "kitchen": ("Kitchen, the ceiling lamp on", ("kitchen_door", "kitchen_table", "kitchen_refrigerator", "kitchen_stove")),
    "bathroom": ("Bathroom, the lamp over the mirror on", ("bathroom_door", "bathroom_towels", "bathroom_sink")),
    "living": (
        "Living room, the television on and no lamp",
        ("living_sofa", "living_door", "living_shelves", "living_chest"),
    ),
    "bedroom": (
        "Bedroom, one bedside lamp on",
        ("bedroom_drawers", "bedroom_bed", "bedroom_mirror", "bedroom_pillows"),
    ),
}
# Two houses of two homes a floor beside the door and its stairs, the eastern home the western one the other way round. From
# the west by column, and in a column from the ground floor up: what one sees now, and what stood there before.
WEST = (
    (("living_sofa", "living_shelves", "bedroom_drawers"), ("lit_lamp", "dark_plant", "lit_books")),
    (("living_door", "living_chest", "bedroom_bed"), ("lit_lamp", "dark_plant", "dark_flowers")),
    (("kitchen_door", "kitchen_stove", "kitchen_table"), ("lit_kitchen", "lit_kitchen", "dark_plant")),
)
SECOND = (
    (("bedroom_mirror", "living_sofa", "bedroom_drawers"), ("dark_plant", "lit_lamp", "lit_books")),
    (("bedroom_pillows", "living_door", "bedroom_bed"), ("lit_books", "lit_lamp", "dark_flowers")),
    (("bathroom_door", "bathroom_sink", "bathroom_towels"), ("dark_drawn", "lit_blind", "dark_plant")),
    (("kitchen_refrigerator", "kitchen_table", "kitchen_stove"), ("lit_books", "dark_flowers", "lit_kitchen")),
)
# Whose lamps are off now, as (house, column, floor); a room's two windows go together.
DARK = {(0, 0, 1), (0, 1, 1), (0, 2, 2), (0, 4, 0), (0, 5, 2), (0, 6, 2), (1, 0, 0), (1, 1, 0), (1, 2, 2), (1, 3, 1),
        (1, 5, 0), (1, 7, 2), (1, 8, 2), (1, 6, 1)}  # fmt: skip


class Pictures:
    def __init__(self, *folders):
        self.folders, self.kept = folders, {}

    def __call__(self, name):
        if name not in self.kept:
            path = next(folder / f"{name}.png" for folder in self.folders if (folder / f"{name}.png").exists())
            self.kept[name] = Image.open(path).convert("RGBA")
        return self.kept[name]


def bricks(pictures, wide, high, color=WALLS[0]):
    made, tile = Image.new("RGBA", (wide, high)), pictures("bricks")
    for x in range(0, wide, tile.width):
        for y in range(high - tile.height, -tile.height, -tile.height):
            made.paste(tile, (x, y))
    return ImageChops.multiply(made, Image.new("RGBA", made.size, (*color, 255)))


def enlarged(picture, times):
    return picture.resize((picture.width * times, picture.height * times), Image.Resampling.NEAREST)


def window(pictures, name):
    wall = bricks(pictures, 46, 56)
    wall.alpha_composite(pictures(name).crop((9, 5, 55, 61)))
    return wall


def room(folder, name, views, wide):
    """The opened room with its windows drawn in, each with its number."""
    picture = Image.open(folder / f"opened_{name}.png").convert("RGBA")
    where = json.loads((folder / f"opened_{name}.json").read_text())
    box, draw, font = picture.getbbox(), ImageDraw.Draw(picture), ImageFont.load_default(54)
    for n, view in enumerate(views):
        spots = [(x * picture.width, y * picture.height) for x, y in where[view]]
        for a, b in zip(spots, spots[1:] + spots[:1], strict=True):
            draw.line((a, b), fill=(255, 255, 255, 255), width=9)
            draw.line((a, b), fill=COLORS[n], width=5)
        x, y = spots[0][0] + 12, spots[0][1] - 66  # its lower west corner
        draw.rectangle((x - 6, y, x + 36, y + 58), fill=(255, 255, 255, 230))
        draw.text((x, y - 2), str(n + 1), fill=COLORS[n], font=font)
    picture = picture.crop(box)
    return picture.resize((wide, round(picture.height * wide / picture.width)), Image.Resampling.LANCZOS)


def rooms_sheet(pictures, folder):
    """A row a room: opened, and what each of its windows shows, lit and dark, large, at the game's size and behind bars."""
    font, small = ImageFont.load_default(20), ImageFont.load_default(17)
    side, step, tall = 560, 46 * TIMES + 8, 56 * TIMES + 110
    pair = 2 * step + 14
    made = Image.new("RGBA", (side + 2 * pair, 84 + 2 * tall * len(ROOMS)), PAPER)
    draw = ImageDraw.Draw(made)
    for n, line in enumerate((
        "Left: each room once, its front wall and curtains taken away (the game never draws this); the numbered frames are its windows.",
        "Right: what the game shows through each window, lamp on and off. The small ones are the game's size, then behind a ground floor's bars.",
        "Compare: can you tell what you look at, and is it the same thing with the lamp off?",
    )):  # fmt: skip
        draw.text((16, 6 + 24 * n), line, fill=INK, font=small)
    y = 84
    for name, (title, views) in ROOMS.items():
        draw.text((16, y), title, fill=INK, font=font)
        made.alpha_composite(room(folder, name, views, side - 40), (10, y + 30))
        for n, view in enumerate(views):
            x, top = side + n % 2 * pair, y + n // 2 * tall
            draw.text((x, top + 4), f"{n + 1}: {view.split('_')[1]}", fill=COLORS[n], font=font)
            for k, light in enumerate(("lit", "dark")):
                here, large = x + k * step, window(pictures, f"window_{light}_{view}")
                made.paste(enlarged(large, TIMES), (here, top + 30))
                made.paste(large, (here, top + 36 + 56 * TIMES))
                made.paste(window(pictures, f"window_{light}_{view}_bars"), (here + 54, top + 36 + 56 * TIMES))
        y += (len(views) + 1) // 2 * tall
    return made


def houses():
    """For each house its columns from the west, each a floor's (now, before) from the ground up, None at the door."""
    made = []
    for west in (WEST, SECOND):
        here = [[(now, before) for now, before in zip(*column, strict=True)] for column in west]
        there = [[(f"{now}_mirrored", before) for now, before in column] for column in reversed(here)]
        made.append([*here, None, *there])
    return made


def row_of_houses(pictures, now):
    """The two houses beside each other, with the rooms or with what was there before."""
    built, over = houses(), 14
    made = Image.new("RGBA", (sum(map(len, built)) * BAY, FLOORS * BAY + over + 16), (150, 141, 128, 255))
    foot, start = over + FLOORS * BAY, 0

    def lay(name, bay, floor, ground):
        picture, x, y = pictures(name), bay * BAY - ground[0], foot - floor * BAY - ground[1]
        left, top = max(0, -x), max(0, -y)
        made.alpha_composite(picture.crop((left, top, picture.width, picture.height)), (x + left, y + top))

    for house, columns in enumerate(built):
        made.paste(bricks(pictures, len(columns) * BAY, FLOORS * BAY, WALLS[house]), (start * BAY, over))
        for column, rooms in enumerate(columns):
            bay = start + column
            lay("plinth", bay, 0, (0, 12))
            for floor in range(FLOORS):
                if floor:
                    lay("course", bay, floor - 1, (0, 68))
                if rooms is None:
                    lay("window_dark_drawn" if floor else "door_black", bay, floor, (0, 66 if floor else 84))
                    continue
                light = "dark" if (house, column, floor) in DARK else "lit"
                name = f"{light}_{rooms[floor][0]}" if now else rooms[floor][1]
                lay(f"window_{name}{'' if floor else '_bars'}", bay, floor, (0, 66))
            lay("cornice", bay, FLOORS, (0, 12))
        start += len(columns)
    return made


def fronts_sheet(before, pictures):
    """The row before and now, at the game's size and twice as large."""
    font = ImageFont.load_default(18)
    rows = (("Before: the windows as they were", row_of_houses(before, False)),
            ("Now: the same houses with the new rooms, some with their lamps off", row_of_houses(pictures, True)))  # fmt: skip
    wide, high = rows[0][1].size
    made = Image.new("RGBA", (2 * wide + 32, 60 + 2 * (3 * high + 76)), PAPER)
    draw, y = ImageDraw.Draw(made), 60
    for n, line in enumerate((
        "Two houses with a home on either side of the stairs. Compare: do the windows now look like rooms people live in,",
        "and do kitchens and bathrooms stand over each other? The smaller row is the game's size.",
    )):  # fmt: skip
        draw.text((16, 8 + 24 * n), line, fill=INK, font=font)
    for words, picture in rows:
        draw.text((16, y), words, fill=INK, font=font)
        made.paste(enlarged(picture, 2), (16, y + 26))
        made.paste(picture, (16, y + 2 * high + 38))
        y += 3 * high + 76
    return made


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--opened", type=Path, required=True, help="the folder with the opened rooms")
    parser.add_argument("--before", type=Path, required=True, help="the folder with the windows as they were")
    parser.add_argument("--rooms", type=Path, help="windows not yet installed, taken before the family's")
    parser.add_argument("--out", type=Path, required=True, help="the folder the sheets go to")
    options = parser.parse_args()
    pictures = Pictures(*filter(None, (options.rooms, FAMILY)))
    for name, sheet in (
        ("fifth-every-room", rooms_sheet(pictures, options.opened)),
        ("fifth-houses-before-and-now", fronts_sheet(Pictures(options.before, FAMILY), pictures)),
    ):
        sheet.convert("RGB").save(options.out / f"{name}.png", optimize=True)


if __name__ == "__main__":
    main()
