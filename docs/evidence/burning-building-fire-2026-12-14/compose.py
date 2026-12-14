"""Puts the fire on a building of the game and shows today's beside the two new ways.

    uv run python compose.py --town DIR --drawn DIR --simulated DIR --truck DIR --photo FILE --out DIR

Run from the repository root. `--town` holds the game's own drawings and `--drawn` the pictures of way A, both as
`tools/svg-preview.sh --scale 1` writes them; `--simulated` the pictures `pixels.py` made of the simulation, way B;
`--truck` what the fire truck's model wrote. A scene is put together at two pixels for each pixel of a picture, the size
on screen, and enlarged from there in hard pixels.

The front is built as `Building._draw()` builds one, today's fire stands as `FireLook._draw_fire()` stands it, and the
truck, the cars, the people and the ground are drawn by the `compose.py` of the vehicles' folders. Each clip is read
back and compared with what was drawn. `numbers.json` has what was counted.
"""

import argparse
import functools
import importlib.util
import json
import math
from dataclasses import dataclass
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageStat

HERE = Path(__file__).resolve().parent


def script(path, name):
    spec = importlib.util.spec_from_file_location(name, path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


engine = script(HERE.parent / "brisk-toad-blender-fire-truck-2026-12-14" / "compose.py", "truck_compose")
drawn = script(HERE / "drawn.py", "drawn")
police, kit, van = engine.police, engine.kit, engine.van
TILE, ZOOM, HARD, FRAMES = engine.TILE, engine.ZOOM, engine.HARD, drawn.FRAMES
VIEW = (640, 360)  # what the camera shows at once: 1280 by 720 at twice the size
TICK = 100  # ms: a flame's picture stands for three of the game's thirty steps a second
SILL = 24  # the row of a window's cell its opening ends on
ROOFS = {"sand": "c2a179", "rust": "b08968", "stone": "a8907a"}  # `Palette._ROOFS`
KINDS = {"a": "flame_a", "b": "flame_b", "c": "flame_c"}


@functools.cache
def picture(folder, name):
    return Image.open(folder / f"{name}@1x.png").convert("RGBA")


# ------------------------------------------------------------ the building ---


@dataclass
class Front:
    """A building by its lot: where its front wall meets the sidewalk, and what stands on it."""

    west: int
    foot: int
    cols: int
    wall: int
    roof: int
    paint: str = "sand"
    lit: tuple = ()
    door: int | None = None
    shops: bool = False
    roof_things: tuple = ()  # its equipment: the picture, from the west end, and from the head of the wall
    quiet: tuple = ()  # windows with no flame: alight inside, and smoking
    spots: tuple = ()  # what burns on the roof, from the middle of the front and the wall's head

    def windows(self):
        """Every window as its column and its floor, as `Building._draws_window_at()` has them."""
        first = 1 if self.wall > 1 else 0
        return [(col, row) for row in range(self.wall - 1, first - 1, -1) for col in range(self.cols)]

    def cell(self, col, row):
        return self.west + col * TILE, self.foot - (row + 1) * TILE

    def window(self, col, row):
        """A window's cell; over a door or shops the first floor's stand two pixels higher."""
        x, y = self.cell(col, row)
        return x, y - (2 if row == 1 and (self.shops or self.door is not None) else 0)

    def head(self):
        return self.foot - self.wall * TILE


def shaded(code, by=0.42):
    return "".join(f"{round(int(code[i : i + 2], 16) * (1 - by)):02x}" for i in (0, 2, 4))


def building(scene, town, front):
    def put(name, at, paint=None):
        made = picture(town, name)
        kit.stand(scene, police.crowd.tinted(made, paint) if paint else made, at, (0, 0))

    roof = ROOFS[front.paint]
    for row in range(front.wall):
        for col in range(front.cols):
            put("wall", front.cell(col, row), shaded(roof))
            if (col, row) in front.windows():
                put("window_lit" if (col, row) in front.lit else "window_dark", front.window(col, row))
            elif row == 0:
                put("wall_base", front.cell(col, row))
            if col == 0:
                put("wall_edge_w", front.cell(col, row))
            if col == front.cols - 1:
                put("wall_edge_e", front.cell(col, row))
    if front.shops:
        for pair in range(front.cols // 2):
            x, y = front.cell(pair * 2, 0)
            put(f"storefront_{'abcd'[pair % 4]}", (x, y - 4))
    if front.door is not None:
        made = picture(town, "entrance_door")
        kit.stand(scene, made, (front.cell(front.door, 0)[0] + TILE / 2, front.foot), (made.width / 2, made.height))
    for row in range(front.roof):
        for col in range(front.cols):
            at = front.cell(col, front.wall + row)
            put("roof", at, roof)
            for edge, there in (
                ("s", row == 0),
                ("n", row == front.roof - 1),
                ("w", col == 0),
                ("e", col == front.cols - 1),
            ):
                if there:
                    put(f"roof_edge_{edge}", at)
    for name, x, up in front.roof_things:
        made = Image.open(Path("art/illustrated/roof-equipment") / f"{name}.png").convert("RGBA")
        size = (made.width * 2 / 3, made.height * 2 / 3)
        kit.stand(scene, made, (front.west + x, front.head() - up), (size[0] / 2, size[1]), size)


# ---------------------------------------------------------------- the fires ---


class Today:
    """`FireLook._draw_fire()` as it stands."""

    name = "Today"
    # Three whole flickers of 9 radians a second, so a clip of it ends where it began.
    LOOP = 3 * math.tau / 9.0

    def __init__(self, town):
        self.town = town

    def draw(self, scene, front, at, **_parts):
        """The fire `at` seconds after it was lit. The number of pictures drawn is handed back."""
        west, east = front.west, front.west + front.cols * TILE
        wide = min(22.0, east - west)
        count = max(1, math.ceil((east - west - wide) / 14.0) + 1)
        for n in range(count):
            tall = (60.0 + n % 2 * 26.0) * (1.0 + 0.25 * math.sin(at * 9.0 + n * 1.7))
            x = west + wide / 2 + n * (east - west - wide) / max(1, count - 1)
            kit.stand(scene, picture(self.town, "flame"), (x, front.foot), (wide / 2, tall), (wide, tall))
        plumes = max(1, round((east - west) / 96.0))
        stepping = math.floor(at / (self.LOOP / 6) + 1e-6) % 2 == 1  # `STEAM_BILLOW_PERIOD`, 0.7 seconds
        for n in range(plumes):
            name = "steam_b" if stepping != (n % 2 == 1) else "steam"
            x = west + (east - west) * (n + 0.5) / plumes
            kit.stand(scene, picture(self.town, name), (x, front.foot - 86.0), (20.0, 60.0), (40.0, 60.0))
        return count + plumes


def mix(col, row):
    """A number for a window that looks like chance and is always the same."""
    return (col * 7 + row * 5 + col * col * 3 + row * col * 2) % 11


class New:
    """Flames out of the windows and one dark smoke over the roof, in the pictures of `folder`."""

    LOOP = 2 * FRAMES * TICK / 1000.0

    def __init__(self, name, folder, shared):
        self.name, self.folder, self.shared = name, folder, shared

    def kind(self, front, col, row):
        """Which fire a window has: no two big ones of the same shape side by side, some small, some only alight."""
        if (col, row) in front.quiet:
            return None
        return ("flame_a", "flame_c", "flame_b", "flame_c")[(col + 2 * row + (mix(col, row) > 7)) % 4]

    def place(self, scene, name, frame, at):
        size, foot = drawn.LAYOUT[name]
        made = picture(self.folder, f"{name}_{frame % FRAMES}")
        assert made.size == size, f"{name} is {made.size} and not {size}"
        kit.stand(scene, made, at, foot)

    def draw(self, scene, front, at, light=(), roof=False, sparks=False):
        step, drawn_now = math.floor(at * 1000 / TICK + 0.5), 0
        windows = front.windows()
        for col, row in windows:
            x, y = front.window(col, row)
            flicker = (0, 1, 0, 2, 1, 2, 0, 1)[(step // 2 + mix(col, row)) % 8]
            if "wall" in light:
                kit.stand(scene, picture(self.shared, f"light_{flicker}"), (x, y), (0, 0))
                drawn_now += 1
        for col, row in windows:
            x, y = front.window(col, row)
            kit.stand(scene, picture(self.shared, "window_burning"), (x, y), (0, 7))
            drawn_now += 1
        if "sidewalk" in light:
            for col in range(front.cols):
                made = picture(self.shared, f"ground_light_{(0, 1, 0, 2, 1, 2, 0, 1)[(step // 2) % 8]}")
                kit.stand(scene, made, (front.west + col * TILE, front.foot), (0, 0))
                drawn_now += 1
        middle = front.west + front.cols * TILE / 2
        burns = [(middle + across, front.head() - up) for across, up in (front.spots if roof else ())]
        feet = [(x, front.head() + 4) for x in self.plumes(front)]
        # What burns on the roof sends up the smoke that would have stood before it.
        for x, y in burns:
            nearest = min(range(len(feet)), key=lambda n: abs(feet[n][0] - x))
            feet[nearest] = (x, y)
        for n, foot in sorted(enumerate(feet), key=lambda one: one[1][1]):
            self.place(scene, "smoke", step // 2 + 3 * n, foot)
            drawn_now += 1
        for at_roof in burns:
            kit.stand(scene, picture(self.shared, "roof_patch"), at_roof, (25, 12))
            drawn_now += 1
        for n, at_roof in enumerate(burns):
            self.place(scene, "roof_fire", step + 5 * n, at_roof)
            drawn_now += 1
        for col, row in windows:
            kind = self.kind(front, col, row)
            if kind:
                x, y = front.window(col, row)
                self.place(scene, kind, step + mix(col, row) * 3 + col * 3, (x + 16, y + SILL))
                drawn_now += 1
        if sparks:
            for n, (col, row) in enumerate(windows):
                if self.kind(front, col, row) in ("flame_a", "flame_b") and n % 3 == 0:
                    x, y = front.window(col, row)
                    made = picture(self.shared, f"sparks_{(step + 3 * n) % FRAMES}")
                    kit.stand(scene, made, (x + 16, y + SILL), drawn.LAYOUT["sparks"][1])
                    drawn_now += 1
        return drawn_now

    @staticmethod
    def plumes(front):
        """Where the smoke stands: one for about each two and a half tiles, the last as far in as it leans out."""
        wide = front.cols * TILE
        count = max(1, round(wide / 80))
        first, last = front.west + min(40, wide / 2), front.west + wide - min(60, wide / 2)
        return [first + (last - first) * (n / (count - 1) if count > 1 else 0.5) for n in range(count)]


# --------------------------------------------------------------- the scenes ---

WIDE = Front(
    west=6 * TILE, foot=5 * TILE, cols=8, wall=3, roof=5, paint="sand", door=4,
    lit=((0, 2), (3, 2), (5, 1), (6, 2), (1, 1)), quiet=((2, 2), (5, 2), (0, 1), (6, 1)),
    roof_things=(("hvac_large", 176, 44),), spots=((-6, 34),),
)  # fmt: skip
NARROW = Front(west=0, foot=0, cols=3, wall=2, roof=6, paint="rust", door=1, lit=((0, 1),), spots=((-12, 36),))


def streets(x, y):
    """The ground of a burning block: its sidewalk, the street south of it, and a street at each side."""
    in_row, in_column = y in (7, 8), x in (2, 3, 16, 17)
    if in_row and in_column:
        return "road"
    if in_row:
        return "crossing_h" if x in (1, 4, 15, 18) else ("road_line_s", "road_line_n")[y - 7]
    if in_column:
        return "crossing_v" if y in (6, 9) else ("road_line_e", "road_line_w")[x % 2]
    if y in (6, 9) and x not in (1, 4, 15, 18):
        return "sidewalk_kerb_s" if y == 6 else "sidewalk_kerb_n"
    if x in (1, 4, 15, 18) and y not in (6, 9):
        return "sidewalk_kerb_e" if x in (1, 15) else "sidewalk_kerb_w"
    return "sidewalk"


def scenery(town, front, size, names, others=()):
    """What stands still and is drawn before the fire."""
    scene = police.ground(size, names)
    for one in (*others, front):
        building(scene, town, one)
    return scene


def before(truck, size, things):
    """What is drawn in front of the fire, on nothing: each thing by how far down it stands, the top first."""
    scene = Image.new("RGBA", (size[0] * ZOOM, size[1] * ZOOM))
    for _down, draw in sorted(things(truck), key=lambda one: one[0]):
        draw(scene)
    return scene


def on_the_street(truck):
    """The people, the truck at the curb, the cars and her, on the sidewalk in front of the fire."""
    car, walk = police.crowd_car, van.passer_by
    return [
        (185, lambda s: walk(s, (424, 178), "west", 2, police.COAT)),
        (192, lambda s: walk(s, (150, 185), "east", 5, "7a6a52")),
        (197, lambda s: kit.Mother().draw(s, (236, 190), 20.0)),
        (253, lambda s: truck.draw(s, (330, 240), "west")),
        (286, lambda s: car(s, (214, 272), "east", police.GREY)),
        (286, lambda s: car(s, (448, 272), "east", police.BROWN)),
        (330, lambda s: walk(s, (300, 323), "east", 1, police.COAT)),
    ]


class Place:
    """A front with its surroundings, which are drawn once, and the fire on it at any moment."""

    def __init__(self, town, truck, front, size, names, things, others=()):
        self.front, self.still = front, scenery(town, front, size, names, others)
        self.over = before(truck, size, things)

    def at(self, fire, seconds, box=None, **parts):
        """The place at one moment, at the size on screen; `box` is the part that is wanted, in the game's pixels."""
        scene = self.still.copy()
        fire.draw(scene, self.front, seconds, **parts)
        scene.alpha_composite(self.over)
        box = [v * ZOOM for v in (box or (0, 0, *VIEW))]
        return scene.crop(box).convert("RGB")


# --------------------------------------------------------------- the sheets ---


def enlarged(scene, times):
    """A scene at the size on screen as the game's own pixels so many times enlarged."""
    size = (scene.width // ZOOM, scene.height // ZOOM)
    return scene.resize(size, HARD).resize((size[0] * times, size[1] * times), HARD)


def in_a_row(path, panels, across=3, gap=12):
    """Pictures under their words, so many side by side."""
    head = 36
    wide, high = panels[0][1].size
    rows = math.ceil(len(panels) / across)
    page = Image.new("RGB", (across * (wide + gap) + gap, rows * (high + head) + gap), kit.PAPER)
    pen = ImageDraw.Draw(page)
    for n, (words, scene) in enumerate(panels):
        x, y = gap + n % across * (wide + gap), n // across * (high + head)
        kit.writer(22)(pen, (x, y + 7), words)
        page.paste(scene, (x, y + head))
    kit.keep(page, path)


def loops(path, fires, photo):
    """One big flame, the small one and the smoke, picture by picture, A over B, and the real fire beside them."""
    brick, side = "#6f5c49", 40
    rows = [("flame_a", 3), ("flame_c", 3), ("smoke", 1.5)]
    wide = side + round(FRAMES * max(drawn.LAYOUT[name][0][0] * times + 4 for name, times in rows)) + 12
    real = Image.open(photo).convert("RGB").crop((140, 130, 700, 560))
    real = real.resize((560, 430), Image.Resampling.LANCZOS)
    high = sum(round(drawn.LAYOUT[name][0][1] * times) * 2 + 20 for name, times in rows) + real.height + 70
    page = Image.new("RGB", (wide, high), kit.PAPER)
    pen = ImageDraw.Draw(page)
    page.paste(real, (12, 44))
    kit.writer(22)(
        pen, (12, 10), "The real fire, and the loops: each row is one loop, eight pictures, A drawn and B simulated"
    )
    for n, (fire, letter) in enumerate(zip(fires, "AB", strict=True)):
        x = real.width + 40 + n * 480
        for k, name in enumerate(("flame_a", "flame_b")):
            made = picture(fire.folder, f"{name}_{2 + k}")
            scene = Image.new("RGBA", made.size, brick)
            scene.alpha_composite(made)
            page.paste(scene.resize((made.width * 4, made.height * 4), HARD).convert("RGB"), (x + k * 200, 100))
        kit.writer(22)(pen, (x, 66), f"{letter}, two big flames")
    y = real.height + 60
    for name, times in rows:
        size = drawn.LAYOUT[name][0]
        shown = (round(size[0] * times), round(size[1] * times))
        for fire, letter in zip(fires, "AB", strict=True):
            kit.writer(24)(pen, (12, y + shown[1] // 2), letter, "lm")
            for n in range(FRAMES):
                scene = Image.new("RGBA", size, brick)
                scene.alpha_composite(picture(fire.folder, f"{name}_{n}"))
                scene = scene.resize((size[0] * 3, size[1] * 3), HARD)
                if times != 3:
                    scene = scene.resize(shown, kit.MEAN)
                page.paste(scene.convert("RGB"), (side + n * (shown[0] + 4), y))
            y += shown[1] + 6
        y += 6
    kit.keep(page, path)


def pictures(path, fire):
    """Every picture of one way as the game would hold it, one for one and with nothing behind it."""
    names = [*KINDS.values(), "smoke", "roof_fire"]
    sizes = [drawn.LAYOUT[name][0] for name in names]
    page = Image.new("RGBA", (FRAMES * max(w for w, _h in sizes), sum(h for _w, h in sizes)))
    y = 0
    for name, (wide, high) in zip(names, sizes, strict=True):
        for n in range(FRAMES):
            page.paste(picture(fire.folder, f"{name}_{n}"), (n * wide, y))
        y += high
    kit.keep(page, path)


def clip(path, place, fire, box, ms, **parts):
    """The fire from its first moment to where it is the first again."""
    count = round(fire.LOOP * 1000 / ms)
    frames = [place.at(fire, n * fire.LOOP / count, box, **parts) for n in range(count)]
    again = place.at(fire, fire.LOOP, box, **parts)
    if again.tobytes() != frames[0].tobytes():
        raise SystemExit(f"{path.name} does not end where it began")
    kit.save_clip(path, frames, [ms] * count)


# -------------------------------------------------------------- the numbers ---


def trimmed(folder, name):
    """The size of a picture as an atlas page holds it, without its empty rim."""
    left, top, right, low = picture(folder, name).getbbox()
    return (right - left, low - top)


def covers(fire, front):
    """How much of the screen one moment's trimmed pictures would fill side by side, with all of them in view."""
    area, stand = 0.0, kit.stand

    def measure(_scene, made, _at, _anchor, size=None):
        nonlocal area
        left, top, right, low = made.getbbox()
        size = size or made.size
        area += (right - left) * size[0] / made.width * (low - top) * size[1] / made.height

    kit.stand = measure
    try:
        fire.draw(None, front, 0.0)
    finally:
        kit.stand = stand
    return round(area / (VIEW[0] * VIEW[1]), 2)


def steps(fire):
    """How much a picture of a loop differs from the next, in 255ths over the canvas, and the last from the first."""
    found = {}
    for name in (*KINDS.values(), "smoke", "roof_fire"):
        loop = [picture(fire.folder, f"{name}_{n}").convert("RGBa") for n in range(FRAMES)]
        pairs = [ImageChops.difference(loop[n], loop[(n + 1) % FRAMES]) for n in range(FRAMES)]
        by = [round(sum(ImageStat.Stat(one).mean) / 4, 1) for one in pairs]
        found[name] = {"inside the loop": [min(by[:-1]), max(by[:-1])], "from the last to the first": by[-1]}
    return found


def costs(town, fire, shared):
    """What the atlas would hold, and what is drawn for a front of each size, against today's."""
    sets = {
        "three flames of eight pictures": [
            (fire.folder, f"{kind}_{n}") for kind in KINDS.values() for n in range(FRAMES)
        ],
        "the smoke, eight pictures": [(fire.folder, f"smoke_{n}") for n in range(FRAMES)],
        "the burning window": [(shared, "window_burning")],
        "left out or in: the fire on the roof and its patch": [(fire.folder, f"roof_fire_{n}") for n in range(FRAMES)]
        + [(shared, "roof_patch")],
        "left out or in: the light on the wall": [(shared, f"light_{n}") for n in range(3)],
        "left out or in: the light on the sidewalk": [(shared, f"ground_light_{n}") for n in range(3)],
        "left out or in: the sparks": [(shared, f"sparks_{n}") for n in range(FRAMES)],
        "today: the flame and the two of steam": [(town, "flame"), (town, "steam"), (town, "steam_b")],
    }
    held = {}
    for words, names in sets.items():
        sizes = [trimmed(*one) for one in names]
        held[words] = {"pictures": len(sizes), "KiB": round(sum(w * h for w, h in sizes) * 4 / 1024, 1)}
    fronts = {}
    for cols, wall in ((3, 2), (8, 2), (8, 3), (8, 4)):
        front, bare = Front(0, 200, cols, wall, 4), Image.new("RGBA", (2, 2))
        new = fire.draw(bare, front, 0.0)
        windows = len(front.windows())
        fronts[f"{cols} tiles wide, {wall} high"] = {
            "pictures drawn, today": Today(town).draw(bare, front, 0.0),
            "pictures drawn, new": new,
            "of them flames and smoke, which change": new - windows,
            "share of the screen they lie over, today": covers(Today(town), front),
            "share of the screen they lie over, new": covers(fire, front),
        }
    return {"in the atlas, trimmed": held, "for a front": fronts}


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    for name, words in (
        ("town", "the game's buildings and today's fire at 1x"),
        ("drawn", "way A's pictures at 1x"),
        ("simulated", "way B's pictures"),
        ("truck", "what fire_truck.py wrote"),
        ("photo", "building-fire-flames-01.jpg"),
        ("out", "the folder the pictures go to"),
    ):
        parser.add_argument(f"--{name}", type=Path, required=True, help=words)
    options = parser.parse_args()
    out, town, truck = options.out, options.town, engine.Modelled(options.truck)
    out.mkdir(parents=True, exist_ok=True)
    today = Today(town)
    a, b = New("A", options.drawn, options.drawn), New("B", options.simulated, options.drawn)
    words = {today: "Today", a: "A, drawn by a script", b: "B, Blender's own fire, made into the game's pixels"}

    street = Place(town, truck, WIDE, (VIEW[0], VIEW[1] + 24), streets, on_the_street)
    for fire, name in ((today, "today"), (a, "a"), (b, "b")):
        kit.keep(street.at(fire, 0.4), out / f"screen-{name}.png")
    near = (304, 0, 464, 200)
    in_a_row(out / "large.png", [(words[fire], enlarged(street.at(fire, 0.4, near), 4)) for fire in words])

    # The parts that can be left out, each with and without.
    part = (184, 0, 456, 216)
    in_a_row(
        out / "roof.png",
        [
            (
                f"{n}: {fire.name}, {'with' if roof else 'without'} fire on the roof",
                street.at(fire, 0.4, part, roof=roof),
            )
            for n, (fire, roof) in enumerate(((a, False), (a, True), (b, False), (b, True)), 1)
        ],
        across=2,
    )
    in_a_row(
        out / "light.png",
        [
            (f"{n}: B, {said}", street.at(b, 0.4, part, light=light, sparks=sparks))
            for n, (said, light, sparks) in enumerate(
                (
                    ("no light", (), False),
                    ("light on the wall", ("wall",), False),
                    ("light on the wall and the sidewalk", ("wall", "sidewalk"), False),
                    ("no light, and sparks", (), True),
                ),
                1,
            )
        ],
        across=2,
    )

    # What she sees from the far sidewalk, where the view reaches up to the lowest floor alone.
    far = Front(**{**WIDE.__dict__, "foot": TILE, "roof": 0, "roof_things": (), "spots": ()})

    def walking_there(truck):
        car, walk = police.crowd_car, van.passer_by
        return [
            (40, lambda s: walk(s, (424, 50), "west", 2, police.COAT)),
            (125, lambda s: truck.draw(s, (330, 112), "west")),
            (158, lambda s: car(s, (214, 144), "east", police.GREY)),
            (190, lambda s: kit.Mother().draw(s, (290, 186), 20.0)),
        ]

    there = Place(town, truck, far, (VIEW[0], 256), lambda x, y: streets(x, y + 4), walking_there)
    box = (160, 6, 480, 216)
    in_a_row(
        out / "across-the-street.png",
        [
            ("Today", there.at(today, 0.4, box)),
            ("B, no light", there.at(b, 0.4, box)),
            ("B, light on the sidewalk", there.at(b, 0.4, box, light=("wall", "sidewalk"))),
        ],
    )

    # A narrow front on a lot three tiles deep, and behind it the alley that the smoke reaches.
    narrow = Front(west=3 * TILE, foot=9 * TILE, cols=3, wall=2, roof=2, paint="rust", door=1, lit=((0, 1),), quiet=())
    rear = Front(west=2 * TILE, foot=3 * TILE, cols=5, wall=1, roof=2, paint="stone", lit=((1, 0), (4, 0)))
    beside = Front(west=6 * TILE, foot=9 * TILE, cols=1, wall=2, roof=2, paint="stone", lit=((0, 1),))

    def in_the_alley(_truck):
        walk = van.passer_by
        return [
            (330, lambda s: walk(s, (80, 316), "east", 1, police.COAT)),
            (331, lambda s: kit.Mother().draw(s, (150, 318), 20.0)),
        ]

    def alleys(_x, y):
        return "alley" if y < 9 else "sidewalk_kerb_s" if y == 10 else "road_line_s" if y == 11 else "sidewalk"

    small = Place(town, truck, narrow, (9 * TILE, 12 * TILE), alleys, in_the_alley, (rear, beside))
    van.passer_by(small.still, (138, 142), "west", 3, "7a6a52")
    building(small.still, town, narrow)
    box = (16, 60, 272, 360)
    in_a_row(out / "narrow.png", [(words[fire].split(",")[0], small.at(fire, 0.4, box)) for fire in words])

    loops(out / "loops.png", (a, b), options.photo)
    pictures(out / "pictures-a.png", a)
    pictures(out / "pictures-b.png", b)
    box = (184, 0, 456, 264)
    clip(out / "clip-today.webp", street, today, box, 70)
    clip(out / "clip-a.webp", street, a, box, TICK)
    clip(out / "clip-b.webp", street, b, box, TICK)
    clip(out / "clip-b-light-and-roof.webp", street, b, box, TICK, light=("wall",), roof=True)
    numbers = {
        fire.name: {**costs(town, fire, options.drawn), "from picture to picture": steps(fire)} for fire in (a, b)
    }
    (out / "numbers.json").write_text(json.dumps(numbers, indent=1) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
