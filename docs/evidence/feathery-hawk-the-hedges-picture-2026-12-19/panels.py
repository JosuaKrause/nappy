"""Puts the park `park.py` made on its streets: six panels at the size on screen, and a sheet of them all.

    uv run python panels.py --ground DIR/docs/evidence/sandy-penguin-the-ground-2026-12-19 [--out DIR]

Run from the repository root. The streets are the modelled ground, laid by its `lay.py` with roads of four tiles and the
bars, lines and waiting bars that `chosen.py` of `golden-pelican-a-van-fills-its-sidewalk-2026-12-19` makes for them,
then drawn out to the sizes the player chose, as `wider.py` there does: a street running up has sidewalks of 80 pixels
and a road of 128, one running across 72 and 96. The park's block is 320 by 320. Her, the walkers and the house come
from the folders that `sheets.py` of `azure-lynx-all-the-fronts-2026-12-19` loads, the bench from
`dappled-gecko-bench-from-the-side-2026-12-19`.

A place is in pixels of the game from the park's north-west corner, x to the east and y down.
"""

import argparse
import functools
import importlib.util
import itertools
import json
import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.dont_write_bytecode = True
FOLDER = Path(__file__).resolve().parent
EVIDENCE = FOLDER.parent


def script(path, name):
    spec = importlib.util.spec_from_file_location(name, path)
    made = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(made)
    return made


FRONTS = EVIDENCE / "azure-lynx-all-the-fronts-2026-12-19"
fronts = script(FRONTS / "sheets.py", "fronts_sheets")
sheet, kit, TILE, ZOOM = fronts.sheet, fronts.kit, fronts.TILE, fronts.ZOOM
BENCHES = EVIDENCE / "dappled-gecko-bench-from-the-side-2026-12-19" / "parts"

PARK, MARGIN, SCREEN, SHADE = 320, 32, (640, 360), 0.22
UP, ACROSS = (80, 128, 80), (72, 96, 72)  # sidewalk, road, sidewalk
WIDE, HIGH = sum(UP), sum(ACROSS)
PARTS = (2, 4, 2)  # the same in the tiles the ground is laid in
LEAD = 46  # `Stroller.CAMERA_LOOK_AHEAD`: how far the game's view goes ahead of her, the way she faces
TINT_ENDS = 192  # the far side of the north gap: there her route leaves the street

WORDS = {
    "a-1-whole": "A   The middle of two sides that meet",
    "b-1-whole": "B   Two opposite corners",
    "a-2-arrives": "A   Her way, the yellow on the curb, goes on along the hedge to the opening",
    "b-2-arrives": "B   Her way, the yellow on the curb, ends at the crossing, at the opening",
    "a-3-closed-corner": "A   The worst place: a closed corner, no opening in sight",
    "b-3-closed-corner": "B   The same corner: the opening begins to show as she comes off the crossing",
}


# ---------------------------------------------------------------------------------- the streets ---


def streets(folder, route):
    """Three streets each way round the park's block and its neighbors, at the game's size, with the curbs of `route`
    yellow. Its corner is the north-west corner of the street west of the western neighbor."""
    lay = script(folder / "lay.py", "lay")
    lay.UP = lay.ACROSS = PARTS

    class Wider(lay.Ground):
        UP = ACROSS = lay.Band(PARTS, lay.BLOCK)

        @functools.cache  # noqa: B019
        def picture(self, name):
            def made(size, *pieces, of=name):
                whole = Image.open(self.folder / f"{of}.png").convert("RGBA")
                done = Image.new("RGBA", size)
                for box, at in pieces:
                    done.alpha_composite(whole.crop(box), at)
                return done

            def five():
                return made((128, 64), ((0, 0, 96, 64), (4, 0)), ((0, 0, 24, 64), (100, 0)), of="crossing_up")

            wide = {
                "crossing_up": five,
                "crossing_across": lambda: five().transpose(Image.Transpose.ROTATE_90),
                "line_up": lambda: made((64, 64), ((0, 0, 32, 64), (16, 0))),
                "line_across": lambda: made((64, 128), ((0, 0, 64, 64), (0, 32))),
                "stop_north": lambda: made((128, 32), ((54, 0, 92, 32), (70, 0)), ((76, 0, 92, 32), (108, 0))),
                "stop_south": lambda: made((128, 32), ((0, 0, 42, 32), (0, 0)), ((26, 0, 42, 32), (42, 0))),
                "stop_west": lambda: made(
                    (32, 128), ((0, 0, 32, 28), (0, 0)), ((0, 8, 32, 28), (0, 28)), ((0, 16, 32, 28), (0, 48))
                ),
                "stop_east": lambda: made(
                    (32, 128), ((0, 32, 32, 56), (0, 64)), ((0, 38, 32, 56), (0, 88)), ((0, 42, 32, 60), (0, 106))
                ),
            }
            if name == "plate":  # one lies half under the hedge and would look like a mistake
                return Image.new("RGBA", (TILE, TILE))
            return wide[name]() if name in wide else Image.open(self.folder / f"{name}.png").convert("RGBA")

    long = 3 * (sum(PARTS) + lay.BLOCK) * TILE
    laid = Wider(folder / "renders", route=route).laid((0, 0, long, long))
    return drawn_out(drawn_out(laid, UP, True), ACROSS, False)


def drawn_out(picture, sizes, along_x):
    """The picture with each sidewalk and each road along one axis made as wide as `sizes` say."""
    old = list(itertools.accumulate([*(v * TILE for v in PARTS), PARK] * 3, initial=0))
    new = list(itertools.accumulate([*sizes, PARK] * 3, initial=0))
    other = picture.height if along_x else picture.width
    made = Image.new("RGBA", (new[-1], other) if along_x else (other, new[-1]))
    for a, b, x, y in zip(old, old[1:], new, new[1:], strict=False):
        piece = picture.crop((a, 0, b, other) if along_x else (0, a, other, b))
        if b - a != y - x:
            piece = piece.resize((y - x, other) if along_x else (other, y - x), Image.Resampling.BICUBIC)
        made.paste(piece, (x, 0) if along_x else (0, x))
    return made


# ---------------------------------------------------------------------------------- a panel ---


class View:
    """A piece of the city round the park, `corner` its north-west corner."""

    def __init__(self, city, name, corner, size=SCREEN):
        self.corner, self.size, self.name = corner, size, name
        x, y = WIDE + PARK + WIDE + corner[0], HIGH + PARK + HIGH + corner[1]
        ground = city.crop((x, y, x + size[0], y + size[1]))
        at = (-MARGIN - corner[0], -MARGIN - corner[1])
        ground = over(ground, self.part("lawn"), at)
        black = Image.new("RGBA", (PARK + 2 * MARGIN,) * 2)
        black.putalpha(self.part("shadow").getchannel("A").point([round(v * SHADE) for v in range(256)]))
        ground = over(ground, black, at)
        self.scene = ground.resize((size[0] * ZOOM, size[1] * ZOOM), kit.HARD)
        self.street = sheet.base.Street(self.scene, None)
        for part, foot in (("north", 12), ("rest", 24)):
            self.street.things.append(
                (foot - corner[1], lambda s, part=part: kit.stand(s, self.part(part), at, (0, 0)))
            )

    def part(self, kind):
        return Image.open(FOLDER / "renders" / f"{self.name}_{kind}.png").convert("RGBA")

    def at(self, x, y):
        return x - self.corner[0], y - self.corner[1]

    def her(self, x, y):
        fronts.parent(self.street, self.at(x, y), 2)

    def walks(self, x, y, way, frame, coat=None):
        self.street.walks(self.at(x, y), way, frame, *([coat] if coat else []))

    def trees(self):
        """The same trees in every park here."""
        for x, y, name in ((246, 112, "tree"), (218, 78, "tree_b"), (66, 214, "tree_b"), (108, 262, "tree")):
            spot = self.at(x, y)

            def shadow(scene, spot=spot, name=name):
                dx, dy = sheet.TABLE[f"{name}_shadow"]["anchor"]
                sheet.police.shade(scene, sheet.part(f"{name}_shadow"), (spot[0] - dx, spot[1] - dy))

            self.street.things.append((-9000, shadow))
            self.street.things.append((spot[1], lambda s, spot=spot, name=name: sheet.put(s, name, spot)))

    def bench(self, x, y, way):
        """The modelled bench, nobody on it."""
        table, spot = json.loads((BENCHES / "report.json").read_text()), self.at(x, y)

        def draw(scene):
            (dx, dy), (ax, ay) = table["shadow canvas"][way][1], table["canvas"][way][1]
            cast = Image.open(BENCHES / f"bench_{way}_shadow.png").convert("RGBA")
            sheet.police.shade(scene, cast, (spot[0] - dx, spot[1] - dy))
            kit.stand(scene, Image.open(BENCHES / f"bench_{way}.png").convert("RGBA"), spot, (ax, ay))

        self.street.things.append((spot[1], draw))

    def house(self):
        """The house on the block to the west, its front at the block's south end."""
        x, foot = self.at(-WIDE - PARK, PARK)
        sheet.Shade(self.size).under([(x, foot - PARK, x + PARK, foot)], self.at(0, 0)).fall(self.scene)
        made = fronts.House(fronts.Parts(FRONTS / "renders", None), 5, 3, "straw")
        made.row("dark_plant door_green shop_bread - dark_flowers")
        made.row("lit_lamp dark_plant dark_drawn lit_books dark_drawn", 1)
        made.row("dark_cat lit_kitchen dark_plant dark_drawn lit_blind", 2)
        roof, rows = fronts.roof(made.wide), (PARK - made.high) // 2
        for piece, top in ((roof.crop((0, 0, roof.width, rows)), 0),
                           (roof.crop((0, roof.height - rows, *roof.size)), rows)):  # fmt: skip
            kit.stand(self.scene, piece, (x, foot - PARK + top), (0, 0))
        made.stand(self.scene, (x, foot))

    def drawn(self):
        return self.street.drawn().convert("RGB")


def over(picture, piece, at):
    """The picture with a piece laid on it, which may reach past its edges."""
    whole = Image.new("RGBA", picture.size)
    whole.paste(piece, at)
    return Image.alpha_composite(picture, whole)


# ---------------------------------------------------------------------------------- the panels ---


def whole(city, name):
    """The park and its four sidewalks, with the bench that a path running up and down has room for."""
    view = View(city, name, (-160, -110), (640, 540))
    view.trees()
    if name == "a":
        view.bench(*BENCH)
    view.walks(-42, 214, "north", 2)
    view.walks(250, 366, "east", 3, sheet.places.OTHER_COAT)
    return view


def arrives(city, name):
    """Where her route comes to the park, from the west: the middle of the view is where she stands."""
    x, y = (-46, -30) if name == "a" else (-100, -30)
    view = View(city, name, (x - SCREEN[0] // 2, y - SCREEN[1] // 2))
    view.house()
    view.trees()
    if name == "a":
        view.bench(*BENCH)
    view.her(x, y)
    return view


def closed(city, name):
    """The south-west corner, closed in both. She has just crossed to it from the west and faces east, and the view is the
    game's at rest, ahead of her. In B the post of the next gap and 30 pixels of the gap are in it."""
    x, y = -80, 362
    view = View(city, name, (x + LEAD - SCREEN[0] // 2, y - SCREEN[1] // 2))
    view.house()
    view.trees()
    view.her(x, y)
    return view


BENCH = (127, 86, "east")


def page(panels, path):
    """The panels two by two, each under its words."""
    margin, head = 24, 62
    rows = list(itertools.batched(panels, 2))
    wide = 2 * SCREEN[0] * ZOOM + 3 * margin
    high = sum(row[0][1].height + head for row in rows) + margin
    made, y = Image.new("RGB", (wide, high), kit.PAPER), 0
    pen = ImageDraw.Draw(made)
    for row in rows:
        left = margin
        for words, picture in row:
            kit.writer(34)(pen, (left + 2, y + head // 2 + 4), words, "lm")
            made.paste(picture, (left, y + head))
            left += picture.width + margin
        y += row[0][1].height + head
    kit.keep(few_colors(made), path)


def few_colors(picture):
    """The picture in 256 colors, so that the file stays small. What few pixels have, such as her coat, counts nearly as
    much as the paving."""
    counts = picture.getcolors(picture.width * picture.height)
    every = [color for count, color in counts if count > 8 for _ in range(1 + min(count, 4000) // 400)]
    strip = Image.new("RGB", (len(every), 1))
    strip.putdata(every)
    table = strip.quantize(256, Image.Quantize.MEDIANCUT, kmeans=4)
    return picture.quantize(palette=table, dither=Image.Dither.NONE)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--ground", type=Path, required=True, help="the folder of the modelled ground")
    parser.add_argument("--out", type=Path, default=FOLDER, help="the folder the pictures go to")
    options = parser.parse_args()
    plain, west = streets(options.ground, ()), streets(options.ground, [("across", 0, 1)])
    both = streets(options.ground, [("across", 0, 1), ("across", 1, 1)])
    # The yellow along the hedge goes as far as the gap, and not on to the next crossing.
    gone = WIDE + PARK + WIDE + TINT_ENDS
    both.paste(west.crop((gone, 0, *west.size)), (gone, 0))
    views = {
        "a-1-whole": whole(plain, "a"),
        "b-1-whole": whole(plain, "b"),
        "a-2-arrives": arrives(both, "a"),
        "b-2-arrives": arrives(west, "b"),
        "a-3-closed-corner": closed(plain, "a"),
        "b-3-closed-corner": closed(plain, "b"),
    }
    panels = []
    for name, view in views.items():
        picture = view.drawn()
        kit.keep(picture, options.out / f"{name}.png")
        panels.append((WORDS[name], picture))
    page(panels, options.out / "sheet.png")


if __name__ == "__main__":
    main()
