"""Renders the windows of the fronts that have a cooling machine in them: bare, as on an upper floor, and in each kind of
cage a ground floor has round one; and the machine that goes through the wall.

Run by Blender, with no window and nothing installed beside it, from the root of the repository:

    blender --background --factory-startup --threads 8 --python-exit-code 1 \
        --python cages.py -- --out DIR [--only NAME ...] [--samples N] [--card]
        [--gray-wire] [--turned]

The wall, the stone, the camera and the light are those of `azure-lynx-all-the-fronts-2026-12-19`, run from there and
changed in nothing. DIR gets NAME.png at the game's size, on the canvas every window has. The cages are modelled after the
photographs `docs/reference/ac-cage-*`; `README.md` says which is after which.
"""

import argparse
import itertools
import math
import sys
from pathlib import Path

sys.dont_write_bytecode = True
RECORDS = Path(__file__).resolve().parent.parent
sys.path[:0] = [
    str(RECORDS / f"azure-lynx-{which}") for which in ("all-the-fronts-2026-12-19", "one-shop-one-door-2026-12-15")
]

import houses  # noqa: E402
import kit  # noqa: E402
import make  # noqa: E402
from drawing import C, S, blend, save  # noqa: E402
from fronts import SASH  # noqa: E402

BLACK = "302e35"  # the wire of a mesh, and the iron before a machine that goes through the wall
CASE, TOP, GRILLE, GAP, PANEL = "f2efe6", "979489", "9b9d9b", "5d5f60", "b7af9a"
BRIGHT = ("ffffff", "b9bbb7")  # the case and the grille behind bars, whose shade takes some of it away again
BLIND, BLIND_LIT = "dcdbd2", "ecd3a2"  # the slats of the blind, by day and with a lamp behind them
FLAT = 1.9  # how far out of the wall the flat bars stand
DEEP = 9.5  # how far out of the wall a caged machine stands
OUT = DEEP + 2.0  # and the cage round it, whose bars are 1 thick to each side: a few centimeters off the machine


class CooledWindow(houses.Window):
    """A window with a machine in it. `cage` is None or the name of a method that sets one round it: with it goes where
    in the window the machine stands."""

    WIRE = BLACK  # of the mesh

    def __init__(self, scene, middle, floor, lit, cage):
        self.cage_kind = cage
        self.at, self.half = (-3.0, 7.8) if cage == "mesh" else (0.0, 9.8 if cage else 10.0)
        super().__init__(scene, middle, floor, f"{'lit' if lit else 'dark'} slats")
        scene.dx = middle
        self.machine()
        if cage:
            scene.sun = houses.SIDE_SUN
            getattr(self, cage)()
        scene.dx = 0.0

    @property
    def body(self):
        """The machine's foot, its head and how far out its front stands, in the model. A caged one lies within the
        opening in all but its depth; one with no cage shows its front from 3 rows under the opening to 10 over it."""
        if self.cage_kind:
            return self.z0 + 2.2, self.z0 + 15.4, DEEP
        return self.shown(-3, -4.4), self.shown(10, -4.4), 4.4

    # ------------------------------------------------ the window ---

    def with_slats(self):
        """A blind of slats, let down over the panes; a lamp on the table behind it when it is lit."""
        scene, half, z1 = self.scene, self.WIDE / 2, self.z1
        houses.striped_room(self, *(("b98f62", "8d6a48") if self.lit else ("7d8a8a", "5f6a6c")))
        color, foot = BLIND_LIT if self.lit else BLIND, self.z0 + 1.0
        count = round((z1 - foot) * C / 3)
        for k in range(count):
            z = z1 - 0.8 - (z1 - foot) * k / count
            scene.thing(0, 0)
            scene.box((-half + 1.2, 6.0, z - 3 / C + 0.9), (half - 1.2, 6.3, z), color, kind="shade")
        if self.lit:
            self.table_with_lamp(5.0, 18.0)

    def sashes(self):
        """The two sashes, the lower pushed up over the machine."""
        scene, half, z0, z1 = self.scene, self.WIDE / 2, self.z0, self.z1
        middle, dark = (z0 + z1) / 2, blend(SASH, "000000", 0.12)
        scene.thing(4, 2)
        scene.frame(-half, half, z0 - 0.2, z1, 1.0, 5.4, (1.1, 1.1, 0.8, 1.0), dark, 0.15)
        rest = self.body[1] + 0.1
        panes = ((middle - 0.6, z1 - 0.8, 1.6), (rest, min(rest + middle + 0.4 - z0, z1 - 0.4), 3.5))
        for low, high, y in panes:
            scene.thing(3, 2)
            scene.frame(-half + 1.0, half - 1.0, low, high, y, y + 1.5, (1.5, 1.5, 1.7, 1.4), SASH, 0.2)
            scene.thing(0, 0)
            scene.glass(-half + 2.4, half - 2.4, low + 1.4, high - 1.2, y + 0.6, lean=0.01)

    def machine(self):
        """A pale case with a gray grille sunk in its front, whose slats are a row each, darker on top, since it is
        its front one knows it by; pale panels close the opening beside it, and two struts hold it."""
        scene, x, half, (z0, z1, out), opening = self.scene, self.at, self.half, self.body, self.WIDE / 2 - 1.1
        y = -out
        case, grille = BRIGHT if self.cage_kind else (CASE, GRILLE)
        if self.cage_kind == "mesh":  # black wire shows before a gray grille, gray wire before a dark one alone
            grille = GRILLE if self.WIRE == BLACK else GAP
        scene.thing(4, 2)
        scene.frame(x - half, x + half, z0, z1 - 0.5, y, y + 1.6, (2.0, 2.0, 1.4, 2.6), case, 0.15)
        scene.box((x - half, y + 1.6, z0), (x + half, 4.2, z1 - 0.5), case)
        scene.thing(3, 0)
        scene.box((x - half, y + 0.2, z1 - 0.5), (x + half, 4.2, z1), case if self.cage_kind else TOP)
        scene.thing(0, 0)
        scene.box((x - half + 2.0, y + 1.0, z0 + 1.4), (x + half - 2.0, y + 1.6, z1 - 3.0), GAP)
        foot, head = (math.ceil(z * C - out * S - self.row - 0.01) for z in (z0, z1))
        for row in range(foot + 1, head - 2, 2):
            a, b = self.shown(row, y + 0.4), self.shown(row + 1, y + 0.4)
            scene.box((x - half + 2.0, y + 0.4, a), (x + half - 2.0, y + 1.2, b), grille)
        for a, b in ((-opening, x - half), (x + half, opening)):
            if b - a > 0.6:
                scene.thing(2, 1)
                scene.box((a, 2.4, self.z0 + 0.4), (b, 4.4, z1 - 0.3), PANEL)
        if not self.cage_kind:
            for side in (-1, 1):
                scene.thing(2, 1)
                scene.tube([(x + side * 6.5, -0.3, self.z0 - 9.0), (x + side * 6.5, y + 0.8, z0)], 0.6, houses.IRON, 7)

    # ------------------------------------------------ iron ---

    def bar(self, path, thick=0.6):
        self.scene.thing(0, 0)
        self.scene.tube(path, thick, houses.BARS, 8)

    def on_a_row(self, z, out):
        """The height nearest `z` at which a bar that stands `out` of the wall fills one row of the picture."""
        return (math.floor(z * C - out * S) + 0.5 + out * S) / C

    def rail(self, z, out, half):
        """A level bar along the front at the distance `out`, bent back to the wall at both ends."""
        z = self.on_a_row(z, out)
        self.bar([(-half, -0.4, z), (-half, -out, z), (half, -out, z), (half, -0.4, z)])
        return z

    # ------------------------------------------------ the cages ---

    def box(self):
        """The house's grille over the window, and at its foot a box: each of its bars bends out from the wall over the
        machine, down before it and back under it."""
        low, high = self.body[0] - 1.6, self.body[1] + 1.8
        top = self.z1 - 0.9
        profile = [(low, 0.4), (low + 0.1, OUT - 0.8), (low + 0.9, OUT), (high - 0.9, OUT), (high - 0.1, OUT - 0.8)]
        profile += [(high, FLAT), (top, FLAT)]
        self.barred(profile, (low + 0.9, high - 0.9, high + 0.2, (high + top) / 2, top - 0.5))

    def belly(self):
        """The house's grille with a foot that bellies out farther, round the machine."""
        low, high = self.body[0] - 1.6, self.z1 - 0.9
        full, flat = self.body[1] - 3.0, self.body[1] + 14.0  # it begins to fall back to the wall, and is there
        profile = [(low, 0.4)]
        for k in range(1, 9):  # round the foot
            turn = math.pi / 16 * k
            profile.append((low + 3.0 * (1.0 - math.cos(turn)), OUT - 3.0 * (1.0 - math.sin(turn))))
        for k in range(1, 17):
            share = 0.5 + 0.5 * math.cos(math.pi * k / 16)
            profile.append((full + (flat - full) * k / 16, FLAT + (OUT - FLAT) * share))
        self.barred([*profile, (high, FLAT)], (low + 1.4, flat, high - 0.5))

    def barred(self, profile, rails):
        """The grille the house has at its other windows, with `profile` and `rails` at heights and not at shares."""
        high = self.z1 - self.z0
        self.grille([((z - self.z0) / high, out) for z, out in profile], [(z - self.z0) / high for z in rails])

    def mesh(self):
        """A screen of mesh in a frame over the whole window, and at its foot in the west a box of the same mesh round
        the machine, both framed in the bars of the house's other windows and standing where those stand."""
        edge = self.WIDE / 2 - 1.0
        west, east = -edge, edge / 2  # at the first and the fourth of the five bars there are elsewhere
        low, high = self.body[0] - 1.6, self.body[1] + 1.8
        head, foot = self.rail(self.z1 - 1.4, FLAT, edge), self.rail(self.z0 + 0.6, FLAT, edge)
        for x in (-edge, edge):
            self.bar([(x, -FLAT, foot), (x, -FLAT, head)], thick=1.0)
        low, high = self.on_a_row(low, OUT), self.on_a_row(high, OUT)
        # Round the box alone: behind its own mesh a second one would hide the machine. Each mesh begins half a pixel
        # beside its frame's middle and on the middle of a row, so that its wires cross in the middle of a pixel.
        above = self.on_a_row(high, FLAT)
        self.netting((-edge - 0.5, -FLAT, above), (2 * edge + 1.0, 0, 0), (0, 0, head - above))
        self.netting((east - 0.5, -FLAT, foot), (edge - east + 1.0, 0, 0), (0, 0, above - foot))
        for z in (low, high):
            self.bar([(west, -0.4, z), (west, -OUT, z), (east, -OUT, z), (east, -0.4, z)])
        for x in (west, east):
            self.bar([(x, -OUT, low), (x, -OUT, high)], thick=1.0)
        self.netting((west - 0.5, -OUT, low), (east - west + 1.0, 0, 0), (0, 0, high - low))
        self.netting((west - 0.5, -OUT, high), (east - west + 1.0, 0, 0), (0, OUT - FLAT, 0))
        for x in (west, east):
            self.netting((x, -OUT, low), (0, OUT - FLAT, 0), (0, 0, high - low))

    def netting(self, at, along, rise, pitch=6.0):
        """Mesh of iron drawn out into diamonds, `pitch` pixels of the picture wide and high, in the flat that `along`
        and `rise` span from the corner `at`."""
        wide, thick = math.hypot(*along), 0.3 if self.WIRE == BLACK else 0.4
        tall = math.hypot(*rise) * (C if rise[2] else S)

        def point(u, v):
            return tuple(p + a * u / wide + b * v / tall for p, a, b in zip(at, along, rise, strict=True))

        for way in (-1, 1):
            for k in range(-math.ceil(tall / pitch) - 1, math.ceil((wide + tall) / pitch) + 2):
                # Where the line u = k * pitch + way * v lies in the flat.
                ends = sorted(way * (u - k * pitch) for u in (0.0, wide))
                a, b = max(0.0, ends[0]), min(tall, ends[1])
                if b - a > 0.2:
                    self.scene.thing(0, 0)
                    self.scene.tube([point(k * pitch + way * v, v) for v in (a, b)], thick, self.WIRE, 5)


class WallMachine:
    """A machine that goes through the wall under a window, in a sleeve of pale metal that stands out of it; on the
    lowest floor over the ground floor with a grille of iron over its front. `burnt`, it has stood through a fire: its
    metal blackened as the family's burnt parts are, the grille rusty as a ground floor's bars are then."""

    HALF, LOW, HIGH, OUT = 11.0, 1, 10, 3.2  # half its width, its rows over the floor's line, how far it stands out

    def __init__(self, scene, middle, floor, caged, burnt=False):
        def shown(rows, y):
            return (floor * 64 + rows - y * S) / C

        scene.dx, half, y = middle, self.HALF, -self.OUT
        z0, z1 = shown(self.LOW, y), shown(self.HIGH, y)
        scene.thing(4, 2)
        scene.frame(-half, half, z0, z1, y, 0.0, (1.6, 1.6, 1.4, 1.4), CASE, 0.15)
        scene.thing(0, 0)
        scene.box((-half + 1.6, y + 1.6, z0 + 1.4), (half - 1.6, -0.2, z1 - 1.4), GAP)
        for row in range(self.LOW + 2, self.HIGH - 2, 2):
            scene.box((-half + 1.6, y + 1.0, shown(row, y + 1.0)), (half - 1.6, y + 1.7, shown(row + 1, y + 1.0)), GRILLE)
        if burnt:
            houses.burnt_colors(scene)
        if caged:
            scene.sun = houses.SIDE_SUN
            iron = houses.RUST if burnt else BLACK
            for x in (-6.5, -2.5, 2.5, 6.5):
                scene.thing(0, 0)
                scene.tube([(x, y - 0.6, z0 + 0.4), (x, y - 0.6, z1 - 0.4)], 0.6, iron, 8)
            for z in (z0 + 0.6, z1 - 0.6):
                z = (math.floor(z * C + (y - 0.6) * S) + 0.5 - (y - 0.6) * S) / C
                scene.thing(0, 0)
                scene.tube([(-half + 0.5, y - 0.6, z), (half - 0.5, y - 0.6, z)], 0.6, iron, 8)
        scene.dx = 0.0


CAGES = ("box", "mesh", "belly")
OVER = {"wall_cooler": 64}  # a part whose ground point is so many rows up the wall it is rendered in (`make.OVER`)


def parts():
    """Every picture made here: what builds it and where it lies, as `make.PARTS` has them."""
    made = {}
    for light, cage in itertools.product(("dark", "lit"), (None, *CAGES)):

        def build(scene, lit=light == "lit", cage=cage):
            CooledWindow(scene, make.MIDDLE, 1, lit, cage)

        made[f"window_{light}_cooler{f'_{cage}' if cage else ''}"] = (make.bay(build, make.WINDOW_HOLE), *make.WINDOW)
    for caged, burnt in itertools.product((False, True), (False, True)):
        name = ("_caged" if caged else "") + ("_burnt" if burnt else "")
        build = make.bay(lambda s, c=caged, b=burnt: WallMachine(s, make.MIDDLE, 1, c, b), None)
        made[f"wall_cooler{name}"] = (build, 16, 64 - 4, (32, 20))
    return made


def turned(cage, out, samples):
    """Writes a caged window and its piece of wall turned by 40 degrees, so that one sees how far it stands out; the game
    never shows it so."""
    turn, wide = math.radians(40.0), 2 * make.BAY
    scene = kit.standing(lambda s: CooledWindow(s, wide / 2, 1, False, cage), wide, 128, [CooledWindow.hole(wide / 2, 1)])
    kit.swung(scene, 0, (wide / 2, 0.0), turn)
    x, y, z = scene.sun
    scene.sun = type(scene.sun)((x * math.cos(turn) - y * math.sin(turn), x * math.sin(turn) + y * math.cos(turn), z))
    part = kit.Part(scene, wide / 2 - 32, 64 + 2, (64, 64), out, samples)
    save(part.whole, out / f"turned_{cage}.png")


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--only", nargs="*", help="these pictures alone")
    parser.add_argument("--samples", type=int, default=24, help="rays of light to a fine pixel")
    parser.add_argument("--card", action="store_true", help="render on the graphics card, through CUDA")
    parser.add_argument("--gray-wire", action="store_true", help="the mesh in its frame's gray, which the game has not")
    parser.add_argument("--turned", action="store_true", help="the three cages alone, large and seen from the side")
    parser.add_argument("--fine", type=Path, help="a folder for the same eight times finer")
    options = parser.parse_args(argv)
    made = parts()
    unknown = set(options.only or ()) - set(made)
    if unknown:
        parser.error(f"no such picture: {', '.join(sorted(unknown))}")
    kit.Rendered.CARD = options.card
    if options.turned:
        options.out.mkdir(parents=True, exist_ok=True)
        for cage in CAGES:
            turned(cage, options.out, options.samples)
        return
    if options.gray_wire:
        CooledWindow.WIRE = houses.BARS
    for folder in (options.out, options.fine):
        if folder:
            folder.mkdir(parents=True, exist_ok=True)
    for name, (build, *where) in made.items():
        if options.only is None or name in options.only:
            part = kit.Part(build(), *where, options.out, options.samples)
            save(part.small, options.out / f"{name}.png")
            if options.fine:
                save(part.whole, options.fine / f"{name}.png")
            print("made", name, flush=True)


if __name__ == "__main__":
    main()
