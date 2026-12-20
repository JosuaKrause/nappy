"""Puts the pictures together from the pieces in `renders/`.

    uv run python sheets.py --today DIR [--renders DIR] [--out DIR] [--only NAME ...]

Run from the repository root. `--today` holds the game's drawings of today as `tools/svg-preview.sh --scale 1` writes
them (the README has the command). The ground is laid by `lay.py`, and `town.py` stands four blocks of the city on it.
"""

import argparse
import sys
from pathlib import Path

from PIL import Image

sys.dont_write_bytecode = True
FOLDER = Path(__file__).resolve().parent
sys.path.insert(0, str(FOLDER))

import lay  # noqa: E402
import town  # noqa: E402
from town import BROWN, GREEN, GREY, TILE, Town, View, first, kit  # noqa: E402

SCREEN = (640, 360)  # what the camera shows of the city, on a screen of 1280 by 720
AHEAD = 46  # `Stroller.CAMERA_LOOK_AHEAD`: the camera is so far ahead of her, the way she goes
HER_AT = 246, 37  # where she walks on the pages that show the crossing
LETHAL = "#8f2f38"  # `Palette.MARK_LETHAL`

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


# ----------------------------------------------------------------------- the crossing of two streets ---


def old_crossing(options, main=False, route=(), day=None):
    """A crossing as the game has it today: its ground, streets, houses and cars."""
    ground = lay.Today(main=(0,) if main else (), route=route, day=day)
    view = View(ground, (96 - 320, -150), SCREEN)
    foot = east = 6 * TILE
    view.shade((-256, -256, 0, 0), (east, -256, east + 256, 0), (-256, foot, 0, foot + 256), (east, foot, 448, foot + 256))
    shops = ((0, "storefront_c_awning"), (2, "storefront_d"), (4, "storefront_a_awning"), (6, "storefront_b"))
    for x, floors, color, seed in ((-256, 3, "shops", 4), (east, 4, "hers", 9)):
        view.old_house(options.today, (x, -256), floors, color, seed, shops)
    for x, color in ((-256, "far west"), (east, "far")):
        view.old_house(options.today, (x, foot), 1, color, 1)
    view.her(-92, 40).walks(-12, 26, "west", 5)
    view.walks(96, 40, "east", 1, town.COAT).walks(230, 164, "west", 3, town.COAT)
    for x, y, way, paint in ((-100, 112, "east", BROWN), (325, 80, "west", GREEN), (112, 250, "north", GREY)):
        view.vehicle(town.OLD_CAR, (x, y), way, paint)
    return view


def crossings(parts, options):
    """One whole screen at a crossing, beside today's."""
    for name, main in (("crossing", False), ("crossing-main-road", True)):
        new = Town(parts, options.renders, main=main).view((144 - 320, -152), SCREEN).her(*HER_AT)
        first.page(
            [
                [(new.drawn(), "New, one whole screen")],
                [(old_crossing(options, main).drawn(), "Today in the game: its ground, streets, houses and cars")],
            ],
            options.out / f"{name}.png",
        )


def blocks(parts, options):
    """Four blocks round a crossing, as large as on the screen."""
    view = Town(parts, options.renders).view((-456, -432), (1200, 1104))
    view.her(364, 44)
    keep(view.drawn(), options.out / "four-blocks.webp")


def screens(parts, options):
    """What the screen shows while she walks along a street running across: on its lower sidewalk, and on its upper one."""
    for name, y in (("lower", 204), ("upper", 36)):
        x = -250
        view = Town(parts, options.renders).view((x + AHEAD - 320, y - 180), SCREEN)
        view.her(x, y)
        kit.keep(view.drawn().convert("RGB"), options.out / f"screen-{name}.png")


def keep(picture, path):
    """A large picture, every pixel as it is, in a format that takes less room than a PNG."""
    picture.convert("RGB").save(path, lossless=True, quality=100, method=6)
    if path.stat().st_size > 1_000_000:
        raise SystemExit(f"{path.name} is too large")
    print(f"{path.name}: {picture.width}x{picture.height}, {path.stat().st_size / 1024:.0f} KB")


# ------------------------------------------------------------------------------ close to the ground ---


def cut(ground, x, y, wide, high, times):
    return first.larger(ground.laid((x, y, x + wide, y + high)), times)


def sidewalks(_parts, options):
    """The four curbs, a corner, the main road's corner and the route's curbs, close, each beside today's."""
    new, old = lay.Ground(options.renders, sparse=False), lay.Today()
    red, old_red = lay.Ground(options.renders, main=(0,), sparse=False), lay.Today(main=(0,))
    dyed = {("across", 0, 0), ("across", -1, 0), ("up", 0, 0), ("up", 0, -1)}
    new_route, old_route = lay.Ground(options.renders, route=dyed, sparse=False), lay.Today(route=dyed)
    here, there = (-64, -24, 176, 130), (-80, -32, 160, 122)
    first.page(
        [
            [(close(new, here), "New: a corner with lowered curbs"), (close(old, there), "Today")],
            [(close(red, here), "New: a corner of the main road"), (close(old_red, there), "Today")],
            [(close(new, (-240, 0, 0, 80)), "A street running across, its north side"), (close(old, (-240, 0, 0, 80)), "Today")],
            [(close(new, (-240, 160, 0, 240)), "Its south side"), (close(old, (-240, 112, 0, 192)), "Today")],
            [(close(new_route, (0, 240, 240, 330)), "The curbs her route has"), (close(old_route, (0, 192, 240, 282)), "Today")],
        ],
        options.out / "sidewalks.png",
    )


def close(ground, box, times=3):
    return cut(ground, box[0], box[1], box[2] - box[0], box[3] - box[1], times)


def roads(_parts, options):
    """The roads of both widths with their lines, crossings and places to wait."""
    new, old = lay.Ground(options.renders, main=(1,)), lay.Today(main=(1,))
    up, old_up = new.UP.period, old.UP.period
    first.page(
        [
            [
                (cut(new, 0, -130, 288, 270, 2), "New: a street running up"),
                (cut(new, up, -130, 288, 270, 2), "New: the main road"),
            ],
            [(cut(old, 0, -112, 192, 240, 2), "Today"), (cut(old, old_up, -112, 192, 240, 2), "Today")],
            [
                (cut(new, 250, 0, 288, 240, 2), "New: a street running across"),
                (cut(old, 160, 0, 192, 192, 2), "Today"),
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
            [(Town(parts, options.renders, day=1.0).view((144 - 320, -152), SCREEN).her(*HER_AT).drawn(), "New, on the last day")],
            [(old_crossing(options, day=1.0).drawn(), "Today, on the last day")],
        ],
        options.out / "last-days.png",
    )
    alley, old_alley = {(0, 0): [("alley", 4, 0, 2, 10)]}, {(0, 0): [("alley", 6, 0, 2, 8)]}
    rows = []
    for day, share in DAYS:
        new, old = lay.Ground(options.renders, lots=alley, day=share), lay.Today(lots=old_alley, day=share)
        rows.append(
            [
                (cut(new, 112, 72, 400, 250, 2), f"Day {day}, new: road, sidewalk and an alley"),
                (cut(old, 64, 64, 400, 250, 2), f"Day {day}, today"),
            ]
        )
    first.page(rows, options.out / "days.png")


def floors(_parts, options):
    """Alleys, squares and the other paved places."""
    rows = []
    names = {
        "alley": "An alley",
        "square": "A square",
        "quiet_square": "A quiet square",
        "courtyard": "A courtyard",
        "precinct": "The precinct",
    }
    old = {"alley": "layers/alley_base", "square": "plaza"}
    for name, words in names.items():
        pair = []
        for path in (options.renders / f"{name}.png", lay.ART / f"{old.get(name, name)}.png"):
            whole, made = Image.open(path).convert("RGBA"), Image.new("RGBA", (6 * TILE, 4 * TILE))
            for x in range(0, made.width, whole.width):
                for y in range(0, made.height, whole.height):
                    made.paste(whole, (x, y))
            pair.append(first.larger(made, 2))
        rows += [(pair[0], f"{words}, new"), (pair[1], "Today")]
    first.page([rows[k : k + 4] for k in range(0, len(rows), 4)], options.out / "floors.png")


def home(parts, options):
    """Her door with her steps and gardens, the same place before they were one model, and in the game of today."""
    view = Town(parts, options.renders).view((448 - 325, -180), (650, 230))
    view.her(400, 40)
    before, today = (Image.open(FOLDER / f"home-{name}.png").convert("RGBA") for name in ("before", "today"))
    first.page(
        [
            [(view.drawn(), "New, at her door: one model")],
            [(before, "Before: the steps and the two yards made apart")],
            [(today, "Today, in the game")],
        ],
        options.out / "home.png",
    )


def her_front(_parts, options):
    """The one render, finer than the game, and the pieces that are cut out of it."""
    fine = Image.open(options.renders / "her_front_fine.png").convert("RGBA")
    row = []
    for name, words in (
        ("her_garden_west", "West garden"),
        ("her_steps", "Steps"),
        ("her_garden_east", "East garden"),
        ("her_door_shut", "Door"),
    ):
        piece = Image.open(options.renders / f"{name}.png").convert("RGBA")
        made = Image.new("RGBA", (piece.width + 8, 128), "#b9b4aa")
        made.alpha_composite(piece, (4, 128 - 4 - piece.height))
        row.append((first.larger(made, 3), words))
    first.page(
        [[(fine, "The one render, four times finer than the game")], row], options.out / "her-front.png"
    )


def front_tries(parts, options):
    """The two ways of the steps and the two of the garden, each in its place and as large as on the screen."""
    made = {}
    for end in ("", "_iron_fence", "_stone_open"):
        others = town.Parts(options.today, options.renders, end)
        ground = Town(others, options.renders)
        ground.ground.her_steps = f"her_steps{end}"
        view = ground.view((448 - 170, -112), (340, 172))
        view.her(425, -14).her(340, 42)
        made[end] = view.drawn()
    first.page(
        [
            [(made[""], "Steps A: stone sides with posts (taken)"), (made["_iron_fence"], "Steps B: low sides, an iron rail")],
            [(made[""], "Garden A: an iron fence (taken)"), (made["_stone_open"], "Garden B: a stone edge, clipped box")],
        ],
        options.out / "her-front-tries.png",
    )


PAVINGS = (
    ("alley", "A: uneven flat stones (taken)"),
    ("alley_arcs", "B: small stones in arcs"),
    ("alley_aslant", "C: squares laid aslant"),
)
LITTER = lay.ART.parent / "props"


def alleys(parts, options):
    """The alley's mouth with the road before it, as it was and in three pavings: at noon, and at dusk in the last act. On it are
    a chalk mark at half its strength, which an untouched one falls to and rises from, one at full strength over it, and litter."""
    noon, evening = [], []
    chalk = Image.open(options.today / "chalk_mark@1x.png").convert("RGBA")
    faint = chalk.copy()
    faint.putalpha(chalk.getchannel("A").point([v // 2 for v in range(256)]))
    for name, words in (("alley_before", "Before: dark setts"), *PAVINGS):
        view = Town(parts, options.renders, day=0.1, alley=name).view((-330, -160), (190, 260))
        for mark, x, y in ((chalk, -240, -120), (faint, -240, -44), (faint, -208, -120)):
            kit.stand(view.scene, mark, view.at(x, y), (16, 16))
        for what, x, y in (("newspaper", -212, -46), ("can", -232, -82), ("cup", -206, -22)):
            litter = Image.open(LITTER / f"litter_{what}.png").convert("RGBA")
            kit.stand(view.scene, litter, view.at(x, y), (litter.width / 2, litter.height / 2))
        drawn = view.drawn()
        noon.append((drawn, words))
        evening.append((lit(drawn, dusk(ACTS[-1][1])), "At dusk, last act"))
    first.page([noon, evening], options.out / "alley-tries.png")


def way_round(parts, options):
    """The three pavings where the alley is her way round the van, on the upper sidewalk, with nobody in it."""
    row = []
    for name, words in (("alley_before", "Before: dark setts"), *PAVINGS):
        view = Town(parts, options.renders, alley=name).view((-316, -140), (190, 220))
        view.her(-250, 36)
        row.append((view.drawn(), words))
    first.page([row], options.out / "alley-tries-upper.png")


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
        made.append((cut(ground, 0, 0, ground.UP.across, ground.ACROSS.across, 2), text))
    first.page([made[:2], made[2:]], options.out / "street-ends.png")


def park(_parts, options):
    """A park's block with its paths, whole, and the lawn of today."""
    new = View(
        lay.Ground(options.renders, lots={(0, 0): [("grass", 0, 0, 10, 10)]}, parks=[(0, 0)]), (224, 176), (448, 440)
    )
    new.her(450, 412).walks(462, 520, "north", 2)
    old = View(lay.Today(lots={(0, 0): [("grass", 0, 0, 8, 8)]}), (128, 128), (384, 384))
    old.her(300, 330).walks(350, 400, "north", 2)
    drawn = new.drawn()
    first.page(
        [
            [(drawn, "New: a park's paths, with nothing on them yet"), (old.drawn(), "Today: grass alone")],
            [(lit(drawn.crop((0, 300, 896, 680)), dusk(ACTS[-1][1])), "New, at dusk in the last act")],
        ],
        options.out / "park.png",
    )


def wide(_parts, options):
    """A piece of the bare city, so wide that a pattern would show, at half the size it has on screen."""
    lots = {(0, 0): [("alley", 4, 0, 2, 10)], (1, 1): [("square", 0, 0, 4, 4)], (1, 0): [("grass", 0, 0, 10, 10)]}
    old = {k: [(f, c, r, min(w, 8), min(h, 8)) for f, c, r, w, h in v] for k, v in lots.items()}  # today's blocks
    new = lay.Ground(options.renders, main=(1,), lots=lots, parks=[(1, 0)]).laid((-320, -300, 960, 760))
    today = lay.Today(main=(1,), lots=old).laid((-320, -300, 960, 760))
    first.page(
        [[(new, "New: two screens wide and three high, at half its size, the houses left out")], [(today, "Today")]],
        options.out / "wide.png",
    )


def calm(parts, options):
    """Her route and the marks over what is dangerous, on both grounds."""
    route = {("across", -1, 0), ("across", 0, 0)}
    new = Town(parts, options.renders, route=route).view((144 - 320, -152), SCREEN)
    new.her(*HER_AT)
    old = old_crossing(options, route={("across", -1, 0), ("up", 0, 0)})
    for view, mild, deadly in ((new, ((150, -22), (-36, 154)), (420, 50)), (old, ((-12, -30), (230, 108)), (325, 40))):
        for spot in mild:
            view.caret(*spot)
        view.caret(*deadly, 11.0, LETHAL)
    first.page(
        [
            [(new.drawn(), "New: her route's yellow curbs, and the marks over danger")],
            [(old.drawn(), "Today in the game")],
        ],
        options.out / "what-is-read.png",
    )


def acts(parts, options):
    """The middle of a crossing of the main road, with its red curbs and her route's yellow ones on the street over it,
    in the light of each act, at noon and at dusk."""
    route = {("across", -1, 0), ("across", 0, 0)}
    new = Town(parts, options.renders, main=True, route=route).view((-20, -80), (360, 220)).her(*HER_AT).drawn()
    old = old_crossing(options, True, route).drawn().crop((88, 90, 808, 530))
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
    "blocks": blocks,
    "screens": screens,
    "crossings": crossings,
    "sidewalks": sidewalks,
    "roads": roads,
    "ends": street_ends,
    "marks": marks,
    "days": days,
    "floors": floors,
    "home": home,
    "front": her_front,
    "tries": front_tries,
    "alleys": alleys,
    "way_round": way_round,
    "park": park,
    "calm": calm,
    "acts": acts,
    "wide": wide,
}


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--today", type=Path, required=True, help="the game's drawings as svg-preview.sh writes them")
    parser.add_argument("--renders", type=Path, default=FOLDER / "renders", help="what make.py made")
    parser.add_argument("--out", type=Path, default=FOLDER, help="the folder the pictures go to")
    parser.add_argument("--only", nargs="*", choices=PAGES, help="these pages alone")
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    parts = town.Parts(options.today, options.renders)
    for name, build in PAGES.items():
        if options.only is None or name in options.only:
            build(parts, options)


if __name__ == "__main__":
    main()
