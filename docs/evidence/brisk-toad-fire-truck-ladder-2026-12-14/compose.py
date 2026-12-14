"""Shows the modelled fire truck with the railings of its long ladder, beside the model without them.

    uv run python compose.py --before DIR --now DIR --tries DIR --town DIR --out DIR

Run from the repository root. `--before` holds what the first `fire_truck.py` wrote (the README says where it is),
`--now` what the one beside this file writes, `--tries` a folder for each try, named after its `--railing`, and `--town`
the burning house's drawings as `tools/svg-preview.sh --scale 1` writes them.

The truck is stood, shaded and driven by the `compose.py` of the first pictures, run from its own folder, and nothing of
it is copied. Every picture is in the game's own pixels, at the size on screen (two for one) or enlarged in hard ones.
The clip is read back and compared with what was drawn; `numbers.json` has what was measured.
"""

import argparse
import importlib.util
import json
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw

EVIDENCE = Path(__file__).resolve().parent.parent
PHOTOS = EVIDENCE.parent / "reference"


def first_pictures():
    path = EVIDENCE / "brisk-toad-blender-fire-truck-2026-12-14" / "compose.py"
    spec = importlib.util.spec_from_file_location("truck_compose", path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


first = first_pictures()
police, kit, van = first.police, first.kit, first.van
TILE, ZOOM, HARD = first.TILE, first.ZOOM, first.HARD


class Truck(first.Modelled):
    def __init__(self, folder, name):
        super().__init__(folder)
        self.name = name


def alone(truck, direction, cell, at):
    """The truck on the bare road, at the size on screen."""
    scene = police.ground(cell, lambda _x, _y: "road")
    truck.on_line(scene, *at, direction)
    return scene


def titled(size, words):
    page = Image.new("RGB", size, kit.PAPER)
    pen = ImageDraw.Draw(page)
    kit.writer(26)(pen, (14, 8), words)
    return page, pen


def sheet(path, rows):
    """The eight directions, before above now, five times enlarged and, under them, at the size on screen."""
    cell, at, side, gap = (74, 78), (37, 70), 90, 8
    wide, high = (v * 5 for v in cell)
    small = cell[1] * ZOOM
    block = 34 + 2 * (high + gap) + small + 2 * gap
    page, pen = titled((side + 4 * (wide + gap), 48 + 2 * block), "The long ladder before, and now with its railings")
    for group, directions in enumerate((police.STRAIGHT, police.ASLANT)):
        top = 48 + group * block
        for column, direction in enumerate(directions):
            left = side + column * (wide + gap)
            kit.writer(22)(pen, (left, top + 4), direction)
            for row, truck in enumerate(rows):
                scene = alone(truck, direction, cell, at)
                page.paste(first.five_times(scene), (left, top + 34 + row * (high + gap)))
                page.paste(scene.convert("RGB"), (left + row * (scene.width + gap), top + 34 + 2 * (high + gap)))
        for row, truck in enumerate(rows):
            kit.writer(22)(pen, (12, top + 34 + row * (high + gap) + high // 2), truck.name, "lm")
        kit.writer(22)(pen, (12, top + 34 + 2 * (high + gap) + small // 2), "Screen", "lm")
    kit.keep(page, path)


def beside_the_toy(path, rows):
    """The two directions in play, with the toy from its side."""
    cell, at, gap, times = (70, 48), (35, 45), 10, 10
    wide, high = (v * times for v in cell)
    photo = Image.open(PHOTOS / "toy-fire-truck-side-02.jpg").convert("RGB").crop((160, 90, 1280, 640))
    photo = photo.resize((wide, round(photo.height * wide / photo.width)), Image.Resampling.LANCZOS)
    page, pen = titled((2 * wide + 3 * gap, 48 + photo.height + 2 * (high + 34) + gap), "The toy, and the truck's side")
    page.paste(photo, (gap, 48))
    for n, words in enumerate(
        (
            "The toy's two sides are tall, with slanted bars",
            "between two rails, and the far side shows over",
            "the near one. So do the truck's, with six bars a",
            "side where the toy has more.",
            "",
            "Below: ten times enlarged. East and west are the",
            "two ways the game shows this truck.",
        )
    ):
        kit.writer(24)(pen, (wide + 3 * gap, 70 + n * 34), words)
    for row, truck in enumerate(rows):
        top = 48 + photo.height + row * (high + 34)
        for column, direction in enumerate(("east", "west")):
            scene = alone(truck, direction, cell, at)
            scene = scene.resize(cell, HARD).resize((wide, high), HARD).convert("RGB")
            left = gap + column * (wide + gap)
            kit.writer(20)(pen, (left, top + 8), f"{truck.name}, {direction}")
            page.paste(scene, (left, top + 34))
    kit.keep(page, path)


def tries(path, rows):
    """The four ways the railings were built, for the player to choose from."""
    cell, at, side, gap, times = (70, 48), (35, 45), 60, 10, 8
    wide, high = (v * times for v in cell)
    page = Image.new("RGB", (side + wide + cell[0] * ZOOM + 480, gap + len(rows) * (high + gap)), kit.PAPER)
    pen = ImageDraw.Draw(page)
    for row, (letter, truck) in enumerate(rows):
        top, scene = gap + row * (high + gap), alone(truck, "east", cell, at)
        kit.writer(44)(pen, (14, top + high // 2), letter, "lm")
        page.paste(scene.resize(cell, HARD).resize((wide, high), HARD).convert("RGB"), (side, top))
        page.paste(scene.convert("RGB"), (side + wide + gap, top + (high - scene.height) // 2))
        for n, words in enumerate(truck.name.split("\n")):
            spot = (side + wide + scene.width + 3 * gap, top + high // 2 - 34 + n * 32)
            kit.writer(24)(pen, spot, words)
    kit.keep(page, path)


def parked(path, rows, town):
    """The truck where it stands for the rest of the day, in the lane at the curb on the fire's side of the street."""

    def names(_x, y):
        return (*("sidewalk",) * 5, "sidewalk_kerb_s", "road_line_s", "road_line_n", "sidewalk_kerb_n", "sidewalk")[y]

    car, walk = police.crowd_car, van.passer_by
    first.scenes(
        path,
        rows,
        (13 * TILE, 10 * TILE),
        names,
        lambda truck: [
            (0, lambda s: first.house(s, town, 4 * TILE)),
            (221, lambda s: truck.draw(s, (150, 208), "west")),
            (254, lambda s: car(s, (300, 240), "east", police.GREY)),
            (254, lambda s: car(s, (84, 240), "east", police.BROWN)),
            (160, lambda s: walk(s, (330, 153), "west", 2, police.COAT)),
            (172, lambda s: walk(s, (56, 165), "east", 5, "7a6a52")),
            (284, lambda s: kit.Mother().draw(s, (190, 278), 20.0)),
        ],
        "parked at the curb by the fire, at the size on screen",
    )


def driving(path, rows, ms=40, times=2):
    """The truck held in the middle while the road passes under it, heading east at its own speed, the body riding its
    bob. It ends where it began, after ten tiles and whole bobs; its speed and its bob as shown are handed back."""
    cell, at, side, gap, far = (84, 78), (42, 48), 90, 8, 10 * TILE
    count, bobs = round(far / first.SPEED * 1000.0 / ms), round(far / police.BOB)
    wide, high = (v * ZOOM * times for v in cell)
    page = Image.new("RGB", (side + wide + gap, gap + len(rows) * (high + gap)), kit.PAPER)
    pen = ImageDraw.Draw(page)
    for row, truck in enumerate(rows):
        kit.writer(22)(pen, (12, gap + row * (high + gap) + high // 2), truck.name, "lm")
    lanes = ("road_line_s", "road_line_n", "road", "road", "road")
    road = police.ground((cell[0] + 2 * TILE, cell[1] + 2 * TILE), lambda _x, y: lanes[y])
    road = road.quantize(6, dither=Image.Dither.NONE).convert("RGBA")
    frames = []
    for n in range(count):
        made, x = page.copy(), round(far * n / count * ZOOM) % (TILE * ZOOM)
        for row, truck in enumerate(rows):
            scene = road.crop((x, 0, x + cell[0] * ZOOM, cell[1] * ZOOM))
            truck.draw(scene, at, "east", bobs * police.BOB * n / count)
            made.paste(police.enlarged(scene, times), (side, gap + row * (high + gap)))
        frames.append(made)
    kit.save_clip(path, frames, [ms] * count)
    return {"pixels a second": round(far / (count * ms / 1000.0), 1), "a bob": round(far / bobs, 1)}


# --------------------------------------------------------------- the numbers ---


def wheels_differ(before, now, direction):
    """How many pixels differ at all between the two pictures of the wheels, which stay still while the body rides its
    bob: what is cut into them by mistake does not show while the truck stands."""
    both = []
    for truck in (before, now):
        made, scene = truck.picture(direction, True), Image.new("RGBA", (66, 70))
        scene.paste(made, ((66 - made.width) // 2, 70 - made.height))
        both.append(scene.get_flattened_data())
    return sum(old != new for old, new in zip(*both, strict=True))


def whole(truck, direction):
    """The truck's body and wheels on one canvas, its lowest row the canvas's."""
    body, scene = truck.picture(direction), Image.new("RGBA", (66, 70))
    for made in (body, truck.picture(direction, True)):
        scene.alpha_composite(made, ((66 - made.width) // 2, 70 - made.height))
    return scene


def red_of_the_bar(picture):
    """How many pixels show the bright red of the bar on the cab."""
    return sum(r > 200 and g < 70 and b < 60 and a > 200 for r, g, b, a in picture.get_flattened_data())


def compared(before, now):
    """What the railings change in each direction: how many rows higher the picture is, the lowest row in which a
    pixel differs by more than 3 of 255, counted from its top, and the bar on the cab. Blender's lines move by less from
    one model to another."""
    found = {}
    for direction in police.WAYS:
        old, new = whole(before, direction), whole(now, direction)
        (x0, top, x1, low), was = new.getbbox(), old.getbbox()
        differs = ImageChops.difference(old.convert("RGBa"), new.convert("RGBa")).point(lambda by: by > 3 and 255)
        found[direction] = {
            "size before": [was[2] - was[0], was[3] - was[1]],
            "size now": [x1 - x0, low - top],
            "rows higher": was[1] - top,
            "lowest row the same": was[3] == low,
            "pixels of the wheels' picture that differ": wheels_differ(before, now, direction),
            "lowest changed row, from the top": differs.getbbox(alpha_only=False)[3] - top,
            "bright red pixels of the bar, before and now": [red_of_the_bar(old), red_of_the_bar(new)],
        }
    return found


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--before", type=Path, required=True, help="what the first fire_truck.py wrote")
    parser.add_argument("--now", type=Path, required=True, help="what fire_truck.py beside this file wrote")
    parser.add_argument("--tries", type=Path, required=True, help="the folder of the folders low, close and two")
    parser.add_argument("--town", type=Path, required=True, help="the house's and the fire's drawings at 1x")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    options = parser.parse_args()
    out = options.out
    out.mkdir(parents=True, exist_ok=True)
    before, now = Truck(options.before, "Before"), Truck(options.now, "Now")
    sheet(out / "sheet.png", [before, now])
    beside_the_toy(out / "beside-the-toy.png", [before, now])
    tries(
        out / "tries.png",
        [
            ("A", Truck(options.now, "Tall, six slanted\nbars a side")),
            ("B", Truck(options.tries / "low", "Two thirds as tall,\nsix slanted bars\na side")),
            ("C", Truck(options.tries / "close", "Tall, ten bars a side,\nnearer the toy's count")),
            ("D", Truck(options.tries / "two", "Two ladders, one slid\ninto the other, as on\nthe toy")),
        ],
    )
    parked(out / "parked.png", [now, before], options.town)
    numbers = {"each direction": compared(before, now), "the clip": driving(out / "driving.webp", [before, now])}
    (out / "numbers.json").write_text(json.dumps(numbers, indent=1) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
