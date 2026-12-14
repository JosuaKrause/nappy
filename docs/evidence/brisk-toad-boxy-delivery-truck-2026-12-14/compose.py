"""Shows the boxy delivery truck beside the plain van and today's, and the ground each would block.

    uv run python compose.py --truck DIR --van DIR --unmarked DIR --footprints FILE --today DIR \\
        --photo FILE FILE --out DIR

Run from the repository root. `--truck` holds what `boxy_truck.py` wrote, in `clean`, `parcel` and `painted`; `--van` what
`plain_van.py` wrote, in `glass` and `parcel`, and `delivery_van.py`, in `black`; `--unmarked` what `unmarked_van.py` wrote.
`--footprints` is what `footprint.py` wrote, `--photo` the two photos of an open rear, and `--today` holds today's
drawings as `tools/svg-preview.sh --scale 1` writes them. A scene is put together at two pixels for each pixel of a
picture, the size on screen, and enlarged from there in hard pixels. Only `render.png` is finer than the game draws,
and says so.

The vehicles are stood and shaded, and the street and the passers-by drawn, by the plain van's `compose.py`
(brisk-toad), run from its own folder. `numbers.json` has what was measured on the way.
"""

import argparse
import functools
import importlib.util
import json
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

PLAIN = Path(__file__).resolve().parent.parent / "brisk-toad-blender-delivery-van-2026-12-14" / "compose.py"
spec = importlib.util.spec_from_file_location("plain_compose", PLAIN)
plain = importlib.util.module_from_spec(spec)
spec.loader.exec_module(plain)
police, kit = plain.police, plain.kit
WAYS, TILE, ZOOM, HARD = plain.WAYS, plain.TILE, plain.ZOOM, plain.HARD

# The shape each vehicle has on the ground today, in pixels: half its spine, and the rounding round it. The delivery
# van's is `GroundShape.band(VEHICLE_BODY)`, which is a circle at 22; the patrol car's is its row's in
# `event_catalogue.gd`. The crowd's car has a box and no such shape: what strikes her (`Tuning.CAR_STRIKE_HALF_LENGTH`
# and `CAR_STRIKE_HALF_WIDTH`), of which only the front half does.
VAN_CIRCLE = 22.0
POLICE_CAPSULE = (9.0, 12.0)
CAR_BOX = (26.0, 14.0)
# A van is parked with its spot in the middle of the sidewalk's tile at the curb, and she needs this much to pass.
SIDEWALK, SPOT, SHE_NEEDS = 64.0, 16.0, 28.0
FINE = 16  # points to a pixel of the ground where an area is counted


class Modelled(plain.Modelled):
    """A Blender vehicle of the van's kind, by the name its pictures carry."""

    def __init__(self, folder, stem, name):
        super().__init__(folder)
        self.stem, self.name = stem, name

    @functools.cache
    def picture(self, direction, wheels=False):
        made = Image.open(self.folder / f"{self.stem}_{direction}.png").convert("RGBA")
        return Image.new("RGBA", made.size) if wheels else made

    def shadow(self, scene, at, direction):
        anchor = self.report["shadow"]["anchor"]
        made = Image.open(self.folder / "shadow" / f"{self.stem}_{direction}.png").convert("RGBA")
        police.shade(scene, made, (at[0] - anchor[0], at[1] - self.empty(direction) - anchor[1]))


class TodaysUnmarked(plain.Today):
    """Today's unmarked van from the side: its body, and its tires over it."""

    @functools.cache
    def picture(self, direction, wheels=False):
        made = Image.open(self.folder / "unmarked_van@1x.png").convert("RGBA")
        made.alpha_composite(Image.open(self.folder / "unmarked_van_wheels@1x.png").convert("RGBA"))
        return made.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if direction == "east" else made

    def shadow(self, scene, at, direction):
        for end in (-11.0, 11.0):
            kit.oval(scene, (at[0] + end, at[1]), (11.0 * 0.6, 14.0 * 0.4))


def titled(size, title, lines=()):
    """A page with its title and the lines under it, and the pen it is drawn with."""
    page = Image.new("RGB", size, kit.PAPER)
    pen = ImageDraw.Draw(page)
    kit.writer(26)(pen, (12, 8), title)
    for n, words in enumerate(lines):
        kit.writer(16, kit.SOFT)(pen, (12, 42 + 20 * n), words)
    return page, pen


# ---------------------------------------------------------------- the pictures ---


def large(path, title, rows, directions=("east",), ground="sidewalk"):
    """Each vehicle by itself, large; heading east with somebody passing."""
    cell, times, gap = (92, 66), 3 - len(rows) // 4, 10
    wide, high = (v * ZOOM * times for v in cell)
    page, pen = titled((len(rows) * (wide + gap) + gap, 72 + len(directions) * (high + gap)), title)
    for column, van in enumerate(rows):
        x = gap + column * (wide + gap)
        kit.writer(20)(pen, (x, 44), van.name)
        for row, direction in enumerate(directions):
            scene = police.ground(cell, lambda _x, _y: ground)
            east = direction == "east"
            van.draw(scene, (30, 52) if east else (46, 60 + van.empty(direction)), direction)
            if east:
                plain.passer_by(scene, (73, 51), "west", 2, police.COAT)
            page.paste(police.enlarged(scene, times), (x, 72 + row * (high + gap)))
    kit.keep(page, path)


def rear(path, states, photos):
    """The truck's open rear in the three views that show it, each state large and at the size on screen, and the photos."""
    ways, cell, times, gap, head = ("north", "north-east", "north-west"), (62, 66), 3, 10, 30
    wide, high = (v * ZOOM * times for v in cell)
    shown = [Image.open(photo).convert("RGB") for photo in photos]
    shown = [photo.resize((round(photo.width * (high - 10) / photo.height), high - 10)) for photo in shown]
    left = gap + 3 * (wide + gap) + cell[0] * ZOOM + gap
    page, pen = titled(
        (left + max(photo.width for photo in shown) + gap, 46 + len(states) * (high + head + gap)),
        "The open rear, in the game's own pixels, and at the right of each at the size on screen",
    )
    for row, truck in enumerate(states):
        y = 46 + row * (high + head + gap)
        kit.writer(20)(pen, (gap, y), truck.name)
        for column, direction in enumerate(ways):
            scene = police.ground(cell, lambda _x, _y: "road")
            truck.draw(scene, (cell[0] // 2, cell[1] - 6 + truck.empty(direction)), direction)
            page.paste(police.enlarged(scene, times), (gap + column * (wide + gap), y + head))
            page.paste(police.enlarged(scene, 1), (gap + 3 * (wide + gap), y + head + column * cell[1] * ZOOM))
        kit.writer(20)(pen, (left, y), "the player's photo")
        page.paste(shown[row], (left, y + head))
    kit.keep(page, path)


def sheet(path, rows):
    """Each direction: the delivery van and, beside it, one of the crowd's cars, on the road."""
    cell, middle, beside, line, times, side, gap = (112, 76), 32, 84, 66, 2, 146, 6
    wide, high = (v * ZOOM * times for v in cell)
    page, pen = titled(
        (side + 4 * (wide + gap) + 6, 92 + 2 * (30 + len(rows) * (high + gap)) + 4),
        "The eight directions: today's, the plain van and the boxy truck",
        (
            "In the game's own pixels, enlarged. At the right of each, one of the crowd's cars as the game draws it.",
            "The game shows it parked heading east and no other way; the rest are drawn in case it ever turns.",
        ),
    )
    y = 92
    for group in (police.STRAIGHT, police.ASLANT):
        for column, direction in enumerate(group):
            kit.writer(20)(pen, (side + column * (wide + gap), y + 4), direction)
        y += 30
        for van in rows:
            kit.writer(20)(pen, (12, y + high // 2), van.name.replace(", ", ",\n"), "lm")
            for column, direction in enumerate(group):
                scene = police.ground(cell, lambda _x, _y: "road")
                plain.car_on(scene, beside, line, direction, police.GREY)
                van.draw(scene, (middle, line + van.empty(direction)), direction)
                page.paste(police.enlarged(scene, times), (side + column * (wide + gap), y))
            y += high + gap
    kit.keep(page, path)


def told_apart(path, pairs):
    """The harmless one parked at the curb and the one that takes people passing it, at the size on screen; beside them
    the same two as bare shapes."""
    size, shapes, gap, head, top = (11 * TILE, 4 * TILE), (5 * TILE, 4 * TILE), 12, 30, 74
    high = size[1] * ZOOM
    page, pen = titled(
        ((size[0] + shapes[0]) * ZOOM + 3 * gap, top + len(pairs) * (high + head) + gap),
        "Is the harmless one told from the one that takes people?",
        (
            "At the size on screen. On the sidewalk the delivery van, on the road the unmarked van. At the right their shapes alone.",
        ),
    )

    def names(_x, y):
        return ("sidewalk", "sidewalk_kerb_s", "road_line_s", "road_line_n")[y]

    for row, (words, harmless, dangerous) in enumerate(pairs):
        y = top + row * (high + head)
        kit.writer(18)(pen, (gap, y + 5), words)
        scene = police.ground(size, names)
        plain.passer_by(scene, (34, 38), "east", 1, police.COAT)
        harmless.draw(scene, (110, 48), "east")
        plain.passer_by(scene, (178, 40), "west", 3, "7a6a52")
        police.crowd_car(scene, (60, 78), "west", police.GREEN)
        dangerous.draw(scene, (150, 92), "west")
        dangerous.draw(scene, (250, 124), "east")
        police.crowd_car(scene, (316, 110), "east", police.BROWN)
        page.paste(scene.convert("RGB"), (gap, y + head))
        bare = Image.new("RGBA", (shapes[0] * ZOOM, high), "#b9ada0")
        for van, foot in ((harmless, (48, 92)), (dangerous, (112, 92))):
            made = Image.new("RGBA", van.picture("east").size, kit.INK)
            made.putalpha(van.picture("east").getchannel("A"))
            kit.stand(bare, made, foot, (made.width / 2, made.height))
        page.paste(bare.convert("RGB"), (2 * gap + size[0] * ZOOM, y + head))
    kit.keep(page, path)


def render(path, van):
    """The model's own render, finer than anything the game draws."""
    fine, cell = 7, (58, 60)
    page, pen = titled(
        (4 * cell[0] * fine + 24, 50 + 2 * (cell[1] * fine + 30)),
        "The boxy truck's render: seven times finer than the game, which never draws this",
    )
    for n, direction in enumerate(WAYS):
        made = Image.open(van.folder / "large" / f"{van.stem}_{direction}.png").convert("RGBa")
        made = made.resize((made.width * fine // 16, made.height * fine // 16), Image.Resampling.BOX).convert("RGBA")
        scene = Image.new("RGBA", (cell[0] * fine, cell[1] * fine), plain.ROAD)
        foot = (cell[1] - 2 + van.empty(direction)) * fine
        kit.lay(scene, made, ((scene.width - made.width) // 2, foot - made.height))
        x, y = 12 + n % 4 * scene.width, 46 + n // 4 * (scene.height + 30)
        kit.writer(18)(pen, (x + scene.width // 2, y + 4), direction, "ma")
        page.paste(scene.convert("RGB"), (x, y + 28))
    kit.keep(page, path)


# ------------------------------------------------------- the ground it blocks ---

REACH = 30  # how far from a vehicle's middle the ground is looked at, in pixels


def mask(draw, scale):
    """The ground round a vehicle's middle, with what `draw(pen, place)` fills on it; `place` takes pixels of the ground."""
    made = Image.new("L", (2 * REACH * scale, 2 * REACH * scale))
    draw(ImageDraw.Draw(made), lambda x, y: ((x + REACH) * scale, (REACH - y) * scale))
    return made


def outline_of(vehicle, scale):
    """The model pressed on the ground: every face filled."""

    def fill(pen, place):
        for face in vehicle["faces"]:
            pen.polygon([place(*point) for point in face], fill=255, outline=255)

    return mask(fill, scale)


def capsule(half_length, radius, scale):
    """A spine of that half length with its rounding, the game's `GroundShape`; a circle with no spine."""

    def fill(pen, place):
        if half_length:
            pen.rectangle([place(-half_length, radius), place(half_length, -radius)], fill=255)
        for end in (-half_length, half_length):
            pen.ellipse([place(end - radius, radius), place(end + radius, -radius)], fill=255)

    return mask(fill, scale)


def box(half_length, half_width, scale):
    return mask(
        lambda pen, place: pen.rectangle([place(-half_length, half_width), place(half_length, -half_width)], fill=255),
        scale,
    )


def area(made):
    return made.histogram()[255] / FINE**2


def compared(shape, outline):
    """How a simple shape's ground differs from the model's: what it leaves open, and what it blocks beside it."""
    missed = ImageChops.subtract(outline, shape)
    beside = ImageChops.subtract(shape, outline)
    whole = area(outline)
    return {
        "of the model's ground left open": f"{area(missed) / whole:.0%}",
        "blocked beside the model": f"{area(beside) / whole:.0%}",
    }


def game_shape(stem, scale):
    """The shape the game has on the ground for a vehicle today, its length and width, and what it is."""
    if stem == "police_car":
        spine, radius = POLICE_CAPSULE
        return capsule(spine, radius, scale), (2 * (spine + radius), 2 * radius), "a capsule"
    if stem == "car":
        return box(*CAR_BOX, scale), (2 * CAR_BOX[0], 2 * CAR_BOX[1]), "a box"
    return capsule(0.0, VAN_CIRCLE, scale), (2 * VAN_CIRCLE, 2 * VAN_CIRCLE), "a circle"


def size_of(vehicle):
    rear, front, right, left = vehicle["rear, front, right, left"]
    return front - rear, left - right


def edge(made, wide):
    """The line round a filled shape, `wide` points inside it."""
    return ImageChops.subtract(made, made.filter(ImageFilter.MinFilter(2 * wide + 1)))


MODEL_FILL, MODEL_LINE, GAME_LINE, SIMPLE_LINE = "#8fa3ba", "#33465c", "#c0392b", "#2c7a3f"


def drawn_round(scene, corner, shape, fill, wide):
    scene.paste(Image.new("RGB", shape.size, fill), corner, edge(shape, wide))


def blocks(path, report, named, stood):
    """From straight above, each model's outline, the shape the game has today and the box that would stand for it; and
    for the two delivery vehicles the same on the sidewalk, over the picture as the game stands it."""
    scale, gap, head = 6, 14, 118
    side, tall = 2 * REACH * scale, 74 * scale
    page, pen = titled(
        (4 * (side + gap) + gap, head + side + 66 + 58 + tall + gap),
        "The ground each one blocks: the model cut just above the mother's height and pressed flat",
        (
            f"The mother's model is {report["the mother's height"]:.0f} pixels high and the cut is at {report['cut at']:.0f}: every vehicle is lower than she is, so nothing is cut away.",
        ),
    )
    x = gap
    for words, color in (
        ("the model's outline", MODEL_LINE),
        ("the game's shape today", GAME_LINE),
        ("a plain box round the model", SIMPLE_LINE),
    ):
        pen.rectangle([x, 72, x + 26, 80], fill=color)
        kit.writer(16)(pen, (x + 34, 67), words)
        x += 260
    for column, (stem, vehicle) in enumerate(report["vehicles"].items()):
        x, y = gap + column * (side + gap), head
        kit.writer(18)(pen, (x, y - 24), named[stem])
        outline = outline_of(vehicle, scale)
        game, (long, broad), kind = game_shape(stem, scale)
        length, width = size_of(vehicle)
        page.paste("#e2dcd2", (x, y, x + side, y + side))
        page.paste(MODEL_FILL, (x, y), outline)
        drawn_round(page, (x, y), outline, MODEL_LINE, 2)
        drawn_round(page, (x, y), box(length / 2, width / 2, scale), SIMPLE_LINE, 2)
        drawn_round(page, (x, y), game, GAME_LINE, 3)
        kit.writer(16)(pen, (x, y + side + 6), f"the model: {length:.0f} long, {width:.0f} wide")
        kit.writer(16)(pen, (x, y + side + 28), f"the game today: {kind}, {long:.0f} by {broad:.0f}")
    y = head + side + 66
    kit.writer(18)(
        pen,
        (gap, y + 6),
        f"On the sidewalk as the game stands it, the curb below. Her way past is above it, and she needs {SHE_NEEDS:.0f} pixels",
    )
    for column, (stem, van) in enumerate(stood):
        # Two tiles of sidewalk and a strip of the road, with the van's spot in the middle of the tile at the curb.
        wide = 2 * side + gap
        small = (wide // scale + 1, 2 * REACH)
        scene = police.ground(
            (small[0] // TILE * TILE + TILE, 3 * TILE), lambda _x, y: ("sidewalk", "sidewalk_kerb_s", "road")[y]
        )
        spot = (REACH * 2 + 2, 48)
        van.draw(scene, spot, "east")
        view = scene.resize((scene.width * scale // ZOOM, scene.height * scale // ZOOM), HARD).convert("RGB")
        vehicle = report["vehicles"][stem]
        corner = ((spot[0] - REACH) * scale, (spot[1] - REACH) * scale)
        length, width = size_of(vehicle)
        drawn_round(view, corner, outline_of(vehicle, scale), MODEL_LINE, 2)
        drawn_round(view, corner, box(length / 2, width / 2, scale), SIMPLE_LINE, 2)
        drawn_round(view, corner, game_shape(stem, scale)[0], GAME_LINE, 3)
        x = gap + column * (wide + gap)
        circle, model = (round(SIDEWALK - SPOT - half) for half in (VAN_CIRCLE, width / 2))
        kit.writer(16)(
            pen, (x, y + 32), f"{van.name}: the circle leaves her {circle}, the model's outline would leave her {model}"
        )
        page.paste(view.crop((0, 0, wide, tall)), (x, y + 54))
    kit.keep(page, path)


def measured_ground(report):
    """The numbers of every outline, the game's shape and two simple ones beside it."""
    found = {"the mother's height": report["the mother's height"], "cut at": report["cut at"]}
    for stem, vehicle in report["vehicles"].items():
        outline = outline_of(vehicle, FINE)
        length, width = size_of(vehicle)
        game, size, kind = game_shape(stem, FINE)
        found[stem] = {
            "height": vehicle["height"],
            "taken off by the cut": vehicle["taken off by the cut"],
            "lowest cut with the same length and width": vehicle["lowest cut with the same length and width"],
            "the model, length and width": [round(length, 1), round(width, 1)],
            f"the game today, {kind}, length and width": list(size),
            "the game today": compared(game, outline),
            "a box as long and as wide": compared(box(length / 2, width / 2, FINE), outline),
            "a capsule as long and as wide": compared(capsule((length - width) / 2, width / 2, FINE), outline),
        }
    for stem in ("boxy_truck", "delivery_van"):
        length, width = size_of(report["vehicles"][stem])
        along = SIDEWALK - SPOT
        found[stem][f"left on the sidewalk beside it, where she needs {SHE_NEEDS:.0f}"] = {
            "the game today, every street": round(along - VAN_CIRCLE, 1),
            "the model, street from west to east": round(along - width / 2, 1),
            "the model, street from north to south": round(along - length / 2, 1),
        }
    return found


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--truck", type=Path, required=True, help="a folder for each kind of boxy_truck.py")
    parser.add_argument("--van", type=Path, required=True, help="what delivery_van.py and plain_van.py wrote")
    parser.add_argument("--photo", type=Path, required=True, nargs=2, help="the two photos of an open rear")
    parser.add_argument("--unmarked", type=Path, required=True, help="what unmarked_van.py wrote")
    parser.add_argument("--footprints", type=Path, required=True, help="the footprints.json of footprint.py")
    parser.add_argument("--today", type=Path, required=True, help="today's drawings at 1x")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    options = parser.parse_args()
    out = options.out
    out.mkdir(parents=True, exist_ok=True)
    today = plain.Today(options.today)
    van = Modelled(options.van / "glass", "delivery_van", "A, the plain van")
    black = Modelled(options.van / "black", "delivery_van", "A as it was: its rear windows black")
    marked = Modelled(options.van / "parcel", "delivery_van", "A, with a parcel")
    painted = Modelled(options.truck / "painted", "boxy_truck", "Before: the rear painted on the box")
    truck = Modelled(options.truck / "clean", "boxy_truck", "B, the boxy truck")
    parcel = Modelled(options.truck / "parcel", "boxy_truck", "B, with a parcel")
    unmarked = Modelled(options.unmarked, "unmarked_van", "the plain van in charcoal")
    rows = [today, van, truck]
    large(out / "in-play.png", "Parked on the sidewalk, heading east, as the game shows it, in its own pixels", rows)
    large(out / "sides.png", "The clean side of the boxy truck: nothing, or one parcel", [truck, parcel])
    after = Modelled(options.truck / "clean", "boxy_truck", "Now: the box is cut open, with a room behind it")
    rear(out / "rear.png", (painted, after), options.photo)
    glass = Modelled(options.van / "glass", "delivery_van", "A now: glass, as the crowd's cars have it")
    title = "The plain van from behind, in the game's own pixels"
    large(out / "van-rear.png", title, [black, glass], ("north", "north-east"), "road")
    sheet(out / "sheet.png", rows)
    plain.street(out / "street.png", [truck, van, today])
    told_apart(
        out / "told-apart.png",
        [
            ("A and the unmarked van as the game draws it today", van, TodaysUnmarked(options.today)),
            ("A and the unmarked van once it has A's build: only the paint and the dark door differ", van, unmarked),
            ("The proposal: A with a parcel on its side, and the same unmarked van", marked, unmarked),
            ("B and the same unmarked van", truck, unmarked),
        ],
    )
    render(out / "render.png", truck)
    report = json.loads(options.footprints.read_text(encoding="utf-8"))
    named = {
        "boxy_truck": truck.name,
        "delivery_van": van.name,
        "police_car": "the police car",
        "car": "the crowd's car",
    }
    blocks(out / "blocks.png", report, named, [("boxy_truck", truck), ("delivery_van", van)])
    canvas = truck.report["shadow"]["canvas"]
    numbers = {
        "size of the drawing": {made.name: police.measured(made) for made in rows},
        "pixels a mirrored picture would get wrong, B": police.mirrored(truck),
        "KiB of pixels": {
            "B, eight pictures": plain.memory(truck, WAYS),
            "B, the one view in play": plain.memory(truck, ("east",)),
            "B, the eight shadows": round(8 * canvas[0] * canvas[1] * 4 / 1024),
        },
        "the ground it blocks": measured_ground(report),
    }
    (out / "numbers.json").write_text(json.dumps(numbers, indent=1) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
