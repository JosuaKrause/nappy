"""Lays the ice cream truck beside her, the mail truck and the smaller one from before, on a street, and in its eight
directions.

    uv run python sheets.py --evidence DIR --parts DIR [--out DIR]

Run from the repository root; the README makes the two folders. The streets, the vehicles and the people are drawn by
`crossing.py` of the mail truck's folder (brisk-toad) and the folders that loads. The truck's pictures are in `models/`.
It prints how much room the truck leaves, and stops when a mirror leaves its half of the road or she could pass one
that is parked.
"""

import argparse
import json
import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.dont_write_bytecode = True
FOLDER = Path(__file__).resolve().parent
sys.path.insert(0, str(FOLDER.parent / "brisk-toad-a-mail-truck-2026-12-19"))
import crossing  # noqa: E402

MEASURES = json.loads((FOLDER / "measures.json").read_text())
BOX, MIRRORS = MEASURES["wide over its box"], MEASURES["wide over its mirrors"]
NEW, MAIL, VAN = "ice_cream_truck", crossing.TRUCK, crossing.VAN
MOTHER = Path("art/illustrated/mother")


class Streets(crossing.Streets):
    """The mail truck's streets, with the ice cream truck on them."""

    def vehicle(self, name, parked=True):
        if name == NEW:
            return self.base.Vehicle(FOLDER / "models", "1.00", name)
        return super().vehicle(name, parked)

    def stand(self, street, name, way, at, parked, paint=None):
        """Stands the ice cream truck in the middle of its sidewalk, where golden-pelican's plan parks a vehicle."""
        if name != NEW:
            return super().stand(street, name, way, at, parked, paint)
        ends_up = way in ("north", "south")
        band, down = (self.up, 1.0) if ends_up else (self.across, self.base.DOWN)
        middle, free = (band.begins + band.road) / 2, (band.road - band.begins - BOX * down) / 2
        half = 64 if ends_up else 48
        print(f"parked heading {way}: {free:.1f} free on each side of its box")
        print(f"driving heading {way}, it would have {(half - MIRRORS * down) / 2:.1f} beside its mirrors")
        if free >= self.chosen.HER_ROOM or MIRRORS * down > half:
            raise SystemExit("she could pass, or it is wider than its half of the road")
        one = self.vehicle(NEW)
        # `Street.vehicle()` takes the spot of the ground under the middle of the truck.
        street.vehicle(one, (middle, at) if ends_up else (at, middle), way)


def street(streets, out):
    up, across = streets.up, streets.across
    people = [
        ((50, across.begins + 12), "west", 5, True),
        ((up.begins + 38, across.begins - 6), "north", 2, False),
        ((up.far_walk + 44, 118), "south", 1, True),
        ((262, across.far_walk + 34), "east", 3, False),
    ]
    police = streets.chosen.police
    vehicles = [
        (NEW, "west", 214, True),
        (NEW, "north", 104, True),
        (MAIL, "south", 114, False),
        (MAIL, "east", 150, False),
        ("car", "north", 138, False, police.GREY),
        ("car", "west", 676, False, police.GREEN),
    ]
    scene = streets.crossing(vehicles, people)
    streets.kit.keep(scene, out / "street.png")
    piece = scene.crop((60, 340, 640, 780))
    streets.kit.keep(piece.resize((piece.width * 2, piece.height * 2), streets.kit.HARD), out / "close.png")


def beside(streets, out):
    """Her, the mail truck, the one from before and the new one, heading east and heading north, all at one scale."""
    old = streets.base.Vehicle(streets.base.FOLDER / "models", streets.sheet.REAL, "ice_cream_van")
    columns = [
        ("Her", None, 32),
        ("The mail truck", streets.vehicle(MAIL), 176),
        ("Before", old, 112),
        ("Now", streets.vehicle(NEW), 176),
    ]
    zoom, times, head = 2, 2, 60  # a scene has two pixels for one of the game's, and is enlarged from there
    wide = sum(column[2] for column in columns)
    rows = []
    for way, high in (("east", 134), ("north", 188)):
        scene, x = crossing.on_road(streets, (wide, high)), 0
        for _words, one, room in columns:
            middle, foot = x + room / 2 + (8 if one else 4), high - 30
            if one:
                one.draw(scene, (middle, foot - one.near(way)), way)
            else:
                made = Image.open(MOTHER / f"run_{way}_0.png").convert("RGBA")
                made = made.crop(made.getchannel("A").getbbox())
                streets.kit.stand(scene, made, (middle, foot), (made.width / 2, made.height))
            x += room
        rows.append(scene.convert("RGB").resize((wide * zoom * times, high * zoom * times), streets.kit.HARD))
    page = Image.new("RGB", (rows[0].width, head + sum(row.height for row in rows)), "#f2efe8")
    pen, x = ImageDraw.Draw(page), 0
    for words, one, room in columns:
        pen.text((x + (room / 2 + (8 if one else 4)) * zoom * times, 14), words, "#1c1b1a", font_size=32, anchor="ma")
        x += room * zoom * times
    page.paste(rows[0], (0, head))
    page.paste(rows[1], (0, head + rows[0].height))
    streets.kit.keep(page, out / "beside.png")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--evidence", type=Path, required=True, help="the copy of docs/evidence")
    parser.add_argument("--parts", type=Path, required=True, help="the folder of the ground and the fronts")
    parser.add_argument("--out", type=Path, default=FOLDER, help="the folder the pictures go to")
    options = parser.parse_args()
    streets = Streets(options.evidence.resolve(), options.parts.resolve())
    beside(streets, options.out)
    street(streets, options.out)
    crossing.TRUCK = NEW  # whose eight directions `crossing.py` lays out
    crossing.directions(streets, options.out)


if __name__ == "__main__":
    main()
