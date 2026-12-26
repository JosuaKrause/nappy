"""Puts the mail truck on the streets the player chose and beside the other vehicles, and lays out its eight directions.

    uv run python crossing.py --evidence DIR --parts DIR [--out DIR]

Run from the repository root; the README makes the two folders. `--evidence` is a copy of `docs/evidence`: the streets,
the delivery van of real size and all that stands about are drawn by `long.py` of the folder
golden-pelican-a-van-fills-its-sidewalk and the folders it loads. `--parts` has the modelled ground and the modelled
fronts. The truck's pictures are in `models/` and, with a driver, in `models-driven/`. It prints how much room each
vehicle leaves, and stops when she could pass a parked truck or a mirror leaves its half of the road.
"""

import argparse
import json
import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.dont_write_bytecode = True
FOLDER = Path(__file__).resolve().parent
MEASURES = json.loads((FOLDER / "measures.json").read_text())
BOX, MIRRORS = MEASURES["wide over its box"], MEASURES["wide over its mirrors"]
BEHIND = 27  # left behind one parked on a street across, hidden by it; she needs 28
TRUCK, VAN = "mail_truck", "delivery_van"


class Streets:
    """The crossing of `long.py` with G's sidewalks, and the vehicles at real size."""

    def __init__(self, evidence, parts):
        sys.path.insert(0, str(evidence / "golden-pelican-a-van-fills-its-sidewalk-2026-12-19"))
        import long

        self.long, self.chosen = long, long.wider.chosen
        self.base, self.sheet, self.kit = self.chosen.base, self.chosen.sheet, self.chosen.kit
        long.wider.lay_out(long.WALKS)
        self.up, self.across = self.chosen.UP, self.chosen.ACROSS
        self.ground = parts / "sandy-penguin-the-ground-2026-12-19"
        self.fronts = parts / "azure-lynx-all-the-fronts-2026-12-19"

    def vehicle(self, name, parked=True):
        if name == TRUCK:
            return self.base.Vehicle(FOLDER / ("models" if parked else "models-driven"), "1.00", name)
        if name == "unmarked_van":
            return self.base.Vehicle(FOLDER / "models", "1.90", name)
        home = self.chosen.FOLDER / "models-long" if name == VAN else self.base.FOLDER / "models"
        return self.base.Vehicle(home, self.sheet.REAL, name)

    def stand(self, street, name, way, at, parked, paint=None):
        """Stands one at `at` along its street, in the middle of its half of the road, or parked: in the middle of the
        sidewalk of a street running up, and `BEHIND` from the houses on one running across."""
        one = self.vehicle(name, parked)
        ends_up = way in ("north", "south")
        band, down = (self.up, 1.0) if ends_up else (self.across, self.base.DOWN)
        box, whole = (BOX, MIRRORS) if name == TRUCK else (self.long.WIDE, self.long.WIDE + 4)
        box, whole, middle = box * down, whole * down, (band.road + band.far_walk) / 2
        low, high = (band.begins, band.road) if parked else (band.road, middle)
        if not parked and way in ("north", "east"):
            low, high = middle, band.far_walk
        if name == "car":
            spot = (low + high) / 2
        elif parked and not ends_up:
            near = low + BEHIND + box
            spot = near - box / 2
            print(f"{name} parked heading {way}: {BEHIND} free behind it and {high - near:.1f} in front")
            if not 0 <= high - near < self.chosen.HER_ROOM:
                raise SystemExit("it stands in the road, or she could pass")
        else:
            spot, free = (low + high) / 2, (high - low - whole) / 2
            what = "parked" if parked else "driving"
            print(f"{name} {what} heading {way}: {free:.1f} free beside its mirrors, "
                  f"{(high - low - box) / 2:.1f} beside its box, of {high - low:.0f}")  # fmt: skip
            if free < 0 or (parked and free >= self.chosen.HER_ROOM):
                raise SystemExit("it does not fit, or she could pass")
        street.vehicle(one, (spot, at) if ends_up else (at, spot), way, paint)

    def crossing(self, vehicles, walkers):
        chosen = self.chosen
        scene = chosen.ground(self.ground)
        chosen.houses(scene, chosen.fronts.Parts(self.fronts / "renders", None))
        street = self.base.Street(scene, None)
        for one in vehicles:
            self.stand(street, *one)
        chosen.fronts.parent(street, (72, self.across.road - 12), 2)
        for at, way, frame, coat in walkers:
            street.walks(at, way, frame, *([self.sheet.places.OTHER_COAT] if coat else []))
        scene = street.drawn()
        for x in (0, self.up.ends):
            self.kit.stand(scene, chosen.fronts.roof(320), (x, self.across.ends), (0, 0))
        return scene.convert("RGB")


def crossings(streets, out):
    up, across = streets.up, streets.across
    people = [
        ((50, across.begins + 12), "west", 5, True),
        ((up.begins + 38, across.begins - 6), "north", 2, False),
        ((up.far_walk + 44, 118), "south", 1, True),
        ((262, across.far_walk + 34), "east", 3, False),
    ]
    police = streets.chosen.police
    scenes = {
        "crossing-parked-across": [
            (TRUCK, "west", 222, True),
            (VAN, "north", 112, True),
            (TRUCK, "south", 114, False),
            (VAN, "east", 150, False),
            ("car", "north", 138, False, police.GREY),
            ("car", "west", 676, False, police.GREEN),
        ],
        "crossing-parked-up": [
            (VAN, "west", 226, True),
            (TRUCK, "north", 108, True),
            ("car", "south", 100, False, police.BROWN),
            (TRUCK, "north", 130, False),
            (TRUCK, "east", 142, False),
            ("car", "west", 676, False, police.GREEN),
        ],
    }
    for name, vehicles in scenes.items():
        print(name)
        scene = streets.crossing(vehicles, people)
        streets.kit.keep(scene, out / f"{name}.png")
        if name == "crossing-parked-across":
            piece = scene.crop((60, 340, 640, 780))
            streets.kit.keep(piece.resize((piece.width * 2, piece.height * 2), streets.kit.HARD), out / "close.png")


def on_road(streets, size):
    return streets.chosen.police.ground(size, lambda _x, _y: "road", plain=True)


def directions(streets, out):
    """The eight directions, three times as large as on the screen, each with its shadow."""
    cell, times = (212, 216), 3
    ways = ("east", "south-east", "south", "south-west", "west", "north-west", "north", "north-east")
    scene, one = on_road(streets, (4 * cell[0], 2 * cell[1])), streets.vehicle(TRUCK)
    for n, way in enumerate(ways):
        x, y = (n % 4 + 0.5) * cell[0] + 18, (n // 4 + 1) * cell[1] - 50
        one.draw(scene, (x, y - one.near(way)), way)
    large = scene.resize((scene.width * times // 2, scene.height * times // 2), streets.kit.HARD)
    streets.kit.keep(large.convert("RGB"), out / "eight-directions.png")


def beside(streets, out):
    """The truck and what it must not be taken for, the police car, the unmarked van and the delivery van."""
    scene = on_road(streets, (736, 128))
    foot = 112
    for name, x in ((TRUCK, 96), ("police_car", 258), ("unmarked_van", 412), (VAN, 594)):
        one = streets.vehicle(name)
        one.draw(scene, (x, foot - one.near("east")), "east")
    street = streets.base.Street(scene, None)
    for x in (192, 320, 506, 692):
        street.stands((x, foot - 3), "south")
    streets.kit.keep(street.drawn().convert("RGB"), out / "beside.png")


def emblems(folder, out):
    """The three signs that were tried, cut from the truck's side and its rear, six times as large as the game's."""
    names, times, gap, head = ("envelope", "horn", "bird"), 6, 16, 40
    pieces = []
    for name in names:
        side = Image.open(folder / f"{name}_east.png").convert("RGBA").crop((60, 38, 118, 78))
        rear = Image.open(folder / f"{name}_north.png").convert("RGBA").crop((4, 104, 60, 144))
        both = Image.new("RGBA", (side.width + rear.width + 3, 40), "#4a4950")
        both.alpha_composite(side, (0, 0))
        both.alpha_composite(rear, (side.width + 3, 0))
        pieces.append(both.resize((both.width * times, both.height * times), Image.Resampling.NEAREST))
    wide, high = pieces[0].size
    page = Image.new("RGB", (wide + 2 * gap, len(pieces) * (high + head) + gap), "#f2efe8")
    for n, (name, piece) in enumerate(zip(names, pieces, strict=True)):
        ImageDraw.Draw(page).text((gap, n * (high + head) + 8), name.capitalize(), "#1c1b1a", font_size=24)
        page.paste(piece.convert("RGB"), (gap, n * (high + head) + head))
    page.save(out / "emblems.png", optimize=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--evidence", type=Path, required=True, help="the copy of docs/evidence")
    parser.add_argument("--parts", type=Path, required=True, help="the folder of the ground and the fronts")
    parser.add_argument("--out", type=Path, default=FOLDER, help="the folder the pictures go to")
    options = parser.parse_args()
    streets = Streets(options.evidence.resolve(), options.parts.resolve())
    crossings(streets, options.out)
    directions(streets, options.out)
    if (FOLDER / "models/1.90").exists():
        beside(streets, options.out)
    if (FOLDER / "emblems").exists():
        emblems(FOLDER / "emblems", options.out)


if __name__ == "__main__":
    main()
