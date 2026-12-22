"""The vehicles with a door shut and open, and a sliding one on its way, at the size on screen and twice as large.

    uv run python sheet.py --renders DIR --patches DIR --men DIR --out DIR

Run from the root of the repository. Each picture is the shut vehicle with the patch laid over it, as the game would draw it.
`doors-side.png` has the view from the side, and last whoever gets out beside the open door, of the riot van's two men the second
as the first has stepped aside. `doors-ends.png` has the views heading down and up the screen: the fire truck and the police car
with the doors of both sides, and the vans, which heading down let nobody be seen getting out, with the doors at their back,
and whoever gets out there. In the fire truck two men sit in front until one of them stands outside. `--men` is where the
arrival's `men.zip` is unpacked.
"""

import argparse
import json
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROAD, GAP = (104, 101, 106), 4
ASIDE = "alert_south-west", 19.0  # the first of two men as the second is there, and how far he has stepped
# How far a man at its door in the side stands along the vehicle and out of its middle, and the rows of ground under that
# middle; for a van also how far behind it he stands at its back, and the rows there.
VEHICLES = {
    "fire_truck": (67.1, 38.0, 18.08),
    "police_car": (-4.1, 30.9, 13.93),
    "riot_van": (0.0, 40.2, 17.67, 84.0, 41.38),
    "unmarked_van": (-4.0, 36.0, 16.86, 79.0, 39.0),
}


def opened(path: Path) -> Image.Image:
    with Image.open(path) as picture:
        return picture.convert("RGBA")


class Sheet:
    def __init__(self, renders: Path, patches: Path, men: Path) -> None:
        self.renders, self.patches = renders, patches
        self.places = json.loads((patches / "doors.json").read_text(encoding="utf-8"))
        x, y = json.loads((men / "report.json").read_text(encoding="utf-8"))["anchor"]["standing"]["front"]
        self.men = {"fire_truck": (opened(men / "standing_front_0.png"), x, y)}
        self.other = (opened(Path("art/illustrated/policeman/stand_south.png")), 22, 43)

    def vehicle(self, name: str, way: str, step: int, man: bool = False) -> Image.Image:
        told = json.loads((self.renders / name / "whole.json").read_text(encoding="utf-8"))[way]
        made = opened(self.renders / name / f"{name}_{way}.png")
        seated = "" if man or f"{name}_manned" not in self.places else f"{name}_manned"
        # What of the truck with nobody in it is the same with two men there is laid from its own folder.
        laid = {which: (name, spot) for which, spot in self.places[name].get(way, {}).items()}
        laid |= {which: (seated, spot) for which, spot in self.places.get(seated, {}).get(way, {}).items()}
        for which, (folder, (x, y, _wide, _high)) in sorted(laid.items(), key=lambda one: one[0] != "seated"):
            if which == "seated" or step:
                number = "" if which == "seated" else f"_{step}"
                patch = opened(self.patches / folder / f"{name}_{way}_{which}{number}.png")
                made.alpha_composite(patch, (x + told["off"][0], y))
        page = Image.new("RGBA", (made.width, made.height + 18), (*ROAD, 255))
        page.alpha_composite(made)
        if man:
            along, out, middle, *back = VEHICLES[name]
            if way == "north":
                along, (out, middle) = 0.0, back
            him, x, y = self.men.get(name, self.other)
            feet = made.width / 2 - along, told["shut"][1] - middle + out * 0.643
            page.alpha_composite(him, (round(feet[0] - x), round(feet[1] - y)))
            if name == "riot_van":
                pose, far = ASIDE
                aside, down = (far * 0.7071, far * 0.7071 * 0.643) if way == "north" else (far, 0.0)
                first = opened(Path(f"art/illustrated/policeman/{pose}.png"))
                page.alpha_composite(first, (round(feet[0] - aside - x), round(feet[1] + down - y)))
        return page

    def row(self, name: str, ways: tuple[str, ...]) -> list[Image.Image]:
        made = []
        for way in ways:
            pictures = 0
            if any(which != "seated" for which in self.places[name].get(way, {})):
                pictures = len(list((self.patches / name).glob(f"{name}_{way}_*_[0-9].png")))
                pictures //= len(self.places[name][way])
            made += [self.vehicle(name, way, step) for step in ((0, 3, 5) if pictures == 5 else range(pictures + 1))]
            if way == "west" or (way == "north" and len(VEHICLES[name]) > 3):
                made.append(self.vehicle(name, way, pictures, True))
        return made

    def page(self, ways: tuple[str, ...]) -> Image.Image:
        rows = [self.row(name, ways) for name in VEHICLES]
        wide = max(sum(one.width + GAP for one in row) for row in rows)
        page = Image.new("RGB", (wide, sum(row[0].height + GAP for row in rows)), ROAD)
        y = 0
        for row in rows:
            x = 0
            for one in row:
                page.paste(one.convert("RGB"), (x, y))
                x += one.width + GAP
            y += row[0].height + GAP
        return page


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    for name in ("renders", "patches", "men", "out"):
        parser.add_argument(f"--{name}", type=Path, required=True)
    options = parser.parse_args()
    sheet, font = Sheet(options.renders, options.patches, options.men), ImageFont.load_default(22)
    for file, ways in (("doors-side", ("west",)), ("doors-ends", ("south", "north"))):
        page = sheet.page(ways)
        both = Image.new("RGB", (page.width * 4, page.height * 6 + 80), "white")
        pen, y = ImageDraw.Draw(both), 0
        for times, words in ((2, "The size on screen"), (4, "Twice as large")):
            pen.text((8, y + 6), words, fill="black", font=font)
            large = page.resize((page.width * times, page.height * times), Image.Resampling.NEAREST)
            both.paste(large, (0, y + 40))
            y += large.height + 40
        both.save(options.out / f"{file}.png", optimize=True)


if __name__ == "__main__":
    main()
