"""Shows the modelled cars that shut a street beside today's, and shutting one.

    uv run python compose.py --crash DIR --burnt DIR --first DIR --today DIR --out DIR

Run from the repository root. `--crash` and `--burnt` hold what `crashed_cars.py` and `burnt_out_cars.py` wrote,
`--first` what `burnt_out_cars.py` wrote in the first pass, whose roofs are compared, and `--today` today's drawings as
`tools/svg-preview.sh --scale 1` writes them (the README has both commands). A scene is put
together at two pixels for each pixel of a picture, the size on screen, and enlarged from there in hard pixels. Only
the two `render-*.png` are finer than the game draws, and say so.

The crash stands as `ClosureMarker` stands it: on the street's middle where the cars lie across the picture, and 40
pixels below it where they lie down the picture; a line of nine panels with the sign on the middle one shuts each mouth
of the street. The wrecks stand as the seal stands them, four across the street, 48 pixels apart
(`positions_across()`). Today's pictures have today's ovals, the new ones the long shadow laid as `CarLook.cast_on()`
lays a crowd car's. The street, the cars and the people on it are drawn by the police car's and the delivery van's
`compose.py` (brisk-toad), run from their own folders. `numbers.json` has what was measured on the way.
"""

import argparse
import functools
import importlib.util
import json
from pathlib import Path

from PIL import Image, ImageDraw

PLAIN = Path(__file__).resolve().parent.parent / "brisk-toad-blender-delivery-van-2026-12-14" / "compose.py"
spec = importlib.util.spec_from_file_location("plain_compose", PLAIN)
plain = importlib.util.module_from_spec(spec)
spec.loader.exec_module(plain)
police, kit = plain.police, plain.kit
TILE, ZOOM = plain.TILE, plain.ZOOM

CRASH, DOWN = "crashed_car", "crashed_car_vertical"
SIDE, END = "burnt_out_car", "burnt_out_car_vertical"
KINDS = ("shut", "hood", "rusted", "trunk")
WORDS = {
    "shut": "roof sagging, all shut",
    "hood": "burned from the engine",
    "trunk": "a door gone, the trunk open",
    "rusted": "rusted through, roof fallen in",
}
STREET, BLOCK, LIE, APART = 6 * TILE, 8 * TILE, 80, 48
PANELS, STEAM = 9, 1200  # a closed mouth's panels, and how long one picture of steam stands, in ms
# The last of the daylight (`Palette.LIGHT_DUSK`) under the cast of act II (`Palette._ACT_TINT`), when the wrecks come.
DUSK = tuple(light * cast for light, cast in zip((0.52, 0.54, 0.74), (0.96, 0.95, 0.93), strict=True))


class Today:
    """Today's drawings with the ovals the game lays under them."""

    name = "Today"

    def __init__(self, folder):
        self.folder = folder

    @functools.cache
    def picture(self, name, _kind=None, _steam=0):
        return Image.open(self.folder / f"{name}@1x.png").convert("RGBA")

    def shadow(self, scene, at, name, _kind):
        x, y = at
        if name == CRASH:
            kit.oval(scene, at, (LIE * 0.32, LIE * 0.32 * 0.4))
        elif name == DOWN:
            # A band down the road: half as long as `LIE * 0.32`, half as wide as the picture's own width times that.
            half, wide = LIE * 0.32, 40 * 0.32
            band, middle = Image.new("RGBA", scene.size), y - LIE / 2
            box = [v * ZOOM for v in (x - wide, middle - half, x + wide, middle + half)]
            ImageDraw.Draw(band).rounded_rectangle(box, wide * ZOOM, fill=kit.SHADOW)
            scene.alpha_composite(band)
        elif name == SIDE:
            for end in (-1, 1):
                kit.oval(scene, (x + 14.4 * end, y), (14.4 * 0.6, 14.4 * 0.4))
        else:
            for end in (-1, 1):
                kit.oval(scene, (x, y + (14.4 * end - 14.4) * 0.6), (14.4, 14.4 * 0.4))

    def draw(self, scene, at, name, kind=None, steam=0):
        """The picture with the middle of its bottom edge at `at`."""
        self.shadow(scene, at, name, kind)
        made = self.picture(name, kind, steam)
        kit.stand(scene, made, at, (made.width / 2, made.height))


class Modelled(Today):
    """The Blender cars. A wreck is one of four kinds; the crash has one of two pictures of steam over it."""

    def __init__(self, crash, burnt, name="New"):
        self.name = name
        self.crash, self.burnt = crash, burnt
        self.reports = {folder: json.loads((folder / "report.json").read_text()) for folder in (crash, burnt)}

    def file(self, name, kind):
        return (self.crash, name) if kind is None else (self.burnt, f"{name}_{kind}")

    @functools.cache
    def picture(self, name, kind=None, steam=0, under=""):
        folder, stem = self.file(name, kind)
        made = Image.open(folder / under / f"{stem}.png").convert("RGBA")
        if kind is None and steam is not None:
            made.alpha_composite(Image.open(folder / under / f"{stem}_steam_{steam}.png").convert("RGBA"))
        return made

    def shadow(self, scene, at, name, kind):
        folder, stem = self.file(name, kind)
        x, y = self.reports[folder]["shadow"][stem]["anchor"]
        police.shade(scene, Image.open(folder / "shadow" / f"{stem}.png").convert("RGBA"), (at[0] - x, at[1] - y))


def titled(size, title, *lines):
    """A page with its title and the lines under it, and the pen it is drawn with."""
    page = Image.new("RGB", size, kit.PAPER)
    pen = ImageDraw.Draw(page)
    kit.writer(28)(pen, (12, 8), title)
    for n, words in enumerate(lines):
        kit.writer(18, kit.SOFT)(pen, (12, 46 + 23 * n), words)
    return page, pen


def dark(scene):
    """A scene in the light of dusk: every color times the light, as `CanvasModulate` does it."""
    bands = [
        band.point([round(v * share) for v in range(256)])
        for band, share in zip(scene.convert("RGB").split(), DUSK, strict=True)
    ]
    return Image.merge("RGB", bands)


# ---------------------------------------------------------------- the stills ---


def beside(path, title, rows, times=5):
    """Pictures ten times the game's size and, under each, at the size on screen. A row is the size of its cells and a
    list of (words, whose, picture, kind)."""
    gap, over, head = 10, 30, 82
    wide = max(len(cells) * (cell[0] * ZOOM * times + gap) for cell, cells in rows) + gap
    tall = [over + cell[1] * ZOOM * (times + 1) + 2 * gap for cell, _cells in rows]
    page, pen = titled(
        (wide, head + sum(tall)),
        title,
        f"{times * ZOOM} times the game's size, in its own pixels, and under each the size on screen.",
    )
    y = head
    for (cell, cells), high in zip(rows, tall, strict=True):
        for column, (words, whose, name, kind) in enumerate(cells):
            x = gap + column * (cell[0] * ZOOM * times + gap)
            kit.writer(22)(pen, (x, y + 2), words)
            scene = police.ground(cell, lambda _x, _y: "road", plain=True)
            whose.draw(scene, (cell[0] / 2, cell[1] - 8), name, kind)
            large = police.enlarged(scene, times)
            page.paste(large, (x, y + over))
            page.paste(scene.convert("RGB"), (x + (large.width - scene.width) // 2, y + over + large.height + gap))
        y += high
    kit.keep(page, path)


def render(path, title, cells, columns, cell, fine=10):
    """The model's own render, finer than anything the game draws."""
    rows = -(-len(cells) // columns)
    page, pen = titled((columns * (cell[0] * fine + 8) + 8, 50 + rows * (cell[1] * fine + 34)), title)
    for n, (words, made, down) in enumerate(cells):
        made = (
            made.convert("RGBa").resize((made.width * fine // 16, made.height * fine // 16), kit.MEAN).convert("RGBA")
        )
        scene = Image.new("RGBA", (cell[0] * fine, cell[1] * fine), plain.ROAD)
        kit.lay(scene, made, ((scene.width - made.width) // 2, scene.height - made.height - down * fine))
        x, y = 8 + n % columns * (scene.width + 8), 50 + n // columns * (scene.height + 34)
        kit.writer(20)(pen, (x, y), words)
        page.paste(scene.convert("RGB"), (x, y + 26))
    kit.keep(page, path)


# --------------------------------------------------------------- the streets ---


def across_it(line):
    """The tile of a street at one of its six lines: the sidewalk, its curb, the two lanes, and the same again."""
    return ("sidewalk", "curb_before", "lane_before", "lane_after", "curb_after", "sidewalk")[line]


TILES = {
    "north-south": {
        "sidewalk": "sidewalk",
        "curb_before": "sidewalk_kerb_e",
        "lane_before": "road_line_e",
        "lane_after": "road_line_w",
        "curb_after": "sidewalk_kerb_w",
    },
    "east-west": {
        "sidewalk": "sidewalk",
        "curb_before": "sidewalk_kerb_s",
        "lane_before": "road_line_s",
        "lane_after": "road_line_n",
        "curb_after": "sidewalk_kerb_n",
    },
}


def street_map(columns, rows):
    """The names of the tiles where streets lie: `columns` and `rows` are the first tile of each street that runs north
    to south and of each that runs east to west."""

    def names(x, y):
        along = next((x - first for first in columns if first <= x < first + 6), None)
        over = next((y - first for first in rows if first <= y < first + 6), None)
        if along is None and over is None:
            return "courtyard"
        if over is None:
            return TILES["north-south"][across_it(along)]
        if along is None:
            return TILES["east-west"][across_it(over)]
        drives, crosses = along in (2, 3), over in (2, 3)
        if drives and crosses:
            return "road"
        if drives:
            return "crossing_v" if over in (1, 4) else TILES["north-south"][across_it(along)]
        if crosses:
            return "crossing_h" if along in (1, 4) else TILES["east-west"][across_it(over)]
        return "sidewalk"

    return names


def barrier(folder, middle, across):
    """The line that shuts one mouth of the street, as things to draw: (how far down they stand, what draws them)."""
    name = "barrier_across" if across else "barrier_along"
    panel, sign = (Image.open(folder / f"{word}@1x.png").convert("RGBA") for word in (name, "sign_closed"))
    wide = STREET / PANELS
    size = (wide, panel.height) if across else (panel.width, wide)
    made = []
    for n in range(PANELS):
        off = (n + 0.5) * wide - STREET / 2
        at = (middle[0] + off, middle[1]) if across else (middle[0], middle[1] + off + wide / 2)
        made.append((at[1], lambda s, at=at: kit.stand(s, panel, at, (size[0] / 2, size[1]), size)))
        if n == PANELS // 2:
            foot = (at[0], at[1] + 2.0)
            made.append((at[1] + 0.1, lambda s, foot=foot: kit.stand(s, sign, foot, (sign.width / 2, sign.height))))
    return made


def car(at, direction, paint):
    down = 26.0 if direction in ("north", "south") else 14.0
    return at[1] + down, lambda scene: police.crowd_car(scene, at, direction, paint)


def walker(at, direction, step, coat):
    return at[1] + 7.0, lambda scene: plain.passer_by(scene, at, direction, step, coat)


def scene_of(size, columns, rows, things):
    scene = police.ground(size, street_map(columns, rows), plain=True)
    for _down, draw in sorted(things, key=lambda one: one[0]):
        draw(scene)
    return scene


OCHER, PLUM, SLATE = "7a6a52", "6b4a5c", "4f5b68"


def closed_north_south(folder, new):
    """A street that runs north to south, a block long, shut at both mouths; the streets it ran between go on."""
    size, top, middle = (10 * TILE, 16 * TILE), 4 * TILE, 5 * TILE
    # Of the street north of it the near lane and sidewalk are in the picture, of the one south the far ones.
    things = [
        *barrier(folder, (middle, top), True),
        *barrier(folder, (middle, top + BLOCK), True),
        (top + BLOCK / 2, lambda s: new.draw(s, (middle, top + BLOCK / 2), CRASH)),
        car((66, 17), "west", police.GREEN),
        car((238, 48), "east", police.GREY),
        car((84, 464), "west", police.BROWN),
        car((252, 496), "east", police.GREEN),
        walker((110, 108), "south", 1, police.COAT),
        walker((226, 100), "west", 3, OCHER),
        walker((46, 408), "east", 4, PLUM),
        walker((206, 426), "north", 2, SLATE),
    ]
    return scene_of(size, (2,), (-2, 12), things)


def closed_east_west(folder, new):
    """The same for a street that runs east to west."""
    size, left, middle = (16 * TILE, 8 * TILE), 4 * TILE, 4 * TILE
    things = [
        *barrier(folder, (left, middle), False),
        *barrier(folder, (left + BLOCK, middle), False),
        (middle + 1, lambda s: new.draw(s, (left + BLOCK / 2, middle + LIE / 2), DOWN)),
        car((16, 60), "south", police.GREY),
        car((48, 176), "north", police.BROWN),
        car((464, 88), "south", police.GREEN),
        car((496, 210), "north", police.GREY),
        walker((104, 92), "east", 1, police.COAT),
        walker((98, 200), "north", 3, OCHER),
        walker((410, 74), "west", 4, PLUM),
        walker((422, 190), "south", 2, SLATE),
    ]
    return scene_of(size, (-2, 12), (1,), things)


def sealed_north_south(_folder, new):
    """Four wrecks shut a street that runs north to south."""
    size, left, line = (10 * TILE, 10 * TILE), 2 * TILE, 104
    things = [
        (line, lambda s, x=x, kind=kind: new.draw(s, (x, line), SIDE, kind))
        for x, kind in zip(range(left + APART // 2, left + STREET, APART), KINDS, strict=True)
    ]
    things += [
        car((60, 272), "west", police.GREEN),
        car((248, 304), "east", police.GREY),
        walker((86, 40), "north", 1, police.COAT),
        walker((118, 168), "north", 3, OCHER),
        walker((232, 190), "south", 2, PLUM),
        walker((40, 222), "east", 4, SLATE),
    ]
    return scene_of(size, (2,), (6,), things)


def sealed_east_west(_folder, new):
    """The same for a street that runs east to west."""
    size, top, line = (12 * TILE, 8 * TILE), TILE, 88
    things = [
        (y, lambda s, y=y, kind=kind: new.draw(s, (line, y), END, kind))
        for y, kind in zip(range(top + APART // 2, top + STREET, APART), KINDS, strict=True)
    ]
    things += [
        car((304, 70), "south", police.BROWN),
        car((336, 190), "north", police.GREEN),
        walker((152, 62), "west", 1, police.COAT),
        walker((176, 198), "west", 3, OCHER),
        walker((254, 100), "south", 2, PLUM),
        walker((36, 70), "west", 4, SLATE),
    ]
    return scene_of(size, (8,), (1,), things)


def by_day_and_dusk(path, title, scene, stacked):
    gap, head, over = 12, 48, 30
    step = (0, scene.height + over) if stacked else (scene.width + gap, 0)
    size = (2 * gap + scene.width + step[0], head + over + scene.height + step[1] + gap)
    page, pen = titled(size, title)
    for n, (words, light) in enumerate((("By day", lambda s: s.convert("RGB")), ("At dusk", dark))):
        x, y = gap + n * step[0], head + n * step[1]
        kit.writer(22)(pen, (x, y + 2), words)
        page.paste(light(scene), (x, y + over))
    kit.keep(page, path)


def steaming(path, today, new, times=2):
    """The steam: today's stands still, the new one changes from one picture to the other and back."""
    cells, head, gap = ((CRASH, (88, 54)), (DOWN, (48, 96))), 32, 8
    wide = sum(cell[0] * ZOOM * times + gap for _name, cell in cells)
    high = max(cell[1] for _name, cell in cells) * ZOOM * times
    frames = []
    for steam in (0, 1):
        page = Image.new("RGB", (2 * wide + gap, head + high + gap), kit.PAPER)
        pen = ImageDraw.Draw(page)
        x = gap
        for whose in (today, new):
            kit.writer(20)(pen, (x, 5), whose.name)
            for name, cell in cells:
                scene = Image.new("RGBA", (cell[0] * ZOOM, cell[1] * ZOOM), plain.ROAD)
                whose.draw(scene, (cell[0] / 2, cell[1] - 8), name, None, steam)
                large = police.enlarged(scene, times)
                page.paste(large, (x, head + high - large.height))
                x += large.width + gap
        frames.append(page)
    kit.save_clip(path, frames, [STEAM] * 2)


# --------------------------------------------------------------- the numbers ---


def ink(picture):
    """The size of a drawing, from its first to its last pixel that is at least half solid."""
    box = picture.getchannel("A").point([255 * (v > 127) for v in range(256)]).getbbox()
    return [box[2] - box[0], box[3] - box[1]]


def kibibytes(pictures):
    """What pictures take as pixels of four bytes, before the atlas trims them."""
    return [len(pictures), round(sum(made.width * made.height for made in pictures) * 4 / 1024)]


def measured(today, new):
    old = {name: today.picture(name) for name in (CRASH, DOWN, SIDE, END)}
    cars = {name: new.picture(name, None, None) for name in (CRASH, DOWN)}
    wrecks = {f"{name}, {kind}": new.picture(name, kind) for name in (SIDE, END) for kind in KINDS}
    puffs = [Image.open(path) for path in sorted(new.crash.glob("*_steam_?.png"))]
    shadows = {
        folder: [Image.open(folder / "shadow" / f"{name}.png") for name in new.reports[folder]["shadow"]]
        for folder in (new.crash, new.burnt)
    }
    for name, made in (cars | wrecks).items():
        wide = old[name.split(",")[0]].width
        if made.width != wide:
            raise SystemExit(f"{name} is not {wide} wide, the width today's picture gives the game to measure by")
    return {
        "canvas, today": {name: list(made.size) for name, made in old.items()},
        "canvas, new": {name: list(made.size) for name, made in (cars | wrecks).items()},
        "size of the drawing, today": {name: ink(made) for name, made in old.items()},
        "size of the drawing, new": {name: ink(made) for name, made in (cars | wrecks).items()},
        "pictures and KiB": {
            "the crash, today": kibibytes([old[CRASH], old[DOWN]]),
            "the crash, new, without steam": kibibytes(list(cars.values())),
            "its steam": kibibytes(puffs),
            "its long shadows": kibibytes(shadows[new.crash]),
            "a wreck, today": kibibytes([old[SIDE], old[END]]),
            "four wrecks, new": kibibytes(list(wrecks.values())),
            "their long shadows": kibibytes(shadows[new.burnt]),
        },
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--crash", type=Path, required=True, help="what crashed_cars.py wrote")
    parser.add_argument("--burnt", type=Path, required=True, help="what burnt_out_cars.py wrote")
    parser.add_argument("--first", type=Path, required=True, help="what burnt_out_cars.py wrote in the first pass")
    parser.add_argument("--today", type=Path, required=True, help="today's drawings at 1x")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    options = parser.parse_args()
    out = options.out
    out.mkdir(parents=True, exist_ok=True)
    today, new = Today(options.today), Modelled(options.crash, options.burnt)
    first = Modelled(options.crash, options.first, "First pass")

    for file, name, cell, title in (
        ("crash-across-2", CRASH, (84, 54), "The two crashed cars across the picture, today | new"),
        ("crash-down-2", DOWN, (48, 94), "The same down the picture, today | new"),
    ):
        beside(out / f"{file}.png", title, [(cell, [(whose.name, whose, name, None) for whose in (today, new)])])
    side = [
        [("Today", today, SIDE, None)] + [(f"New, {WORDS[kind]}", new, SIDE, kind) for kind in pair]
        for pair in (KINDS[:2], KINDS[2:])
    ]
    beside(
        out / "burnt-side-2.png",
        "The burnt-out cars from the side, today | four new",
        [((54, 44), row) for row in side],
    )
    ends = [("Today", today, END, None)] + [(f"New, {WORDS[kind]}", new, END, kind) for kind in KINDS]
    beside(out / "burnt-end-2.png", "The same four from an end, today | new", [((36, 56), ends)])
    roofs = [
        (
            cell,
            [
                (f"{whose.name}, {WORDS[kind]}", whose, name, kind)
                for kind in ("shut", "rusted")
                for whose in (first, new)
            ],
        )
        for cell, name in (((54, 44), SIDE), ((54, 56), END))
    ]
    beside(out / "burnt-roofs.png", "The two roofs, the first pass | new", roofs, 4)

    words = "shutting a street a block long, at the size on screen"
    made = closed_north_south(options.today, new)
    by_day_and_dusk(out / "crash-street-north-south-2.png", f"The crash {words}", made, False)
    made = closed_east_west(options.today, new)
    by_day_and_dusk(out / "crash-street-east-west-2.png", f"The crash {words}", made, True)
    words = "Four burnt-out cars sealing a street, at the size on screen"
    by_day_and_dusk(out / "burnt-street-north-south-2.png", words, sealed_north_south(options.today, new), False)
    by_day_and_dusk(out / "burnt-street-east-west-2.png", words, sealed_east_west(options.today, new), False)

    title = "The model's render: {} times finer than the game, which never draws this"
    views = ((CRASH, "across"), (DOWN, "down the picture"))
    cells = [(word, new.picture(name, None, 0, "large"), 1) for name, word in views]
    render(out / "render-crash-2.png", title.format("ten"), cells, 2, (82, 86))
    cells = [(WORDS[kind], new.picture(name, kind, 0, "large"), 0) for name in (SIDE, END) for kind in KINDS]
    render(out / "render-burnt-2.png", title.format("ten"), cells, 4, (50, 48))
    steaming(out / "steam-2.webp", today, new)
    (out / "numbers.json").write_text(json.dumps(measured(today, new), indent=1) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
