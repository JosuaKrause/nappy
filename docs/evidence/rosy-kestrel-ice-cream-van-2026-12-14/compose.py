"""Shows the modelled ice cream truck beside today's drawing and among the modelled cars.

    uv run python compose.py --renders DIR --today DIR --plain DIR --boxy DIR --out DIR

Run from the repository root. `--renders` holds what `ice_cream_van.py` wrote, `--today` today's drawings as
`tools/svg-preview.sh --scale 1` writes them, `--plain` and `--boxy` the two delivery vehicles as their own scripts
wrote them (the README says how). A scene is put together at two pixels for each pixel of a picture, the size on
screen, and enlarged from there in hard pixels. Only `render.png` is finer than the game draws, and says so.

The truck is stood and shaded as the game stands the delivery van (`EventLook._draw_eight_view()`), today's with its two
ovals (`GroundShape.paired_shadow_ovals()`) and the new one with its long shadow laid as a crowd car's. The streets, the
cars and the people are drawn by the `compose.py` of the boxy delivery truck, the delivery van and the police car
(brisk-toad), run from their own folders. `numbers.json` has what was measured on the way.
"""

import argparse
import functools
import importlib.util
import json
from pathlib import Path

from PIL import Image

BOXY = Path(__file__).resolve().parent.parent / "brisk-toad-boxy-delivery-truck-2026-12-14" / "compose.py"
spec = importlib.util.spec_from_file_location("boxy_compose", BOXY)
boxy = importlib.util.module_from_spec(spec)
spec.loader.exec_module(boxy)
plain, police, kit, titled = boxy.plain, boxy.police, boxy.kit, boxy.titled
WAYS, VIEWS, TILE, ZOOM = plain.WAYS, plain.VIEWS, plain.TILE, plain.ZOOM

# How far from its middle today's van casts each of its two ovals, and how far an oval reaches to either side: 0.6 of
# its body's 24 pixels (`EventCatalogue._ice_cream_van()`, `GroundShape.POINT_WHEEL_SHARE`).
police.SPINE = police.ROUND = 24.0 * 0.6
# The last of the daylight (`Palette.LIGHT_DUSK`) under the cast of act I (`Palette._ACT_TINT`), when the van comes.
DUSK = tuple(light * cast for light, cast in zip((0.52, 0.54, 0.74), (1.02, 0.99, 0.93), strict=True))
SIZES = "Ten times the game's size, in its own pixels, and under each at the size on screen."


class Today(plain.Today):
    """Today's drawings, all of them facing east and mirrored for the west."""

    @functools.cache
    def picture(self, direction, wheels=False):
        view, mirrored = VIEWS[direction]
        if wheels:  # this van has none of their own
            return Image.new("RGBA", self.picture(direction).size)
        name = "ice_cream_van" + ("" if view == "side" else f"_{view}")
        made = Image.open(self.folder / f"{name}@1x.png").convert("RGBA")
        return made.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if mirrored else made


class Truck(boxy.Modelled):
    """One version of the Blender truck. A seller changes nothing of its shadow, so all cast the one without."""

    def __init__(self, renders, version, name):
        super().__init__(renders / "without", "ice_cream_van", name)
        self.version = renders / version

    @functools.cache
    def picture(self, direction, wheels=False):
        made = Image.open(self.version / f"ice_cream_van_{direction}.png").convert("RGBA")
        return Image.new("RGBA", made.size) if wheels else made


def beside(path, title, notes, rows, times=5):
    """Pictures ten times the game's size and, under each, at the size on screen. A row is a list of (words, van,
    direction)."""
    cell, gap, head, over = (62, 66), 8, 46 + 20 * len(notes), 28
    wide, high, small = cell[0] * ZOOM * times, cell[1] * ZOOM * times, cell[1] * ZOOM
    tall = over + high + small + 2 * gap
    page, pen = titled((len(rows[0]) * (wide + gap) + gap, head + len(rows) * tall), title, notes)
    for row, cells in enumerate(rows):
        for column, (words, van, direction) in enumerate(cells):
            x, y = gap + column * (wide + gap), head + row * tall
            kit.writer(21)(pen, (x, y + 2), words)
            scene = police.ground(cell, lambda _x, _y: "sidewalk", plain=True)
            van.draw(scene, (cell[0] / 2 + 1, cell[1] - 6 + van.empty(direction)), direction)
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


def street(path, vans, parked, box):
    """A street from west to east and one from north to south, where the van still heads east, at the size on screen,
    by day and at dusk: the ice cream truck at the curb among the two delivery vehicles, the cars and the people."""
    along, across, gap, head, over = (13 * TILE, 6 * TILE), (6 * TILE, 6 * TILE), 10, 44, 28
    high = along[1] * ZOOM
    page, pen = titled(
        ((along[0] + across[0]) * ZOOM + 3 * gap, head + 2 * len(vans) * (high + over) + gap),
        "Parked at the curb where the game parks it, at the size on screen",
    )

    def flat(_x, y):
        return ("sidewalk", "sidewalk_kerb_s", "road_line_s", "road_line_n", "sidewalk_kerb_n", "sidewalk")[y]

    def upright(x, _y):
        return ("sidewalk", "sidewalk_kerb_e", "road_line_e", "road_line_w", "sidewalk_kerb_w", "sidewalk")[x]

    walk, brown = plain.passer_by, "7a6a52"

    def scenes(van):
        here = [
            (41, lambda s: walk(s, (70, 34), "east", 1, police.COAT)),
            (48, lambda s: van.draw(s, (132, 48), "east")),
            (47, lambda s: parked.draw(s, (264, 47), "east")),
            (92, lambda s: police.crowd_car(s, (60, 80), "west", police.GREEN)),
            (93, lambda s: police.crowd_car(s, (330, 80), "west", police.GREY)),
            (125, lambda s: police.crowd_car(s, (196, 112), "east", police.BROWN)),
            (144, lambda s: van.draw(s, (326, 144), "east")),
            (146, lambda s: box.draw(s, (84, 146), "east")),
            (170, lambda s: walk(s, (384, 163), "west", 3, brown)),
            (180, lambda s: kit.Mother().draw(s, (214, 172), 20.0)),
        ]
        there = [
            (60, lambda s: police.crowd_car(s, (112, 40), "north", police.BROWN)),
            (84, lambda s: van.draw(s, (48, 84), "east")),
            (100, lambda s: walk(s, (182, 95), "north", 4, brown)),
            (126, lambda s: walk(s, (9, 120), "south", 2, police.COAT)),
            (150, lambda s: van.draw(s, (144, 150), "east")),
            (170, lambda s: police.crowd_car(s, (80, 142), "south", police.GREY)),
        ]
        for size, names, things in ((along, flat, here), (across, upright, there)):
            scene = police.ground(size, names)
            for _down, draw in sorted(things, key=lambda one: one[0]):
                draw(scene)
            yield scene

    lights = (("by day", lambda scene: scene.convert("RGB")), ("at dusk", dark))
    rows = [(van, words, light) for words, light in lights for van in vans]
    for row, (van, words, light) in enumerate(rows):
        x, y = gap, head + row * (high + over)
        kit.writer(19)(pen, (x, y + 3), f"{van.name}, {words}")
        for scene in scenes(van):
            page.paste(light(scene), (x, y + over))
            x += scene.width + gap
    kit.keep(page, path)


def render(path, rows):
    """The model's own render, finer than anything the game draws. A cell is (words, truck, direction)."""
    fine, cell = 8, (58, 62)
    page, pen = titled(
        (4 * cell[0] * fine + 24, 46 + len(rows) * (cell[1] * fine + 30)),
        "The model's render: eight times finer than the game, which never draws this",
    )
    for row, cells in enumerate(rows):
        for column, (words, van, direction) in enumerate(cells):
            made = Image.open(van.version / "large" / f"ice_cream_van_{direction}.png").convert("RGBa")
            made = made.resize((made.width * fine // 16, made.height * fine // 16), kit.MEAN).convert("RGBA")
            scene = Image.new("RGBA", (cell[0] * fine, cell[1] * fine), plain.ROAD)
            foot = (cell[1] - 2 + van.empty(direction)) * fine
            kit.lay(scene, made, ((scene.width - made.width) // 2, foot - made.height))
            x, y = 12 + column * scene.width, 42 + row * (scene.height + 30)
            kit.writer(18)(pen, (x + scene.width // 2, y + 4), words, "ma")
            page.paste(scene.convert("RGB"), (x, y + 28))
    kit.keep(page, path)


def outlines(path, today, new):
    """The bare shape of either, today's light over the new one's dark, and where only one of them is."""
    cell, times, gap = (62, 60), 6, 8
    wide, high = cell[0] * times, cell[1] * times
    page, pen = titled(
        (4 * (wide + gap) + gap, 72 + 2 * (high + 30)),
        "The two outlines, standing on one spot",
        ["Gray: both. Yellow: today's alone. Blue: the new one's alone."],
    )
    for n, direction in enumerate((*police.STRAIGHT, *police.ASLANT)):
        masks = []
        for van in (today, new):
            mask = Image.new("L", cell)
            made = van.picture(direction).getchannel("A").point([255 * (v > 127) for v in range(256)])
            mask.paste(made, ((cell[0] - made.width) // 2, cell[1] - 3 + van.empty(direction) - made.height))
            masks.append(mask)
        scene = Image.new("RGB", cell, "#3d3a3f")
        scene.paste("#e0b64a", (0, 0), masks[0])
        scene.paste("#5f9fc0", (0, 0), masks[1])
        both = Image.composite(masks[0], Image.new("L", cell), masks[1])
        scene.paste("#8d8a88", (0, 0), both)
        x, y = gap + n % 4 * (wide + gap), 70 + n // 4 * (high + 30)
        kit.writer(19)(pen, (x, y + 2), direction)
        page.paste(scene.resize((wide, high), plain.HARD), (x, y + 26))
    kit.keep(page, path)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--renders", type=Path, required=True, help="what ice_cream_van.py wrote")
    parser.add_argument("--today", type=Path, required=True, help="today's drawings at 1x")
    parser.add_argument("--plain", type=Path, required=True, help="the plain delivery van's pictures")
    parser.add_argument("--boxy", type=Path, required=True, help="the boxy delivery truck's pictures")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    options = parser.parse_args()
    out, renders = options.out, options.renders
    out.mkdir(parents=True, exist_ok=True)
    today = Today(options.today)
    new = Truck(renders, "without", "New")
    seller = Truck(renders, "seller", "New, with a seller")
    white = Truck(renders, "white", "White with a blue band")
    for name, group in (("straight", police.STRAIGHT), ("aslant", police.ASLANT)):
        pairs = [[(f"{van.name}, {way}", van, way) for van in (today, new)] for way in group]
        rows = [pairs[0] + pairs[1], pairs[2] + pairs[3]]
        beside(out / f"today-and-new-{name}.png", "The ice cream van, today | new", [SIZES], rows)
    ways = ("east", "south-east")
    cells = [(f"A, nobody at the window, {way}", new, way) for way in ways]
    cells += [(f"B, a seller at the window, {way}", seller, way) for way in ways]
    beside(out / "seller.png", "With nobody at the window, and with a seller", [SIZES], [cells])
    cells = [(f"A, today's colors, {way}", new, way) for way in ways]
    cells += [(f"B, the photo's white and blue, {way}", white, way) for way in ways]
    beside(out / "colors.png", "In today's colors, and in the real truck's", [SIZES], [cells])
    parked = boxy.Modelled(options.plain, "delivery_van", "the delivery van")
    box = boxy.Modelled(options.boxy, "boxy_truck", "the boxy delivery truck")
    street(out / "street.png", [new, today], parked, box)
    rows = [[(way, new, way) for way in group] for group in (police.STRAIGHT, police.ASLANT)]
    rows.append([(f"{way}, with a seller", seller, way) for way in ways])
    rows[-1] += [(f"{way}, in the photo's colors", white, way) for way in ways]
    render(out / "render.png", rows)
    outlines(out / "outlines.png", today, new)
    canvas = new.report["shadow"]["canvas"]
    numbers = {
        "size of the drawing, today": police.measured(today),
        "size of the drawing, new": police.measured(new),
        "size of the drawing, beside it": {van.name: police.measured(van)["east"] for van in (parked, box)},
        "canvas": {way: list(new.picture(way).size) for way in WAYS},
        "pixels a mirrored picture would get wrong": police.mirrored(new),
        "KiB of pixels": {
            "today, five pictures": plain.memory(today, ("east", "south", "north", "south-east", "north-east")),
            "new, eight pictures": plain.memory(new, WAYS),
            "new, five pictures": plain.memory(new, ("east", "south", "north", "south-east", "north-east")),
            "new, the one view in play": plain.memory(new, ("east",)),
            "the eight shadows": round(8 * canvas[0] * canvas[1] * 4 / 1024),
            "one shadow": round(canvas[0] * canvas[1] * 4 / 1024),
        },
    }
    (out / "numbers.json").write_text(json.dumps(numbers, indent=1) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
