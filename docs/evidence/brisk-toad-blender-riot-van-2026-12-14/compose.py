"""Shows the modelled riot van beside today's, and on a street among the vehicles it has to be told from.

    uv run python compose.py --renders DIR --today DIR --plain DIR --boxy DIR --unmarked DIR --police DIR \
        --footprints FILE --out DIR

Run from the repository root. `--renders` holds what `riot_van.py` wrote, `--today` today's drawings as
`tools/svg-preview.sh --scale 1` writes them, and the next four what the scripts of the plain delivery van, the boxy
delivery truck, the unmarked van and the police car wrote (the README says which). `--footprints` is what
`footprint.py` of the boxy truck measured on this van. A scene is put together at two pixels for each pixel of a
picture, the size on screen, and enlarged from there in hard pixels. Only `render.png` is finer than the game draws, and
says so.

The van is stood as the game stands it, with the bottom of its picture on its spot (`EventLook._draw_eight_view()`),
today's with its two ovals (`EventVehicleLook._wheel_shape()`) and the new one with its long shadow laid as
`CarLook.cast_on()` lays a crowd car's. The street, the cars, the people, the light of dusk and the pages are those of
the unmarked van's `compose.py` (brisk-toad) and of the scripts that one runs. `numbers.json` has what was measured.
"""

import argparse
import functools
import importlib.util
import json
from pathlib import Path

from PIL import Image

UNMARKED = Path(__file__).resolve().parent.parent / "brisk-toad-blender-unmarked-van-2026-12-14" / "compose.py"
spec = importlib.util.spec_from_file_location("unmarked_compose", UNMARKED)
base = importlib.util.module_from_spec(spec)
spec.loader.exec_module(base)
plain, police, kit = base.plain, base.police, base.kit
WAYS, TILE, ZOOM = base.WAYS, base.TILE, base.ZOOM

# How far from its middle today's van casts each of its two ovals, and how far one reaches: 0.6
# (`GroundShape.POINT_WHEEL_SHARE`) of a body of 0.9 (`SCENE_BODY_SHARE`) of half the 54 pixels its side is drawn.
WHEELS = 54.0 / 2.0 * 0.9 * 0.6
SEEN = ("east", "south", "north", "south-east", "north-east")  # the pictures today's eight directions come from


class Today(base.Today):
    """Today's drawings: the side is drawn facing west, the others facing east, and each is mirrored for the rest."""

    @functools.cache
    def part(self, direction, state, wheels, step=0):
        view, mirrored = base.VIEWS[direction]
        name = "riot_van" + ("" if view == "side" else f"_{view}") + ("_wheels" if wheels else "")
        made = Image.open(self.folder / f"{name}@1x.png").convert("RGBA")
        return made.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if mirrored != (view == "side") else made

    def draw(self, scene, at, direction, state="shut"):
        """The van parked with its tires on the line through `at`."""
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
    """The Blender van, by the folders of its states."""

    name = "New"

    def __init__(self, folder):
        super().__init__(folder)
        self.report = json.loads((folder / "shut" / "report.json").read_text())

    def state(self, direction, state):
        return base.OPEN[direction] if state == "open" else state

    @functools.cache
    def part(self, direction, state, wheels, step=0):
        kind = "wheels" if wheels else "body"
        path = self.folder / self.state(direction, state) / f"riot_van_{direction}_{kind}.png"
        return Image.open(path).convert("RGBA")

    def empty(self, direction):
        return self.report["empty rows"][direction]

    def cast(self, direction, state="shut"):
        path = self.folder / self.state(direction, state) / "shadow" / f"riot_van_{direction}.png"
        return Image.open(path).convert("RGBA")

    def shadow(self, scene, at, direction):
        anchor = self.report["shadow"]["anchor"]
        police.shade(scene, self.cast(direction), (at[0] - anchor[0], at[1] - anchor[1]))


# ---------------------------------------------------------------- the stills ---


def beside(path, title, notes, rows, times=5):
    """Pictures ten times the game's size and, under each, at the size on screen. A row is a list of (words, van,
    direction, state). They stand on the sidewalk, as the raid parks them."""
    cell, gap, head, over = (64, 60), 8, 44 + 23 * len(notes) + 12, 30
    wide, high, small = cell[0] * ZOOM * times, cell[1] * ZOOM * times, cell[1] * ZOOM
    tall = over + high + small + 2 * gap
    page, pen = base.titled((len(rows[0]) * (wide + gap) + gap, head + len(rows) * tall), title, *notes)
    for row, cells in enumerate(rows):
        for column, (words, van, direction, state) in enumerate(cells):
            x, y = gap + column * (wide + gap), head + row * tall
            kit.writer(22)(pen, (x, y + 2), words)
            scene = police.ground(cell, lambda _x, _y: "sidewalk", plain=True)
            van.draw(scene, (cell[0] / 2, cell[1] - 5), direction, state)
            page.paste(police.enlarged(scene, times), (x, y + over))
            page.paste(scene.convert("RGB"), (x + (wide - scene.width) // 2, y + over + high + 4))
    kit.keep(page, path)


def street(path, new, today, others):
    """The raid on a street from west to east and, beside it, on one from north to south, where the van still heads
    east; by day and at dusk, and once more with today's van. At the right the vehicles by their shapes alone."""
    along, across, shapes = (14 * TILE, 6 * TILE), (6 * TILE, 6 * TILE), (5 * TILE, 6 * TILE)
    gap, head, over, high = 12, 78, 30, 6 * TILE * ZOOM
    page, pen = base.titled(
        ((along[0] + across[0] + shapes[0]) * ZOOM + 4 * gap, head + 3 * (over + high) + gap),
        "The raid on a street: the two riot vans on the near sidewalk, as day 10 parks them across from her door",
        "At the size on screen. Far sidewalk: the two delivery vehicles. Road: the police car, the unmarked van.",
    )

    def flat(_x, y):
        return ("sidewalk", "sidewalk_kerb_s", "road_line_s", "road_line_n", "sidewalk_kerb_n", "sidewalk")[y]

    def upright(x, _y):
        return ("sidewalk", "sidewalk_kerb_e", "road_line_e", "road_line_w", "sidewalk_kerb_w", "sidewalk")[x]

    def scene(size, names, things):
        made = police.ground(size, names)
        for _foot, draw in sorted(things, key=lambda one: one[0]):
            draw(made)
        return made

    def long_street(van):
        # The near sidewalk's first tile from the road, and six tiles from one van to the other (`_plan_the_raid()`).
        line, left, right = 4.5 * TILE, 4.0 * TILE, 10.0 * TILE
        things = [
            (40, lambda s: plain.passer_by(s, (30, 34), "east", 1, police.COAT)),
            (48, lambda s: others["delivery van"].draw(s, (112, 48), "east")),
            (47, lambda s: others["boxy truck"].draw(s, (262, 48), "east")),
            (93, lambda s: others["unmarked van"].draw(s, (186, 78), "west")),
            (94, lambda s: police.crowd_car(s, (372, 78), "west", police.GREEN)),
            (122, lambda s: others["police car"].draw(s, (222, 108), "east")),
            (123, lambda s: police.crowd_car(s, (52, 108), "east", police.BROWN)),
            (line, lambda s: van.draw(s, (left, line), "east")),
            (line + 1, lambda s: van.draw(s, (right, line), "east")),
            (166, lambda s: plain.passer_by(s, (222, 160), "west", 3, "7a6a52")),
            (182, lambda s: plain.passer_by(s, (410, 176), "east", 5, police.COAT)),
        ]
        return scene(along, flat, things)

    def avenue(van):
        things = [
            (60, lambda s: police.crowd_car(s, (112, 30), "north", police.GREY)),
            (70, lambda s: others["police car"].draw(s, (80, 46), "south")),
            (80, lambda s: others["delivery van"].draw(s, (146, 88), "east")),
            (112, lambda s: van.draw(s, (48, 112), "east")),
            (140, lambda s: plain.passer_by(s, (176, 136), "north", 4, "7a6a52")),
            (160, lambda s: others["unmarked van"].draw(s, (112, 138), "north")),
            (172, lambda s: plain.passer_by(s, (20, 166), "south", 2, police.COAT)),
        ]
        return scene(across, upright, things)

    def bare(van):
        made = Image.new("RGBA", (shapes[0] * ZOOM, high), "#b9ada0")
        for row, (_name, one) in enumerate((("riot van", van), *others.items())):
            picture = police.whole(one, "east") if isinstance(one, police.Modelled) else one.whole("east")
            shape = Image.new("RGBA", picture.size, kit.INK)
            shape.putalpha(picture.getchannel("A"))
            spot = (40 + row % 2 * 76, 52 + row // 2 * 62)
            kit.stand(made, shape, spot, (shape.width / 2, shape.height))
        return made

    rows = (
        ("New, by day", new, lambda s: s.convert("RGB")),
        ("New, at dusk", new, base.dark),
        ("Today's van, by day", today, lambda s: s.convert("RGB")),
    )
    for row, (words, van, light) in enumerate(rows):
        x, y = gap, head + row * (over + high)
        kit.writer(22)(pen, (x, y + 2), words)
        for n, made in enumerate((long_street(van), avenue(van), bare(van))):
            page.paste(light(made), (x, y + over))
            if n == 2:
                for spot, name in enumerate(("riot van", *others)):
                    at = (x + (40 + spot % 2 * 76) * ZOOM, y + over + (54 + spot // 2 * 62) * ZOOM)
                    kit.writer(16, kit.PAPER if light is base.dark else kit.INK)(pen, at, name, "ma")
            x += made.width + gap
    kit.keep(page, path)


def parts(path, van):
    """The pictures the game would hold: the body and the wheels apart, put together, and its long shadow."""
    cell, times, side, over = (72, 66), 3, 130, 84
    page, pen = base.titled(
        (side + 8 * cell[0] * times + 12, over + 4 * (cell[1] * times + 6)),
        "The new van's pictures, three times enlarged",
    )
    for column, direction in enumerate(WAYS):
        kit.writer(18)(pen, (side + (column + 0.5) * cell[0] * times, 54), direction, "ma")
    for row, words in enumerate(("the body", "the wheels", "the two\ntogether", "the shadow")):
        strip = Image.new("RGBA", (8 * cell[0], cell[1]), "#9f8d78")
        for column, direction in enumerate(WAYS):
            if row == 3:
                anchor, made = van.report["shadow"]["anchor"], van.cast(direction)
                at = (column * cell[0] + cell[0] // 2 - anchor[0], cell[1] - 18 - anchor[1])
                shade = Image.new("RGBA", made.size, kit.SHADOW[:3])
                shade.putalpha(made.getchannel("A").point([round(v * 0.5) for v in range(256)]))
                kit.lay(strip, shade, tuple(round(v) for v in at))
                continue
            made = van.whole(direction) if row == 2 else van.part(direction, "shut", row == 1)
            foot = cell[1] - 2 + van.empty(direction)
            kit.lay(strip, made, (column * cell[0] + (cell[0] - made.width) // 2, foot - made.height))
        y = over - 6 + row * (cell[1] * times + 6)
        kit.writer(18)(pen, (14, y + cell[1] * times // 2), words, "lm")
        page.paste(police.enlarged(strip, times), (side, y))
    kit.keep(page, path)


def render(path, van):
    """The model's own render, finer than anything the game draws."""
    fine, cell = 8, (60, 56)
    shown = [("shut", way) for way in WAYS]
    shown += [("open", way) for way in ("east", "south-east", "north-east", "south-west")]
    page, pen = base.titled(
        (4 * cell[0] * fine + 24, 50 + 3 * (cell[1] * fine + 30)),
        "The model's render: eight times finer than the game, which never draws this",
    )
    for n, (state, direction) in enumerate(shown):
        made = Image.open(van.folder / van.state(direction, state) / "large" / f"riot_van_{direction}.png")
        made = made.convert("RGBa")
        made = made.resize((made.width * fine // 16, made.height * fine // 16), kit.MEAN).convert("RGBA")
        scene = Image.new("RGBA", (cell[0] * fine, cell[1] * fine), "#9f8d78")
        foot = (cell[1] - 2 + van.empty(direction)) * fine
        kit.lay(scene, made, ((scene.width - made.width) // 2, foot - made.height))
        x, y = 12 + n % 4 * scene.width, 46 + n // 4 * (scene.height + 30)
        kit.writer(18)(
            pen, (x + scene.width // 2, y + 4), direction + (", a door open" if state == "open" else ""), "ma"
        )
        page.paste(scene.convert("RGB"), (x, y + 28))
    kit.keep(page, path)


# --------------------------------------------------------------- the numbers ---


def ground(path):
    """What the van covers on the ground, from `footprint.py`: its length, its width, and how high it is."""
    van = json.loads(path.read_text())["vehicles"]["riot_van"]
    back, front, right, left = van["rear, front, right, left"]
    return {"long": round(front - back, 1), "wide": round(left - right, 1), "high": van["height"]}


def measured(today, new, others):
    old = [today.part(way, "shut", wheels) for way in SEEN for wheels in (False, True)]
    opened = {way: new.part(way, "open", False) for way in WAYS}
    west = (("west", "east"), ("south-west", "south-east"), ("north-west", "north-east"))
    sizes = {
        name: base.ink(police.whole(van, "east") if isinstance(van, police.Modelled) else van.whole("east"))
        for name, van in others.items()
    }
    return {
        "size of the drawing, today": {way: base.ink(today.whole(way)) for way in WAYS},
        "size of the drawing, new": {way: base.ink(new.whole(way)) for way in WAYS},
        "size of the drawing, the others heading east": sizes,
        "canvas": {way: list(new.part(way, "shut", False).size) for way in WAYS},
        "pixels a mirrored picture would get wrong": {
            one: base.differs(new.whole(one), new.whole(two).transpose(Image.Transpose.FLIP_LEFT_RIGHT))
            for one, two in west
        },
        "pictures and KiB": {
            "today, bodies and wheels": [len(old), base.kibibytes(old)],
            "today, the view in play": [2, base.kibibytes([today.part("east", "shut", w) for w in (False, True)])],
            "new, bodies": [8, base.kibibytes([new.part(way, "shut", False) for way in WAYS])],
            "new, wheels": [8, base.kibibytes([new.part(way, "shut", True) for way in WAYS])],
            "new, long shadows": [8, base.kibibytes([new.cast(way) for way in WAYS])],
            "new, the view in play, body and wheels in one": [1, base.kibibytes([new.whole("east")])],
            "new, its shadow": [1, base.kibibytes([new.cast("east")])],
            "new, bodies with a door open": [8, base.kibibytes(opened.values())],
        },
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--renders", type=Path, required=True, help="what riot_van.py wrote")
    parser.add_argument("--today", type=Path, required=True, help="today's drawings at 1x")
    parser.add_argument("--plain", type=Path, required=True, help="the plain delivery van's pictures")
    parser.add_argument("--boxy", type=Path, required=True, help="the boxy delivery truck's pictures")
    parser.add_argument("--unmarked", type=Path, required=True, help="the unmarked van's pictures")
    parser.add_argument("--police", type=Path, required=True, help="the police car's pictures")
    parser.add_argument("--footprints", type=Path, required=True, help="the footprints.json of this van")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    options = parser.parse_args()
    out = options.out
    out.mkdir(parents=True, exist_ok=True)
    today, new = Today(options.today), Modelled(options.renders)
    others = {
        "unmarked van": base.Modelled(options.unmarked),
        "police car": police.Modelled(options.police),
        "delivery van": base.Parked(options.plain, "delivery_van"),
        "boxy truck": base.Parked(options.boxy, "boxy_truck"),
    }
    under = "Ten times the game's size, in its own pixels, and under each at the size on screen."
    for name, group in (("straight", police.STRAIGHT), ("aslant", police.ASLANT)):
        note = "The game shows this van heading east and no other way; the rest are made in case it ever turns."
        pairs = [[(f"{van.name}, {way}", van, way, "shut") for van in (today, new)] for way in group]
        rows = [pairs[0] + pairs[1], pairs[2] + pairs[3]]
        beside(out / f"today-and-new-{name}.png", "The riot van, today | new", [under, note], rows)
    doors = [[(f"{way}, the side door open", new, way, "open") for way in ("east", "south-east", "north-east")]]
    note = "Today's drawing has every door shut. This is for the moment its men get out, and is not in today's game."
    beside(out / "door-open.png", "The room behind the side door, a bench down its middle", [under, note], doors)
    ways = (("shut", "with no lamps, as today's"), ("lamps", "with a bar of blue lamps"))
    lit = [[(f"{way}, {words}", new, way, state) for state, words in ways for way in ("east", "south-east")]]
    beside(out / "lamps.png", "The roof with no lamps, as today's, and with a bar of blue ones", [under], lit)
    meshes = [[("east, the bars", new, "east", "shut"), ("east, a fine mesh", new, "east", "mesh")]]
    beside(out / "bars-and-mesh.png", "Bars, and the fine mesh tried first", [under], meshes)
    street(out / "street.png", new, today, others)
    parts(out / "parts.png", new)
    render(out / "render.png", new)
    numbers = {"on the ground": ground(options.footprints)} | measured(today, new, others)
    (out / "numbers.json").write_text(json.dumps(numbers, indent=1) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
