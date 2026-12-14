"""Shows the crowd's car and the police car with muted spokes that turn and with the gap over their wheels closed.

    uv run python compose.py --renders DIR --police DIR --out DIR

Run from the repository root. `--renders` holds what `wheels.py` wrote and `--police` what the police car's own
`police_car.py` wrote, for its picture as it was and for its shadow; today's crowd car is the installed one. A scene is
put together at two pixels for each pixel of a picture, the size on screen, and enlarged from there in hard pixels, so
nothing here is finer than the game draws.

The cars are stood, shaded and bobbed as the police car's `compose.py` (brisk-toad) does it, which this script runs
from its own folder. The clips are made for a screen of 60 pictures a second. As in the game, a car moves at every one
of them, and its own picture changes only on the tick, 30 times a second, and there only when it is drawn again: once in
`STRIDE` pixels of road, which is when the wheels take a step and the body its bob. Each clip is read back and compared
with what was drawn. `numbers.json` has what was measured on the way.
"""

import argparse
import functools
import importlib.util
import json
import math
from itertools import pairwise
from pathlib import Path

from PIL import Image, ImageDraw

EVIDENCE = Path(__file__).resolve().parent.parent
POLICE_FOLDER = "brisk-toad-blender-police-car-2026-12-14"


def police_script():
    spec = importlib.util.spec_from_file_location("police_compose", EVIDENCE / POLICE_FOLDER / "compose.py")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


show = police_script()
kit, crowd = show.kit, show.crowd
TILE, ZOOM = show.TILE, show.ZOOM
WAYS, VIEWS, EMPTY = show.WAYS, show.VIEWS, show.EMPTY
BROWN, BLUE, GREY, GREEN = "8a6f60", "6b7a8c", "8d9299", "5f6b5c"

# Speeds in px a second: `Tuning.CAR_TURN_SPEED`, the police car's on its route, and `Tuning.CAR_SPEED`.
IN_A_TURN, PATROL, SLOWEST, FASTEST = 60.0, 74.0, 130.0, 185.0
TURN = 48.0  # `CarTurn`'s radius for the turn into the far arm
SCREEN = 60  # pictures a second
TICK = 30  # `common/physics_ticks_per_second`: how often the game asks whether a car is to be drawn again
# The road between two drawings of a car: as many for one rise and fall of the body as today, evenly apart.
STRIDE = show.BOB / 8


class Look:
    """The pictures of a car with one kind of wheel: what `wheels.py` rendered for a design, or today's without one."""

    def __init__(self, police, renders=None, design=""):
        self.police, self.folder = police, renders / design if renders else None
        self.steps = json.loads((renders / "report.json").read_text())["steps"][design] if renders else 1

    @functools.cache
    def crowd(self, view, part, step=0):
        if self.folder is None:
            return crowd.part(show.ART / "crowd", view, part)
        name = f"wheels_{step}" if part == "wheels" else part
        return Image.open(self.folder / f"car_{view}_{name}.png").convert("RGBA")

    @functools.cache
    def police_car(self, direction, wheels, step=0):
        name = f"police_car_{direction}"
        if self.folder is None:
            return Image.open(self.police / f"{name}{'_wheels' if wheels else ''}.png").convert("RGBA")
        return Image.open(self.folder / f"{name}_{f'wheels_{step}' if wheels else 'body'}.png").convert("RGBA")


class CrowdCar:
    """One of the crowd's cars in a paint, as `CarLook` draws it: the west is the east mirrored."""

    spine, across = 26.0, 14.0

    def __init__(self, look, paint=BROWN):
        self.look, self.paint = look, paint

    @functools.cache
    def picture(self, direction, wheels, step=0):
        view, mirrored = VIEWS[direction]
        if wheels:
            made = self.look.crowd(view, "wheels", 0 if view in ("front", "back") else step)
        else:
            made = crowd.tinted(self.look.crowd(view, "body"), self.paint)
            made.alpha_composite(self.look.crowd(view, "trim"))
        return made.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if mirrored else made

    def down(self, way):
        """How far below the car's middle its picture meets the ground, heading `way`."""
        return self.spine * abs(way[1]) + self.across * abs(way[0])

    def shadow(self, scene, ground_line, direction):
        made = Image.open(show.SHADOWS / f"car_{direction}.png").convert("RGBA")
        show.shade(scene, made, (ground_line[0] - 27.0, ground_line[1] - 27.0))

    def draw(self, scene, at, direction, step=0, gone=0.0, way=None):
        """The car with its middle at `at`, its wheels at a step and its body where the bob has it after `gone` pixels.
        `way` is its heading while that lies between two directions."""
        ground_line = (at[0], at[1] + self.down(way or WAYS[direction]))
        self.shadow(scene, ground_line, direction)
        foot = ground_line[1] + EMPTY[VIEWS[direction][0]]
        for wheels in (False, True):
            made = self.picture(direction, wheels, step % self.look.steps)
            risen = 0.0 if wheels else show.lift(gone)
            kit.stand(scene, made, (at[0], foot - risen), (made.width / 2, made.height))


class PoliceCar(CrowdCar):
    """The modelled police car, in a picture of its own for each direction."""

    spine, across = show.SPINE, 0.0

    @functools.cache
    def picture(self, direction, wheels, step=0):
        return self.look.police_car(direction, wheels, 0 if direction in ("south", "north") else step)

    def down(self, way):
        return super().down(way) + show.ROUND

    @functools.cached_property
    def lies(self):
        return show.Modelled(self.look.police)

    def shadow(self, scene, ground_line, direction):
        self.lies.shadow(scene, ground_line, direction)


COLUMNS = [
    ("the crowd's car, east", CrowdCar, "east"),
    ("the crowd's car, south-west", lambda look: CrowdCar(look, BLUE), "south-west"),
    ("the police car, east", PoliceCar, "east"),
    ("the police car, south-west", PoliceCar, "south-west"),
]


# ---------------------------------------------------------------- the stills ---


def standing(car, direction, cell=(60, 46), step=0, gone=0.0):
    """One car on the road at the size on screen, its ground line near the bottom of the cell."""
    scene = show.ground(cell, lambda _x, _y: "road")
    car.draw(scene, (cell[0] / 2, cell[1] - 4 - car.down(WAYS[direction])), direction, step, gone)
    return scene


def enlarged(scene, times):
    return scene.resize((scene.width * times, scene.height * times), kit.HARD).convert("RGB")


def table(path, title, note, rows, columns):
    """Rows of looks and columns of cars: each car enlarged, and below it at the size on screen."""
    cell, side, gap, head, times = (60, 46), 170, 8, 92, 2
    wide, high = (v * ZOOM * times for v in cell)
    tall = high + cell[1] * ZOOM + 4
    page = Image.new("RGB", (side + len(columns) * (wide + gap), head + len(rows) * (tall + gap)), kit.PAPER)
    pen = ImageDraw.Draw(page)
    kit.writer(26)(pen, (14, 8), title)
    kit.writer(16, kit.SOFT)(pen, (14, 42), note)
    for column, (words, _make, _direction) in enumerate(columns):
        kit.writer(18)(pen, (side + column * (wide + gap), head - 24), words)
    for row, (words, look) in enumerate(rows):
        y = head + row * (tall + gap)
        kit.writer(19)(pen, (14, y + high // 2), words, "lm")
        for column, (_words, make, direction) in enumerate(columns):
            scene, x = standing(make(look), direction, cell), side + column * (wide + gap)
            page.paste(enlarged(scene, times), (x, y))
            page.paste(scene.convert("RGB"), (x + (wide - scene.width) // 2, y + high + 4))
    kit.keep(page, path)


def near(path, title, note, rows, columns, times=10):
    """The lower part of a car far enlarged, at a step of its wheels and risen or not. A row is (words, look, step, gone)."""
    piece, side, gap, head = (54, 19), 190, 8, 92
    wide, high = (v * times for v in piece)
    page = Image.new("RGB", (side + len(columns) * (wide + gap), head + len(rows) * (high + gap)), kit.PAPER)
    pen = ImageDraw.Draw(page)
    kit.writer(26)(pen, (14, 8), title)
    kit.writer(16, kit.SOFT)(pen, (14, 42), note)
    for column, (words, _make, _direction) in enumerate(columns):
        kit.writer(18)(pen, (side + column * (wide + gap), head - 24), words)
    for row, (words, look, step, gone) in enumerate(rows):
        y = head + row * (high + gap)
        kit.writer(19)(pen, (14, y + high // 2), words, "lm")
        for column, (_words, make, direction) in enumerate(columns):
            scene = standing(make(look), direction, (60, 46), step, gone)
            left, top = (60 - piece[0]) // 2 * ZOOM, (46 - piece[1]) * ZOOM
            cut = scene.crop((left, top, left + piece[0] * ZOOM, top + piece[1] * ZOOM))
            page.paste(enlarged(cut, times // ZOOM), (side + column * (wide + gap), y))
    kit.keep(page, path)


def street(path, rows):
    """The junction of the police car's own sheet, with every car in one look; at the size on screen."""
    made, kept = [], show.crowd_car
    for n, (words, look) in enumerate(rows):
        show.crowd_car = lambda s, at, way, paint, look=look: CrowdCar(look, paint).draw(s, at, way)
        one, car = path.with_name(f"{path.stem}-{n}.png"), PoliceCar(look)
        car.name = words
        show.street(one, [car])
        made.append(Image.open(one).convert("RGB"))
        one.unlink()
    show.crowd_car = kept
    page = Image.new("RGB", (made[0].width, sum(one.height for one in made)), kit.PAPER)
    for n, one in enumerate(made):
        page.paste(one, (0, n * one.height))
    kit.keep(page, path)


def tried(path, folder):
    """The van and the fire truck, each with the wheels it has and with these."""
    cell, times, gap, head, side = (70, 64), 4, 8, 92, 170
    wide, high = (v * times for v in cell)
    names = [(name, way) for name in ("delivery_van", "fire_truck") for way in ("east", "south-west")]
    page = Image.new("RGB", (side + len(names) * (wide + gap), head + 2 * (high + gap)), kit.PAPER)
    pen = ImageDraw.Draw(page)
    kit.writer(26)(pen, (14, 8), "The delivery van and the fire truck, with the wheels they have and with these")
    kit.writer(16, kit.SOFT)(
        pen, (14, 42), "The game's own pixels, 4 times enlarged. Both are still waiting for a yes."
    )
    for column, (name, way) in enumerate(names):
        kit.writer(18)(pen, (side + column * (wide + gap), head - 24), f"the {name.replace('_', ' ')}, {way}")
        for row, word in enumerate(("today", "muted")):
            scene = Image.new("RGBA", cell, crowd.ROAD)
            made = Image.open(folder / "tried" / f"{name}_{way}_{word}.png").convert("RGBA")
            kit.lay(scene, made, ((cell[0] - made.width) // 2, cell[1] - 1 - made.height))
            page.paste(enlarged(scene, times), (side + column * (wide + gap), head + row * (high + gap)))
    for row, words in enumerate(("As modelled", "With these\nwheels, the\ngap closed")):
        kit.writer(19)(pen, (14, head + row * (high + gap) + high // 2), words, "lm")
    kit.keep(page, path)


# ------------------------------------------------------------------ the clips ---


def sixty(count):
    """How long each picture stands, in whole milliseconds that add up to 60 pictures a second."""
    return [b - a for a, b in pairwise(round(n * 1000.0 / SCREEN) for n in range(count + 1))]


class Loop:
    """A clip of `count` pictures in which a car goes `far` pixels and ends as it began.

    For that its drawings are a multiple of three, the wheels' pictures, and its bobs are whole, which puts both up to a
    few in a hundred off the one in `STRIDE` and in `show.BOB` pixels that they are in the numbers.
    """

    def __init__(self, far, count):
        self.far, self.count = far, count
        self.drawings = 3 * max(1, round(far / STRIDE / 3))
        self.bobs = max(1, round(far / show.BOB))

    def at(self, n, ahead=0.0):
        """The step of its wheels and the ground of its bob at the `n`th picture, from a start `ahead` of the clip's."""
        last_tick = n - n % (SCREEN // TICK)
        drawn = math.floor((last_tick / self.count + ahead) * self.drawings + 1e-9)
        return drawn, drawn / self.drawings * self.bobs * show.BOB


@functools.cache
def bare(name):
    """One of the game's road tiles with its marks and light specks and without its faint grain, which would be most
    of what a clip weighs."""
    tile = Image.open(show.ART / f"tiles/{name}.png").convert("RGB")
    plain = Image.open(show.ART / "tiles/road.png").convert("RGB").resize((1, 1), kit.MEAN).getpixel((0, 0))
    flat = Image.new("RGB", tile.size, plain)
    flat.paste(tile, mask=tile.convert("L").point([255 * (v > 80) for v in range(256)]))
    return flat.convert("RGBA")


def bare_road(size, names=lambda _x, _y: "road"):
    """Tiles by their place at the size on screen."""
    made = Image.new("RGBA", size)
    for x in range(0, size[0], TILE):
        for y in range(0, size[1], TILE):
            name = names(x // TILE, y // TILE)
            kit.lay(made, show.tile(name, True) if "sidewalk" in name else bare(name), (x, y))
    return made.resize((size[0] * ZOOM, size[1] * ZOOM), kit.HARD)


def driving(path, rows, count=182, times=2):
    """Each car held in the middle while the road passes under it, at four speeds."""
    columns = [  # words, car, direction, tiles in the clip along each axis it moves on
        ("the crowd's car in a turn", lambda look: CrowdCar(look, BLUE), "south-west", 4),
        ("the police car", PoliceCar, "east", 7),
        ("the slowest of the crowd", CrowdCar, "east", 12),
        ("the fastest of the crowd", lambda look: CrowdCar(look, GREEN), "east", 18),
    ]
    cell, middle, side, gap, head = (56, 46), (28, 26), 130, 8, 50
    wide, high = (v * ZOOM * times for v in cell)
    page = Image.new("RGB", (side + len(columns) * (wide + gap), head + len(rows) * (high + gap)), kit.PAPER)
    pen = ImageDraw.Draw(page)
    loops, speeds = [], {}
    for column, (words, _make, direction, tiles) in enumerate(columns):
        loops.append(Loop(tiles * TILE * math.hypot(*(1.0 if v else 0.0 for v in WAYS[direction])), count))
        speeds[words] = round(loops[-1].far * SCREEN / count, 1)
        kit.writer(16)(pen, (side + column * (wide + gap), 6), f"{words}\n{speeds[words]:.0f} pixels a second")
    for row, (words, _look) in enumerate(rows):
        kit.writer(17)(pen, (10, head + row * (high + gap) + high // 2), words, "lm")
    road = bare_road(tuple(v + 2 * TILE for v in cell))
    cars = [[make(look) for _w, make, _d, _t in columns] for _words, look in rows]
    frames = []
    for n in range(count):
        made = page.copy()
        for column, (_words, _make, direction, tiles) in enumerate(columns):
            way = WAYS[direction]
            x, y = (round(math.copysign(tiles * TILE * n / count, v) * ZOOM) % (TILE * ZOOM) if v else 0 for v in way)
            for row in range(len(rows)):
                scene = road.crop((x, y, x + cell[0] * ZOOM, y + cell[1] * ZOOM))
                at = (middle[0], middle[1] - (14.0 if way[1] else 0.0))
                cars[row][column].draw(scene, at, direction, *loops[column].at(n))
                made.paste(enlarged(scene, times), (side + column * (wide + gap), head + row * (high + gap)))
        frames.append(made)
    kit.save_clip(path, frames, sixty(count))
    return speeds


def traffic(path, look, count=182):
    """A piece of a street at the size on screen, seen from one place, with everything at the game's speeds."""
    # Narrow enough for the police car, whose round is the shortest, to be off it at both ends when the clip starts over.
    size = (5 * TILE, 4 * TILE)
    rows = {0: "sidewalk_kerb_s", 1: "road_line_s", 2: "road_line_n"}
    road = bare_road(size, lambda _x, y: rows.get(y, "road"))
    # A lane's middle, its direction and speed, and who drives in it, evenly apart.
    lanes = [
        (1.5 * TILE, "west", FASTEST, [CrowdCar(look, GREEN), CrowdCar(look, GREY)]),
        (2.5 * TILE, "east", PATROL, [PoliceCar(look)]),
        (3.5 * TILE, "east", SLOWEST, [CrowdCar(look, BLUE), CrowdCar(look, BROWN)]),
    ]
    frames = []
    for n in range(count):
        scene = road.copy()
        for y, direction, speed, who in lanes:
            loop = Loop(speed * count / SCREEN, count)
            for place, car in enumerate(who):
                ahead = place / len(who)
                x = (loop.far * (ahead + n / count)) % loop.far - 32.0
                x = x if direction == "east" else size[0] - x
                car.draw(scene, (x, y + 12.0 - car.down(WAYS[direction])), direction, *loop.at(n, ahead))
        frames.append(scene.convert("RGB"))
    kit.save_clip(path, frames, sixty(count))
    return {"pixels a second, lane by lane": [speed for _y, _d, speed, _w in lanes]}


def corner(path, look, count=240):
    """A crowd car and the police car coming up a street and turning left, at the speed of a car in a turn."""
    size, curb, edge = (5 * TILE, 5 * TILE), 2 * TILE, 24

    def names(x, y):
        in_row, in_column = y in (2, 3), x in (2, 3)
        if in_row and in_column:
            return "road"
        if in_row:
            return "crossing_h" if x in (1, 4) else {2: "road_line_s", 3: "road_line_n"}[y]
        if in_column:
            return "crossing_v" if y in (1, 4) else {2: "road_line_e", 3: "road_line_w"}[x]
        return "sidewalk"

    road = bare_road(size, names)
    # The clip shows the scene from `edge` on, and a car sets out and ends beyond that.
    start, end = edge - 40.0, edge - 44.0
    ahead, round_it, after = curb - start, TURN * math.pi / 2, curb - end
    loop = Loop(ahead + round_it + after, count)

    def place(gone):
        """Where the car is after so much road, and its heading."""
        if gone < ahead:
            return (start + gone, curb + TURN), (1.0, 0.0)
        turned = (gone - ahead) / TURN
        if turned < math.pi / 2:
            s, c = math.sin(turned), math.cos(turned)
            return (curb + TURN * s, curb + TURN * c), (c, -s)
        return (curb + TURN, curb - (gone - ahead - round_it)), (0.0, -1.0)

    frames, cars = [], [CrowdCar(look, BLUE), PoliceCar(look)]
    for n in range(count):
        scene = road.copy()
        for which, car in enumerate(cars):
            begun = which / len(cars)
            gone, drawn = (loop.far * ((begun + at / count) % 1.0) for at in (n, n - n % (SCREEN // TICK)))
            # In a turn the game draws a car again on every tick, for its heading: the picture, its foot and its shadow.
            _at, way = place(drawn)
            direction = max(WAYS, key=lambda name, way=way: sum(a * b for a, b in zip(unit(WAYS[name]), way)))
            car.draw(scene, place(gone)[0], direction, *loop.at(n, begun), way)
        frames.append(enlarged(scene.crop((edge * ZOOM, edge * ZOOM, *scene.size)), 2))
    kit.save_clip(path, frames, sixty(count))
    return {"pixels a second": round(loop.far * SCREEN / count, 1), "the turn's radius": TURN}


def unit(way):
    return tuple(v / math.hypot(*way) for v in way)


# ---------------------------------------------------------------- the numbers ---


def rates(radius):
    """How often a car is drawn again at each speed: today, when its bob has moved a quarter of a pixel on the crowd's
    cars (`CarLook.BOB_STEPS_PER_PX`) and an eighth on the police car (`EventLook.BOB_STEPS_PER_PX`), and once in
    `STRIDE` pixels. Counted tick by tick over a minute."""
    made = {}
    for speed in (IN_A_TURN, PATROL, SLOWEST, FASTEST):
        road = [speed * n / TICK for n in range(TICK * 60 + 1)]
        fine = 8.0 if speed == PATROL else 4.0
        bob = [round(show.lift(gone) * fine) for gone in road]
        stride = [math.floor(gone / STRIDE + 1e-9) for gone in road]
        waits = [n for n, (a, b) in enumerate(pairwise(bob)) if a != b]
        longest = max(b - a for a, b in pairwise(waits))
        every = sum(a != b for a, b in pairwise(stride)) / 60.0
        made[f"{speed:.0f} pixels a second"] = {
            "drawn again today, times a second": round(sum(a != b for a, b in pairwise(bob)) / 60.0, 1),
            "the longest wait between two, ms": round(longest * 1000.0 / TICK),
            "drawn again and the wheels a step on, times a second": round(every, 1),
            "the longest wait between two steps, ms": round(
                max(b - a for a, b in pairwise(n for n, (a, b) in enumerate(pairwise(stride)) if a != b))
                * 1000.0
                / TICK
            ),
            "turns of the wheel a second, drawn": round(every * 24.0 / 360.0, 2),
            "and of a real one": round(speed / (math.tau * radius), 2),
            "most steps on one tick": max(b - a for a, b in pairwise(stride)),
        }
    return made


def see_through(look):
    """How much of the road shows at most, in percent, where a solid pixel over a tire is when the body has risen by
    one pixel of the screen or by two: in all directions of both cars."""
    most = 0
    for car in (CrowdCar(look), PoliceCar(look)):
        for direction in WAYS:
            body, tires = (
                part.resize((part.width * ZOOM, part.height * ZOOM), kit.HARD).getchannel("A")
                for part in (car.picture(direction, False), car.picture(direction, True))
            )
            for x in range(body.width):
                tire, over = ([one.getpixel((x, y)) for y in range(body.height)] for one in (tires, body))
                lowest = max((y for y, alpha in enumerate(tire) if alpha == 255), default=0)
                for y in range(lowest):
                    clear = [(1 - tire[y] / 255) * (1 - over[min(y + up, body.height - 1)] / 255) for up in range(3)]
                    most = max(most, *(share - clear[0] for share in clear[1:]))
    return round(100 * most, 1)


def trimmed(picture):
    """What a picture holds in graphics memory once its empty edge is cut off, in bytes."""
    left, top, right, bottom = picture.getbbox()
    return (right - left) * (bottom - top) * 4


def cost(today, now):
    """The wheels' pictures and their memory, today's and turning."""
    made = {}
    for words, ends, rest, read in (
        ("the crowd's cars", ("front", "back"), ("side", "front_diagonal", "back_diagonal"), Look.crowd),
        ("the police car", ("south", "north"), [d for d in WAYS if d not in ("south", "north")], Look.police_car),
        (
            "the police car, its west mirrored",
            ("south", "north"),
            ("east", "south-east", "north-east"),
            Look.police_car,
        ),
    ):
        made[words] = {}
        for name, look in (("today", today), ("turning", now)):
            pictures = [read(look, view, "wheels") for view in ends]
            pictures += [read(look, view, "wheels", step) for view in rest for step in range(look.steps)]
            size = round(sum(trimmed(picture) for picture in pictures) / 1024, 1)
            made[words][name] = {"pictures": len(pictures), "KiB, trimmed": size}
    return made


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--renders", type=Path, required=True, help="what wheels.py wrote")
    parser.add_argument("--police", type=Path, required=True, help="what police_car.py of the police car wrote")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--stills", action="store_true", help="leave out the clips")
    options = parser.parse_args()
    out, renders, police = options.out, options.renders, options.police
    out.mkdir(parents=True, exist_ok=True)
    today, bright, now, fainter = Look(police), *(Look(police, renders, d) for d in ("bright", "muted", "fainter"))
    tones = [("As bright as\nyou saw them", bright), ("Muted\n(the pick)", now), ("More muted", fainter)]
    table(
        out / "spokes.png",
        "The spokes as bright as you saw them, and quieter in two strengths",
        "The game's own pixels: four times enlarged, and below that at the size on screen. The gap over the wheels is closed in the two quieter rows.",
        tones,
        COLUMNS,
    )
    near(
        out / "spokes-near.png",
        "The same wheels far enlarged",
        "Each square is one pixel of the game's picture.",
        [(words, look, 0, 0.0) for words, look in tones],
        COLUMNS[::2],
    )
    near(
        out / "gap.png",
        "The gap over the wheels, before and now",
        "Each square is one pixel of the game's picture. The body rides up to a pixel over its wheels while it drives; then too it is black that shows and not the road.",
        [
            ("Before", bright, 0, 0.0),
            ("Now", now, 0, 0.0),
            ("Before, the\nbody risen\na pixel", bright, 0, show.BOB / 2),
            ("Now, the\nbody risen\na pixel", now, 0, show.BOB / 2),
        ],
        COLUMNS,
        times=8,
    )
    near(
        out / "steps.png",
        "The three pictures a turning wheel goes through, and then again",
        "Each square is one pixel of the game's picture. From one to the next the wheel rolls on by a third of the way from spoke to spoke.",
        [(f"{n + 1}", now, n, 0.0) for n in range(now.steps)],
        COLUMNS,
        times=8,
    )
    for name, owner, (_words, make, _direction) in (("crowd", "crowd's", COLUMNS[0]), ("police", "police", COLUMNS[2])):
        table(
            out / f"eight-directions-{name}.png",
            f"The {owner} car in the eight directions",
            "The game's own pixels: four times enlarged, and below that at the size on screen.",
            [("Before: the\nbright spokes\nand the gap", bright), ("Now", now)],
            [(direction, make, direction) for direction in WAYS],
        )
    street(out / "street.png", [("The new wheels", now), ("Today's", today)])
    tried(out / "van-and-fire-truck.png", renders)
    report = json.loads((renders / "report.json").read_text())
    numbers = {
        "rates": rates(4.8),
        "cost": cost(today, now),
        "the road through a solid pixel over a tire once the body rises, in percent at most": {
            "before": see_through(bright),
            "now": see_through(now),
        },
        "the cars": {name: report[name] for name in ("car", "police_car", "delivery_van", "fire_truck")},
    }
    if not options.stills:
        numbers["driving.webp"] = driving(out / "driving.webp", [("Today", today), ("New", now)])
        numbers["street-new.webp"] = traffic(out / "street-new.webp", now)
        numbers["street-today.webp"] = traffic(out / "street-today.webp", today)
        numbers["corner.webp"] = corner(out / "corner.webp", now)
    (out / "numbers.json").write_text(json.dumps(numbers, indent=1) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
