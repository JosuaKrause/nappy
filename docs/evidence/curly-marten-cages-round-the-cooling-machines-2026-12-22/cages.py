"""Renders the windows of the fronts that have a cooling machine in them: bare, as on an upper floor, and in each kind of
cage a ground floor has round one; and the machine that goes through the wall.

Run by Blender, with no window and nothing installed beside it, from the root of the repository:

    blender --background --factory-startup --threads 8 --python-exit-code 1 \
        --python cages.py -- --out DIR [--only NAME ...] [--samples N] [--card]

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

BLACK, WHITE = "302e35", "dedbd2"  # the paint on a cage's iron
CASE, TOP, GRILLE, GAP, PANEL = "f2efe6", "979489", "9b9d9b", "5d5f60", "b7af9a"
BRIGHT = ("ffffff", "b9bbb7")  # the case and the grille behind bars, whose shade takes some of it away again
BLIND, BLIND_LIT = "dcdbd2", "ecd3a2"  # the slats of the blind, by day and with a lamp behind them
FLAT = 1.9  # how far out of the wall the flat bars stand
OUT = 9.6  # how far out the front of a box stands
BARS = (-12.5, -7.5, -2.5, 2.5, 7.5, 12.5)  # each in the middle of its pixel
FEW = (-12.5, -4.5, 4.5, 12.5)  # white ones, which hide a white machine sooner
HALF = 14.5  # half the width of a box


def rounded(points, r=1.3, steps=4):
    """A path with its corners bent as a bar is, `r` from each corner."""
    path = [points[0]]
    for a, b, c in zip(points, points[1:], points[2:], strict=False):
        near = min(r, math.dist(a, b) / 2, math.dist(b, c) / 2)
        p = [q + (w - q) * near / math.dist(a, b) for q, w in zip(b, a, strict=True)]
        q = [q + (w - q) * near / math.dist(b, c) for q, w in zip(b, c, strict=True)]
        for k in range(steps + 1):
            t = k / steps
            path.append(tuple((1 - t) ** 2 * u + 2 * t * (1 - t) * v + t * t * w for u, v, w in zip(p, b, q, strict=True)))
    return [*path, points[-1]]


class CooledWindow(houses.Window):
    """A window with a machine in it. `cage` is None or the name of a method that sets one round it: with it goes where
    in the window the machine stands."""

    # The rows the machine's front shows at over the window's foot, its middle, and half its width, by cage.
    PLACES = {"top": (16, 28, 0.0, 10.0), "white": (16, 28, 0.0, 10.0), "mesh": (-3, 9, -3.0, 9.0)}
    LOW_ONE = (-3, 10, 0.0, 10.0)
    which = "slats"  # what stands behind it, whatever its light, as `places.py` tells it
    FRONT = -4.4  # where the machine's front stands

    def __init__(self, scene, middle, floor, lit, cage):
        self.cage_kind = cage
        self.foot, self.head, self.at, self.half = self.PLACES.get(cage, self.LOW_ONE)
        self.high = self.foot > 0
        super().__init__(scene, middle, floor, f"{'lit' if lit else 'dark'} slats")
        scene.dx = middle
        self.machine()
        if cage:
            scene.sun = houses.SIDE_SUN
            getattr(self, cage)()
        scene.dx = 0.0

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
        """The two sashes, the lower pushed up over a low machine; under a high one the upper is down behind
        the lower."""
        scene, half, z0, z1 = self.scene, self.WIDE / 2, self.z0, self.z1
        middle, dark = (z0 + z1) / 2, blend(SASH, "000000", 0.12)
        scene.thing(4, 2)
        scene.frame(-half, half, z0 - 0.2, z1, 1.0, 5.4, (1.1, 1.1, 0.8, 1.0), dark, 0.15)
        if self.high:
            panes = ((z0 + 0.4, self.shown(self.foot, self.FRONT) - 0.6, 3.5),)
        else:
            rest = self.shown(self.head, self.FRONT) + 0.1
            panes = ((middle - 0.6, z1 - 0.8, 1.6), (rest, min(rest + middle + 0.4 - z0, z1 - 0.4), 3.5))
        for low, high, y in panes:
            scene.thing(3, 2)
            scene.frame(-half + 1.0, half - 1.0, low, high, y, y + 1.5, (1.5, 1.5, 1.7, 1.4), SASH, 0.2)
            scene.thing(0, 0)
            scene.glass(-half + 2.4, half - 2.4, low + 1.4, high - 1.2, y + 0.6, lean=0.01)

    def machine(self):
        """A pale case with a gray grille sunk in its front, whose slats are a row each, darker on top, since it is
        its front one knows it by; pale panels close the opening beside it, and two struts hold it."""
        scene, y, x, half = self.scene, self.FRONT, self.at, self.half
        z0, z1, opening = self.shown(self.foot, y), self.shown(self.head, y), self.WIDE / 2 - 1.1
        case, grille = BRIGHT if self.cage_kind else (CASE, GRILLE)
        if self.cage_kind == "white":  # white bars show before a dark grille
            grille = blend(GRILLE, GAP, 0.5)
        scene.thing(4, 2)
        scene.frame(x - half, x + half, z0, z1 - 0.5, y, y + 1.6, (2.0, 2.0, 1.4, 2.6), case, 0.15)
        scene.box((x - half, y + 1.6, z0), (x + half, 4.2, z1 - 0.5), case)
        scene.thing(3, 0)
        scene.box((x - half, y + 0.2, z1 - 0.5), (x + half, 4.2, z1), TOP)
        scene.thing(0, 0)
        scene.box((x - half + 2.0, y + 1.0, z0 + 1.4), (x + half - 2.0, y + 1.6, z1 - 3.0), GAP)
        for row in range(self.foot + 1, self.head - 2, 2):
            a, b = self.shown(row, y + 0.4), self.shown(row + 1, y + 0.4)
            scene.box((x - half + 2.0, y + 0.4, a), (x + half - 2.0, y + 1.2, b), grille)
        for a, b in ((-opening, x - half), (x + half, opening)):
            if b - a > 0.6:
                scene.thing(2, 1)
                scene.box((a, 2.4, self.z0 + 0.4 if not self.high else z0 - 0.4), (b, 4.4, z1 - 0.3), PANEL)
        if self.high:  # a board shuts what is over it
            scene.thing(2, 1)
            scene.box((-opening, 2.4, z1 - 0.3), (opening, 4.4, self.z1 - 1.0), PANEL)
        elif not self.cage_kind:
            for side in (-1, 1):
                scene.thing(2, 1)
                scene.tube([(x + side * 6.5, -0.3, self.z0 - 9.0), (x + side * 6.5, y + 0.8, z0)], 0.6, houses.IRON, 7)

    # ------------------------------------------------ iron ---

    def bar(self, path, color=BLACK, thick=0.62):
        self.scene.thing(0, 0)
        self.scene.tube(path, thick, color, 8)

    def on_a_row(self, z, out):
        """The height nearest `z` at which a bar that stands `out` of the wall fills one row of the picture."""
        return (math.floor(z * C - out * S) + 0.5 + out * S) / C

    def rail(self, z, out, half, color=BLACK, thick=0.62, west=None):
        """A level bar along the front at the distance `out`, bent back to the wall at both ends."""
        z, west = self.on_a_row(z, out), -half if west is None else west
        self.bar([(west, -0.3, z), (west, -out, z), (half, -out, z), (half, -0.3, z)], color, thick)
        return z

    def scrolls(self, x, z, high, color=BLACK):
        """A heart of iron before the bars of a grille: two bands that rise from one point and curl in."""
        for side in (-1, 1):
            curl = [(2.6 + 2.0 * math.cos(a), high + 2.2 * math.sin(a)) for a in (math.pi * k / 8 for k in range(12))]
            path = [(x + side * u, -FLAT - 0.6, z + v) for u, v in ((0.1, 0.0), (3.4, high * 0.5), *curl)]
            self.bar(path, color, 0.5)

    # ------------------------------------------------ the cages ---

    def box(self):
        """Flat bars over the whole window, and at its foot a box: each bar of it bends out from the wall over the
        machine, down before it and back under it."""
        head, seam = self.z1 - 0.9, self.shown(self.head, self.FRONT) + 5.0
        low, high = self.shown(self.foot, self.FRONT) - 1.6, seam - 0.6
        seam = self.rail(seam, FLAT, HALF)
        for x in BARS:
            self.bar([(x, -FLAT, seam), (x, -FLAT, head)])
        self.rail(head, FLAT, BARS[-1])
        self.rail((seam + head) / 2, FLAT, BARS[-1])
        for x in (-HALF, *BARS[1:-1], HALF):
            self.bar(rounded([(x, -FLAT, seam), (x, -OUT, high), (x, -OUT, low), (x, -0.4, low)]))
        self.rail(low + 0.8, OUT, HALF)

    def belly(self):
        """Bars from the head of the window that belly out at its foot round the machine, with scrolls between them."""
        z0, z1, high = self.z0 - 2.4, self.z1 - 0.9, self.z1 - self.z0
        for x in BARS:
            path = []
            for k in range(33):
                t = k / 32
                if t < 0.12:  # round the foot, back to the wall
                    share = math.sin(math.pi / 2 * t / 0.12)
                else:
                    share = 0.5 + 0.5 * math.cos(math.pi * min(1.0, (t - 0.12) / 0.55))
                path.append((x * (1.0 + 0.16 * share), -FLAT - (OUT - FLAT) * share, z0 + (z1 - z0) * t))
            self.bar(path)
        self.rail(z1, FLAT, BARS[-1])
        self.rail(z0 + high * 0.66, FLAT + 0.4, BARS[-1])
        self.rail(z0 + high * 0.02, FLAT, HALF)
        for x in (-5.0, 5.0):
            self.scrolls(x, z0 + high * 0.70, 7.5)

    def top(self, color=BLACK, bars=BARS, plain=False):
        """A box at the head of the window, and under it flat bars down to the sill, with scrolls between them."""
        low = self.on_a_row(self.shown(self.foot, self.FRONT) - 2.4, OUT)
        high = self.shown(self.head, self.FRONT) + 2.0
        seam = self.on_a_row(low + (OUT - FLAT) * S / C - 0.4, FLAT)
        for x in (-HALF, *bars[1:-1], HALF):
            self.bar(rounded([(x, -0.4, high), (x, -OUT, high), (x, -OUT, low), (x, -0.4, low)]), color)
        self.rail(low, OUT, HALF, color)
        self.rail(high, OUT, HALF, color)
        for x in bars:
            self.bar([(x, -FLAT, self.z0 + 0.8), (x, -FLAT, seam)], color)
        self.rail(self.z0 + 1.2, FLAT, bars[-1], color)
        if not plain:
            for x in (-5.0, 5.0):
                self.scrolls(x, self.z0 + 5.5, 6.0, color)

    def white(self):
        """The same in white paint, in a frame of flat iron that closes the opening, with no scrolls."""
        half = self.WIDE / 2
        self.scene.thing(2, 1)
        self.scene.frame(-half - 0.6, half + 0.6, self.z0 + 0.2, self.z1, -1.2, 0.4, 1.7, WHITE)
        self.top(WHITE, FEW, plain=True)

    def mesh(self):
        """A screen of black mesh in a frame over the whole window, and at its foot in the west a box of the same mesh
        round the machine."""
        z0, z1, edge = self.z0 + 0.4, self.z1 - 0.4, 12.5
        west, east = -HALF, self.at + self.half + 1.5
        low, high = self.shown(self.foot, self.FRONT) - 1.4, self.shown(self.head, self.FRONT) + 1.6
        head, foot = self.rail(z1, FLAT, edge), self.on_a_row(z0, FLAT)
        for x in (-edge, edge):
            self.bar([(x, -FLAT, foot), (x, -FLAT, head)])
        self.rail(foot, FLAT, edge)
        self.rail((z0 + z1) / 2 + 3.0, FLAT, edge)
        low, high = self.on_a_row(low, OUT), self.on_a_row(high, OUT)
        # Round the box alone: behind its own mesh a second one would hide the machine.
        self.netting((-edge, -FLAT, high), (2 * edge, 0, 0), (0, 0, head - high))
        self.netting((east, -FLAT, foot), (edge - east, 0, 0), (0, 0, high - foot))
        for z in (low, high):
            self.bar([(west, -0.4, z), (west, -OUT, z), (east, -OUT, z), (east, -0.4, z)])
        for x in (west, east):
            self.bar([(x, -OUT, low), (x, -OUT, high)])
        wide, tall, deep = east - west, high - low, OUT - FLAT
        self.netting((west, -OUT, low), (wide, 0, 0), (0, 0, tall), thick=0.25)
        self.netting((west, -OUT, high), (wide, 0, 0), (0, deep, 0), thick=0.25)
        for x in (west, east):
            self.netting((x, -OUT, low), (0, deep, 0), (0, 0, tall), thick=0.25)

    def netting(self, at, along, rise, pitch=6.0, thick=0.3):
        """Mesh of iron drawn out into diamonds, `pitch` pixels of the picture wide and high, in the flat that `along`
        and `rise` span from the corner `at`."""
        wide = math.hypot(*along)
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
                    self.scene.tube([point(k * pitch + way * v, v) for v in (a, b)], thick, BLACK, 5)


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


CAGES = ("box", "mesh", "belly", "top", "white")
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


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--only", nargs="*", help="these pictures alone")
    parser.add_argument("--samples", type=int, default=24, help="rays of light to a fine pixel")
    parser.add_argument("--card", action="store_true", help="render on the graphics card, through CUDA")
    parser.add_argument("--fine", type=Path, help="a folder for the same eight times finer")
    options = parser.parse_args(argv)
    made = parts()
    unknown = set(options.only or ()) - set(made)
    if unknown:
        parser.error(f"no such picture: {', '.join(sorted(unknown))}")
    kit.Rendered.CARD = options.card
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
