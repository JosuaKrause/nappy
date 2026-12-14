"""Shows the modelled taxi beside the crowd's car it is made from, and in a line of them by day and at dusk.

    uv run python compose.py --renders DIR --crowd DIR --out DIR

Run from the repository root. `--renders` holds what `taxi.py` wrote and `--crowd` what `wheels.py --car car`
(busy-koala) wrote: the crowd's car with the muted spokes the player said yes to, which the cars round the taxi have
here. "Today" is the crowd's car as it is in the game, the pictures in `art/`.

A scene is put together at two pixels for each pixel of a picture, the size on screen, and enlarged from there in hard
pixels. Only `render.png` is finer than the game draws, and says so. The cars are stood, shaded, bobbed and rolled by
the `compose.py` of busy-koala, and the street is the police car's (brisk-toad), both run from their own folders. The
clip is read back and compared with what was drawn; `numbers.json` has what was measured on the way.
"""

import argparse
import functools
import importlib.util
import json
import math
import types
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw

KOALA = Path(__file__).resolve().parent.parent / "busy-koala-wheels-with-spokes-2026-12-14" / "compose.py"
spec = importlib.util.spec_from_file_location("koala_compose", KOALA)
koala = importlib.util.module_from_spec(spec)
spec.loader.exec_module(koala)
show, kit, crowd = koala.show, koala.kit, koala.crowd
TILE, ZOOM, WAYS, VIEWS, EMPTY = koala.TILE, koala.ZOOM, koala.WAYS, koala.VIEWS, koala.EMPTY
FLIP = Image.Transpose.FLIP_LEFT_RIGHT

# The taxi's paint, which the game would multiply onto the white body as it does the crowd's six.
YELLOW = "e3a21c"
# The last of the daylight (`Palette.LIGHT_DUSK`) under the cast of act I (`Palette._ACT_TINT`).
DUSK = tuple(light * cast for light, cast in zip((0.52, 0.54, 0.74), (1.02, 0.99, 0.93), strict=True))
COSTLY, LETHAL, EDGE = "#e8b64a", "#8f2f38", "#221f28"  # `Palette.MARK_COSTLY`, `MARK_LETHAL` and `OUTLINE`
# The rim round a body that is costing her (`EntityHalo`, `ExcitementHalo`): its colors at 0 and at 20 points, the
# points at which it is solid, its strength there, and how many copies of the body it is drawn from and how far out.
PALE, ORANGE, SOLID, STRENGTH, COPIES, OUT = "f3e0a0", "e8791a", 15.0, 0.75, 12, 4.0
MARK, MARK_HEIGHT = 15.0 * 0.55, 30.0  # `CrowdAgent.MARK_WIDTH` with no horn sounding, and `MARK_HEIGHT`
SLATE, SAND = "57606b", "9a9384"


class Taxi(koala.CrowdCar):
    """The taxi in one of the ways it is dressed. `signs` collects where its sign is, for a light over the dusk."""

    def __init__(self, folder, kind="plain", paint=YELLOW):
        self.folder, self.kind, self.paint = folder, kind, paint
        self.report = json.loads((folder / "report.json").read_text())
        self.look = types.SimpleNamespace(steps=self.report["steps"])
        self.signs, self.name = [], "The taxi"

    def part(self, name, direction):
        view, mirrored = VIEWS[direction]
        made = Image.open(self.folder / name.replace("#", view)).convert("RGBA")
        return made.transpose(FLIP) if mirrored else made

    @functools.cache
    def picture(self, direction, wheels=False, step=0):
        if wheels:
            return self.part(f"taxi_#_wheels_{0 if direction in ('south', 'north') else step}.png", direction)
        made = crowd.tinted(self.part("taxi_#_body.png", direction), self.paint)
        made.alpha_composite(self.part(f"{self.kind}/taxi_#_trim.png", direction))
        return made

    def shadow(self, scene, ground_line, direction):
        anchor = self.report["shadow"]["anchor"]
        made = Image.open(self.folder / "shadow" / f"taxi_{direction}.png").convert("RGBA")
        show.shade(scene, made, (ground_line[0] - anchor[0], ground_line[1] - anchor[1]))

    def draw(self, scene, at, direction, step=0, gone=0.0, way=None):
        super().draw(scene, at, direction, step, gone, way)
        foot = at[1] + self.down(way or WAYS[direction]) + EMPTY[VIEWS[direction][0]] - show.lift(gone)
        self.signs.append((self.part("taxi_#_sign.png", direction), (at[0], foot)))


def whole(car, direction):
    made = car.picture(direction, False).copy()
    made.alpha_composite(car.picture(direction, True))
    return made


def dark(scene, signs=()):
    """The scene in the light of dusk: every color times the light, as `CanvasModulate` does it. The signs of a taxi
    that are handed in are laid over it in their own color, as a picture that the light does not reach would be."""
    bands = [
        band.point([round(v * share) for v in range(256)])
        for band, share in zip(scene.convert("RGB").split(), DUSK, strict=True)
    ]
    made = Image.merge("RGB", bands).convert("RGBA")
    for picture, foot in signs:
        kit.stand(made, picture, foot, (picture.width / 2, picture.height))
    return made.convert("RGB")


def titled(size, title, *lines):
    page = Image.new("RGB", size, kit.PAPER)
    pen = ImageDraw.Draw(page)
    kit.writer(28)(pen, (12, 8), title)
    for n, words in enumerate(lines):
        kit.writer(18, kit.SOFT)(pen, (12, 46 + 23 * n), words)
    return page, pen


def standing(car, direction, cell, light="day"):
    """One car on the road, its ground line near the bottom of the cell."""
    scene = show.ground(cell, lambda _x, _y: "road")
    if isinstance(car, Taxi):
        car.signs.clear()
    car.draw(scene, (cell[0] / 2, cell[1] - 5 - car.down(WAYS[direction])), direction)
    if light == "day":
        return scene.convert("RGB")
    return dark(scene, car.signs if light == "glowing" else ())


# ---------------------------------------------------------------- the stills ---


def cells(path, title, notes, rows, times=5, cell=(62, 50)):
    """Pictures `2 * times` times the game's size and, under each, at the size on screen. A row is a list of (words,
    car, direction, light)."""
    gap, head, over = 8, 44 + 23 * len(notes) + 12, 30
    wide, high, small = cell[0] * ZOOM * times, cell[1] * ZOOM * times, cell[1] * ZOOM
    tall = over + high + small + 2 * gap
    page, pen = titled((max(map(len, rows)) * (wide + gap) + gap, head + len(rows) * tall), title, *notes)
    for row, line in enumerate(rows):
        for column, (words, car, direction, light) in enumerate(line):
            x, y = gap + column * (wide + gap), head + row * tall
            kit.writer(22)(pen, (x, y + 2), words)
            scene = standing(car, direction, cell, light)
            page.paste(show.enlarged(scene, times), (x, y + over))
            page.paste(scene, (x + (wide - scene.width) // 2, y + over + high + 4))
    kit.keep(page, path)


def line(path, look, taxi):
    """A street from west to east and one from north to south, each with one taxi in a line of the crowd's cars, at the
    size on screen: by day, at dusk, and at dusk with the sign lit."""
    along, across = (15 * TILE, 5 * TILE), (6 * TILE, 5 * TILE)
    gap, head, over, high = 12, 78, 30, 5 * TILE * ZOOM

    def flat(_x, y):
        return ("sidewalk_kerb_s", "road_line_s", "road_line_n", "sidewalk_kerb_n", "sidewalk")[y]

    def upright(x, _y):
        return ("sidewalk", "sidewalk_kerb_e", "road_line_e", "road_line_w", "sidewalk_kerb_w", "sidewalk")[x]

    def other(paint):
        return koala.CrowdCar(look, paint)

    def scenes():
        taxi.signs.clear()
        street = show.ground(along, flat)
        show.walker(street, (150, 12), "south", "front")
        for x, car in (
            (52, other(show.GREY)),
            (126, other(SLATE)),
            (206, taxi),
            (292, other(show.BROWN)),
            (420, other(SAND)),
        ):
            car.draw(street, (x, 46), "west")
        for x, car in (
            (34, other(show.GREEN)),
            (136, other(SAND)),
            (222, other(show.GREY)),
            (318, taxi),
            (398, other(SLATE)),
        ):
            car.draw(street, (x, 78), "east")
        show.walker(street, (262, 122), "south", "front")
        signs = [list(taxi.signs)]
        taxi.signs.clear()
        avenue = show.ground(across, upright)
        for x, y, way, car in (
            (112, 6, "north", other(show.BROWN)),
            (80, 24, "south", other(show.GREY)),
            (112, 64, "north", taxi),
            (80, 84, "south", taxi),
            (112, 124, "north", other(SLATE)),
        ):
            car.draw(avenue, (x, y), way)
        return (street, avenue), [*signs, list(taxi.signs)]

    made, signs = scenes()
    rows = (
        ("By day", lambda n: made[n].convert("RGB")),
        ("At dusk, the sign a picture like the rest", lambda n: dark(made[n])),
        ("At dusk, the sign lit", lambda n: dark(made[n], signs[n])),
    )
    page, pen = titled(
        ((along[0] + across[0]) * ZOOM + 3 * gap, head + len(rows) * (over + high) + gap),
        "A taxi in the line of the crowd's cars",
        "At the size on screen. The cars have the wheels with muted spokes that you said yes to.",
    )
    for row, (words, light) in enumerate(rows):
        y = head + row * (over + high)
        kit.writer(22)(pen, (gap, y + 2), words)
        page.paste(light(0), (gap, y + over))
        page.paste(light(1), (2 * gap + along[0] * ZOOM, y + over))
    kit.keep(page, path)


class Turning:
    """The taxi for the police car's junction, which has six directions: the other two drive with them."""

    def __init__(self, taxi):
        self.taxi, self.name = taxi, taxi.name

    def draw(self, scene, at, direction):
        cars = [(at, direction)]
        if direction == "south-west":
            cars.insert(0, ((362, 118), "north-west"))
        if direction == "north-east":
            cars.append(((278, 204), "south-east"))
        for place, way in cars:
            self.taxi.draw(scene, place, way)


def street(path, look, taxi):
    """The junction of the police car's own sheet with the taxi in its eight directions, by day and at dusk."""
    kept = show.crowd_car
    show.crowd_car = lambda s, at, way, paint: koala.CrowdCar(look, paint).draw(s, at, way)
    taxi.signs.clear()
    show.street(path, [Turning(taxi)])
    show.crowd_car = kept
    day = Image.open(path).convert("RGB")
    left, top = 12, 34  # where that sheet has its scene
    scene = day.crop((left, top, day.width - left, day.height - left))
    page, pen = titled(
        (day.width, 44 + 2 * (scene.height + 34)),
        "The taxi every way it drives, among the crowd's cars, at the size on screen",
    )
    for n, (words, made) in enumerate(
        (("By day", scene), ("At dusk, its sign lit", dark(scene.convert("RGBA"), taxi.signs)))
    ):
        y = 48 + n * (scene.height + 34)
        kit.writer(20)(pen, (left, y), words)
        page.paste(made, (left, y + 28))
    kit.keep(page, path)


def rim(scene, car, at, direction, points):
    """The rim the game draws round a body that has cost her `points`, under the car and over its shadow: the body in
    one color, again and again in a ring, as `EntityHalo._on_draw()` has it."""
    share = min(points / 20.0, 1.0)
    colour = tuple(round(a + (b - a) * share) for a, b in zip(*map(bytes.fromhex, (PALE, ORANGE)), strict=True))
    strength = STRENGTH * min(math.sqrt(points / SOLID), 1.0)
    shape = whole(car, direction)
    shape = shape.resize((shape.width * ZOOM, shape.height * ZOOM), Image.Resampling.NEAREST)
    flat = Image.new("RGBA", shape.size, (*colour, 0))
    flat.putalpha(shape.getchannel("A").point([round(v * strength) for v in range(256)]))
    foot = at[1] + car.down(WAYS[direction]) + EMPTY[VIEWS[direction][0]]
    for n in range(COPIES):
        turn = math.tau * n / COPIES
        x = at[0] * ZOOM - flat.width / 2 + math.cos(turn) * OUT * ZOOM
        y = foot * ZOOM - flat.height + math.sin(turn) * OUT * ZOOM
        kit.lay(scene, flat, (round(x), round(y)))


def marks(path, look, taxi):
    """What the game puts on a car that costs her, on the taxi and on a gray car, by day and at dusk, when the light dims all
    of it: the carets, as `Sprites.draw_caret()` draws them, and the rim, as `EntityHalo` does."""
    cell, times, gap, over, head = (62, 66), 2, 8, 30, 74
    cars = (("the taxi", taxi), ("a gray car", koala.CrowdCar(look, show.GREY)))
    wide, high = cell[0] * ZOOM * times, cell[1] * ZOOM * times
    second = head + 2 * (over + high + gap) + 20
    page, pen = titled(
        (4 * (wide + gap) + gap, second + head - 20 + 2 * (over + high + gap)),
        "The danger marks over the taxi's yellow",
        "Amber: standing here costs you. Red: it ends your day. Twice the size on screen.",
    )
    kit.writer(28)(pen, (12, second), "The rim round a car that honks at her")
    note = "Pale while it has cost her little (5 points of the meter), orange when it has cost her more (20)."
    kit.writer(18, kit.SOFT)(pen, (12, second + 36), note)
    middle = cell[1] - 5 - taxi.down(WAYS["east"])
    at = (cell[0] / 2, middle)

    def shown(top, column, row, words, made):
        x, y = gap + column * (wide + gap), top + row * (over + high + gap)
        kit.writer(18)(pen, (x, y + 4), words)
        page.paste(show.enlarged(made, times), (x, y + over))

    for column, (words, car, colours) in enumerate((w, c, m) for w, c in cars for m in ((COSTLY,), (LETHAL, LETHAL))):
        scene = show.ground(cell, lambda _x, _y: "road")
        taxi.signs.clear()
        car.draw(scene, at, "east")
        for n, colour in enumerate(colours):
            w = MARK * ZOOM
            x, y = cell[0] / 2 * ZOOM, (middle - MARK_HEIGHT) * ZOOM - n * 0.85 * w
            shape = [(x - w, y - 0.8 * w), (x + w, y - 0.8 * w), (x, y + 0.5 * w)]
            ImageDraw.Draw(scene).polygon(shape, fill=colour)
            ImageDraw.Draw(scene).line([*shape, shape[0], shape[1]], fill=EDGE, width=4, joint="curve")
        shown(head, column, 0, f"{words}, by day", scene)
        shown(head, column, 1, f"{words}, at dusk" + (", its sign lit" if car is taxi else ""), dark(scene, taxi.signs))
    down = car.down(WAYS["east"])
    at = (at[0], middle - OUT)
    foot = at[1] + down + EMPTY[VIEWS["east"][0]]
    for column, (words, car, points) in enumerate((w, c, p) for w, c in cars for p in (5, 20)):
        scene = show.ground(cell, lambda _x, _y: "road")
        car.shadow(scene, (at[0], at[1] + down), "east")
        rim(scene, car, at, "east", points)
        for wheels in (False, True):
            made = car.picture("east", wheels)
            kit.stand(scene, made, (at[0], foot), (made.width / 2, made.height))
        shown(second + head - 8, column, 0, f"{words}, {points} points, by day", scene)
        shown(second + head - 8, column, 1, f"{words}, {points} points, at dusk", dark(scene))
    kit.keep(page, path)


def parts(path, taxi):
    """The pictures the game would hold, apart and put together."""
    cell, times, side, over = (56, 48), 4, 190, 84
    shown = ("side", "front_diagonal", "front", "back_diagonal", "back")
    folder = taxi.folder
    rows = (
        ("the body, white", [("taxi_#_body.png", None, 0)]),
        ("the trim", [("plain/taxi_#_trim.png", None, 0)]),
        ("the wheels", [("taxi_#_wheels_0.png", None, 0)]),
        ("the lit sign\nalone, for dusk", [("taxi_#_sign.png", None, 0)]),
        (
            "put together",
            [("taxi_#_body.png", YELLOW, 0), ("plain/taxi_#_trim.png", None, 0), ("taxi_#_wheels_0.png", None, 0)],
        ),
        (
            "driving, the\nbody risen\na pixel",
            [("taxi_#_body.png", YELLOW, 1), ("plain/taxi_#_trim.png", None, 1), ("taxi_#_wheels_0.png", None, 0)],
        ),
    )
    page, pen = titled(
        (side + len(shown) * cell[0] * times + 12, over + len(rows) * (cell[1] * times + 6)),
        "The taxi's pictures, four times enlarged",
    )
    for column, view in enumerate(shown):
        kit.writer(18)(pen, (side + (column + 0.5) * cell[0] * times, 54), view.replace("_", " "), "ma")
    for row, (words, layers) in enumerate(rows):
        strip = Image.new("RGBA", (len(shown) * cell[0], cell[1]), crowd.ROAD)
        for column, view in enumerate(shown):
            for name, paint, risen in layers:
                made = Image.open(folder / name.replace("#", view)).convert("RGBA")
                made = crowd.tinted(made, paint) if paint else made
                foot = cell[1] - 2 + EMPTY[view] - risen
                kit.lay(strip, made, (column * cell[0] + (cell[0] - made.width) // 2, foot - made.height))
        y = over - 6 + row * (cell[1] * times + 6)
        kit.writer(18)(pen, (14, y + cell[1] * times // 2), words, "lm")
        page.paste(show.enlarged(strip, times), (side, y))
    kit.keep(page, path)


def render(path, taxi):
    """The model's own render, finer than anything the game draws."""
    fine, cell = 10, (54, 44)
    page, pen = titled(
        (3 * cell[0] * fine + 24, 50 + 2 * (cell[1] * fine + 30)),
        "The model's render: ten times finer than the game, which never draws this",
    )
    for n, view in enumerate(("side", "front_diagonal", "back_diagonal", "front", "back")):
        made = crowd.tinted(Image.open(taxi.folder / "large" / f"taxi_{view}_body.png").convert("RGBA"), YELLOW)
        for name in (f"plain_{view}_trim", f"taxi_{view}_wheels"):
            made.alpha_composite(Image.open(taxi.folder / "large" / f"{name}.png").convert("RGBA"))
        made = (
            made.convert("RGBa").resize((made.width * fine // 16, made.height * fine // 16), kit.MEAN).convert("RGBA")
        )
        scene = Image.new("RGBA", (cell[0] * fine, cell[1] * fine), crowd.ROAD)
        foot = (cell[1] - 2 + EMPTY[view]) * fine
        kit.lay(scene, made, ((scene.width - made.width) // 2, foot - made.height))
        x, y = 12 + n % 3 * scene.width, 46 + n // 3 * (scene.height + 30)
        kit.writer(18)(pen, (x + scene.width // 2, y + 4), view.replace("_", " "), "ma")
        page.paste(scene.convert("RGB"), (x, y + 28))
    kit.keep(page, path)


# ------------------------------------------------------------------ the clip ---


def driving(path, rows, count=178, times=2):
    """Each car held in the middle while the road passes under it: east at the crowd's 130 pixels a second, and through
    a diagonal at the 60 of a turn. The wheels take a step, and the body its bob, once in 8 pixels of road."""
    columns = (("east", 12), ("south-west", 4), ("north-east", 4))  # and the tiles it covers along each axis
    cell, middle, side, gap, head = (60, 46), (30, 26), 120, 10, 34
    wide, high = (v * ZOOM * times for v in cell)
    page = Image.new("RGB", (side + len(columns) * (wide + gap), head + len(rows) * (high + gap)), kit.PAPER)
    pen, loops, speeds = ImageDraw.Draw(page), [], {}
    for column, (direction, tiles) in enumerate(columns):
        loops.append(koala.Loop(tiles * TILE * math.hypot(*(1.0 if v else 0.0 for v in WAYS[direction])), count))
        speeds[direction] = round(loops[-1].far * koala.SCREEN / count, 1)
        kit.writer(16)(pen, (side + column * (wide + gap), 8), f"{direction}, {speeds[direction]:.0f} pixels a second")
    for row, (words, _car) in enumerate(rows):
        kit.writer(17)(pen, (10, head + row * (high + gap) + high // 2), words, "lm")
    road, frames = koala.bare_road(tuple(v + 2 * TILE for v in cell)), []
    for n in range(count):
        made = page.copy()
        for column, (direction, tiles) in enumerate(columns):
            way = WAYS[direction]
            x, y = (round(math.copysign(tiles * TILE * n / count, v) * ZOOM) % (TILE * ZOOM) if v else 0 for v in way)
            for row, (_words, car) in enumerate(rows):
                scene = road.crop((x, y, x + cell[0] * ZOOM, y + cell[1] * ZOOM))
                car.draw(scene, (middle[0], middle[1] - (14.0 if way[1] else 0.0)), direction, *loops[column].at(n))
                made.paste(show.enlarged(scene, times), (side + column * (wide + gap), head + row * (high + gap)))
        frames.append(made)
    kit.save_clip(path, frames, koala.sixty(count))
    return {"pixels a second": speeds, "seconds": round(count / koala.SCREEN, 2)}


# --------------------------------------------------------------- the numbers ---


def ink(picture):
    """The size of a drawing, from its first to its last pixel that is at least half solid."""
    box = picture.getchannel("A").point([255 * (v > 127) for v in range(256)]).getbbox()
    return [box[2] - box[0], box[3] - box[1]]


def off(one, other):
    """How many pixels of two pictures differ by more than 24 of 255, of how many drawn on, and by how much at most."""
    bands = ImageChops.difference(one.convert("RGBa"), other.convert("RGBa")).split()
    apart = functools.reduce(ImageChops.lighter, bands).tobytes()
    return (
        f"{sum(v > 24 for v in apart)} of {sum(a > 0 for a in one.getchannel('A').tobytes())}, by {max(apart)} at most"
    )


def mirrored(taxi):
    """The three western views rendered for real against the eastern ones mirrored, put together at the game's size."""
    made = {}
    for direction in ("west", "south-west", "north-west"):
        view = VIEWS[direction][0]
        layers = [
            Image.open(taxi.folder / "west" / f"taxi_{view}_{p}.png").convert("RGBA")
            for p in ("body", "trim", "wheels")
        ]
        true = crowd.tinted(layers[0], YELLOW)
        for layer in layers[1:]:
            true.alpha_composite(layer)
        made[direction] = off(true, whole(taxi, direction))
    return made


def with_the_crowds(taxi, other):
    """What the taxi would look like on the crowd's own wheels and over the crowd's own shadow, against its own."""
    wheels, shadows = {}, {}
    for direction in WAYS:
        borrowed = taxi.picture(direction).copy()
        theirs = other.picture(direction, True)
        kit.lay(borrowed, theirs, (0, borrowed.height - theirs.height))
        wheels[direction] = off(whole(taxi, direction), borrowed)
        size, made = (70, 50), []
        for car in (taxi, other):
            scene = Image.new("RGBA", size, crowd.ROAD)
            car.shadow(scene, (30.0, 20.0), direction)
            made.append(scene)
        apart = functools.reduce(ImageChops.lighter, ImageChops.difference(*(m.convert("RGB") for m in made)).split())
        shadows[direction] = f"{sum(v > 8 for v in apart.tobytes()) // ZOOM**2} pixels"
    return {"on the crowd's wheels": wheels, "over the crowd's shadow": shadows}


def brightness(code):
    """The relative luminance of a color, for a contrast."""
    channels = [int(code[i : i + 2], 16) / 255 for i in (0, 2, 4)]
    r, g, b = (c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in channels)
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def in_light(code, light):
    return "".join(f"{round(int(code[i : i + 2], 16) * share):02x}" for i, share in zip((0, 2, 4), light, strict=True))


def contrast(one, other):
    high, low = sorted((brightness(one), brightness(other)), reverse=True)
    return round((high + 0.05) / (low + 0.05), 2)


def measured(today, taxi, look):
    folder = taxi.folder
    groups = {
        "bodies": sorted(folder.glob("taxi_*_body.png")),
        "trims": sorted(folder.glob("plain/*.png")),
        "wheels, in three steps": sorted(folder.glob("taxi_*_wheels_*.png")),
        "long shadows": sorted(folder.glob("shadow/taxi_*.png")),
        "the sign alone, if it is lit at dusk": sorted(folder.glob("taxi_*_sign.png")),
    }
    sizes = {}
    for name, paths in groups.items():
        memory = sum(math.prod(Image.open(path).size) * 4 for path in paths)
        sizes[name] = {
            "pictures": len(paths),
            "KiB in memory": round(memory / 1024),
            "KiB as files": round(sum(p.stat().st_size for p in paths) / 1024, 1),
        }
    others = koala.CrowdCar(look, show.BROWN)
    road, lit = "4a474c", "fff4cf"
    return {
        "size of the drawing": {w: {"today": ink(whole(today, w)), "the taxi": ink(whole(taxi, w))} for w in WAYS},
        "pixels a mirrored picture gets wrong": mirrored(taxi),
        "what would change": with_the_crowds(taxi, others),
        "road showing inside the car": show.open_road(taxi),
        "pictures": sizes,
        "contrast of the sign to the paint under it": {
            "by day": contrast(lit, YELLOW),
            "at dusk, a picture like the rest": contrast(in_light(lit, DUSK), in_light(YELLOW, DUSK)),
            "at dusk, lit": contrast(lit, in_light(YELLOW, DUSK)),
        },
        "contrast of the paint to the road": {
            "by day": contrast(YELLOW, road),
            "at dusk": contrast(in_light(YELLOW, DUSK), in_light(road, DUSK)),
        },
        "contrast of the amber mark to the paint": contrast(COSTLY[1:], YELLOW),
        "contrast of the orange rim, at its purest, to the paint": contrast(ORANGE, YELLOW),
        "brightness at dusk, of 1": {
            "the amber mark": round(brightness(in_light(COSTLY[1:], DUSK)), 2),
            "the sign, a picture like the rest": round(brightness(in_light(lit, DUSK)), 2),
            "the sign, lit": round(brightness(lit), 2),
        },
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--renders", type=Path, required=True, help="what taxi.py wrote")
    parser.add_argument("--crowd", type=Path, required=True, help="what wheels.py --car car (busy-koala) wrote")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--stills", action="store_true", help="leave out the clip")
    options = parser.parse_args()
    out = options.out
    out.mkdir(parents=True, exist_ok=True)
    today, look = koala.CrowdCar(koala.Look(None), show.BROWN), koala.Look(None, options.crowd, "muted")
    taxi = Taxi(options.renders)
    under = "Ten times the game's size, in its own pixels, and under each at the size on screen."
    for name, group in (("straight", show.STRAIGHT), ("aslant", show.ASLANT)):
        pairs = [
            [(f"Today: the crowd's car, {w}", today, w, "day"), (f"New: the taxi, {w}", taxi, w, "day")] for w in group
        ]
        cells(
            out / f"today-and-new-{name}.png",
            "The crowd's car, and the taxi made from it: today | new",
            [under],
            [pairs[0] + pairs[1], pairs[2] + pairs[3]],
        )
    line(out / "line.png", look, taxi)
    street(out / "street.png", look, taxi)
    cells(
        out / "sign-at-dusk.png",
        "The sign at dusk: a picture like the rest, or lit",
        [under.replace("Ten", "Eight")],
        [
            [(f"{words}, {w}", taxi, w, light) for w in ("east", "south", "south-east")]
            for words, light in (("Like the rest", "dusk"), ("Lit", "glowing"))
        ],
        times=4,
    )
    kinds = (
        ("No band", "plain"),
        ("Checks, two rows", "checks"),
        ("Checks, one row", "dashes"),
        ("The sign unlit", "unlit"),
    )
    cells(
        out / "tries.png",
        "Tried: a band of checks, and a sign that is not lit",
        [under.replace("Ten", "Eight")],
        [
            [(f"{words}, {w}", Taxi(options.renders, kind), w, "day") for words, kind in kinds]
            for w in ("east", "south-east")
        ],
        times=4,
    )
    marks(out / "marks.png", look, taxi)
    parts(out / "parts.png", taxi)
    render(out / "render.png", taxi)
    numbers = measured(today, taxi, look)
    if not options.stills:
        numbers["driving.webp"] = driving(
            out / "driving.webp", [("Today: the\ncrowd's car", today), ("New: the\ntaxi", taxi)]
        )
    (out / "numbers.json").write_text(json.dumps(numbers, indent=1) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
