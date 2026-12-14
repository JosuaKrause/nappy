"""Shows the modelled fire truck beside today's and beside the crowd's modelled cars.

    uv run python compose.py --renders DIR --blue DIR --police DIR --today DIR --out DIR

Run from the repository root. `--renders` holds what `fire_truck.py` wrote, `--blue` the same with `--lamp blue`,
`--police` what `police_car.py` wrote, and `--today` today's drawings as `tools/svg-preview.sh --scale 1` writes them. A
scene is put together at two pixels for each pixel of a picture, the size on screen, and enlarged in hard pixels. Only
`render.png` is finer than the game draws, and says so.

Everything is stood and shaded as the game does it: the truck by `EventLook.body_anchor()`, today's with its two ovals
(`GroundShape.paired_shadow_ovals()`) and, from the front and behind, its wheels under its body, the new one with its
long shadow laid as `CarLook.cast_on()` lays a crowd car's. The cars, the people, the ground and the pages are drawn by
the police car's and the delivery van's `compose.py`, run from their own folders. The clip is read back and compared
with what was drawn; `numbers.json` has what was measured on the way.
"""

import argparse
import functools
import importlib.util
import json
import math
from pathlib import Path

from PIL import Image, ImageDraw

EVIDENCE = Path(__file__).resolve().parent.parent


def script(folder, name):
    spec = importlib.util.spec_from_file_location(name, EVIDENCE / folder / "compose.py")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


police = script("brisk-toad-blender-police-car-2026-12-14", "police_compose")
van = script("brisk-toad-blender-delivery-van-2026-12-14", "van_compose")
kit, WAYS, VIEWS, TILE, ZOOM, HARD = police.kit, police.WAYS, police.VIEWS, police.TILE, police.ZOOM, police.HARD

ROAD = "#4a474c"
SPEED = 190.0  # px a second: the route of `EventCatalogue._fire_truck()`
SPINE, ROUND = 16.0, 13.0  # its body, `GroundShape.segment(16.0, 13.0)`
BRICK = "6d5a4a"


class Today:
    """Today's drawings. The side is drawn facing west and mirrored for the east, the others the other way round."""

    name = "Today"
    # Rows under the tires, `EventPictures.FIRE_ENGINE_CANVAS_BOTTOM_MARGIN`.
    EMPTY = {"side": 1, "front": 5, "back": 5, "front_diagonal": 4, "back_diagonal": 4}

    def __init__(self, folder):
        self.folder = folder

    @functools.cache
    def picture(self, direction, wheels=False):
        view, mirrored = VIEWS[direction]
        name = "fire_engine" + ("" if view == "side" else f"_{view}") + ("_wheels" if wheels else "")
        made = Image.open(self.folder / f"{name}@1x.png").convert("RGBA")
        return made.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if mirrored != (view == "side") else made

    def empty(self, direction):
        return self.EMPTY[VIEWS[direction][0]]

    def layers(self, direction):
        """Whether each layer is the wheels, the lower one first (`EventPictures.WHEELS_BEHIND_THE_BODY`)."""
        return (True, False) if direction in ("south", "north") else (False, True)

    def line(self, direction):
        """How far under its middle the truck meets the ground, `EventLook._ground_line()`."""
        return SPINE * abs(WAYS[direction][1]) + ROUND

    def draw(self, scene, at, direction, gone=0.0):
        """The truck with its middle at `at`, its body where the bob has it after `gone` pixels of ground: the body
        rises, the wheels and the shadow do not."""
        x, y = at[0], at[1] + self.line(direction)
        self.shadow(scene, (x, y), direction)
        for wheels in self.layers(direction):
            made = self.picture(direction, wheels)
            risen = 0.0 if wheels else police.lift(gone)
            kit.stand(scene, made, (x, y + self.empty(direction) - risen), (made.width / 2, made.height))

    def on_line(self, scene, x, line, direction):
        """The truck with its tires on a line of the picture."""
        self.draw(scene, (x, line - self.line(direction)), direction)

    def shadow(self, scene, foot, direction):
        """One oval for each pair of wheels."""
        along_x, along_y = WAYS[direction]
        half = (abs(along_y) * ROUND + abs(along_x) * min(SPINE, ROUND) * 0.6, ROUND * 0.4)
        for end in (-1.0, 1.0):
            behind = (along_y * SPINE * end - abs(along_y) * SPINE) * 0.6
            kit.oval(scene, (foot[0] + along_x * SPINE * end, foot[1] + behind), half)


class Modelled(Today):
    """The Blender truck."""

    name = "New"

    def __init__(self, folder):
        super().__init__(folder)
        self.report = json.loads((folder / "report.json").read_text())

    @functools.cache
    def picture(self, direction, wheels=False):
        part = "wheels" if wheels else "body"
        return Image.open(self.folder / f"fire_truck_{direction}_{part}.png").convert("RGBA")

    def empty(self, direction):
        return self.report["empty rows"][direction]

    def layers(self, _direction):
        return (False, True)

    def shadow(self, scene, foot, direction):
        anchor = self.report["shadow"]["anchor"]
        made = Image.open(self.folder / "shadow" / f"fire_truck_{direction}.png").convert("RGBA")
        police.shade(scene, made, (foot[0] - anchor[0], foot[1] - anchor[1]))


def five_times(scene):
    """A scene at the size on screen, as the pictures' own pixels five times enlarged."""
    size = (scene.width // ZOOM, scene.height // ZOOM)
    return scene.resize(size, HARD).resize((size[0] * 5, size[1] * 5), HARD).convert("RGB")


# ---------------------------------------------------------------- the stills ---


def sheet(path, rows):
    """Each direction: the truck and, beside it, one of the crowd's cars, on the road; today's above the new."""
    cell, middle, beside, line, side, gap = (134, 78), 38, 104, 68, 90, 8
    wide, high = (v * 5 for v in cell)
    page = Image.new("RGB", (side + 4 * (wide + gap) + 6, 72 + 2 * (36 + len(rows) * (high + gap)) + 4), kit.PAPER)
    pen = ImageDraw.Draw(page)
    kit.writer(30)(pen, (14, 6), "The fire truck, today's drawing above and the model below")
    words = (
        "In the game's own pixels, five times enlarged. At the right of each, one of the crowd's cars as drawn today."
    )
    kit.writer(20, kit.SOFT)(pen, (14, 44), words)
    y = 72
    for group in (police.STRAIGHT, police.ASLANT):
        for column, direction in enumerate(group):
            kit.writer(24)(pen, (side + column * (wide + gap), y + 4), direction)
        y += 36
        for truck in rows:
            kit.writer(24)(pen, (12, y + high // 2), truck.name, "lm")
            for column, direction in enumerate(group):
                scene = police.ground(cell, lambda _x, _y: "road")
                van.car_on(scene, beside, line, direction, police.GREY)
                truck.on_line(scene, middle, line, direction)
                page.paste(five_times(scene), (side + column * (wide + gap), y))
            y += high + gap
    kit.keep(page, path)


def lamps(path, rows):
    """The bar on the cab in two colors, for the player to choose from."""
    cell, gap, side = (74, 78), 8, 50
    ways = ("south", "south-east", "east", "north-east", "north")
    wide, high = (v * 5 for v in cell)
    page = Image.new("RGB", (side + len(ways) * (wide + gap), gap + len(rows) * (high + gap)), kit.PAPER)
    pen = ImageDraw.Draw(page)
    for row, (letter, truck) in enumerate(rows):
        y = gap + row * (high + gap)
        kit.writer(40)(pen, (10, y + high // 2), letter, "lm")
        for column, direction in enumerate(ways):
            scene = police.ground(cell, lambda _x, _y: "road")
            truck.on_line(scene, 38, 68, direction)
            page.paste(five_times(scene), (side + column * (wide + gap), y))
    kit.keep(page, path)


def scenes(path, rows, size, names, things, words):
    """One scene at the size on screen for each truck, each thing drawn by how far down it stands, the top first."""
    margin, head = 12, 34
    page = Image.new("RGB", (size[0] * ZOOM + 2 * margin, len(rows) * (size[1] * ZOOM + head) + margin), kit.PAPER)
    pen = ImageDraw.Draw(page)
    for row, truck in enumerate(rows):
        scene = police.ground(size, names)
        for _down, draw in sorted(things(truck), key=lambda one: one[0]):
            draw(scene)
        top = row * (size[1] * ZOOM + head)
        kit.writer(20)(pen, (margin, top + 7), f"{truck.name}, {words}")
        page.paste(scene.convert("RGB"), (margin, top + head))
    kit.keep(page, path)


def street(path, rows):
    """A crossing of two streets with the truck driving through, among the crowd's modelled cars and people."""

    def names(x, y):
        in_row, in_column = y in (3, 4), x in (8, 9)
        if in_row and in_column:
            return "road"
        if in_row:
            return "crossing_h" if x in (7, 10) else ("road_line_s", "road_line_n")[y - 3]
        if in_column:
            return "crossing_v" if y in (2, 5) else ("road_line_e", "road_line_w")[x - 8]
        if y in (2, 5) and x not in (7, 10):
            return "sidewalk_kerb_s" if y == 2 else "sidewalk_kerb_n"
        if x in (7, 10) and y not in (2, 5):
            return "sidewalk_kerb_e" if x == 7 else "sidewalk_kerb_w"
        return "sidewalk"

    car, walk = police.crowd_car, van.passer_by
    scenes(
        path,
        rows,
        (14 * TILE, 8 * TILE),
        names,
        lambda truck: [
            (58, lambda s: walk(s, (60, 51), "east", 1, police.COAT)),
            (80, lambda s: walk(s, (196, 73), "west", 5, "7a6a52")),
            (126, lambda s: car(s, (52, 112), "west", police.GREEN)),
            (126, lambda s: car(s, (150, 112), "west", police.GREY)),
            (157, lambda s: truck.draw(s, (134, 144), "east")),
            (158, lambda s: car(s, (44, 144), "east", police.BROWN)),
            (79, lambda s: truck.draw(s, (272, 50), "south")),
            (229, lambda s: truck.draw(s, (304, 200), "north")),
            (154, lambda s: truck.draw(s, (388, 112), "west")),
            (66, lambda s: car(s, (304, 40), "north", police.GREEN)),
            (218, lambda s: car(s, (272, 192), "south", police.GREY)),
            (184, lambda s: walk(s, (176, 177), "east", 3, "7a6a52")),
            (190, lambda s: walk(s, (356, 183), "west", 6, police.COAT)),
            (224, lambda s: kit.Mother().draw(s, (70, 218), 20.0)),
        ],
        "driving among the crowd's cars, at the size on screen",
    )


def house(scene, folder, high):
    """A house along the top of the scene with its front on fire, as `FireLook._draw_fire()` stands flames and smoke."""

    def drawn(name):
        return Image.open(folder / f"{name}@1x.png").convert("RGBA")

    for x in range(0, scene.width // ZOOM, TILE):
        for y in range(0, high, TILE):
            kit.stand(scene, police.crowd.tinted(drawn("wall"), BRICK), (x, y), (0, 0))
            if y + TILE == high:
                kit.stand(scene, drawn("wall_base"), (x, y), (0, 0))
            elif x // TILE % 2:
                kit.stand(scene, drawn("window_lit" if x // TILE % 4 == 1 else "window_dark"), (x, y), (0, 0))
    west, east = 1.5 * TILE, 9.5 * TILE
    count = math.ceil((east - west - 22.0) / 14.0) + 1
    for n in range(count):
        tall = (60.0 + n % 2 * 26.0) * (1.0 + 0.25 * math.sin(n * 1.7))
        x = west + 11.0 + n * (east - west - 22.0) / (count - 1)
        kit.stand(scene, drawn("flame"), (x, high), (11.0, tall), (22.0, tall))
    for n in range(3):
        kit.stand(
            scene, drawn("steam"), (west + (east - west) * (n + 0.5) / 3, high - 86.0), (20.0, 60.0), (40.0, 60.0)
        )


def parked(path, rows, folder, patrol):
    """The truck where it stands for the rest of the day: in the lane at the curb on the fire's side of the street
    (`CityMap.kerb_across_from()`), with the modelled police car behind it."""

    def names(_x, y):
        return (*("sidewalk",) * 5, "sidewalk_kerb_s", "road_line_s", "road_line_n", "sidewalk_kerb_n", "sidewalk")[y]

    car, walk = police.crowd_car, van.passer_by
    scenes(
        path,
        rows,
        (13 * TILE, 10 * TILE),
        names,
        lambda truck: [
            (0, lambda s: house(s, folder, 4 * TILE)),
            (221, lambda s: truck.draw(s, (150, 208), "west")),
            (220, lambda s: patrol.draw(s, (236, 208), "west")),
            (254, lambda s: car(s, (300, 240), "east", police.GREY)),
            (254, lambda s: car(s, (84, 240), "east", police.BROWN)),
            (160, lambda s: walk(s, (330, 153), "west", 2, police.COAT)),
            (172, lambda s: walk(s, (56, 165), "east", 5, "7a6a52")),
            (284, lambda s: kit.Mother().draw(s, (190, 278), 20.0)),
            (290, lambda s: walk(s, (330, 283), "west", 4, "7a6a52")),
        ],
        "parked at the curb by the fire, the modelled police car behind it, at the size on screen",
    )


def parts(path, truck):
    """The pictures the game would hold: the body and the wheels apart, and together at rest and risen a pixel."""
    cell, times, side = (68, 64), 3, 150
    page = Image.new("RGB", (side + 8 * cell[0] * times + 12, 84 + 4 * (cell[1] * times + 6)), kit.PAPER)
    pen = ImageDraw.Draw(page)
    kit.writer(26)(pen, (14, 10), "The new fire truck's pictures: the body, the wheels, and the two put together")
    for column, direction in enumerate(WAYS):
        kit.writer(18)(pen, (side + (column + 0.5) * cell[0] * times, 52), direction, "ma")
    together = [("at rest", 0), ("driving, the\nbody risen\na pixel", 1)]
    rows = [("the body", [(False, 0)]), ("the wheels", [(True, 0)])]
    rows += [(words, [(False, risen), (True, 0)]) for words, risen in together]
    for row, (words, shown) in enumerate(rows):
        strip = Image.new("RGBA", (8 * cell[0], cell[1]), ROAD)
        for column, direction in enumerate(WAYS):
            for wheels, risen in shown:
                made = truck.picture(direction, wheels)
                x = column * cell[0] + (cell[0] - made.width) // 2
                kit.lay(strip, made, (x, cell[1] - 2 + truck.empty(direction) - made.height - risen))
        y = 78 + row * (cell[1] * times + 6)
        kit.writer(17)(pen, (14, y + cell[1] * times // 2), words, "lm")
        page.paste(police.enlarged(strip, times), (side, y))
    kit.keep(page, path)


def render(path, truck):
    """The model's own render, finer than anything the game draws."""
    fine, cell = 7, (68, 64)
    page = Image.new("RGB", (4 * cell[0] * fine + 24, 62 + 2 * (cell[1] * fine + 30)), kit.PAPER)
    pen = ImageDraw.Draw(page)
    kit.writer(26)(pen, (14, 8), "The model's render: seven times finer than the game, which never draws this")
    for n, direction in enumerate(WAYS):
        made = Image.open(truck.folder / "large" / f"fire_truck_{direction}.png").convert("RGBa")
        made = made.resize((made.width * fine // 16, made.height * fine // 16), kit.MEAN).convert("RGBA")
        scene = Image.new("RGBA", (cell[0] * fine, cell[1] * fine), ROAD)
        foot = (cell[1] - 2 + truck.empty(direction)) * fine
        kit.lay(scene, made, ((scene.width - made.width) // 2, foot - made.height))
        x, y = 12 + n % 4 * scene.width, 50 + n // 4 * (scene.height + 30)
        kit.writer(18)(pen, (x + scene.width // 2, y + 4), direction, "ma")
        page.paste(scene.convert("RGB"), (x, y + 28))
    kit.keep(page, path)


# ------------------------------------------------------------------ the clip ---


def driving(path, rows, ms=40, times=2):
    """The truck held in the middle while the road passes under it at its own speed, the body riding its bob.

    It ends where it began, after whole tiles and whole bobs, so the speed and the bob are a little off their own, which
    is returned.
    """
    cell, middle, side, gap, head = (84, 78), {"east": (42, 48), "south-west": (42, 44)}, 80, 8, 34
    tiles = {"east": (10, 10 * TILE), "south-west": (7, 7 * TILE * math.sqrt(2.0))}
    count = round(10 * TILE / SPEED * 1000.0 / ms)
    wide, high = (v * ZOOM * times for v in cell)
    page = Image.new("RGB", (side + len(tiles) * (wide + gap), head + len(rows) * (high + gap)), kit.PAPER)
    pen = ImageDraw.Draw(page)
    for column, direction in enumerate(tiles):
        kit.writer(18)(pen, (side + column * (wide + gap), 8), direction)
    for row, truck in enumerate(rows):
        kit.writer(20)(pen, (10, head + row * (high + gap) + high // 2), truck.name, "lm")

    def road(direction):
        """Heading east in its lane, with the line down the middle of the street; aslant on the bare road."""
        size = tuple(v + 2 * TILE for v in cell)
        if direction == "east":
            lanes = ("road_line_s", "road_line_n", "road", "road", "road")
            return police.ground(size, lambda _x, y: lanes[y]).quantize(6, dither=Image.Dither.NONE).convert("RGBA")
        return police.ground(size, lambda _x, _y: "road", plain=True)

    roads, frames, off = {direction: road(direction) for direction in tiles}, [], {}
    for n in range(count):
        made = page.copy()
        for column, (direction, (_count, far)) in enumerate(tiles.items()):
            bobs = round(far / police.BOB)
            off[direction] = {
                "pixels a second": round(far / (count * ms / 1000.0), 1),
                "a bob": round(far / bobs, 1),
            }
            x, y = (
                round(math.copysign(far * n / count * abs(v), v) * ZOOM) % (TILE * ZOOM) if v else 0
                for v in WAYS[direction]
            )
            for row, truck in enumerate(rows):
                scene = roads[direction].crop((x, y, x + cell[0] * ZOOM, y + cell[1] * ZOOM))
                truck.draw(scene, middle[direction], direction, bobs * police.BOB * n / count)
                made.paste(police.enlarged(scene, times), (side + column * (wide + gap), head + row * (high + gap)))
        frames.append(made)
    kit.save_clip(path, frames, [ms] * count)
    return off


# --------------------------------------------------------------- the numbers ---


def road_inside(truck):
    """The most road that shows through a pixel inside the truck, at rest and with the body risen a pixel. Under the
    end of the ladder that stands out over the tail it is the road behind the truck."""
    most = {}
    for direction in WAYS:
        body, wheels, shares = truck.picture(direction), truck.picture(direction, True), []
        for risen in (0, 1):
            made = Image.new("RGBA", body.size)
            made.alpha_composite(body, (0, 0), (0, risen))
            made.alpha_composite(wheels)
            shares.append(round(police.crowd.open_to_the_road(made), 3))
        most[direction] = shares
    return most


def memory(truck, ways):
    """What a set of pictures takes as pixels of four bytes, in KiB, before the atlas trims them."""
    made = [truck.picture(direction, wheels) for direction in ways for wheels in (False, True)]
    return round(sum(one.width * one.height for one in made) * 4 / 1024)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--renders", type=Path, required=True, help="what fire_truck.py wrote")
    parser.add_argument("--blue", type=Path, required=True, help="what fire_truck.py --lamp blue wrote")
    parser.add_argument("--police", type=Path, required=True, help="what police_car.py wrote")
    parser.add_argument("--today", type=Path, required=True, help="today's drawings at 1x")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    options = parser.parse_args()
    out = options.out
    out.mkdir(parents=True, exist_ok=True)
    today, new, blue = Today(options.today), Modelled(options.renders), Modelled(options.blue)
    sheet(out / "sheet.png", [today, new])
    street(out / "street.png", [new, today])
    parked(out / "parked.png", [new, today], options.today, police.Modelled(options.police))
    lamps(out / "lamps.png", [("A", new), ("B", blue)])
    parts(out / "parts.png", new)
    render(out / "render.png", new)
    clip = driving(out / "driving.webp", [today, new])
    canvas = new.report["shadow"]["canvas"]
    numbers = {
        "size of the drawing, today": police.measured(today),
        "size of the drawing, new": police.measured(new),
        "pixels a mirrored picture would get wrong": police.mirrored(new),
        "road showing through a pixel inside the truck, at rest and risen": road_inside(new),
        "KiB of pixels": {
            "today, ten pictures": memory(today, ("east", "south", "north", "south-east", "north-east")),
            "new, sixteen pictures": memory(new, WAYS),
            "the eight shadows": round(8 * canvas[0] * canvas[1] * 4 / 1024),
        },
        "the clip": clip,
    }
    (out / "numbers.json").write_text(json.dumps(numbers, indent=1) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
