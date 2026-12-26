"""Puts the pictures together from the parts in `renders/`.

    uv run python sheets.py --today DIR [--renders DIR] [--out DIR] [--only NAME ...]

Run from the repository root. `--today` holds the game's drawings of today as `tools/svg-preview.sh --scale 1` writes
them (the README has the command). The page with words is that of `compose.py` in the folder
`azure-lynx-one-shop-one-door-2026-12-15`, and the sidewalk, the road, the people and the van are those of the folders
it loads, all run from there.
"""

import argparse
import importlib.util
import json
import sys
from pathlib import Path

from PIL import Image

sys.dont_write_bytecode = True
sys.path.append(str(Path(__file__).resolve().parent))  # the folder of the roofs loads this file from its own
from graffiti import PAIRS, SIGNS, drawn_as  # noqa: E402

FOLDER = Path(__file__).resolve().parent
FIRST = FOLDER.parent / "azure-lynx-one-shop-one-door-2026-12-15" / "compose.py"
spec = importlib.util.spec_from_file_location("first_compose", FIRST)
first = importlib.util.module_from_spec(spec)
spec.loader.exec_module(first)
sheet, kit, TILE, ZOOM = first.sheet, first.kit, first.TILE, first.ZOOM

BAY = FLOOR = 64
NEAR = 3 * ZOOM  # three times as large as on the screen
# The walls: the game's colors of a roof (`Palette.building_roof()`), less dark than it makes a wall of them today.
WALLS = {"sand": "c2a179", "clay": "b08968", "dust": "a8907a", "straw": "cbb391", "umber": "9d7f68", "wheat": "bda386"}
# A burnt house's wall: the game drains the wall of the house that burned (`Palette.burnt_wall()`, 0.62 of the way to
# 5b5550), here the sand colored one's, after it is as dark as `WALL_SHARE` makes it: 120, 105 and 89.
WALLS["ash"] = "8c7a67"
WALL_SHARE, WALL_SHARE_TODAY = 0.86, 0.58
KINDS = {"grocer": "a", "cafe": "b", "pharmacy": "c", "signs": "d", "bread": None}
SIGN_NAMES = {"sprout": "Sprout", "two_birds": "Two birds", "closed_eye": "Closed eye"}
TITLES = {"grocer": "Greengrocer", "cafe": "Cafe", "pharmacy": "Pharmacy", "signs": "Sign maker", "bread": "Bread"}


def multiplied(picture, code, share):
    paint = [int(code[i : i + 2], 16) / 255 * share for i in (0, 2, 4)]
    *colors, alpha = picture.convert("RGBA").split()
    done = [c.point([round(v * p) for v in range(256)]) for c, p in zip(colors, paint, strict=True)]
    return Image.merge("RGBA", [*done, alpha])


class Parts:
    """The parts as rendered and the drawings of today, by name."""

    def __init__(self, renders, today):
        self.renders, self.old = renders, today
        self.table = json.loads((renders / "parts.json").read_text())

    def part(self, name):
        return Image.open(self.renders / f"{name}.png").convert("RGBA")

    def sign(self, name):
        """A sign of the resistance as the game draws it today, `sign_<which>_<pair>`: its outline and then its fill,
        each in its color, as `Building._draw_graffiti()` paints them."""
        which, pair = name.removeprefix("sign_").rsplit("_", 1)
        (fill, outline), drawing = PAIRS[int(pair)], drawn_as(which)
        made = multiplied(self.drawn(f"{drawing}_outline"), outline, 1.0)
        made.alpha_composite(multiplied(self.drawn(f"{drawing}_fill"), fill, 1.0))
        return made

    def foot(self, name):
        return self.table[name]["foot"]

    def lay(self, scene, name, at):
        """Lays a part with its ground point, the west end of its bay on the foot of the wall, at a point."""
        made, (dx, dy) = self.part(name), self.foot(name)
        kit.lay(scene, made, (round(at[0] - dx), round(at[1] - dy)))

    def wall(self, size, foot, color):
        """A piece of brick wall whose courses start on the row `foot`."""
        tile, made = multiplied(self.part("bricks"), WALLS[color], WALL_SHARE), Image.new("RGBA", size)
        for x in range(0, size[0], tile.width):
            for y in range(foot % tile.height - tile.height, foot, tile.height):
                kit.lay(made, tile, (x, y))
        return made

    def alone(self, name, color="straw", times=ZOOM):
        """One part on its piece of wall and sidewalk."""
        made, (dx, dy) = self.part(name), self.table[name]["foot"]
        dy += self.table[name]["over"]  # the foot of the wall
        scene = self.wall(made.size, dy, color)
        if dy < made.height:
            walk, paving = Image.new("RGBA", made.size), Image.open(sheet.PARTS / "paving.png").convert("RGBA")
            for x in range(dx % TILE - TILE, made.width, TILE):
                for y in range(dy, made.height, TILE):
                    kit.lay(walk, paving, (x, y))
            shade = Image.new("RGBA", made.size, (0, 0, 0, round(sheet.SHADE * 255)))
            walk.alpha_composite(shade)
            scene.paste(walk.crop((0, dy, *made.size)), (0, dy))
        scene.alpha_composite(made)
        return first.larger(scene, times)

    def drawn(self, name):
        return Image.open(self.old / f"{name}@1x.png").convert("RGBA")

    def today(self, name, color="straw", times=ZOOM, columns=1, rows=1, over=0, base=True):
        """A drawing of today on today's wall, its foot `over` rows up that wall, with half a tile to either side."""
        made = self.drawn(name)
        wide, high = (columns + 1) * TILE, rows * TILE + 12
        wall = multiplied(self.drawn("wall"), WALLS[color], WALL_SHARE_TODAY)
        scene = Image.new("RGBA", (wide, high + 8))
        paving = Image.open(sheet.police.ART / "tiles/sidewalk.png").convert("RGBA")
        for x in range(-TILE // 2, wide, TILE):
            for y in range(high - rows * TILE - TILE, high, TILE):
                kit.lay(scene, wall, (x, y))
            if base:
                kit.lay(scene, self.drawn("wall_base"), (x, high - TILE))
            kit.lay(scene, paving, (x, high))
        kit.lay(scene, made, ((wide - made.width) // 2, high - over - made.height))
        return first.larger(scene, times)


# ---------------------------------------------------------------------------------- the pages ---


def shops(parts, out):
    """The open shops, as large as on the screen and three times as large, beside today's."""
    old = [(kind, letter) for kind, letter in KINDS.items() if letter]
    first.page(
        [
            [(parts.today(f"storefront_{k}", columns=2), f"Today: {TITLES[kind].lower()}") for kind, k in old],
            [(parts.alone(f"shop_{kind}"), TITLES[kind]) for kind in KINDS],
            [(parts.alone(f"shop_{kind}_board"), "Without an awning") for kind in KINDS],
        ],
        out / "shops.png",
    )
    rows = []
    for kind, letter in KINDS.items():
        row = [(parts.alone(f"shop_{kind}", times=NEAR), TITLES[kind])]
        if letter:
            row.append((parts.today(f"storefront_{letter}_awning", times=NEAR, columns=2), "Today"))
        rows.append(row)
    first.page(rows, out / "shops-large.png")


def shut(parts, out):
    """The shops shut, boarded up and burnt."""
    old = [letter for letter in KINDS.values() if letter]
    first.page(
        [
            [
                *((parts.today(f"storefront_{k}_shuttered", columns=2), "Today: shut") for k in old),
                (parts.today("storefront_burnt", columns=2), "Today: burnt"),
            ],
            [(parts.alone(f"shop_{kind}_shut"), f"{TITLES[kind]}: shut") for kind in KINDS],
            [(parts.alone(f"shop_{kind}_boarded"), "Boarded up") for kind in KINDS],
            [(parts.alone("shop_burnt"), "Burnt")],
        ],
        out / "shops-shut.png",
    )
    first.page(
        [
            *(
                [
                    (parts.alone(f"shop_{kind}_shut", times=NEAR), f"{TITLES[kind]}: shut"),
                    (parts.alone(f"shop_{kind}_boarded", times=NEAR), "Boarded up"),
                ]
                for kind in KINDS
            ),
            [
                (parts.alone("shop_burnt", times=NEAR), "Burnt"),
                (parts.today("storefront_burnt", times=NEAR, columns=2), "Today: burnt"),
                (parts.today("storefront_a_shuttered", times=NEAR, columns=2), "Today: shut"),
            ],
        ],
        out / "shops-shut-large.png",
    )


DOORS = {
    "green": "House door", "black": "House door", "blue": "House door", "steel": "Workshop", "burnt": "Burnt",
}  # fmt: skip
HER_DOOR = {"shut": "Her door", "open": "Open", "sealed": "Sealed", "sealed_open": "Sealed, open"}
WINDOWS = [
    [("dark_plant", "Dark"), ("dark_cat", "Dark"), ("dark_drawn", "Dark"), ("lit_lamp", "Lit"), ("lit_kitchen", "Lit"),
     ("lit_books", "Lit"), ("lit_blind", "Lit")],
    [("dark_flowers", "Flowers"), ("lit_flowers", "Lit"), ("dark_cooler", "Cooler"), ("dark_shutters", "Shutters"),
     ("lit_shutters", "Lit"), ("tall_dark", "Tall"), ("tall_lit", "Tall, lit"), ("sealed", "Neighbor")],
    [("dark_plant_bars", "Ground floor"), ("dark_cat_bars", "Dark"), ("dark_drawn_bars", "Dark"),
     ("lit_lamp_bars", "Lit"), ("lit_kitchen_bars", "Lit"), ("lit_books_bars", "Lit"), ("lit_blind_bars", "Lit")],
    [("dark_flowers_bars", "Ground floor"), ("lit_flowers_bars", "Lit"), ("dark_cooler_bars", "Cooler"),
     ("dark_shutters_bars", "Shutters"), ("lit_shutters_bars", "Lit")],
    [("burnt", "Burnt"), ("tall_burnt", "Tall, burnt"), ("burnt_bars", "Ground floor")],
]  # fmt: skip
OLD_WINDOWS = {
    "window_dark": "Today: dark", "window_lit": "Lit", "window_tall_dark": "Tall", "window_tall_lit": "Tall, lit",
    "window_shuttered_dark": "Shutters", "window_shuttered_lit": "Lit", "window_burnt": "Burnt",
    "window_tall_burnt": "Tall, burnt", "window_boarded_sealed": "Neighbor",
}  # fmt: skip
OLD_DOORS = {
    "entrance_door": "Today: house", "entrance_door_industrial": "Workshop", "entrance_door_burnt": "Burnt",
    "door": "Her door", "home_door_open": "Open", "home_door_sealed": "Sealed", "home_door_sealed_open": "Sealed, open",
}  # fmt: skip


def doors(parts, out):
    """The house doors and her own in its four states."""
    news = [*((f"door_{k}", w) for k, w in DOORS.items()), *((f"her_door_{k}", w) for k, w in HER_DOOR.items())]
    first.page(
        [
            [(parts.today(name, rows=2), words) for name, words in OLD_DOORS.items()],
            [(parts.alone(name), words) for name, words in news],
        ],
        out / "doors.png",
    )
    large = [(parts.alone(name, times=NEAR), words) for name, words in news]
    old = [(parts.today(name, times=NEAR, rows=2), f"Today: {w}") for name, w in
           (("entrance_door", "house"), ("entrance_door_industrial", "workshop"), ("door", "her door"))]  # fmt: skip
    first.page([large[:3], [*large[3:5], large[5]], large[6:], old], out / "doors-large.png")


def windows(parts, out):
    """The windows."""
    first.page(
        [
            [(parts.today(name, base=False), words) for name, words in OLD_WINDOWS.items()],
            *([(parts.alone(f"window_{name}"), words) for name, words in row] for row in WINDOWS),
        ],
        out / "windows.png",
    )
    large = [(parts.alone(f"window_{name}", times=NEAR), words) for row in WINDOWS for name, words in row]
    large.append((parts.today("window_dark", times=NEAR, base=False), "Today"))
    first.page([large[k : k + 5] for k in range(0, len(large), 5)], out / "windows-large.png")


def machine(parts, out):
    """The machine that cools a room, as it was first modelled and now."""
    rows = []
    for times in (ZOOM, NEAR):
        row = [("window_dark_cooler_first", "Before"), ("window_dark_cooler", "Now"),
               ("window_dark_cooler_bars", "On a ground floor")]  # fmt: skip
        rows.append([(parts.alone(name, times=times), words) for name, words in row])
    first.page(rows, out / "window-machine.png")


def seam(parts, out):
    """The box of bars round that machine, before there was a bar where it meets the flat grille and now."""
    rows = []
    for times in (ZOOM, NEAR):
        row = [("window_dark_cooler_bars_loose", "Before"), ("window_dark_cooler_bars", "Now")]
        rows.append([(parts.alone(name, times=times), words) for name, words in row])
    first.page(rows, out / "cage-seam.png")


class House:
    """One house, put together from the parts. Its picture has `ROOM` rows over its wall and under it."""

    ROOM = 40
    LEDGE = 6  # so many rows of the ledge stand over the wall's head, before the roof

    def __init__(self, parts, bays, floors, color, pipes="we", burnt=False):
        self.parts, self.bays, self.floors = parts, bays, floors
        self.color, self.pipes, self.burnt = color, pipes, burnt
        self.wide, self.high = bays * BAY, floors * FLOOR
        self.foot = self.ROOM + self.high
        # What is laid before the roof's ledge and what after it, as (name, bay, floor, lower).
        self.under, self.over = [], []

    def put(self, name, bay, floor=0, lower=0):
        """A part in a bay of a floor, `lower` rows under its place. The ledge throws its shade on the top windows; the
        soot over a burnt one, and what stands out farther than the ledge, goes over it."""
        shaded = name.startswith("window_") and "burnt" not in name and floor == self.floors - 1
        (self.under if shaded else self.over).append((name, bay, floor, lower))
        return self

    def row(self, names, floor=0):
        """A floor's windows and doors from the west, a blank for what is left out. Every window of the ground floor
        has its bars."""
        for bay, name in enumerate(names.split()):
            if name != "-":
                window = name.split("_")[0] not in ("door", "her", "shop")
                self.put(f"window_{name}{'' if floor else '_bars'}" if window else name, bay, floor)
        return self

    def hang(self, *names, x=None, bay=None, lower=0, on="wall"):
        """Sheets and signs on one place of the ground floor, the undermost first, their middle `x` pixels from the
        house's west end or in the middle between a bay and the next. `on` is what they hang on, as `make.py` names it,
        None for glass, which takes no paint. A sign over a sheet is sprayed on both."""
        at, sheets = (bay + 0.5) if x is None else (x - BAY / 2) / BAY, []
        for name in names:
            if name.startswith("sign_"):
                for what in [on] * (on is not None) + sheets:
                    self.put(f"{name}_{what}", at, 0, lower)
            else:
                self.put(name, at, 0, lower)
                sheets.append(name.removeprefix("poster_"))
        return self

    def climbed(self, bay, pots):
        """A fire escape before this bay and the next. `pots` says for each floor over the ground floor whether a plant
        stands on its balcony, `a` for none and `b` for one, the lowest first."""
        for floor, pot in enumerate(pots, 1):
            self.put(f"escape_{'landing_' if floor == 1 else ''}{pot}", bay, floor)
        return self.put("escape_roof", bay, self.floors - 1)

    def lay(self, made, name, bay, floor=0, lower=0):
        self.parts.lay(made, name, (round(bay * BAY), self.foot - floor * FLOOR + lower))

    def stone(self, name, bay):
        """The name of a piece of the wall's stone in a bay: a burnt house has its own, two in turn."""
        return f"{name}_burnt_{'ab'[bay % 2]}" if self.burnt else name

    def drawn(self):
        made = Image.new("RGBA", (self.wide, self.high + 2 * self.ROOM))
        made.paste(self.parts.wall((self.wide, self.high), self.high, self.color), (0, self.ROOM))
        end = "_burnt" if self.burnt else ""
        for bay in range(self.bays):
            self.lay(made, f"plinth{end}", bay)
            for floor in range(1, self.floors):
                self.lay(made, self.stone("course", bay + floor), bay, floor - 1)
        if self.pipes:  # its sides with a rain pipe
            shops = {at + k for name, at, *_ in self.over if name.startswith("shop_") for k in (0, 1)}
            for side, x, bay in (("w", -4, 0), ("e", self.wide - 12, self.bays - 1)):
                for floor in range(self.floors if side in self.pipes else 0):
                    if floor or bay not in shops:  # over a shop the pipe ends on its roof
                        at = (x, self.foot - floor * FLOOR)
                        self.parts.lay(made, f"pipe_on{end}" if floor else f"pipe{end}", at)
        for x in (0, self.wide - 1):  # the house's own edge
            made.paste((*(int(v * 255) for v in (0.2, 0.18, 0.2)), 255), (x, self.ROOM, x + 1, self.foot))
        for what in self.under:
            self.lay(made, *what)
        for bay in range(self.bays):
            self.lay(made, self.stone("cornice", bay), bay, self.floors)
        for what in self.over:
            self.lay(made, *what)
        return made

    def stand(self, scene, at):
        kit.stand(scene, self.drawn(), at, (0, self.foot))


def roof(width, burnt=False):
    """A roof of the planned corner, cut or drawn out to a house's width. A burnt house's is blackened as the game does
    it (`Palette.burnt()`)."""
    made = sheet.part("roof_deep")
    done, half = Image.new("RGBA", (width, made.height)), width // 2
    for x in range(0, width, 64):
        done.paste(made.crop((64, 0, 128, made.height)), (x, 0))
    done.paste(made.crop((0, 0, min(half, 160), made.height)), (0, 0))
    end = min(width - half, 160)
    done.paste(made.crop((made.width - end, 0, made.width, made.height)), (width - end, 0))
    if burnt:
        black = Image.new("RGBA", done.size, "#2e2a2c")
        black.putalpha(done.getchannel("A"))
        done = Image.blend(done, black, 0.72)
    return done


def parent(street, at, frame):
    """Her with the stroller, going east, as `PushingFigure` draws the two."""

    def draw(scene):
        her = Image.open(sheet.ART / f"mother/walk_east_{frame}.png").convert("RGBA")
        pram = Image.open(sheet.ART / "stroller/east.png").convert("RGBA")
        kit.oval(scene, at, kit.HIS_SHADOW)
        kit.oval(scene, (at[0] + 27, at[1] - 2), kit.STROLLER_SHADOW)
        kit.stand(scene, her, (at[0], at[1] + 6), (her.width / 2, her.height))
        kit.stand(scene, pram, (at[0] + 27, at[1] + 5), (pram.width / 2, pram.height))

    street.things.append((at[1], draw))


class Scene:
    """A street running across, 15 bays long, with houses on its north side at the size on the screen."""

    WIDE, LINE, HIGH = 15 * BAY, 300, 456

    def __init__(self, houses, yards=()):
        """`houses` as (the house, its first bay, how far its wall stands back from the sidewalk)."""
        line, size = self.LINE, (self.WIDE, self.HIGH)
        across = sheet.Band(line, line + 64, line + 128, line + 192)
        scene = sheet.ground(size, (0, line % TILE), [], [across], sheet.PLANNED, sheet.PARTS)
        sheet.Shade(size).under([(-64, 0, self.WIDE + 64, line)], (0, line % TILE)).fall(scene)
        for house, bay, back in houses:
            over = roof(house.wide, house.burnt)
            kit.stand(scene, over, (bay * BAY, line - back - house.high), (0, over.height))
            if back:
                sheet.put(scene, "doorstep", ((bay + house.bays // 2) * BAY, line))
            house.stand(scene, (bay * BAY, line - back))
        for parts, name, bay in yards:
            made, (dx, dy) = parts.part(name), parts.table[name]["foot"]
            kit.stand(scene, made, (bay * BAY, line - 64), (dx, dy))
        self.street = sheet.base.Street(scene, None)
        self.van = sheet.base.Vehicle(sheet.base.FOLDER / "models", sheet.REAL, "delivery_van")

    def at(self, bay, down):
        return round(bay * BAY), self.LINE + down

    def drawn(self):
        return self.street.drawn()


def ordinary(parts):
    """A street on an ordinary day: two shops with a house door and a window between them, her house, two more shops."""
    west = House(parts, 5, 3, "straw")
    west.row("shop_signs - door_green shop_grocer -")
    west.row("lit_lamp dark_plant dark_flowers lit_books dark_drawn", 1).row(
        "dark_cat lit_kitchen dark_plant dark_cooler lit_blind", 2
    )
    hers = House(parts, 5, 3, "clay")
    hers.row("lit_kitchen dark_plant her_door_shut dark_drawn dark_flowers")
    hers.row("dark_plant lit_kitchen dark_drawn dark_flowers lit_lamp", 1).row(
        "lit_books dark_cat dark_plant lit_blind dark_drawn", 2
    )
    east = House(parts, 5, 4, "umber")
    east.row("shop_cafe - door_blue lit_kitchen dark_flowers")
    east.row("tall_dark tall_lit tall_dark lit_kitchen dark_plant", 1)
    east.row("dark_shutters lit_lamp dark_plant lit_shutters dark_drawn", 2).row(
        "dark_cat dark_cooler lit_books dark_plant dark_drawn", 3
    )
    east.climbed(3, "aba")
    made = Scene([(west, 0, 0), (hers, 5, 64), (east, 10, 0)], [(parts, "yard_west", 5), (parts, "yard_east", 8)])
    street = made.street
    sheet.man(street, "father", made.at(7.5, -50), 6.0)
    parent(street, made.at(3.5, 40), 2)
    street.stands(made.at(1.9, 24), "south")
    street.walks(made.at(10.3, 44), "west", 5)
    street.walks(made.at(12.6, 22), "east", 1, sheet.places.OTHER_COAT)
    street.vehicle(made.van, made.at(6.6, 80), "west")
    return made.drawn()


def burnt_house(parts, window=True):
    """A house of three floors after a fire, with a window on its ground floor or three bays wide without."""
    burnt = House(parts, 3 + window, 3, "ash", pipes="we" if window else "w", burnt=True)  # else its door's bells
    more = ("burnt", "burnt", "burnt_top") if window else ("", "", "")
    burnt.row(f"shop_burnt - door_burnt {more[0]}").row(f"burnt tall_burnt burnt {more[1]}", 1)
    return burnt.row(f"burnt_top burnt_top burnt_top {more[2]}", 2)


def later(parts):
    """A street once the regime has it: shops shut and boarded up, a public building, a burnt house, posters. A sheet
    hangs on a wall only where 5 pixels stay free on each side of it: between two windows and beside the portico."""
    west = House(parts, 5, 3, "dust")
    west.row("shop_pharmacy_shut - door_black dark_plant dark_drawn").row(
        "dark_shutters dark_shutters dark_drawn lit_shutters dark_shutters", 1
    )
    west.row("dark_drawn lit_blind dark_shutters dark_drawn dark_shutters", 2)
    public = House(parts, 4, 3, "wheat")
    public.row("dark_plant - - dark_plant").put("portico", 1)
    public.row("tall_dark - - tall_lit", 1).row("dark_drawn lit_blind dark_drawn dark_drawn", 2)
    burnt = burnt_house(parts, window=False)
    east = House(parts, 3, 4, "clay")
    east.row("door_steel shop_bread_boarded -").row("dark_shutters dark_drawn lit_shutters", 1)
    east.row("dark_plant dark_shutters dark_drawn", 2).row("dark_cat dark_drawn lit_blind", 3)
    west.put("poster_leader", -0.12)  # on the shutter of the shop's door
    west.put("poster_rules", 3.5)  # between two windows
    for bay, name in ((0.5, "poster_uniform"), (2.5, "poster_rules_torn")):
        public.put(name, bay)
    made = Scene([(west, 0, 0), (public, 5, 0), (burnt, 9, 0), (east, 12, 0)])
    street = made.street
    sheet.man(street, "policeman", made.at(5.4, 24), 7.0)
    parent(street, made.at(10.2, 42), 6)
    street.walks(made.at(3.4, 30), "east", 3)
    street.vehicle(made.van, made.at(12.4, 80), "west")
    return made.drawn()


def piece(house, times=ZOOM, walk=14, over=House.LEDGE):
    """A house on its sidewalk, cut to its wall, `over` rows of its roof's edge and `walk` rows of ground."""
    top, wide, above = house.ROOM - over, house.wide, roof(house.wide, house.burnt)
    size = (wide, house.foot + walk)
    scene, paving = Image.new("RGBA", size), sheet.part("paving")
    for x in range(0, wide, TILE):
        kit.lay(scene, paving, (x, house.foot))
    scene.alpha_composite(Image.new("RGBA", size, (0, 0, 0, round(sheet.SHADE * 255))))
    kit.lay(scene, above, (0, house.ROOM - above.height))
    scene.alpha_composite(house.drawn().crop((0, 0, *size)))
    return first.larger(scene.crop((0, top, *size)), times)


def escape(parts, ground="door_black dark_plant", first=False):
    """Two bays of a house with its fire escape, or with the `first` one, whose balconies hung at the floors."""
    house = House(parts, 2, 4, "clay", pipes="")
    house.row(ground).row("dark_plant lit_lamp", 1).row("lit_books dark_drawn", 2).row("dark_cat lit_kitchen", 3)
    if not first:
        return house.climbed(0, "aba")
    for floor, name in ((1, "escape_landing_a_low"), (2, "escape_b_low"), (3, "escape_a_low")):
        house.put(name, 0, floor)
    return house


HOOKS = 34  # so many rows over the wall's head show the whole ladder to the roof
# The escape of the photograph that is seen from as high up as the game sees its houses, without the people under it.
PHOTOGRAPH, ESCAPE_THERE = "street-fire-escape-yellow-cab-01.jpg", (936, 140, 1096, 480)


def at_the_sill(parts, out):
    """The fire escape as it was first modelled and now, on the same house, beside a photograph of a real one."""
    real = Image.open(FOLDER.parents[1] / "reference" / PHOTOGRAPH).convert("RGB").crop(ESCAPE_THERE)
    rows = []
    for times in (ZOOM, NEAR):
        row = [
            (piece(escape(parts, first=True), times=times, over=HOOKS), "Before: at the floor"),
            (piece(escape(parts), times=times, over=HOOKS), "Now: at the window sill"),
        ]
        if times == ZOOM:
            row.append((piece(escape(parts, "shop_cafe -"), times=times, over=HOOKS), "Now, over a shop"))
            high = row[0][0].height
            size = (round(real.width * high / real.height), high)
            row.append((real.resize(size, Image.Resampling.LANCZOS), "A real one"))
        rows.append(row)
    first.page(rows, out / "escape-at-the-sill.png")


def old_escape(parts, times):
    """Today's fire escape on two tiles of today's house."""
    scene = Image.new("RGBA", (3 * TILE, 4 * TILE + 10))
    for floor in range(4):
        foot = 4 * TILE - floor * TILE
        for column in range(3):
            at = (column * TILE, foot - TILE)
            kit.lay(scene, multiplied(parts.drawn("wall"), WALLS["clay"], WALL_SHARE_TODAY), at)
            if floor:
                kit.lay(scene, parts.drawn("window_lit" if (floor + column) % 3 == 0 else "window_dark"), at)
            else:
                kit.lay(scene, parts.drawn("wall_base"), at)
                kit.lay(scene, Image.open(sheet.police.ART / "tiles/sidewalk.png").convert("RGBA"), (at[0], foot))
    for floor, name in ((1, "fire_escape_platform_a"), (2, "fire_escape_b"), (3, "fire_escape_a")):
        made = parts.drawn(name)
        kit.lay(scene, made, (24, (5 - floor) * TILE - made.height))
    return first.larger(scene, times)


def iron_and_stone(parts, out):
    """The fire escape, the portico and the two front yards."""
    for times, name in ((ZOOM, "escape-portico-yards"), (NEAR, "escape-portico-yards-large")):
        old = [(old_escape(parts, times), "Today"), (parts.today("civic_portico", times=times, rows=2), "Today")]
        first.page(
            [
                [(piece(escape(parts), times=times, over=HOOKS), "Fire escape"), *old],
                [(parts.alone("portico", "wheat", times), "Portico")],
                [
                    (parts.alone("yard_west", "clay", times), "Her front yards"),
                    (parts.alone("yard_east", "clay", times), ""),
                ],
            ],
            out / f"{name}.png",
        )


def old_burnt(parts, name, times):
    """A burnt house of today, as the game paints it: each picture, its place and its color are what `today_burnt.gd`
    wrote down. Four tiles wide, three floors and a row of roof high, over a strip of sidewalk."""
    painted = json.loads((parts.renders / "today_burnt.json").read_text())[name]
    foot, wide = 4 * TILE, 4 * TILE
    scene = Image.new("RGBA", (wide, foot + 10))
    walk = Image.open(sheet.police.ART / "tiles/sidewalk.png").convert("RGBA")
    for x in range(0, wide, TILE):
        kit.lay(scene, walk, (x, foot))
    for one in painted:
        made = multiplied(parts.drawn(one["picture"].split("/")[1]), one["color"], 1.0)
        x, y = round(one["x"]) + wide // 2, round(one["y"]) + foot
        if one["standing"]:
            x, y = x - made.width // 2, y - made.height
        kit.lay(scene, made, (x, y))
    return first.larger(scene, times)


def burnt(parts, out):
    """A burnt house whole, beside two of today's: a front with shops has no house door there."""
    for times, name in ((ZOOM, "burnt-house"), (NEAR, "burnt-house-large")):
        row = [
            (piece(burnt_house(parts), times=times, over=24), "A burnt house"),
            (old_burnt(parts, "shops", times), "Today: with shops"),
            (old_burnt(parts, "door", times), "Today: with a door"),
        ]
        first.page([row], out / f"{name}.png")


# ---------------------------------------------------------------------------------- the posters ---

POSTERS = ("leader", "rules", "curfew", "uniform", "wanted", "wanted_crossed")


def places_for_posters(parts):
    """The four places a poster could hang at, each on four bays of a ground floor: the player took the first three.
    Beside the house door there is no room for one: 5 pixels have to stay free on each side of it."""
    a, b, c, d = (House(parts, 4, 1, "straw", pipes="") for _ in range(4))
    a.row("lit_kitchen dark_plant dark_flowers door_green")
    for bay, name in ((0.5, "leader"), (1.5, "rules")):
        a.put(f"poster_{name}", bay)
    b.row("shop_cafe_shut - shop_grocer_boarded -")
    for x, name in ((70, "leader"), (100, "rules"), (198, "uniform"), (228, "leader")):
        b.put(f"poster_{name}", (x - 32) / BAY)
    c.row("shop_bread - shop_pharmacy -")
    for x, name in ((58, "leader"), (110, "rules"), (186, "uniform"), (238, "leader")):
        c.put(f"poster_{name}", (x - 32) / BAY, lower=6)
    d.row("lit_lamp dark_plant lit_kitchen dark_drawn")
    for bay, name in ((0, "leader"), (1, "rules"), (2, "uniform"), (3, "leader")):
        d.put(f"poster_{name}", bay)
    return (
        (a, "A   Between windows; none fits by a door"),
        (b, "B   On shut shops"),
        (c, "C   On the windows of open shops"),
        (d, "D   Not taken: on the windows of houses"),
    )


def posters(parts, out):
    """Where a poster hangs, as the question, and the sheets themselves beside today's."""
    made = [(piece(house), words) for house, words in places_for_posters(parts)]
    first.page([made[:2], made[2:]], out / "posters-where.png")
    large = [[(piece(house, times=NEAR), words)] for house, words in places_for_posters(parts)]
    first.page(large, out / "posters-where-large.png")
    sheets = [(f"poster_{name}", "Torn" if name.endswith("torn") else "") for name in
              (*POSTERS, "leader_torn", "rules_torn", "wanted_torn")]  # fmt: skip
    first.page(
        [
            [(parts.today(f"poster_{name}", over=5), "Today" if name == "leader" else "") for name in POSTERS],
            [(parts.alone(name), words) for name, words in sheets],
            *([(parts.alone(name, times=NEAR), words) for name, words in sheets[k : k + 5]] for k in (0, 5)),
        ],
        out / "posters.png",
    )


# ---------------------------------------------------------------------------------- the signs ---


def places_for_signs(parts):
    """Every place a sheet and a sign of the resistance can have on the new ground floors, each on six bays."""
    wall, shut, opened = (House(parts, 6, 1, color, pipes="") for color in ("straw", "clay", "wheat"))
    wall.row("lit_kitchen dark_plant dark_drawn dark_flowers lit_lamp dark_shutters")
    wall.hang("poster_rules", bay=0).hang("sign_sprout_0", bay=1).hang("poster_leader", "sign_two_birds_1", bay=2)
    wall.hang("sign_closed_eye_2", "poster_leader_torn", bay=3).hang("sign_closed_eye_3", bay=4)
    shut.row("shop_grocer_shut - shop_cafe_boarded - shop_signs_shut -")
    shut.hang("sign_two_birds_2", x=23, on="shutter").hang("poster_uniform", x=109)
    shut.hang("sign_sprout_1", x=128 + 23, on="boards").hang("poster_rules", x=128 + 102)
    shut.hang("poster_leader", "sign_closed_eye_0", x=256 + 23, on="shutter").hang("poster_wanted", x=256 + 109)
    opened.row("shop_bread - shop_pharmacy - shop_cafe -")
    over = (("poster_leader", "sign_small_sprout_3"), ("poster_rules", "sign_small_sprout_1"))
    opened.hang("poster_rules", x=58, lower=6).hang(*over[0], x=128 + 58, lower=6, on=None)
    opened.hang("poster_uniform", x=256 + 58, lower=6).hang(*over[1], x=256 + 110, lower=6, on=None)
    return (
        (wall, "On the wall, beside sheets, over one and under a torn one"),
        (shut, "On shops that are shut or boarded up, beside their own scribbles"),
        (opened, "On open shops: sheets, and a small sprout where there is a sheet under it"),
    )


def old_wall(parts, name, pair, times):
    """A sign on today's wall, three cells wide, as the game stands it there."""
    wide, foot = 3 * TILE, 2 * TILE
    scene = Image.new("RGBA", (wide, foot + 8))
    wall = multiplied(parts.drawn("wall"), WALLS["straw"], WALL_SHARE_TODAY)
    walk = Image.open(sheet.police.ART / "tiles/sidewalk.png").convert("RGBA")
    for x in range(0, wide, TILE):
        for y in range(0, foot, TILE):
            kit.lay(scene, wall, (x, y))
        kit.lay(scene, parts.drawn("wall_base"), (x, foot - TILE))
        kit.lay(scene, walk, (x, foot))
    kit.lay(scene, parts.sign(f"sign_{name}_{pair}"), (TILE, foot - TILE - 4))
    return first.larger(scene, times)


def signs(parts, out):
    """Where the resistance's signs stand on the new fronts, and the three signs in their four pairs of colors."""
    for times, name in ((ZOOM, "signs-where"), (NEAR, "signs-where-large")):
        first.page(
            [[(piece(house, times=times), words)] for house, words in places_for_signs(parts)], out / f"{name}.png"
        )
    rows = [[(old_wall(parts, which, 0, ZOOM), f"Today: {SIGN_NAMES[which].lower()}") for which in SIGNS]]
    for times in (ZOOM, NEAR):
        for which in SIGNS if times == ZOOM else ():
            house = House(parts, 5, 1, "straw", pipes="").row("dark_plant lit_lamp dark_drawn dark_cat lit_books")
            for pair in range(len(PAIRS)):
                house.hang(f"sign_{which}_{pair}", bay=pair)
            rows.append([(piece(house, times=times), f"{SIGN_NAMES[which]}, in its four pairs of colors")])
    first.page(rows, out / "signs.png")


KINDS_OF_SHEETS = ("leader", "rules", "curfew", "uniform", "wanted")  # `PosterArt.Kind`, in its order


class LateStreet:
    """Thirty tiles of a street running across, two blocks of it with the street between them."""

    WIDE, LINE, HIGH = 30 * TILE, 250, 400

    def __init__(self, west, block, names, folder):
        """The first block begins `west` tiles in and each is `block` tiles long. A street is six tiles wide."""
        line, size = self.LINE, (self.WIDE, self.HIGH)
        self.west = [west * TILE, (west + block + 6) * TILE]
        ends = [self.west[0] - 6 * TILE, self.west[0] + block * TILE, self.west[1] + block * TILE]
        ups = [sheet.Band(v, v + 64, v + 128, v + 192) for v in ends]
        across = sheet.Band(line, line + 64, line + 128, line + 192)
        self.scene = sheet.ground(size, (0, line % TILE), ups, [across], names, folder)
        lots = [(x, -64, x + block * TILE, line) for x in self.west]
        sheet.Shade(size).under(lots, (0, line % TILE)).fall(self.scene)

    def drawn(self, at):
        street = sheet.base.Street(self.scene, None)
        parent(street, (at, self.LINE + 42), 2)
        return street.drawn()


def old_sheets(parts, flat, house, at):
    """The sheets of a house of today, each on its cell. None of them hangs over another here."""
    for one in house["sheets"]:
        made = parts.drawn(f"poster_{KINDS_OF_SHEETS[one['kind']]}")
        kit.lay(flat, made, (at[0] + round(one["x"]), at[1] + round(one["y"])))


def old_street(parts):
    """Two blocks of today's city on a late day as the game paints them, from what `today_street.gd` wrote down: the
    pictures of each house, its sheets, and over them the signs of the resistance."""
    told = json.loads((parts.renders / "today_street.json").read_text())["street"]
    street = LateStreet(4, 8, sheet.TODAY, sheet.police.ART / "tiles")
    flat = Image.new("RGBA", (street.WIDE, street.HIGH))
    for house in told["houses"]:
        at = (street.west[0] + round(house["x"]), street.LINE)
        signs = [one for one in house["pictures"] if one["picture"].startswith("graffiti/")]
        for painted in ([one for one in house["pictures"] if one not in signs], signs):
            for one in painted:
                made = multiplied(parts.drawn(one["picture"].split("/")[1]), one["color"], 1.0)
                x, y = at[0] + round(one["x"]), at[1] + round(one["y"])
                if one["standing"]:
                    x, y = x - made.width // 2, y - made.height
                kit.lay(flat, made, (x, y))
            if painted is not signs:
                old_sheets(parts, flat, house, at)
    street.scene.alpha_composite(first.larger(flat, ZOOM))
    return street.drawn(street.west[0] + 150)


def new_street(parts):
    """The same length of street in the bigger city, with the same two signs, one of them over a sheet, and a sheet on
    nearly every place there is for one."""
    west = House(parts, 5, 3, "clay")
    west.row("lit_lamp dark_plant dark_drawn lit_books door_green")
    west.row("dark_plant dark_drawn lit_kitchen dark_shutters dark_cat", 1)
    west.row("dark_drawn lit_blind dark_shutters dark_cooler dark_drawn", 2)
    west.hang("poster_leader", bay=0).hang("poster_leader", "sign_closed_eye_1", bay=1).hang("sign_two_birds_1", bay=2)
    east = House(parts, 5, 3, "umber")
    east.row("shop_bread - shop_cafe_shut - door_black")
    east.row("dark_drawn dark_shutters dark_plant lit_lamp dark_drawn", 1)
    east.row("dark_cat dark_drawn lit_shutters dark_drawn dark_plant", 2)
    east.hang("poster_leader", x=58, lower=6).hang("poster_rules", x=110, lower=6)
    east.hang("poster_leader", x=128 + 23).hang("poster_leader", x=128 + 110)
    street = LateStreet(2, 10, sheet.PLANNED, sheet.PARTS)
    for house, x in ((west, street.west[0]), (east, street.west[1])):
        over = roof(house.wide)
        kit.stand(street.scene, over, (x, street.LINE - house.high), (0, over.height))
        house.stand(street.scene, (x, street.LINE))
    return street.drawn(street.west[0] + 190)


def late(parts, out):
    """The two streets of a late day, one under the other."""
    first.page(
        [
            [(old_street(parts), "Today, day 13, all seven tasks done: 13 sheets, 2 signs of the resistance")],
            [(new_street(parts), "The new fronts: the same 2 signs, and 6 sheets")],
        ],
        out / "late-street.png",
    )


def streets(parts, out):
    for name, build in (("street", ordinary), ("street-later", later)):
        kit.keep(build(parts).convert("RGB"), out / f"{name}.png")


PAGES = {
    "shops": shops, "shut": shut, "doors": doors, "windows": windows, "machine": machine, "seam": seam,
    "iron": iron_and_stone, "sill": at_the_sill, "burnt": burnt, "posters": posters, "signs": signs,
    "streets": streets, "late": late,
}  # fmt: skip


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--today", type=Path, required=True, help="the game's drawings as svg-preview.sh writes them")
    parser.add_argument("--renders", type=Path, default=FOLDER / "renders", help="what make.py made")
    parser.add_argument("--out", type=Path, default=FOLDER, help="the folder the pictures go to")
    parser.add_argument("--only", nargs="*", choices=PAGES, help="these pages alone")
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    parts = Parts(options.renders, options.today)
    for name, build in PAGES.items():
        if options.only is None or name in options.only:
            build(parts, options.out)


if __name__ == "__main__":
    main()
