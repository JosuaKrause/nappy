"""Shows the modelled delivery van beside today's and beside the crowd's modelled cars.

    uv run python compose.py --renders DIR --today DIR --out DIR

Run from the repository root. `--renders` holds what `delivery_van.py` wrote, `--today` today's drawings as
`tools/svg-preview.sh --scale 1` writes them. A scene is put together at two pixels for each pixel of a picture, the
size on screen, and enlarged from there in hard pixels. Only `render.png` is finer than the game draws, and says so.

Everything is stood and shaded as the game does it: the van with the bottom of its picture on its spot
(`EventLook._draw_eight_view()`), today's with its two ovals (`GroundShape.paired_shadow_ovals()`), the new one with its
long shadow laid as `CarLook.cast_on()` lays a crowd car's. The cars, the ground and the rest are drawn by the police
car's `compose.py`, run from its own folder. `numbers.json` has what was measured on the way.
"""

import argparse
import functools
import importlib.util
import json
from pathlib import Path

from PIL import Image, ImageDraw

POLICE = Path(__file__).resolve().parent.parent / "brisk-toad-blender-police-car-2026-12-14" / "compose.py"
spec = importlib.util.spec_from_file_location("police_compose", POLICE)
police = importlib.util.module_from_spec(spec)
spec.loader.exec_module(police)
kit, WAYS, VIEWS, TILE, ZOOM, HARD = police.kit, police.WAYS, police.VIEWS, police.TILE, police.ZOOM, police.HARD

ROAD = "#4a474c"
# How far from its middle today's van casts each of its two ovals, and how far an oval reaches to either side: 0.6 of
# its body's 22 pixels (`VEHICLE_BODY`, `GroundShape.POINT_WHEEL_SHARE`). The police car's `shadow()` reads both.
police.SPINE = police.ROUND = 22.0 * 0.6


class Today(police.Today):
    """Today's drawings. The side is drawn facing west and mirrored for the east, the others the other way round."""

    # Rows under the tires, on the canvas.
    EMPTY = {"side": 0, "front": 4, "back": 4, "front_diagonal": 4, "back_diagonal": 4}

    @functools.cache
    def picture(self, direction, wheels=False):
        view, mirrored = VIEWS[direction]
        if wheels:  # this van has none of their own
            return Image.new("RGBA", self.picture(direction).size)
        name = "delivery_van" + ("" if view == "side" else f"_{view}")
        made = Image.open(self.folder / f"{name}@1x.png").convert("RGBA")
        return made.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if mirrored != (view == "side") else made

    def empty(self, direction):
        return self.EMPTY[VIEWS[direction][0]]

    def draw(self, scene, at, direction):
        """The van parked with its spot at `at`, the middle of its picture's bottom row."""
        self.shadow(scene, at, direction)
        made = self.picture(direction)
        kit.stand(scene, made, at, (made.width / 2, made.height))


class Modelled(Today):
    """The Blender van."""

    name = "New"

    def __init__(self, folder):
        super().__init__(folder)
        self.report = json.loads((folder / "report.json").read_text())

    @functools.cache
    def picture(self, direction, wheels=False):
        made = Image.open(self.folder / f"delivery_van_{direction}.png").convert("RGBA")
        return Image.new("RGBA", made.size) if wheels else made

    def empty(self, direction):
        return self.report["empty rows"][direction]

    def shadow(self, scene, at, direction):
        anchor = self.report["shadow"]["anchor"]
        made = Image.open(self.folder / "shadow" / f"delivery_van_{direction}.png").convert("RGBA")
        police.shade(scene, made, (at[0] - anchor[0], at[1] - self.empty(direction) - anchor[1]))


def car_on(scene, x, line, direction, paint):
    """One of the crowd's cars with its tires on the line the vans stand on."""
    down = abs(WAYS[direction][1])
    police.crowd_car(scene, (x, line - 26.0 * down - 14.0 * abs(WAYS[direction][0])), direction, paint)


def passer_by(scene, at, direction, frame, coat):
    """Somebody of the crowd walking, as `WalkerFigure` draws them in the walk by hand."""
    view, mirrored = VIEWS[direction]
    shadow = Image.open(police.SHADOWS / f"walker_{direction}_by_hand_{frame}.png").convert("RGBA")
    police.shade(scene, shadow, (at[0] - 26.0, at[1] - 7.0))
    people = Path("art/illustrated/crowd-walkers")
    body, trim = (
        Image.open(people / f"walker_{view}_{part}_by_hand_{frame}.png").convert("RGBA") for part in ("body", "trim")
    )
    made = police.crowd.tinted(body, coat)
    made.alpha_composite(trim)
    if mirrored:
        made = made.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    kit.stand(scene, made, (at[0], at[1] + 7.0), (made.width / 2, made.height))


# ---------------------------------------------------------------- the stills ---


def sheet(path, rows):
    """Each direction: the delivery van and, beside it, one of the crowd's cars, on the road; today's above the new."""
    cell, middle, beside, line, times, side, gap = (122, 70), 34, 92, 56, 2, 90, 8
    wide, high = (v * ZOOM * times for v in cell)
    page = Image.new("RGB", (side + 4 * (wide + gap) + 6, 86 + 2 * (30 + len(rows) * (high + gap)) + 4), kit.PAPER)
    pen = ImageDraw.Draw(page)
    kit.writer(26)(pen, (14, 8), "The delivery van, today's drawing above and the model below")
    for y, words in (
        (40, "In the game's own pixels, enlarged. At the right of each, one of the crowd's cars as the game draws it."),
        (60, "The game shows it parked heading east and no other way; the rest are drawn in case it ever turns."),
    ):
        kit.writer(16, kit.SOFT)(pen, (14, y), words)
    y = 86
    for group in (police.STRAIGHT, police.ASLANT):
        for column, direction in enumerate(group):
            kit.writer(20)(pen, (side + column * (wide + gap), y + 4), direction)
        y += 30
        for van in rows:
            kit.writer(22)(pen, (14, y + high // 2), van.name, "lm")
            for column, direction in enumerate(group):
                scene = police.ground(cell, lambda _x, _y: "road")
                car_on(scene, beside, line, direction, police.GREY)
                van.draw(scene, (middle, line + van.empty(direction)), direction)
                page.paste(police.enlarged(scene, times), (side + column * (wide + gap), y))
            y += high + gap
    kit.keep(page, path)


def in_play(path, rows):
    """The one view the game shows, on the sidewalk, large, with somebody passing at the size on the street."""
    cell, times, gap = (104, 62), 4, 10
    wide, high = (v * ZOOM * times for v in cell)
    page = Image.new("RGB", (2 * (wide + gap) + gap, 40 + high + gap), kit.PAPER)
    pen = ImageDraw.Draw(page)
    for column, van in enumerate(rows):
        x = gap + column * (wide + gap)
        kit.writer(22)(pen, (x, 8), f"{van.name}, as it stands on the street, in the game's own pixels")
        scene = police.ground(cell, lambda _x, _y: "sidewalk")
        van.draw(scene, (34, 46), "east")
        passer_by(scene, (80, 45), "west", 2, police.COAT)
        page.paste(police.enlarged(scene, times), (x, 40))
    kit.keep(page, path)


def street(path, rows):
    """Two streets at the size on screen: one from west to east with a van on either sidewalk, four tiles apart where
    the game puts a pair straight across, and one from north to south, where the van still heads east. A van's spot is the middle of the sidewalk's
    tile at the curb."""
    along, across, margin, head, gap = (14 * TILE, 7 * TILE), (6 * TILE, 7 * TILE), 12, 34, 12

    def flat(_x, y):
        north = ("grass", "sidewalk", "sidewalk_kerb_s", "road_line_s")
        return (*north, "road_line_n", "sidewalk_kerb_n", "sidewalk")[y]

    def upright(x, _y):
        return ("sidewalk", "sidewalk_kerb_e", "road_line_e", "road_line_w", "sidewalk_kerb_w", "sidewalk")[x]

    high = along[1] * ZOOM
    wide = (along[0] + across[0]) * ZOOM + 2 * margin + gap
    page = Image.new("RGB", (wide, len(rows) * (high + head) + margin), kit.PAPER)
    pen = ImageDraw.Draw(page)
    walk = passer_by
    for row, van in enumerate(rows):
        top = row * (high + head)
        kit.writer(20)(pen, (margin, top + 7), f"{van.name}, parked where the game parks it, at the size on screen")
        # Each thing by how far down its feet or its tires stand, the furthest first.
        here = [
            (48, lambda s: walk(s, (96, 41), "east", 1, police.COAT)),
            (46, lambda s: walk(s, (238, 39), "west", 5, "7a6a52")),
            (80, lambda s, v=van: v.draw(s, (176, 80), "east")),
            (122, lambda s: police.crowd_car(s, (112, 112), "west", police.GREEN)),
            (123, lambda s: police.crowd_car(s, (300, 112), "west", police.GREY)),
            (158, lambda s: police.crowd_car(s, (226, 144), "east", police.BROWN)),
            (176, lambda s, v=van: v.draw(s, (304, 176), "east")),
            (171, lambda s: walk(s, (384, 164), "west", 3, "7a6a52")),
            (218, lambda s: walk(s, (300, 211), "east", 6, police.COAT)),
            (212, lambda s: kit.Mother().draw(s, (150, 206), 20.0)),
        ]
        there = [
            (60, lambda s: police.crowd_car(s, (112, 34), "north", police.BROWN)),
            (112, lambda s, v=van: v.draw(s, (48, 112), "east")),
            (142, lambda s: walk(s, (8, 135), "south", 2, police.COAT)),
            (184, lambda s: police.crowd_car(s, (80, 158), "south", police.GREY)),
            (176, lambda s, v=van: v.draw(s, (144, 176), "east")),
            (102, lambda s: walk(s, (184, 95), "north", 4, "7a6a52")),
        ]
        x = margin
        for size, names, things in ((along, flat, here), (across, upright, there)):
            scene = police.ground(size, names)
            for _down, draw in sorted(things, key=lambda one: one[0]):
                draw(scene)
            page.paste(scene.convert("RGB"), (x, top + head))
            x += size[0] * ZOOM + gap
    kit.keep(page, path)


def render(path, van):
    """The model's own render, finer than anything the game draws."""
    fine, cell = 8, (58, 54)
    page = Image.new("RGB", (4 * cell[0] * fine + 24, 62 + 2 * (cell[1] * fine + 30)), kit.PAPER)
    pen = ImageDraw.Draw(page)
    kit.writer(26)(pen, (14, 8), "The model's render: eight times finer than the game, which never draws this")
    for n, direction in enumerate(WAYS):
        made = Image.open(van.folder / "large" / f"delivery_van_{direction}.png").convert("RGBa")
        made = made.resize((made.width * fine // 16, made.height * fine // 16), kit.MEAN).convert("RGBA")
        scene = Image.new("RGBA", (cell[0] * fine, cell[1] * fine), ROAD)
        foot = (cell[1] - 2 + van.empty(direction)) * fine
        kit.lay(scene, made, ((scene.width - made.width) // 2, foot - made.height))
        x, y = 12 + n % 4 * scene.width, 50 + n // 4 * (scene.height + 30)
        kit.writer(18)(pen, (x + scene.width // 2, y + 4), direction, "ma")
        page.paste(scene.convert("RGB"), (x, y + 28))
    kit.keep(page, path)


def memory(van, kinds):
    """What a set of pictures takes as pixels of four bytes, in KiB, before the atlas trims them."""
    return round(sum(made.width * made.height for made in map(van.picture, kinds)) * 4 / 1024)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--renders", type=Path, required=True, help="what delivery_van.py wrote")
    parser.add_argument("--today", type=Path, required=True, help="today's drawings at 1x")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    options = parser.parse_args()
    out = options.out
    out.mkdir(parents=True, exist_ok=True)
    today, new = Today(options.today), Modelled(options.renders)
    sheet(out / "sheet.png", [today, new])
    in_play(out / "in-play.png", [today, new])
    street(out / "street.png", [new, today])
    render(out / "render.png", new)
    canvas = new.report["shadow"]["canvas"]
    numbers = {
        "size of the drawing, today": police.measured(today),
        "size of the drawing, new": police.measured(new),
        "pixels a mirrored picture would get wrong": police.mirrored(new),
        "KiB of pixels": {
            "today, five pictures": memory(today, ("east", "south", "north", "south-east", "north-east")),
            "new, eight pictures": memory(new, WAYS),
            "new, the one view in play": memory(new, ("east",)),
            "the eight shadows": round(8 * canvas[0] * canvas[1] * 4 / 1024),
        },
    }
    (out / "numbers.json").write_text(json.dumps(numbers, indent=1) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
