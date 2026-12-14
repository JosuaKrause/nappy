"""Shows the modelled backing truck beside today's, in the game, at a gate, and among the vehicles it is told from.

    uv run python compose.py --renders DIR --today DIR --captures DIR --plain DIR --boxy DIR --fire DIR \
        --footprints FILE --out DIR

Run from the repository root. `--renders` holds what `backing_truck.py` wrote, `--today` today's drawings as
`tools/svg-preview.sh --scale 1` writes them, `--captures` the six frames of the game the README says how to take, the
next three what the scripts of the plain delivery van, the boxy delivery truck and the fire truck wrote, and
`--footprints` what `footprint.py` of the boxy truck measured on this truck. A scene is put together at two pixels for
each pixel of a picture, the size on screen, and enlarged from there in hard pixels. Only `render.png` is finer than the
game draws, and says so.

The street, the people, the light of dusk and the pages are those of the unmarked van's `compose.py` (brisk-toad) and of
the scripts that one runs, from their own folders. `numbers.json` has what was measured.
"""

import argparse
import functools
import importlib.util
import json
from pathlib import Path

from PIL import Image, ImageDraw

UNMARKED = Path(__file__).resolve().parent.parent / "brisk-toad-blender-unmarked-van-2026-12-14" / "compose.py"
spec = importlib.util.spec_from_file_location("unmarked_compose", UNMARKED)
base = importlib.util.module_from_spec(spec)
spec.loader.exec_module(base)
plain, police, kit = base.plain, base.police, base.kit
WAYS, TILE, ZOOM = base.WAYS, base.TILE, base.ZOOM

# How far from its middle today's truck casts each of its two ovals: 0.6 of its body's 28 pixels
# (`GroundShape.POINT_WHEEL_SHARE`, `_reversing_lorry()`).
WHEELS = 28.0 * 0.6
HALF_LONG = 28.5  # from its middle to either end
WALL = 16  # the truck stands in the middle of the tile beside the building
SEEN = ("east", "south", "north", "south-east", "north-east")  # the pictures today's eight directions come from
TAN, COPING, EDGE, BRICK, LIT = "#b39a7b", "#e0d3bf", "#3b2d32", "#57473d", "#e8c777"


class Today(base.Today):
    """Today's drawings, all facing east and mirrored for the west. From the front and behind the tires lie under the
    body (`WHEELS_BEHIND_THE_BODY`)."""

    EMPTY = {"side": 0, "front": 5, "back": 5, "front_diagonal": 4, "back_diagonal": 4}

    @functools.cache
    def part(self, direction, state="plain", wheels=False, step=0):
        view, mirrored = base.VIEWS[direction]
        name = "lorry" + ("" if view == "side" else f"_{view}") + ("_wheels" if wheels else "")
        made = Image.open(self.folder / f"{name}@1x.png").convert("RGBA")
        return made.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if mirrored else made

    def whole(self, direction, state="plain"):
        return super().whole(direction, state)

    def draw(self, scene, at, direction, state="plain"):
        """The truck with its tires, or the nearer end of it, on the line through `at`."""
        self.shadow(scene, at, direction)
        made = self.whole(direction, state)
        kit.stand(scene, made, (at[0], at[1] + self.empty(direction)), (made.width / 2, made.height))

    def shadow(self, scene, at, direction):
        x, y = WAYS[direction]
        half = (abs(y) * WHEELS + abs(x) * WHEELS * 0.6, WHEELS * 0.4)
        for end in (-1.0, 1.0):
            behind = (y * WHEELS * end - abs(y) * WHEELS) * 0.6
            kit.oval(scene, (at[0] + x * WHEELS * end, at[1] + behind), half)


class Modelled(Today):
    """The Blender truck, with no bars on its rear or with them (`stripes`)."""

    name = "New"

    def __init__(self, folder):
        super().__init__(folder)
        self.report = json.loads((folder / "plain" / "report.json").read_text())

    @functools.cache
    def part(self, direction, state="plain", wheels=False, step=0):
        kind = "wheels" if wheels else "body"
        return Image.open(self.folder / state / f"backing_truck_{direction}_{kind}.png").convert("RGBA")

    def empty(self, direction):
        return self.report["empty rows"][direction]

    def cast(self, direction):
        return Image.open(self.folder / "plain" / "shadow" / f"backing_truck_{direction}.png").convert("RGBA")

    def shadow(self, scene, at, direction):
        anchor = self.report["shadow"]["anchor"]
        police.shade(scene, self.cast(direction), (at[0] - anchor[0], at[1] - anchor[1]))


class Drawn:
    """A vehicle the game still draws by hand, heading east, its wheels over it where it has pictures of them."""

    def __init__(self, folder, stem, mirrored):
        self.made = Image.open(folder / f"{stem}@1x.png").convert("RGBA")
        wheels = folder / f"{stem}_wheels@1x.png"
        if wheels.exists():
            self.made.alpha_composite(Image.open(wheels).convert("RGBA"))
        if mirrored:
            self.made = self.made.transpose(Image.Transpose.FLIP_LEFT_RIGHT)

    def whole(self, _direction):
        return self.made

    def draw(self, scene, at, _direction):
        for end in (-1.0, 1.0):
            kit.oval(scene, (at[0] + end * 15.0, at[1]), (9.0, 6.0))
        kit.stand(scene, self.made, at, (self.made.width / 2, self.made.height))


# ---------------------------------------------------------------- the stills ---


def beside(path, title, notes, rows, cell=(68, 72), times=5):
    """Pictures ten times the game's size and, under each, at the size on screen. A row is a list of (words, truck,
    direction, state)."""
    gap, head, over = 8, 44 + 23 * len(notes) + 12, 30
    wide, high, small = cell[0] * ZOOM * times, cell[1] * ZOOM * times, cell[1] * ZOOM
    tall = over + high + small + 2 * gap
    page, pen = base.titled((len(rows[0]) * (wide + gap) + gap, head + len(rows) * tall), title, *notes)
    for row, cells in enumerate(rows):
        for column, (words, truck, direction, state) in enumerate(cells):
            x, y = gap + column * (wide + gap), head + row * tall
            kit.writer(22)(pen, (x, y + 2), words)
            scene = police.ground(cell, lambda _x, _y: "sidewalk", plain=True)
            truck.draw(scene, (cell[0] / 2, cell[1] - 5), direction, state)
            page.paste(police.enlarged(scene, times), (x, y + over))
            page.paste(scene.convert("RGB"), (x + (wide - scene.width) // 2, y + over + high + 4))
    kit.keep(page, path)


def in_the_game(path, folder):
    """Today's and the new one in frames of the game, cut to the street round the truck, at the size on screen."""
    size, gap, head, over = (640, 400), 10, 102, 30
    rows = (
        ("by day, backed into the wall on the left", "east-day", (330, 160)),
        ("by day, backed into the wall on the right", "west-day", (320, 200)),
        ("at the end of the day's light", "west-dusk", (320, 200)),
    )
    page, pen = base.titled(
        (2 * (size[0] + gap) + gap, head + len(rows) * (size[1] + over + gap)),
        "In the game, where the game itself placed the truck: today | new",
        "At the size on screen. The truck is always beside a side wall, and the wall hides its last 15 pixels of 62.",
    )
    for row, (words, name, corner) in enumerate(rows):
        for column, which in enumerate(("today", "new")):
            x, y = gap + column * (size[0] + gap), head + row * (size[1] + over + gap)
            kit.writer(20)(pen, (x, y + 2), f"{which.capitalize()}, {words}")
            frame = Image.open(folder / f"{which}-{name}.png").convert("RGB")
            page.paste(frame.crop((*corner, corner[0] + size[0], corner[1] + size[1])), (x, y + over))
    kit.keep(page, path)


def block(scene, box, gates, facade=0):
    """A building as the game shows one: its flat roof with a pale coping, and under it `facade` pixels of its front. A
    gate is an opening to a yard, its two leaves folded in."""
    pen = ImageDraw.Draw(scene)
    x0, y0, x1, y1 = (v * ZOOM for v in box)
    pen.rectangle([x0, y0, x1 - 1, y1 - 1], fill=TAN, outline=EDGE, width=2)
    pen.rectangle([x0 + 2, y0 + 2, x1 - 3, y1 - 3], outline=COPING, width=4)
    if facade:
        top = y1 - facade * ZOOM
        pen.rectangle([x0, top, x1 - 1, y1 - 1], fill=BRICK, outline=EDGE, width=2)
        for n, x in enumerate(range(x0 + 14, x1 - 24, 44)):
            pen.rectangle(
                [x, top + 16, x + 18, top + 44], fill=LIT if n % 3 == 0 else "#33343d", outline=COPING, width=2
            )
    for gx0, gy0, gx1, gy1 in gates:
        yard = police.ground((gx1 - gx0, gy1 - gy0), lambda _x, _y: "courtyard")
        kit.lay(scene, yard, (gx0 * ZOOM, gy0 * ZOOM))
        a, b, c, d = (v * ZOOM for v in (gx0, gy0, gx1, gy1))
        sideways = gx0 == box[0] or gx1 == box[2]
        for at in (b, d) if sideways else (a, c):
            spot = (a, at - 3, c, at + 3) if sideways else (at - 3, b, at + 3, d)
            pen.rectangle(spot, fill="#2f3742", outline=EDGE, width=1)


def at_a_gate(path, today, new):
    """The truck where the game stands it, with a gate in the wall it backs into: on a street running up the picture,
    and on one running across, where the game never puts it. By day and at dusk, and with today's."""
    across, along = (9 * TILE, 8 * TILE), (9 * TILE, 8 * TILE)
    gap, head, over, high = 12, 102, 30, 8 * TILE * ZOOM
    page, pen = base.titled(
        (2 * across[0] * ZOOM + 3 * gap, head + 3 * (over + high) + gap),
        "Not in the game: the same truck, with a gate in the wall it backs into",
        "At the size on screen. Left: where the game stands it today. Right: a street the game never puts it on.",
    )

    def upright(x, _y):
        road = {3: "road_line_e", 4: "road_line_w"}
        return {2: "sidewalk_kerb_e", 5: "sidewalk_kerb_w"}.get(x, road.get(x, "sidewalk"))

    def flat(_x, y):
        road = {3: "road_line_s", 4: "road_line_n"}
        return {2: "sidewalk_kerb_s", 5: "sidewalk_kerb_n"}.get(y, road.get(y, "sidewalk"))

    def played(size, names, blocks, things):
        scene = police.ground(size, names)
        for spot in blocks:
            block(scene, *spot)
        for _foot, draw in sorted(things, key=lambda one: one[0]):
            draw(scene)
        return scene

    def up(truck):
        left, right = TILE, 7 * TILE
        here = [
            (100, lambda s: truck.draw(s, (left + WALL, 100), "east")),
            (190, lambda s: truck.draw(s, (right - WALL, 190), "west")),
            (52, lambda s: plain.passer_by(s, (right - 18, 46), "south", 2, police.COAT)),
            (150, lambda s: plain.passer_by(s, (left + 40, 146), "north", 4, "7a6a52")),
            (148, lambda s: police.crowd_car(s, (4 * TILE + 16, 120), "north", police.GREEN)),
            (228, lambda s: police.crowd_car(s, (3 * TILE + 16, 200), "south", police.GREY)),
            (222, lambda s: kit.Mother().draw(s, (left + 12, 214), 20.0)),
        ]
        blocks = [
            ((-2, -2, left, 258), [(-2, 70, left, 114)]),
            ((right, -2, 290, 258), [(right, 160, 290, 204)]),
        ]
        return played(across, upright, blocks, here)

    def over_it(truck):
        top, low = TILE, 7 * TILE
        # A truck seen from an end lies half its length to either side of its middle.
        here = [
            (top + WALL + HALF_LONG, lambda s: truck.draw(s, (90, top + WALL + HALF_LONG), "south")),
            (low - WALL + HALF_LONG, lambda s: truck.draw(s, (200, low - WALL + HALF_LONG), "north")),
            (70, lambda s: plain.passer_by(s, (170, 66), "west", 3, police.COAT)),
            (126, lambda s: police.crowd_car(s, (190, 114), "west", police.BROWN)),
            (158, lambda s: police.crowd_car(s, (70, 146), "east", police.GREEN)),
            (204, lambda s: plain.passer_by(s, (256, 200), "west", 1, "7a6a52")),
            (205, lambda s: kit.Mother().draw(s, (110, 200), 20.0)),
        ]
        blocks = [((-2, -30, 290, top), [(70, -2, 110, top)], 30), ((-2, low, 290, 258), [(180, low, 220, 258)])]
        return played(along, flat, blocks, here)

    rows = (
        ("New, by day", new, lambda s: s.convert("RGB")),
        ("New, at dusk", new, base.dark),
        ("Today's, by day", today, lambda s: s.convert("RGB")),
    )
    for row, (words, truck, light) in enumerate(rows):
        y = head + row * (over + high)
        kit.writer(22)(pen, (gap, y + 2), words)
        for column, scene in enumerate((up(truck), over_it(truck))):
            page.paste(light(scene), (gap + column * (scene.width + gap), y + over))
    kit.keep(page, path)


def told_apart(path, vehicles):
    """The truck in a row with the other trucks and the delivery van, by day, at dusk and by their shapes alone."""
    apart, high, gap, head, over = 78, 62, 12, 82, 28
    size = (len(vehicles) * apart, high)
    page, pen = base.titled(
        (size[0] * ZOOM + 2 * gap, head + 24 + 3 * (high * ZOOM + over)),
        "Told apart: the backing truck and the other events' vehicles",
        "At the size on screen, all heading east. The moving van and the army truck are still today's drawings.",
    )
    for column, name in enumerate(vehicles):
        kit.writer(18)(pen, (gap + (column + 0.5) * apart * ZOOM, head), name, "ma")

    def row():
        scene = police.ground((size[0] + TILE, 2 * TILE), lambda _x, _y: "sidewalk").crop((0, 0, size[0] * 2, high * 2))
        for column, vehicle in enumerate(vehicles.values()):
            vehicle.draw(scene, ((column + 0.5) * apart, high - 8), "east")
        return scene

    def bare():
        scene = Image.new("RGBA", (size[0] * ZOOM, high * ZOOM), "#b9ada0")
        for column, vehicle in enumerate(vehicles.values()):
            picture = vehicle.whole("east")
            shape = Image.new("RGBA", picture.size, kit.INK)
            shape.putalpha(picture.getchannel("A"))
            kit.stand(scene, shape, ((column + 0.5) * apart, high - 8), (shape.width / 2, shape.height))
        return scene

    for n, (words, scene) in enumerate((("By day", row()), ("At dusk", base.dark(row())), ("Their shapes", bare()))):
        y = head + 24 + n * (high * ZOOM + over)
        kit.writer(18)(pen, (gap, y + 2), words)
        page.paste(scene.convert("RGB"), (gap, y + over - 4))
    kit.keep(page, path)


def parts(path, truck):
    """The pictures the game would hold: the body and the wheels apart, put together, and its long shadow."""
    cell, times, side, over = (96, 86), 3, 130, 84
    page, pen = base.titled(
        (side + 8 * cell[0] * times + 12, over + 4 * (cell[1] * times + 6)),
        "The new truck's pictures, three times enlarged",
    )
    for column, direction in enumerate(WAYS):
        kit.writer(18)(pen, (side + (column + 0.5) * cell[0] * times, 54), direction, "ma")
    for row, words in enumerate(("the body", "the wheels", "the two\ntogether", "the shadow")):
        strip = Image.new("RGBA", (8 * cell[0], cell[1]), "#9f8d78")
        for column, direction in enumerate(WAYS):
            if row == 3:
                anchor, made = truck.report["shadow"]["anchor"], truck.cast(direction)
                at = (column * cell[0] + cell[0] // 2 - anchor[0], cell[1] - 30 - anchor[1])
                shade = Image.new("RGBA", made.size, kit.SHADOW[:3])
                shade.putalpha(made.getchannel("A").point([round(v * 0.5) for v in range(256)]))
                kit.lay(strip, shade, tuple(round(v) for v in at))
                continue
            made = truck.whole(direction) if row == 2 else truck.part(direction, "plain", row == 1)
            foot = cell[1] - 2 + truck.empty(direction)
            kit.lay(strip, made, (column * cell[0] + (cell[0] - made.width) // 2, foot - made.height))
        y = over - 6 + row * (cell[1] * times + 6)
        kit.writer(18)(pen, (14, y + cell[1] * times // 2), words, "lm")
        page.paste(police.enlarged(strip, times), (side, y))
    kit.keep(page, path)


def render(path, truck):
    """The model's own render, finer than anything the game draws."""
    fine, cell = 7, (68, 70)
    page, pen = base.titled(
        (4 * cell[0] * fine + 24, 50 + 2 * (cell[1] * fine + 30)),
        "The model's render: seven times finer than the game, which never draws this",
    )
    for n, direction in enumerate(WAYS):
        made = Image.open(truck.folder / "plain" / "large" / f"backing_truck_{direction}.png").convert("RGBa")
        made = made.resize((made.width * fine // 16, made.height * fine // 16), kit.MEAN).convert("RGBA")
        scene = Image.new("RGBA", (cell[0] * fine, cell[1] * fine), "#9f8d78")
        foot = (cell[1] - 2 + truck.empty(direction)) * fine
        kit.lay(scene, made, ((scene.width - made.width) // 2, foot - made.height))
        x, y = 12 + n % 4 * scene.width, 46 + n // 4 * (scene.height + 30)
        kit.writer(18)(pen, (x + scene.width // 2, y + 4), direction, "ma")
        page.paste(scene.convert("RGB"), (x, y + 28))
    kit.keep(page, path)


# --------------------------------------------------------------- the numbers ---


def measured(today, new, others, footprints):
    back, front, right, left = footprints["vehicles"]["backing_truck"]["rear, front, right, left"]
    old = [today.part(way, "plain", wheels) for way in SEEN for wheels in (False, True)]
    west = (("west", "east"), ("south-west", "south-east"), ("north-west", "north-east"))
    return {
        "on the ground, long, wide and high": [
            round(front - back, 1),
            round(left - right, 1),
            footprints["vehicles"]["backing_truck"]["height"],
        ],
        "size of the drawing, today": {way: base.ink(today.whole(way)) for way in WAYS},
        "size of the drawing, new": {way: base.ink(new.whole(way)) for way in WAYS},
        "size of the drawing, the others heading east": {
            name: base.ink(one.whole("east")) for name, one in others.items() if one is not new
        },
        "canvas": {way: list(new.part(way).size) for way in WAYS},
        "pixels a mirrored picture would get wrong": {
            one: base.differs(new.whole(one), new.whole(two).transpose(Image.Transpose.FLIP_LEFT_RIGHT))
            for one, two in west
        },
        "pictures and KiB": {
            "today, bodies and wheels": [len(old), base.kibibytes(old)],
            "today, the side in play": [2, base.kibibytes(old[:2])],
            "new, bodies": [8, base.kibibytes([new.part(way) for way in WAYS])],
            "new, wheels": [8, base.kibibytes([new.part(way, "plain", True) for way in WAYS])],
            "new, long shadows": [8, base.kibibytes([new.cast(way) for way in WAYS])],
            "new, east and west, body and wheels in one": [
                2,
                base.kibibytes([new.part(way) for way in ("east", "west")]),
            ],
            "new, the shadows of east and west": [2, base.kibibytes([new.cast(way) for way in ("east", "west")])],
        },
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--renders", type=Path, required=True, help="what backing_truck.py wrote")
    parser.add_argument("--today", type=Path, required=True, help="today's drawings at 1x")
    parser.add_argument("--captures", type=Path, required=True, help="the six frames of the game")
    parser.add_argument("--plain", type=Path, required=True, help="the plain delivery van's pictures")
    parser.add_argument("--boxy", type=Path, required=True, help="the boxy delivery truck's pictures")
    parser.add_argument("--fire", type=Path, required=True, help="the fire truck's pictures")
    parser.add_argument("--footprints", type=Path, required=True, help="the footprints.json of this truck")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    options = parser.parse_args()
    out = options.out
    out.mkdir(parents=True, exist_ok=True)
    today, new = Today(options.today), Modelled(options.renders)
    vehicles = {
        "backing truck": new,
        "moving van": Drawn(options.today, "moving_van", True),
        "boxy delivery truck": base.Parked(options.boxy, "boxy_truck"),
        "delivery van": base.Parked(options.plain, "delivery_van"),
        "fire truck": base.Parked(options.fire, "fire_truck"),
        "army truck": Drawn(options.today, "army_truck", True),
    }
    under = "Ten times the game's size, in its own pixels, and under each at the size on screen."
    for name, group in (("straight", police.STRAIGHT), ("aslant", police.ASLANT)):
        note = "The game shows this truck heading east and west and no other way; the rest are made in case it turns."
        pairs = [[(f"{truck.name}, {way}", truck, way, "plain") for truck in (today, new)] for way in group]
        rows = [pairs[0] + pairs[1], pairs[2] + pairs[3]]
        beside(out / f"today-and-new-{name}.png", "The backing truck, today | new", [under, note], rows)
    bars = (("plain", "as the new one has it"), ("stripes", "with red and white bars, left off"))
    rears = [[(f"{way}, {words}", new, way, state) for way in ("north", "north-east") for state, words in bars]]
    beside(out / "bars-on-the-rear.png", "The bar under its rear, black as today's and with bars", [under], rears)
    in_the_game(out / "in-the-game.png", options.captures)
    at_a_gate(out / "at-a-gate.png", today, new)
    told_apart(out / "told-apart.png", vehicles)
    parts(out / "parts.png", new)
    render(out / "render.png", new)
    numbers = measured(today, new, vehicles, json.loads(options.footprints.read_text()))
    (out / "numbers.json").write_text(json.dumps(numbers, indent=1) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
