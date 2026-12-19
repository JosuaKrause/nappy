"""Puts the pictures together from the things in `renders/`.

    uv run python sheets.py --today DIR [--renders DIR] [--out DIR] [--only NAME ...]

Run from the repository root. `--today` holds the game's drawings of today as `tools/svg-preview.sh --scale 1` writes
them (the README has the command). The streets and the vans are those of `long.py` in `golden-pelican-a-van-fills-its-
sidewalk-2026-12-19`, the floors and a park's paths those of `sandy-penguin-the-ground-2026-12-19`, the houses, the people
and the cars those of the folders these two load, all run from there. `before/` has the trees as they were before. A
picture has two pixels for each pixel of the game, the size on screen; the ones named `-large` have six.
"""

import argparse
import functools
import importlib.util
import json
import random
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw

sys.dont_write_bytecode = True
FOLDER = Path(__file__).resolve().parent
GROUND = FOLDER.parent / "sandy-penguin-the-ground-2026-12-19"
STREETS = FOLDER.parent / "golden-pelican-a-van-fills-its-sidewalk-2026-12-19"
FRONTS = FOLDER.parent / "azure-lynx-all-the-fronts-2026-12-19" / "renders"


def script(path, name):
    spec = importlib.util.spec_from_file_location(name, path)
    made = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(made)
    return made


long = script(STREETS / "long.py", "long")
chosen = long.chosen
fronts, sheet, kit, base, ZOOM = chosen.fronts, chosen.sheet, chosen.kit, chosen.base, chosen.ZOOM
first, lay = fronts.first, script(GROUND / "lay.py", "lay")
ART = Path("art/illustrated/svg-transfer")
SHADE = 0.22  # `Palette.SHADOW`
NEAR, FAR = 5, 8  # where a post stands at a hedge's end, from the way in: at a side running up, at one running across
DUSK = tuple(a * b for a, b in zip((0.82, 0.86, 0.95), (0.52, 0.54, 0.74), strict=True))  # the third act's, at dusk
TILE = 32


class Kit:
    """The things as rendered, and the drawings of today."""

    def __init__(self, renders, today, others=None):
        """`others` has the things that `renders` does not."""
        self.renders, self.old_ones, self.others = renders, today, others
        self.own = json.loads((renders / "parts.json").read_text())
        self.table = (others.table if others else {}) | self.own

    @functools.cache  # noqa: B019
    def picture(self, name):
        if name not in self.own:
            return self.others.picture(name)
        return Image.open(self.renders / f"{name}.png").convert("RGBA")

    @functools.cache  # noqa: B019
    def today(self, name):
        for folder in ("props", "tiles"):
            if (ART / folder / f"{name}.png").exists():
                return Image.open(ART / folder / f"{name}.png").convert("RGBA")
        return Image.open(self.old_ones / f"{name}@1x.png").convert("RGBA")


@functools.cache
def floor_piece(name):
    return Image.open(GROUND / "renders" / f"{name}.png").convert("RGBA")


def floor(name, size):
    """A piece of a floor. `today_` and a tile's name is today's."""
    made = Image.new("RGBA", size)
    grass = lay.Ground(GROUND / "renders")
    for x in range(0, size[0], TILE):
        for y in range(0, size[1], TILE):
            if name == "grass":
                made.paste(grass.grass(x // TILE, y // TILE), (x, y))
            elif name.startswith("today_"):
                made.paste(Image.open(ART / f"tiles/{name[6:]}.png").convert("RGBA"), (x, y))
            elif name == "forest":
                made.paste(Image.open(ART / "tiles/forest.png").convert("RGBA"), (x, y))
            else:
                whole = floor_piece(name)
                a, b = x % whole.width, y % whole.height
                made.paste(whole.crop((a, b, a + TILE, b + TILE)), (x, y))
    return made


class Place:
    """A piece of ground with things on it: the flat ones, then every shadow at one strength, then what stands, the
    furthest first."""

    def __init__(self, parts, ground, large=False):
        self.parts = parts
        size = ground.size if large else (ground.width * ZOOM, ground.height * ZOOM)
        self.scene = ground if large else ground.resize(size, kit.HARD)
        self.cast = Image.new("L", self.scene.size)
        self.street = base.Street(self.scene, None)

    def flat(self, name, x, y):
        self._put(self.scene, self.parts.picture(name), (x, y), self.parts.table[name]["foot"])
        return self

    @staticmethod
    def _put(scene, picture, at, foot):
        kit.stand(scene, picture, at, tuple(foot))

    def _shadow(self, name, x, y):
        shadow = self.parts.table[name]["shadow"]
        here = Image.new("L", self.cast.size)
        pen = ImageDraw.Draw(here)
        for loops, value in ((shadow["outlines"], 255), (shadow["gaps"], 0)):
            for loop in loops:
                pen.polygon([((x + a) * ZOOM, (y + b) * ZOOM) for a, b in loop], value)
        self.cast.paste(ImageChops.lighter(self.cast, here))

    def put(self, name, x, y, before=0.0):
        """Stands a thing with the middle of its foot at a point. `before` moves its place in the order alone."""
        self._shadow(name, x, y)
        foot = self.parts.table[name]["foot"]
        self.street.things.append((y + before, lambda s: self._put(s, self.parts.picture(name), (x, y), foot)))
        return self

    def tree(self, name, x, y, pit=True):
        return (self.flat("pit", x, y) if pit else self).put(name, x, y)

    def old(self, name, x, y, size=1.0, down=0.0, oval=None):
        """Today's drawing, its lower edge's middle at a point, on the oval the game shades under it."""
        made = self.parts.today(name)
        if size != 1.0:
            made = made.resize((round(made.width * size), round(made.height * size)), Image.Resampling.BILINEAR)
        if oval:
            a, b = oval * ZOOM, oval * 0.45 * ZOOM
            pen = ImageDraw.Draw(self.cast)
            pen.ellipse((x * ZOOM - a, y * ZOOM - b, x * ZOOM + a, y * ZOOM + b), 255)
        self.street.things.append((y, lambda s: kit.stand(s, made, (x, y + down), (made.width / 2, made.height))))
        return self

    def her(self, x, y, frame=2):
        fronts.parent(self.street, (x, y), frame)
        return self

    def walks(self, x, y, way, frame, coat=None):
        self.street.walks((x, y), way, frame, coat or sheet.police.COAT)
        return self

    def drawn(self):
        shade = Image.new("RGBA", self.scene.size, (0, 0, 0, 255))
        shade.putalpha(self.cast.point([round(v * SHADE) for v in range(256)]))
        self.scene.alpha_composite(shade)
        return self.street.drawn().convert("RGB")


def lit(picture, light):
    return Image.merge(
        "RGB",
        [c.point([min(255, round(v * k)) for v in range(256)]) for c, k in zip(picture.split(), light, strict=True)],
    )


class Fronts(fronts.Parts):
    """The parts of the fronts. The streets' script names the barred windows of a ground floor itself, and the fronts'
    script adds the bars to every window there, so the name arrives with them twice."""

    def part(self, name):
        return super().part(name.replace("_bars_bars", "_bars"))

    def foot(self, name):
        return super().foot(name.replace("_bars_bars", "_bars"))


def at_dusk(dark, on):
    """A place at dusk with its lamps on: the game's tint over all of it but the light itself, which is what is bright
    and differs between the two pictures, with the lamps `dark` and `on`."""
    changed = ImageChops.difference(dark, on).convert("L").point([0 if v < 12 else 255 for v in range(256)])
    glow = ImageChops.darker(changed, on.convert("L").point([0 if v < 196 else 255 for v in range(256)]))
    made = lit(on, DUSK)
    made.paste(on, (0, 0), glow)
    return made


def three(picture, box=None):
    """A piece three times as large as on the screen, `box` in pixels of the game."""
    cut = picture.crop(tuple(v * ZOOM for v in box)) if box else picture
    return cut.resize((cut.width * 3, cut.height * 3), kit.HARD)


# ---------------------------------------------------------------------------------- the groups ---


def named(picture, names):
    """A picture with a strip under it that names what stands in it, each name under the place it stands at."""
    made = Image.new("RGB", (picture.width, picture.height + 30), kit.PAPER)
    made.paste(picture, (0, 0))
    for x, name in names:
        kit.writer(20)(ImageDraw.Draw(made), (x * ZOOM, picture.height + 15), name, "mm")
    return made


def row_of_trees(parts, names, ground, high, foot, pits=(), wide=560):
    """Trees side by side, drawn and named. `names` are (thing, its name, where it stands)."""
    made = Place(parts, floor(ground, (wide, high)))
    for thing, _name, x in names:
        made.tree(thing, x, foot, thing in pits)
    made.her(wide - 60, 130)
    return named(made.drawn(), [(x, name) for _thing, name, x in names])


STREET_TREES = [("park_oak", "Oak", 56), ("street_linden", "Linden", 150), ("street_acacia", "Acacia", 232),
                ("street_birch", "Birch", 310), ("less_linden", "Smaller linden", 386), ("less_acacia", "Smaller acacia", 458),
                ("less_birch", "Smaller birch", 526)]  # fmt: skip
BEFORE = [("park_oak", "Oak", 56), ("street_linden", "Linden", 150), ("street_acacia", "Acacia", 232),
          ("street_birch", "Birch", 310), ("tall_linden", "Linden of 5 meters, not used", 420)]  # fmt: skip
PARK_TREES = [("park_oak", "Oak", 52), ("park_maple", "Maple", 138), ("park_birch", "Birch", 206),
              ("wood_pine", "Fir", 280), ("wood_beech", "Beech", 358), ("bush", "Bush", 424)]  # fmt: skip


def street_trees(parts, out):
    before, pits = Kit(FOLDER / "before", None, parts), [name for name, *_ in (*STREET_TREES[1:], *BEFORE[1:])]
    new = row_of_trees(parts, STREET_TREES, "sidewalk", 176, 130, pits, 640)
    under = Place(parts, floor("sidewalk", (272, 60)))
    under.flat("pit", 60, 30).flat("pit_torn", 130, 30).walks(200, 48, "east", 1)
    old = Place(parts, floor("today_sidewalk", (272, 60)))
    for x, name in ((60, "tree_a"), (130, "tree_b")):
        pit = parts.today("tree_pit")
        kit.stand(old.scene, pit, (x, 44), (pit.width / 2, pit.height / 2))
        old.old(name, x, 44, oval=parts.today(name).width * 0.28)
    old.walks(200, 48, "west", 5)
    first.page(
        [
            [(new, "Now: the street's trees beside the oak of the parks; the larger three are the pick")],
            [(row_of_trees(before, BEFORE, "sidewalk", 176, 130, pits, 640), "Before")],
            [
                (under.drawn(), "New: the ground of one, and what one leaves that fell"),
                (old.drawn(), "Today: two kinds"),
            ],
        ],
        out / "street-trees.png",
    )
    kit.keep(three(new, (0, 16, 570, 191)), out / "street-trees-large.png")


def park_trees(parts, out):
    before = Kit(FOLDER / "before", None, parts)
    new = row_of_trees(parts, PARK_TREES, "grass", 176, 130)
    wood = Place(parts, floor("forest", (560, 184)))
    chance = random.Random(3)
    for k, (x, y) in enumerate(
        ((60, 100), (150, 96), (236, 102), (500, 98), (100, 146), (196, 150), (290, 146), (452, 150))
    ):
        wood.put("wood_pine" if k % 3 != 1 else "wood_beech", x, y)
        if chance.random() < 0.6:
            wood.put("bush", x + 44, y + 4)
    wood.her(356, 132)
    old = Place(parts, floor("today_grass", (560, 80)))
    for x, name, size in ((60, "tree_a", 1.25), (130, "tree_b", 1.25), (190, "tree_a", 0.75), (236, "tree_b", 1.0)):
        old.old(name, x, 68, size, oval=parts.today(name).width * 0.28 * size)
    old.her(320, 68)
    first.page(
        [
            [(new, "Now: the maple, the birch and the beech are changed")],
            [(row_of_trees(before, PARK_TREES, "grass", 176, 130), "Before")],
            [(wood.drawn(), "New: the woods, with fir, beech and low bushes")],
            [(old.drawn(), "Today: the street's two trees, smaller and larger, in parks and woods")],
        ],
        out / "park-trees.png",
    )
    kit.keep(three(new, (0, 8, 450, 191)), out / "park-trees-large.png")


def lights(parts, out):
    night = Place(parts, floor("sidewalk", (640, 164)))
    day = Place(parts, floor("sidewalk", (640, 164)))
    for x, name in ((40, "street_lamp_east"), (100, "street_lamp_south"), (160, "street_lamp_west"), (214, "street_lamp_north"),
                    (270, "park_lamp"), (330, "quay_lantern")):  # fmt: skip
        day.put(name, x, 112)
        night.put(f"{name}_lit", x, 112)
    for place in (day, night):
        place.her(380, 108).walks(460, 110, "east", 1)
        for x in (500, 564):
            place.put("quay_rail", x, 112)
    old = Place(parts, floor("today_sidewalk", (640, 96)))
    old.old("quay_lantern", 40, 84)
    for x in (100, 132, 164):
        old.old("quay_rail", x, 84)
    old.her(220, 80)
    drawn = day.drawn()
    first.page(
        [
            [(drawn, "New: the street's lamp facing four ways, the park's, the quay's lantern and its rail")],
            [(at_dusk(drawn, night.drawn()), "The same lit, at dusk")],
            [(old.drawn(), "Today: the quay's lantern and rail; the game has no other lamps")],
        ],
        out / "lamps.png",
    )
    made = Place(parts, floor("sidewalk", (640, 136)))
    for k, name in enumerate(
        ("south_red", "south_amber", "south_green", "south_dark", "west_red", "east_amber", "east_green", "north_dark")
    ):
        made.put(f"signal_{name}", 30 + 42 * k, 98)
    for k, name in enumerate(("south_stop", "south_walk", "south_dark", "west_stop", "east_walk", "north_dark")):
        made.put(f"walk_{name}", 400 + 34 * k, 98)
    made.walks(610, 98, "south", 1)
    old = Place(parts, floor("today_sidewalk", (640, 64)))
    for k, (name, lamp) in enumerate((("signal_head", 0), ("signal_head", 1), ("signal_head", 2), ("signal_head", None),
                                      ("signal_head_side", 0), ("signal_head_back", None))):  # fmt: skip
        x = 30 + 42 * k
        old.old(name, x, 54, oval=5)
        if lamp is not None:
            color = ("#e04a3f", "#f0a92e", "#5fc46a")[lamp]
            wide, high, across = (1.5, 1.0, 3.0) if "side" in name else (3.0, 2.0, 0.0)
            box = tuple(
                v * ZOOM
                for v in (x + across - wide, 54 - 38 + 6 * lamp - high, x + across + wide, 54 - 38 + 6 * lamp + high)
            )
            old.street.things.append(
                (55, lambda s, b=box, c=color: ImageDraw.Draw(s).rectangle((b[0], b[1], b[2] - 1, b[3] - 1), c))
            )
    old.walks(330, 54, "south", 1)
    signals = made.drawn()
    first.page(
        [
            [
                (
                    signals,
                    "New: traffic lights from the front, the sides and behind; at the right the lights for people on foot, for the main road",
                )
            ],
            [(old.drawn(), "Today: traffic lights alone")],
        ],
        out / "signals.png",
    )
    kit.keep(three(signals, (10, 10, 330, 136)), out / "signals-large.png")


def things(parts, out):
    made = Place(parts, floor("quiet_square", (640, 172)))
    made.put("fountain", 60, 120).put("statue", 160, 120)
    made.put("bench_south", 250, 84).put("bench_north", 250, 134).put("bench_east", 306, 118).put(
        "bench_west", 346, 118
    )
    made.put("bin", 390, 126).put("sack", 424, 126).put("sacks", 470, 126)
    for k in range(5):
        made.put("bollard", 516 + 14 * k, 126)
    for k, name in enumerate(("apple", "bag", "can", "cup", "newspaper")):
        made.put(f"litter_{name}", 400 + 34 * k, 76)
    made.walks(206, 136, "west", 5).her(590, 138)
    old = Place(parts, floor("today_quiet_square", (640, 128)))
    old.old("fountain", 60, 112).old("statue", 160, 112).old("park_bench", 250, 100)
    old.old("garbage_sack", 424, 100, oval=7).old("garbage_sacks_pile", 470, 100, oval=11)
    for k in range(5):
        old.old("bollard", 516 + 14 * k, 100, oval=4.8)
    for k, name in enumerate(("apple", "bag", "can", "cup", "newspaper")):
        old.old(f"litter_{name}", 400 + 34 * k, 56)
    old.walks(206, 112, "west", 5).her(590, 108)
    drawn = made.drawn()
    first.page(
        [
            [(drawn, "New: fountain, statue, benches seen four ways, litter bin, sacks, litter and posts")],
            [(old.drawn(), "Today: the same, with one bench and no bin")],
        ],
        out / "square.png",
    )
    kit.keep(three(drawn, (14, 10, 370, 160)), out / "square-large.png")


def playground(parts, out):
    made = Place(parts, floor("today_sand", (480, 140)))
    made.put("swing", 60, 100).put("slide", 170, 100).put("sandbox", 270, 92).put("seesaw", 360, 100).her(410, 108)
    old = Place(parts, floor("today_sand", (480, 64)))
    old.old("swing_frame", 60, 54).her(140, 56)
    first.page(
        [
            [(made.drawn(), "New: swings, slide, sandbox, seesaw")],
            [(old.drawn(), "Today: one swing frame")],
        ],
        out / "playground.png",
    )


# Where the post stands in the last tile of a hedge, from its middle, by the side the hedge goes on at.
POST_AT = {1: (16 - FAR, 0), 2: (FAR - 16, 0), 4: (0, 12 - NEAR), 8: (0, NEAR - 12)}


def ring(place, x, y, columns, rows, gaps, kind="hedge"):
    """A hedge round a rectangle of tiles 32 wide and 24 deep, its north-west corner at a point. `gaps` are the tiles
    left open."""
    cells = {(c, r) for c in range(columns) for r in range(rows) if c in (0, columns - 1) or r in (0, rows - 1)} - set(
        gaps
    )
    names = {3: "across", 12: "up", 2: "end_west", 1: "end_east", 8: "end_north", 4: "end_south",
             10: "corner_north_west", 9: "corner_north_east", 6: "corner_south_west", 5: "corner_south_east"}  # fmt: skip
    for c, r in sorted(cells, key=lambda cell: cell[1]):
        links = sum(
            bit for bit, (a, b) in ((1, (-1, 0)), (2, (1, 0)), (4, (0, -1)), (8, (0, 1))) if (c + a, r + b) in cells
        )
        letter = f"_{'abc'[(c + r * 2) % 3]}" if links in (3, 12) else ""
        at = x + 32 * c + 16, y + 24 * r + 12
        place.put(f"{kind}_{names[links]}{letter}", *at)
        if kind == "hedge" and links in POST_AT:
            dx, dy = POST_AT[links]
            place.put("gatepost", at[0] + dx, at[1] + dy, before=0.1)


def hedges(parts, out):
    made, gaps = Place(parts, floor("grass", (608, 248))), [(3, 6), (4, 6), (0, 2), (0, 3), (0, 4)]
    ring(made, 16, 44, 8, 7, gaps)
    ring(made, 336, 44, 8, 7, gaps, "hedge_low")
    made.her(92, 128).walks(210, 232, "west", 5).her(412, 128).walks(530, 232, "west", 5)
    made.put("round_bed", 190, 132).put("long_bed", 510, 132)
    first.page(
        [
            [
                (
                    made.drawn(),
                    "Left a hedge of 1.2 meters with stone posts at its ways in, right one of 60 centimeters; flower beds. None is in the game",
                )
            ]
        ],
        out / "hedges.png",
    )


# ---------------------------------------------------------------------------------- the street and the park ---


def street(parts, out):
    """A crossing on the main road, its streets and its vans those of `long.py`'s picture J, with everything that stands
    on a sidewalk."""
    long.wider.lay_out(long.WALKS)
    up, down = chosen.UP, chosen.ACROSS
    chosen.VEHICLES = [
        (name, way, 226 if (name, way) == ("delivery_van", "west") else at, edges, paint)
        for name, way, at, edges, paint in chosen.VEHICLES
        if (name, way) != ("car", "south")
    ] + [
        ("delivery_van", "south", 100, (up.road, (up.road + up.far_walk) / 2), None),
        ("delivery_van", "east", 150, ((down.road + down.far_walk) / 2, down.far_walk), None),
    ]

    def made(dusk):
        scene = chosen.ground(GROUND)
        chosen.houses(scene, Fronts(FRONTS, None))
        place = Place(parts, scene, True)
        on = "_lit" if dusk else ""
        north, south = down.road - 15, down.far_walk + 16
        place.tree("street_linden", 698, north).tree("street_birch", 250, south).tree(
            "street_acacia", up.far_walk + 16, 106
        )
        place.put(f"street_lamp_south{on}", 312, down.road - 8).put(f"street_lamp_north{on}", 62, down.far_walk + 9)
        place.put(f"street_lamp_west{on}", up.far_walk + 9, 188).put(f"street_lamp_north{on}", 690, down.far_walk + 9)
        east, west = up.far_walk + 16, up.road - 16  # the sidewalks' tiles by the road
        # Heads for the traffic that comes from the south, the north, the west and the east, where the game has them.
        place.put("signal_south_green", east, down.ends + 12).put("signal_north_dark", west, down.begins - 12)
        place.put("signal_west_red", up.begins - 16, south - 4).put("signal_east_red", up.ends + 16, north + 4)
        place.put("walk_west_stop", east - 4, down.road - 22).put("walk_east_stop", west + 4, down.far_walk + 22)
        place.put("bin", 22, down.far_walk + 14)
        long.stand_vehicles(place.street)
        place.her(48, down.road - 22)
        place.walks(40, 226, "west", 5, sheet.places.OTHER_COAT)
        place.walks(up.begins + 30, 202, "north", 2).walks(up.far_walk + 52, 120, "south", 1, sheet.places.OTHER_COAT)
        place.walks(206, down.far_walk + 52, "east", 3)
        for wall in ((0, 0, up.begins, chosen.LINE), (up.ends, 0, chosen.SIZE[0], chosen.LINE)):
            place.cast.paste(0, tuple(side * ZOOM for side in wall))  # a shadow ends at the foot of a house
        shade = chosen.base.police.shade
        chosen.base.police.shade = long.on_the_ground(shade)
        whole = place.drawn().convert("RGBA")
        chosen.base.police.shade = shade
        for x in (0, up.ends):
            kit.stand(whole, fronts.roof(320), (x, down.ends), (0, 0))
        return whole.convert("RGB")

    day = made(False)
    kit.keep(day, out / "street.png")
    kit.keep(at_dusk(day, made(True)), out / "street-dusk.png")
    kit.keep(three(day, (0, 180, 330, 460)), out / "street-large.png")


def park(parts, out):
    """A park on a block of 320 by 320 with a hedge round it and a way in at each of its paths."""
    margin = 48
    ground = lay.Ground(GROUND / "renders", lots={(0, 0): [("grass", 0, 0, 10, 10)]}, parks=[(0, 0)])
    left, top = lay.Ground.UP.street * 32 - margin, lay.Ground.ACROSS.street * 32 - margin
    place = Place(parts, ground.laid((left, top, left + 320 + 2 * margin, top + 320 + 2 * margin)))
    at = margin
    sand = floor("today_sand", (96, 96))
    for x, y, wide, high in ((at + 200, at + 212, 84, 66),):
        kit.stand(place.scene, sand.crop((0, 0, wide, high)), (x, y), (0, 0))
    ring(place, at, at + 4, 10, 13, [(4, 0), (5, 0), (4, 12), (5, 12), *((c, r) for c in (0, 9) for r in (5, 6, 7))])
    middle = at + 160
    place.put("round_bed", middle, middle)
    place.put("bench_south", middle - 56, middle - 62).put("bench_south", middle + 52, middle - 62)
    place.put("bench_west", at + 190, at + 238)
    place.put("bin", middle + 86, middle - 58)
    place.put("park_lamp", at + 134, at + 98).put("park_lamp", at + 134, at + 262)
    place.put("park_lamp", at + 44, at + 128).put("park_lamp", at + 276, at + 204)
    place.put("park_oak", at + 70, at + 108).put("park_birch", at + 258, at + 112)
    place.put("park_maple", at + 52, at + 264).put("swing", at + 242, at + 262)
    place.put("long_bed", at + 94, at + 254)
    place.her(middle - 74, middle + 26).walks(middle + 64, middle + 30, "west", 5).walks(
        middle + 4, at + 300, "north", 2
    )
    place.walks(at + 220, at + 356, "east", 3, sheet.places.OTHER_COAT)
    drawn = place.drawn()
    kit.keep(drawn, out / "park.png")
    kit.keep(three(drawn, (at - 14, at + 96, at + 246, at + 326)), out / "park-large.png")


PAGES = {"street-trees": street_trees, "park-trees": park_trees, "lights": lights, "square": things,
         "playground": playground, "hedges": hedges, "street": street, "park": park}  # fmt: skip


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--today", type=Path, required=True, help="the folder of today's drawings")
    parser.add_argument("--renders", type=Path, default=FOLDER / "renders", help="the folder of the things")
    parser.add_argument("--out", type=Path, default=FOLDER, help="the folder the pictures go to")
    parser.add_argument("--only", nargs="*", choices=PAGES, help="these pages alone")
    options = parser.parse_args()
    parts = Kit(options.renders, options.today)
    for name, make in PAGES.items():
        if not options.only or name in options.only:
            make(parts, options.out)


if __name__ == "__main__":
    main()
