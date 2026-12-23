"""Renders the windows of the fronts that have a cooling machine in them: bare, as on an upper floor, and in each kind of
cage a ground floor has round one; and the machine that goes through the wall.

Run by Blender, with no window and nothing installed beside it, from the root of the repository:

    blender --background --factory-startup --threads 8 --python-exit-code 1 \
        --python cages.py -- --out DIR [--only NAME ...] [--samples N] [--card]
        [--models]

The wall, the stone, the camera and the light are those of `azure-lynx-all-the-fronts-2026-12-19`, run from there and
changed in nothing. DIR gets NAME.png at the game's size, on the canvas every window has. The cages are modelled after the
photographs `docs/reference/ac-cage-*`; `README.md` says which is after which.
"""

import argparse
import itertools
import json
import math
import sys
from pathlib import Path

sys.dont_write_bytecode = True
RECORDS = Path(__file__).resolve().parent.parent
sys.path[:0] = [
    str(RECORDS / f"azure-lynx-{which}") for which in ("all-the-fronts-2026-12-19", "one-shop-one-door-2026-12-15")
]

import drawing  # noqa: E402
import houses  # noqa: E402
import kit  # noqa: E402
import make  # noqa: E402
from drawing import C, S, blend, save  # noqa: E402
from fronts import SASH  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

BLACK = "302e35"  # the mesh cage, wire and bars, and the iron before a machine that goes through the wall
CASE, TOP, GRILLE, GAP, PANEL = "f2efe6", "979489", "9b9d9b", "5d5f60", "b7af9a"
BRIGHT = ("ffffff", "b9bbb7")  # the case and the grille behind bars, whose shade takes some of it away again
BLIND, BLIND_LIT = "dcdbd2", "ecd3a2"  # the slats of the blind, by day and with a lamp behind them
# The caged windows are measured in the model's own lengths alone, 4 cm each, and nothing here asks how the game sees them.
FLAT = 1.9  # how far out of the wall the flat bars stand
OUT = 12.3  # and the cage round a machine
FOOT, REACH = 0.88, 41.6  # how high over the window's foot a box's own foot is, and how far over that its bars end
TALL = 15.6  # how high a box is
DEEP = OUT - 2.0  # how far out of the wall a caged machine stands
UPRIGHT, LEVEL = 1.0, 0.6  # half the thickness of an upright bar and of a level one, as the house's other bars have them
DIAMOND = (2.4, 3.8)  # how wide and how high the diamonds of a mesh are, on every face
WIRE = 0.3  # half the thickness of its wire
SLAT = 2.6108  # from one slat of a machine's grille to the next


class CooledWindow(houses.Window):
    """A window with a machine in it. `cage` is None or the name of a method that sets one round it: with it goes where
    in the window the machine stands."""

    which = "slats"  # what stands behind it, whatever its light, as `places.py` tells it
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
        opening in all but its depth; one with no cage hangs a little over the sill."""
        if self.cage_kind:
            return self.z0 + 2.2, self.z0 + 15.0, DEEP
        return self.z0 - 0.2242, self.z0 + 16.7461, 4.4

    # ------------------------------------------------ the window ---

    def with_slats(self):
        """A blind of slats, let down over the panes; a lamp on the table behind it when it is lit."""
        scene, half, z1 = self.scene, self.WIDE / 2, self.z1
        houses.striped_room(self, *(("b98f62", "8d6a48") if self.lit else ("7d8a8a", "5f6a6c")))
        color, foot = BLIND_LIT if self.lit else BLIND, self.z0 + 1.0
        count = round((z1 - foot) / 3.9162)
        for k in range(count):
            z = z1 - 0.8 - (z1 - foot) * k / count
            scene.thing(0, 0)
            scene.box((-half + 1.2, 6.0, z - 3.0162), (half - 1.2, 6.3, z), color, kind="shade")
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
        """A pale case with a gray grille sunk in its front, with its slats; pale panels close the opening
        beside it, and two struts hold one with no cage. That one is darker on top, since it is its front one knows it by;
        a caged one's top is as white as its case, to be seen behind the bars."""
        scene, x, half, (z0, z1, out), opening = self.scene, self.at, self.half, self.body, self.WIDE / 2 - 1.1
        y = -out
        case, grille = BRIGHT if self.cage_kind else (CASE, GRILLE)
        if self.cage_kind == "mesh":  # behind the black wire of the mesh the grille is as gray as on an upper floor
            grille = GRILLE
        scene.thing(4, 2)
        scene.frame(x - half, x + half, z0, z1 - 0.5, y, y + 1.6, (2.0, 2.0, 1.4, 2.6), case, 0.15)
        scene.box((x - half, y + 1.6, z0), (x + half, 4.2, z1 - 0.5), case)
        scene.thing(3, 0)
        scene.box((x - half, y + 0.2, z1 - 0.5), (x + half, 4.2, z1), case if self.cage_kind else TOP)
        scene.thing(0, 0)
        scene.box((x - half + 2.0, y + 1.0, z0 + 1.4), (x + half - 2.0, y + 1.6, z1 - 3.0), GAP)
        for k in range(int((z1 - z0 - 2.6) / SLAT)):
            foot = z0 + 0.9698 + SLAT * k
            scene.box((x - half + 2.0, y + 0.4, foot), (x + half - 2.0, y + 1.2, foot + SLAT / 2), grille)
        for a, b in ((-opening, x - half), (x + half, opening)):
            if b - a > 0.6:
                scene.thing(2, 1)
                scene.box((a, 2.4, self.z0 + 0.4), (b, 4.4, z1 - 0.3), PANEL)
        if not self.cage_kind:
            for side in (-1, 1):
                scene.thing(2, 1)
                scene.tube([(x + side * 6.5, -0.3, self.z0 - 9.0), (x + side * 6.5, y + 0.8, z0)], 0.6, houses.IRON, 7)

    # ------------------------------------------------ iron ---

    def bar(self, path, thick=LEVEL):
        """A bar of a cage: gray as the house's other bars are, and on the mesh black as its wire (inbox #2702)."""
        self.scene.thing(0, 0)
        self.scene.tube(path, thick, BLACK if self.cage_kind == "mesh" else houses.BARS, 8)

    def level_bars(self, places, west, east):
        """The level bars of a cage, at `places`, points (height, distance from the wall) on its upright bars. Each is
        bent back to the wall at both ends."""
        for z, out in places:
            self.bar([(west, -0.4, z), (west, -out, z), (east, -out, z), (east, -0.4, z)])

    # ------------------------------------------------ the cages ---

    @property
    def head(self):
        """How high the bars end."""
        return self.z0 + FOOT + REACH

    def box_path(self):
        """An upright bar of the box: down the flat part, out over the machine, down before it and back under it."""
        low = self.z0 + FOOT
        high = low + TALL
        return [(self.head, FLAT), (high, FLAT), (high, OUT), (low, OUT), (low, 0.4)]

    def belly_path(self):
        """An upright bar of the belly: out over the machine in one curve, down before it and round to the wall."""
        low, full, flat = self.z0 + 0.6, self.body[1], self.body[1] + 14.0  # it is fullest at `full`, flat at `flat`
        path = [(self.head, FLAT)]
        for k in range(17):
            share = 0.5 - 0.5 * math.cos(math.pi * k / 16)
            path.append((flat - (flat - full) * k / 16, FLAT + (OUT - FLAT) * share))
        for k in range(9):  # round the foot
            turn = math.pi / 16 * k
            path.append((low + 3.0 * (1.0 - math.sin(turn)), OUT - 3.0 * (1.0 - math.cos(turn))))
        return [*path, (low, 0.4)]

    def places(self):
        """Where the level bars of this cage stand, as points (height, distance from the wall) on its upright bar, from
        the window's head on. As few as its photograph has.

        The box: the frame at the head, one half way down the flat part, one where that meets the box's top, one half way
        over the machine, one at the front upper edge and one at the foot. The mesh: the frame's edges round its screen
        and its box, and one that holds up the screen at half the window's height. The belly: four, evenly spaced along
        the bent bar, the last at its foot."""
        if self.cage_kind == "belly":
            return evenly(self.belly_path()[:-1], 4)  # up to where the foot turns back to the wall
        (head, _), (high, _), _, (low, _), _ = self.box_path()
        if self.cage_kind == "mesh":
            middle = (self.z0 + self.z1) / 2
            return [(head, FLAT), (middle, FLAT), (high, FLAT), (high, OUT), (low, OUT), (low, FLAT)]
        half_way = [((head + high) / 2, FLAT), (high, FLAT), (high, (FLAT + OUT) / 2)]
        return [(head, FLAT), *half_way, (high, OUT), (low, OUT)]

    def box(self):
        """A box of bars at the foot of flat ones."""
        self.barred(self.box_path())

    def belly(self):
        """Bars that belly out toward the street, round the machine."""
        self.barred(self.belly_path())

    def barred(self, path):
        """Five upright bars along `path`, where those of the house's other windows stand, and the level bars on them."""
        half = self.WIDE / 2 - 1.0
        for k in range(5):
            x = -half + half / 2 * k
            self.bar([(x, -out, z) for z, out in bent(path)], UPRIGHT)
        self.level_bars(self.places(), -half, half)

    def mesh(self):
        """A screen of mesh in a frame over the whole window, and at its foot in the west a box of the same mesh round
        the machine, with a bar on each of its edges, all of it black. One level bar holds up the screen. The wires run on
        round the box."""
        edge = self.WIDE / 2 - 1.0
        west, east = -edge, edge / 2  # at the first and the fourth of the five bars there are elsewhere
        (head, _), (high, _), _, (low, _), _ = self.box_path()
        for x in (-edge, edge):
            self.bar([(x, -FLAT, low), (x, -FLAT, head)], UPRIGHT)
        self.bar([(east, -FLAT, low), (east, -FLAT, high)], UPRIGHT)  # the box's edge against the screen
        for z in (low, head):
            self.bar([(-edge, -0.4, z), (-edge, -FLAT, z), (edge, -FLAT, z), (edge, -0.4, z)], UPRIGHT)
        for x in (west, east):
            self.bar([(x, -FLAT, high), (x, -OUT, high), (x, -OUT, low), (x, -0.4, low)], UPRIGHT)
        for z, out in ((high, FLAT), (high, OUT), (low, OUT)):
            self.bar([(west, -out, z), (east, -out, z)], UPRIGHT)
        self.level_bars(self.places()[1:2], -edge, edge)
        # The screen ends where the box begins: behind its own mesh a second one would hide the machine.
        wide, deep = east - west, OUT - FLAT
        self.netting((-edge, -FLAT, high), (2 * edge, 0, 0), (0, 0, head - high))
        self.netting((east, -FLAT, low), (edge - east, 0, 0), (0, 0, TALL), (wide, -TALL))
        self.netting((west, -OUT, low), (wide, 0, 0), (0, 0, TALL))
        self.netting((west, -OUT, high), (wide, 0, 0), (0, deep, 0), (0.0, TALL))
        self.netting((west, -OUT, low), (0, deep, 0), (0, 0, TALL))
        self.netting((east, -OUT, low), (0, deep, 0), (0, 0, TALL), (wide, 0.0))

    def netting(self, at, along, rise, begun=(0.0, 0.0)):
        """Mesh of iron drawn out into diamonds, in the flat that `along` and `rise` span from the corner `at`. The
        diamonds are the same on every face. `begun` is how much of the mesh, along
        and up, lies before that corner, on the faces it has come round from."""
        long, high = math.hypot(*along), math.hypot(*rise)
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
                    self.scene.tube([point(k * DIAMOND[0] - first + way * steep * v, v) for v in (a, b)], WIRE, BLACK, 5)


def evenly(path, count):
    """`count` places at even distances along `path`, points (height, distance from the wall): the last at its end, the
    first as far from its start as each is from the next."""
    apart = sum(math.dist(a, b) for a, b in itertools.pairwise(path)) / count
    places, walked = [], 0.0
    for a, b in itertools.pairwise(path):
        long = math.dist(a, b)
        while len(places) < count and (len(places) + 1) * apart <= walked + long + 1e-6:
            share = min(1.0, ((len(places) + 1) * apart - walked) / long)
            places.append(tuple(p + (q - p) * share for p, q in zip(a, b, strict=True)))
        walked += long
    return places


def along(path, place):
    """How far along `path`, from its start, the point `place` on it lies."""
    walked = 0.0
    for a, b in itertools.pairwise(path):
        long = math.dist(a, b)
        if math.dist(a, place) + math.dist(place, b) - long < 1e-6:
            return walked + math.dist(a, place)
        walked += long
    raise ValueError(f"{place} is not on the path")


def bent(path, round_by=0.8):
    """`path` with its square corners bent round as a smith bends a bar, and its curves as they are."""
    made = [path[0]]
    for before, (z, out), after in zip(path, path[1:], path[2:], strict=False):
        ways = [((a - z) / math.dist((a, b), (z, out)), (b - out) / math.dist((a, b), (z, out))) for a, b in (before, after)]
        if abs(ways[0][0] * ways[1][0] + ways[0][1] * ways[1][1]) > 0.5:
            made.append((z, out))
            continue
        for k in range(5):
            a, b = round_by * (1 - k / 4) ** 2, round_by * (k / 4) ** 2
            made.append((z + ways[0][0] * a + ways[1][0] * b, out + ways[0][1] * a + ways[1][1] * b))
    return [*made, path[-1]]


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


def looked_at(cage, view, out, samples):
    """Writes a caged window and its piece of wall as the game never shows it: from the `side`, turned by 40 degrees, or
    from the `front`, leaned back until the camera looks straight at it."""
    wide = 2 * make.BAY
    scene = kit.standing(lambda s: CooledWindow(s, wide / 2, 1, False, cage), wide, 128, [CooledWindow.hole(wide / 2, 1)])
    way = Matrix.Rotation(math.radians(40.0), 3, "Z") if view == "side" else Matrix.Rotation(-drawing.PITCH, 3, "X")
    middle = 131.0  # the height of the window's middle
    hinge = Vector((wide / 2, 0.0, 0.0 if view == "side" else middle))
    for points, _faces in scene.parts.values():
        points[:] = [tuple(way @ (Vector(p) - hinge) + hinge) for p in points]
    scene.sun = way @ scene.sun
    part = kit.Part(scene, wide / 2 - 32, 66 if view == "side" else 68, (64, 64), out, samples)
    save(part.whole, out / f"{view}_{cage}.png")


def told(cage):
    """A cage in section, as points (height over the window's foot, distance from the wall): its upright bar, where a level
    bar stands on it, and the machine's foot, head and depth. `apart` is how far along the upright bar each level bar
    is from the one before it, the first from the window's head."""
    window = CooledWindow(kit.Scene(), make.MIDDLE, 1, False, cage)
    path = window.belly_path() if cage == "belly" else window.box_path()
    places = window.places()
    walked = [0.0, *(along(path, place) for place in places)]
    foot, head, deep = window.body
    return {
        "upright": [(round(z - window.z0, 3), round(out, 3)) for z, out in bent(path)],
        "level": [(round(z - window.z0, 3), round(out, 3)) for z, out in places],
        "apart": [round(b - a, 3) for a, b in itertools.pairwise(walked)],
        "machine": [round(foot - window.z0, 3), round(head - window.z0, 3), deep],
        "window": round(window.z1 - window.z0, 3),
    }


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--only", nargs="*", help="these pictures alone")
    parser.add_argument("--samples", type=int, default=24, help="rays of light to a fine pixel")
    parser.add_argument("--card", action="store_true", help="render on the graphics card, through CUDA")
    parser.add_argument("--models", action="store_true", help="the three cages alone, large, from the side and from straight in front")
    parser.add_argument("--fine", type=Path, help="a folder for the same eight times finer")
    options = parser.parse_args(argv)
    made = parts()
    unknown = set(options.only or ()) - set(made)
    if unknown:
        parser.error(f"no such picture: {', '.join(sorted(unknown))}")
    kit.Rendered.CARD = options.card
    if options.models:
        options.out.mkdir(parents=True, exist_ok=True)
        for cage, view in itertools.product(CAGES, ("side", "front")):
            looked_at(cage, view, options.out, options.samples)
        sections = json.dumps({cage: told(cage) for cage in CAGES}, indent=1)
        (options.out / "sections.json").write_text(sections + "\n", encoding="utf-8")
        return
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
