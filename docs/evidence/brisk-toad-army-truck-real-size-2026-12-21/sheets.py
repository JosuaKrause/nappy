"""Lays the army truck beside her, the mail truck and the smaller one from before, on a street, seen from behind with a
soldier at its tailgate, and in its eight directions.

    uv run python sheets.py --evidence DIR --parts DIR [--out DIR] [--only SHEET]

Run from the repository root; the README makes the two folders. The streets, the vehicles and the people are drawn by
`crossing.py` of the mail truck's folder (brisk-toad) and the folders that loads. The truck's pictures are in `models/`.
It prints how much room the truck leaves, and stops when a mirror leaves its half of the road.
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

NEW, MAIL = "army_truck", crossing.TRUCK
PEOPLE = Path("art/illustrated")
PAPER, INK = "#f2efe8", "#1c1b1a"


class Streets(crossing.Streets):
    """The mail truck's streets, with the army truck on them."""

    models = FOLDER

    def vehicle(self, name, parked=True):
        if name == NEW:
            return self.base.Vehicle(self.models / "models", "1.00", name)
        return super().vehicle(name, parked)

    def stand(self, street, name, way, at, parked, paint=None):
        """Drives the army truck in the middle of its half of the road, where the game keeps it: it never parks."""
        if name != NEW:
            return super().stand(street, name, way, at, parked, paint)
        measured = json.loads((self.models / "measures.json").read_text())
        ends_up = way in ("north", "south")
        band, down = (self.up, 1.0) if ends_up else (self.across, self.base.DOWN)
        middle = (band.road + band.far_walk) / 2
        low, high = (middle, band.far_walk) if way in ("north", "east") else (band.road, middle)
        beside = {what: (high - low - measured[f"wide over its {what}"] * down) / 2 for what in ("mirrors", "bed")}
        print(
            f"driving {way}, in {high - low:.0f}: {beside['mirrors']:.1f} by a mirror, {beside['bed']:.1f} by its bed"
        )
        if beside["mirrors"] < 0:
            raise SystemExit("it is wider than its half of the road")
        spot = (low + high) / 2
        street.vehicle(self.vehicle(NEW), (spot, at) if ends_up else (at, spot), way)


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
        (MAIL, "west", 222, True),
        (NEW, "north", 116, False),
        (NEW, "east", 150, False),
        ("car", "south", 100, False, police.BROWN),
        ("car", "west", 676, False, police.GREY),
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


def page(columns, rows, times):
    """The rows under each other, with the words over them."""
    head, scale = 60, 2 * times
    made = Image.new("RGB", (rows[0].width, head + sum(one.height for one in rows)), PAPER)
    pen, x, y = ImageDraw.Draw(made), 0, head
    for words, one, room in columns:
        pen.text((x + (room / 2 + (8 if one else 4)) * scale, 14), words, INK, font_size=32, anchor="ma")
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
        ("Before", old, 128),
        ("Now", streets.vehicle(NEW), 192),
    ]
    rows = [larger(streets, row(streets, columns, *one), 2) for one in (("east", 134), ("north", 204))]
    streets.kit.keep(page(columns, rows, 2), out / "beside.png")


def side(streets, out):
    """The side view beside her and the mail truck: as large as on the screen, and three times as large."""
    columns = [("Her", None, 40), ("The mail truck", streets.vehicle(MAIL), 180), ("Now", streets.vehicle(NEW), 196)]
    scene = row(streets, columns, "east", 134)
    whole = page(columns, [larger(streets, scene, 3)], 3)
    made = Image.new("RGB", (whole.width, whole.height + scene.height + 20), PAPER)
    made.paste(whole, (0, 0))
    made.paste(scene.convert("RGB"), (0, whole.height + 20))
    streets.kit.keep(made, out / "side.png")


def behind(streets, out):
    """The open back from behind and aslant, with a guard of the game standing at the tailgate."""
    scene, one = crossing.on_road(streets, (352, 214)), streets.vehicle(NEW)
    down = streets.base.DOWN
    for x, way, clear in ((76, "north", (19.0, 104.0)), (232, "north-east", (-86.0, 78.0))):
        spot = 118
        one.draw(scene, (x, spot), way)
        person(streets, scene, "guard/stand_north", (x + clear[0], spot + clear[1] * down))
    streets.kit.keep(larger(streets, scene, 2), out / "behind.png")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sheets = {"side": side, "beside": beside, "behind": behind, "street": street, "directions": crossing.directions}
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
