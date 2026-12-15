"""Puts one street corner together three ways, and whole screens, from the parts `corner.py` made.

    uv run python sheet.py --houses DIR --out DIR

Run from the repository root. `parts/` beside this file has the parts of the planned city at the game's size,
`--houses` the game's own drawings as `tools/svg-preview.sh --scale 1` writes them (the README has the command). The
people, the vehicles at real size and their shadows are stood on the street by the composers of two other folders,
`sizes-at-example-places-2026-12-14` and the one it loads. A scene is put together at two pixels for each pixel of a
picture, the size on screen. It prints what the parts measure, read off their pixels, and stops when one is not the
size it was planned at.
"""

import argparse
import importlib.util
import itertools
import json
import math
import random
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw

FOLDER = Path(__file__).resolve().parent
PLACES = FOLDER.parent / "sizes-at-example-places-2026-12-14" / "places.py"
spec = importlib.util.spec_from_file_location("places", PLACES)
places = importlib.util.module_from_spec(spec)
spec.loader.exec_module(places)
base, kit, police, TILE, ZOOM = places.base, places.kit, places.police, places.TILE, places.ZOOM
# A vehicle stands by its footprint: in the middle of its lane, and against the curb with nothing between.
base.UNDER_THE_LANE = base.OFF_THE_CURB = 0.0

PARTS = FOLDER / "parts"
TABLE = json.loads((PARTS / "parts.json").read_text())
SHADE = 0.22  # `BuildingShadows.BUILDING_SHADOW_ALPHA`
REAL = "1.90"
ART = Path("art/illustrated")
# Today's roofs and the walls in their shade, `Palette.building_roof()` and `Palette.building_wall()`.
TINTS = {name: (code, "".join(f"{round(int(code[i : i + 2], 16) * 0.58):02x}" for i in (0, 2, 4))) for name, code in
         {"hers": "b08968", "shops": "cbb391", "far": "bda386", "far west": "a8907a"}.items()}  # fmt: skip
WORDS = {
    "1b-today": "Today's houses, doors and streets, with the vehicles at their new size.",
    "2-the-plan": "The plan: houses, shops and blocks that fit the people. Sidewalks two tiles wide, as today: "
    "the van shuts its sidewalk.",
    "3-wider-sidewalks": "The same with sidewalks three tiles wide: she can walk past the van.",
    10: "The whole screen with blocks of 10 tiles.",
    12: "Blocks of 12 tiles, the plan. Today's are 8.",
    16: "Blocks of 16 tiles.",
    "10 wide": "Blocks of 10 tiles, with sidewalks three tiles wide.",
    "12 wide": "Blocks of 12 tiles.",
    "16 wide": "Blocks of 16 tiles.",
    "two": "Sidewalks two tiles wide.",
    "three": "Three tiles wide, with today's camera.",
    "moved": "Three tiles wide, with the camera moved to the middle of the street.",
    "upper": "On the upper sidewalk.",
    "lower": "On the lower sidewalk.",
}


def part(name):
    return Image.open(PARTS / f"{name}.png").convert("RGBA")


def put(scene, name, at):
    """A part with its ground point at a point of the scene."""
    kit.stand(scene, part(name), at, TABLE[name]["anchor"])


class Band:
    """A street along one axis: where its first sidewalk, its road, its second sidewalk and the next block begin."""

    def __init__(self, begins, road, far_walk, ends):
        self.begins, self.road, self.far_walk, self.ends = begins, road, far_walk, ends

    def holds(self, v):
        return self.begins <= v < self.ends

    def on_road(self, v):
        return self.road <= v < self.far_walk


TODAY = {
    "paving": "sidewalk", "road": "road", "across": "crossing_h", "up": "crossing_v",
    **{f"curb_{s}": f"sidewalk_kerb_{s}" for s in "nsew"}, **{f"line_{s}": f"road_line_{s}" for s in "nsew"},
}  # fmt: skip
PLANNED = {
    "paving": "paving", "road": "road", "across": "crosswalk_across", "up": "crosswalk_up", "line_middle":
    "road_line_middle", **{f"curb_{s}": f"curb_{s}" for s in "nsew"}, **{f"line_{s}": f"road_line_{s}" for s in "nsew"},
}  # fmt: skip


def tile_at(x, y, ups, acrosses):
    """Which piece of ground has its middle at a point, as the game picks it (`GroundTiles`)."""
    up, across = (next((b for b in bands if b.holds(v)), None) for bands, v in ((ups, x), (acrosses, y)))
    if up and across:
        if up.on_road(x) and across.on_road(y):
            return "road"
        return "up" if up.on_road(x) else "across" if across.on_road(y) else "paving"
    for band, v, (low, high) in ((up, x, "ew"), (across, y, "sn")):
        if band and band.on_road(v):
            middle = (band.road + band.far_walk) / 2
            near = {0: "middle", -TILE / 2: low, TILE / 2: high}.get(v - middle)
            return f"line_{near}" if near else "road"
        if band:
            near = {band.road - TILE / 2: low, band.far_walk + TILE / 2: high}.get(v)
            return f"curb_{near}" if near else "paving"
    return "paving"


def ground(size, corner, ups, acrosses, names, folder):
    """The streets in tiles laid on the city's own grid, which has a corner at `corner`, at the size on screen."""
    made = Image.new("RGBA", size)
    for x in range(corner[0] % TILE - TILE, size[0], TILE):
        for y in range(corner[1] % TILE - TILE, size[1], TILE):
            name = names[tile_at(x + TILE / 2, y + TILE / 2, ups, acrosses)]
            kit.lay(made, Image.open(folder / f"{name}.png").convert("RGBA"), (x, y))
    return made.resize((size[0] * ZOOM, size[1] * ZOOM), kit.HARD)


class Shade:
    """What the houses shade: each lot one tile to the west and one to the south, by the game's rule for a tile."""

    def __init__(self, size):
        self.mask = Image.new("L", (size[0] * ZOOM, size[1] * ZOOM))
        self.pen = ImageDraw.Draw(self.mask)

    def under(self, lots, corner, room=None):
        """`lots` as (x0, y0, x1, y1). A tile is shaded whole when the one to its north-east is built on, and half,
        cut from its north-east corner to its south-west one, when only the one to its north is."""
        wide, high = (v // ZOOM for v in self.mask.size)

        def built(x, y):
            return any(a <= x < c and b <= y < d for a, b, c, d in lots)

        for x in range(corner[0] % TILE - TILE, wide, TILE):
            for y in range(corner[1] % TILE - TILE, high, TILE):
                middle = (x + TILE / 2, y + TILE / 2)
                if built(*middle) or (room and not (room[0] <= middle[0] < room[2] and room[1] <= middle[1] < room[3])):
                    continue
                a, b, c, d = (v * ZOOM for v in (x, y, x + TILE, y + TILE))
                if built(middle[0] + TILE, middle[1] - TILE):
                    self.pen.rectangle((a, b, c - 1, d - 1), 255)
                elif built(middle[0], middle[1] - TILE):
                    self.pen.polygon([(a, b), (c - 1, b), (a, d - 1)], 255)
        return self

    def also(self, name, at, only=None):
        """The shadow a part casts, with the part's foot at a point, inside the rows `only`."""
        here = Image.new("L", self.mask.size)
        cast, (dx, dy) = part(name).getchannel("A"), TABLE[name]["anchor"]
        large = cast.resize((cast.width * ZOOM, cast.height * ZOOM), kit.HARD)
        here.paste(large, (round((at[0] - dx) * ZOOM), round((at[1] - dy) * ZOOM)))
        if only:
            kept = Image.new("L", here.size)
            box = (0, only[0] * ZOOM, here.width, only[1] * ZOOM)
            kept.paste(here.crop(box), box)
            here = kept
        self.mask = ImageChops.lighter(self.mask, here)
        self.pen = ImageDraw.Draw(self.mask)
        return self

    def fall(self, scene):
        black = Image.new("RGBA", scene.size, (0, 0, 0, 255))
        black.putalpha(self.mask.point([round(v * SHADE) for v in range(256)]))
        scene.alpha_composite(black)


# ------------------------------------------------------------------------------- people and vehicles ---


def man(street, name, at, below):
    """A standing figure drawn from a model, facing the viewer, with the shadow the game gives him."""

    def draw(scene):
        if name == "policeman":
            cast = Image.open(ART / "long-shadows/policeman_stand_south.png").convert("RGBA")
            police.shade(scene, cast, (at[0] - 35.0, at[1] - 6.0))
        else:
            kit.oval(scene, at, kit.HIS_SHADOW)
        made = Image.open(ART / f"{name}/stand_south.png").convert("RGBA")
        kit.stand(scene, made, (at[0], at[1] + below), (made.width / 2, made.height))

    street.things.append((at[1], draw))


def shouting(street, houses, at, mirrored=False):
    """The man who shouts on his beat, as the game draws him today."""

    def draw(scene):
        made = Image.open(houses / "yeller_side@1x.png").convert("RGBA")
        if mirrored:
            made = made.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        kit.oval(scene, at, kit.HIS_SHADOW)
        kit.stand(scene, made, at, (made.width / 2, made.height))

    street.things.append((at[1], draw))


def new_tree(street, at):
    def draw(scene):
        dx, dy = TABLE["tree_shadow"]["anchor"]
        police.shade(scene, part("tree_shadow"), (at[0] - dx, at[1] - dy))
        put(scene, "tree", at)

    street.things.append((at[1], draw))


def old_tree(street, at):
    def draw(scene):
        made = Image.open(police.ART / "props/tree_a.png").convert("RGBA")
        kit.oval(scene, at, (made.width * 0.28, made.width * 0.28 * 0.4))
        kit.stand(scene, made, at, (made.width / 2, made.height))

    street.things.append((at[1], draw))


class Spots:
    """Where everybody and everything stands in one picture of the corner."""

    def __init__(self, father, policeman, walker, yeller, tree, mother, shut, up, cars):
        self.father, self.policeman, self.walker, self.yeller, self.tree = father, policeman, walker, yeller, tree
        self.mother, self.shut, self.up, self.cars = mother, shut, up, cars

    def fill(self, street, houses):
        car, van = (base.Vehicle(base.FOLDER / "models", REAL, name) for name in ("car", "delivery_van"))
        man(street, "father", self.father, 6.0)
        man(street, "policeman", self.policeman, 7.0)
        street.stands(self.walker, "south")
        shouting(street, houses, self.yeller)
        street.parent(self.mother, "east")
        street.vehicle(van, self.shut, "east")
        street.vehicle(van, self.up, "north")
        street.vehicle(car, (196, self.cars[0]), "west", police.GREEN)
        street.vehicle(car, (160, self.cars[1]), "east", police.BROWN)


# ------------------------------------------------------------------------------------ today's corner ---


class OldHouse:
    """A house of today in tiles, put together as `Building._draw()` does. `at` is its lot's north-west corner."""

    def __init__(self, scene, houses, at, cols, rows, wall_rows, tint, seed):
        self.scene, self.houses, self.at, self.cols = scene, houses, at, cols
        self.rows, self.wall_rows, self.tint, self.chance = rows, wall_rows, TINTS[tint], random.Random(seed)

    def tile(self, name, col, row, paint=None, lift=0):
        """One tile in a column, `row` rows over the ground; what is higher than a tile keeps its foot."""
        made = base.house_tile(self.houses, name, paint)
        x, foot = self.at[0] + col * TILE, self.at[1] + (self.rows - row) * TILE - lift
        kit.stand(self.scene, made, (x, foot), (0, made.height))

    def draw(self, shops=(), behind=()):
        """`shops` are the western columns of each shop with its picture and `behind` the columns of the ground floor
        without a window. Only her house and a low one have any there."""
        for row in range(self.wall_rows):
            for col in range(self.cols):
                self.tile("wall", col, row, self.tint[1])
                lit = self.chance.random() < 0.28
                if row or (not shops and col not in behind):
                    self.tile(
                        "window_tall_lit" if lit else "window_tall_dark", col, row, lift=2 if shops and row == 1 else 0
                    )
                if col in (0, self.cols - 1):
                    self.tile("wall_edge_e" if col else "wall_edge_w", col, row)
        fronted = {c for first in dict(shops) for c in (first, first + 1)}
        for col in range(self.cols):
            if col not in fronted:
                self.tile("wall_base", col, 0)
        for first, name in shops:
            self.tile(name, first, 0)
        for row in range(self.wall_rows, self.rows):
            for col in range(self.cols):
                self.tile("roof", col, row, self.tint[0])
                edges = (
                    (row == self.wall_rows, "s"),
                    (row == self.rows - 1, "n"),
                    (col == 0, "w"),
                    (col == self.cols - 1, "e"),
                )
                for here, edge in edges:
                    if here:
                        self.tile(f"roof_edge_{edge}", col, row)
        return self

    def tank(self, middle, foot):
        """The water tank on the roof, and its outline laid 0.65 west and south for each pixel it is high."""
        made = Image.open(ART / "roof-equipment/water_tank.png").convert("RGBA")
        cast = Image.new("L", self.scene.size)
        solid = made.getchannel("A").point([255 * (v > 127) for v in range(256)])
        for row in range(made.height):
            up = made.height - 1 - row
            line = solid.crop((0, row, made.width, row + 1)).resize((made.width * ZOOM, ZOOM * 2), kit.HARD)
            corner = ((middle - made.width / 2 - 0.65 * up) * ZOOM, (foot - 4 + 0.65 * up) * ZOOM)
            cast.paste(255, tuple(round(v) for v in corner), line)
        black = Image.new("RGBA", self.scene.size, (0, 0, 0, 255))
        black.putalpha(cast.point([round(v * SHADE) for v in range(256)]))
        self.scene.alpha_composite(black)
        kit.stand(self.scene, made, (middle, foot), (made.width / 2, made.height))


def today(houses):
    size = (768, 600)
    ups = [Band(-160, -96, -32, 32), Band(288, 352, 416, 480), Band(736, 800, 864, 928)]
    acrosses = [Band(-64, 0, 64, 128), Band(384, 448, 512, 576)]
    scene = ground(size, (0, 0), ups, acrosses, TODAY, police.ART / "tiles")
    for x in (576, 608):
        for y in (320, 352):
            kit.stand(scene, Image.open(police.ART / "tiles/stoop.png").convert("RGBA"), (x, y), (0, 0))
    pit = Image.open(police.ART / "props/tree_pit.png").convert("RGBA")
    kit.stand(scene, pit, (48, 432), (16, 16))
    lots = [(32, 128, 288, 384), (480, 128, 736, 320), (480, 320, 576, 384), (640, 320, 736, 384)]
    Shade(size).under(lots, (0, 0)).fall(scene)
    shops = OldHouse(scene, houses, (32, 128), 8, 8, 3, "shops", 4)
    # A front of shops has one over every two columns from its west end, and no house door (`Building._build_front()`).
    shops.draw(shops=((0, "storefront_d"), (2, "storefront_b_awning"), (4, "storefront_c"), (6, "storefront_a_awning")))
    shops.tank(176, 240)
    OldHouse(scene, houses, (480, 128), 8, 6, 4, "hers", 9).draw(behind=(3, 4))
    door = base.house_tile(houses, "door")
    kit.stand(scene, door, (608, 320), (door.width / 2, door.height))
    for x, seed in ((480, 2), (640, 7)):
        OldHouse(scene, houses, (x, 320), 3, 2, 1, "hers", seed).draw()
    street = base.Street(scene, None)
    old_tree(street, (48, 432))
    spots = Spots(
        father=(608, 322), policeman=(176, 386), walker=(204, 400), yeller=(72, 426), tree=None,
        mother=(506, 544), shut=(600, 544), up=(441, 200), cars=(464, 496),
    )  # fmt: skip
    spots.fill(street, houses)
    scene = street.drawn()
    # The houses further south stand before the street, so they cover a shadow that reaches them.
    for x, tint in ((32, "far west"), (480, "far")):
        OldHouse(scene, houses, (x, 576), 8, 8, 1, tint, 1).draw()
    return scene


# ---------------------------------------------------------------------------------- the planned corner ---


def planned(houses, walk):
    """The corner as planned, with sidewalks of `walk` pixels."""
    more = walk - 2 * TILE
    size = (768, 600 + 2 * more)
    up = Band(336 - walk, 336, 432, 432 + walk)
    across = Band(384, 384 + walk, 448 + walk, 448 + 2 * walk)
    corner = (up.begins % TILE, 0)
    scene = ground(size, corner, [up], [across], PLANNED, PARTS)
    house, shops = up.ends, up.begins - 384
    for x in (house, house + 224):
        put(scene, "yard_ground", (x, 384))
    put(scene, "doorstep", (house + 160, 384))
    tree = (40, 432 + more)
    put(scene, "tree_pit", tree)
    tank = (shops + 288, 144)  # the middle of its foot
    hers = (house, 0, house + 384, 320)
    yards = [(house, 320, house + 160, 384), (house + 224, 320, house + 384, 384)]
    blocks = [(shops, 0, shops + 384, 384), hers, *yards]
    shade = Shade(size).under(blocks, corner)
    for yard in yards:  # her house's shade in her yards
        shade.under([hers], corner, yard)
    # What of the tower's shadow passes the roof's front edge lies on the street, lower by the wall's height.
    shade.also("tower_shadow", (tank[0], tank[1] + 192), (384, size[1])).fall(scene)
    put(scene, "shops", (shops, 384))
    Shade(size).also("tower_shadow", tank, (0, 188)).fall(scene)
    put(scene, "tower", tank)
    put(scene, "her_house", (house, 320))
    for x in (house, house + 224):
        put(scene, "yard_wall", (x, 384))
    street = base.Street(scene, None)
    new_tree(street, tree)
    front, door, lanes = house + 192, shops + 224, across.road + 16
    if more:
        mother, shut, parked = (594, 624), (600, 592), 480
    else:
        mother, shut, parked = (506, 544), (600, 544), 457
    spots = Spots(
        father=(front, 322), policeman=(door, 386), walker=(door + 28, 400), yeller=(64, 426 + more), tree=tree,
        mother=mother, shut=shut, up=(parked, 200), cars=(lanes, lanes + 32),
    )  # fmt: skip
    spots.fill(street, houses)
    scene = street.drawn()
    # The houses further south stand before the street, so they cover a shadow that reaches them.
    for x in (shops, house):
        put(scene, "roof_12", (x, across.ends + 64))
    return scene


# ----------------------------------------------------------------------------------- the whole screens ---


class View:
    """What the game's screen of 640 by 360 holds of a street running across."""

    SIZE = (640, 360)
    MIDDLE = SIZE[1] // 2
    AHEAD = 46  # the camera looks this far ahead of her (`Stroller.CAMERA_LOOK_AHEAD`)

    def __init__(self, walk, house, her_x=SIZE[0] // 2 - AHEAD):
        """Sidewalks of `walk` pixels, with the house on the street's north side ending at the row `house`."""
        self.walk, self.house, self.her_x = walk, house, her_x
        self.road = house + walk
        self.far_walk = self.road + 2 * TILE
        self.far_house = self.far_walk + walk

    @classmethod
    def on_her(cls, walk):
        """Today's camera: she is in the middle of the screen's height, on the middle of the north sidewalk."""
        return cls(walk, cls.MIDDLE - walk // 2)

    @classmethod
    def on_the_street(cls, walk):
        return cls(walk, cls.MIDDLE - walk - TILE)

    def cut(self):
        """How much of the south sidewalk is under the screen's lower edge."""
        return max(0, self.far_house - self.SIZE[1])

    def scene(self, tiles, south=False):
        """The empty street along a block so many tiles long with her at its middle, and the house's west end.
        `south` is for a screen that shows the southern block deep enough to see what it shades beside it."""
        wide = tiles * TILE
        west = self.her_x - wide // 2
        band = 2 * self.walk + 3 * TILE
        ups = [Band(x, x + self.walk, x + self.walk + 3 * TILE, x + band) for x in (west - band, west + wide)]
        across = Band(self.house, self.road, self.far_walk, self.far_house)
        corner = (west % TILE, self.house)
        scene = ground(self.SIZE, corner, ups, [across], PLANNED, PARTS)
        lots = [(west, y, west + wide, y + TILE * 12) for y in (self.house - TILE * 12, self.far_house)][: 1 + south]
        Shade(self.SIZE).under(lots, corner).fall(scene)
        if self.house > 0:
            put(scene, f"front_{tiles}", (west, self.house))
        return scene, west

    def traffic(self, street):
        """She with the stroller on the north sidewalk, a car in each lane and a walker coming the other way."""
        her_y = self.house + self.walk // 2
        street.parent((self.her_x, her_y), "east")
        self.cars(street, 420, 160)
        street.walks((372, her_y + 8), "west", 5)

    def cars(self, street, west, east):
        car = base.Vehicle(base.FOLDER / "models", REAL, "car")
        street.vehicle(car, (west, self.road + 16), "west", police.GREY)
        street.vehicle(car, (east, self.road + 48), "east", police.BROWN)

    def van(self, street, x, y, way):
        street.vehicle(base.Vehicle(base.FOLDER / "models", REAL, "delivery_van"), (x, y), way)


VIEWS = {"two": View.on_her(64), "three": View.on_her(96), "moved": View.on_the_street(96)}


def screen(tiles, walk=2 * TILE):
    """The screen with the planned streets beside a block so many tiles long, with sidewalks of `walk`."""
    view = View.on_her(walk)
    scene, west = view.scene(tiles)
    put(scene, f"roof_{tiles}", (west, view.far_house + 64))
    street = base.Street(scene, None)
    view.traffic(street)
    street.walks((230, view.far_walk + 36), "east", 1, places.OTHER_COAT)
    return street.drawn()


def wider(view):
    """The screen beside a block of 12, with a van in the middle of the far sidewalk and a walker by its houses."""
    scene, west = view.scene(12)
    street = base.Street(scene, None)
    view.traffic(street)
    view.van(street, 400, view.far_walk + view.walk // 2, "east")
    street.walks((300, view.far_house - 14), "east", 1, places.OTHER_COAT)
    scene = street.drawn()
    put(scene, "roof_12", (west, view.far_house + 64))
    return scene


# --------------------------------------------------------------------------------- the hands ---


class Held:
    """The screen in two hands: her on one of the sidewalks, the two rings of the controls and a thumb on each."""

    RADIUS = 24  # `TouchControls.RING_RADIUS`, 48 on the glass
    ASIDE = 200  # `TouchControls.FOCUS_LEFT` and `FOCUS_RIGHT`, from the screen's middle
    THUMB = 100  # about 19 mm on a screen about 68 mm high, an estimate
    OVER_RING = 12  # how far a thumb's tip reaches over the top of its ring
    FINE = 4  # the hands are drawn this much larger and shrunk, since they are no pixels of the game

    UNDER = 60  # the rings' place under the screen's middle

    def __init__(self, upper):
        """Today's camera has her in the middle of the screen's height, on the upper sidewalk or the lower one."""
        self.upper = upper
        self.view = View(64, View.MIDDLE - 32 - (0 if upper else 128), View.SIZE[0] // 2)
        self.ring = View.MIDDLE + self.UNDER
        self.thumb = self.ring - self.RADIUS - self.OVER_RING

    def lost(self):
        """Of each sidewalk, how many rows are off the screen, under a ring and under a thumb, at the ring's middle."""
        view, high = self.view, View.SIZE[1]
        column = (
            self.hand((View.SIZE[0] * ZOOM, high * ZOOM), -1)
            .getchannel("A")
            .crop(
                ((View.SIZE[0] // 2 - self.ASIDE) * ZOOM, 0, (View.SIZE[0] // 2 - self.ASIDE) * ZOOM + 1, high * ZOOM)
            )
        )
        thumb = [column.getpixel((0, row * ZOOM)) > 60 for row in range(high)]
        found = {}
        for name, a, b in (("upper", view.house, view.road), ("lower", view.far_walk, view.far_house)):
            rows = range(max(a, 0), min(b, high))
            found[name] = {
                "off": b - a - len(rows),
                "ring": sum(abs(row + 0.5 - self.ring) < self.RADIUS for row in rows),
                "thumb": sum(thumb[row] for row in rows),
            }
        return found

    def scene(self, houses):
        view = self.view
        scene, west = view.scene(10, south=True)
        street = base.Street(scene, None)
        view.cars(street, 430, 210)
        upper, lower = view.house + view.walk // 2, view.far_walk + view.walk // 2
        if self.upper:
            view.van(street, 400, lower, "east")
        else:
            view.van(street, 260, upper, "west")
        street.parent((view.her_x, View.MIDDLE), "east")
        street.walks((view.her_x - 190, View.MIDDLE), "east", 1, places.OTHER_COAT)
        shouting(street, houses, (view.her_x + 180, View.MIDDLE), mirrored=True)
        scene = street.drawn()
        put(scene, "roof_deep", (west, view.far_house + 160))
        self.hold(scene, houses)
        return scene

    def hold(self, scene, houses):
        """The ring that steers on the left with its dot toward the east, Run on the right, and the thumbs."""
        times = ZOOM * self.FINE
        glass = Image.new("RGBA", (scene.width * self.FINE, scene.height * self.FINE), (255, 255, 255, 0))
        pen = ImageDraw.Draw(glass)
        left, right = ((View.SIZE[0] // 2 + side * self.ASIDE) * times for side in (-1, 1))
        y, r, line = self.ring * times, self.RADIUS * times, self.FINE
        pen.ellipse(
            (left - r - line, y - r - line, left + r + line, y + r + line), outline=(255, 255, 255, 89), width=2 * line
        )
        dot, out = 26 / 3 * self.FINE, 36 * self.FINE
        pen.ellipse((left + out - dot, y - dot, left + out + dot, y + dot), (255, 255, 255, 204))
        scene.alpha_composite(glass.resize(scene.size, Image.Resampling.LANCZOS))
        run = Image.open(houses / "run@1x.png").convert("RGBA").resize((100, 100), Image.Resampling.LANCZOS)
        run.putalpha(run.getchannel("A").point([round(v * 0.7) for v in range(256)]))
        scene.alpha_composite(run, (round(right / self.FINE) - 50, self.ring * ZOOM - 50))
        for side in (-1, 1):
            scene.alpha_composite(self.hand(scene.size, side))

    def hand(self, size, side):
        """A thumb, half see-through, from its tip over the ring down and out to the near corner."""
        times = ZOOM * self.FINE
        half = self.THUMB / 2 * times
        x, y = (View.SIZE[0] / 2 + side * self.ASIDE) * times, self.thumb * times + half
        corner = (View.SIZE[0] * (side > 0) * times, View.SIZE[1] * times)
        away = math.dist((x, y), corner)
        ux, uy = (corner[0] - x) / away, (corner[1] - y) / away
        end = (x + ux * away * 3, y + uy * away * 3)
        made = Image.new("RGBA", (size[0] * self.FINE, size[1] * self.FINE), (0, 0, 0, 0))
        pen = ImageDraw.Draw(made)
        for wide, color in ((half, (84, 52, 40, 170)), (half - 2 * times, (214, 160, 130, 128))):
            sx, sy = -uy * wide, ux * wide
            pen.polygon(
                [(x + sx, y + sy), (end[0] + sx, end[1] + sy), (end[0] - sx, end[1] - sy), (x - sx, y - sy)], color
            )
            pen.ellipse((x - wide, y - wide, x + wide, y + wide), color)
        return made.resize(size, Image.Resampling.LANCZOS)


HANDS = {"upper": Held(True), "lower": Held(False)}


# ------------------------------------------------------------------------------------- the measures ---


def rgb(code, share=1.0):
    return tuple(int(code[i : i + 2], 16) * share for i in (0, 2, 4))


# The colors of `corner.py` that a measure is read by: the drawn line, and stone on its face and its top.
LINE, STONE, STONE_TOP = rgb("3b2d32"), rgb("b9ac96", 0.84), rgb("b9ac96")
JOINT, YELLOW, ROUND = rgb("817361"), rgb("cfac5c"), rgb("20140f")


def near(pixel, *colors):
    """Whether a pixel is solid and one of the colors, to a few steps of 255."""
    return pixel[3] > 250 and any(max(abs(a - b) for a, b in zip(pixel, color, strict=False)) < 7 for color in colors)


def runs(flags):
    """Where each unbroken row of true ones begins and ends."""
    found, flags = [], [*flags, False]
    for n, here in enumerate(flags):
        if here and (n == 0 or not flags[n - 1]):
            found.append([n, n])
        if here:
            found[-1][1] = n + 1
    return found


class Read:
    """One part, its pixels asked by the column and by the row over its ground point."""

    def __init__(self, name):
        self.picture, self.foot = part(name), TABLE[name]["anchor"][1]

    def at(self, x, up):
        return self.picture.getpixel((x, self.foot - 1 - up))

    def up(self, x, low, high, *colors):
        """The runs of the colors in a column, as rows over the foot."""
        return [[low + a, low + b] for a, b in runs([near(self.at(x, up), *colors) for up in range(low, high)])]

    def along(self, up, x0, x1, *colors):
        return [[x0 + a, x0 + b] for a, b in runs([near(self.at(x, up), *colors) for x in range(x0, x1)])]

    def inked(self, rows=None):
        """The box of what is drawn inside the line round it, as x0, x1 and rows over the foot."""
        found = []
        for y in range(self.picture.height):
            up = self.foot - 1 - y
            if rows is None or rows[0] <= up < rows[1]:
                for x in range(self.picture.width):
                    pixel = self.picture.getpixel((x, y))
                    if pixel[3] > 250 and max(abs(a - b) for a, b in zip(pixel, ROUND, strict=False)) > 24:
                        found.append((x, up))
        xs, ups = zip(*found, strict=True)
        return min(xs), max(xs) + 1, min(ups), max(ups) + 1


def steps(spots):
    """The distance from each to the next, once when all are the same."""
    apart = sorted({b - a for a, b in itertools.pairwise(spots)})
    return apart[0] if len(apart) == 1 else apart


def measure():
    """Reads the sizes off the rendered parts and hands back what each is and was planned at."""
    hers, shops, yard, tower, tree = (Read(name) for name in ("her_house", "shops", "yard_wall", "tower", "tree"))
    found = []

    def note(what, got, planned, slack=0):
        found.append((what, got, planned))
        if not isinstance(got, (int, float)) or abs(got - planned) > slack:
            raise SystemExit(f"{what} measures {got} and was planned at {planned}")

    courses = [a for a, _b in hers.up(26, 12, 250, LINE)]
    note("a floor, from one course of stone to the next", steps(courses), 64)
    row = 2 * 64 + 36
    sides = [a for a, b in hers.along(row, 20, 364, LINE) if b - a == 1]
    note("a bay, from one window to the next", steps(sides[::3] if len(sides) % 3 == 0 else sides[::2]), 64)
    sill, lintel = (hers.up(56, 128 + low, 128 + high, STONE, STONE_TOP)[0] for low, high in ((10, 30), (50, 63)))
    note("a window, from its sill to its lintel", lintel[0] - sill[1], 33)
    note("a window's sill over the floor", sill[1] - 128, 20)
    left = hers.along(row, 40, 64, LINE)[0][0]
    right = hers.along(row, 66, 90, LINE)[-1][1]
    note("a window's width", right - left, 26)
    for name, house, middle in (("her door", hers, 192), ("the other house's door", shops, 224)):
        stones = house.up(middle - 9, 8, 62, STONE, STONE_TOP)
        note(f"{name}, its opening", stones[-1][0], 54)
        note(f"{name}, the head of its leaf", stones[0][0], 48)
        jambs = house.along(30, middle - 22, middle + 22, STONE)
        note(f"{name}, its width", jambs[-1][0] - jambs[0][1], 32)
    note("a shop's width", next(b - a for a, b in shops.along(61, 250, 384, STONE)), 128)
    for name, house in (("her house", hers), ("the house with the shops", shops)):
        solid = runs([house.picture.getpixel((4, y))[3] > 250 for y in range(house.picture.height)])[0]
        note(f"{name}, the top row of its roof on its lot", solid[0], 0)
        note(f"{name}, the last row of its front on its lot", solid[1], house.foot)
    note("a front yard's wall, its face", yard.up(80, 20, 40, STONE)[-1][1], 32, 1)
    x0, x1, low, high = tower.inked()
    note("the water tower, from its foot's front to the far rim of its top", high - low, 128, 1)
    x0, x1, _low, _high = tower.inked((70, 80))  # between two hoops
    note("the water tower's tank", x1 - x0, 54, 1)
    x0, x1, low, high = tree.inked()
    note("the tree's top", high, 72, 1)
    note("the tree's crown, its width", x1 - x0, 44, 1)
    widths = {up: tree.inked((up, up + 1)) for up in range(30, 72)}
    crown = min(up for up, box in widths.items() if box[1] - box[0] > 8)
    note("the tree's trunk, clear to", crown, 46, 1)
    cast = part("tower_shadow").getchannel("A").point(lambda v: 255 * (v > 127)).getbbox()
    dx, dy = TABLE["tower_shadow"]["anchor"]
    note("the tower's shadow, how far its top's middle falls to the west", round(dx - cast[0] - 27.5), 61, 1)
    note(
        "the tower's shadow, how far its top's middle falls to the south", round(cast[3] - dy - 27.5 * base.DOWN), 61, 1
    )
    slab = [a for a, _b in Read("paving").along(8, 0, 32, JOINT)]
    note("a paving slab", steps(slab) if len(slab) > 1 else 0, 16)
    note(
        "the yellow line",
        sum(len([1 for y in range(32) if near(part(f"road_line_{s}").getpixel((16, y)), YELLOW)]) for s in "ns"),
        4,
    )
    return found


def room():
    """How much a vehicle leaves free, worked out from the ground its tires stand on."""
    found = []
    (van, car), size = (base.MEASURES[name] for name in ("delivery_van", "car")), float(REAL)
    deep, wide, lane = (van["left"] + van["right"]) * size * base.DOWN, (van["left"] + van["right"]) * size, 32
    for walk in (64, 96):
        found.append((f"free on each side of the van across a sidewalk of {walk}", round((walk - deep) / 2, 1)))
    found.append(("free beside the van at the curb on a street running up, sidewalk 64", round(64 - wide, 1)))
    found.append(("free on each side of the van on a street running up, sidewalk 96", round((96 - wide) / 2, 1)))
    found.append(
        ("a car in its lane, free on each side", round((lane - (car["left"] + car["right"]) * size * base.DOWN) / 2, 1))
    )
    for name, view in VIEWS.items():
        found.append((f"of the far sidewalk under the screen's edge, '{WORDS[name]}'", view.cut()))
    for name, held in HANDS.items():
        for walk, lost in held.lost().items():
            rows = ", ".join(f"{rows} {over}" for over, rows in lost.items())
            found.append((f"rows of the {walk} sidewalk lost, of 64, '{WORDS[name]}'", rows))
    for name, ground, out in (("father", 44, 2), ("policeman", 43, 2)):
        made = Image.open(ART / f"{name}/stand_south.png").convert("RGBA").getchannel("A")
        top = made.point([255 * (v > 32) for v in range(256)]).getbbox()[1]
        found.append((f"the {name}'s head under the bar over the leaf (48)", 48 - (ground - top - out)))
    return found


# ---------------------------------------------------------------------------------------- the pages ---


def page(rows, path):
    """Pictures one under the other, each with its line of words in the margin under it."""
    margin, foot = 16, 46
    wide = max(scene.width for scene, _words in rows) + 2 * margin
    made = Image.new("RGB", (wide, margin + sum(scene.height + foot for scene, _words in rows)), kit.PAPER)
    pen, y = ImageDraw.Draw(made), margin
    for scene, words in rows:
        made.paste(scene.convert("RGB"), (margin, y))
        kit.writer(25)(pen, (margin + 2, y + scene.height + foot // 2), words, "lm")
        y += scene.height + foot
    kit.keep(made, path)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--houses", type=Path, required=True, help="the game's drawings at 1x")
    parser.add_argument("--out", type=Path, default=FOLDER, help="the folder the pictures go to")
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    for what, got, meant in measure():
        print(f"{what}: {got} (planned {meant})")
    for what, got in room():
        print(f"{what}: {got}")
    corners = {
        "1b-today": today(options.houses),
        "2-the-plan": planned(options.houses, 64),
        "3-wider-sidewalks": planned(options.houses, 96),
    }
    for name, scene in corners.items():
        page([(scene, WORDS[name])], options.out / f"{name}.png")
    page([(screen(tiles), WORDS[tiles]) for tiles in (10, 12, 16)], options.out / "4-whole-screens.png")
    page(
        [(wider(view), WORDS[name]) for name, view in VIEWS.items()], options.out / "5-whole-screen-wider-sidewalks.png"
    )
    hands = [(held.scene(options.houses), WORDS[name]) for name, held in HANDS.items()]
    page(hands, options.out / "6-lower-sidewalk-and-thumbs.png")
    wide = [(screen(tiles, 3 * TILE), WORDS[f"{tiles} wide"]) for tiles in (10, 12, 16)]
    page(wide, options.out / "7-whole-screens-wider-sidewalks.png")


if __name__ == "__main__":
    main()
