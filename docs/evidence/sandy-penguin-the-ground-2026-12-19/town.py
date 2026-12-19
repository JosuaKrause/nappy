"""Stands a piece of the city on the laid ground: four blocks round a crossing, with their houses, a park, the things of
the streets, the cars and the people.

All of it is modelled in other folders beside this one and run or read from there, changed in nothing: the fronts in
`azure-lynx-all-the-fronts-2026-12-19`, the roofs in `quiet-gecko-roofs-and-water-tower-2026-12-19`, the things of the
streets and parks in `sandy-penguin-the-streets-furniture-2026-12-19` and `sandy-penguin-mailbox-and-hydrants-2026-12-19`,
the delivery van in `golden-pelican-a-van-fills-its-sidewalk-2026-12-19`, the mail truck in
`brisk-toad-a-mail-truck-2026-12-19`, the taxi in `sandy-penguin-the-corner-at-peoples-scale-2026-12-14` and the cars in
the folder that script takes them from. Places are those of `lay.py`.
"""

import importlib.util
import json
import sys
from pathlib import Path

import lay
from PIL import Image, ImageChops, ImageDraw

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent


def script(folder, name):
    path = EVIDENCE / folder / "sheets.py"
    spec = importlib.util.spec_from_file_location(name, path)
    made = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(made)
    return made


roofs = script("quiet-gecko-roofs-and-water-tower-2026-12-19", "roofs_sheets")
furniture = script("sandy-penguin-the-streets-furniture-2026-12-19", "furniture_sheets")
curbside = script("sandy-penguin-mailbox-and-hydrants-2026-12-19", "curbside_sheets")
fronts, first, sheet, kit, base = roofs.fronts, furniture.first, furniture.sheet, furniture.kit, furniture.base
police, TILE, ZOOM, BAY = furniture.chosen.police, fronts.TILE, fronts.ZOOM, fronts.BAY
GREEN, BROWN, GREY, COAT = police.GREEN, police.BROWN, police.GREY, sheet.places.OTHER_COAT
COATS = ("6b7a8c", "7a6a52", "6f5560", "57695a", "8a7a63")
AMBER, OUTLINE = "#e8b64a", "#221f28"  # `Palette.MARK_COSTLY`, `OUTLINE`
HER_ROOM, BEHIND = 28, 27  # what she needs to pass, and what is free behind a vehicle parked on a street across
DOORS = {"door": (16, 48), "shop": (7, 39)}  # where a house's door and a shop's is, from the west end of its bay
TAXI = "e3a21c"  # `Palette.TAXI_PAINT`


class Taxi(base.Vehicle):
    """The taxi: a white body in its yellow, then its wheels and its trim. It is modelled from the side alone."""

    def picture(self, way, paint=None):
        body, trim, wheels = (
            Image.open(self.folder / f"taxi_side_{kind}.png").convert("RGBA") for kind in ("body", "trim", "wheels_0")
        )
        made = police.crowd.tinted(body, TAXI)
        made.alpha_composite(wheels)
        made.alpha_composite(trim)
        return made


TRUCK = EVIDENCE / "brisk-toad-a-mail-truck-2026-12-19"
VEHICLES = {
    "van": base.Vehicle(furniture.chosen.FOLDER / "models-long", sheet.REAL, "delivery_van"),
    "mail_truck": base.Vehicle(TRUCK / "models", "1.00", "mail_truck"),
    "car": base.Vehicle(base.FOLDER / "models", sheet.REAL, "car"),
    "taxi": Taxi(EVIDENCE / "sandy-penguin-the-corner-at-peoples-scale-2026-12-14/models", sheet.REAL, "taxi"),
}
OLD_CAR = base.Vehicle(base.FOLDER / "models", "1.00", "car")  # as large as the game draws one today
CAR = sum(base.MEASURES["car"][side] for side in ("left", "right")) * float(sheet.REAL)
# How wide each is over its tires.
WIDE = {
    "van": furniture.long.WIDE,
    "mail_truck": json.loads((TRUCK / "measures.json").read_text())["wide over its box"],
    "car": CAR,
    "taxi": CAR,
}


class Fronts(fronts.Parts):
    """The parts of the fronts, and her home's own: what this folder has of it is taken from here."""

    def __init__(self, today, here, version=""):
        super().__init__(roofs.FRONTS / "renders", today)
        self.here, self.version, self.table = here, version, self.table | json.loads((here / "front.json").read_text())

    def part(self, name):
        if not name.startswith("her_"):
            return super().part(name)
        return Image.open(self.here / f"{name}{self.version}.png").convert("RGBA")


class Parts:
    """The parts of the fronts, the roofs and the things, as the folders have them. `version` is the end of the names of her
    home's front, nothing for the one that is taken."""

    def __init__(self, today, here, version=""):
        self.fronts = Fronts(today, here, version)
        self.roofs = roofs.Kit(roofs.FOLDER / "renders")
        streets = furniture.Kit(furniture.FOLDER / "renders", today)
        self.things = furniture.Kit(curbside.FOLDER / "renders", today, streets)


class Row(roofs.Row):
    """Houses side by side at any place, each as (the house, its west end in bays, how far back, its roof, None)."""

    def corner(self, one):
        return tuple(round(v) for v in super().corner(one))

    def lay(self, scene):
        for one in self.houses:
            house, _bay, back, roof, _lot = one
            corner, beside = self.corner(one), self.from_beside(scene.size, one)
            roof.lay(scene, corner, self.times, beside)
            foot = self.line - back
            made = first.larger(house.drawn(), self.times)
            kit.lay(scene, made, (corner[0] * self.times, (foot - house.foot) * self.times))
            # The ledge of the front is drawn over the roof's near edge, and what falls across that edge falls on it too.
            mask = ImageChops.lighter(roof.cast(scene.size, corner, self.times), beside)
            head = foot - house.high
            top = (corner[0], head + roofs.LEDGE[0], corner[0] + roof.wide, head + roofs.LEDGE[1])
            roofs.darkened(scene, roofs.within(mask, top, self.times))


class Shadows:
    """While it lasts, what is drawn leaves its shadow alone and that in one mask; or, with no mask, all but its shadow."""

    def __init__(self, mask=None):
        self.mask = mask

    def __enter__(self):
        self.was = kit.stand, kit.oval, police.shade
        stand, oval, _shade = self.was

        def nothing(*_given, **_named):
            pass

        def gathered(draw):
            """What `draw` lays on a scene of its own, the darkest of a shadow being the whole of the mask."""
            scene = Image.new("RGBA", self.mask.size)
            draw(scene)
            alpha = scene.getchannel("A").point([min(255, round(v * 255 / kit.SHADOW[3])) for v in range(256)])
            self.mask.paste(ImageChops.lighter(self.mask, alpha))

        def cast(_scene, picture, corner):
            made = Image.new("RGBA", picture.size, kit.SHADOW[:3])
            made.putalpha(picture.getchannel("A").point([round(v * kit.SHADOW[3] / 255) for v in range(256)]))
            gathered(lambda scene: stand(scene, made, corner, (0, 0)))

        kit.oval, police.shade = nothing, nothing
        if self.mask:
            kit.stand, police.shade = nothing, cast
            kit.oval = lambda _scene, *where: gathered(lambda scene: oval(scene, *where))

    def __exit__(self, *_why):
        kit.stand, kit.oval, police.shade = self.was


class View:
    """A piece of the city seen from over it: `corner` is the place of the city at its north-west corner. The ground is
    shaded first, everything that shades it in one, so it is nowhere darker than one shadow makes it and none lies on a
    wall; then all that stands is drawn, the furthest first."""

    def __init__(self, ground, corner, size, things=None):
        self.ground, self.corner, self.size, self.things = ground, corner, size, things
        self.scene = first.larger(ground.laid((*corner, corner[0] + size[0], corner[1] + size[1])), ZOOM)
        self.street, self.mask = base.Street(self.scene, None), Image.new("L", self.scene.size)
        self.ways = []  # the sidewalk before every door, alley and way into a park, each as (x0, y0, x1, y1)

    def at(self, x, y):
        return x - self.corner[0], y - self.corner[1]

    def opens(self, block, lot):
        """Keeps the sidewalk free where a lot that one walks on, as `lay.py` has them, meets the edge of its block."""
        (x, y), (_floor, column, row, wide, high) = self.ground.corner(*block), lot
        x0, y0, x1, y1 = (v * TILE for v in (column, row, column + wide, row + high))
        side, front, whole = self.ground.UP.walk, self.ground.ACROSS.walk, lay.BLOCK * TILE
        for meets, way in (
            (row == 0, (x0, -front, x1, 0)),
            (y1 == whole, (x0, whole, x1, whole + front)),
            (column == 0, (-side, y0, 0, y1)),
            (x1 == whole, (whole, y0, whole + side, y1)),
        ):
            if meets:
                self.ways.append((x + way[0], y + way[1], x + way[2], y + way[3]))

    def clear(self, what, x0, y0, x1, y1):
        """Stops when something stands before a way in."""
        for way in self.ways:
            if x0 < way[2] and way[0] < x1 and y0 < way[3] and way[1] < y1:
                raise SystemExit(f"{what} at {x0:.0f} to {x1:.0f}, {y0:.0f} to {y1:.0f} stands before the way in {way}")

    def darken(self, mask):
        self.mask = ImageChops.lighter(self.mask, mask)

    def shade(self, *lots, but=None):
        """What houses shade, each lot as (x0, y0, x1, y1) of the city, and not the place `but`, by the game's rule: a tile is shaded whole when the
        one to its north-east is built on, and half, cut from its north-east corner to its south-west one, when only
        the one to its north is."""
        up, across, pen = self.ground.UP, self.ground.ACROSS, ImageDraw.Draw(self.mask)
        (x0, y0), (wide, high) = self.corner, self.size

        def built(x, y):
            middle = up.edge(x) + up.size(x) / 2, across.edge(y) + across.size(y) / 2
            return any(a <= middle[0] < c and b <= middle[1] < d for a, b, c, d in lots)

        for x in up.tiles(x0, x0 + wide):
            for y in across.tiles(y0, y0 + high):
                inside = but and but[0] <= up.edge(x) < but[2] and but[1] <= across.edge(y) < but[3]
                if built(x, y) or inside:
                    continue
                (a, b), (c, d) = self.at(up.edge(x), across.edge(y)), self.at(up.edge(x + 1), across.edge(y + 1))
                a, b, c, d = (v * ZOOM for v in (a, b, c, d))
                if built(x + 1, y - 1):
                    pen.rectangle((a, b, c - 1, d - 1), 255)
                elif built(x, y - 1):
                    pen.polygon([(a, b), (c - 1, b), (a, d - 1)], 255)
        return self

    def houses(self, parts, line, *houses):
        """Houses side by side whose walls stand on the row `line`: each as (the house, its west end, how far its wall
        stands back from there, its lot's depth, what stands on its roof)."""
        row = []
        for house, x, back, deep, things in houses:
            roof = roofs.Roof(parts.roofs, house.wide, deep - back - house.high, fronts.WALLS[house.color], things)
            row.append((house, self.at(x, 0)[0] / BAY, back, roof, None))
            for name, bay, floor, _lower in house.over:
                ends = DOORS.get(name.split("_")[0])
                if ends and floor == 0 and not back:  # a house that stands back has its doorstep's lot
                    west = x + bay * BAY
                    self.ways.append((west + ends[0], line, west + ends[1], line + self.ground.ACROSS.walk))
        made = Row(row, self.at(0, line)[1], ZOOM)
        self.darken(made.on_the_street(self.scene.size))
        self.street.things.append((self.at(0, line - houses[0][2])[1], made.lay))
        return self

    def old_house(self, today, corner, floors, color, seed, shops=()):
        """One of today's houses on a lot of eight tiles by eight."""

        def draw(scene):
            sheet.OldHouse(scene, today, self.at(*corner), 8, 8, floors, color, seed).draw(shops=shops)

        self.street.things.append((self.at(0, corner[1] + 8 * TILE)[1], draw))

    def stand(self, made, at, foot, row=None):
        """A picture with its foot on a point. `row` is where it stands in the order, if elsewhere."""
        here = self.at(*at)
        order = here[1] if row is None else self.at(0, row)[1]
        self.street.things.append((order, lambda scene: kit.stand(scene, made, here, tuple(foot))))

    def flat(self, name, x, y):
        """A thing that lies on the ground and is shaded with it."""
        kit.stand(self.scene, self.things.picture(name), self.at(x, y), tuple(self.things.table[name]["foot"]))
        return self

    def put(self, name, x, y, before=0.0):
        """A thing of the streets or parks. `before` moves its place in the order alone."""
        one, (a, b) = self.things.table[name], self.at(x, y)
        wide, high = self.things.picture(name).size
        tree = name.startswith("street_") and "lamp" not in name  # whose crown hides what is behind it
        self.clear(name, *((x - wide / 2, y - high, x + wide / 2, y) if tree else (x - 6, y - 4, x + 6, y)))
        self.cast(one["shadow"], x, y)
        self.stand(self.things.picture(name), (x, y), one["foot"], y + before)
        return self

    def cast(self, shadow, x, y, but=None):
        """Lays a thing's own shadow from its outlines and their gaps. `but` is a place that it is kept off."""
        (a, b), here = self.at(x, y), Image.new("L", self.mask.size)
        pen = ImageDraw.Draw(here)
        for loops, value in ((shadow["outlines"], 255), (shadow["gaps"], 0)):
            for loop in loops:
                pen.polygon([((a + dx) * ZOOM, (b + dy) * ZOOM) for dx, dy in loop], value)
        if but:
            (x0, y0), (x1, y1) = self.at(*but[:2]), self.at(*but[2:])
            pen.rectangle((x0 * ZOOM, y0 * ZOOM, x1 * ZOOM - 1, y1 * ZOOM - 1), 0)
        self.darken(here)

    def tree(self, name, x, y):
        return self.flat("pit", x, y).put(name, x, y)

    def caret(self, x, y, wide=7.0, color=AMBER):
        """The mark over a thing, as `Sprites.draw_caret()` draws it."""

        def draw(scene):
            a, b = (v * ZOOM for v in self.at(x, y))
            w = wide * ZOOM
            ring = [(a - w, b - w * 0.8), (a + w, b - w * 0.8), (a, b + w * 0.5)]
            pen = ImageDraw.Draw(scene)
            pen.polygon(ring, color)
            pen.line([*ring, ring[0], ring[1]], OUTLINE, 2 * ZOOM, "curve")

        self.street.things.append((9000.0, draw))

    def her(self, x, y, frame=2):
        def draw(scene):
            """As `parent()` of the fronts' folder, drawn with the tools whose shadows are gathered here."""
            at = self.at(x, y)
            her = Image.open(sheet.ART / f"mother/walk_east_{frame}.png").convert("RGBA")
            pram = Image.open(sheet.ART / "stroller/east.png").convert("RGBA")
            kit.oval(scene, at, kit.HIS_SHADOW)
            kit.oval(scene, (at[0] + 27, at[1] - 2), kit.STROLLER_SHADOW)
            kit.stand(scene, her, (at[0], at[1] + 6), (her.width / 2, her.height))
            kit.stand(scene, pram, (at[0] + 27, at[1] + 5), (pram.width / 2, pram.height))

        self.street.things.append((self.at(x, y)[1], draw))
        return self

    def walks(self, x, y, way, frame, coat=police.COAT):
        self.street.walks(self.at(x, y), way, frame, coat)
        return self

    def vehicle(self, one, spot, way, paint=None):
        self.street.vehicle(one, self.at(*spot), way, paint)

    def bands(self, way, at):
        """The street a vehicle that goes `way` is on at a place across it, and whether that runs up the screen."""
        upright = way in ("north", "south")
        band = self.ground.UP if upright else self.ground.ACROSS
        return band, band.begins(at // band.period), upright

    def parks(self, name, way, across, along):
        """Parks one on the sidewalk beside the lane that goes its way: in the middle of the sidewalk of a street running
        up, and on one running across so that `BEHIND` is free behind it and the rest in front. `across` is any place
        across the street it is in. Stops when she could pass it, when it stands in the road or before a way in."""
        one, (band, begins, upright) = VEHICLES[name], self.bands(way, across)
        low = begins + (0 if way in ("south", "west") else band.walk + band.wide)
        wide = WIDE[name] * (1.0 if upright else base.DOWN)
        before = (band.walk - wide) / 2 if upright else BEHIND
        free = before, band.walk - before - wide
        print(f"{name} parked heading {way}: {free[0]:.1f} and {free[1]:.1f} free of {band.walk}")
        if min(free) < 0 or max(free) >= HER_ROOM:
            raise SystemExit("it stands in the road, or she could pass")
        near, (x0, y0, x1, y1) = low + before + wide, one.picture(way).getbbox()
        foot, long = along + one.near(way) if upright else near, x1 - x0
        top = foot - (y1 - y0) if upright else near - wide
        self.clear(name, (near - wide) if upright else along - long / 2, top, near if upright else along + long / 2, foot)
        self.vehicle(one, (near - wide / 2, along) if upright else (along, near - one.near(way)), way)

    def drives(self, name, way, across, along, paint=None):
        """One in the middle of the half of the road that goes its way."""
        one, (band, begins, upright) = VEHICLES[name], self.bands(way, across)
        low = begins + band.walk + (0 if way in ("south", "west") else band.wide // 2)
        middle, wide = low + band.wide / 4, WIDE[name] * (1.0 if upright else base.DOWN)
        near = middle + (wide / 2 if upright else one.near(way))
        free = near - wide - low, low + band.wide / 2 - near
        if min(free) < 0 or abs(free[0] - free[1]) > 3:
            raise SystemExit(f"{name} heading {way} is not in the middle of its half: {free}")
        self.vehicle(one, (middle, along) if upright else (along, middle), way, paint)

    def drawn(self):
        with Shadows(self.mask):
            for _foot, draw in self.street.things:
                if getattr(draw, "__name__", "") != "lay":  # a row of houses, whose shade is the tiles'
                    draw(self.scene)
        black = Image.new("RGBA", self.scene.size, (0, 0, 0, 255))
        black.putalpha(self.mask.point([round(v * sheet.SHADE) for v in range(256)]))
        self.scene.alpha_composite(black)
        with Shadows():
            return self.street.drawn()


# ---------------------------------------------------------------------------------- four blocks ---

WEST, EAST, NORTH, SOUTH = -320, 288, -320, 240  # where the blocks round the first junction begin
FOOT = SOUTH + 320
HERS = {(0, -1): [("her_steps", 4, 8, 2, 2)]}
HER_FRONT = (EAST, -64, EAST + 320, 0)  # her steps and gardens, which have the house's shade in them
ALLEYS = {(-1, -1): [("alley", 2, 0, 2, 10)], (-1, 0): [("alley", 4, 4, 6, 2)]}
PARK = {(0, 0): [("grass", 0, 0, 10, 10)]}
PATHS = (0, 0), (("path", 4, 0, 2, 10), ("path", 0, 4, 10, 2))  # the park's ways in, from one gatepost to the other


class Town:
    """The four blocks round the first junction, on ordinary streets or, `main`, with the main road running up between them."""

    def __init__(self, parts, renders, main=False, route=(), day=None, alley="alley"):
        self.parts, self.main = parts, main
        lots = {**HERS, **ALLEYS, **PARK}
        self.ground = lay.Ground(
            renders, main=(0,) if main else (), route=route, lots=lots, parks=[(0, 0)], day=day, alley=alley
        )

    def view(self, corner, size):
        made = View(self.ground, corner, size, self.parts.things)
        self.build(made)
        self.furnish(made)
        self.plant(made)
        self.fill(made)
        return made

    def build(self, view):
        parts, House = self.parts, fronts.House
        for block, lots in (*HERS.items(), *ALLEYS.items(), PATHS):
            for lot in lots:
                view.opens(block, lot)
        view.shade(
            (WEST, NORTH, -256, 0), (-192, NORTH, 0, 0),
            (EAST, NORTH, 608, -64),
            (WEST, SOUTH, -192, FOOT), (-192, SOUTH, 0, 368), (-192, 432, 0, FOOT),
            but=HER_FRONT,
        )  # fmt: skip
        narrow = House(parts.fronts, 1, 3, "umber").row("door_green").row("dark_cat", 1).row("lit_books", 2)
        bread = House(parts.fronts, 3, 2, "straw").row("shop_bread - lit_kitchen").row("lit_lamp dark_plant dark_drawn", 1)
        view.houses(
            parts, 0,
            (narrow, WEST, 0, 320, [("chimney_small", 32, 48)]),
            (bread, -192, 0, 320, [("water_tower", 66, 140), ("stair_house", 138, 108)]),
        )  # fmt: skip
        hers = House(parts.fronts, 5, 3, "clay").row("lit_lamp dark_plant her_door_shut dark_drawn dark_flowers")
        hers.row("dark_plant lit_kitchen dark_drawn dark_flowers lit_lamp", 1)
        hers.row("lit_books dark_cat dark_plant lit_blind dark_drawn", 2)
        view.houses(parts, 0, (hers, EAST, 64, 320, [("chimney", 60, 48), ("skylight_long", 220, 40)]))
        for name, x in (("her_garden_west", EAST), ("her_garden_east", EAST + 3 * BAY)):
            view.stand(parts.fronts.part(name), (x, 0), parts.fronts.table[name]["foot"])
        view.cast(parts.fronts.table[f"shadow{parts.fronts.version}"], EAST, 0, HER_FRONT)
        corner = House(parts.fronts, 2, 2, "dust").row("door_blue dark_cat").row("dark_plant lit_blind", 1)
        shop = House(parts.fronts, 3, 1, "wheat").row("shop_grocer - door_black")
        view.houses(
            parts, FOOT,
            (corner, WEST, 0, 320, [("skylight_long", 64, 50), ("air_handler", 76, 130)]),
            (shop, -192, 0, 128, [("chimney_small", 40, 48), ("condenser", 140, 46)]),
        )  # fmt: skip
        court = House(parts.fronts, 3, 1, "sand").row("dark_flowers door_green lit_lamp")
        view.houses(parts, 368, (court, -192, 0, 128, [("chimney", 46, 48), ("skylight_small", 140, 42)]))

    def furnish(self, view):
        """What stands on the sidewalks. Its places are picked by hand; no rule of the city has them yet."""
        north, south, east, west = 57, 184, 224, 64  # the sidewalks' tiles by the road
        view.tree("street_acacia", 560, north).tree("street_birch", -150, south).tree("street_linden", 362, south)
        view.tree("street_acacia", east, -226).tree("street_birch", west, 352)
        view.put("street_lamp_south", -264, 64).put("street_lamp_north", -62, 177).put("street_lamp_north", 560, 177)
        view.put("street_lamp_west", 217, -90).put("street_lamp_east", 71, 486)
        line = curbside.Bench.at_curb
        bench = type("Table", (), {"parts": self.parts.things})
        view.put("mailbox_south", 312, line(bench, "mailbox_south", 168, "north"))
        x, y = 510, line(bench, "post", 72, "south") - curbside.NEARER * curbside.DOWN
        view.put("hydrant_south", x, y)
        for side in (-curbside.POSTS, curbside.POSTS):
            view.put("post", x + side, y + curbside.NEARER * curbside.DOWN)
        view.put("bin", 66, 268).put("bin", 222, -56)
        # The streets round the four blocks.
        view.tree("street_birch", -130, NORTH - 56).tree("street_linden", 500, NORTH - 56)
        view.tree("street_linden", -104, FOOT + 57).tree("street_acacia", 372, FOOT + 57)
        view.tree("street_acacia", WEST - 64, -170).tree("street_linden", WEST - 64, 400)
        view.tree("street_linden", 672, -230).tree("street_birch", 672, 518)
        view.put("street_lamp_south", -230, FOOT + 64).put("street_lamp_north", 330, NORTH - 63)
        view.put("street_lamp_west", WEST - 71, -34).put("street_lamp_east", 679, -110)
        if self.main:
            # Heads for the traffic from the south, the north, the west and the east, and the lights for people on foot.
            view.put("signal_south_green", east, 252).put("signal_north_dark", west, -12)
            view.put("signal_west_red", -16, 186).put("signal_east_red", 304, 56)
            view.put("walk_west_stop", 220, 10).put("walk_east_stop", 68, 234)

    def plant(self, view):
        """The park's things, as `park()` of the folder of the streets' furniture has them."""
        gaps = [(4, 0), (5, 0), (4, 12), (5, 12), *((c, r) for c in (0, 9) for r in (5, 6, 7))]
        furniture.ring(view, EAST, SOUTH + 4, 10, 13, gaps)
        for name, x, y in (
            ("round_bed", 160, 160), ("bench_south", 104, 98), ("bench_south", 212, 98), ("bin", 246, 102),
            ("park_lamp", 134, 98), ("park_lamp", 134, 262), ("park_lamp", 44, 128), ("park_lamp", 268, 132),
            ("park_oak", 70, 108), ("park_birch", 262, 112), ("park_maple", 52, 264), ("park_oak", 246, 266),
            ("long_bed", 94, 254),
        ):  # fmt: skip
            view.put(name, EAST + x, SOUTH + y)

    def fill(self, view):
        """The vehicles and the people."""
        view.parks("van", "west", 0, -48)
        view.parks("van", "north", 0, 510)
        view.parks("mail_truck", "south", 0, -190)
        view.drives("taxi", "east", 0, -200)
        view.drives("car", "west", 0, 420, BROWN)
        view.drives("car", "north", 0, 330, GREY)
        view.drives("car", "south", 0, -84, GREEN)
        view.drives("car", "north", -600, 330, BROWN)
        view.drives("car", "south", 610, -90, GREY)
        view.drives("car", "west", 570, 470, GREEN)
        # The main road has the green light, so nobody crosses it.
        for x, y, way, frame, coat in (
            (56 if self.main else 150, 34, "east", 1, 1), (-36, 210, "west", 5, 2), (34, 300, "south", 2, 3), (256, -170, "north", 1, 0),
            (470, 212, "east", 3, 4), (-90, 412, "east", 1, 0), (-352, -60, "north", 2, 1), (-352, 300, "south", 5, 4),
            (430, -356, "west", 3, 2), (-40, -350, "east", 1, 3), (-170, 600, "west", 5, 1), (300, 604, "east", 3, 0),
            (648, -20, "north", 4, 3), (650, 270, "south", 1, 2), (-224, -150, "south", 2, 0),
            (EAST + 62, SOUTH + 180, "east", 5, 1), (EAST + 164, SOUTH + 296, "north", 2, 2),
        ):  # fmt: skip
            view.walks(x, y, way, frame, COATS[coat])
