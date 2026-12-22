"""The vehicles with a door shut and open, and a sliding one on its way, at the size on screen and twice as large.

    uv run python sheet.py --renders DIR --patches DIR --men DIR --out DIR

Run from the root of the repository. Each picture is the shut vehicle with the patch laid over it, as the game would draw it.
`doors-side.png` has the view from the side, and last whoever gets out beside the open door, of the riot van's two men the second
as the first sets off; `doors-ends.png` has the views heading down and up the screen, with the doors of both sides. In the fire
truck two men sit in front until one of them stands outside. `--men` is where the arrival's `men.zip` is unpacked.
"""

import argparse
import json
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROAD, GAP = (104, 101, 106), 4
STEPS = {"riot_van": (0, 3, 5), "unmarked_van": (0, 3, 5)}  # the others are shut or open
SETS_OFF = "sprint_south-west_2", 21.0  # the first of two men as the second is there, and how far he has gone
# The door shown, how far its man stands along the vehicle and out of its middle, and the rows of ground under that middle.
VEHICLES = {
    "fire_truck": ("front", 67.1, 38.0, 18.08),
    "police_car": ("front", -4.1, 30.9, 13.93),
    "riot_van": ("side", 0.0, 40.2, 17.67),
    "unmarked_van": ("side", -4.0, 36.0, 16.86),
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

    def vehicle(self, name: str, way: str, step: int, man: bool = False, gone: bool = False) -> Image.Image:
        door, along, out, middle = VEHICLES[name]
        told = json.loads((self.renders / name / "whole.json").read_text(encoding="utf-8"))[way]
        made = opened(self.renders / name / f"{name}_{way}.png")
        seated = f"{name}_manned"
        laid = name if man or seated not in self.places else seated
        for which, (x, y, _wide, _high) in self.places[laid][way].items():
            if which == "seated" or (step and which.endswith(door)):
                number = "" if which == "seated" else f"_{step}"
                patch = opened(self.patches / laid / f"{name}_{way}_{which}{number}.png")
                made.alpha_composite(patch, (x + told["off"][0], y))
        page = Image.new("RGBA", (made.width, made.height + 18), (*ROAD, 255))
        page.alpha_composite(made)
        if man:
            him, x, y = self.men.get(name, self.other)
            feet = made.width / 2 - along, told["shut"][1] - middle + out * 0.643
            page.alpha_composite(him, (round(feet[0] - x), round(feet[1] - y)))
            if gone:
                pose, far = SETS_OFF
                first, far = opened(Path(f"art/illustrated/policeman/{pose}.png")), far * 0.7071
                page.alpha_composite(first, (round(feet[0] - far - x), round(feet[1] + far * 0.643 - y)))
        return page

    def page(self, ways: tuple[str, ...], man: bool) -> Image.Image:
        rows = [
            [self.vehicle(name, way, step) for way in ways for step in STEPS.get(name, (0, 1))]
            + ([self.vehicle(name, ways[0], STEPS.get(name, (0, 1))[-1], True, name == "riot_van")] if man else [])
            for name in VEHICLES
        ]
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
    for file, ways, man in (("doors-side", ("west",), True), ("doors-ends", ("south", "north"), False)):
        page = sheet.page(ways, man)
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
