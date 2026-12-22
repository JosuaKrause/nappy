"""Lays the riot van beside her, the mail truck and the smaller one from before, on a street, with two guards at its
door, and in its eight directions.

    uv run python sheets.py --evidence DIR --parts DIR [--out DIR] [--only SHEET]

Run from the repository root; the README makes the two folders. The streets, the vehicles and the people are drawn by
`crossing.py` of the mail truck's folder (brisk-toad) and the folders that loads. The van's pictures are in `models/`
and, with a door open, in `models-open/`. It prints how much room the van leaves, and stops when a mirror leaves its
half of the road or she could pass one that is parked.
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
BOARDS = MEASURES["wide over its running boards"]
NEW, MAIL = "riot_van", crossing.TRUCK
PEOPLE = Path("art/illustrated")
APART, HIS_REACH = 28, 9  # `EventInstance.OFFICER_SPACING`, and how far a guard's body reaches round his feet


class Streets(crossing.Streets):
    """The mail truck's streets, with the riot van on them."""

    models = FOLDER

    def vehicle(self, name, parked=True):
        if name == NEW:
            return self.base.Vehicle(self.models / "models", "1.00", name)
        return super().vehicle(name, parked)

    def stand(self, street, name, way, at, parked, paint=None):
        """Stands the riot van in the middle of its sidewalk, where golden-pelican's plan parks a vehicle."""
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
        # `Street.vehicle()` takes the spot of the ground under the middle of the van.
        street.vehicle(self.vehicle(NEW), (middle, at) if ends_up else (at, middle), way)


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
        (NEW, "west", 222, True),
        (NEW, "north", 104, True),
        (MAIL, "south", 114, False),
        (MAIL, "east", 150, False),
        ("car", "north", 138, False, police.GREY),
        ("car", "west", 676, False, police.GREEN),
    ]
    streets.kit.keep(streets.crossing(vehicles, people), out / "street.png")


def person(streets, scene, name, at):
    """Somebody of the game's own pictures, the feet at `at`."""
    made = Image.open(PEOPLE / f"{name}.png").convert("RGBA")
    made = made.crop(made.getchannel("A").getbbox())
    streets.kit.stand(scene, made, at, (made.width / 2, made.height))


def larger(streets, scene, times):
    """A scene, which has two pixels for one of the game's, so many times as large, in hard pixels."""
    return scene.convert("RGB").resize((scene.width * times, scene.height * times), streets.kit.HARD)


def row(streets, columns, way, high):
    """What stands side by side on the road, all on one line and at one scale."""
    scene, x = crossing.on_road(streets, (sum(one[2] for one in columns), high)), 0
    for _words, one, room in columns:
        middle, foot = x + room / 2 + (8 if one else 4), high - 30
        if one:
            one.draw(scene, (middle, foot - one.near(way)), way)
        else:
            person(streets, scene, f"mother/run_{way}_0", (middle, foot))
        x += room
    return scene


def page(streets, columns, rows, times):
    """The rows under each other, with the words over them."""
    head, scale = 60, 2 * times
    made = Image.new("RGB", (rows[0].width, head + sum(one.height for one in rows)), "#f2efe8")
    pen, x, y = ImageDraw.Draw(made), 0, head
    for words, one, room in columns:
        pen.text((x + (room / 2 + (8 if one else 4)) * scale, 14), words, "#1c1b1a", font_size=32, anchor="ma")
        x += room * scale
    for one in rows:
        made.paste(one, (0, y))
        y += one.height
    return made


def beside(streets, out):
    """Her, the mail truck, the one from before and the new one, heading east and heading north."""
    old = streets.base.Vehicle(streets.models / "models", "1.90", NEW)
    columns = [
        ("Her", None, 32),
        ("The mail truck", streets.vehicle(MAIL), 176),
        ("Before", old, 120),
        ("Now", streets.vehicle(NEW), 176),
    ]
    rows = [larger(streets, row(streets, columns, *one), 2) for one in (("east", 134), ("north", 188))]
    streets.kit.keep(page(streets, columns, rows, 2), out / "beside.png")


def side(streets, out):
    """The side view beside her and the mail truck: as large as on the screen, and three times as large."""
    columns = [("Her", None, 40), ("The mail truck", streets.vehicle(MAIL), 180), ("Now", streets.vehicle(NEW), 180)]
    scene = row(streets, columns, "east", 134)
    whole = page(streets, columns, [larger(streets, scene, 3)], 3)
    made = Image.new("RGB", (whole.width, whole.height + scene.height + 20), "#f2efe8")
    made.paste(whole, (0, 0))
    made.paste(scene.convert("RGB"), (0, whole.height + 20))
    streets.kit.keep(made, out / "side.png")


def doors(streets, out):
    """The van with its side door open: two guards on the spots where the game would put them beside this van, and one
    standing clear of the door."""
    scene = crossing.on_road(streets, (400, 150))
    down, spot = streets.base.DOWN, 92
    away = (BOARDS / 2 + HIS_REACH + 1) * down  # clear of the running board by his own reach
    one = streets.base.Vehicle(streets.models / "models-open", "1.00", NEW)
    for x, men in ((96, (-APART / 2, APART / 2)), (292, (28,))):
        one.draw(scene, (x, spot), "east")
        for along in men:
            person(streets, scene, "guard/stand_south", (x + along, spot + away))
    streets.kit.keep(larger(streets, scene, 2), out / "doors.png")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sheets = {"side": side, "beside": beside, "doors": doors, "street": street, "directions": crossing.directions}
    parser.add_argument("--evidence", type=Path, required=True, help="the copy of docs/evidence")
    parser.add_argument("--parts", type=Path, required=True, help="the folder of the ground and the fronts")
    parser.add_argument("--models", type=Path, default=FOLDER, help="the folder `models/` is in (this one)")
    parser.add_argument("--out", type=Path, default=FOLDER, help="the folder the pictures go to (this one)")
    parser.add_argument("--only", action="append", choices=tuple(sheets), help="one sheet (repeatable; all)")
    options = parser.parse_args()
    Streets.models = options.models.resolve()
    streets = Streets(options.evidence.resolve(), options.parts.resolve())
    for name in options.only or sheets:
        if name == "directions":
            crossing.TRUCK = NEW  # whose eight directions `crossing.py` lays out
        sheets[name](streets, options.out)


if __name__ == "__main__":
    main()
