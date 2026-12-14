"""Shows the modelled police car beside today's and beside the crowd's modelled cars.

    uv run python compose.py --renders DIR --today DIR --out DIR

Run from the repository root. `--renders` holds what `police_car.py` wrote, `--today` today's drawings as
`tools/svg-preview.sh --scale 1` writes them. A scene is put together at two pixels for each pixel of a picture, the
size on screen, and enlarged from there in hard pixels. Only `render.png` is finer than the game draws, and says so.

Everything is stood and shaded as the game does it: the police car by `EventLook.body_anchor()`,
today's with its ovals (`GroundShape.paired_shadow_ovals()`), a crowd car and its long shadow by `CarLook`, and the new
police car's long shadow the same way. The helpers are the policeman's `compose.py` (quiet-puffin) and the crowd car's `sheet.py` (tiny-badger). The clip is
read back and compared with what was drawn; `numbers.json` has what was measured on the way.
"""

import argparse
import functools
import importlib.util
import json
import math
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw

EVIDENCE = Path(__file__).resolve().parent.parent


def script(folder, name):
    spec = importlib.util.spec_from_file_location(name, EVIDENCE / folder / f"{name}.py")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


kit = script("quiet-puffin-blender-policeman-2026-12-14", "compose")
crowd = script("tiny-badger-blender-car-parts-2026-12-13", "sheet")

ART = Path("art/illustrated/svg-transfer")
SHADOWS = Path("art/illustrated/long-shadows")
TILE, ZOOM, HARD = kit.TILE, kit.ZOOM, kit.HARD
WAYS = {name: way for name, (_view, way) in kit.DIRECTIONS.items()}
VIEWS = {name: (view, mirrored) for name, view, mirrored in crowd.DIRECTIONS}
STRAIGHT, ASLANT = ("east", "west", "south", "north"), ("south-east", "south-west", "north-east", "north-west")
SPEED = 74.0  # px a second: the route of `EventCatalogue._police_patrol()`
BOB, BOB_HIGH = 64.0, 1.0  # `WheelBob.WAVELENGTH` and `HEIGHT`
SPINE, ROUND = 9.0, 12.0  # the car's body, `GroundShape.segment(9.0, 12.0)`
EMPTY = {"side": 0, "front": 2, "back": 2, "front_diagonal": 2, "back_diagonal": 2}
COAT, GREY, GREEN, BROWN = "6b7a8c", "8d9299", "5f6b5c", "8a6f60"


def lift(gone):
    """`WheelBob.lift()`: how far the body has risen off its wheels after so much ground."""
    return BOB_HIGH * 0.5 * (1.0 - math.cos(math.tau * gone / BOB))


class Today:
    """Today's drawings; the west is the east mirrored."""

    name = "Today"

    def __init__(self, folder):
        self.folder = folder

    @functools.cache
    def picture(self, direction, wheels=False, phase=None):
        view, mirrored = VIEWS[direction]
        name = "police_car" + ("" if view == "side" else f"_{view}") + ("_wheels" if wheels else "")
        made = Image.open(self.folder / f"{name}@1x.png").convert("RGBA")
        return made.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if mirrored else made

    def draw(self, scene, at, direction, gone=0.0, rolled=0.0):
        """The car with its middle at `at`, its body where the bob has it after `gone` pixels of ground and its wheels
        where they are after `rolled`: the body rises, the wheels and the shadow do not."""
        ground_line = (at[0], at[1] + SPINE * abs(WAYS[direction][1]) + ROUND)
        self.shadow(scene, ground_line, direction)
        foot = (ground_line[0], ground_line[1] + EMPTY[VIEWS[direction][0]])
        for wheels in (False, True):
            made = self.picture(direction, wheels, self.phase(rolled))
            risen = 0.0 if wheels else lift(gone)
            kit.stand(scene, made, (foot[0], foot[1] - risen), (made.width / 2, made.height))

    def shadow(self, scene, ground_line, direction):
        """One oval for each pair of wheels."""
        along_x, along_y = WAYS[direction]
        half = (abs(along_y) * ROUND + abs(along_x) * SPINE * 0.6, ROUND * 0.4)
        for end in (-1.0, 1.0):
            behind = (along_y * SPINE * end - abs(along_y) * SPINE) * 0.6
            kit.oval(scene, (ground_line[0] + along_x * SPINE * end, ground_line[1] + behind), half)

    def phase(self, rolled):
        return None


class Modelled(Today):
    """The Blender car. With `turning`, the wheels with the spoke, at the step nearest to the ground covered."""

    def __init__(self, folder, name="New", turning=False):
        super().__init__(folder)
        self.name, self.turning = name, turning
        self.report = json.loads((folder / "report.json").read_text())

    @functools.cache
    def picture(self, direction, wheels=False, phase=None):
        name = f"police_car_{direction}" + ("_wheels" if wheels else "")
        if wheels and phase is not None:
            name = f"turning/{name}_{phase}"
        return Image.open(self.folder / f"{name}.png").convert("RGBA")

    def shadow(self, scene, ground_line, direction):
        """The long one pressed from the model, laid as `CarLook.cast_on()` lays the crowd car's."""
        anchor = self.report["shadow"]["anchor"]
        made = Image.open(self.folder / "shadow" / f"police_car_{direction}.png").convert("RGBA")
        shade(scene, made, (ground_line[0] - anchor[0], ground_line[1] - anchor[1]))

    def fine(self, direction):
        made = Image.open(self.folder / "large" / f"police_car_{direction}@16x.png").convert("RGBA")
        made.alpha_composite(
            Image.open(self.folder / "large" / f"police_car_{direction}_wheels@16x.png").convert("RGBA")
        )
        return made

    def half_turn(self):
        return math.pi * self.report["wheel"]

    def phase(self, rolled):
        steps = self.report["phases"]
        return math.floor(rolled / self.half_turn() * steps + 0.5) % steps if self.turning else None


def shade(scene, picture, corner):
    """A rendered shadow in `Palette.SHADOW`."""
    made = Image.new("RGBA", picture.size, kit.SHADOW[:3])
    made.putalpha(picture.getchannel("A").point([round(v * kit.SHADOW[3] / 255) for v in range(256)]))
    kit.stand(scene, made, corner, (0, 0))


def crowd_car(scene, at, direction, paint):
    """One of the crowd's cars with its middle at `at`, as `CarLook` draws it."""
    (along_x, along_y), (view, mirrored) = WAYS[direction], VIEWS[direction]
    down = 26.0 * abs(along_y) + 14.0 * abs(along_x)
    shadow = Image.open(SHADOWS / f"car_{direction}.png").convert("RGBA")
    shade(scene, shadow, (at[0] - 27.0, at[1] + down - 27.0))
    made = crowd.car(ART / "crowd", view, paint)
    if mirrored:
        made = made.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    kit.stand(scene, made, (at[0], at[1] + down + EMPTY[view]), (made.width / 2, made.height))


def walker(scene, at, direction, view):
    """Somebody of the crowd standing, as `WalkerFigure` draws them."""
    people = Path("art/illustrated/crowd-walkers")
    shade(scene, Image.open(SHADOWS / f"walker_{direction}_stand.png").convert("RGBA"), (at[0] - 26.0, at[1] - 7.0))
    made = crowd.tinted(Image.open(people / f"walker_{view}_body_stand.png").convert("RGBA"), COAT)
    made.alpha_composite(Image.open(people / f"walker_{view}_trim_stand.png").convert("RGBA"))
    kit.stand(scene, made, (at[0], at[1] + 7.0), (made.width / 2, made.height))


@functools.cache
def tile(name, plain=False):
    made = Image.open(ART / f"tiles/{name}.png").convert("RGB")
    return (made.quantize(2, kmeans=3, dither=Image.Dither.NONE) if plain else made).convert("RGBA")


def ground(size, names, plain=False):
    """Tiles by their place, `names(column, row)`, at the size on screen."""
    made = Image.new("RGBA", size)
    for x in range(0, size[0], TILE):
        for y in range(0, size[1], TILE):
            kit.lay(made, tile(names(x // TILE, y // TILE), plain), (x, y))
    return made.resize((size[0] * ZOOM, size[1] * ZOOM), HARD)


def enlarged(scene, times):
    return scene.resize((scene.width * times, scene.height * times), HARD).convert("RGB")


# ---------------------------------------------------------------- the stills ---


def sheet(path, rows):
    """Each direction: the police car and, beside it, one of the crowd's, on the road; today's above the new."""
    cell, middle, times, side, gap = (112, 58), 28, 2, 90, 8
    wide, high = (v * ZOOM * times for v in cell)
    page = Image.new("RGB", (side + 4 * (wide + gap) + 6, 64 + 2 * (30 + len(rows) * (high + gap)) + 4), kit.PAPER)
    pen = ImageDraw.Draw(page)
    kit.writer(26)(pen, (14, 8), "The police car, today's drawing above and the model below")
    kit.writer(16, kit.SOFT)(
        pen,
        (14, 40),
        "In the game's own pixels, enlarged. At the right of each, one of the crowd's cars as the game draws it. The new car casts a long shadow, as that one does.",
    )
    y = 64
    for group in (STRAIGHT, ASLANT):
        for column, direction in enumerate(group):
            kit.writer(20)(pen, (side + column * (wide + gap), y + 4), direction)
        y += 30
        for car in rows:
            kit.writer(22)(pen, (14, y + high // 2), car.name, "lm")
            for column, direction in enumerate(group):
                scene = ground(cell, lambda _x, _y: "road")
                # Every picture stands on one line, whatever its middle's height over it.
                down = abs(WAYS[direction][1])
                crowd_car(
                    scene,
                    (84, 50 - 14 * (1 - down) - 26 * down if down in (0.0, 1.0) else 50 - 40 * down),
                    direction,
                    GREY,
                )
                car.draw(scene, (middle, 50 - ROUND - SPINE * down), direction)
                page.paste(enlarged(scene, times), (side + column * (wide + gap), y))
            y += high + gap
    kit.keep(page, path)


def street(path, rows):
    """One junction with the police car driving every way it is seen, among the crowd's cars; at the size on screen."""
    size = (15 * TILE, 10 * TILE)

    def names(x, y):
        in_row, in_column = 3 <= y <= 6, 8 <= x <= 11
        if in_row and in_column:
            return "road"
        if in_row:
            return "crossing_h" if x in (7, 12) else {4: "road_line_s", 5: "road_line_n"}.get(y, "road")
        if in_column:
            return "crossing_v" if y in (2, 7) else {9: "road_line_e", 10: "road_line_w"}.get(x, "road")
        if x in (7, 12) and y not in (2, 7):
            return "sidewalk_kerb_e" if x == 7 else "sidewalk_kerb_w"
        return {2: "sidewalk_kerb_s", 7: "sidewalk_kerb_n"}.get(y, "sidewalk") if x not in (7, 12) else "sidewalk"

    margin, head = 12, 34
    page = Image.new("RGB", (size[0] * ZOOM + 2 * margin, len(rows) * (size[1] * ZOOM + head) + margin), kit.PAPER)
    pen = ImageDraw.Draw(page)
    for row, car in enumerate(rows):
        scene = ground(size, names)
        tree = Image.open(ART / "props/tree_a.png").convert("RGBA")
        here = [
            (56, lambda s: walker(s, (60, 84), "south", "front")),
            (64, lambda s: crowd_car(s, (46, 128), "west", GREEN)),
            (64, lambda s: car.draw(s, (150, 128), "west")),
            (128, lambda s: crowd_car(s, (180, 192), "east", BROWN)),
            (128, lambda s: car.draw(s, (112, 192), "east")),
            (40, lambda s: car.draw(s, (288, 44), "south")),
            (130, lambda s: car.draw(s, (306, 140), "south-west")),
            (200, lambda s: car.draw(s, (352, 190), "north-east")),
            (260, lambda s: car.draw(s, (352, 280), "north")),
            (261, lambda s: crowd_car(s, (288, 282), "south", GREY)),
            (30, lambda s: crowd_car(s, (352, 40), "north", GREEN)),
        ]
        for _y, draw in sorted(here, key=lambda one: one[0]):
            draw(scene)
        kit.oval(scene, (100, 268), (14.0, 5.6))
        kit.stand(scene, tree, (100, 268), (tree.width / 2, tree.height))
        top = row * (size[1] * ZOOM + head)
        kit.writer(20)(pen, (margin, top + 7), f"{car.name}, among the crowd's cars, at the size on screen")
        page.paste(scene.convert("RGB"), (margin, top + head))
    kit.keep(page, path)


def parts(path, car):
    """The pictures the game would hold: body and wheels apart, and put together at rest and risen a pixel."""
    cell, times, side = (56, 52), 4, 130
    page = Image.new("RGB", (side + 8 * cell[0] * times + 12, 84 + 4 * (cell[1] * times + 6)), kit.PAPER)
    pen = ImageDraw.Draw(page)
    kit.writer(26)(pen, (14, 10), "The new police car's pictures: the body, the wheels, and the two put together")
    for column, direction in enumerate(WAYS):
        kit.writer(18)(pen, (side + (column + 0.5) * cell[0] * times, 52), direction, "ma")
    for row, (words, shown) in enumerate(
        [
            ("the body", [(False, 0)]),
            ("the wheels", [(True, 0)]),
            ("at rest", [(False, 0), (True, 0)]),
            ("driving, the\nbody risen\na pixel", [(False, 1), (True, 0)]),
        ]
    ):
        strip = Image.new("RGBA", (8 * cell[0], cell[1]), "#4a474c")
        for column, direction in enumerate(WAYS):
            for wheels, risen in shown:
                made = car.picture(direction, wheels)
                kit.lay(
                    strip,
                    made,
                    (
                        column * cell[0] + (cell[0] - made.width) // 2,
                        cell[1] - 4 + EMPTY[VIEWS[direction][0]] - made.height - risen,
                    ),
                )
        y = 78 + row * (cell[1] * times + 6)
        kit.writer(17)(pen, (14, y + cell[1] * times // 2), words, "lm")
        page.paste(enlarged(strip, times), (side, y))
    kit.keep(page, path)


def render(path, car):
    """The model's own render, finer than anything the game draws."""
    fine, cell = 8, (54, 46)
    page = Image.new("RGB", (4 * cell[0] * fine + 24, 70 + 2 * (cell[1] * fine + 30)), kit.PAPER)
    pen = ImageDraw.Draw(page)
    kit.writer(26)(pen, (14, 8), "The model's render: eight times finer than the game, which never draws this")
    for n, direction in enumerate(WAYS):
        made = car.fine(direction).convert("RGBa")
        made = made.resize((made.width * fine // 16, made.height * fine // 16), kit.MEAN).convert("RGBA")
        scene = Image.new("RGBA", (cell[0] * fine, cell[1] * fine), "#4a474c")
        empty = EMPTY[VIEWS[direction][0]]
        kit.lay(scene, made, ((scene.width - made.width) // 2, (cell[1] - 1 + empty) * fine - made.height))
        x, y = 12 + n % 4 * scene.width, 50 + n // 4 * (scene.height + 30)
        kit.writer(18)(pen, (x + scene.width // 2, y + 4), direction, "ma")
        page.paste(scene.convert("RGB"), (x, y + 28))
    kit.keep(page, path)


# ------------------------------------------------------------------ the clip ---


def driving(path, rows, ms=40, times=2):
    """The car held in the middle while the road passes under it at its own speed, the body riding its bob.

    It ends where it began: after whole tiles, whole bobs and whole half turns of a wheel, so a bob and a half turn
    are up to about one in a hundred off their own length, which is returned.
    """
    cell, middle, side, gap, head = (68, 60), (34, 36), 190, 8, 34
    ways = {"east": 10 * TILE, "south-west": 7 * TILE * math.sqrt(2.0)}
    count = round(10 * TILE / SPEED * 1000.0 / ms)
    wide, high = (v * ZOOM * times for v in cell)
    page = Image.new("RGB", (side + len(ways) * (wide + gap), head + len(rows) * (high + gap)), kit.PAPER)
    pen = ImageDraw.Draw(page)
    for column, direction in enumerate(ways):
        kit.writer(18)(pen, (side + column * (wide + gap), 8), direction)
    for row, (words, _car) in enumerate(rows):
        kit.writer(17)(pen, (10, head + row * (high + gap) + high // 2), words, "lm")
    road = ground(tuple(v + 2 * TILE for v in cell), lambda _x, _y: "road", plain=True)
    frames, off = [], {}
    for n in range(count):
        made = page.copy()
        for column, (direction, far) in enumerate(ways.items()):
            bobs, halves = round(far / BOB), round(far / rows[-1][1].half_turn())
            off[direction] = {
                "pixels a second": round(far / (count * ms / 1000.0), 1),
                "a bob": round(far / bobs, 1),
                "half a turn of a wheel": round(far / halves, 2),
            }
            x, y = (
                round(math.copysign(far * n / count * abs(v), v) * ZOOM) % (TILE * ZOOM) if v else 0
                for v in WAYS[direction]
            )
            for row, (_words, car) in enumerate(rows):
                scene = road.crop((x, y, x + cell[0] * ZOOM, y + cell[1] * ZOOM))
                # The bob and the wheels each on their own whole number of turns.
                gone, rolled = bobs * BOB * n / count, halves * rows[-1][1].half_turn() * n / count
                car.draw(scene, middle, direction, gone, rolled)
                made.paste(enlarged(scene, times), (side + column * (wide + gap), head + row * (high + gap)))
        frames.append(made)
    kit.save_clip(path, frames, [ms] * count)
    return off


# --------------------------------------------------------------- the numbers ---


def whole(car, direction):
    made = car.picture(direction).copy()
    made.alpha_composite(car.picture(direction, True))
    return made


def mirrored(car):
    """How many of a western picture's pixels a mirrored eastern one gets wrong, by more than 24 of 255."""
    wrong = {}
    for west, east in (("west", "east"), ("south-west", "south-east"), ("north-west", "north-east")):
        true, flipped = whole(car, west), whole(car, east).transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        apart = functools.reduce(
            ImageChops.lighter, ImageChops.difference(true.convert("RGBa"), flipped.convert("RGBa")).split()
        )
        solid = sum(a > 0 for a in true.getchannel("A").tobytes())
        wrong[west] = f"{sum(v > 24 for v in apart.tobytes())} of {solid}"
    return wrong


def measured(car):
    """The size of the drawing in each direction, from its first to its last pixel that is at least half solid."""
    sizes = {}
    for direction in WAYS:
        box = whole(car, direction).getchannel("A").point([255 * (v > 127) for v in range(256)]).getbbox()
        sizes[direction] = [box[2] - box[0], box[3] - box[1]]
    return sizes


def open_road(car):
    """The most road that shows through a pixel inside the car, at rest and with the body risen a pixel."""
    most = {}
    for words, risen in (("at rest", 0), ("risen", 1)):
        shares = []
        for direction in WAYS:
            body = car.picture(direction)
            made = Image.new("RGBA", body.size)
            made.alpha_composite(body, (0, 0), (0, risen))
            made.alpha_composite(car.picture(direction, True))
            shares.append(crowd.open_to_the_road(made))
        most[words] = round(max(shares), 3)
    return most


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--renders", type=Path, required=True, help="what police_car.py wrote")
    parser.add_argument("--today", type=Path, required=True, help="today's drawings at 1x")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    options = parser.parse_args()
    out = options.out
    out.mkdir(parents=True, exist_ok=True)
    today, new, rolling = Today(options.today), Modelled(options.renders), Modelled(options.renders, turning=True)
    sheet(out / "sheet.png", [today, new])
    street(out / "street.png", [new, today])
    parts(out / "parts.png", new)
    render(out / "render.png", new)
    clip = driving(
        out / "driving.webp",
        [
            ("Today", today),
            ("A. New, the wheels\nheld, as the game\ndraws every car", new),
            ("B. New, the wheels\nturning", rolling),
        ],
    )
    numbers = {
        "size of the drawing, today": measured(today),
        "size of the drawing, new": measured(new),
        "pixels a mirrored picture would get wrong": mirrored(new),
        "road showing inside the car": open_road(new),
        "the clip": clip,
    }
    (out / "numbers.json").write_text(json.dumps(numbers, indent=1) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
