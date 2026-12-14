"""Shows the modelled army truck beside today's, in a column down the main road, and beside the trucks it has to be told
from.

    uv run python compose.py --renders DIR --today DIR --plain DIR --boxy DIR --fire DIR --footprints FILE --out DIR

Run from the repository root. `--renders` holds what `army_truck.py` wrote, `--today` today's drawings as
`tools/svg-preview.sh --scale 1` writes them, `--plain`, `--boxy` and `--fire` the two delivery vehicles and the fire
truck as their own scripts wrote them, and `--footprints` the ground the model covers (the README says how). A scene is
put together at two pixels for each pixel of a picture, the size on screen, and enlarged from there in hard pixels. Only
`render.png` is finer than the game draws, and says so.

The truck is stood as the game stands it (`EventLook._draw_eight_view()`): the bottom of its picture on its spot,
today's with its two ovals (`GroundShape.paired_shadow_ovals()`) and the new one with its long shadow laid as a crowd
car's. The streets, the cars and the people are drawn by the `compose.py` of the unmarked van, the delivery van and the
police car (brisk-toad), run from their own folders. The clips are read back and compared with what was drawn;
`numbers.json` has what was measured on the way.
"""

import argparse
import functools
import importlib.util
import json
import math
from pathlib import Path

from PIL import Image, ImageDraw

UNMARKED = Path(__file__).resolve().parent.parent / "brisk-toad-blender-unmarked-van-2026-12-14" / "compose.py"
spec = importlib.util.spec_from_file_location("unmarked_compose", UNMARKED)
unmarked = importlib.util.module_from_spec(spec)
spec.loader.exec_module(unmarked)
plain, police, kit, titled = unmarked.plain, unmarked.police, unmarked.kit, unmarked.titled
WAYS, VIEWS, TILE, ZOOM = plain.WAYS, plain.VIEWS, plain.TILE, plain.ZOOM

REACH = 26.0 * 0.6  # its body's 26 pixels (`EventCatalogue._military_convoy()`) by `GroundShape.POINT_WHEEL_SHARE`
LORRY_REACH = 28.0 * 0.6  # and the reversing truck's
SPEED, TRUCKS, SPACING = 120.0, 3, 128.0  # the row's route, `Tuning.COLUMN_TRUCKS` and `COLUMN_SPACING`
WHEEL_STEPS, STRIDE = unmarked.WHEEL_STEPS, unmarked.STRIDE
# The cast of act IV (`Palette._ACT_TINT`), when the trucks come, which lies over the whole day (`City.set_daylight()`),
# and the last of the daylight (`Palette.LIGHT_DUSK`) under it.
CAST = (0.88, 0.79, 0.75)
DUSK = tuple(light * cast for light, cast in zip((0.52, 0.54, 0.74), CAST, strict=True))
CELL = (74, 68)  # the piece of road round a truck


def lit(scene, light):
    """A scene in a light: every color times it, as `CanvasModulate` does it."""
    bands = zip(scene.convert("RGB").split(), light, strict=True)
    return Image.merge("RGB", [band.point([round(v * share) for v in range(256)]) for band, share in bands])


def by_day(scene):
    return lit(scene, CAST)


def at_dusk(scene):
    return lit(scene, DUSK)


LIGHTS = (("by day", by_day), ("at dusk", at_dusk))


class Today(police.Today):
    """A truck of today's drawings with its wheels apart. The army truck's side is drawn facing west and the rest
    facing east; the reversing truck's side is drawn facing east."""

    # Rows under the tires, on the canvas.
    EMPTY = {"side": 2, "front": 4, "back": 4, "front_diagonal": 4, "back_diagonal": 4}

    def __init__(self, folder, stem="army_truck", side_faces_west=True, reach=REACH):
        super().__init__(folder)
        self.stem, self.side_faces_west, self.reach = stem, side_faces_west, reach

    @functools.cache
    def part(self, direction, wheels=False, _step=0):
        view, mirrored = VIEWS[direction]
        name = self.stem + ("" if view == "side" else f"_{view}") + ("_wheels" if wheels else "")
        made = Image.open(self.folder / f"{name}@1x.png").convert("RGBA")
        west = view == "side" and self.side_faces_west
        return made.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if mirrored != west else made

    def empty(self, direction):
        return self.EMPTY[VIEWS[direction][0]]

    def under(self, direction):
        """Whether the wheels are drawn under the body (`EventPictures.WHEELS_BEHIND_THE_BODY`)."""
        return direction in ("south", "north")

    def draw(self, scene, at, direction, gone=0.0):
        """The truck with its spot at `at`, after `gone` pixels of road: its body rises, the rest does not."""
        self.shadow(scene, at, direction)
        steps = int(gone / STRIDE + 1e-6)
        for wheels in (True, False) if self.under(direction) else (False, True):
            made = self.part(direction, wheels, steps % WHEEL_STEPS)
            risen = 0.0 if wheels else police.lift(steps * STRIDE)
            kit.stand(scene, made, (at[0], at[1] - risen), (made.width / 2, made.height))

    def whole(self, direction):
        """The picture at rest."""
        order = (True, False) if self.under(direction) else (False, True)
        made = self.part(direction, order[0]).copy()
        made.alpha_composite(self.part(direction, order[1]))
        return made

    def shadow(self, scene, at, direction):
        police.SPINE = police.ROUND = self.reach
        super().shadow(scene, at, direction)


class Modelled(Today):
    """The Blender truck, by the folders of its wheels' steps."""

    name = "New"

    def __init__(self, folder):
        super().__init__(folder)
        self.report = json.loads((folder / "still" / "report.json").read_text())

    @functools.cache
    def part(self, direction, wheels=False, step=0):
        state = f"wheel_{step}" if wheels and step and not self.ended(direction) else "still"
        kind = "wheels" if wheels else "body"
        return Image.open(self.folder / state / f"army_truck_{direction}_{kind}.png").convert("RGBA")

    def ended(self, direction):
        return direction in ("south", "north")

    def under(self, direction):
        return False

    def empty(self, direction):
        return self.report["empty rows"][direction]

    @functools.cache
    def cast(self, direction):
        return Image.open(self.folder / "still" / "shadow" / f"army_truck_{direction}.png").convert("RGBA")

    def shadow(self, scene, at, direction):
        anchor = self.report["shadow"]["anchor"]
        police.shade(scene, self.cast(direction), (at[0] - anchor[0], at[1] - self.empty(direction) - anchor[1]))


# ---------------------------------------------------------------- the stills ---


def beside(path, title, rows, times=5):
    """Pictures ten times the game's size and, under each, at the size on screen. A row is a list of (truck, way)."""
    gap, head, over = 8, 80, 30
    wide, high, small = CELL[0] * ZOOM * times, CELL[1] * ZOOM * times, CELL[1] * ZOOM
    tall = over + high + small + 2 * gap
    note = "Ten times the game's size, in its own pixels, and under each at the size on screen."
    page, pen = titled((len(rows[0]) * (wide + gap) + gap, head + len(rows) * tall), title, note)
    for row, cells in enumerate(rows):
        for column, (truck, way) in enumerate(cells):
            x, y = gap + column * (wide + gap), head + row * tall
            kit.writer(22)(pen, (x, y + 2), f"{truck.name}, {way}")
            scene = police.ground(CELL, lambda _x, _y: "road", plain=True)
            truck.draw(scene, (CELL[0] / 2 + 2, CELL[1] - 7 + truck.empty(way)), way)
            page.paste(police.enlarged(scene, times), (x, y + over))
            page.paste(scene.convert("RGB"), (x + (wide - scene.width) // 2, y + over + high + 4))
    kit.keep(page, path)


def main_road(size):
    """A piece of the main road, two lanes between its sidewalks."""
    names = ("sidewalk", "sidewalk_kerb_e", "road_line_e", "road_line_w", "sidewalk_kerb_w", "sidewalk")
    return police.ground(size, lambda x, _y: names[x], plain=True)


def column(truck, scene, going, front, gone=0.0):
    """The three trucks of day 13 in their lane, the front one with its spot at `front` down the road."""
    way, x = ("south", 2.5 * TILE) if going > 0 else ("north", 3.5 * TILE)
    spots = [front - going * SPACING * n for n in range(TRUCKS)]
    for y in sorted(spots):
        truck.draw(scene, (x, y), way, gone)


def column_stills(path, trucks):
    """The column on the main road, today's and the new one, going south and going north, by day and at dusk."""
    size, gap, head = (6 * TILE, 11 * TILE), 12, 104
    page, pen = titled(
        (4 * (size[0] * ZOOM + gap) + gap, head + 2 * (size[1] * ZOOM + 38)),
        "The column of three on the main road, as on day 13, at the size on screen",
        "In the light of act IV, when the trucks come. They drive 128 pixels apart. "
        "A picture is 352 pixels high, and the view of the game 360.",
    )
    n = 0
    for words, light in LIGHTS:
        for going, way in ((1, "south"), (-1, "north")):
            for truck in trucks:
                scene = main_road(size)
                plain.passer_by(scene, (14, 120), "south", 2, police.COAT)
                plain.passer_by(scene, (178, 250), "north", 5, "7a6a52")
                column(truck, scene, going, 330.0 if going > 0 else 74.0, 3 * STRIDE)
                police.crowd_car(scene, (112 if going > 0 else 80, 150), "north" if going > 0 else "south", police.GREY)
                x, y = gap + n % 4 * (size[0] * ZOOM + gap), head + n // 4 * (size[1] * ZOOM + 38)
                kit.writer(20)(pen, (x, y - 26), f"{truck.name}, {way}, {words}")
                page.paste(light(scene), (x, y))
                n += 1
    kit.keep(page, path)


def street(path, truck, today, others):
    """A street from west to east at the size on screen, with the army truck among the vehicles it has to be told from,
    by day and at dusk, and the vehicles by their shapes alone."""
    along, gap, head, over = (20 * TILE, 6 * TILE), 12, 78, 30
    high = along[1] * ZOOM
    shapes = 146 * ZOOM
    page, pen = titled(
        (along[0] * ZOOM + 2 * gap, head + 3 * (over + high) + over + shapes + gap),
        "Told apart: the army truck on the road, coming and going, with the crowd's cars",
        "At the size on screen. On the far sidewalk the plain and the boxy delivery truck, on the near one the truck "
        "that backs into a yard; on the road the fire truck.",
    )
    plain_van, boxy, fire, lorry = others

    def flats(_x, y):
        return ("sidewalk", "sidewalk_kerb_s", "road_line_s", "road_line_n", "sidewalk_kerb_n", "sidewalk")[y]

    def scene_with(army):
        scene = police.ground(along, flats)
        here = [
            (40, lambda s: plain.passer_by(s, (50, 34), "east", 1, police.COAT)),
            (48, lambda s: plain_van.draw(s, (150, 48), "east")),
            (47, lambda s: boxy.draw(s, (350, 48), "east")),
            (93, lambda s: army.draw(s, (236, 92), "west", 3 * STRIDE)),
            (94, lambda s: police.crowd_car(s, (90, 80), "west", police.GREEN)),
            (95, lambda s: fire.draw(s, (470, 92), "west")),
            (125, lambda s: army.draw(s, (128, 126), "east", 3 * STRIDE)),
            (126, lambda s: police.crowd_car(s, (330, 112), "east", police.BROWN)),
            (127, lambda s: army.draw(s, (420, 126), "east", 6 * STRIDE)),
            (180, lambda s: lorry.draw(s, (560, 180), "east")),
            (157, lambda s: plain.passer_by(s, (300, 150), "west", 3, "7a6a52")),
            (170, lambda s: plain.passer_by(s, (200, 172), "east", 6, police.COAT)),
        ]
        for _down, draw in sorted(here, key=lambda one: one[0]):
            draw(scene)
        return scene

    for row, (words, army, light) in enumerate(
        (
            ("New, by day in the light of act IV", truck, by_day),
            ("New, at dusk", truck, at_dusk),
            ("Today's, by day in the light of act IV", today, by_day),
        )
    ):
        y = head + row * (over + high)
        kit.writer(22)(pen, (gap, y + 2), words)
        page.paste(light(scene_with(army)), (gap, y + over))
    y = head + 3 * (over + high)
    kit.writer(22)(pen, (gap, y + 2), "By their shapes alone")
    made = Image.new("RGBA", (along[0] * ZOOM, shapes), "#b9ada0")
    names = ("army truck", "today's", "delivery van", "boxy truck", "fire truck", "backing truck")
    for n, (name, vehicle) in enumerate(zip(names, (truck, today, *others), strict=True)):
        x = 56 + n * 105
        for foot, way in ((66, "east"), (140, "south-east")):
            if vehicle is lorry and way != "east":
                continue
            picture = vehicle.whole(way)
            shape = Image.new("RGBA", picture.size, kit.INK)
            shape.putalpha(picture.getchannel("A"))
            kit.stand(made, shape, (x, foot + vehicle.empty(way)), (shape.width / 2, shape.height))
        kit.writer(17)(ImageDraw.Draw(made), (x * ZOOM, 6), name, "ma")
    page.paste(made.convert("RGB"), (gap, y + over))
    kit.keep(page, path)


def parts(path, truck):
    """The pictures the game would hold: the body and the wheels apart, and put together at rest and driving."""
    cell, times, side, over = (66, 64), 4, 170, 84
    rows = (
        ("the body", [(False, 0, 0)]),
        ("the wheels", [(True, 0, 0)]),
        ("rolled on by\na third", [(True, 1, 0)]),
        ("and by two", [(True, 2, 0)]),
        ("at rest", [(False, 0, 0), (True, 0, 0)]),
        ("driving, the\nbody risen\na pixel", [(False, 0, 1), (True, 1, 0)]),
    )
    page, pen = titled(
        (side + 8 * cell[0] * times + 12, over + len(rows) * (cell[1] * times + 6)),
        "The new truck's pictures, four times enlarged",
    )
    for n, way in enumerate(WAYS):
        kit.writer(18)(pen, (side + (n + 0.5) * cell[0] * times, 54), way, "ma")
    for row, (words, shown) in enumerate(rows):
        strip = Image.new("RGBA", (8 * cell[0], cell[1]), plain.ROAD)
        for n, way in enumerate(WAYS):
            for wheels, step, risen in shown:
                made = truck.part(way, wheels, step)
                foot = cell[1] - 2 + truck.empty(way) - risen
                kit.lay(strip, made, (n * cell[0] + (cell[0] - made.width) // 2, foot - made.height))
        y = over - 6 + row * (cell[1] * times + 6)
        kit.writer(18)(pen, (14, y + cell[1] * times // 2), words, "lm")
        page.paste(police.enlarged(strip, times), (side, y))
    kit.keep(page, path)


def render(path, truck):
    """The model's own render, finer than anything the game draws."""
    fine, cell = 8, (66, 62)
    page, pen = titled(
        (4 * cell[0] * fine + 24, 50 + 2 * (cell[1] * fine + 30)),
        "The model's render: eight times finer than the game, which never draws this",
    )
    for n, way in enumerate(WAYS):
        made = Image.open(truck.folder / "still" / "large" / f"army_truck_{way}.png").convert("RGBa")
        made = made.resize((made.width * fine // 16, made.height * fine // 16), kit.MEAN).convert("RGBA")
        scene = Image.new("RGBA", (cell[0] * fine, cell[1] * fine), plain.ROAD)
        foot = (cell[1] - 2 + truck.empty(way)) * fine
        kit.lay(scene, made, ((scene.width - made.width) // 2, foot - made.height))
        x, y = 12 + n % 4 * scene.width, 46 + n // 4 * (scene.height + 30)
        kit.writer(18)(pen, (x + scene.width // 2, y + 4), way, "ma")
        page.paste(scene.convert("RGB"), (x, y + 28))
    kit.keep(page, path)


# ----------------------------------------------------------------- the clips ---


def driving(path, trucks, ms=50, times=2):
    """Each truck held in the middle while the road passes under it at 120 pixels a second, its body riding its bob.

    The clip ends where it began: after a whole number of tiles, of bobs and of the wheels' turns from hole to hole.
    """
    cell, gap, head, side = (74, 66), 8, 34, 90
    far = 12 * TILE
    count = round(far / SPEED * 1000.0 / ms)
    wide, high = (v * ZOOM * times for v in cell)
    page = Image.new("RGB", (side + 2 * (wide + gap), head + len(trucks) * (high + gap)), kit.PAPER)
    pen = ImageDraw.Draw(page)
    ways = ("east", "south-west")
    for n, way in enumerate(ways):
        kit.writer(18)(pen, (side + n * (wide + gap), 8), way)
    for row, truck in enumerate(trucks):
        kit.writer(20)(pen, (10, head + row * (high + gap) + high // 2), truck.name, "lm")
    road = police.ground(tuple(v + 2 * TILE for v in cell), lambda _x, _y: "road", plain=True)
    frames = []
    for n in range(count):
        made, gone = page.copy(), far * n / count
        for k, way in enumerate(ways):
            # Aslant the road repeats after a tile along each axis, so it goes a whole number of those.
            tiles = 12 if way == "east" else 8
            x, y = (
                round(math.copysign(tiles * TILE * n / count, v) * ZOOM) % (TILE * ZOOM) if v else 0 for v in WAYS[way]
            )
            for row, truck in enumerate(trucks):
                scene = road.crop((x, y, x + cell[0] * ZOOM, y + cell[1] * ZOOM))
                truck.draw(scene, (cell[0] / 2 + 2, cell[1] - 6 + truck.empty(way)), way, gone)
                made.paste(police.enlarged(scene, times), (side + k * (wide + gap), head + row * (high + gap)))
        frames.append(made)
    kit.save_clip(path, frames, [ms] * count)
    return {"pixels a second, east": far / (count * ms / 1000.0)} | {
        "pixels a second, south-west": round(8 * TILE * math.sqrt(2.0) / (count * ms / 1000.0), 1)
    }


def column_clip(path, truck, ms=50):
    """The column drives by at the size on screen: south by day and north at dusk."""
    size, gap, head = (6 * TILE, 11 * TILE), 10, 34
    first, last = -2.0, size[1] + 60.0 + SPACING * (TRUCKS - 1)
    count = round((last - first) / SPEED * 1000.0 / ms)
    wide, high = size[0] * ZOOM, size[1] * ZOOM
    page = Image.new("RGB", (2 * wide + 3 * gap, head + high + gap), kit.PAPER)
    pen = ImageDraw.Draw(page)
    for n, words in enumerate(("Going south, by day", "Going north, at dusk")):
        kit.writer(18)(pen, (gap + n * (wide + gap), 8), words)
    road = main_road(size)
    police.walker(road, (14, 116), "south", "front")
    police.walker(road, (178, 262), "north", "back")
    frames = []
    for n in range(count):
        made, gone = page.copy(), SPEED * n * ms / 1000.0
        for k, (going, (_words, light)) in enumerate(zip((1, -1), LIGHTS, strict=True)):
            scene = road.copy()
            # Either way the front truck comes in at one edge of the piece and the last one leaves at the other.
            front = first + gone if going > 0 else size[1] + 60.0 - gone
            column(truck, scene, going, front, gone)
            made.paste(light(scene), (gap + k * (wide + gap), head))
        frames.append(made)
    kit.save_clip(path, frames, [ms] * count)
    return {"seconds": count * ms / 1000.0, "pixels a second": SPEED, "pixels apart": SPACING}


# --------------------------------------------------------------- the numbers ---


def contrast(one, other):
    """The contrast of two colors, as the ratio web pages are judged by."""

    def light(color):
        parts = [v / 255.0 for v in color[:3]]
        parts = [v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4 for v in parts]
        return 0.2126 * parts[0] + 0.7152 * parts[1] + 0.0722 * parts[2]

    high, low = sorted((light(one), light(other)), reverse=True)
    return round((high + 0.05) / (low + 0.05), 2)


def on_the_road(truck):
    """The contrast to the road of what a truck shows of its canvas and of its hood or cab, by day and at dusk:
    the mean color of the solid pixels of a patch heading east."""
    picture = truck.whole("east")
    foot = picture.height - truck.empty("east")
    road = Image.open(police.ART / "tiles/road.png").convert("RGB").resize((1, 1), kit.MEAN)
    patches = {"canvas": (-25, -34, 2, -14), "cab": (8, -29, 25, -14)}
    if truck.name == "Today":
        patches = {"canvas": (-26, -30, 8, -14), "cab": (10, -24, 26, -14)}
    found = {}
    for words, light in LIGHTS:
        ground = light(road).getpixel((0, 0))
        for name, (x0, y0, x1, y1) in patches.items():
            middle = picture.width // 2
            piece = picture.crop((middle + x0, foot + y0, middle + x1, foot + y1))
            solid = [color[:3] for color in piece.get_flattened_data() if color[3] == 255]
            mean = Image.new("RGB", (1, 1), tuple(round(sum(part) / len(solid)) for part in zip(*solid, strict=True)))
            found[f"{name}, {words}"] = contrast(light(mean).getpixel((0, 0)), ground)
    return found


def measured(today, new, others, footprints):
    ink, kib, differs = unmarked.ink, unmarked.kibibytes, unmarked.differs
    seen = ("east", "south", "north", "south-east", "north-east")
    old = [today.part(way, wheels) for way in seen for wheels in (False, True)]
    wheels = [new.part(way, True, step) for way in WAYS for step in range(1 if new.ended(way) else WHEEL_STEPS)]
    west = (("west", "east"), ("south-west", "south-east"), ("north-west", "north-east"))
    ground = json.loads(footprints.read_text())["vehicles"]["army_truck"]
    return {
        "size of the drawing, today": {way: ink(today.whole(way)) for way in WAYS},
        "size of the drawing, new": {way: ink(new.whole(way)) for way in WAYS},
        "size of the drawing heading east, the others": {name: ink(one.whole("east")) for name, one in others.items()},
        "canvas": {way: list(new.part(way).size) for way in WAYS},
        "the model on the ground: rear, front, right, left": ground["rear, front, right, left"],
        "the model's height": ground["height"],
        "pixels a mirrored picture would get wrong": {
            one: differs(new.whole(one), new.whole(two).transpose(Image.Transpose.FLIP_LEFT_RIGHT)) for one, two in west
        },
        "road showing inside the truck": road_inside(new),
        "contrast to the road, today": on_the_road(today),
        "contrast to the road, new": on_the_road(new),
        "pictures and KiB": {
            "today, bodies and wheels": [len(old), kib(old)],
            "new, bodies": [8, kib([new.part(way) for way in WAYS])],
            "new, wheels": [len(wheels), kib(wheels)],
            "new, long shadows": [8, kib([new.cast(way) for way in WAYS])],
        },
    }


def road_inside(truck):
    """The most road that shows through a pixel that was solid at rest, with the body risen a pixel."""
    most = 0.0
    for way in WAYS:
        body, wheels = truck.part(way), truck.part(way, True)
        rest, risen = truck.whole(way).getchannel("A").load(), Image.new("RGBA", body.size)
        risen.alpha_composite(body, (0, 0), (0, 1))
        risen.alpha_composite(wheels)
        alpha = risen.getchannel("A").load()
        rows = range(1, body.height - 1)
        # A pixel with something solid on every side of it, so that the lifted lower edge does not count.
        inner = [
            (x, y)
            for y in rows
            for x in range(1, body.width - 1)
            if all(rest[x + a, y + b] == 255 for a, b in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)))
        ]
        most = max(most, max(1.0 - alpha[at] / 255.0 for at in inner))
    return round(most, 3)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--renders", type=Path, required=True, help="what army_truck.py wrote")
    parser.add_argument("--today", type=Path, required=True, help="today's drawings at 1x")
    parser.add_argument("--plain", type=Path, required=True, help="the plain delivery van's pictures")
    parser.add_argument("--boxy", type=Path, required=True, help="the boxy delivery truck's pictures")
    parser.add_argument("--fire", type=Path, required=True, help="the fire truck's pictures")
    parser.add_argument("--footprints", type=Path, required=True, help="footprints.json of the army truck")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    options = parser.parse_args()
    out = options.out
    out.mkdir(parents=True, exist_ok=True)
    today, new = Today(options.today), Modelled(options.renders)
    lorry = Today(options.today, "lorry", False, LORRY_REACH)
    others = (
        unmarked.Parked(options.plain, "delivery_van"),
        unmarked.Parked(options.boxy, "boxy_truck"),
        unmarked.Parked(options.fire, "fire_truck"),
        lorry,
    )
    for name, group in (("straight", police.STRAIGHT), ("aslant", police.ASLANT)):
        pairs = [[(truck, way) for truck in (today, new)] for way in group]
        beside(
            out / f"today-and-new-{name}.png", "The army truck, today | new", [pairs[0] + pairs[1], pairs[2] + pairs[3]]
        )
    column_stills(out / "column.png", (today, new))
    street(out / "told-apart.png", new, today, others)
    parts(out / "parts.png", new)
    render(out / "render.png", new)
    clips = {
        "column.webp": column_clip(out / "column.webp", new),
        "driving.webp": driving(out / "driving.webp", (today, new)),
    }
    names = ("the plain delivery van", "the boxy delivery truck", "the fire truck", "the truck that backs into a yard")
    numbers = measured(today, new, dict(zip(names, others, strict=True)), options.footprints)
    (out / "numbers.json").write_text(json.dumps(numbers | {"the clips": clips}, indent=1) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
