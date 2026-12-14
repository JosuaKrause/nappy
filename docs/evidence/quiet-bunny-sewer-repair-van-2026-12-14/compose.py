"""Shows the modelled sewer crew's repair van beside today's, beside the two other crews, and on the street.

    uv run python compose.py --renders DIR --today DIR --delivery DIR --out DIR

Run from the repository root. `--renders` holds what `sewer_van.py` wrote, `--today` today's drawings of the three crews
as `tools/svg-preview.sh --scale 1` writes them, `--delivery` the modelled delivery van as `delivery_van.py`
(brisk-toad) wrote it. A scene is put together at two pixels for each pixel of a picture, the size on screen, and
enlarged from there in hard pixels. Only `render.png` and half of `site-alone.png` are finer than the game draws, and
say so.

The van is stood as the game stands it, the middle of its picture's bottom row on its spot
(`EventVehicleLook._draw_stationary_vehicle()`), today's with the contact shadows its drawing has in it and the new one
with its long shadow laid as `CarLook.cast_on()` lays a crowd car's. The street, the cars and the people are drawn by
the police car's and the delivery van's `compose.py` (brisk-toad), run from their own folders. `numbers.json` has what
was measured on the way.
"""

import argparse
import functools
import importlib.util
import json
from pathlib import Path

from PIL import Image, ImageDraw

DELIVERY = Path(__file__).resolve().parent.parent / "brisk-toad-blender-delivery-van-2026-12-14" / "compose.py"
spec = importlib.util.spec_from_file_location("delivery_compose", DELIVERY)
parked = importlib.util.module_from_spec(spec)
spec.loader.exec_module(parked)
police, kit = parked.police, parked.kit
WAYS, TILE, ZOOM = parked.WAYS, parked.TILE, parked.ZOOM

# The game draws a crew side on, its van heading west, or end on from behind.
VIEWS = {"west": "side on", "north": "end on"}
# The last of the daylight (`Palette.LIGHT_DUSK`) under the cast of act I (`Palette._ACT_TINT`).
DUSK = tuple(light * cast for light, cast in zip((0.52, 0.54, 0.74), (1.02, 0.99, 0.93), strict=True))
BODY = 24.0  # the row's one disc (`EventCatalogue._repair_van()`)


class Drawn:
    """One of today's three crews."""

    def __init__(self, folder, crew, name):
        self.folder, self.crew, self.name = folder, crew, name

    @functools.cache
    def picture(self, direction):
        end = "_end" if direction == "north" else ""
        return Image.open(self.folder / f"repair_van_{self.crew}{end}@1x.png").convert("RGBA")

    def shadow(self, scene, at, direction):
        """Its contact shadows are in its picture."""

    def draw(self, scene, at, direction):
        self.shadow(scene, at, direction)
        made = self.picture(direction)
        kit.stand(scene, made, at, (made.width / 2, made.height))


class Modelled(Drawn):
    """The Blender van with its site, or the site alone."""

    def __init__(self, folder, stem, name):
        super().__init__(folder, stem, name)
        self.report = json.loads((folder / "report.json").read_text())

    @functools.cache
    def picture(self, direction):
        return Image.open(self.folder / f"{self.crew}_{direction}.png").convert("RGBA")

    @functools.cache
    def cast(self, direction):
        return Image.open(self.folder / "shadow" / f"{self.crew}_{direction}.png").convert("RGBA")

    def shadow(self, scene, at, direction):
        anchor = self.report["shadow"]["anchor"]
        police.shade(scene, self.cast(direction), (at[0] - anchor[0], at[1] - anchor[1]))

    def fine(self, direction, times):
        made = Image.open(self.folder / "large" / f"{self.crew}_{direction}.png").convert("RGBa")
        return made.resize((made.width * times // 16, made.height * times // 16), kit.MEAN).convert("RGBA")


def titled(size, title, *lines):
    """A page with its title and the lines under it, and the pen it is drawn with."""
    page = Image.new("RGB", size, kit.PAPER)
    pen = ImageDraw.Draw(page)
    kit.writer(28)(pen, (12, 8), title)
    for n, words in enumerate(lines):
        kit.writer(18, kit.SOFT)(pen, (12, 46 + 23 * n), words)
    return page, pen


def standing(van, direction, cell):
    scene = police.ground(cell, lambda _x, _y: "sidewalk", plain=True)
    van.draw(scene, (cell[0] / 2, cell[1] - 4), direction)
    return scene


def beside(path, title, notes, cells, times):
    """Pictures enlarged and, under each, the same at the size on screen. A cell is (words, van, direction)."""
    cell, gap, head, over = (58, 60), 8, 44 + 23 * len(notes) + 12, 30
    wide, high, small = cell[0] * ZOOM * times, cell[1] * ZOOM * times, cell[1] * ZOOM
    page, pen = titled((len(cells) * (wide + gap) + gap, head + over + high + small + 2 * gap), title, *notes)
    for column, (words, van, direction) in enumerate(cells):
        x = gap + column * (wide + gap)
        kit.writer(20)(pen, (x, head + 2), words)
        scene = standing(van, direction, cell)
        page.paste(police.enlarged(scene, times), (x, head + over))
        page.paste(scene.convert("RGB"), (x + (wide - scene.width) // 2, head + over + high + 4))
    kit.keep(page, path)


def crews(path, new, cable, power):
    """The three crews of the one row, the sewer crew new and the two others as they are today."""
    cell, times, gap, head = (58, 60), 4, 8, 104
    wide, high = cell[0] * ZOOM * times, cell[1] * ZOOM * times
    names = ("Sewer crew, new", "Cable crew, today's", "Power crew, today's")
    page, pen = titled(
        (3 * (wide + gap) + gap, head + 2 * (high + gap)),
        "The three crews are one event: the new sewer crew beside today's cable and power crews",
        "Eight times the game's size, in its own pixels. The other two are still the flat drawings.",
    )
    for column, (name, van) in enumerate(zip(names, (new, cable, power), strict=True)):
        x = gap + column * (wide + gap)
        kit.writer(20)(pen, (x, 78), name)
        for row, direction in enumerate(VIEWS):
            page.paste(police.enlarged(standing(van, direction, cell), times), (x, head + row * (high + gap)))
    kit.keep(page, path)


def dark(scene):
    """A scene in the light of dusk: every color times the light, as `CanvasModulate` does it."""
    bands = [
        band.point([round(v * share) for v in range(256)])
        for band, share in zip(scene.convert("RGB").split(), DUSK, strict=True)
    ]
    return Image.merge("RGB", bands)


def street(path, new, today, others, delivery):
    """A street from west to east and one from north to south at the size on screen: the new van by day and at dusk, and
    today's by day. Its spot is the middle of the sidewalk's tile at the curb."""
    along, across, gap, over, head = (12 * TILE, 7 * TILE), (6 * TILE, 7 * TILE), 12, 30, 78

    def flat(_x, y):
        names = ("sidewalk", "sidewalk", "sidewalk_kerb_s", "road_line_s", "road_line_n", "sidewalk_kerb_n", "sidewalk")
        return names[y]

    def upright(x, _y):
        return ("sidewalk", "sidewalk_kerb_e", "road_line_e", "road_line_w", "sidewalk_kerb_w", "sidewalk")[x]

    high = along[1] * ZOOM
    page, pen = titled(
        ((along[0] + across[0]) * ZOOM + 3 * gap, head + 3 * (over + high) + gap),
        "On the street among the modelled cars, the modelled delivery van and walkers",
        "At the size on screen. The white van is the cable crew as it is today.",
    )
    walk = parked.passer_by

    def scenes(van):
        here = [
            (48, lambda s: walk(s, (196, 41), "east", 1, police.COAT)),
            (80, lambda s: van.draw(s, (112, 80), "west")),
            (79, lambda s: delivery.draw(s, (268, 80), "east")),
            (66, lambda s: walk(s, (160, 59), "west", 5, "7a6a52")),
            (122, lambda s: police.crowd_car(s, (80, 112), "west", police.GREEN)),
            (123, lambda s: police.crowd_car(s, (216, 112), "west", police.GREY)),
            (158, lambda s: police.crowd_car(s, (106, 144), "east", police.BROWN)),
            (176, lambda s: van.draw(s, (190, 176), "west")),
            (177, lambda s: others[0].draw(s, (316, 176), "west")),
            (216, lambda s: walk(s, (120, 209), "east", 3, police.COAT)),
        ]
        there = [
            (104, lambda s: van.draw(s, (48, 104), "north")),
            (60, lambda s: police.crowd_car(s, (112, 34), "north", police.BROWN)),
            (184, lambda s: police.crowd_car(s, (80, 158), "south", police.GREY)),
            (176, lambda s: others[0].draw(s, (144, 176), "north")),
            (70, lambda s: walk(s, (184, 63), "north", 4, "7a6a52")),
            (180, lambda s: walk(s, (14, 173), "north", 2, police.COAT)),
        ]
        for size, names, things in ((along, flat, here), (across, upright, there)):
            scene = police.ground(size, names)
            for _down, draw in sorted(things, key=lambda one: one[0]):
                draw(scene)
            yield scene

    rows = (("New, by day", new, None), ("New, at dusk", new, dark), ("Today's, by day", today, None))
    for row, (words, van, light) in enumerate(rows):
        x, y = gap, head + row * (over + high)
        kit.writer(22)(pen, (x, y + 2), words)
        for scene in scenes(van):
            page.paste(light(scene) if light else scene.convert("RGB"), (x, y + over))
            x += scene.width + gap
    kit.keep(page, path)


def render(path, van):
    """The model's own render, finer than anything the game draws."""
    fine, cell = 10, (64, 62)
    page, pen = titled(
        (4 * cell[0] * fine + 24, 50 + 2 * (cell[1] * fine + 30)),
        "The model's render: ten times finer than the game, which never draws this",
    )
    words = {"west": "west: the game's side picture", "north": "north: the game's end picture"}
    order = ("west", "north", "north-west", "south-west", "east", "south", "north-east", "south-east")
    for n, direction in enumerate(order):
        made = van.fine(direction, fine)
        scene = Image.new("RGBA", (cell[0] * fine, cell[1] * fine), "#9f8d78")
        kit.lay(scene, made, ((scene.width - made.width) // 2, scene.height - fine - made.height))
        x, y = 12 + n % 4 * scene.width, 46 + n // 4 * (scene.height + 30)
        kit.writer(18)(pen, (x + scene.width // 2, y + 4), words.get(direction, direction), "ma")
        page.paste(scene.convert("RGB"), (x, y + 28))
    kit.keep(page, path)


def alone(path, site):
    """The site with no van, finer than the game draws and in the game's own pixels."""
    cell, times, gap, head = (54, 46), 10, 8, 104
    wide, high = cell[0] * times, cell[1] * times
    page, pen = titled(
        (4 * (wide + gap) + gap, head + high + gap),
        "The site alone, as any of the three crews' vans can take it",
        "Two directions, each in the game's own pixels and, at its right, finer than the game draws.",
    )
    for n, direction in enumerate(VIEWS):
        scene = standing(site, direction, cell).resize((wide, high), kit.HARD).convert("RGB")
        fine = Image.new("RGBA", (wide, high), "#9f8d78")
        made = site.fine(direction, times)
        kit.lay(fine, made, ((wide - made.width) // 2, high - 4 * times - made.height))
        for side, picture in enumerate((scene, fine.convert("RGB"))):
            x = gap + (2 * n + side) * (wide + gap)
            kit.writer(20)(pen, (x, 78), f"{VIEWS[direction]}{', the render' if side else ''}")
            page.paste(picture, (x, head))
    kit.keep(page, path)


def ink(picture):
    """The size of a drawing, from its first to its last pixel that is at least half solid."""
    box = picture.getchannel("A").point([255 * (v > 127) for v in range(256)]).getbbox()
    return [box[2] - box[0], box[3] - box[1]]


def shared(shadows):
    """The shadows cut to the one canvas that holds them, since the script's holds six that the game never shows."""
    boxes = [made.getbbox() for made in shadows]
    box = (*(min(one[n] for one in boxes) for n in (0, 1)), *(max(one[n] for one in boxes) for n in (2, 3)))
    return [made.crop(box) for made in shadows]


def kibibytes(pictures):
    """What pictures take as pixels of four bytes, before the atlas trims them."""
    return round(sum(made.width * made.height for made in pictures) * 4 / 1024, 1)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--renders", type=Path, required=True, help="what sewer_van.py wrote")
    parser.add_argument("--today", type=Path, required=True, help="today's drawings at 1x")
    parser.add_argument("--delivery", type=Path, required=True, help="the modelled delivery van's pictures")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    options = parser.parse_args()
    out = options.out
    out.mkdir(parents=True, exist_ok=True)
    today, cable, power = (
        Drawn(options.today, crew, name) for crew, name in (("sewer", "Today"), ("cable", "Cable"), ("power", "Power"))
    )
    new = Modelled(options.renders / "van", "sewer_van", "New")
    site = Modelled(options.renders / "site", "work_site", "Site")
    cells = [(f"{van.name}, {words}", van, way) for way, words in VIEWS.items() for van in (today, new)]
    under = "Ten times the game's size, in its own pixels, and under each at the size on screen."
    beside(out / "today-and-new.png", "The sewer crew's repair van, today | new", [under], cells, 5)
    crews(out / "three-crews.png", new, cable, power)
    street(out / "street.png", new, today, (cable, power), parked.Modelled(options.delivery))
    render(out / "render.png", new)
    alone(out / "site-alone.png", site)
    old, made = ([van.picture(way) for way in VIEWS] for van in (today, new))
    numbers = {
        "size of the drawing, today": {way: ink(today.picture(way)) for way in VIEWS},
        "size of the drawing, new": {way: ink(new.picture(way)) for way in VIEWS},
        "canvas, new": {way: list(new.picture(way).size) for way in VIEWS},
        "where it meets the ground, from its spot": {way: new.report["ground"][way] for way in VIEWS},
        "pictures and KiB": {
            "today": [2, kibibytes(old)],
            "new": [2, kibibytes(made)],
            "new, long shadows": [2, kibibytes(shared([new.cast(way) for way in VIEWS]))],
        },
    }
    (out / "numbers.json").write_text(json.dumps(numbers, indent=1) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
