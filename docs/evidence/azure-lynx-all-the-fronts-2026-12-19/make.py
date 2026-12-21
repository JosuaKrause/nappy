"""Renders the parts of the fronts' family, each a picture of its own without its wall.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --threads 8 --python-exit-code 1 --python make.py -- \
        --out DIR --today DIR [--only NAME ...]

For each part DIR gets NAME.png at the game's size, and with `--fine FOLDER` FOLDER/NAME.png, eight times finer, with
the level wall it was rendered in. `parts.json` in DIR says where on each picture the part's ground point is: the west
end of its bay, on the foot of the wall.
"""

import argparse
import json
import sys
from pathlib import Path

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent / "azure-lynx-one-shop-one-door-2026-12-15")]

import graffiti  # noqa: E402
import houses  # noqa: E402
import kit  # noqa: E402
import posters as printed  # noqa: E402
import shops  # noqa: E402
import shut  # noqa: E402
import signs  # noqa: E402
from drawing import Picture, Renders, save, smaller  # noqa: E402
from fronts import BAY, BEYOND, HouseDoor, SashWindow, across, course, plinth  # noqa: E402

SHOP = (-8, -14, (144, 94))  # what shows at a shop's left and lower edges, and its width and height


def shop(front, *how):
    """A shop's part: the class of its front, and what that is told beside the scene and its place."""

    def build():
        return kit.standing(lambda scene: front(scene, 0, *how), 2 * BAY, 130, [shops.Storefront.hole(0)])

    return build


PARTS = {}
for number, (kind, look) in enumerate(shops.KINDS.items()):
    worn = shut.faded(look)
    PARTS[f"shop_{kind}"] = (shop(shops.Storefront, look, True), *SHOP)
    PARTS[f"shop_{kind}_board"] = (shop(shops.Storefront, look, False), *SHOP)
    PARTS[f"shop_{kind}_shut"] = (shop(shut.ShutShop, worn, shut.SPRAYS[kind], number), *SHOP)
    PARTS[f"shop_{kind}_boarded"] = (shop(shut.BoardedShop, worn, number), *SHOP)
PARTS["shop_burnt"] = (shop(shut.BurntShop), -8, -14, (144, 110))  # with the soot over it


def bay(build, hole, wide=BAY, rows=240):
    """A part that stands in a bay, or in two, of the wall."""
    return lambda: kit.standing(build, wide, rows, [hole] if hole else [])


DOOR = (0, -10, (64, 94))  # a door's picture, from the west end of its bay
MIDDLE = BAY / 2
for name, look in houses.DOORS.items():
    PARTS[f"door_{name}"] = (bay(lambda s, k=look: HouseDoor(s, MIDDLE, k), HouseDoor.hole(MIDDLE)), *DOOR)
PARTS["door_steel"] = (bay(lambda s: houses.SteelDoor(s, MIDDLE), houses.SteelDoor.hole(MIDDLE)), *DOOR)
PARTS["door_burnt"] = (bay(lambda s: houses.BurntDoor(s, MIDDLE), HouseDoor.hole(MIDDLE)), 0, -10, (64, 100))
for name, opened, sealed in (("shut", 0, 0), ("open", 1, 0), ("sealed", 0, 1), ("sealed_open", 1, 1)):
    her = bay(lambda s, o=opened, c=sealed: houses.HomeDoor(s, MIDDLE, bool(o), bool(c)), HouseDoor.hole(MIDDLE))
    PARTS[f"her_door_{name}"] = (her, *DOOR)
PARTS["portico"] = (bay(lambda s: houses.Portico(s, BAY), houses.Portico.hole(BAY), 2 * BAY), 8, -12, (112, 104))

# A window is rendered on the second floor.
WINDOW, WINDOW_HOLE = (0, 64 + 2, (64, 64)), SashWindow.hole(MIDDLE, 1)
WINDOWS = {
    "dark_plant": ("dark plant",),
    "dark_cat": ("dark blind",),
    "dark_drawn": ("dark drawn",),
    "lit_lamp": ("lit lamp",),
    "lit_kitchen": ("lit kitchen",),
    "lit_books": ("lit books",),
    "lit_blind": ("lit blind",),
    "dark_flowers": ("dark blind", "flowers"),
    "lit_flowers": ("lit lamp", "flowers"),
    "dark_cooler": ("dark drawn", "cooler"),
    "dark_shutters": ("dark drawn", "shutters"),
    "lit_shutters": ("lit books", "shutters"),
    "sealed": ("dark drawn", "sealed"),
}
for name, how in WINDOWS.items():
    PARTS[f"window_{name}"] = (bay(lambda s, w=how: houses.Window(s, MIDDLE, 1, *w), WINDOW_HOLE), *WINDOW)
    if name != "sealed":  # every window of a ground floor is barred; the neighbor's is on the floor over it
        behind = bay(lambda s, w=how: houses.Window(s, MIDDLE, 1, *w, barred=True), WINDOW_HOLE)
        PARTS[f"window_{name}_bars"] = (behind, *WINDOW)
TALL_HOLE = houses.TallWindow.hole(MIDDLE, 1)
for name, how in {"dark": ("dark plant", "balustrade"), "lit": ("lit lamp", "balustrade")}.items():
    PARTS[f"window_tall_{name}"] = (bay(lambda s, w=how: houses.TallWindow(s, MIDDLE, 1, *w), TALL_HOLE), *WINDOW)
for name, kind, cut, high in (
    ("window_burnt", houses.Window, WINDOW_HOLE, 24.0),
    ("window_burnt_bars", houses.Window, WINDOW_HOLE, 24.0),
    ("window_burnt_top", houses.Window, WINDOW_HOLE, 12.5),  # under the roof's ledge
    ("window_tall_burnt", houses.TallWindow, TALL_HOLE, 24.0),
):
    barred = name.endswith("_bars")
    burnt = bay(lambda s, k=kind, h=high, b=barred: houses.burnt_window(k, h, b)(s, MIDDLE, 1), cut)
    PARTS[name] = (burnt, 0, 64 + 2, (64, 88))

# An escape's floors, and the lowest, which has no flight and its ladder drawn up beside it.
for name, flight, pot in (
    ("a", True, False),
    ("b", True, True),
    ("landing_a", False, False),
    ("landing_b", False, True),
):
    size = (8, 52, (112, 120)) if flight else (0, 100, (120, 96))
    escape = bay(lambda s, f=flight, p=pot: houses.FireEscape(s, BAY, 128, f, p, not f), None, 2 * BAY)
    PARTS[f"escape_{name}"] = (escape, *size)


def to_the_roof():
    """The ladder before a wall that ends at the roof, with no line along that end."""
    scene = kit.standing(lambda s: houses.RoofLadder(s, BAY, 128, 192), 2 * BAY, 192, [])
    for wall in scene.things("wall"):
        scene.lines[wall] = (0, 0)
    return scene


PARTS["escape_roof"] = (to_the_roof, 40, 136, (32, 88))


# What runs along a wall, a bay of it, so that it meets itself at both ends.
ENDS = (-BEYOND, BAY + BEYOND)
PARTS["plinth"] = (bay(lambda s: plinth(s, -2 * BAY, 3 * BAY), None), 0, -4, (64, 16))
PARTS["course"] = (bay(lambda s: course(s, *ENDS, 60), None), 0, 56, (64, 12))
# The ledge is two rows under the wall's head and six over it, where it hides the roof's edge, so that the stone over a
# window, a tall one too, ends under it.
LEDGE, LEDGE_AT = 190, (0, 180, (64, 24))
PARTS["cornice"] = (bay(lambda s: houses.cornice(s, -2 * BAY, 3 * BAY, LEDGE), None, BAY, 240), *LEDGE_AT)
for end, pipe in (("", houses.pipe), ("_burnt", houses.burnt_pipe)):
    for name, foot, high in (("pipe", -8, 72), ("pipe_on", 64, 64)):
        PARTS[name + end] = (bay(lambda s, p=pipe: p(s, 8.0, 260), None, BAY, 300), 0, foot, (16, high))


def burnt_foot(scene):
    plinth(scene, -2 * BAY, 3 * BAY)
    houses.burnt_colors(scene, share=0.45)


# The same of a burnt house. The ledge and the band are two pictures each, laid in turn.
PARTS["plinth_burnt"] = (bay(burnt_foot, None), 0, -4, (64, 16))
for name, seed in (("a", 3), ("b", 8)):
    ledge = bay(lambda s, k=seed: houses.burnt_cornice(s, -2 * BAY, 3 * BAY, LEDGE, k), None, BAY, 240)
    PARTS[f"cornice_burnt_{name}"] = (ledge, *LEDGE_AT)
    band = bay(lambda s, k=seed + 20: houses.burnt_course(s, -2 * BAY, 3 * BAY, 60, k), None)
    PARTS[f"course_burnt_{name}"] = (band, 0, 56, (64, 12))

for name, side in (("west", -1), ("east", 1)):
    yard = bay(lambda s, k=side: houses.FrontYard(s, 0, k), None, 2 * BAY)
    PARTS[f"yard_{name}"] = (yard, -6, -72, (140, 96))

# The parts whose ground point is not on the sidewalk but so many rows up the wall, on a floor's line or the roof's.
OVER = {"window_": 64, "escape_": 128, "pipe_on": 64, "cornice": 192}


def posters(today):
    """The posters, which are printed with the game's drawings in the folder `today`."""
    made = {}
    for number, kind in enumerate(printed.KINDS):
        for torn in (False, True)[: 2 if kind in printed.TEARS else 1]:
            build = bay(lambda s, k=kind, t=torn, n=number: printed.Poster(s, MIDDLE, today, k, t, n), None)
            made[f"poster_{kind}{'_torn' if torn else ''}"] = (build, 16, 18, (32, 36))
    return made


def on_a_sheet(today, kind):
    """A sheet on the plain wall, in the middle of the bay, and the things a sign over it is sprayed on."""

    def build():
        scene = kit.standing(
            lambda s: printed.Poster(s, MIDDLE, today, kind, False, printed.KINDS.index(kind)), BAY, 240, []
        )
        return scene, [
            n for n in range(1, len(scene.lines)) if n not in {*scene.things("wall"), *scene.things("ground")}
        ]

    return build


# What a sign of the resistance is sprayed on: where its middle is there, and which signs, each with its pair of colors.
# A sign over a sheet is two pictures, the paint beside the sheet and the paint on the paper.
SPRAYED = {
    "wall": (BAY, [(which, pair) for which in graffiti.SIGNS for pair in range(len(graffiti.PAIRS))]),
    "shutter": (23, [("two_birds", 2), ("closed_eye", 0)]),  # before a shut shop's door
    "boards": (23, [("sprout", 1)]),  # the same of a boarded up one
    "leader": (32, [("two_birds", 1), ("closed_eye", 0), ("closed_eye", 1), (graffiti.SMALL, 3)]),
    "rules": (32, [(graffiti.SMALL, 1)]),
}
SIGNS = {
    f"sign_{which}_{pair}_{what}": (what, which, pair) for what, (_x, all_) in SPRAYED.items() for which, pair in all_
}


def sprayed(name, today, out, samples):
    """One sign's picture."""
    what, which, pair = SIGNS[name]
    on = None
    if what == "wall":
        scene = kit.bricks()
    elif what in ("shutter", "boards"):
        scene = PARTS["shop_grocer_shut" if what == "shutter" else "shop_cafe_boarded"][0]()
    else:
        scene, on = on_a_sheet(today, what)()
    return signs.Sign(scene, across(), SPRAYED[what][0], today, which, pair, out, samples, on, what == "wall").small


def wall(out, samples):
    """The bricks, which have no ground and nothing to take away."""
    made = Picture(Renders(kit.bricks(), across(), 0, 0, (4 * BAY, 3 * 64), out), samples)
    save(smaller(made.fine), out / "bricks.png")


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder the parts go to")
    parser.add_argument("--fine", type=Path, help="a folder for the same eight times finer")
    parser.add_argument("--only", nargs="*", help="these parts alone")
    parser.add_argument("--samples", type=int, default=24, help="rays of light to a fine pixel")
    parser.add_argument("--today", type=Path, help="the game's drawings, four points to a pixel, for posters and signs")
    parser.add_argument("--card", action="store_true", help="render on the graphics card, through CUDA")
    options = parser.parse_args(argv)
    kit.Rendered.CARD = options.card
    if options.today:
        PARTS.update(posters(options.today))
    unknown = set(options.only or ()) - {"bricks", *PARTS, *SIGNS}
    if unknown:
        parser.error(f"no such part: {', '.join(sorted(unknown))}")
    options.out.mkdir(parents=True, exist_ok=True)
    if options.fine:
        options.fine.mkdir(parents=True, exist_ok=True)
    if not options.only or "bricks" in options.only:
        wall(options.out, options.samples)
        print("made bricks", flush=True)
    for name, (build, west, foot, size) in PARTS.items():
        if options.only is not None and name not in options.only:
            continue
        part = kit.Part(build(), west, foot, size, options.out, options.samples)
        save(part.small, options.out / f"{name}.png")
        if options.fine:
            save(part.whole, options.fine / f"{name}.png")
        print("made", name, flush=True)
    for name in SIGNS if options.today else ():
        if options.only is None or name in options.only:
            save(sprayed(name, options.today, options.out, options.samples), options.out / f"{name}.png")
            print("made", name, flush=True)
    table = {}
    for name, (_build, west, foot, size) in PARTS.items():
        line = next((rows for part, rows in OVER.items() if name.startswith(part)), 0)
        table[name] = {"foot": [-west, size[1] + foot - line], "over": line}
    table |= {name: {"foot": list(graffiti.place(which)[1]), "over": 0} for name, (_w, which, _p) in SIGNS.items()}
    # The cooling machine's first model, whose render is kept and which nothing here makes.
    table["window_dark_cooler_first"] = table["window_dark_cooler"]
    # Nor that machine's bars with no bar at the seam between the box and the flat grille.
    table["window_dark_cooler_bars_loose"] = table["window_dark_cooler_bars"]
    # Nor the first fire escape, whose balconies hung at the floors.
    table |= {f"escape_{name}_low": {"foot": [-8, 28], "over": 128} for name in "ab"}
    table["escape_landing_a_low"] = {"foot": [-8, 96], "over": 128}
    (options.out / "parts.json").write_text(json.dumps(table, indent=1) + "\n")


if __name__ == "__main__":
    main()
