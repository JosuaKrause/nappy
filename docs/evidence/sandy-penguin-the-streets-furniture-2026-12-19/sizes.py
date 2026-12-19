"""Shows the two sizes of the street trees on a whole game screen, and measures what each hides.

    uv run --with numpy python sizes.py --today DIR [--renders DIR] [--out DIR] [--only PAGE ...]

Run from the repository root. It stands the trees in the four blocks that `town.py` of `sandy-penguin-the-ground-2026-12-19`
builds, with the streets as the player chose them, in the places of that script and a few more. `--today` is the folder that
script asks for (its README has the command). The measures are printed.
"""

import argparse
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.dont_write_bytecode = True
FOLDER = Path(__file__).resolve().parent
sys.path.insert(0, str(FOLDER.parent / "sandy-penguin-the-ground-2026-12-19"))

import town  # noqa: E402
from town import Town, first, kit  # noqa: E402

SCREEN, AHEAD, HERS = (640, 360), 46, -250  # as `screens()` of the ground's folder has them
KINDS = ("linden", "acacia", "birch")
WALK, TREE, ROAD = 72, 57, 96  # how deep a sidewalk and the road across are, and how far from the wall a tree's foot is
UP, CURB = 80, 16  # how wide a sidewalk up is, and how far from its curb a tree's foot is
STEP = 27.0  # half of `WalkerFigure.CYCLE`, the ground two steps of somebody in the crowd cover
WHOLE = 0.9  # so much of somebody behind leaves counts as hidden


class Sized:
    """The things, with the street trees of one size under the names the streets know: `street` is the larger, `less` the
    smaller."""

    def __init__(self, parts, size):
        self.parts, self.size = parts, size
        self.table = parts.table | {f"street_{kind}": parts.table[f"{size}_{kind}"] for kind in KINDS}

    def picture(self, name):
        kind = name.removeprefix("street_")
        return self.parts.picture(f"{self.size}_{kind}" if kind in KINDS else name)


class Planted(Town):
    """The four blocks with more street trees, so that each kind stands on one screen, and one before a wall."""

    def furnish(self, view):
        """One birch of `town.py` is moved down its street, since a crown of either size there covers an alley's mouth."""
        plain = view.tree
        view.tree = lambda name, x, y: plain(name, x, 548 if (x, y) == (672, 518) else y)
        super().furnish(view)
        view.tree("street_linden", -100, TREE)

    def fill(self, view):
        """Without the van that stands where the tree before the wall is."""
        parks = view.parks
        view.parks = lambda name, way, across, along: (
            None if (name, way) == ("van", "west") else parks(name, way, across, along)
        )
        super().fill(view)
        view.tree("street_linden", -222, 184).tree("street_acacia", 6, 184)
        view.walks(-68, 12, "west", 2, town.COATS[3])


def screens(parts, options):
    """A whole screen with each size, her on the upper sidewalk and on the lower one."""
    things = parts.things
    for name, y in (("upper", 36), ("lower", 204)):
        rows = []
        for size, words in (("street", "The larger, 5 meters high"), ("less", "The smaller, 4.2 meters high")):
            parts.things = Sized(things, size)
            view = Planted(parts, options.ground).view((HERS + AHEAD - 320, y - 180), SCREEN)
            rows.append([(view.her(HERS, y).drawn(), words)])
        first.page(rows, options.out / f"tree-sizes-{name}.png")
    parts.things = things


# ---------------------------------------------------------------------------------- what they hide ---


def solid(picture):
    return np.asarray(picture.getchannel("A")) > 127


def figure(draw):
    """What somebody covers without their shadow, the middle of their feet at (60, 80), in pixels of the game."""
    scene = Image.new("RGBA", (120 * town.ZOOM, 100 * town.ZOOM))
    with town.Shadows():
        draw(scene)
    return solid(scene)[:: town.ZOOM, :: town.ZOOM]


def somebody(way, frame):
    def draw(scene):
        street = town.base.Street(scene, None)
        street.walks((60, 80), way, frame, town.COAT)
        street.drawn()

    return figure(draw)


def mother():
    art = town.sheet.ART

    def draw(scene):
        her = Image.open(art / "mother/walk_east_2.png").convert("RGBA")
        pram = Image.open(art / "stroller/east.png").convert("RGBA")
        kit.stand(scene, her, (60, 86), (her.width / 2, her.height))
        kit.stand(scene, pram, (87, 85), (pram.width / 2, pram.height))

    return figure(draw)


def share(tree, foot, who, dx, dy):
    """How much of somebody is behind a tree whose foot is `dx` west and `dy` south of their feet's middle."""
    rows, columns = np.nonzero(who)
    a, b = columns - 60 - dx + foot[0], rows - 80 - dy + foot[1]
    inside = (a >= 0) & (b >= 0) & (a < tree.shape[1]) & (b < tree.shape[0])
    return tree[b[inside], a[inside]].sum() / len(rows)


def longest(shares, least=WHOLE):
    """The longest way without a break on which so much is hidden."""
    best = run = 0
    for one in shares:
        run = run + 1 if one >= least else 0
        best = max(best, run)
    return best


def ground(lines, norths):
    """The ground on which somebody who stands still is hidden whole: how many pixels of it, and from how far to how far
    north of the tree's foot. Each line runs along the sidewalk or up it, `norths` names the distance of each place."""
    places = [
        north
        for line, way in zip(lines, norths, strict=True)
        for one, north in zip(line, way, strict=True)
        if one >= WHOLE
    ]
    return (
        f"{len(places)} pixels of ground, {min(places)} to {max(places)} north of the foot" if places else "no ground"
    )


def car(tree, foot):
    """The most of a car on a street across that a tree at the road's south curb hides, on either half of the road."""
    most = 0.0
    for way, middle in (("west", WALK + ROAD / 4), ("east", WALK + ROAD * 3 / 4)):
        one = town.VEHICLES["car"]
        made = one.picture(way, town.GREY)
        box = made.getbbox()
        who = np.zeros((100, 120), bool)
        body = solid(made.crop(box))
        who[80 - body.shape[0] : 80, 60 - body.shape[1] // 2 : 60 - body.shape[1] // 2 + body.shape[1]] = body
        down = round(WALK + ROAD + WALK - TREE - middle - one.near(way))
        most = max(most, *(share(tree, foot, who, -x, down) for x in range(-90, 91)))
    return most


def worst(lines):
    """Over all lines one can walk: the most that is hidden, and the longest way hidden whole and by half."""
    return (max(max(one) for one in lines), max(longest(one) for one in lines), max(longest(one, 0.5) for one in lines))


def measure(parts):
    walker, up, her = somebody("east", 2), somebody("north", 2), mother()
    print(
        f"somebody is {np.ptp(np.nonzero(walker)[0]) + 1} high; her and the pram {np.ptp(np.nonzero(her)[1]) + 1} wide"
    )
    print(
        "tree: size, crown's rows over the foot; across: most hidden of somebody, way hidden whole; up: the same; her"
    )
    for size in ("before", "less", "street"):
        for kind in KINDS:
            if size == "before":
                kept = town.furniture.Kit(FOLDER / "before", None)
                made, foot = kept.picture(f"street_{kind}"), kept.table[f"street_{kind}"]["foot"]
            else:
                made, foot = parts.things.picture(f"{size}_{kind}"), parts.things.table[f"{size}_{kind}"]["foot"]
            tree = solid(made)
            wide = tree.sum(axis=1)
            crown = np.nonzero(wide >= 18)[0]  # the trunk, its guard and its stakes are narrower
            crown = crown[crown < foot[1] - 40]
            over = foot[1] - crown[-1] - 1, foot[1] - crown[0]
            found, stands = [], []
            for who in (walker, her):
                # along the sidewalk, on every line from the wall to the tree
                lines = [[share(tree, foot, who, -x, TREE - y) for x in range(-90, 91)] for y in range(5, TREE)]
                found.append(worst(lines))
                if who is walker:  # up it, on every line from its curb to its wall
                    stands.append(ground(lines, [[TREE - y] * 181 for y in range(5, TREE)]))
                    lines = [
                        [share(tree, foot, up, -x, y) for y in range(1, 130)] for x in range(6 - CURB, UP - CURB - 6)
                    ]
                    found.append(worst(lines))
                    stands.append(ground(lines, [range(1, 130)] * len(lines)))
            wall = tree[: max(0, foot[1] - TREE)]  # what is over the foot of the wall
            print(
                f"{size} {kind}: {made.width}x{made.height}, crown {wide[crown].max()} wide, from {over[0]} to {over[1]}, "
                f"{tree[crown[0] : crown[-1] + 1].sum()} pixels; "
                + "; ".join(f"{most:.0%}, {way} px or {way / STEP:.1f} steps, half {half}" for most, way, half in found)
                + f"; of the wall {wall.sum()} pixels, up to {wall.shape[0]} high; of a car {car(tree, foot):.0%}"
            )
            rows, columns = np.nonzero(tree)
            print(
                f"    somebody who stands still is hidden whole: across on {stands[0]}; up on {stands[1]}. The tree reaches "
                f"{foot[0] - columns.min()} west, {columns.max() + 1 - foot[0]} east, {foot[1] - rows.min()} north of its foot"
            )


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--today", type=Path, required=True, help="the game's drawings as svg-preview.sh writes them")
    parser.add_argument("--renders", type=Path, default=FOLDER / "renders", help="what make.py made")
    parser.add_argument(
        "--ground",
        type=Path,
        default=town.EVIDENCE / "sandy-penguin-the-ground-2026-12-19/renders",
        help="the ground's pieces",
    )
    parser.add_argument("--out", type=Path, default=FOLDER, help="the folder the pictures go to")
    parser.add_argument("--only", nargs="*", choices=("screens", "measure"), default=("screens", "measure"))
    options = parser.parse_args()
    town.furniture.FOLDER = options.renders.parent
    parts = town.Parts(options.today)
    if "measure" in options.only:
        measure(parts)
    if "screens" in options.only:
        screens(parts, options)


if __name__ == "__main__":
    main()
