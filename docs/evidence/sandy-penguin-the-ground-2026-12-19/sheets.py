"""Puts the pictures together from the pieces in `renders/`.

    uv run python sheets.py --today DIR [--renders DIR] [--out DIR] [--only NAME ...]

Run from the repository root. `--today` holds the game's drawings of today as `tools/svg-preview.sh --scale 1` writes
them (the README has the command). The ground is laid by `lay.py`; the houses are those of
`azure-lynx-all-the-fronts-2026-12-19`, whose `sheets.py` also brings the people, the cars and the page with words, all
run from there.
"""

import argparse
import importlib.util
import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.dont_write_bytecode = True
FOLDER = Path(__file__).resolve().parent
sys.path.insert(0, str(FOLDER))

import lay  # noqa: E402

FRONTS = FOLDER.parent / "azure-lynx-all-the-fronts-2026-12-19"
spec = importlib.util.spec_from_file_location("fronts_sheets", FRONTS / "sheets.py")
fronts = importlib.util.module_from_spec(spec)
spec.loader.exec_module(fronts)
first, sheet, kit, TILE, ZOOM = fronts.first, fronts.sheet, fronts.kit, fronts.TILE, fronts.ZOOM
GREEN, BROWN, GREY = sheet.police.GREEN, sheet.police.BROWN, sheet.police.GREY

SCREEN = (640, 360)
AMBER, LETHAL, OUTLINE = "#e8b64a", "#8f2f38", "#221f28"  # `Palette.MARK_COSTLY`, `MARK_LETHAL`, `OUTLINE`


ACTS = (("I", (1.02, 0.99, 0.93)), ("II", (0.96, 0.95, 0.93)), ("III", (0.82, 0.86, 0.95)), ("IV", (0.88, 0.79, 0.75)))
DUSK = (0.52, 0.54, 0.74)


def lit(picture, light):
    """A picture in the light of an act or of dusk, which the game lays over the whole of it."""
    *colors, _alpha = picture.convert("RGBA").split()
    return Image.merge(
        "RGB", [c.point([min(255, round(v * k)) for v in range(256)]) for c, k in zip(colors, light, strict=True)]
    )


def dusk(light):
    return tuple(a * b for a, b in zip(light, DUSK, strict=True))


class View:
    """A piece of the city seen from over it: `corner` is the place of the city at its north-west corner."""

    def __init__(self, ground, corner, size):
        self.ground, self.corner, self.size = ground, corner, size
        box = (*corner, corner[0] + size[0], corner[1] + size[1])
        self.scene = first.larger(ground.laid(box), ZOOM)
        self.street = sheet.base.Street(self.scene, None)
        self.grid = (-corner[0] % TILE, -corner[1] % TILE)

    def at(self, x, y):
        return x - self.corner[0], y - self.corner[1]

    def shade(self, *lots):
        """What houses throw on the ground, each lot as (x0, y0, x1, y1) of the city."""
        here = [(*self.at(a, b), *self.at(c, d)) for a, b, c, d in lots]
        sheet.Shade(self.size).under(here, self.grid).fall(self.scene)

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
        fronts.parent(self.street, self.at(x, y), frame)

    def walks(self, x, y, way, frame, coat=None):
        self.street.walks(self.at(x, y), way, frame, coat or sheet.police.COAT)

    def stands(self, x, y, way="south"):
        self.street.stands(self.at(x, y), way)

    def car(self, x, y, way, paint, name="car"):
        one = sheet.base.Vehicle(sheet.base.FOLDER / "models", sheet.REAL, name)
        self.street.vehicle(one, self.at(x, y), way, paint)

    def drawn(self):
        return self.street.drawn()


# ----------------------------------------------------------------------- the crossing of two streets ---


def new_houses(view, parts):
    """The blocks round the first junction: fronts to the north, roofs to the south."""
    foot, east = 6 * TILE, 7 * TILE
    view.shade(
        (-320, -640, 0, 0),
        (east, -640, east + 320, 0),
        (-320, foot, 0, foot + 320),
        (east, foot, east + 320, foot + 320),
    )
    west = fronts.House(parts, 5, 3, "straw")
    west.row("shop_pharmacy - door_green shop_bread -").row("lit_lamp dark_plant dark_flowers lit_books dark_drawn", 1)
    west.row("dark_cat lit_kitchen dark_plant dark_cooler lit_blind", 2)
    right = fronts.House(parts, 5, 3, "umber")
    right.row("shop_grocer - door_black lit_bars dark_flowers").row(
        "dark_plant lit_kitchen dark_cat lit_lamp dark_drawn", 1
    )
    right.row("lit_books dark_drawn dark_plant lit_blind dark_cooler", 2)
    for house, x in ((west, -320), (right, east)):
        house.stand(view.scene, view.at(x, 0))
    for x in (-320, east):
        sheet.put(view.scene, "roof_10", view.at(x, foot + 64))


def old_houses(view, today):
    """The same on today's streets and blocks, with today's fronts."""
    foot = east = 6 * TILE
    view.shade(
        (-256, -512, 0, 0),
        (east, -512, east + 256, 0),
        (-256, foot, 0, foot + 256),
        (east, foot, east + 256, foot + 256),
    )
    shops = ((0, "storefront_c_awning"), (2, "storefront_d"), (4, "storefront_a_awning"), (6, "storefront_b"))
    for x, floors, color, seed in ((-256, 3, "shops", 4), (east, 4, "hers", 9)):
        sheet.OldHouse(view.scene, today, view.at(x, -256), 8, 8, floors, color, seed).draw(shops=shops)
    for x, color in ((-256, "far west"), (east, "far")):
        sheet.OldHouse(view.scene, today, view.at(x, foot), 8, 8, 1, color, 1).draw()


def crossing(parts, options, main=False, route=(), day=None, people=True):
    """One whole screen at a crossing of two streets, new."""
    ground = lay.Ground(options.renders, main=(0,) if main else (), route=route, day=day)
    view = View(ground, (112 - 320, -150), SCREEN)
    new_houses(view, parts)
    if people:
        view.her(-92, 40)
        view.walks(-12, 26, "west", 5)
        view.walks(112, 40, "east", 1, sheet.places.OTHER_COAT)
        view.walks(250, 164, "west", 3, sheet.places.OTHER_COAT)
        view.car(-100, 112, "east", BROWN)
        view.car(345, 80, "west", GREEN)
        view.car(136, 250, "north", GREY)
    return view


def old_crossing(options, main=False, route=(), day=None, people=True):
    """The same crossing as the game has it today: today's ground, streets and houses."""
    view = View(lay.Today(main=(0,) if main else (), route=route, day=day), (96 - 320, -150), SCREEN)
    old_houses(view, options.today)
    if people:
        view.her(-92, 40)
        view.walks(-12, 26, "west", 5)
        view.walks(96, 40, "east", 1, sheet.places.OTHER_COAT)
        view.walks(230, 164, "west", 3, sheet.places.OTHER_COAT)
        view.car(-100, 112, "east", BROWN)
        view.car(325, 80, "west", GREEN)
        view.car(112, 250, "north", GREY)
    return view


def crossings(parts, options):
    for name, main in (("crossing", False), ("crossing-main-road", True)):
        first.page(
            [
                [(crossing(parts, options, main).drawn(), "New, one whole screen")],
                [(old_crossing(options, main).drawn(), "Today's ground, streets and houses")],
            ],
            options.out / f"{name}.png",
        )


# ------------------------------------------------------------------------------ close to the ground ---


def cut(ground, x, y, wide, high, times):
    return first.larger(ground.laid((x, y, x + wide, y + high)), times)


def sidewalks(_parts, options):
    """The four curbs, a corner and the route's curbs, close, each beside today's."""
    new, old = lay.Ground(options.renders, sparse=False), lay.Today()
    dyed = {("across", 0, 0), ("across", -1, 0), ("up", 0, 0), ("up", 0, -1)}
    new_route, old_route = lay.Ground(options.renders, route=dyed, sparse=False), lay.Today(route=dyed)
    first.page(
        [
            [(cut(new, 0, 0, 160, 150, 4), "New: a corner with lowered curbs"), (cut(old, 0, 0, 160, 150, 4), "Today")],
            [
                (cut(new, -160, 0, 160, 80, 4), "A street running across, its north side"),
                (cut(old, -160, 0, 160, 80, 4), "Today"),
            ],
            [(cut(new, -160, 112, 160, 80, 4), "Its south side"), (cut(old, -160, 112, 160, 80, 4), "Today")],
            [
                (cut(new_route, 0, 192, 160, 80, 4), "The curbs her route has"),
                (cut(old_route, 0, 192, 160, 80, 4), "Today"),
            ],
        ],
        options.out / "sidewalks.png",
    )


def roads(_parts, options):
    """The roads of both widths with their lines, crossings and places to wait."""
    new, old = lay.Ground(options.renders, main=(1,)), lay.Today(main=(1,))
    up, across = 17 * TILE, 14 * TILE
    first.page(
        [
            [
                (cut(new, 0, -112, 224, 240, 3), "New: a street running up, 3 tiles of road"),
                (cut(old, 0, -112, 192, 240, 3), "Today"),
            ],
            [(cut(new, up, -112, 224, 240, 3), "New: the main road"), (cut(old, across, -112, 192, 240, 3), "Today")],
            [
                (cut(new, 192, 40, 224, 112, 3), "New: a street running across, 2 tiles"),
                (cut(old, 160, 40, 192, 112, 3), "Today"),
            ],
        ],
        options.out / "roads.png",
    )


def marks(_parts, options):
    """What lies in the road and the sidewalk here and there, and what the days do to them."""
    folder = options.renders

    def on(floor, names, wide=64, high=64):
        """Pieces on a floor, one after another."""
        base, made = Image.open(folder / f"{floor}.png").convert("RGBA"), []
        for name in names:
            piece = Image.open(folder / f"{name}.png").convert("RGBA")
            one = base.crop((0, 0, wide, high))
            one.alpha_composite(piece, ((wide - piece.width) // 2, (high - piece.height) // 2))
            made.append(one)
        row = Image.new("RGBA", ((wide + 4) * len(made) - 4, high), "#f2efe8")
        for k, one in enumerate(made):
            row.paste(one, (k * (wide + 4), 0))
        return first.larger(row, 4)

    def worn(letters):
        kinds = ("hairline", "cracked", "broken")
        return [f"{kind}_{letter}" for kind in kinds for letter in letters]

    first.page(
        [
            [
                (
                    on("asphalt", ("lid", "valve", "patch_c", "seam_a", "drain_n", "drain_w")),
                    "In the road: covers, a patch, a seam, drains",
                )
            ],
            [(on("sidewalk", ("plate",)), "In the sidewalk"), (on("asphalt", ("patch_b",), 100), "A wide patch")],
            [(on("sidewalk", worn("abcd"), 32, 32), "Cracks and holes, from slight to bad")],
            [(on("asphalt", worn("abcd"), 32, 32), "The same on the road")],
            [(on("alley", worn("abcd"), 32, 32), "And in an alley")],
        ],
        options.out / "marks.png",
    )


# The first day with a crack, one in the middle and the last, and how far the city has come down on each, as
# `Tuning.degradation_for()` has it.
DAYS = ((5, 0.1), (9, 0.5), (14, 1.0))


def days(parts, options):
    """The crossing when the city has come down all the way, and what three days do to a street and an alley."""
    first.page(
        [
            [(crossing(parts, options, day=1.0).drawn(), "New, on the last day")],
            [(old_crossing(options, day=1.0).drawn(), "Today, on the last day")],
        ],
        options.out / "last-days.png",
    )
    alley, old_alley = {(0, 0): [("alley", 5, 0, 2, 10)]}, {(0, 0): [("alley", 6, 0, 2, 8)]}
    rows = []
    for day, share in DAYS:
        new, old = lay.Ground(options.renders, lots=alley, day=share), lay.Today(lots=old_alley, day=share)
        rows.append(
            [
                (cut(new, 64, 64, 400, 220, 2), f"Day {day}, new: road, sidewalk and an alley"),
                (cut(old, 64, 64, 400, 220, 2), f"Day {day}, today"),
            ]
        )
    first.page(rows, options.out / "days.png")


def one_doorstep(walk, step):
    """A doorstep alone, two tiles by two, with sidewalk round it."""
    made = Image.new("RGBA", (6 * TILE, 4 * TILE))
    for path, (x0, y0, x1, y1) in ((walk, (0, 0, *made.size)), (step, (2 * TILE, TILE, 4 * TILE, 3 * TILE))):
        whole = Image.open(path).convert("RGBA")
        for x in range(x0, x1, whole.width):
            for y in range(y0, y1, whole.height):
                made.paste(whole, (x, y))
    return first.larger(made, 2)


def floors(_parts, options):
    """Alleys, squares and the other paved places."""
    rows = []
    names = {
        "alley": "An alley",
        "square": "A square",
        "quiet_square": "A quiet square",
        "courtyard": "A courtyard",
        "precinct": "The precinct",
        "doorstep": "A doorstep",
    }
    old = {"alley": "layers/alley_base", "square": "plaza", "doorstep": "stoop"}
    for name, words in names.items():
        pair = []
        for path in (options.renders / f"{name}.png", lay.ART / f"{old.get(name, name)}.png"):
            whole, made = Image.open(path).convert("RGBA"), Image.new("RGBA", (6 * TILE, 4 * TILE))
            for x in range(0, made.width, whole.width):
                for y in range(0, made.height, whole.height):
                    made.paste(whole, (x, y))
            pair.append(first.larger(made, 2))
        if name == "doorstep":  # there is one in the city, two tiles by two, so it is shown as one
            walks = (options.renders / "sidewalk.png", lay.ART / "sidewalk.png")
            pair = [
                one_doorstep(*both)
                for both in zip(walks, (options.renders / "doorstep.png", lay.ART / "stoop.png"), strict=True)
            ]
        rows += [(pair[0], f"{words}, new"), (pair[1], "Today")]
    first.page([rows[k : k + 4] for k in range(0, len(rows), 4)], options.out / "floors.png")


def home(parts, options):
    """Her door with the doorstep before it, between her front yards, and the same place in the game of today."""
    ground = lay.Ground(options.renders, lots={(-1, -1): [("doorstep", 4, 8, 2, 2)]})
    view = View(ground, (-325, -180), (325, 230))
    view.shade((-320, -640, 0, -64), (-320, -64, -192, 0), (-128, -64, 0, 0))
    house = fronts.House(parts, 5, 3, "clay")
    house.row("lit_bars dark_bars her_door_shut dark_bars dark_bars")
    house.row("dark_plant lit_kitchen dark_drawn dark_flowers lit_lamp", 1)
    house.stand(view.scene, view.at(-320, -64))
    for name, x in (("yard_west", -320), ("yard_east", -128)):
        made, at = parts.part(name), parts.table[name]["foot"]
        kit.stand(view.scene, made, view.at(x, -64), at)
    view.her(-215, 22)
    view.walks(-60, 40, "west", 5)
    today = Image.open(FOLDER / "home-today.png").convert("RGBA")
    first.page([[(view.drawn(), "New, at her door"), (today, "Today, in the game")]], options.out / "home.png")


def street_ends(_parts, options):
    """Where a street ends at another, so that a corner has one crossing: the four ways it can lie."""
    words = {
        "s": "No street to the south",
        "n": "No street to the north",
        "w": "No street to the west",
        "e": "No street to the east",
    }
    made = []
    for side, text in words.items():
        ground = lay.Ground(options.renders, sparse=False, ends=[(0, 0, side)])
        made.append((cut(ground, 0, 0, 7 * TILE, 6 * TILE, 2), text))
    first.page([made[:2], made[2:]], options.out / "street-ends.png")


def park(_parts, options):
    """A park's block with its paths, whole, and the lawn of today."""
    new = View(
        lay.Ground(options.renders, lots={(0, 0): [("grass", 0, 0, 10, 10)]}, parks=[(0, 0)]), (128, 96), (512, 480)
    )
    new.her(6 * TILE + 224, 10 * TILE + 60)
    new.walks(330, 350, "west", 5)
    old = View(lay.Today(lots={(0, 0): [("grass", 0, 0, 8, 8)]}), (96, 96), (448, 448))
    old.her(6 * TILE + 180, 10 * TILE + 60)
    old.walks(300, 350, "west", 5)
    drawn = new.drawn()
    first.page(
        [
            [(drawn, "New: a park's paths, with no trees yet")],
            [(lit(drawn.crop((0, 340, 1024, 720)), dusk(ACTS[-1][1])), "The same at dusk, in the last act")],
            [(old.drawn(), "Today: grass alone")],
        ],
        options.out / "park.png",
    )


def blocks(_parts, options):
    """A piece of the bare city, so wide that a pattern would show, at half the size it has on screen."""
    lots = {(0, 0): [("alley", 4, 0, 2, 10)], (1, 1): [("square", 0, 0, 4, 4)], (1, 0): [("grass", 0, 0, 10, 10)]}
    old = {k: [(f, c, r, min(w, 8), min(h, 8)) for f, c, r, w, h in v] for k, v in lots.items()}
    new = lay.Ground(options.renders, main=(1,), lots=lots, parks=[(1, 0)]).laid((-320, -300, 960, 760))
    today = lay.Today(main=(1,), lots=old).laid((-320, -300, 960, 760))
    first.page(
        [[(new, "New: two screens wide and three high, at half its size, the houses left out")], [(today, "Today")]],
        options.out / "wide.png",
    )


# ---------------------------------------------------------------------- what is read on top of it ---


def calm(parts, options):
    """Her route and the marks over what is dangerous, on both grounds."""
    views = []
    for make, middle, walker in ((crossing, 112, (250, 164)), (old_crossing, 96, (230, 164))):
        route = {("across", -1, 0), ("up", 0, 0)}
        view = make(parts, options, route=route) if make is crossing else make(options, route=route)
        view.caret(-12, -30)
        view.caret(walker[0], walker[1] - 56, 11.0)
        view.caret(middle + 233, 22, 11.0, LETHAL)
        views.append(view.drawn())
    first.page(
        [[(views[0], "New: her route's yellow curbs, and the marks over danger")], [(views[1], "Today")]],
        options.out / "what-is-read.png",
    )


def acts(parts, options):
    """The middle of a crossing of the main road, with its red curbs and her route's yellow ones on the street over it,
    in the light of each act, at noon and at dusk."""
    box = (120, 60, 840, 450)
    route = {("across", -1, 0), ("across", 0, 0)}
    new = crossing(parts, options, True, route).drawn().crop(box)
    old = old_crossing(options, True, route).drawn().crop(box)
    rows = []
    for act, light in ACTS:
        rows.append(
            [
                (lit(new, light), f"Act {act}, new"),
                (lit(new, dusk(light)), "At dusk, new"),
                (lit(old, dusk(light)), "At dusk, today"),
            ]
        )
    first.page(rows, options.out / "lights.png")


PAGES = {
    "sidewalks": sidewalks,
    "roads": roads,
    "marks": marks,
    "days": days,
    "floors": floors,
    "home": home,
    "ends": street_ends,
    "park": park,
    "crossings": crossings,
    "calm": calm,
    "blocks": blocks,
    "acts": acts,
}


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--today", type=Path, required=True, help="the game's drawings as svg-preview.sh writes them")
    parser.add_argument("--renders", type=Path, default=FOLDER / "renders", help="what make.py made")
    parser.add_argument("--out", type=Path, default=FOLDER, help="the folder the pictures go to")
    parser.add_argument("--only", nargs="*", choices=PAGES, help="these pages alone")
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    parts = fronts.Parts(FRONTS / "renders", options.today)
    for name, build in PAGES.items():
        if options.only is None or name in options.only:
            build(parts, options)


if __name__ == "__main__":
    main()
