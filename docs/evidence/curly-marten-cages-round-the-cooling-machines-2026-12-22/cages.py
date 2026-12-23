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
DEEP = 9.5  # how far out of the wall a caged machine stands
OUT = DEEP + 2.0  # and the cage round it, whose bars are 1 thick to each side: a few centimeters off the machine
FLAT = OUT - 6 / S  # and the flat bars: the bars at both ends of a box's top are six rows of the picture apart
DIAMOND = (6.0, 6 / C)  # how wide and how high the diamonds of a mesh are, on every face: six pixels of the front
TALL = 13 / C  # how high a box is: thirteen rows, so that the bars at its foot and its head fill whole rows as well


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
        """A pale case with a gray grille sunk in its front, whose slats are a row each; pale panels close the opening
        beside it, and two struts hold one with no cage. That one is darker on top, since it is its front one knows it by;
        a caged one's top is as white as its case, to be seen behind the bars."""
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

    def level_bar(self, z, out, half, thick=1.0, middle=0.0):
        """A level bar along the front, at the height `z` and the distance `out`, bent back to the wall at both ends."""
        west, east = middle - half, middle + half
        self.bar([(west, -0.4, z), (west, -out, z), (east, -out, z), (east, -0.4, z)], thick)

    def on_rows(self, z, out, thick):
        """The height nearest to `z` at which a level bar that stands `out` of the wall fills whole rows of the picture:
        one if it is thin, two if it is as `thick` as the upright bars."""
        middle = 0.0 if thick == 1.0 else 0.5
        return (round(z * C - out * S - middle) + middle + out * S) / C

    def box_round_the_machine(self):
        """The foot and the head of a box round the machine."""
        low = self.on_rows(self.body[0] - 1.6, OUT, 1.0)
        return low, low + TALL

    # ------------------------------------------------ the cages ---

    def box(self):
        """The house's grille over the window, and at its foot a box: each of its bars bends out from the wall over the
        machine, down before it and back under it. A level bar as thick as they are runs along each edge of the box,
        where they turn: the foot and the head of its front, and where its top meets the grille."""
        (low, high), top, half = self.box_round_the_machine(), self.z1 - 0.9, self.WIDE / 2 - 1.0
        profile = [(low, 0.4), (low, OUT - 0.5), (low + 0.5, OUT), (high - 0.5, OUT), (high, OUT - 0.5), (high, FLAT)]
        self.barred([*profile, (top, FLAT)], ((high + top) / 2, top - 0.5))
        for z, out, thick in ((low, OUT, 1.0), (high, OUT, 1.0), (high, FLAT, 1.0)):
            self.level_bar(z, out, half, thick)

    def belly(self):
        """The house's grille with a foot that bellies out farther, round the machine. Level bars run round it at the
        foot, where it is fullest, and from there to where it is flat again, each as far out as the upright bars there."""
        low, high = self.body[0] - 1.6, self.z1 - 0.9
        full, flat = self.body[1] - 3.0, self.body[1] + 14.0  # it begins to fall back to the wall, and is there
        profile = [(low, 0.4)]
        for k in range(1, 9):  # round the foot
            turn = math.pi / 16 * k
            profile.append((low + 3.0 * (1.0 - math.cos(turn)), OUT - 3.0 * (1.0 - math.sin(turn))))
        for k in range(1, 17):
            share = 0.5 + 0.5 * math.cos(math.pi * k / 16)
            profile.append((full + (flat - full) * k / 16, FLAT + (OUT - FLAT) * share))
        profile.append((high, FLAT))
        self.barred(profile, (high - 0.5,))
        climb = (flat - full) / 3
        for z, thick in ((low + 1.0, 1.0), (full, 1.0), (full + climb, 0.6), (full + 2 * climb, 0.6), (flat, 0.6)):
            self.level_bar(*self.on_the_bars(profile, z, thick), self.WIDE / 2 - 1.0, thick)

    def on_the_bars(self, profile, z, thick):
        """Where a level bar near the height `z` lies on bars of this `profile` and fills whole rows: it is moved along
        them by half a row at most, and so never leaves them."""
        aim = self.on_rows(z, self.out_at(profile, z), thick) * C - self.out_at(profile, z) * S
        near = [z + step / 100 for step in range(-100, 101)]
        z = min(near, key=lambda one: abs(one * C - self.out_at(profile, one) * S - aim))
        return z, self.out_at(profile, z)

    @staticmethod
    def out_at(profile, z):
        """How far out bars of this `profile` stand at the height `z`."""
        return next(p + (q - p) * (z - a) / (b - a) for (a, p), (b, q) in itertools.pairwise(profile) if z <= b)

    def barred(self, profile, rails):
        """The grille the house has at its other windows, with `profile` and `rails` at heights and not at shares."""
        high = self.z1 - self.z0
        self.grille([((z - self.z0) / high, out) for z, out in profile], [(z - self.z0) / high for z in rails])

    def mesh(self):
        """A screen of mesh in a frame over the whole window, and at its foot in the west a box of the same mesh round
        the machine, both framed in the bars of the house's other windows and standing where those stand. The box has a
        bar on each of its edges, and its wires run on round them."""
        edge = self.WIDE / 2 - 1.0
        west, east = -edge, edge / 2  # at the first and the fourth of the five bars there are elsewhere
        low, high = self.box_round_the_machine()
        head, foot = self.on_rows(self.z1 - 1.4, FLAT, 0.6), self.on_rows(self.z0 + 0.6, FLAT, 0.6)
        for z in (foot, head):
            self.level_bar(z, FLAT, edge, 0.6)
        for x in (-edge, edge):
            self.bar([(x, -FLAT, foot), (x, -FLAT, head)], thick=1.0)
        # Round the box alone: behind its own mesh a second one would hide the machine. Each mesh begins half a pixel
        # beside its frame's middle and half a row over a crossing, so that its wires cross in the middle of a pixel.
        wide, deep, half_a_row = east - west + 1.0, OUT - FLAT, 0.5 / C
        self.netting((-edge - 0.5, -FLAT, high), (2 * edge + 1.0, 0, 0), (0, 0, head - high), (0.0, half_a_row))
        under = (east + edge, foot - high + half_a_row)
        self.netting((east - 0.5, -FLAT, foot), (edge - east + 1.0, 0, 0), (0, 0, high - foot), under)
        for z in (low, high):
            for out in (OUT, FLAT):
                self.level_bar(z, out, (east - west) / 2, 1.0, (east + west) / 2)
        for x in (west, east):
            self.bar([(x, -OUT, low), (x, -OUT, high)], thick=1.0)
        self.netting((west - 0.5, -OUT, low), (wide, 0, 0), (0, 0, TALL), (0.0, half_a_row))
        self.netting((west - 0.5, -OUT, high), (wide, 0, 0), (0, deep, 0), (0.0, TALL + half_a_row))
        self.netting((west, -OUT, low), (0, deep, 0), (0, 0, TALL), (0.0, half_a_row))
        self.netting((east, -OUT, low), (0, deep, 0), (0, 0, TALL), (wide, half_a_row))

    def netting(self, at, along, rise, begun=(0.0, 0.0)):
        """Mesh of iron drawn out into diamonds, in the flat that `along` and `rise` span from the corner `at`. The
        diamonds are the same on every face, measured on it and not on the picture. `begun` is how much of the mesh, along
        and up, lies before that corner, on the faces it has come round from."""
        long, high, thick = math.hypot(*along), math.hypot(*rise), 0.3 if self.WIRE == BLACK else 0.4
        steep = DIAMOND[0] / DIAMOND[1]  # so far aside for each step up

        def point(u, v):
            return tuple(p + a * u / long + b * v / high for p, a, b in zip(at, along, rise, strict=True))

        for way in (-1, 1):
            first = begun[0] - way * steep * begun[1]  # of the wires that lean this way, where the corner lies
            reach = sorted((first + u - way * steep * v) / DIAMOND[0] for u in (0.0, long) for v in (0.0, high))
            for k in range(math.ceil(reach[0]), math.floor(reach[-1]) + 1):
                # Where the wire u = k * DIAMOND[0] - first + way * steep * v lies in the flat.
                ends = sorted(way * (u + first - k * DIAMOND[0]) / steep for u in (0.0, long))
                a, b = max(0.0, ends[0]), min(high, ends[1])
                if b - a > 0.2:
                    self.scene.thing(0, 0)
                    self.scene.tube([point(k * DIAMOND[0] - first + way * steep * v, v) for v in (a, b)], thick, self.WIRE, 5)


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
