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
WALLS["ash"] = "8d8680"  # a burnt house's wall, drained of its color (`Palette.burnt_wall()`)
WALL_SHARE, WALL_SHARE_TODAY = 0.86, 0.58
KINDS = {"grocer": "a", "cafe": "b", "pharmacy": "c", "signs": "d", "bread": None}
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

    def lay(self, scene, name, at):
        """Lays a part with its ground point, the west end of its bay on the foot of the wall, at a point."""
        made, (dx, dy) = self.part(name), self.table[name]["foot"]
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
    "green": "House door", "red": "House door", "blue": "House door", "steel": "Workshop", "burnt": "Burnt",
}  # fmt: skip
HER_DOOR = {"shut": "Her door", "open": "Open", "sealed": "Sealed", "sealed_open": "Sealed, open"}
WINDOWS = [
    [("dark_plant", "Dark"), ("dark_cat", "Dark"), ("dark_drawn", "Dark"), ("lit_lamp", "Lit"), ("lit_kitchen", "Lit"),
     ("lit_books", "Lit"), ("lit_blind", "Lit")],
    [("dark_bars", "Ground floor"), ("lit_bars", "Lit"), ("dark_flowers", "Flowers"), ("lit_flowers", "Lit"),
     ("dark_cooler", "Cooler"), ("dark_shutters", "Shutters"), ("lit_shutters", "Lit")],
    [("tall_dark", "Tall"), ("tall_lit", "Tall, lit"), ("burnt", "Burnt"), ("tall_burnt", "Tall, burnt"),
     ("sealed", "The neighbor's")],
]  # fmt: skip
OLD_WINDOWS = {
    "window_dark": "Today: dark", "window_lit": "Lit", "window_tall_dark": "Tall", "window_tall_lit": "Tall, lit",
    "window_shuttered_dark": "Shutters", "window_shuttered_lit": "Lit", "window_burnt": "Burnt",
    "window_tall_burnt": "Tall, burnt", "window_boarded_sealed": "The neighbor's",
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


class House:
    """One house, put together from the parts. Its picture has `ROOM` rows over its wall and under it."""

    ROOM = 40

    def __init__(self, parts, bays, floors, color, pipes=True):
        self.parts, self.bays, self.wide, self.high = parts, bays, bays * BAY, floors * FLOOR
        self.foot = self.ROOM + self.high
        self.made = Image.new("RGBA", (self.wide, self.high + 2 * self.ROOM))
        wall = parts.wall((self.wide, self.high), self.high, color)
        self.made.paste(wall, (0, self.ROOM))
        for bay in range(bays):
            self.put("plinth", bay)
            self.put("cornice", bay, floors)
            for floor in range(1, floors):
                self.put("course", bay, floor - 1)
        if pipes:
            for x in (-4, self.wide - 12):
                for floor in range(floors):
                    parts.lay(self.made, "pipe_on" if floor else "pipe", (x, self.foot - floor * FLOOR))
        for x in (0, self.wide - 1):  # the house's own edge
            self.made.paste((*(int(v * 255) for v in (0.2, 0.18, 0.2)), 255), (x, self.ROOM, x + 1, self.foot))

    def put(self, name, bay, floor=0):
        self.parts.lay(self.made, name, (round(bay * BAY), self.foot - floor * FLOOR))
        return self

    def row(self, names, floor=0):
        """A floor's windows and doors from the west, a blank for what is left out."""
        for bay, name in enumerate(names.split()):
            if name != "-":
                self.put(name if name.split("_")[0] in ("door", "her", "shop") else f"window_{name}", bay, floor)
        return self

    def stand(self, scene, at):
        kit.stand(scene, self.made, at, (0, self.foot))


def roof(width):
    """A roof of the planned corner, cut or drawn out to a house's width."""
    made = sheet.part("roof_deep")
    done, half = Image.new("RGBA", (width, made.height)), width // 2
    for x in range(0, width, 64):
        done.paste(made.crop((64, 0, 128, made.height)), (x, 0))
    done.paste(made.crop((0, 0, min(half, 160), made.height)), (0, 0))
    end = min(width - half, 160)
    done.paste(made.crop((made.width - end, 0, made.width, made.height)), (width - end, 0))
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
            over = roof(house.wide)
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
    west.row("shop_bread - door_green shop_grocer -")
    west.row("lit_lamp dark_plant dark_flowers lit_books dark_drawn", 1).row(
        "dark_cat lit_kitchen dark_plant dark_cooler lit_blind", 2
    )
    hers = House(parts, 5, 3, "clay")
    hers.row("lit_bars dark_bars her_door_shut dark_bars dark_bars")
    hers.row("dark_plant lit_kitchen dark_drawn dark_flowers lit_lamp", 1).row(
        "lit_books dark_cat dark_plant lit_blind dark_drawn", 2
    )
    east = House(parts, 5, 4, "umber")
    east.row("shop_cafe - door_blue shop_signs_board -")
    east.row("tall_dark tall_lit tall_dark tall_lit tall_dark", 1)
    east.row("dark_shutters lit_lamp dark_plant lit_shutters dark_drawn", 2).row(
        "dark_cat dark_drawn lit_books dark_plant dark_cooler", 3
    )
    for floor, name in ((1, "escape_landing_a"), (2, "escape_b"), (3, "escape_a")):
        east.put(name, 3, floor)
    made = Scene([(west, 0, 0), (hers, 5, 64), (east, 10, 0)], [(parts, "yard_west", 5), (parts, "yard_east", 8)])
    street = made.street
    sheet.man(street, "father", made.at(7.5, -50), 6.0)
    parent(street, made.at(3.5, 40), 2)
    street.stands(made.at(1.9, 24), "south")
    street.walks(made.at(10.3, 44), "west", 5)
    street.walks(made.at(12.6, 22), "east", 1, sheet.places.OTHER_COAT)
    street.vehicle(made.van, made.at(6.6, 80), "west")
    return made.drawn()


def later(parts):
    """A street once the regime has it: shops shut and boarded up, a public house, a burnt one, posters."""
    west = House(parts, 5, 3, "dust")
    west.row("shop_pharmacy_shut - dark_bars door_red dark_drawn").row(
        "dark_shutters dark_shutters sealed lit_shutters dark_shutters", 1
    )
    west.row("dark_drawn lit_blind dark_shutters dark_drawn dark_shutters", 2)
    public = House(parts, 4, 3, "wheat")
    public.row("dark_bars - - dark_bars").put("portico", 1)
    public.row("tall_dark - - tall_lit", 1).row("dark_drawn lit_blind dark_drawn dark_drawn", 2)
    burnt = House(parts, 3, 3, "ash")
    burnt.row("shop_burnt - door_burnt").row("burnt tall_burnt burnt", 1).row("burnt burnt burnt", 2)
    east = House(parts, 3, 4, "clay")
    east.row("door_steel shop_bread_boarded -").row("dark_shutters dark_drawn lit_shutters", 1)
    east.row("dark_plant dark_shutters dark_drawn", 2).row("dark_cat dark_drawn lit_blind", 3)
    for bay, name in ((1.5, "poster_leader"), (2.5, "poster_rules"), (3.5, "poster_leader")):
        west.put(name, bay)
    for bay, name in ((0.5, "poster_uniform"), (2.5, "poster_rules_torn")):
        public.put(name, bay)
    made = Scene([(west, 0, 0), (public, 5, 0), (burnt, 9, 0), (east, 12, 0)])
    street = made.street
    sheet.man(street, "policeman", made.at(5.4, 24), 7.0)
    parent(street, made.at(10.2, 42), 6)
    street.walks(made.at(3.4, 30), "east", 3)
    street.vehicle(made.van, made.at(12.4, 80), "west")
    return made.drawn()


def streets(parts, out):
    for name, build in (("street", ordinary), ("street-later", later)):
        kit.keep(build(parts).convert("RGB"), out / f"{name}.png")


PAGES = {"shops": shops, "shut": shut, "doors": doors, "windows": windows, "streets": streets}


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
