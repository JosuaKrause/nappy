"""Shows the modelled unmarked van beside today's, and beside the two delivery vehicles it has to be told from.

    uv run python compose.py --renders DIR --today DIR --plain DIR --boxy DIR --out DIR

Run from the repository root. `--renders` holds what `unmarked_van.py` wrote, `--today` today's drawings as
`tools/svg-preview.sh --scale 1` writes them, `--plain` and `--boxy` the plain delivery van and the boxy delivery truck
as their own scripts wrote them (the README says which). A scene is put together at two pixels for each pixel of a
picture, the size on screen, and enlarged from there in hard pixels. Only `render.png` is finer than the game draws,
and says so.

The van is stood as the game stands it (`EventLook.body_anchor()`), today's with its two ovals
(`GroundShape.paired_shadow_ovals()`) and the new one with its long shadow laid as `CarLook.cast_on()` lays a crowd
car's. The street, the cars and the people are drawn by the police car's and the delivery van's `compose.py`
(brisk-toad), run from their own folders. The clip is read back and compared with what was drawn; `numbers.json` has
what was measured on the way.
"""

import argparse
import functools
import importlib.util
import json
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw

PLAIN = Path(__file__).resolve().parent.parent / "brisk-toad-blender-delivery-van-2026-12-14" / "compose.py"
spec = importlib.util.spec_from_file_location("plain_compose", PLAIN)
plain = importlib.util.module_from_spec(spec)
spec.loader.exec_module(plain)
police, kit = plain.police, plain.kit
WAYS, VIEWS, TILE, ZOOM = plain.WAYS, plain.VIEWS, plain.TILE, plain.ZOOM

SPINE, ROUND = 10.0, 13.0  # `VAN_BODY_HALF_LENGTH` and `VAN_BODY_RADIUS` in `event_catalogue.gd`
# The last of the daylight (`Palette.LIGHT_DUSK`) under the cast of act III (`Palette._ACT_TINT`), when the van comes.
DUSK = tuple(light * cast for light, cast in zip((0.52, 0.54, 0.74), (0.82, 0.86, 0.95), strict=True))
WHEEL_STEPS, STRIDE = 3, 8.0  # the wheels' pictures, and the road from one to the next (busy-koala)
OPEN = {name: "left" if "west" in name else "right" for name in WAYS}  # whose door a heading shows
SLIDES = ("slide_1", "slide_2", "slide_3", "slide_4")


class Today(police.Today):
    """Today's drawings: the side is drawn facing west, the others facing east, and each is mirrored for the rest."""

    EMPTY = {"side": 0, "front": 5, "back": 5, "front_diagonal": 4, "back_diagonal": 4}

    @functools.cache
    def part(self, direction, state, wheels, step):
        view, mirrored = VIEWS[direction]
        name = "unmarked_van" + ("" if view == "side" else f"_{view}") + ("_wheels" if wheels else "")
        made = Image.open(self.folder / f"{name}@1x.png").convert("RGBA")
        return made.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if mirrored != (view == "side") else made

    def empty(self, direction):
        return self.EMPTY[VIEWS[direction][0]]

    def picture(self, direction, wheels=False):
        return self.part(direction, "shut", wheels, 0)

    def draw(self, scene, at, direction, state="shut", gone=0.0):
        """The van with its middle at `at` after `gone` pixels of road: its body rises, its wheels and shadow do not."""
        line = (at[0], at[1] + SPINE * abs(WAYS[direction][1]) + ROUND)
        self.shadow(scene, line, direction)
        # The wheels take a step, and the body its bob, each time the van is drawn again.
        steps = int(gone / STRIDE + 1e-6)
        # From the front and behind the tires stand under the body's edge (`WHEELS_BEHIND_THE_BODY`).
        order = (True, False) if self.name == "Today" and direction in ("south", "north") else (False, True)
        for wheels in order:
            made = self.part(direction, state, wheels, steps % WHEEL_STEPS)
            risen = 0.0 if wheels else police.lift(steps * STRIDE)
            kit.stand(scene, made, (line[0], line[1] + self.empty(direction) - risen), (made.width / 2, made.height))

    def whole(self, direction, state="shut"):
        """The picture at rest."""
        made = self.part(direction, state, False, 0).copy()
        wheels = self.part(direction, state, True, 0)
        if self.name == "Today" and direction in ("south", "north"):
            made, wheels = wheels.copy(), made
        made.alpha_composite(wheels)
        return made

    def shadow(self, scene, line, direction):
        x, y = WAYS[direction]
        half = (abs(y) * ROUND + abs(x) * SPINE * 0.6, ROUND * 0.4)
        for end in (-1.0, 1.0):
            behind = (y * SPINE * end - abs(y) * SPINE) * 0.6
            kit.oval(scene, (line[0] + x * SPINE * end, line[1] + behind), half)


class Modelled(Today):
    """The Blender van, by the folders of its states."""

    name = "New"

    def __init__(self, folder):
        super().__init__(folder)
        self.report = json.loads((folder / "shut" / "report.json").read_text())

    @functools.cache
    def part(self, direction, state, wheels, step):
        if state == "open":
            state = OPEN[direction]
        elif state == "shut" and wheels and step and direction not in ("south", "north"):
            state = f"wheel_{step}"
        kind = "wheels" if wheels else "body"
        return Image.open(self.folder / state / f"unmarked_van_{direction}_{kind}.png").convert("RGBA")

    def empty(self, direction):
        return self.report["empty rows"][direction]

    def shadow(self, scene, line, direction):
        anchor = self.report["shadow"]["anchor"]
        made = Image.open(self.folder / "shut" / "shadow" / f"unmarked_van_{direction}.png").convert("RGBA")
        police.shade(scene, made, (line[0] - anchor[0], line[1] - anchor[1]))


class Parked(plain.Modelled):
    """A delivery vehicle from its own script, by the name its pictures carry. It stands with its tires on its spot."""

    def __init__(self, folder, stem):
        super().__init__(folder)
        self.stem = stem

    @functools.cache
    def picture(self, direction, wheels=False):
        return Image.open(self.folder / f"{self.stem}_{direction}.png").convert("RGBA")

    def whole(self, direction):
        return self.picture(direction)

    def shadow(self, scene, at, direction):
        anchor = self.report["shadow"]["anchor"]
        made = Image.open(self.folder / "shadow" / f"{self.stem}_{direction}.png").convert("RGBA")
        police.shade(scene, made, (at[0] - anchor[0], at[1] - self.empty(direction) - anchor[1]))


def titled(size, title, *lines):
    """A page with its title and the lines under it, and the pen it is drawn with."""
    page = Image.new("RGB", size, kit.PAPER)
    pen = ImageDraw.Draw(page)
    kit.writer(28)(pen, (12, 8), title)
    for n, words in enumerate(lines):
        kit.writer(18, kit.SOFT)(pen, (12, 46 + 23 * n), words)
    return page, pen


def standing(van, direction, cell, state="shut"):
    """The van on the road, its tires near the bottom of the cell."""
    scene = police.ground(cell, lambda _x, _y: "road", plain=True)
    van.draw(scene, (cell[0] / 2, cell[1] - 5 - ROUND - SPINE * abs(WAYS[direction][1])), direction, state)
    return scene


# ---------------------------------------------------------------- the stills ---


def beside(path, title, notes, rows, times=5):
    """Pictures ten times the game's size and, in the corner under each, at the size on screen. A row is a list of
    (words, van, direction, state)."""
    cell, gap, head, over = (62, 56), 8, 44 + 23 * len(notes) + 12, 30
    wide, high, small = cell[0] * ZOOM * times, cell[1] * ZOOM * times, cell[1] * ZOOM
    tall = over + high + small + 2 * gap
    page, pen = titled((len(rows[0]) * (wide + gap) + gap, head + len(rows) * tall), title, *notes)
    for row, cells in enumerate(rows):
        for column, (words, van, direction, state) in enumerate(cells):
            x, y = gap + column * (wide + gap), head + row * tall
            kit.writer(22)(pen, (x, y + 2), words)
            scene = standing(van, direction, cell, state)
            page.paste(police.enlarged(scene, times), (x, y + over))
            page.paste(scene.convert("RGB"), (x + (wide - scene.width) // 2, y + over + high + 4))
    kit.keep(page, path)


def dark(scene):
    """A scene in the light of dusk: every color times the light, as `CanvasModulate` does it."""
    bands = [
        band.point([round(v * share) for v in range(256)])
        for band, share in zip(scene.convert("RGB").split(), DUSK, strict=True)
    ]
    return Image.merge("RGB", bands)


def told_apart(path, van, parked, boxy):
    """A street from west to east and one from north to south with the van coming and going and the two harmless ones at
    the curb, at the size on screen, by day and at dusk; and beside them the three as bare shapes."""
    along, across, shapes = (12 * TILE, 6 * TILE), (6 * TILE, 6 * TILE), (7 * TILE, 6 * TILE)
    gap, head, over, high = 12, 78, 30, 6 * TILE * ZOOM
    page, pen = titled(
        ((along[0] + across[0] + shapes[0]) * ZOOM + 4 * gap, head + 2 * (over + high) + gap),
        "Told apart: on the sidewalk the two delivery vehicles, on the road the unmarked van, coming and going",
        "At the size on screen. At the right the three by their shapes alone.",
    )

    def flat(_x, y):
        return ("sidewalk", "sidewalk_kerb_s", "road_line_s", "road_line_n", "sidewalk_kerb_n", "sidewalk")[y]

    def upright(x, _y):
        return ("sidewalk", "sidewalk_kerb_e", "road_line_e", "road_line_w", "sidewalk_kerb_w", "sidewalk")[x]

    def street():
        scene = police.ground(along, flat)
        here = [
            (40, lambda s: plain.passer_by(s, (44, 34), "east", 1, police.COAT)),
            (48, lambda s: parked.draw(s, (112, 48), "east")),
            (47, lambda s: boxy.draw(s, (262, 48), "east")),
            (93, lambda s: van.draw(s, (186, 80), "west")),
            (94, lambda s: police.crowd_car(s, (324, 80), "west", police.GREEN)),
            (125, lambda s: van.draw(s, (106, 112), "east")),
            (126, lambda s: police.crowd_car(s, (236, 112), "east", police.BROWN)),
            (157, lambda s: plain.passer_by(s, (330, 150), "west", 3, "7a6a52")),
        ]
        for _down, draw in sorted(here, key=lambda one: one[0]):
            draw(scene)
        return scene

    def avenue():
        scene = police.ground(across, upright)
        here = [
            (70, lambda s: van.draw(s, (80, 46), "south")),
            (80, lambda s: parked.draw(s, (48, 100), "east")),
            (82, lambda s: boxy.draw(s, (144, 62), "east")),
            (150, lambda s: van.draw(s, (112, 138), "north")),
            (172, lambda s: police.crowd_car(s, (80, 150), "south", police.GREY)),
            (140, lambda s: plain.passer_by(s, (180, 140), "north", 4, "7a6a52")),
        ]
        for _down, draw in sorted(here, key=lambda one: one[0]):
            draw(scene)
        return scene

    def bare():
        made = Image.new("RGBA", (shapes[0] * ZOOM, high), "#b9ada0")
        for column, vehicle in enumerate((van, parked, boxy)):
            x = 38 + column * 74
            for foot, direction in ((58, "east"), (116, "south-east"), (178, "south")):
                picture = vehicle.whole(direction)
                shape = Image.new("RGBA", picture.size, kit.INK)
                shape.putalpha(picture.getchannel("A"))
                kit.stand(made, shape, (x, foot + vehicle.empty(direction)), (shape.width / 2, shape.height))
        return made

    scenes = street(), avenue(), bare()
    for row, (words, light) in enumerate((("By day", lambda s: s.convert("RGB")), ("At dusk", dark))):
        x, y = gap, head + row * (over + high)
        kit.writer(22)(pen, (x, y + 2), words)
        for n, scene in enumerate(scenes):
            page.paste(light(scene), (x, y + over))
            if n == 2:
                for column, name in enumerate(("unmarked", "delivery van", "boxy truck")):
                    kit.writer(17)(pen, (x + (38 + column * 74) * ZOOM, y + 6), name, "ma")
            x += scene.width + gap
    kit.keep(page, path)


def parts(path, van):
    """The pictures the game would hold: the body and the wheels apart, put together, and with a door open."""
    cell, times, side, over = (56, 52), 4, 170, 84
    rows = (
        ("the body", [("shut", False, 0, 0)]),
        ("the wheels", [("shut", True, 0, 0)]),
        ("rolled on by\na third", [("shut", True, 1, 0)]),
        ("and by two", [("shut", True, 2, 0)]),
        ("at rest", [("shut", False, 0, 0), ("shut", True, 0, 0)]),
        ("driving, the\nbody risen\na pixel", [("shut", False, 0, 1), ("shut", True, 1, 0)]),
        ("standing,\na door open", [("open", False, 0, 0), ("open", True, 0, 0)]),
    )
    page, pen = titled(
        (side + 8 * cell[0] * times + 12, over + len(rows) * (cell[1] * times + 6)),
        "The new van's pictures, four times enlarged",
    )
    for column, direction in enumerate(WAYS):
        kit.writer(18)(pen, (side + (column + 0.5) * cell[0] * times, 54), direction, "ma")
    for row, (words, shown) in enumerate(rows):
        strip = Image.new("RGBA", (8 * cell[0], cell[1]), plain.ROAD)
        for column, direction in enumerate(WAYS):
            for state, wheels, step, risen in shown:
                made = van.part(direction, state, wheels, step)
                foot = cell[1] - 2 + van.empty(direction) - risen
                kit.lay(strip, made, (column * cell[0] + (cell[0] - made.width) // 2, foot - made.height))
        y = over - 6 + row * (cell[1] * times + 6)
        kit.writer(18)(pen, (14, y + cell[1] * times // 2), words, "lm")
        page.paste(police.enlarged(strip, times), (side, y))
    kit.keep(page, path)


def render(path, van):
    """The model's own render, finer than anything the game draws."""
    fine, cell = 8, (58, 52)
    page, pen = titled(
        (4 * cell[0] * fine + 24, 50 + 4 * (cell[1] * fine + 30)),
        "The model's render: eight times finer than the game, which never draws this",
    )
    for n, (state, direction) in enumerate((state, way) for state in ("shut", "open") for way in WAYS):
        folder = van.folder / (OPEN[direction] if state == "open" else state) / "large"
        made = Image.open(folder / f"unmarked_van_{direction}.png").convert("RGBa")
        made = made.resize((made.width * fine // 16, made.height * fine // 16), kit.MEAN).convert("RGBA")
        scene = Image.new("RGBA", (cell[0] * fine, cell[1] * fine), plain.ROAD)
        foot = (cell[1] - 2 + van.empty(direction)) * fine
        kit.lay(scene, made, ((scene.width - made.width) // 2, foot - made.height))
        x, y = 12 + n % 4 * scene.width, 46 + n // 4 * (scene.height + 30)
        kit.writer(18)(pen, (x + scene.width // 2, y + 4), f"{direction}, {state}", "ma")
        page.paste(scene.convert("RGB"), (x, y + 28))
    kit.keep(page, path)


# ------------------------------------------------------------------ the clip ---


def drive_up(path, rows, ms=40, times=2):
    """The van drives up at 130 pixels a second (`Tuning.CAR_SPEED`), stops, its door slides open, shuts again, and it
    drives off. It brakes as the crowd's cars do, and how fast the door goes is this clip's choice."""
    size, speed, reach = (9 * TILE, 2 * TILE), 130.0, 3 * 64.0
    brakes = speed * speed / (2.0 * 320.0)  # `CarStrategy.CAR_BRAKE`, the crowd's cars'
    slow = 2.0 * brakes / speed  # seconds from full speed to a stand
    cruise = (reach - brakes) / speed

    def gone(t):
        """The road behind it `t` seconds after it set out toward its stop."""
        if t < cruise:
            return speed * t
        left = max(0.0, 1.0 - (t - cruise) / slow)
        return reach - brakes * left * left

    arrive, slide, still = cruise + slow, 0.6, 1.4
    door = ("shut", *SLIDES, "open")

    def at(t):
        """How far it has gone and how its door stands, `t` seconds into the clip."""
        if t < arrive:
            return gone(t), "shut"
        t -= arrive + 0.2
        if t < slide + still + slide + 0.2:
            share = min(1.0, max(0.0, t / slide), 1.0) if t < slide + still else 1.0 - (t - slide - still) / slide
            return reach, door[max(0, min(5, round(share * 5)))]
        t -= slide + still + slide + 0.2
        return 2.0 * reach - gone(arrive - t), "shut"

    count = round((2 * arrive + 0.4 + 2 * slide + still) * 1000 / ms)
    wide, high, head = size[0] * ZOOM * times, size[1] * ZOOM * times, 30
    page = Image.new("RGB", (wide, len(rows) * (high + head)), kit.PAPER)
    pen = ImageDraw.Draw(page)
    road = Image.new("RGBA", (size[0] * ZOOM, size[1] * ZOOM), plain.ROAD)
    for x in range(8, size[0], TILE):
        ImageDraw.Draw(road).rectangle([x * ZOOM, 6, (x + 16) * ZOOM, 9], fill="#b9b2a0")
    for row, (words, _van) in enumerate(rows):
        kit.writer(19)(pen, (10, row * (high + head) + 4), words)
    frames = []
    for n in range(count):
        made = page.copy()
        far, state = at(n * ms / 1000.0)
        for row, (_words, van) in enumerate(rows):
            scene = road.copy()
            van.draw(scene, (size[0] / 2 - reach + far, size[1] - 5 - ROUND), "east", state, far)
            made.paste(police.enlarged(scene, times), (0, row * (high + head) + head))
        frames.append(made)
    kit.save_clip(path, frames, [ms] * count)
    return {"seconds": count * ms / 1000.0, "pixels a second": speed, "seconds the door takes": slide}


# --------------------------------------------------------------- the numbers ---


def ink(picture):
    """The size of a drawing, from its first to its last pixel that is at least half solid."""
    box = picture.getchannel("A").point([255 * (v > 127) for v in range(256)]).getbbox()
    return [box[2] - box[0], box[3] - box[1]]


def differs(one, other):
    """How many pixels of two pictures differ by more than 24 of 255, and how many of the first are drawn on."""
    apart = functools.reduce(
        ImageChops.lighter, ImageChops.difference(one.convert("RGBa"), other.convert("RGBa")).split()
    )
    return f"{sum(v > 24 for v in apart.tobytes())} of {sum(a > 0 for a in one.getchannel('A').tobytes())}"


def kibibytes(pictures):
    """What pictures take as pixels of four bytes, before the atlas trims them."""
    return round(sum(made.width * made.height for made in pictures) * 4 / 1024)


def shadow_of(van, state, direction):
    return Image.open(van.folder / state / "shadow" / f"unmarked_van_{direction}.png").convert("RGBA")


def measured(today, new, others):
    seen = ("east", "south", "north", "south-east", "north-east")
    old = [today.part(way, "shut", wheels, 0) for way in seen for wheels in (False, True)]
    turning = [way for way in WAYS if way not in ("south", "north")]
    wheels = [new.part(way, "shut", True, step) for way in turning for step in range(WHEEL_STEPS)]
    wheels += [new.part(way, "shut", True, 0) for way in ("south", "north")]
    opened = [Image.open(path) for side in ("right", "left") for path in sorted((new.folder / side).glob("*_body.png"))]
    west = (("west", "east"), ("south-west", "south-east"), ("north-west", "north-east"))
    return {
        "size of the drawing, today": {way: ink(today.whole(way)) for way in WAYS},
        "size of the drawing, new, shut": {way: ink(new.whole(way)) for way in WAYS},
        "size of the drawing, new, open": {way: ink(new.whole(way, "open")) for way in WAYS},
        "size of the drawing, beside it": {name: ink(van.whole("east")) for name, van in others.items()},
        "canvas": {way: list(new.part(way, "shut", False, 0).size) for way in WAYS},
        "pixels a mirrored picture would get wrong": {
            f"{one}, {state}": differs(
                new.whole(one, state), new.whole(two, state).transpose(Image.Transpose.FLIP_LEFT_RIGHT)
            )
            for one, two in west
            for state in ("shut", "open")
        },
        "pixels of the shadow an open door changes": {
            way: differs(shadow_of(new, "shut", way), shadow_of(new, OPEN[way], way)) for way in WAYS
        },
        "pictures and KiB": {
            "today, bodies and wheels": [len(old), kibibytes(old)],
            "new, shut bodies": [8, kibibytes([new.part(way, "shut", False, 0) for way in WAYS])],
            "new, wheels": [len(wheels), kibibytes(wheels)],
            "new, standing with a door open, body and wheels in one": [len(opened), kibibytes(opened)],
            "new, the door on its way, for each heading": [len(SLIDES), len(SLIDES) * kibibytes([opened[0]])],
            "new, long shadows": [8, kibibytes([shadow_of(new, "shut", way) for way in WAYS])],
        },
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--renders", type=Path, required=True, help="what unmarked_van.py wrote")
    parser.add_argument("--today", type=Path, required=True, help="today's drawings at 1x")
    parser.add_argument("--plain", type=Path, required=True, help="the plain delivery van's pictures")
    parser.add_argument("--boxy", type=Path, required=True, help="the boxy delivery truck's pictures")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    options = parser.parse_args()
    out = options.out
    out.mkdir(parents=True, exist_ok=True)
    today, new = Today(options.today), Modelled(options.renders)
    parked, boxy = Parked(options.plain, "delivery_van"), Parked(options.boxy, "boxy_truck")
    under = "Ten times the game's size, in its own pixels, and under each at the size on screen."
    for name, group in (("straight", police.STRAIGHT), ("aslant", police.ASLANT)):
        pairs = [[(f"{van.name}, {way}", van, way, "shut") for van in (today, new)] for way in group]
        rows = [pairs[0] + pairs[1], pairs[2] + pairs[3]]
        beside(out / f"today-and-new-{name}.png", "The unmarked van, today | new", [under], rows)
    doors = [
        [
            (f"Today, {way}", today, way, "shut"),
            (f"New, {way}, its door shut", new, way, "shut"),
            (f"New, {way}, its door open", new, way, "open"),
        ]
        for way in ("east", "west")
    ]
    beside(out / "door-open.png", "Its door: open in today's drawing, and shut and open on the new one", [under], doors)
    told_apart(out / "told-apart.png", new, parked, boxy)
    parts(out / "parts.png", new)
    render(out / "render.png", new)
    clip = drive_up(
        out / "driving-up.webp",
        [("Today: its door always stands open", today), ("New: it drives up shut, stops, and the door slides", new)],
    )
    numbers = measured(today, new, {"the plain delivery van": parked, "the boxy delivery truck": boxy})
    (out / "numbers.json").write_text(json.dumps(numbers | {"the clip": clip}, indent=1) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
