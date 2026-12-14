"""Shows the wheels with spokes beside today's plain hubs, on the crowd's car and on the police car.

    uv run python compose.py --renders DIR --police DIR --out DIR

Run from the repository root. `--renders` holds what `wheels.py` wrote and `--police` what the police car's own
`police_car.py` wrote, for its body and its shadow; the crowd car's body, trim and shadow are the installed ones. A
scene is put together at two pixels for each pixel of a picture, the size on screen, and enlarged from there in hard
pixels, so nothing here is finer than the game draws.

The cars are stood, shaded and bobbed as the police car's `compose.py` (brisk-toad) does it, which this script runs
from its own folder. The clips are made for a screen of 60 pictures a second. As in the game, a car moves at every one of
them, and its picture, the wheels' step and the bob of the body, changes only on the tick, 30 times a second. Each clip is
read back and compared with what was drawn. `numbers.json` has what was measured on the way.
"""

import argparse
import functools
import importlib.util
import json
import math
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw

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

PICK = "five"
WORDS = {
    "plain": "Today: a plain\ndark hub",
    "five": "Five spokes\n(the pick)",
    "double": "Five double\nspokes",
    "ten": "Ten spokes",
    "steel": "A steel wheel\nwith a hubcap,\nno spokes",
}
# Speeds in px a second: `Tuning.CAR_SPEED`, `CAR_TURN_SPEED`, and the police car's on its route.
SLOWEST, FASTEST, IN_A_TURN, PATROL = 130.0, 185.0, 60.0, 74.0
SCREEN = 60  # pictures a second
TICK = 30  # `common/physics_ticks_per_second`: how often a car's own picture is drawn again, on every screen


class Wheels:
    """One design of wheel as `wheels.py` rendered it, held still or turned by the ground covered."""

    def __init__(self, folder, design, turning=False):
        self.folder, self.design, self.turning = folder, design, turning
        self.report = json.loads((folder / "report.json").read_text())
        self.steps = self.report["steps"][design]
        # The ground a wheel rolls over until its spokes look the same again.
        self.repeat = math.tau * self.report["car"]["tire"] / max(self.report["spokes"][design], 1)

    def step(self, rolled):
        return math.floor(rolled / self.repeat * self.steps + 0.5) % self.steps if self.turning else 0

    @functools.cache
    def picture(self, name, step=0):
        return Image.open(self.folder / self.design / f"{name}_wheels_{step}.png").convert("RGBA")


class CrowdCar:
    """One of the crowd's cars in a paint, as `CarLook` draws it: the west is the east mirrored."""

    def __init__(self, wheels, paint):
        self.wheels, self.paint = wheels, paint

    @functools.cache
    def picture(self, direction, wheels, step=0):
        view, mirrored = VIEWS[direction]
        if wheels:
            made = self.wheels.picture(f"car_{view}", 0 if view in ("front", "back") else step)
        else:
            made = crowd.tinted(crowd.part(show.ART / "crowd", view, "body"), self.paint)
            made.alpha_composite(crowd.part(show.ART / "crowd", view, "trim"))
        return made.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if mirrored else made

    def draw(self, scene, at, direction, gone=0.0, rolled=0.0):
        along_x, along_y = WAYS[direction]
        down = 26.0 * abs(along_y) + 14.0 * abs(along_x)
        shadow = Image.open(show.SHADOWS / f"car_{direction}.png").convert("RGBA")
        show.shade(scene, shadow, (at[0] - 27.0, at[1] + down - 27.0))
        foot = at[1] + down + EMPTY[VIEWS[direction][0]]
        for wheels in (False, True):
            made = self.picture(direction, wheels, self.wheels.step(rolled))
            kit.stand(scene, made, (at[0], foot - (0.0 if wheels else show.lift(gone))), (made.width / 2, made.height))


class PoliceCar(show.Modelled):
    """The modelled police car with other wheels."""

    def __init__(self, folder, wheels, name=""):
        super().__init__(folder, name)
        self.wheels = wheels

    def phase(self, rolled):
        return self.wheels.step(rolled)

    def picture(self, direction, wheels=False, phase=None):
        if not wheels:
            return super().picture(direction)
        return self.wheels.picture(f"police_car_{direction}", 0 if direction in ("south", "north") else phase or 0)


# ---------------------------------------------------------------- the stills ---


def standing(car, direction, cell=(60, 46)):
    """One car on the road at the size on screen, its ground line near the bottom of the cell."""
    scene = show.ground(cell, lambda _x, _y: "road")
    along_x, along_y = (abs(v) for v in WAYS[direction])
    down = 26.0 * along_y + 14.0 * along_x if isinstance(car, CrowdCar) else show.SPINE * along_y + show.ROUND
    car.draw(scene, (cell[0] / 2, cell[1] - 4 - down), direction)
    return scene


def enlarged(scene, times):
    return scene.resize((scene.width * times, scene.height * times), kit.HARD).convert("RGB")


def table(path, title, note, rows, columns, times=2, small=True):
    """Rows of wheels and columns of cars: each car enlarged, and beside it at the size on screen."""
    cell, side, gap, head = (60, 46), 170, 8, 92
    wide, high = (v * ZOOM * times for v in cell)
    step = wide + (cell[0] * ZOOM + 4 if small else 0) + gap
    page = Image.new("RGB", (side + len(columns) * step + 4, head + len(rows) * (high + gap)), kit.PAPER)
    pen = ImageDraw.Draw(page)
    kit.writer(26)(pen, (14, 8), title)
    kit.writer(16, kit.SOFT)(pen, (14, 42), note)
    for column, (words, _make, _direction) in enumerate(columns):
        kit.writer(18)(pen, (side + column * step, head - 24), words)
    for row, (words, wheels) in enumerate(rows):
        y = head + row * (high + gap)
        kit.writer(19)(pen, (14, y + high // 2), words, "lm")
        for column, (_words, make, direction) in enumerate(columns):
            scene, x = standing(make(wheels), direction, cell), side + column * step
            page.paste(enlarged(scene, times), (x, y))
            if small:
                page.paste(scene.convert("RGB"), (x + wide + 4, y + high - scene.height))
    kit.keep(page, path)


def close(path, rows, columns, times=12):
    """The wheels alone, far enlarged: the two wheels of a side, cut from the car as it stands on the road."""
    piece, side, gap, head = (13, 13), 170, 10, 92
    wide, high = (v * times for v in piece)
    step = 2 * wide + 4 + 2 * gap
    page = Image.new("RGB", (side + len(columns) * step, head + len(rows) * (high + gap)), kit.PAPER)
    pen = ImageDraw.Draw(page)
    kit.writer(26)(pen, (14, 8), "The wheels alone, the rear and the front one, in the game's own pixels")
    kit.writer(16, kit.SOFT)(pen, (14, 42), f"Each square is one pixel of the game's picture, {times} times enlarged.")
    for column, (words, _make, _direction) in enumerate(columns):
        kit.writer(18)(pen, (side + column * step, head - 24), words)
    for row, (words, wheels) in enumerate(rows):
        y = head + row * (high + gap)
        kit.writer(19)(pen, (14, y + high // 2), words, "lm")
        for column, (_words, make, direction) in enumerate(columns):
            car = make(wheels)
            tires, whole = (
                car.picture(direction, True),
                Image.new("RGBA", car.picture(direction, False).size, crowd.ROAD),
            )
            whole.alpha_composite(car.picture(direction, False))
            whole.alpha_composite(tires)
            # The two wheels stand apart, so an empty column lies between them.
            filled = [tires.crop((x, 0, x + 1, tires.height)).getbbox() is not None for x in range(tires.width)]
            middle = filled.index(False, filled.index(True))
            for n, half in enumerate((tires.crop((0, 0, middle, tires.height)), tires.crop((middle, 0, *tires.size)))):
                box = half.getchannel("A").point([255 * (v > 127) for v in range(256)]).getbbox()
                x = (box[0] + box[2] - piece[0]) // 2 + n * middle
                down = (box[1] + box[3] - piece[1]) // 2
                cut = Image.new("RGBA", piece, crowd.ROAD)
                kit.lay(cut, whole, (-x, -down))
                page.paste(enlarged(cut, times), (side + column * step + n * (wide + 4), y))
    kit.keep(page, path)


def street(path, folder, police, rows):
    """The junction of the police car's own sheet, with every car on one kind of wheel; at the size on screen."""
    made, kept = [], show.crowd_car
    for words, design in rows:
        wheels = Wheels(folder, design)
        show.crowd_car = lambda s, at, way, paint, wheels=wheels: CrowdCar(wheels, paint).draw(s, at, way)
        one = path.with_name(f"{path.stem}-{design}.png")
        show.street(one, [PoliceCar(police, wheels, words)])
        made.append(Image.open(one).convert("RGB"))
        one.unlink()
    show.crowd_car = kept
    page = Image.new("RGB", (made[0].width, sum(one.height for one in made)), kit.PAPER)
    for n, one in enumerate(made):
        page.paste(one, (0, n * one.height))
    kit.keep(page, path)


def steps(path, folder, police):
    """What a turning wheel needs: its pictures, one for each step until the spokes look the same again."""
    rows, times, piece, side = [], 8, (46, 13), 250
    for words, make, direction in COLUMNS(police):
        rows.append((words, make(Wheels(folder, PICK, turning=True)), direction))
    count = rows[0][1].wheels.steps
    wide, high = (v * times // 2 for v in piece)
    page = Image.new("RGB", (side + count * (wide + 6), 76 + len(rows) * (high * 2 + 8)), kit.PAPER)
    pen = ImageDraw.Draw(page)
    kit.writer(22)(pen, (14, 8), "B, turning: the pictures one wheel goes through in a fifth of a turn, then again")
    kit.writer(16, kit.SOFT)(
        pen, (14, 42), "The game's own pixels, 4 times enlarged. Twelve degrees from one to the next."
    )
    for row, (words, car, direction) in enumerate(rows):
        y = 76 + row * (high * 2 + 8)
        kit.writer(17)(pen, (14, y + high), words, "lm")
        for n in range(count):
            body, tires = car.picture(direction, False), car.picture(direction, True, n)
            scene = Image.new("RGBA", (piece[0], piece[1] * 2), crowd.ROAD)
            for picture in (body, tires):
                kit.lay(scene, picture, ((piece[0] - picture.width) // 2, scene.height - picture.height))
            page.paste(enlarged(scene, times // 2), (side + n * (wide + 6), y))
    kit.keep(page, path)


def COLUMNS(police):
    return [
        ("the crowd's car, east", lambda wheels: CrowdCar(wheels, BROWN), "east"),
        ("the crowd's car, south-west", lambda wheels: CrowdCar(wheels, BLUE), "south-west"),
        ("the police car, east", lambda wheels: PoliceCar(police, wheels), "east"),
        ("the police car, south-west", lambda wheels: PoliceCar(police, wheels), "south-west"),
    ]


# ------------------------------------------------------------------ the clips ---


def sixty(count):
    """How long each picture stands, in whole milliseconds that add up to 60 pictures a second."""
    ends = [round(n * 1000.0 / SCREEN) for n in range(count + 1)]
    return [b - a for a, b in zip(ends, ends[1:], strict=False)]


def last_tick(n):
    """The picture on the screen that the last tick fell on: a car looks as it did then, wherever it has moved to."""
    return n - n % (SCREEN // TICK)


def whole_turns(far, wheels):
    """The ground to roll a wheel over so that a clip of `far` pixels ends on the spokes it began with."""
    return round(far / wheels.repeat) * wheels.repeat


@functools.cache
def bare(name):
    """One of the game's road tiles with its marks and light specks and without its faint grain, which would be most
    of what a clip weighs."""
    tile = Image.open(show.ART / f"tiles/{name}.png").convert("RGB")
    plain = Image.open(show.ART / "tiles/road.png").convert("RGB").resize((1, 1), kit.MEAN).getpixel((0, 0))
    flat = Image.new("RGB", tile.size, plain)
    flat.paste(tile, mask=tile.convert("L").point([255 * (v > 80) for v in range(256)]))
    return flat.convert("RGBA")


def bare_road(size, names=lambda _y: "road"):
    """Rows of tiles at the size on screen."""
    made = Image.new("RGBA", size)
    for x in range(0, size[0], TILE):
        for y in range(0, size[1], TILE):
            name = names(y // TILE)
            kit.lay(made, show.tile(name, True) if "sidewalk" in name else bare(name), (x, y))
    return made.resize((size[0] * ZOOM, size[1] * ZOOM), kit.HARD)


def following(path, rows, columns, count, times=2):
    """Each car held in the middle while the road passes under it. A column is (words, car, direction, how many tiles
    it goes along each axis it moves on)."""
    cell, middle, side, gap, head = (56, 46), (28, 26), 130, 8, 50
    wide, high = (v * ZOOM * times for v in cell)
    page = Image.new("RGB", (side + len(columns) * (wide + gap), head + len(rows) * (high + gap)), kit.PAPER)
    pen = ImageDraw.Draw(page)
    speeds = {}
    for column, (words, _make, direction, tiles) in enumerate(columns):
        far = tiles * TILE * math.hypot(*(1.0 if v else 0.0 for v in WAYS[direction]))
        speeds[words] = round(far * SCREEN / count, 1)
        kit.writer(16)(pen, (side + column * (wide + gap), 6), f"{words}\n{speeds[words]:.0f} pixels a second")
    for row, (words, _wheels) in enumerate(rows):
        kit.writer(17)(pen, (10, head + row * (high + gap) + high // 2), words, "lm")
    road = bare_road(tuple(v + 2 * TILE for v in cell))
    cars = [[make(wheels) for _w, make, _d, _t in columns] for _words, wheels in rows]
    frames = []
    for n in range(count):
        made = page.copy()
        for column, (_words, _make, direction, tiles) in enumerate(columns):
            way = WAYS[direction]
            far = tiles * TILE * math.hypot(*(1.0 if v else 0.0 for v in way))
            x, y = (round(math.copysign(tiles * TILE * n / count, v) * ZOOM) % (TILE * ZOOM) if v else 0 for v in way)
            gone = max(1, round(far / show.BOB)) * show.BOB * last_tick(n) / count
            rolled = {wheels: whole_turns(far, wheels) * last_tick(n) / count for _words, wheels in rows}
            for row, (_words2, wheels) in enumerate(rows):
                scene = road.crop((x, y, x + cell[0] * ZOOM, y + cell[1] * ZOOM))
                lower = 0.0 if not way[1] else 9.0
                car = cars[row][column]
                if isinstance(car, CrowdCar):
                    lower += 5.0 if way[1] else 0.0
                car.draw(scene, (middle[0], middle[1] - lower), direction, gone, rolled[wheels])
                made.paste(enlarged(scene, times), (side + column * (wide + gap), head + row * (high + gap)))
        frames.append(made)
    kit.save_clip(path, frames, sixty(count))
    return speeds


def traffic(path, folder, police, count, turning):
    """A piece of a street at the size on screen, seen from one place, with every car's wheels still or turning."""
    # Narrow enough for the police car, whose round is the shortest, to be off it at both ends when the clip starts over.
    size = (5 * TILE, 4 * TILE)
    rows = {0: "sidewalk_kerb_s", 1: "road_line_s", 2: "road_line_n"}
    road = bare_road(size, lambda y: rows.get(y, "road"))
    # A lane's middle, its direction and speed, and who drives in it, evenly apart.
    lanes = [
        (1.5 * TILE, "west", FASTEST, [GREEN, GREY]),
        (2.5 * TILE, "east", PATROL, ["police"]),
        (3.5 * TILE, "east", SLOWEST, [BLUE, BROWN]),
    ]
    wheels = Wheels(folder, PICK, turning)
    cars = {paint: CrowdCar(wheels, paint) for paint in (BROWN, BLUE, GREY, GREEN)}
    cars["police"] = PoliceCar(police, wheels)
    frames = []
    for n in range(count):
        scene = road.copy()
        for y, direction, speed, who in lanes:
            far = speed * count / SCREEN
            rolled = whole_turns(far, wheels) * last_tick(n) / count
            gone = round(far / show.BOB) * show.BOB * last_tick(n) / count
            for place, name in enumerate(who):
                x = (far * (place / len(who) + n / count)) % far - 32.0
                x = x if direction == "east" else size[0] - x
                lower = show.ROUND if name == "police" else 14.0
                cars[name].draw(scene, (x, y + 12.0 - lower), direction, gone, rolled)
        frames.append(scene.convert("RGB"))
    kit.save_clip(path, frames, sixty(count))
    return {"pixels a second, lane by lane": [speed for _y, _d, speed, _w in lanes]}


# ---------------------------------------------------------------- the numbers ---


def turning_numbers(wheels):
    """How far on the spokes are each time a car's picture is drawn again, as a share of the way to looking the same.

    At half of it they are as near to having gone back as on, so above it they seem to run backward, and at the whole of
    it they seem to stand. The game draws on its tick; the other rates are what drawing at every picture on a screen
    would give. The steps are the pictures of a turning wheel, 0 to 5, as ten ticks in a row show them.
    """
    words = {TICK: "on the tick, 30 a second", 60: "60 a second", 120: "120 a second"}
    speeds = (IN_A_TURN, PATROL, SLOWEST, FASTEST)
    turning = Wheels(wheels.folder, wheels.design, turning=True)
    return {
        "share of a repeat from one drawing to the next": {
            f"{speed:.0f} pixels a second": {
                said: round(speed / rate / wheels.repeat, 2) for rate, said in words.items()
            }
            for speed in speeds
        },
        "steps, tick by tick": {
            f"{speed:.0f} pixels a second": " ".join(str(turning.step(speed / TICK * n)) for n in range(10))
            for speed in speeds
        },
        "backward from, pixels a second": {said: round(wheels.repeat / 2.0 * rate) for rate, said in words.items()},
    }


def trimmed(picture):
    """What a picture holds in graphics memory once its empty edge is cut off, in bytes."""
    left, top, right, bottom = picture.getbbox()
    return (right - left) * (bottom - top) * 4


def cost(folder):
    """The wheels' pictures and their memory, held still and turning."""
    still, turning = Wheels(folder, PICK), Wheels(folder, PICK, turning=True)
    made = {}
    for name, views, seen in (
        (
            "the crowd's cars",
            [f"car_{v}" for v in ("side", "front_diagonal", "back_diagonal")],
            ["car_front", "car_back"],
        ),
        (
            "the police car",
            [f"police_car_{d}" for d in WAYS if d not in ("south", "north")],
            ["police_car_south", "police_car_north"],
        ),
    ):
        ends = [still.picture(n) for n in seen]
        one = ends + [still.picture(n) for n in views]
        many = ends + [turning.picture(n, step) for n in views for step in range(turning.steps)]
        made[name] = {
            words: {"pictures": len(p), "KiB, untrimmed": round(sum(i.width * i.height * 4 for i in p) / 1024, 1)}
            | {"KiB, trimmed": round(sum(trimmed(i) for i in p) / 1024, 1)}
            for words, p in (("still", one), ("turning", many))
        }
    return made


def mirrored(folder):
    """How many pixels of a western wheel picture of the police car are over 8 of 255 off its eastern one mirrored."""
    wheels, wrong = Wheels(folder, PICK), {}
    for west, east in (("west", "east"), ("south-west", "south-east"), ("north-west", "north-east")):
        true = wheels.picture(f"police_car_{west}").convert("RGBa")
        other = wheels.picture(f"police_car_{east}").transpose(Image.Transpose.FLIP_LEFT_RIGHT).convert("RGBa")
        far = functools.reduce(ImageChops.lighter, ImageChops.difference(true, other).split())
        wrong[west] = sum(v > 8 for v in far.tobytes())
    return wrong


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--renders", type=Path, required=True, help="what wheels.py wrote")
    parser.add_argument("--police", type=Path, required=True, help="what police_car.py of the police car wrote")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--stills", action="store_true", help="leave out the clips")
    options = parser.parse_args()
    out, renders, police = options.out, options.renders, options.police
    out.mkdir(parents=True, exist_ok=True)
    columns = COLUMNS(police)
    plain, pick = Wheels(renders, "plain"), Wheels(renders, PICK)
    table(
        out / "today-and-the-pick.png",
        "Today's wheel and the wheel with five spokes",
        "The game's own pixels: enlarged, and beside it at the size on screen.",
        [("Today", plain), ("With five\nspokes", pick)],
        columns,
    )
    kinds = [(WORDS[design], Wheels(renders, design)) for design in WORDS]
    close(out / "wheels.png", kinds, columns)
    table(
        out / "kinds.png",
        "The kinds of wheel that were tried, on the cars",
        "The game's own pixels: enlarged, and beside it at the size on screen.",
        kinds,
        columns,
    )
    for name, owner, (_words, make, _direction) in (("crowd", "crowd's", columns[0]), ("police", "police", columns[2])):
        table(
            out / f"eight-directions-{name}.png",
            f"The {owner} car in the eight directions",
            "The game's own pixels, enlarged. From the front and from behind only the tires show: nothing changes.",
            [("Today", plain), ("With five\nspokes", pick)],
            [(direction, make, direction) for direction in WAYS],
            small=False,
        )
    street(out / "street.png", renders, police, [("With five spokes", PICK), ("Today's plain hubs", "plain")])
    steps(out / "steps.png", renders, police)
    numbers = {
        "turning, five spokes": turning_numbers(pick),
        "turning, ten spokes": turning_numbers(Wheels(renders, "ten")),
        "cost": cost(renders),
        "pixels a mirrored wheel picture of the police car gets wrong": mirrored(renders),
    }
    if not options.stills:
        count = 182
        rows = [
            ("Today", plain),
            ("A: the\nspokes\nstay still", pick),
            ("B: the\nwheels\nturn", Wheels(renders, PICK, True)),
        ]
        tiles = (14, 4, 7, 5)
        numbers["driving.webp"] = following(
            out / "driving.webp", rows, [(*column, far) for column, far in zip(columns, tiles, strict=True)], count
        )
        for name, turning in (("still", False), ("turning", True)):
            numbers[f"traffic-{name}.webp"] = traffic(out / f"traffic-{name}.webp", renders, police, count, turning)
    (out / "numbers.json").write_text(json.dumps(numbers, indent=1) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
