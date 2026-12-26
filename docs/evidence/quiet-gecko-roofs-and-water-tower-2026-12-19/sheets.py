"""Puts the pictures together from the parts in `renders/`.

    uv run python sheets.py --today DIR [--renders DIR] [--out DIR] [--only NAME ...] [--before DIR]

Run from the repository root. `--today` holds the game's drawings of today as `tools/svg-preview.sh --scale 1` writes
them (the README has the command). The fronts, the streets and the pages with words are those of `sheets.py` in the
folder `azure-lynx-all-the-fronts-2026-12-19`, run from there, with the roofs of this folder over the fronts.
"""

import argparse
import importlib.util
import json
import math
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFont

sys.dont_write_bytecode = True
FOLDER = Path(__file__).resolve().parent
FRONTS = FOLDER.parent / "azure-lynx-all-the-fronts-2026-12-19"
spec = importlib.util.spec_from_file_location("fronts_sheets", FRONTS / "sheets.py")
fronts = importlib.util.module_from_spec(spec)
spec.loader.exec_module(fronts)
first, sheet, kit, House = fronts.first, fronts.sheet, fronts.kit, fronts.House
TILE, ZOOM, NEAR, BAY, FLOOR = fronts.TILE, fronts.ZOOM, fronts.NEAR, fronts.BAY, fronts.FLOOR
ROOFS = Path("art/illustrated/roof-equipment")  # what stands on the game's roofs today

SHADE = sheet.SHADE
LOT = 10 * TILE  # a block's depth
# A roof is the house's color, as in the game, drained toward the gray of old roofing felt.
FELT, DRAINED = (0x8C, 0x88, 0x82), 0.42
BURNT, BLACKENED = (0x2E, 0x2A, 0x2C), 0.72  # `Palette.burnt()`
# Where the walls round a roof end on it, in pixels from its edges, and how far their own shadow reaches.
FAR, SIDE, FRONT, WALL_SHADE = 10, 5, 10, 4
RISE, FALL = 0.766, 0.5  # how much of a height the camera shows, and how far its shadow falls each way
LEDGE = (-7, -2)  # the rows of a front's ledge that are its level top, from the head of its wall


def roof_color(code, burnt=False):
    own = [int(code[i : i + 2], 16) for i in (0, 2, 4)]
    made = [a * (1 - DRAINED) + b * DRAINED for a, b in zip(own, FELT, strict=True)]
    if burnt:
        made = [a * (1 - BLACKENED) + b * BLACKENED for a, b in zip(made, BURNT, strict=True)]
    return "".join(f"{round(v):02x}" for v in made)


class Kit:
    """The parts as rendered, by name."""

    def __init__(self, renders):
        self.renders = renders
        self.table = json.loads((renders / "parts.json").read_text())

    def part(self, name):
        return Image.open(self.renders / f"{name}.png").convert("RGBA")

    def put(self, scene, name, at, times):
        """A thing with the middle of its foot at a point, in pixels of the game."""
        made, (dx, dy) = self.part(name), self.table[name]["foot"]
        kit.lay(scene, first.larger(made, times), (round((at[0] - dx) * times), round((at[1] - dy) * times)))

    def cast(self, size, name, at, times):
        """The shadow of a thing as a mask."""
        mask = Image.new("L", size)
        pen, shadow = ImageDraw.Draw(mask), self.table[name]["shadow"]
        for rings, fill in ((shadow["outlines"], 255), (shadow["gaps"], 0)):
            for ring in rings:
                pen.polygon([((at[0] + x) * times, (at[1] + y) * times) for x, y in ring], fill)
        return mask


def darkened(scene, mask):
    black = Image.new("RGBA", scene.size, (0, 0, 0, 255))
    black.putalpha(mask.point([round(v * SHADE) for v in range(256)]))
    scene.alpha_composite(black)


def start(corner, size):
    """Where in the covering's pattern a house's roof begins, in whole tiles both ways, by where the house stands. So no
    two houses beside each other have the same patches at the same place; a wall stands between them, and no seam has to
    meet another."""
    n = corner[0] // TILE
    return (n * 7 + 5) * TILE % size[0], (n * 3 + corner[1] // TILE) * TILE % size[1]


class Roof:
    """One house's roof, `wide` by `deep` pixels of the game, and what stands on it: (name, x, y), the middle of its foot
    from the roof's north-west corner."""

    def __init__(self, kit_, wide, deep, color, things=(), burnt=False, hole=None):
        self.kit, self.wide, self.deep, self.color, self.burnt, self.hole = kit_, wide, deep, color, burnt, hole
        self.things = sorted(things, key=lambda one: one[2])

    def surface(self, corner=(0, 0)):
        """The covering and its edges, for a roof whose corner is at `corner`."""
        end = "_burnt" if self.burnt else ""
        made = Image.new("RGBA", (self.wide, self.deep))
        tile = fronts.multiplied(self.kit.part(f"surface{end}"), roof_color(self.color, self.burnt), 1.0)
        from_x, from_y = start(corner, tile.size)
        for x in range(-from_x, self.wide, tile.width):
            for y in range(-from_y, self.deep, tile.height):
                kit.lay(made, tile, (x, y))
        if self.hole:
            hole, (dx, dy) = self.kit.part("hole_burnt"), self.kit.table["hole_burnt"]["foot"]
            kit.lay(made, hole, (self.hole[0] - dx, self.hole[1] - dy))
        for x in range(0, self.wide, TILE):
            kit.lay(made, self.kit.part(f"edge_south{end}"), (x, self.deep - TILE))
            kit.lay(made, self.kit.part(f"edge_north{end}"), (x, 0))
        for y in range(0, self.deep, TILE):
            kit.lay(made, self.kit.part(f"edge_west{end}"), (0, y))
            kit.lay(made, self.kit.part(f"edge_east{end}"), (self.wide - TILE, y))
        return made

    def walls_shade(self, size, at, times):
        """What its far wall and its eastern one shade, a part of what the game would lay in one with the rest."""
        mask = Image.new("L", size)
        x0, y0 = at[0] + SIDE, at[1] + FAR
        x1, y1, s = at[0] + self.wide - SIDE, at[1] + self.deep - FRONT, WALL_SHADE
        ring = [(x0, y0), (x1, y0), (x1, y1), (x1 - s, y1), (x1 - s, y0 + s), (x0, y0 + s)]
        ImageDraw.Draw(mask).polygon([(x * times, y * times) for x, y in ring], 255)
        return mask

    def cast(self, size, at, times):
        """The shadows of everything on it, with its corner at a point."""
        mask = Image.new("L", size)
        for name, x, y in self.things:
            mask = ImageChops.lighter(mask, self.kit.cast(size, name, (at[0] + x, at[1] + y), times))
        return mask

    def lay(self, scene, at, times, more=None):
        """Draws the roof with its corner at a point: its covering, all that shades it, then what stands on it. `more` is
        shade that falls on it from elsewhere."""
        kit.lay(scene, first.larger(self.surface(at), times), (at[0] * times, at[1] * times))
        mask = ImageChops.lighter(self.cast(scene.size, at, times), self.walls_shade(scene.size, at, times))
        if more:
            mask = ImageChops.lighter(mask, more)
        darkened(scene, within(mask, (at[0], at[1], at[0] + self.wide, at[1] + self.deep), times))
        for name, x, y in self.things:
            self.kit.put(scene, name, (at[0] + x, at[1] + y), times)


def within(mask, box, times):
    made = Image.new("L", mask.size)
    box = tuple(round(v * times) for v in box)
    box = (max(box[0], 0), max(box[1], 0), min(box[2], mask.width), min(box[3], mask.height))
    if box[0] < box[2] and box[1] < box[3]:
        made.paste(mask.crop(box), box)
    return made


def moved(mask, down, times):
    made = Image.new("L", mask.size)
    made.paste(mask, (0, round(down * times)))
    return made


class Row:
    """Houses side by side: (the house, its bay, how far its wall stands back from the sidewalk, its roof, its lot's
    depth). Each roof reaches from its wall's head to its lot's far edge."""

    def __init__(self, houses, line, times):
        self.houses, self.line, self.times = houses, line, times

    def corner(self, one):
        house, bay, back, roof, _lot = one
        return bay * BAY, self.line - back - house.high - roof.deep

    def on_the_street(self, size):
        """What passes the roofs' front edges and lies on the ground, lower by the height of the wall."""
        mask = Image.new("L", size)
        for one in self.houses:
            house, _bay, back, roof, _lot = one
            fallen = moved(roof.cast(size, self.corner(one), self.times), house.high, self.times)
            below = within(fallen, (0, self.line - back, size[0] / self.times, size[1] / self.times), self.times)
            mask = ImageChops.lighter(mask, below)
        return mask

    def from_beside(self, size, one):
        """What falls on a roof from the next one east: the one tile a taller house shades, and the shadows of the
        things there, lower by the difference of the two walls."""
        mask, (x, y) = Image.new("L", size), self.corner(one)
        house, bay, back, roof, _lot = one
        for other in self.houses:
            if other[1] != bay + house.bays:
                continue
            higher = (other[0].high + other[2]) - (house.high + back)
            if higher > 0:
                t = self.times
                box = ((x + roof.wide - TILE) * t, (y + TILE) * t, (x + roof.wide) * t - 1, (y + roof.deep) * t)
                ImageDraw.Draw(mask).rectangle(box, 255)
            if higher >= 0:
                fallen = moved(other[3].cast(size, self.corner(other), self.times), higher, self.times)
                mask = ImageChops.lighter(mask, fallen)
        return mask

    def lay(self, scene):
        for one in self.houses:
            house, bay, back, roof, _lot = one
            corner, beside = self.corner(one), self.from_beside(scene.size, one)
            roof.lay(scene, corner, self.times, beside)
            made = first.larger(house.drawn(), self.times)
            kit.lay(scene, made, (bay * BAY * self.times, (self.line - back - house.foot) * self.times))
            # The ledge of the front is drawn over the roof's near edge, and what falls across that edge falls on it too.
            mask, head = ImageChops.lighter(roof.cast(scene.size, corner, self.times), beside), self.line - back - house.high
            top = (corner[0], head + LEDGE[0], corner[0] + roof.wide, head + LEDGE[1])
            darkened(scene, within(mask, top, self.times))


class Street(fronts.Scene):
    """A street of the fronts' folder, a whole block deep, with these roofs. `ROOFS` is what stands on them: for each
    house, by its first bay, (things, the hole a fire burned)."""

    LINE, HIGH = 352, 508
    ROOFS, KIT, LOTS = {}, None, {}

    def __init__(self, houses, yards=()):
        line, size = self.LINE, (self.WIDE, self.HIGH)
        across = sheet.Band(line, line + 64, line + 128, line + 192)
        scene = sheet.ground(size, (0, line % TILE), [], [across], sheet.PLANNED, sheet.PARTS)
        standing = []
        for house, bay, back in houses:
            things, hole = self.ROOFS.get(bay, ((), None))
            deep = self.LOTS.get(bay, LOT) - back - house.high
            roof = Roof(self.KIT, house.wide, deep, fronts.WALLS[house.color], things, house.burnt, hole)
            standing.append((house, bay, back, roof, self.LOTS.get(bay, LOT)))
        row = Row(standing, line, ZOOM)
        shade = sheet.Shade(size).under([(-64, line - LOT, self.WIDE + 64, line)], (0, line % TILE))
        shade.mask = ImageChops.lighter(shade.mask, row.on_the_street(scene.size))
        shade.fall(scene)
        for house, bay, back in houses:
            if back:
                sheet.put(scene, "doorstep", ((bay + house.bays // 2) * BAY, line))
        row.lay(scene)
        for parts, name, bay in yards:
            made, (dx, dy) = parts.part(name), parts.table[name]["foot"]
            kit.stand(scene, made, (bay * BAY, line - 64), (dx, dy))
        self.street = sheet.base.Street(scene, None)
        self.van = sheet.base.Vehicle(sheet.base.FOLDER / "models", sheet.REAL, "delivery_van")


def few(roofs, houses, over=0, times=ZOOM, walk=14, top=0):
    """Some houses with their roofs on a strip of sidewalk: (house, bay, roof). `over` rows are left free over the roofs
    and `top` are cut away."""
    line = over + max(house.high + roof.deep for house, _bay, roof in houses)
    wide = max(bay * BAY + house.wide for house, bay, _roof in houses)
    scene, paving = Image.new("RGBA", (wide, line + walk)), sheet.part("paving")
    for x in range(0, wide, TILE):
        for y in range(line % TILE - TILE, line + walk, TILE):
            kit.lay(scene, paving, (x, y))
    scene = first.larger(scene, times)
    row = Row([(house, bay, 0, roof, None) for house, bay, roof in houses], line, times)
    mask = Image.new("L", scene.size)
    ImageDraw.Draw(mask).rectangle((0, line * times, *scene.size), 255)
    darkened(scene, mask)
    row.lay(scene)
    return scene.crop((0, top * times, *scene.size))


def plain(parts, bays, floors, color, rows, burnt=False):
    """A house whose fronts are only windows and a door, for what is over them."""
    looks = ["dark_plant", "lit_lamp", "dark_cat", "dark_drawn", "lit_books", "dark_flowers", "lit_kitchen"]
    house = House(parts, bays, floors, color, pipes="", burnt=burnt)
    if burnt:
        house.row(" ".join(["door_burnt", *["burnt"] * (bays - 1)]))
        for floor in range(1, floors):
            house.row(" ".join(["burnt_top" if floor == floors - 1 else "burnt"] * bays), floor)
        return house
    house.row(" ".join(rows) if rows else " ".join(["door_green", *(looks[k % 7] for k in range(bays - 1))]))
    for floor in range(1, floors):
        house.row(" ".join(looks[(k * 2 + floor * 3) % 7] for k in range(bays)), floor)
    return house


# ---------------------------------------------------------------------------------- today's ---

# What stands on a roof today: its picture, how large the game draws it (`Building._roof_equipment_scale()`).
TODAY = {
    "water_tower": ("water_tank", 1.0), "skylight_long": ("skylight_long", 1.0), "skylight_small": ("skylight_pyramid", 1.0),
    "stair_house": ("service_bulkhead", 4 / 3), "air_handler": ("hvac_large", 1.0), "condenser": ("condenser", 1.0),
    "blower_a": ("industrial_vent", 2 / 3), "mushroom": ("exhaust_fan", 2 / 3), "flues": ("vent_stack", 2 / 3),
    "pipe_run": ("pipe_manifold", 2 / 3), "duct": ("duct_run", 1.0),
}  # fmt: skip


class Today:
    """The game's own pictures of a roof and of what stands there."""

    FALL, DEEP = 0.65, 8  # `RoofSilhouettes`: how far a point's shadow falls for each pixel it stands up, and its depth

    def __init__(self, folder):
        self.folder = folder

    def tile(self, name):
        return Image.open(self.folder / f"{name}@1x.png").convert("RGBA")

    def thing(self, name):
        made = Image.open(ROOFS / f"{TODAY[name][0]}.png").convert("RGBA")
        if name == "blower_a":
            made.alpha_composite(self.tile("industrial_vent_rotor").resize((14, 14)), (22, 15))
        return made, TODAY[name][1]

    def put(self, scene, name, at, times):
        made, scale = self.thing(name)
        size = tuple(round(v * scale * times) for v in made.size)
        kit.lay(scene, made.resize(size, kit.HARD), (round(at[0] * times - size[0] / 2), round(at[1] * times - size[1])))

    def cast(self, scene, name, at, times):
        """The shadow the game gives it: its outline pressed flat along the light."""
        made, scale = self.thing(name)
        alpha, mask = made.getchannel("A"), Image.new("L", scene.size)
        pen = ImageDraw.Draw(mask)
        solid = [(x, y) for y in range(made.height) for x in range(made.width) if alpha.getpixel((x, y)) > 127]
        ground = max(y for _x, y in solid) + 1
        for x, y in solid:
            h = (ground - y) * scale
            px, py = at[0] + (x - made.width / 2) * scale - h * self.FALL, at[1] + h * self.FALL
            box = (px * times, (py - self.DEEP * scale) * times, (px + scale) * times, py * times)
            pen.rectangle(box, 255)
        return mask

    @staticmethod
    def blackened(code):
        mixed = [int(code[i : i + 2], 16) * (1 - BLACKENED) + b * BLACKENED for i, b in zip((0, 2, 4), BURNT, strict=True)]
        return "".join(f"{round(v):02x}" for v in mixed)

    def house(self, columns, floors, rows, color, things=(), times=ZOOM, over=0, burnt=False, walk=8):
        """A house of today: `things` as (name, x, y) from its roof's corner."""
        line = over + (floors + rows) * TILE
        scene = Image.new("RGBA", (columns * TILE, line + walk))
        own = roof = fronts.WALLS[color]
        share = fronts.WALL_SHARE_TODAY
        if burnt:
            roof = self.blackened(own)
        walkway = Image.open(sheet.police.ART / "tiles/sidewalk.png").convert("RGBA")
        for c in range(columns):
            x = c * TILE
            for y in range(over % TILE - TILE, over, TILE):
                kit.lay(scene, walkway, (x, y))
            kit.lay(scene, walkway, (x, line))
            for r in range(rows):
                y = over + r * TILE
                kit.lay(scene, fronts.multiplied(self.tile("roof"), roof, 1.0), (x, y))
                south = f"roof_edge_s_burnt{'_b' if c % 2 else ''}" if burnt else "roof_edge_s"
                for edge, here in ((south, r == rows - 1), ("roof_edge_n", r == 0), ("roof_edge_w", c == 0),
                                   ("roof_edge_e", c == columns - 1)):  # fmt: skip
                    if here:
                        kit.lay(scene, self.tile(edge), (x, y))
            for f in range(floors):
                y = line - (f + 1) * TILE
                kit.lay(scene, fronts.multiplied(self.tile("wall"), own, share), (x, y))
                if f:
                    look = "window_burnt" if burnt else "window_lit" if (f + c) % 3 == 0 else "window_dark"
                    kit.lay(scene, self.tile(look), (x, y))
                else:
                    kit.lay(scene, self.tile("wall_base"), (x, y))
            if c == 1:
                door = self.tile("entrance_door_burnt" if burnt else "entrance_door")
                kit.lay(scene, door, (x, line - door.height))
        scene = first.larger(scene, times)
        mask = Image.new("L", scene.size)
        for name, x, y in things:
            mask = ImageChops.lighter(mask, self.cast(scene, name, (x, over + y), times))
        darkened(scene, within(mask, (0, over, columns * TILE, over + rows * TILE), times))
        for name, x, y in things:
            self.put(scene, name, (x, over + y), times)
        return scene

    def alone(self, name, color="straw", times=ZOOM, size=(64, 60), burnt=False):
        """One thing of today on a piece of today's roof."""
        own = self.blackened(fronts.WALLS[color]) if burnt else fronts.WALLS[color]
        tile = fronts.multiplied(self.tile("roof"), own, 1.0)
        scene = Image.new("RGBA", size)
        for x in range(0, size[0], TILE):
            for y in range(0, size[1], TILE):
                kit.lay(scene, tile, (x, y))
        scene, at = first.larger(scene, times), (size[0] * 0.58, size[1] - 16)
        darkened(scene, self.cast(scene, name, at, times))
        self.put(scene, name, at, times)
        return scene


# ---------------------------------------------------------------------------------- the pages ---


def alone(roofs, name, color="straw", times=ZOOM):
    """One thing on a piece of roof, with its shadow."""
    made, (dx, dy), shadow = roofs.part(name), roofs.table[name]["foot"], roofs.table[name]["shadow"]
    points = [p for ring in shadow["outlines"] for p in ring]
    west = max(dx, -min(x for x, _y in points)) + 5
    south = max(made.height - dy, max(y for _x, y in points)) + 5
    size = (round(west + made.width - dx + 5), round(dy + 5 + south))
    burnt = name.endswith("burnt")
    surface = fronts.multiplied(roofs.part("surface_burnt" if burnt else "surface"), roof_color(fronts.WALLS[color], burnt), 1.0)
    scene, at = first.larger(surface.crop((0, 40, size[0], 40 + size[1])), times), (round(west), dy + 5)
    darkened(scene, roofs.cast(scene.size, name, at, times))
    roofs.put(scene, name, at, times)
    return scene


def page(rows, path):
    """A page of pictures with their words, each picture's place at least as wide as its words."""
    font = ImageFont.load_default(22)

    def room(picture, words):
        made = Image.new("RGB", (max(picture.width, math.ceil(font.getlength(words)) + 6), picture.height), kit.PAPER)
        made.paste(picture.convert("RGB"), (0, 0))
        return made, words

    first.page([[room(*one) for one in row] for row in rows], path)


NAMES = {
    "water_tower": "Water tower", "chimney": "Chimney", "chimney_small": "Small chimney", "skylight_long": "Skylight",
    "skylight_small": "Small skylight", "stair_house": "Stair house", "air_handler": "Large cooler", "condenser": "Cooler",
    "blower_a": "Blower", "mushroom": "Hooded fan", "flues": "Flues", "pipe_run": "Gas pipes",
}  # fmt: skip
ORDER = [["chimney", "chimney_small", "skylight_long", "skylight_small", "stair_house"],
         ["air_handler", "condenser", "blower_a", "mushroom", "flues", "pipe_run"]]  # fmt: skip


def things(roofs, _parts, today, out):
    """Everything that stands on a roof, beside today's."""
    rows = []
    for names in ORDER:
        old = [n for n in names if n in TODAY]
        rows.append([(today.alone(n, size=(80, 84 if n == "stair_house" else 56)), f"Today: {NAMES[n].lower()}") for n in old])
        rows.append([(alone(roofs, n), NAMES[n]) for n in names])
    page(rows, out / "things.png")
    large = [[(alone(roofs, n, times=NEAR), NAMES[n]) for n in row] for row in
             (ORDER[0][:3], ORDER[0][3:], ORDER[1][:3], ORDER[1][3:])]  # fmt: skip
    page(large, out / "things-large.png")


def coolers(before, roofs, out):
    """The two coolers of the round before, `before`, beside these."""
    rows = [[(alone(kit_, n, times=times), f"{words}: {NAMES[n].lower()}") for kit_, words in ((before, "Before"), (roofs, "Now"))]
            for times in (ZOOM, NEAR) for n in ("air_handler", "condenser")]  # fmt: skip
    page([rows[0] + rows[1], rows[2], rows[3]], out / "coolers.png")


def tower(roofs, parts, today, out):
    """The water tower on a house of two floors, beside today's, and large."""
    house = plain(parts, 4, 2, "clay", ["door_green", "lit_kitchen", "dark_flowers", "dark_plant"])
    roof = Roof(roofs, 4 * BAY, 6 * TILE, fronts.WALLS["clay"], [("water_tower", 152, 130)])
    old = today.house(8, 2, 6, "clay", [("water_tower", 152, 130)])
    page([[(few(roofs, [(house, 0, roof)]), "The water tower on a house of two floors"), (old, "Today")]], out / "tower.png")
    large = [(alone(roofs, "water_tower", "clay", NEAR), "Three times as large"),
             (today.alone("water_tower", "clay", NEAR, (96, 92)), "Today")]  # fmt: skip
    page([large], out / "tower-large.png")


LOW = [("chimney", 60, 48), ("skylight_long", 196, 40)]


def low(roofs, parts, _today, out):
    """The question: a roof of two rows, bare or not."""
    pictures = []
    for things_on_it, words in (((), "A   Bare"), (LOW, "B   With a chimney and a skylight")):
        house = plain(parts, 4, 1, "straw", ["door_blue", "dark_plant", "lit_flowers", "dark_cooler"])
        pictures.append((few(roofs, [(house, 0, Roof(roofs, 4 * BAY, 2 * TILE, fronts.WALLS["straw"], things_on_it))]), words))
    page([pictures], out / "low-roofs.png")


def itself(roofs, parts, today, out):
    """The roof alone: its covering, its edges, the joint between two houses, round a court, the burnt one."""
    for times, name in ((ZOOM, "roof"), (NEAR, "roof-large")):
        def new(bays, floors, color, rows, burnt=False, hole=None, at=0):
            house = plain(parts, bays, floors, color, None, burnt)
            return house, at, Roof(roofs, bays * BAY, rows * TILE, fronts.WALLS[color], (), burnt, hole)
        bare = few(roofs, [new(4, 1, "clay", 5)], times=times)
        even = few(roofs, [new(2, 1, "clay", 4), new(2, 1, "dust", 4, at=2)], times=times)
        step = few(roofs, [new(2, 1, "straw", 4), new(2, 2, "umber", 2, at=2)], times=times)
        fire = few(roofs, [new(3, 1, "ash", 4, True, (118, 70))], times=times)
        rows = [
            [(today.house(6, 1, 4, "clay", times=times), "Today"), (bare, "New")],
            [(even, "Two houses side by side"), (step, "One higher than the other")],
            [(around(roofs, parts, times), "A court in a block: one row of roof north and south of it")],
            [(fire, "Burnt")],
            [(today.house(6, 1, 4, "sand", times=times, burnt=True), "Today: burnt")],
        ]
        if times == NEAR:
            rows = [[pair] for pair in (*rows[1], rows[2][0], rows[3][0])]
        else:
            rows[3] += rows.pop()
        page(rows, out / f"{name}.png")


def around(roofs, parts, times):
    """A block of ten by ten tiles with a court of four by four in it, as the plan has it: houses of one floor and one
    row of roof north and south of the court, a wing on either side, and one passage in from the street. It is one roof,
    laid cell by cell: an edge where it ends, a corner piece where only the cell across the corner is missing."""
    court, passage, color = (2, 3, 6, 7), 4, "sand"
    cells = {(c, r) for c in range(10) for r in range(8)}
    cells -= {(c, r) for c in range(court[0], court[2]) for r in range(1, court[3])} | {(passage, court[3])}
    wide, line = 10 * TILE, 10 * TILE
    scene, paving = Image.new("RGBA", (wide, line + 14)), sheet.part("paving")
    for x in range(0, wide, TILE):
        for y in range(0, scene.height, TILE):
            kit.lay(scene, paving, (x, y))
    scene = first.larger(scene, times)

    def shaded(*rings):
        mask = Image.new("L", scene.size)
        for ring in rings:
            ImageDraw.Draw(mask).polygon([(x * times, y * times) for x, y in ring], 255)
        darkened(scene, mask)

    def boxed(x0, y0, x1, y1):
        e = 1 / times
        return (x0, y0), (x1 - e, y0), (x1 - e, y1 - e), (x0, y1 - e)

    x0, y0, x1, y1 = (v * TILE for v in court)
    gap = passage * TILE
    shaded(  # on the ground: one tile from every wall, and the passage, which is no wider
        [(x0, y0), (x1, y0), (x1, y1), (gap + TILE, y1), (gap, y1 + TILE), (gap, y1), (x1 - TILE, y1), (x1 - TILE, y0 + TILE), (x0, y0 + TILE)],
        [(gap + TILE, y1), (gap + TILE, line), (gap, line), (gap, y1 + TILE)],
        boxed(0, line, wide, line + 14),
    )  # fmt: skip
    laid, tile = Image.new("RGBA", (wide, line + 14)), fronts.multiplied(roofs.part("surface"), roof_color(fronts.WALLS[color]), 1.0)
    sides = {"north": (0, -1), "south": (0, 1), "west": (-1, 0), "east": (1, 0)}
    for c, r in sorted(cells):
        x, y = c * TILE, r * TILE
        kit.lay(laid, tile.crop((x, y, x + TILE, y + TILE)), (x, y))
        there = {name: (c + dx, r + dy) in cells for name, (dx, dy) in sides.items()}
        for name in ("north", "west", "east", "south"):
            if not there[name]:
                kit.lay(laid, roofs.part(f"edge_{name}"), (x, y))
        for down, across in ((d, a) for d in ("north", "south") for a in ("west", "east")):
            corner = (c + sides[across][0], r + sides[down][1])
            if there[down] and there[across] and corner not in cells:
                kit.lay(laid, roofs.part(f"inner_{down}_{across}"), (x, y))
    kit.lay(scene, first.larger(laid, times), (0, 0))
    far, side, s, near = FAR, SIDE, WALL_SHADE, y1 + TILE - FRONT
    shaded(  # on the roof, from the walls round it
        boxed(side, far, wide - side, far + s), boxed(wide - side - s, far + s, wide - side, near),
        boxed(x0 - side - s, TILE, x0 - side, y1 + far), boxed(x0 - side, y1 + far, gap - side, y1 + far + s),
        boxed(gap - side - s, y1 + far + s, gap - side, near), boxed(gap + TILE + side, y1 + far, x1 + side, y1 + far + s),
    )  # fmt: skip
    for half_bays, x, foot, row in (
        (4, x0, y0, "door_black lit_flowers"), (4, 0, line, "dark_plant lit_lamp"),
        (5, gap + TILE, line, "door_green dark_drawn"),
    ):  # fmt: skip
        house = House(parts, math.ceil(half_bays / 2), 1, color, pipes="")  # half a bay is a blank wall
        house.row(row)
        made = house.drawn().crop((0, 0, half_bays * TILE, house.high + 2 * house.ROOM))
        made.paste((51, 46, 51, 255), (made.width - 1, house.ROOM, made.width, house.foot))
        kit.lay(scene, first.larger(made, times), (x * times, (foot - house.foot) * times))
    return scene


def network(cells):
    """The ducts over some tiles, farthest first: (name, column, row from the north)."""
    made = []
    for c, r in sorted(cells, key=lambda one: one[1]):
        links = sum(bit for bit, (dx, dy) in ((1, (-1, 0)), (2, (1, 0)), (4, (0, 1)), (8, (0, -1))) if (c + dx, r + dy) in cells)
        made.append((f"duct_{links:02d}", c * TILE + 16, r * TILE + 16))
    return made


RUN = {(1, 1), (2, 1), (3, 1), (3, 2), (3, 3), (4, 2), (5, 2), (6, 2), (6, 1)}


def ducts(roofs, parts, today, out):
    """A net of ducts on a workshop's roof."""
    house = plain(parts, 4, 1, "umber", ["door_steel", "dark_plant", "dark_drawn", "dark_plant"])
    roof = Roof(roofs, 4 * BAY, 5 * TILE, fronts.WALLS["umber"], network(RUN))
    pictures = [(few(roofs, [(house, 0, roof)]), "Ducts on a workshop"), (today.alone("duct", "umber", size=(96, 64)), "Today: one picture, cut")]
    large = [(few(roofs, [(house, 0, roof)], times=NEAR).crop((0, 0, 8 * TILE * NEAR, 5 * TILE * NEAR)), "Three times as large")]
    page([pictures, large], out / "ducts.png")


def burnt(roofs, _parts, today, out):
    """What stands on a burnt roof, under what the game shows there today, which is the same as on any roof."""
    names = [n for n in roofs.table if n.endswith("_burnt") and n != "hole_burnt"]
    old = [n for n in (one.removesuffix("_burnt") for one in names) if n in TODAY]
    sizes = {"water_tower": (96, 104), "stair_house": (80, 84)}
    rows = [[(today.alone(n, "sand", size=sizes.get(n, (80, 56)), burnt=True), f"Today: {NAMES[n].lower()}") for n in old],
            [(alone(roofs, n, "sand"), NAMES[n.removesuffix("_burnt")]) for n in names]]  # fmt: skip
    page(rows, out / "burnt-things.png")
    large = [(alone(roofs, n, "sand", NEAR), NAMES[n.removesuffix("_burnt")]) for n in names]
    page([large[:2], large[2:4], large[4:]], out / "burnt-things-large.png")


# What stands on the streets' roofs, by the house's first bay.
DAY = {
    0: ([("stair_house", 250, 88), ("chimney", 44, 56), ("flues", 112, 92), ("mushroom", 170, 60)], None),
    5: ([], None),
    10: ([], None),
}
LATER = {
    0: ([("chimney", 280, 52), ("skylight_long", 190, 84), ("mushroom", 70, 60), ("pipe_run", 112, 96)], None),
    5: ([("stair_house", 60, 88), ("skylight_long", 190, 60)], None),
    9: ([("chimney_burnt", 160, 54)], (84, 74)),
    12: ([], None),
}
TOWER = {
    0: ([("water_tower", 206, 134), ("chimney", 46, 60), ("skylight_small", 112, 140), ("mushroom", 284, 60)], None),
    5: ([("stair_house", 160, 88), ("chimney_small", 270, 56), ("flues", 56, 90)], None),
    10: ([*((n, x + 32, y + 64) for n, x, y in network(RUN)), ("air_handler", 120, 48), ("blower_a", 270, 160), ("condenser", 50, 150)], None),
}


def with_tower(parts):
    """A street with houses of two floors on a whole block's depth, the ones that can carry a tower."""
    west = House(parts, 5, 2, "clay")
    west.row("shop_bread - door_black lit_flowers -").row("dark_plant lit_lamp dark_cat lit_books dark_drawn", 1)
    west.put("window_dark_plant_bars", 4)
    middle = House(parts, 5, 3, "sand")
    middle.row("shop_pharmacy - door_green shop_cafe -")
    middle.row("lit_kitchen dark_drawn dark_flowers lit_blind dark_plant", 1)
    middle.row("dark_cat lit_books dark_drawn dark_cooler lit_lamp", 2)
    east = House(parts, 5, 2, "dust")
    east.row("dark_plant door_steel dark_plant lit_kitchen dark_plant").row("dark_drawn dark_cooler dark_drawn lit_blind dark_drawn", 1)
    made = Street([(west, 0, 0), (middle, 5, 0), (east, 10, 0)])
    street = made.street
    fronts.parent(street, made.at(3.2, 40), 2)
    street.stands(made.at(1.0, 26), "south")
    street.walks(made.at(8.2, 44), "west", 5)
    street.walks(made.at(12.4, 24), "east", 1, sheet.places.OTHER_COAT)
    street.vehicle(made.van, made.at(6.6, 80), "west")
    return made.drawn()


def streets(roofs, parts, _today, out):
    """The two streets of the fronts' folder with these roofs, and one whose houses can carry a tower."""
    fronts.Scene, Street.KIT = Street, roofs
    for name, things_on_it, build in (
        ("street", DAY, fronts.ordinary), ("street-later", LATER, fronts.later), ("street-tower", TOWER, with_tower),
    ):  # fmt: skip
        Street.ROOFS = things_on_it
        kit.keep(build(parts).convert("RGB"), out / f"{name}.png")


def shade_by_height(roofs, parts, _today, out):
    """The houses' own shade: the one tile they keep, at the player's word, and for comparison the longer one that the
    people's and the cars' rule gives, half as long each way as the house is high."""
    pictures = []
    for longer, words in ((False, "One tile, as it stays"), (True, "For comparison: half as long as the house is high")):
        size, line = (8 * BAY, 456), 264
        across = sheet.Band(line, line + 64, line + 128, line + 192)
        scene = sheet.ground(size, (0, line % TILE), [], [across], sheet.PLANNED, sheet.PARTS)
        houses = []
        for bays, bay, floors, color, rows in ((2, 1, 1, "straw", 4), (4, 4, 3, "clay", 2)):
            roof = Roof(roofs, bays * BAY, rows * TILE, fronts.WALLS[color])
            houses.append((plain(parts, bays, floors, color, None), bay, 0, roof, None))
        mask = Image.new("L", scene.size)
        pen = ImageDraw.Draw(mask)
        for house, bay, _back, roof, _lot in houses:
            x0, x1, y0 = bay * BAY, bay * BAY + house.wide, line - house.high - roof.deep
            f = house.high / RISE * FALL if longer else TILE
            ring = [(x0, y0), (x1, y0), (x1, line), (x1 - f, line + f), (x0 - f, line + f), (x0 - f, y0 + f)]
            pen.polygon([(x * ZOOM, y * ZOOM) for x, y in ring], 255)
        darkened(scene, mask)
        Row(houses, line, ZOOM).lay(scene)
        (low_house, at, _b, low_roof, _l), (high_house, high_at, *_rest) = houses
        east = at * BAY + low_house.wide
        reach = (high_house.high - low_house.high) / RISE * FALL - (high_at * BAY - east)
        if longer and reach > 0:  # on the lower roof it falls from so much less
            over = Image.new("L", scene.size)
            y = line - low_house.high
            box = tuple(round(v * ZOOM) for v in (east - reach, y - low_roof.deep, east, y))
            ImageDraw.Draw(over).rectangle((box[0], box[1], box[2] - 1, box[3] - 1), 255)
            darkened(scene, over)
        street = sheet.base.Street(scene, None)
        fronts.parent(street, (3.2 * BAY, line + 40), 2)
        pictures.append((street.drawn(), words))
    page([[one] for one in pictures], out / "house-shade.png")


PAGES = {
    "roof": itself, "things": things, "ducts": ducts, "tower": tower, "low": low, "burnt": burnt, "shade": shade_by_height,
    "streets": streets,
}  # fmt: skip


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--today", type=Path, required=True, help="the game's drawings as svg-preview.sh writes them")
    parser.add_argument("--renders", type=Path, default=FOLDER / "renders", help="what make.py made")
    parser.add_argument("--out", type=Path, default=FOLDER, help="the folder the pictures go to")
    parser.add_argument("--only", nargs="*", choices=PAGES, help="these pages alone")
    parser.add_argument("--before", type=Path, help="earlier renders; makes coolers.png alone, their coolers beside these")
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    if options.before:
        coolers(Kit(options.before), Kit(options.renders), options.out)
        return
    roofs, parts = Kit(options.renders), fronts.Parts(FRONTS / "renders", options.today)
    for name, build in PAGES.items():
        if options.only is None or name in options.only:
            build(roofs, parts, Today(options.today), options.out)


if __name__ == "__main__":
    main()
