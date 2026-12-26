"""Puts the pictures together from the bins in `renders/`, and prints how far the trash on the ground reaches.

    uv run python sheets.py --today DIR [--renders DIR] [--out DIR] [--only NAME ...]

Run from the repository root. `--today` holds the game's drawings of today as `tools/svg-preview.sh` writes them (the
README has the command). The streets, the houses, the van, the people and the park are those of `town.py` in
`sandy-penguin-the-ground-2026-12-19`, the bin of today and the other things those of
`sandy-penguin-the-streets-furniture-2026-12-19`, run and read from there. A picture has two pixels for each pixel of
the game, the size on screen, but where a line under it says otherwise.
"""

import argparse
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw

sys.dont_write_bytecode = True
FOLDER = Path(__file__).resolve().parent
GROUND = FOLDER.parent / "sandy-penguin-the-ground-2026-12-19"
sys.path.insert(0, str(GROUND))

import town  # noqa: E402
from town import ZOOM, Town, first, furniture, kit  # noqa: E402

STATES = (("bin_empty", "Nearly empty"), ("bin_half", "Half full"), ("bin_full", "Full"), ("bin_over_a", "Overflowing"))
LOWER = (-400, 168, 80, 240)  # the lower sidewalk of the street running across, west of the crossing
CURB = 14  # how far from the edge of the road a bin's foot is, as in the ground's pictures


def trash_of(name):
    """The trash that lies round a bin, for one that overflows."""
    return name.replace("over", "trash") if "over" in name else None


def lay_trash(view, name, x, y):
    """Lays the trash on the ground. Its shadow is gathered with the others, but for where the trash itself lies."""
    made, one = view.things.picture(name), view.things.table[name]
    (a, b), foot = view.at(x, y), one["foot"]
    cast, over = Image.new("L", view.mask.size), Image.new("RGBA", view.scene.size)
    pen = ImageDraw.Draw(cast)
    for loop in one["shadow"]["outlines"]:
        pen.polygon([((a + dx) * ZOOM, (b + dy) * ZOOM) for dx, dy in loop], 255)
    kit.stand(over, made, (a, b), tuple(foot))
    view.darken(ImageChops.subtract(cast, over.getchannel("A")))
    view.flat(name, x, y)


def put_bin(view, name, x, y):
    if trash_of(name):
        lay_trash(view, trash_of(name), x, y)
    view.put(name, x, y)


class Flat:
    """A piece of sidewalk and nothing else, in the place of the city's ground."""

    def laid(self, box):
        return furniture.floor("sidewalk", (box[2] - box[0], box[3] - box[1]))


def row(parts, names, size, step, y):
    """Bins side by side, named, each `step` from the next, and somebody who walks at the end of the row."""
    view = town.View(Flat(), (0, 0), size, parts.things)
    for k, (name, _words) in enumerate(names):
        if "trash" in name:
            lay_trash(view, name, step * k + step // 2, y)
        else:
            put_bin(view, name, step * k + step // 2, y)
    view.walks(step * len(names) + 18, y + 2, "west", 5, town.COATS[0])
    return furniture.named(
        view.drawn().convert("RGB"), [(step * k + step // 2, words) for k, (_n, words) in enumerate(names)]
    )


def states(parts, options):
    names = [("bin", "Before"), *STATES]
    small = row(parts, names, (352, 64), 62, 44)
    first.page(
        [
            [(small, "As large as on the screen")],
            [(furniture.three(small.crop((0, 0, small.width, 64 * ZOOM))), "The same, three times as large")],
        ],
        options.out / "bin-states.png",
    )


def lay_outs(parts, options):
    whole = [(f"bin_over_{k}", k.upper()) for k in "abc"]
    alone = [(f"bin_trash_{k}", f"{k.upper()}, alone") for k in "abc"]
    made = row(parts, [*whole, *alone], (452, 64), 70, 42)
    over = town.View(Flat(), (0, 0), (452, 64), parts.things)
    for x, name, her in ((70, "a", 8), (220, "b", 4), (370, "c", 10)):
        put_bin(over, f"bin_over_{name}", x, 42)
        over.her(x - 14 if her != 4 else x + 22, 42 + her)
    first.page(
        [
            [(over.drawn(), "She walks over what lies there")],
            [(made, "Three lay-outs of the one that overflows, as large as on the screen")],
            [(furniture.three(made.crop((0, 0, 210 * ZOOM, 64 * ZOOM))), "Three times as large")],
            [
                (
                    furniture.three(made.crop((210 * ZOOM, 0, 420 * ZOOM, 64 * ZOOM))),
                    "The picture that lies on the ground, alone",
                )
            ],
        ],
        options.out / "overflowing.png",
    )


IN_THE_WAY = [
    (name, town.EAST + x, town.SOUTH + y) for name, x, y in (("park_birch", 262, 112), ("park_lamp", 268, 132))
]


class Littered(Town):
    """The four blocks, the lower sidewalk cleared for the four bins, and one state for the bin in the park, where the
    birch and the lamp that stand round that bin are left out."""

    park, lamps, states = "bin_half", "", ()

    def furnish(self, view):
        tree, put = view.tree, view.put

        def free(x, y):
            return not (LOWER[0] < x < LOWER[2] and LOWER[1] < y < LOWER[3])

        def chosen(name, x, y, before=0.0):
            if not free(x, y) or (name, x, y) in IN_THE_WAY:
                return view
            if name == "bin":
                put_bin_as(self.park if x > town.EAST else "bin_half", x, y)
                return view
            return put(f"{name}{self.lamps}" if "lamp" in name else name, x, y, before)

        def put_bin_as(name, x, y):
            view.put = put
            put_bin(view, name, x, y)
            view.put = chosen

        view.tree = lambda name, x, y: tree(name, x, 548 if (x, y) == (672, 518) else y) if free(x, y) else view
        view.put = chosen
        super().furnish(view)
        self.plant_with(view)
        view.put = put
        for name, x in self.states:
            put_bin(view, name, x, LOWER[1] + CURB)

    def plant_with(self, view):
        super().plant(view)

    def plant(self, view):
        """The park is planted with the streets, so that its bin is chosen with theirs."""

    def fill(self, view):
        parks, walks = view.parks, view.walks
        view.parks = lambda name, way, across, along: (
            parks(name, "east", across, -22) if (name, way) == ("van", "west") else parks(name, way, across, along)
        )
        view.walks = lambda x, y, *how: (
            view if LOWER[0] < x < LOWER[2] and LOWER[1] < y < LOWER[3] else walks(x, y, *how)
        )
        super().fill(view)
        view.parks, view.walks = parks, walks


def sidewalk(parts, options):
    """The four along one sidewalk of a street running across, one whole screen, by day and at dusk."""
    made = {}
    for lamps in ("", "_lit"):
        place = Littered(parts, GROUND / "renders")
        place.lamps, place.states = (
            lamps,
            [(name, x) for (name, _w), x in zip(STATES, (-318, -258, -198, -134), strict=True)],
        )
        view = place.view((-464, 24), (640, 360))
        view.her(-304, 220).walks(-222, 206, "west", 5, town.COATS[0]).walks(-150, 222, "east", 1, town.COATS[3])
        made[lamps] = view.drawn().convert("RGB")
    kit.keep(made[""], options.out / "bins-on-a-sidewalk.png")
    kit.keep(furniture.at_dusk(made[""], made["_lit"]), options.out / "bins-on-a-sidewalk-dusk.png")


def park(parts, options):
    """The bin beside a bench in the park, in the first days and in the last ones."""
    pair = []
    for name, words in (("bin_empty", "In a park, nearly empty"), ("bin_over_b", "Overflowing")):
        place = Littered(parts, GROUND / "renders")
        place.park = name
        view = place.view((400, 270), (230, 140)).her(466, 364)
        pair.append((view.drawn().convert("RGB"), words))
    first.page([pair], options.out / "bin-in-a-park.png")


def reach(parts):
    for k in "abc":
        name = f"bin_trash_{k}"
        (x, y), box = parts.things.table[name]["foot"], parts.things.picture(name).getbbox()
        print(
            f"{name}: {x - box[0]} west, {box[2] - x} east, {y - box[1]} north, {box[3] - y} south of the foot's middle"
        )


PAGES = {"states": states, "lay-outs": lay_outs, "sidewalk": sidewalk, "park": park}


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--today", type=Path, required=True, help="the game's drawings as svg-preview.sh writes them")
    parser.add_argument("--renders", type=Path, default=FOLDER / "renders", help="what bins.py made")
    parser.add_argument("--out", type=Path, default=FOLDER, help="the folder the pictures go to")
    parser.add_argument("--only", nargs="*", choices=PAGES, help="these pages alone")
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    parts = town.Parts(options.today, GROUND / "renders")
    parts.things = furniture.Kit(options.renders, options.today, parts.things)
    reach(parts)
    for name, make in PAGES.items():
        if not options.only or name in options.only:
            make(parts, options)


if __name__ == "__main__":
    main()
