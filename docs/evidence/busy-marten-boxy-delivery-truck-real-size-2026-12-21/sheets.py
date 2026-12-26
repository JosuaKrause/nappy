"""Lays the boxy delivery truck beside her, the mail truck and the smaller one from before, on a street, from behind,
and in its eight directions.

    uv run python sheets.py --evidence DIR --parts DIR [--out DIR]

Run from the repository root; the README makes the two folders. The streets, the vehicles and the people are drawn by
`crossing.py` of the mail truck's folder (brisk-toad) and the folders that loads. The truck's pictures are in `models/`.
It prints how much room the truck leaves and how dark its open back is, and stops when a mirror leaves its half of the
road or she could pass one that is parked.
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
NEW, MAIL, VAN = "boxy_truck", crossing.TRUCK, crossing.VAN
BEFORE = "delivery_truck"  # the smaller one, at the 1.9 it was planned at
MOTHER = Path("art/illustrated/mother")
INK, PAPER = "#1c1b1a", "#f2efe8"


class Streets(crossing.Streets):
    """The mail truck's streets, with the boxy truck on them."""

    def vehicle(self, name, parked=True):
        if name == NEW:
            return self.base.Vehicle(FOLDER / "models", "1.00", name)
        return super().vehicle(name, parked)

    def stand(self, street, name, way, at, parked, paint=None):
        """Stands the boxy truck in the middle of its sidewalk, where golden-pelican's plan parks a vehicle."""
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
        (NEW, "east", 214, True),
        (NEW, "north", 104, True),
        (MAIL, "south", 114, False),
        (MAIL, "east", 150, False),
        ("car", "north", 138, False, police.GREY),
        ("car", "west", 676, False, police.GREEN),
    ]
    streets.kit.keep(streets.crossing(vehicles, people), out / "street.png")


def beside(streets, out, times=2, ways=("east", "north"), name="beside.png"):
    """Her, the mail truck, the one from before and the new one, heading east and heading north, all at one scale."""
    old = streets.base.Vehicle(streets.base.FOLDER / "models", streets.sheet.REAL, BEFORE)
    columns = [
        ("Her", None, 32),
        ("The mail truck", streets.vehicle(MAIL), 176),
        ("Before", old, 112),
        ("Now", streets.vehicle(NEW), 176),
    ]
    zoom, head = 2, 60  # a scene has two pixels for one of the game's, as the screen has, and is enlarged from there
    wide = sum(column[2] for column in columns)
    rows = []
    for way, high in (("east", 134), ("north", 188)):
        if way not in ways:
            continue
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
    page = Image.new("RGB", (rows[0].width, head + sum(row.height for row in rows)), PAPER)
    pen, x = ImageDraw.Draw(page), 0
    for words, one, room in columns:
        size = 32 if times > 1 else 20
        pen.text((x + (room / 2 + (8 if one else 4)) * zoom * times, 14), words, INK, font_size=size, anchor="ma")
        x += room * zoom * times
    y = head
    for row in rows:
        page.paste(row, (0, y))
        y += row.height
    streets.kit.keep(page, out / name)


def how_dark(one, half, rear, foot, top):
    """How bright the open back is heading north, of 255 in the middle, and how much of it is darker than 60, given its
    opening on the model: half as wide, how far behind the middle, its foot and its top."""
    made = one.picture("north")
    spot = made.height - one.empty("north") - one.near("north")
    high, low = (spot + rear * 0.643 - z * 0.766 for z in (top, foot))
    middle = made.width / 2
    inside = made.crop((round(middle - half) + 1, round(high) + 1, round(middle + half) - 1, round(low) - 1))
    tones = sorted(inside.convert("L").get_flattened_data())
    dark = 100 * sum(t < 60 for t in tones) / len(tones)
    return f"{tones[len(tones) // 2]} in the middle, {dark:.0f}% darker than 60"


def behind(streets, out):
    """The open back in the three directions that show it, four pixels for one of the game."""
    opening = MEASURES["the opening behind, wide and high"]
    foot = MEASURES["its floor over the ground"]
    print("the open back:", how_dark(streets.vehicle(NEW), opening[0] / 2, 71.5, foot, foot + opening[1]))
    old = streets.base.Vehicle(streets.base.FOLDER / "models", streets.sheet.REAL, BEFORE)
    print("the one before:", how_dark(old, *(1.9 * v for v in (9.8, 22.0, 10.8, 27.4))))
    cell, times = (176, 176), 2
    ways = ("north-east", "north", "north-west")
    scene, one = crossing.on_road(streets, (len(ways) * cell[0], cell[1])), streets.vehicle(NEW)
    for n, way in enumerate(ways):
        one.draw(scene, ((n + 0.5) * cell[0], cell[1] - 16 - one.near(way)), way)
    large = scene.resize((scene.width * times, scene.height * times), streets.kit.HARD)
    streets.kit.keep(large.convert("RGB"), out / "open-back.png")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--evidence", type=Path, required=True, help="the copy of docs/evidence")
    parser.add_argument("--parts", type=Path, required=True, help="the folder of the ground and the fronts")
    parser.add_argument("--out", type=Path, default=FOLDER, help="the folder the pictures go to")
    options = parser.parse_args()
    streets = Streets(options.evidence.resolve(), options.parts.resolve())
    beside(streets, options.out)
    behind(streets, options.out)
    street(streets, options.out)
    crossing.TRUCK = NEW  # whose eight directions `crossing.py` lays out
    crossing.directions(streets, options.out)


if __name__ == "__main__":
    main()
