"""Shows the modelled moving van beside today's, in its street, and beside the trucks it has to be told from.

    uv run python compose.py --renders DIR --spokes DIR --today DIR --plain DIR --boxy DIR --footprint FILE --out DIR

Run from the repository root. `--renders` holds what `moving_van.py` wrote, `--spokes` the same with `--wheel spokes`,
`--today` today's drawings of the moving van, the lorry and the army truck as `tools/svg-preview.sh --scale 1` writes
them, `--plain` and `--boxy` the two modelled delivery vehicles, and `--footprint` what `footprint.py` (brisk-toad, the
boxy delivery truck) measured of this van. A scene is put together at two pixels for each pixel of a picture, the size
on screen, and enlarged from there in hard pixels. Only `render.png` is finer than the game draws, and says so.

A van stands as the game stands it (`EventVehicleLook._draw_stationary_vehicle()`): the bottom of its picture on its
spot, today's side picture drawn 56 wide from its 62, with its two ovals; the new one at its own size, with its long
shadow. The pair stands where `SealPlanner._place_soft()` puts it. The street, the cars and the people are drawn by the
`compose.py` of the unmarked van, the delivery van and the police car (brisk-toad), run from their own folders.
`numbers.json` has what was measured on the way.
"""

import argparse
import functools
import importlib.util
import json
import math
from pathlib import Path

from PIL import Image, ImageDraw

OTHER = Path(__file__).resolve().parent.parent / "brisk-toad-blender-unmarked-van-2026-12-14" / "compose.py"
spec = importlib.util.spec_from_file_location("unmarked_compose", OTHER)
other = importlib.util.module_from_spec(spec)
spec.loader.exec_module(other)
plain, police, kit = other.plain, other.police, other.kit
WAYS, VIEWS, TILE, ZOOM = plain.WAYS, plain.VIEWS, plain.TILE, plain.ZOOM

# The last of the daylight (`Palette.LIGHT_DUSK`) under the cast of act I (`Palette._ACT_TINT`): the van is there from
# day 1.
other.DUSK = tuple(light * cast for light, cast in zip((0.52, 0.54, 0.74), (1.02, 0.99, 0.93), strict=True))
IN_PLAY = ("west", "north")  # the two headings the game draws: along its street, whichever way that runs
REACH, THICK = 28.0, 24.0  # `GroundShape.band(28.0)`: how far it blocks along itself, and to either side
HER_WIDTH = 28.0  # twice `Tuning.PLAYER_BODY_RADIUS`
WHEEL_SHARE = 0.6  # `GroundShape.POINT_WHEEL_SHARE`
FOOT = 18  # the rows under a standing van in a still, for its shadow
BESIDE_SIDE = {"moving_van": 56.0}  # how wide the game draws a side picture that it fits to its body


class Drawn:
    """One of today's drawn vehicles, by the name its files carry; `west` says that its side picture faces west."""

    def __init__(self, folder, stem="moving_van", west=True, body=28.0 * 0.9, wheels=False, name="Today"):
        self.folder, self.stem, self.west, self.body, self.wheels = folder, stem, west, body, wheels
        self.name = name

    @functools.cache  # noqa: B019
    def picture(self, direction):
        view, mirrored = VIEWS[direction]
        own = self.stem == "moving_van" and direction == "north"
        made = None
        for part in ("", "_wheels") if self.wheels else ("",):
            name = self.stem + ("_vertical" if own else "" if view == "side" else f"_{view}") + part
            layer = Image.open(self.folder / f"{name}@1x.png").convert("RGBA")
            if made is None:
                made = layer
            else:
                made.alpha_composite(layer)
        flip = mirrored != self.west if view == "side" else mirrored
        return made.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if flip else made

    def size(self, direction):
        made = self.picture(direction)
        wide = BESIDE_SIDE.get(self.stem, made.width) if VIEWS[direction][0] == "side" else made.width
        return wide, made.height * wide / made.width

    def draw(self, scene, at, direction):
        """The vehicle with its spot at `at`, the middle of its picture's bottom row."""
        (x, y), reach = WAYS[direction], self.body * WHEEL_SHARE
        # Seen from behind its tires stand 13 rows over the foot of its ramp (`MOVING_VAN_END_TYRE_FOOT_ROW`).
        line = at[1] - (13.0 if self.stem == "moving_van" and direction == "north" else 0.0)
        half = (abs(y) * reach + abs(x) * reach * 0.6, reach * 0.4)
        for end in (-1.0, 1.0):
            kit.oval(scene, (at[0] + x * reach * end, line + (y * reach * end - abs(y) * reach) * 0.6), half)
        wide, high = self.size(direction)
        kit.stand(scene, self.picture(direction), at, (wide / 2, high), (wide, high))


class Modelled:
    """A vehicle from its own Blender script, by the name its pictures carry."""

    def __init__(self, folder, stem="moving_van", name="New"):
        self.folder, self.stem, self.name = folder, stem, name
        self.report = json.loads((folder / "report.json").read_text())

    @functools.cache  # noqa: B019
    def picture(self, direction):
        return Image.open(self.folder / f"{self.stem}_{direction}.png").convert("RGBA")

    @functools.cache  # noqa: B019
    def shadow(self, direction):
        return Image.open(self.folder / "shadow" / f"{self.stem}_{direction}.png").convert("RGBA")

    def empty(self, direction):
        return self.report["empty rows"][direction]

    def draw(self, scene, at, direction):
        left, over = self.report["shadow"]["anchor"]
        police.shade(scene, self.shadow(direction), (at[0] - left, at[1] - over))
        made = self.picture(direction)
        kit.stand(scene, made, (at[0], at[1] + self.empty(direction)), (made.width / 2, made.height))


def mother(scene, at, north=False):
    """Today's mother with her stroller, walking east or north, placed as `Stroller.pram_draw_offset()` does."""
    if not north:
        kit.Mother().draw(scene, at, 20.0)
        return
    her, pram = (Image.open(kit.ART / f"rig/{name}.png").convert("RGBA") for name in ("mother_back_a", "pram_back"))
    ahead, size = (at[0], at[1] - 17.0 * 0.7), (pram.width * 7 / 6, pram.height * 7 / 6)
    kit.oval(scene, at, kit.HIS_SHADOW)
    kit.oval(scene, ahead, kit.STROLLER_SHADOW)
    kit.stand(scene, pram, ahead, (size[0] / 2, size[1]), size)
    kit.stand(scene, her, at, (her.width / 2, her.height))


# ---------------------------------------------------------------- the stills ---


def standing(vehicle, direction, cell, tile="sidewalk"):
    scene = police.ground(cell, lambda _x, _y: tile, plain=True)
    vehicle.draw(scene, (cell[0] / 2, cell[1] - FOOT), direction)
    return scene


def beside(path, title, notes, rows, cell=(78, 78), times=5, tile="sidewalk"):
    """Pictures `times` times the size on screen, with that size itself under each.

    A row lists what is in it: the words over it, the van and its heading.
    """
    gap, head, over = 8, 44 + 23 * len(notes) + 12, 30
    wide, high, small = cell[0] * ZOOM * times, cell[1] * ZOOM * times, cell[1] * ZOOM
    tall = over + high + small + 2 * gap
    page, pen = other.titled((len(rows[0]) * (wide + gap) + gap, head + len(rows) * tall), title, *notes)
    for row, cells in enumerate(rows):
        for column, (words, vehicle, direction) in enumerate(cells):
            x, y = gap + column * (wide + gap), head + row * tall
            kit.writer(22)(pen, (x, y + 2), words)
            scene = standing(vehicle, direction, cell, tile)
            page.paste(police.enlarged(scene, times), (x, y + over))
            page.paste(scene.convert("RGB"), (x + (wide - scene.width) // 2, y + over + high + 4))
    kit.keep(page, path)


ALONG, ACROSS = (11 * TILE, 8 * TILE), (6 * TILE, 8 * TILE)
# The spots of the pair: the middle of the tile at the curb on either sidewalk, straight across from one another.
PAIR_ALONG, PAIR_ACROSS = ((176, 80), (176, 176)), ((48, 160), (144, 160))


def from_the_side(van, people=True):
    """A street from west to east that the pair shuts."""

    def names(_x, y):
        upper = ("grass", "sidewalk", "sidewalk_kerb_s", "road_line_s")
        return (*upper, "road_line_n", "sidewalk_kerb_n", "sidewalk", "grass")[y]

    scene = police.ground(ALONG, names)
    here = [(y, lambda s, at=(x, y): van.draw(s, at, "west")) for x, y in PAIR_ALONG]
    if people:
        here += [
            (72, lambda s: plain.passer_by(s, (66, 65), "west", 2, police.COAT)),
            (131, lambda s: mother(s, (164, 131))),
            (190, lambda s: plain.passer_by(s, (296, 183), "east", 5, "7a6a52")),
        ]
    for _down, draw in sorted(here, key=lambda one: one[0]):
        draw(scene)
    return scene


def from_behind(van, people=True):
    """A street from north to south that the pair shuts."""

    def names(x, _y):
        return ("sidewalk", "sidewalk_kerb_e", "road_line_e", "road_line_w", "sidewalk_kerb_w", "sidewalk")[x]

    scene = police.ground(ACROSS, names)
    here = [(y, lambda s, at=(x, y): van.draw(s, at, "north")) for x, y in PAIR_ACROSS]
    if people:
        here += [
            (150, lambda s: mother(s, (96, 150), north=True)),
            (236, lambda s: plain.passer_by(s, (26, 229), "south", 3, police.COAT)),
            (62, lambda s: plain.passer_by(s, (166, 55), "north", 4, "7a6a52")),
        ]
    for _down, draw in sorted(here, key=lambda one: one[0]):
        draw(scene)
    return scene


def street(path, vans, words, light):
    """Both streets at the size on screen, one van's above the other's."""
    gap, head, over, high = 12, 44, 30, ALONG[1] * ZOOM
    page, pen = other.titled(
        ((ALONG[0] + ACROSS[0]) * ZOOM + 3 * gap, head + len(vans) * (over + high) + gap),
        f"The pair that shuts a street, {words}, at the size on screen",
    )
    for row, van in enumerate(vans):
        y = head + row * (over + high)
        kit.writer(22)(pen, (gap, y + 2), van.name)
        page.paste(light(from_the_side(van)), (gap, y + over))
        page.paste(light(from_behind(van)), (2 * gap + ALONG[0] * ZOOM, y + over))
    kit.keep(page, path)


def capsule(pen, at, upright, color):
    """What the game blocks round a van's spot: a band 56 long and 48 broad with round ends."""
    half = (THICK, REACH) if upright else (REACH, THICK)
    box = [round((v + s * h) * ZOOM) for s in (-1, 1) for v, h in zip(at, half, strict=True)]
    pen.rounded_rectangle(box, THICK * ZOOM, outline=color, width=3)


def passage(path, vans, ground):
    """The same two streets with nobody in them, and over them what the game blocks and what the model stands on."""
    gap, over, head, high = 12, 30, 44 + 46 + 12, ALONG[1] * ZOOM
    page, pen = other.titled(
        ((ALONG[0] + ACROSS[0]) * ZOOM + 3 * gap, head + len(vans) * (over + high) + gap),
        "The passage it leaves her, which does not change",
        "Red: the ground the game blocks round each van's spot, today's and unchanged. White: the ground the model",
        "itself takes, put on the same spot. Blue: her, 28 wide. Between the two red shapes there are 48.",
    )
    rear, front, right, left = ground
    for row, van in enumerate(vans):
        y = head + row * (over + high)
        kit.writer(22)(pen, (gap, y + 2), van.name)
        scenes = (from_the_side(van, False), PAIR_ALONG), (from_behind(van, False), PAIR_ACROSS)
        for column, (scene, spots) in enumerate(scenes):
            over_it = ImageDraw.Draw(scene)
            for at in spots:
                capsule(over_it, at, column == 1, "#d8433a")
                if van.name == "New":
                    # Heading west the nose is at the left and the left side is near; heading north the nose is up.
                    long, broad = (-front, -rear), (-left, -right)
                    box = (*long, *broad) if column == 0 else (*broad, *long)
                    (x0, x1, y0, y1) = box
                    corners = [(at[0] + x0) * ZOOM, (at[1] + y0) * ZOOM, (at[0] + x1) * ZOOM, (at[1] + y1) * ZOOM]
                    over_it.rectangle([round(v) for v in corners], outline="#f4f1ea", width=2)
            middle = [sum(axis) / 2.0 for axis in zip(*spots, strict=True)]
            box = [round((v + s * HER_WIDTH / 2.0) * ZOOM) for s in (-1, 1) for v in middle]
            over_it.ellipse(box, outline="#7fb4e6", width=3)
            page.paste(scene.convert("RGB"), (gap + column * (ALONG[0] * ZOOM + gap), y + over))
    kit.keep(page, path)


def told_apart(path, vans):
    """The moving van among the trucks it has to be told from, as pictures and as bare shapes, at the size on screen."""
    cell, gap, side = (80, 86), 8, 12
    wide, high = cell[0] * ZOOM, cell[1] * ZOOM
    page, pen = other.titled(
        (2 * side + len(vans) * (wide + gap), 106 + len(IN_PLAY) * (2 * high + gap + 30)),
        "Told apart, at the size on screen",
        "Under each its bare shape. The reversing lorry and the army truck are today's drawings.",
        "Above heading west, below heading north.",
    )
    y = 100
    for direction in IN_PLAY:
        for column, van in enumerate(vans):
            x = side + column * (wide + gap)
            kit.writer(16)(pen, (x, y + 4), van.name)
            scene = standing(van, direction, cell)
            page.paste(scene.convert("RGB"), (x, y + 28))
            bare = Image.new("RGBA", (cell[0] * ZOOM, cell[1] * ZOOM), "#b9ada0")
            made = van.picture(direction)
            size = van.size(direction) if isinstance(van, Drawn) else made.size
            shape = Image.new("RGBA", made.size, kit.INK)
            shape.putalpha(made.getchannel("A"))
            kit.stand(bare, shape, (cell[0] / 2, cell[1] - FOOT), (size[0] / 2, size[1]), size)
            page.paste(bare.convert("RGB"), (x, y + 28 + high))
        y += 2 * high + gap + 30
    kit.keep(page, path)


def render(path, van):
    """The model's own render, finer than anything the game draws."""
    fine, cell = 9, (68, 68)
    page, pen = other.titled(
        (4 * cell[0] * fine + 24, 50 + 2 * (cell[1] * fine + 30)),
        "The model's render: nine times finer than the game, which never draws this",
    )
    for n, direction in enumerate((*IN_PLAY, *(way for way in WAYS if way not in IN_PLAY))):
        made = Image.open(van.folder / "large" / f"{van.stem}_{direction}.png").convert("RGBa")
        made = made.resize((made.width * fine // 16, made.height * fine // 16), kit.MEAN).convert("RGBA")
        scene = Image.new("RGBA", (cell[0] * fine, cell[1] * fine), plain.ROAD)
        foot = (cell[1] - 2 + van.empty(direction)) * fine
        kit.lay(scene, made, ((scene.width - made.width) // 2, foot - made.height))
        x, y = 12 + n % 4 * scene.width, 46 + n // 4 * (scene.height + 30)
        words = f"{direction}, as the game shows it" if direction in IN_PLAY else direction
        kit.writer(18)(pen, (x + scene.width // 2, y + 4), words, "ma")
        page.paste(scene.convert("RGB"), (x, y + 28))
    kit.keep(page, path)


# --------------------------------------------------------------- the numbers ---


def ink(van, direction):
    """The size of a drawing as the game draws it, from its first to its last pixel that is at least half solid."""
    made = van.picture(direction)
    wide, high = other.ink(made)
    share = van.size(direction)[0] / made.width if isinstance(van, Drawn) else 1.0
    return [round(wide * share, 1), round(high * share, 1)]


def measured(today, new, ground):
    west = (("west", "east"), ("south-west", "south-east"), ("north-west", "north-east"))
    flip = Image.Transpose.FLIP_LEFT_RIGHT
    rear, front, right, left = ground
    return {
        "size of the drawing, today": {way: ink(today, way) for way in WAYS},
        "size of the drawing, new": {way: ink(new, way) for way in WAYS},
        "canvas, new": {way: list(new.picture(way).size) for way in WAYS},
        "the ground": {
            "the model, long and broad": [round(front - rear, 1), round(left - right, 1)],
            "what the game blocks, long and broad": [2 * REACH, 2 * THICK],
            "left between the two it blocks": math.dist(*PAIR_ALONG) - 2 * THICK,
            "left to the wall beside one": 48.0 - THICK,
            "she needs": HER_WIDTH,
        },
        "pixels a mirrored picture would get wrong": {
            one: other.differs(new.picture(one), new.picture(two).transpose(flip)) for one, two in west
        },
        "pictures and KiB": {
            "today, the two in play": [2, other.kibibytes([today.picture(way) for way in IN_PLAY])],
            "new, the two in play": [2, other.kibibytes([new.picture(way) for way in IN_PLAY])],
            "new, their long shadows": [2, other.kibibytes([new.shadow(way) for way in IN_PLAY])],
            "new, all eight directions": [8, other.kibibytes([new.picture(way) for way in WAYS])],
            "new, all eight long shadows": [8, other.kibibytes([new.shadow(way) for way in WAYS])],
        },
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--renders", type=Path, required=True, help="what moving_van.py wrote")
    parser.add_argument("--spokes", type=Path, required=True, help="the same with --wheel spokes")
    parser.add_argument("--today", type=Path, required=True, help="today's drawings at 1x")
    parser.add_argument("--plain", type=Path, required=True, help="the plain delivery van's pictures")
    parser.add_argument("--boxy", type=Path, required=True, help="the boxy delivery truck's pictures")
    parser.add_argument("--footprint", type=Path, required=True, help="footprints.json with this van in it")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    options = parser.parse_args()
    out = options.out
    out.mkdir(parents=True, exist_ok=True)
    ground = json.loads(options.footprint.read_text())["vehicles"]["moving_van"]["rear, front, right, left"]
    today, new = Drawn(options.today), Modelled(options.renders)
    under = "Ten times the game's size, in its own pixels, and under each at the size on screen."

    def pair(way, words):
        return [(f"Today, {words}", today, way), (f"New, {words}", new, way)]

    beside(
        out / "today-and-new.png",
        "The moving van, today | new: the two pictures the game shows",
        [under],
        [pair("west", "on a street running across"), pair("north", "on a street running up the picture")],
    )
    rest = [pair(way, way) for way in ("south-west", "south-east", "north-west", "north-east", "east", "south")]
    beside(
        out / "the-other-six.png",
        "The six directions the game never shows, today | new",
        ["Six times the game's size, and under each at the size on screen. Today's are drawn and never used."],
        [rest[0] + rest[1], rest[2] + rest[3], rest[4] + rest[5]],
        times=3,
    )
    street(out / "street-day.png", [today, new], "by day", lambda scene: scene.convert("RGB"))
    street(out / "street-dusk.png", [today, new], "at dusk", other.dark)
    passage(out / "passage.png", [today, new], ground)
    told_apart(
        out / "told-apart.png",
        [
            Modelled(options.renders, name="the moving van"),
            Drawn(options.today, "lorry", False, 28.0, True, "the reversing lorry"),
            Modelled(options.boxy, "boxy_truck", "the boxy delivery truck"),
            Modelled(options.plain, "delivery_van", "the plain delivery van"),
            Drawn(options.today, "army_truck", True, 26.0, True, "the army truck"),
        ],
    )
    spokes = Modelled(options.spokes)
    beside(
        out / "wheels.png",
        "Its wheels: A, a truck's steel wheel (my pick) | B, the five muted spokes of the cars",
        [under],
        [[("A, steel with round holes", new, "west"), ("B, five muted spokes", spokes, "west")]],
        cell=(78, 64),
    )
    render(out / "render.png", new)
    numbers = measured(today, new, ground)
    (out / "numbers.json").write_text(json.dumps(numbers, indent=1) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
