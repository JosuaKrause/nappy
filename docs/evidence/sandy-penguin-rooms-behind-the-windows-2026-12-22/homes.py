"""The rooms behind the houses' windows, one class a room, each modelled whole. `rooms.py` renders them; to change a room is
to change its class here and run that again.

A room has its size, its floor, its walls, a ceiling, a door and its furniture where it stands in life, at true size: one
unit is 4 cm. Everything stands where it would in life and at true size, and among what is usual there, things are chosen so
that one can tell them through the window. The window, its stone, its sashes and the day are those of the family
(`azure-lynx-all-the-fronts-2026-12-19`).

Each room is seen from several places: `WINDOWS` says where its window is, at other places of its front wall or in its west,
east or back one, so that each shows something else of it. A room two bays wide has two windows beside each other. What stands
or hangs on the wall that gets the window moves as it would in life, and only that. `mirrored` builds the same room the other
way round, as in the home on the other side of a house's stairs. `ROOMS` has them all.
"""

import math
import sys
from dataclasses import dataclass
from pathlib import Path

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent / "sandy-penguin-the-fronts-as-pictures-2026-12-22")]

import missing  # noqa: E402, F401  (it adds the folders of the models)

import houses  # noqa: E402
import kit  # noqa: E402
import make  # noqa: E402
from drawing import blend  # noqa: E402
from fronts import BRASS, BRASS_DARK, TAU, WOOD, WOOD_DARK, WOOD_LIGHT, boards, tiles  # noqa: E402

WHITE, SCREEN = (1.03, 1.02, 0.93), (0.80, 0.97, 1.20)  # what a bathroom's lamp and a television do to a color
INSIDE = 5.5  # where the room begins behind the wall's face
CEILING = 75.0  # three meters
ENAMEL, STEEL, MILK = "e6e4dc", "a9adae", "8d8a80"
FURS = {"cat": "b0703c", "gray cat": "5d5a62", "white cat": "ebe3d3"}
GERANIUMS = ("c24a44", "d0645a")  # the flowers of the family's box
VIOLET, WHITE_ONES, YELLOW = ("8a6fb0", "a58cc6"), ("ece8dc", "f7f3e8"), ("e0b84c", "ecca6a")


@dataclass(frozen=True)
class Place:
    """Where a window is in its room: its middle, on the front wall as an x and on the `wall` "west" or "east" as a y. In the
    `wall` "back" it is an x again, and the room is built turned round: what stood far from the window stands near it. `shows`
    names what one sees through it."""

    shows: str
    at: float
    wall: str = "front"


@dataclass(frozen=True)
class Hung:
    """What the tenants have at a window. `curtains` is their cloth's color and `how` they hang: "tied" back in the middle, or
    "straight" down beside it, `wide` how far in from the opening's edge, on the `sides` (-1 the west, 1 the east). `blind` is
    the share of the window a blind covers and `cloth` its color. `sill` is what is on the board inside: one of the
    `FURS` or a "plant", and `sill_at` where. `box` are the colors of the flowers in a box outside."""

    curtains: str | None = None
    how: str = "straight"
    wide: float = 6.5
    sides: tuple = (-1, 1)
    blind: float = 0.0
    cloth: str = "dccfae"
    sill: str | None = None
    sill_at: float = -5.5
    box: tuple = ()


NOTHING = Hung()


class Bare(houses.Window):
    """The room's other window, a bay further on."""

    def room(self):
        pass


class Room(houses.Window):
    """A window with a whole room behind it. x runs across the room, y from the front wall's outer face into the house, and
    heights over the room's floor. What hangs at a window is told from that window's middle."""

    WEST, EAST, BACK = -31.0, 31.0, 95.0
    WINDOWS = ()  # the ways its windows are: for each, those it has at once, from the west
    SKIRTING = 4.0
    TALL, BEFORE, SECOND = False, None, Bare
    HANGS = {}  # what is at a window, by what it shows and whether the room is mirrored, which is another home

    def __init__(self, scene, lit, windows, which=0, barred=False, mirrored=False):
        """The room with all of its `windows`, seen from the one at `which`."""
        self.on, self.unseen, self.within_it, self.place = lit, set(), set(), windows[which]
        self.mirrored = mirrored
        hung = self.hung(self.place)
        super().__init__(scene, make.MIDDLE, 1, "lit room", self.BEFORE or ("flowers" if hung.box else None), barred)
        if hung.box:
            kit.recolored(scene, lambda color, kind: (dict(zip(GERANIUMS, hung.box, strict=True)).get(color, color), kind))
        for other, off in self.others(windows, which):
            first = scene.now + 1
            self.SECOND(scene, make.MIDDLE + (-off if mirrored else off), 1, "lit room", self.BEFORE, barred)
            scene.dx, begun = make.MIDDLE + off, scene.now + 1
            self.at_the_window(self.hung(other))
            scene.dx = 0.0
            self.unseen.update(range(first, scene.now + 1))
            self.within_it.update(range(begun, scene.now + 1))
        if mirrored:
            self.moved(lambda x, y: (-x, y), self.within_it, 0, True)

    def hung(self, place):
        return self.HANGS.get((place.shows, self.mirrored), NOTHING)

    @classmethod
    def light(cls, _place, _mirrored):
        """What its lamp does to a color, where that is not `drawing.WARM`."""
        return None

    @staticmethod
    def others(windows, which):
        """The other windows, each with how far east of the one at `which` it is."""
        return [(place, place.at - windows[which].at) for n, place in enumerate(windows) if n != which]

    @classmethod
    def holes(cls, windows, which, mirrored):
        offs = [0, *(-off if mirrored else off for _other, off in cls.others(windows, which))]
        return [cls.hole(make.MIDDLE + off, 1) for off in offs]

    def moved(self, to, things, lamps, turned_over=False):
        """Puts every point (x, y) of these `things`, and the lamps from the one at `lamps` on, where `to(x, y)` says, x from the
        window's middle."""
        scene = self.scene

        def put(x, y, z):
            x, y = to(x - make.MIDDLE, y)
            return (x + make.MIDDLE, y, z)

        for key, (points, faces) in scene.parts.items():
            if key[0] in things:
                points[:] = [put(*point) for point in points]
                if turned_over:
                    faces[:] = [tuple(reversed(face)) for face in faces]
        scene.lamps[lamps:] = [(put(*at), power, size) for at, power, size in scene.lamps[lamps:]]

    def room(self):
        scene, place = self.scene, self.place
        self.unseen.update(range(1, scene.now + 1))  # the stone and the sashes
        begun, lamps = scene.now + 1, len(scene.lamps)
        self.furnish()
        first = scene.now + 1
        if place.wall == "west":  # who looks in there looks east, and has the room's front on the right
            self.moved(lambda x, y: (place.at - y, x - self.WEST + INSIDE), range(begun, first), lamps)
        elif place.wall == "east":
            self.moved(lambda x, y: (y - place.at, self.EAST - x + INSIDE), range(begun, first), lamps)
        else:
            self.moved(lambda x, y: (x - place.at, y), range(begun, first), lamps)
        self.at_the_window(self.hung(place))
        self.unseen.update(range(first, scene.now + 1))
        self.within_it.update(range(begun, scene.now + 1))

    def at_the_window(self, hung):
        """What is at a window of the room, inside."""
        if hung.curtains:
            self.curtains(hung)
        if hung.blind:
            self.blind_down(hung.blind, hung.cloth)
        if hung.sill and not self.TALL:
            first = self.scene.now + 1
            if hung.sill == "plant":
                self.plant(hung.sill_at, 9.5)
            else:
                self.cat(hung.sill_at, 9.0)
                fur = FURS[hung.sill]
                kit.recolored(self.scene, lambda c, kind: (fur if c == FURS["cat"] else c, kind), since=first)

    # ------------------------------------------------ shapes ---

    def box(self, x, y, z, color, cut=0.3, line=(3, 2), kind="solid"):
        """A box between two values of each of x, y and the height."""
        if line:
            self.scene.thing(*line)
        low, high = ((x[k], y[k], self.level + z[k]) for k in (0, 1))
        self.scene.box(low, high, color, cut, kind)

    def tube(self, path, radius, color, line=(2, 1), sides=10):
        self.scene.thing(*line)
        self.scene.tube([(x, y, self.level + z) for x, y, z in path], radius, color, sides)

    def turned(self, x, y, z, profile, color, line=(2, 1), kind="solid", squash=1.0):
        self.scene.thing(*line)
        self.scene.turned((x, y, self.level + z), profile, color, 24, kind=kind, squash=squash)

    def lamp(self, x, y, z, power, size=2.0):
        if self.on:
            self.scene.lamp((x, y, self.level + z), power, size)

    def glowing(self, x, y, z, profile, color):
        """The glass of a lamp, or its shade."""
        self.turned(x, y, z, profile, color if self.on else MILK, kind="glow" if self.on else "solid")

    # ------------------------------------------------ the shell ---

    def shell(self, walls, floor, door, trim="d9d2c2", hall=None):
        """Floor, three walls, ceiling, their skirting, and a doorway in the back wall from `door[0]` to `door[1]`. `hall` is the light in the hallway behind it; with none the door is shut. The wall with the window is the house's own, so where that
        is the west or the east one the front is a plain wall. Each wall is a thing of its own, so that a line
        runs where two of them meet, as one runs along the skirting."""
        scene, west, east, back = self.scene, self.WEST, self.EAST, self.BACK
        a, b = door
        high = 51.0
        near, top, floor_at = INSIDE - 0.7, self.level + CEILING, self.level - 1.0
        wall = self.place.wall
        if wall in ("west", "east"):
            scene.thing(3, 4)
            scene.box((west - 0.7, INSIDE - 1.0, floor_at), (east + 1, INSIDE, top), walls)
            scene.box((west, INSIDE, self.level), (east, INSIDE + 0.8, self.level + self.SKIRTING), trim, 0.2)
        for x in [x for x, side in ((west, "west"), (east, "east")) if side != wall]:
            scene.thing(3, 4)
            scene.box((x - (x < 0) * 1.0, near, floor_at), (x + (x > 0) * 1.0, back + 1, top), walls)
        scene.thing(3, 4)
        for p, q, low in ((west - 1, a, 0.0), (b, east + 1, 0.0), (a, b, high)):
            scene.box((p, back, floor_at if not low else self.level + low), (q, back + 3, top), walls)
        scene.thing(3, 2)
        self.unseen.add(scene.now)
        scene.box((west - 1, near, top), (east + 1, back + 3, top + 1), "e8e3d6")
        scene.thing(2, 4)
        self.floor = scene.now
        scene.box((west - 1, near, self.level - 2), (east + 1, back + 30, floor_at), WOOD_DARK)
        floor(west, east, INSIDE - 0.4, back, self.level)(scene)
        scene.thing(2, 4)
        for x in (west, east - 0.8):
            scene.box((x, near, self.level), (x + 0.8, back, self.level + self.SKIRTING), trim, 0.2)
        for p, q in ((west, a - 2.4), (b + 2.4, east)):
            scene.box((p, back - 0.8, self.level), (q, back, self.level + self.SKIRTING), trim, 0.2)
        scene.thing(3, 2)
        scene.frame(
            a - 2.4, b + 2.4, self.level, self.level + high + 2.4, back - 0.9, back + 3, (2.4, 2.4, 0, 2.4), trim
        )
        if hall is None:
            self.leaf_shut(a, b, high, trim)
            return
        # The hallway, across the house, and the leaf that stands open into the room.
        scene.thing(3, 2)
        paper, far, top = blend(walls, "5c5146", 0.75), back + 28, self.level + 60.0
        p, q = (west, east) if wall in ("west", "east") else (a - 30, b + 30)  # a house ends at its front
        scene.box((p, far, floor_at), (q, far + 1, top), paper)
        scene.box((p, back + 3, top), (q, far, top + 1), paper)
        for x in (p, q):
            scene.box((x, back + 3, floor_at), (x + 1, far, top), paper)
        boards(p, q, back, far, self.level)(scene)
        if wall == "west":  # there the leaf would stand before the window, so it opens into the hallway
            return
        self.box((a - 1.6, a), (back - (b - a), back - 0.4), (0.3, high - 0.3), trim)
        self.box((a - 0.0, a + 1.2), (back - (b - a) + 1.4, back - (b - a) + 2.6), (24, 25.2), BRASS, 0.3, (1, 1))
        if hall:
            self.lamp((a + b) / 2, back + 15, 56, hall)

    def leaf_shut(self, a, b, high, paint):
        """A door with four panels, shut."""
        scene, y = self.scene, self.BACK
        self.box((a, b), (y - 0.3, y + 3), (-0.6, 0.5), "a9a596", 0.1, (1, 1))
        scene.thing(2, 2)
        scene.box((a, y + 0.6, self.level + 0.4), (b, y + 2.4, self.level + high), blend(paint, "ffffff", 0.2))
        middle = (a + b) / 2
        for p, q in ((a + 2.4, middle - 1.0), (middle + 1.0, b - 2.4)):
            for low, top in ((4.0, 21.0), (25.0, high - 3.0)):
                scene.thing(1, 1)
                scene.raised(p, q, self.level + low, self.level + top, y + 0.6, 0.5, 0.8, blend(paint, "6d7673", 0.22))
        scene.thing(1, 1)
        scene.ball((b - 1.6, y - 0.4, self.level + 23.5), (0.8, 0.8, 0.8), BRASS, around=12, down=8)

    # ------------------------------------------------ what more than one room has ---

    def boarding(self, x0, x1, high, paint, cap):
        """Upright boards along the back wall from its skirting to the height `high`, and the rail that ends them."""
        y, n = self.BACK, max(1, round((x1 - x0) / 4.4))
        for k in range(n):
            a, b = (x0 + (x1 - x0) * j / n for j in (k, k + 1))
            self.box((a, b), (y - 0.5, y), (self.SKIRTING, high), paint, 0.15, (0, 1))
        self.box((x0, x1), (y - 1.3, y), (high, high + 1.6), cap, 0.3, (2, 2))

    def picture(self, x, z, frame, paper, *fields):
        """A framed picture on the back wall. Each of `fields` is a flat of color in it, as shares of its width and its
        height."""
        y, (x0, x1), (z0, z1) = self.BACK, x, z
        self.box(x, (y - 1.2, y - 0.2), z, frame, 0.3, (3, 2))
        self.box((x0 + 1.4, x1 - 1.4), (y - 1.35, y - 1.1), (z0 + 1.4, z1 - 1.4), paper, 0, (0, 1))
        wide, high = x1 - x0 - 2.8, z1 - z0 - 2.8
        for n, ((a, b), (c, d), color) in enumerate(fields):
            where = (x0 + 1.4 + a * wide, x0 + 1.4 + b * wide), (z0 + 1.4 + c * high, z0 + 1.4 + d * high)
            self.box(where[0], (y - 1.45 - 0.05 * n, y - 1.2), where[1], color, 0, (0, 0))

    def bookcase(self, x0, x1, rows, middle=None):
        """Shelves of books at the back wall."""
        back, colors = self.BACK, ("a4563f", "4f7d62", "3f5f86", "c79a45", "7a4f5c", "8a7a62", "d8ccaa")
        posts, high = (x0, x1) if middle is None else (x0, middle, x1), 1.6 + 9.6 * rows
        for x in posts:
            self.box((x - 0.5, x + 0.5), (back - 7.4, back), (0, high), WOOD_DARK, 0.1, (2, 1))
        for row in range(rows + 1):
            z = 1.6 + 9.6 * row
            self.box((x0, x1), (back - 7.4, back), (z - 1.0, z), WOOD_DARK, 0.1, (2, 1))
            x, k = x0 + 0.8, row * 3
            while row < rows and x < x1 - 3.0:
                wide, tall = 1.2 + 0.31 * (k * 7 % 4), 5.8 + 0.5 * (k * 5 % 5)
                if k % 11 != 10 and not (middle is not None and x < middle + 0.6 < x + wide + 0.6):
                    self.box((x, x + wide), (back - 6.4, back - 1), (z, z + tall), colors[k * 3 % 7], 0.1, (1, 1))
                x, k = x + wide + 0.12, k + 1

    def radiator(self):
        """Ribs of iron under the window."""
        if self.TALL:  # its foot stands where the iron would
            return
        for k in range(12):
            x = -12.0 + 2.05 * k
            self.box((x, x + 1.6), (6.8, 10.4), (2.6, 16.5), "cfcabb", 0.6, (1, 1))

    def stool(self):
        """The board under the window, inside."""
        half, z = self.WIDE / 2, self.z0 - self.level
        self.box((-half - 2, half + 2), (5.4, 8.6), (z - 1.2, z - 0.1), "d9d2c2", 0.3)

    def frosted(self):
        """The glass of the lower sash. It lets nearly all light through and gives little of the day back, so with no lamp
        behind it, it is a dim gray, and a picture's thing has one color: hence two."""
        half, middle = self.WIDE / 2 - 2.4, (self.z0 + self.z1) / 2 - self.level
        self.scene.thing(0, 0)
        self.unseen.add(self.scene.now)
        z = (self.z0 - self.level + 1.4, middle - 0.4)
        self.box((-half, half), (4.62, 4.8), z, "e2ebea" if self.on else "82929a", 0, None, "shade")

    def curtains(self, hung):
        """Curtains of cloth on their rod, before the opening's edges."""
        half, rod = self.WIDE / 2, self.z1 + 1.8
        foot = self.level + 2.0 if self.TALL else self.z0 - 4.0
        self.scene.thing(2, 1)
        self.scene.tube([(-half - 7.5, 9.6, rod), (half + 7.5, 9.6, rod)], 0.5, BRASS_DARK)
        for side in hung.sides:

            def cloth(u, v, side=side):
                """Hanging from the rod; a tied one is caught back at two thirds of its height."""
                pull = math.exp(-(((v - 0.66) / 0.2) ** 2)) if hung.how == "tied" else 0.0
                reach = (6.0 + hung.wide) * (1.0 - 0.62 * pull - (0.12 * v if hung.how == "tied" else 0.0))
                return (side * (half + 6.0 - reach * u), 9.6 + (1.1 - 0.5 * pull) * math.sin(TAU * u * 5.0 + side),
                        rod + (foot - rod) * v)  # fmt: skip

            self.scene.thing(3, 2)
            self.scene.sheet(60, 26, cloth, hung.curtains)

    def blind_down(self, share, color):
        """A blind pulled down over a `share` of the window, with a lath in its hem and a ring on a cord."""
        scene, half, z1, y = self.scene, self.WIDE / 2, self.z1, 7.0
        foot = z1 - (z1 - self.z0) * share

        def hanging(u, v):
            return (-half + 1.2 + (2 * half - 2.4) * u, y + 0.25 * math.sin(math.pi * v), z1 + 1.5 + (foot - z1 - 1.5) * v)

        scene.thing(2, 1)
        scene.sheet(12, 12, hanging, color, "shade", 0.1)
        scene.thing(2, 1)
        scene.box((-half + 1.0, y - 0.4, foot - 1.2), (half - 1.0, y + 0.4, foot + 0.1), blend(color, "5c4a36", 0.4), 0.15)
        scene.tube([(0, y - 0.1, foot - 1.0), (0, y - 0.1, foot - 4.0)], 0.2, "8a7f68", 6)

    def chair(self, x, y, turn, paint):
        """A wooden kitchen chair, 45 cm wide, whose sitter looks along `turn`, an angle from east."""
        scene, since = self.scene, len(self.scene.lines)
        self.box((x - 5.2, x + 5.2), (y - 5.4, y + 5.4), (10.6, 11.6), paint, 0.4)
        for a in (-4.4, 4.4):
            for b in (-4.6, 4.6):
                self.tube([(x + a, y + b, 0), (x + a * 0.94, y + b * 0.94, 10.8)], 0.55, paint, (1, 1), 8)
            self.tube([(x - 4.6, y + a, 11), (x - 6.0, y + a, 22)], 0.55, paint, (1, 1), 8)
        for b in (-2.2, 0.0, 2.2):
            self.tube([(x - 4.7, y + b, 11), (x - 5.8, y + b, 20.5)], 0.35, paint, (1, 1), 6)
        self.box((x - 6.6, x - 5.4), (y - 5.0, y + 5.0), (19.5, 22.5), paint, 0.3, (2, 1))
        kit.swung(scene, since, (x + scene.dx, y), turn)

    def table(self, x, y, high, wood, thick=1.2):
        """A table between two values of x and of y, on four legs."""
        for p in (x[0] + 1.6, x[1] - 1.6):
            for q in (y[0] + 1.6, y[1] - 1.6):
                self.box((p - 0.8, p + 0.8), (q - 0.8, q + 0.8), (0, high - thick), wood, 0.2, (2, 1))
        self.box((x[0] + 1, x[1] - 1), (y[0] + 1, y[1] - 1), (high - thick - 2.4, high - thick), wood, 0.1, (1, 1))
        self.box(x, y, (high - thick, high), blend(wood, "ffffff", 0.1), 0.3)

    def rug(self, x, y, field, border):
        self.box(x, y, (0.0, 0.35), border, 0.1, (2, 1))
        self.box((x[0] + 2.4, x[1] - 2.4), (y[0] + 2.4, y[1] - 2.4), (0.3, 0.42), field, 0, (1, 0))

    def ceiling_lamp(self, x, y, power, shade="f3e3b8"):
        """A globe of milk glass under the ceiling."""
        self.turned(x, y, CEILING - 2.6, [(1.6, 0), (3.0, 1.6), (3.0, 2.6)], BRASS_DARK)
        globe = [(4.2 * math.sin(math.pi * k / 10), -4.2 * math.cos(math.pi * k / 10)) for k in range(1, 10)]
        self.glowing(x, y, CEILING - 6.4, globe, shade)
        self.lamp(x, y, CEILING - 7.5, power, 4.0)


class Kitchen(Room):
    """A bay wide and 3.6 m deep. The sink is under the window, where the pipes come up, and the counter goes on along the
    east wall past the stove to the refrigerator; a small table for two stands at the west wall."""

    WINDOWS = (
        (Place("kitchen_table", -17.0),),
        (Place("kitchen_refrigerator", 75.0, "west"),),
        (Place("kitchen_stove", 46.0, "west"),),
    )
    HANGS = {
        ("kitchen_table", False): Hung("d9a05a", "tied", 8.0),
        ("kitchen_table", True): Hung(blind=0.34, box=GERANIUMS),
        ("kitchen_refrigerator", False): Hung(blind=0.14, cloth="d9a05a", box=YELLOW),
        ("kitchen_refrigerator", True): Hung("c9784a", wide=4.5, sill="plant", sill_at=6.5),
        ("kitchen_stove", False): Hung(blind=0.22, cloth="c8d6a8"),
        ("kitchen_stove", True): Hung("e6d9b8", "tied", 7.0, box=VIOLET),
    }
    TOP, FRONT, CUPBOARD, TILES = 22.5, 21.0, "8fa5a0", "86aaa2"

    def furnish(self):
        floor = lambda *where: tiles(*where, 7.75, ("d8d2c0", "8d9a94"))  # noqa: E731
        self.shell("d9d0b0", floor, (-28.0, -7.0), "e6e0cf", hall=0.0)
        west, east = self.WEST, self.EAST
        self.boarding(-4.6, east, 25.0, self.CUPBOARD, "e6e0cf")
        self.beside_the_door()
        self.counters()
        self.sink()
        # The stove, 60 cm wide, its hood, and the refrigerator behind it.
        self.box((14.6, east), (39.0, 54.0), (0, 22.6), ENAMEL, 0.4)
        self.box((14.0, 14.8), (40.4, 52.6), (3.0, 17.0), "f3efe4", 0.3, (2, 1))
        self.box((13.7, 14.2), (41.6, 51.4), (4.6, 13.4), "4a4d50", 0.2, (1, 1))
        self.tube([(13.2, 41.4, 15.4), (13.2, 51.6, 15.4)], 0.45, STEEL, (0, 0), 8)
        for y in (41.6, 44.6, 48.4, 51.4):  # the knobs over its door
            self.box((13.8, 14.6), (y - 0.6, y + 0.6), (18.8, 20.0), "b9bdb6", 0.2, (0, 0))
        self.box((15.6, east - 2), (40.0, 53.0), (22.6, 22.9), "55585a", 0.1, (1, 1))
        for x in (19.0, 26.0):
            for y in (43.2, 49.8):
                self.turned(x, y, 22.9, [(2.3, 0), (2.3, 0.5), (1.5, 0.5)], "3a3c3e", (1, 1))
        self.turned(26.0, 43.2, 23.4, [(2.2, 0), (2.8, 1.0), (2.6, 3.4), (1.2, 4.4), (0.5, 5.0)], "4f7fa0", (2, 1))
        self.pot(19.4, 48.6)
        self.hood(39.0, 54.0)
        self.box((12.6, east), (72.0, 90.0), (0.6, 41.0), "eeece4", 1.0)
        self.box((12.2, 12.7), (72.4, 89.6), (29.4, 30.4), "6f7476", 0, (1, 1))
        for y, z, color in ((82.0, 20.5, "7fa6c4"), (79.0, 23.5, "e0b84c")):  # notes on its door
            self.box((12.1, 12.5), (y, y + 3.4), (z, z + 4.2), color, 0, (0, 1))
        for low, high in ((17, 28), (32, 38)):
            self.tube([(11.6, 74.4, low), (11.6, 74.4, high)], 0.75, "5f6568", (1, 1), 8)
        # The table at the west wall, 60 by 80 cm, and its two chairs.
        self.table((west + 0.6, west + 16.4), (42.0, 62.0), 18.6, WOOD_LIGHT)
        self.laid(west, 18.6)
        self.turned(west + 6.0, 47.0, 18.6, [(1.0, 0), (1.5, 0.6), (1.4, 2.8), (1.1, 2.8)], "7f9cab", (1, 1))
        self.chair(west + 9.0, 34.0, math.pi / 2, WOOD)
        self.chair(west + 9.0, 70.0, -math.pi / 2, WOOD)
        self.ceiling_lamp(0.0, 50.0, 7.5)

    def pot(self, x, y):
        """A pot with its lid and two handles, on the stove."""
        z, paint = 23.4, "d08a3c"
        self.turned(x, y, z, [(3.3, 0), (3.6, 0.6), (3.6, 4.6), (3.8, 4.8)], paint, (3, 2))
        self.turned(x, y, z + 4.8, [(3.8, 0), (3.2, 0.9), (0.9, 1.6)], blend(paint, "ffffff", 0.15), (2, 1))
        self.turned(x, y, z + 6.3, [(0.8, 0), (0.9, 1.0), (0.3, 1.2)], "3a3c3e", (1, 1))
        for side in (-1, 1):
            self.tube([(x, y + side * 3.6, z + 3.4), (x, y + side * 5.0, z + 3.6)], 0.6, "3a3c3e", (1, 1), 8)

    def laid(self, west, top):
        """The cloth on the table, a bowl of fruit and the cup beside it."""
        x0, x1, y0, y1 = west + 1.6, west + 15.4, 43.0, 61.0
        self.box((x0, x1), (y0, y1), (top, top + 0.15), "eee8d8", 0, (2, 1))
        for i in range(6):
            for j in range(8):
                if (i + j) % 2:
                    a, b = x0 + 2.3 * i, y0 + 2.25 * j
                    self.box((a, a + 2.3), (b, b + 2.25), (top + 0.15, top + 0.2), "6f93b5", 0, None)
        x, y = west + 9.0, 53.0
        self.turned(x, y, top + 0.2, [(1.6, 0), (2.8, 0.9), (3.6, 2.6), (3.3, 2.6), (2.4, 1.4)], "3f6f86", (2, 2))
        for k, color in enumerate(("e09a3c", "9cb04a", "e09a3c", "d9b24a", "e09a3c")):
            a = TAU * k / 5
            self.scene.thing(1, 1)
            at = (x + 1.6 * math.cos(a), y + 1.6 * math.sin(a), self.level + top + 3.0 + 0.9 * (k == 4))
            self.scene.ball(at, (1.35, 1.35, 1.3), color, around=12, down=8)

    def beside_the_door(self):
        """The low cupboard between the door and the refrigerator, three tins on it, a calendar over it and a clock."""
        back = self.BACK
        self.box((-3.4, 10.6), (back - 10.0, back - 1.4), (1.6, 20.4), WOOD, 0.3)
        self.box((-4.0, 11.2), (back - 10.8, back - 1.4), (20.4, 21.6), WOOD_LIGHT, 0.3, (2, 1))
        for a in (-2.8, 3.9):
            self.box((a, a + 6.2), (back - 10.5, back - 10.0), (3.0, 19.4), blend(WOOD, "ffffff", 0.1), 0.2, (1, 1))
        for x, r, high in ((-0.6, 2.1, 7.4), (3.9, 1.8, 6.0), (7.8, 1.6, 4.8)):
            tin = [(r, 0), (r, high - 1.2), (r + 0.2, high - 1.2), (r + 0.2, high - 0.2), (0.5, high)]
            self.turned(x, back - 6.0, 21.6, tin, "f0ebdd", (2, 1))
        self.box((0.6, 8.6), (back - 0.5, back - 0.1), (30.0, 43.0), "f2efe6", 0, (2, 2))
        self.box((0.6, 8.6), (back - 0.6, back - 0.4), (36.6, 43.0), "6f93a0", 0, (0, 1))
        self.scene.thing(3, 2)
        self.scene.turned_out((3.6, back, self.level + 53.0), [(5.0, 0), (5.0, 1.4), (4.2, 1.6)], WOOD_DARK, 24)
        self.scene.thing(0, 0)
        self.scene.turned_out((3.6, back - 1.6, self.level + 53.0), [(4.2, 0), (4.2, 0.1)], "f2efe6", 24)

    def counters(self):
        east, west, top, front, paint = self.EAST, self.WEST, self.TOP, self.FRONT, self.CUPBOARD
        self.box((west, east), (INSIDE, front - 1), (2.4, 12), paint, 0)
        self.box((west, -9.5), (INSIDE, front - 1), (12, top - 1), paint, 0)
        self.box((9.5, east), (INSIDE, front - 1), (12, top - 1), paint, 0)
        self.box((west, east), (front - 1.2, front - 0.6), (2.4, top - 1), paint, 0)
        for k in range(4):  # the doors under it
            a = west + 1 + 11.2 * k
            self.box((a, a + 10.4), (front - 0.6, front), (3.2, top - 2), blend(paint, "ffffff", 0.12), 0.2, (1, 1))
        for y0, y1 in ((front - 1, 39.0), (54.0, 71.4)):  # along the east wall, before and after the stove
            self.box((east - 14.6, east), (y0, y1), (2.4, top - 1), paint, 0)
            self.box((east - 15.6, east), (y0, y1), (top - 1.2, top), "e2dbc8", 0.2, (2, 1))
            half = (y0 + y1) / 2
            for a, b in ((y0 + 1, half - 0.4), (half + 0.4, y1 - 1)):
                self.box((east - 15.2, east - 14.6), (a, b), (3.2, top - 2), blend(paint, "ffffff", 0.12), 0.2, (1, 1))
        for y0, y1 in ((12.0, 38.0), (55.0, 71.0)):  # the cupboards on the wall over it
            self.box((east - 8.2, east), (y0, y1), (36.0, 58.0), paint, 0.2)
            half = (y0 + y1) / 2
            for a, b in ((y0 + 0.5, half - 0.3), (half + 0.3, y1 - 0.5)):
                self.box((east - 8.8, east - 8.2), (a, b), (36.6, 57.4), blend(paint, "ffffff", 0.12), 0.2, (1, 1))
        for k in range(9):  # tiles on the wall between
            for z in (22.6, 27.0, 31.4):
                y = 21.5 + 5.6 * k
                self.box((east - 0.4, east), (y, y + 5.4), (z, z + 4.2), self.TILES, 0.1, (0, 1))

    def sink(self):
        """A steel basin, 64 by 40 cm, let into the counter, its tap behind it, and the dishes left to dry beside it."""
        west, east, top, front, stone = self.WEST, self.EAST, self.TOP, self.FRONT, "e2dbc8"
        x0, x1, y0, y1 = -8.0, 8.0, 9.2, 19.0
        self.scene.thing(3, 2)
        for x, y in (((west, x0), (INSIDE, front)), ((x1, east), (INSIDE, front)), ((x0, x1), (INSIDE, y0)),
                     ((x0, x1), (y1, front))):  # fmt: skip
            self.box(x, y, (top - 1.2, top), stone, 0, None)
        self.scene.thing(2, 1)
        for x, y, z in (((x0, x1), (y0, y1), (top - 6, top - 5.6)), ((x0 - 0.4, x0), (y0, y1), (top - 6, top + 0.2)),
                        ((x1, x1 + 0.4), (y0, y1), (top - 6, top + 0.2)), ((x0, x1), (y0 - 0.4, y0), (top - 6, top + 0.2)),
                        ((x0, x1), (y1, y1 + 0.4), (top - 6, top + 0.2))):  # fmt: skip
            self.box(x, y, z, STEEL, 0, None)
        self.turned(0, 14.0, top - 5.6, [(1.1, 0), (1.1, 0.1)], "55585a", (1, 1))
        self.turned(0, 7.6, top, [(1.0, 0), (0.8, 1.2), (0.5, 1.6)], STEEL, (1, 1))
        neck = [
            (0, 7.6 + 2.6 * (1 - math.cos(a)), top + 6.4 + 2.6 * math.sin(a))
            for a in (math.pi * k / 8 for k in range(9))
        ]
        self.tube([(0, 7.6, top + 1), *neck, (0, 12.8, top + 5.0)], 0.5, STEEL, (2, 1))
        for side in (-1, 1):
            self.tube(
                [(side * 2.6, 7.6, top), (side * 2.6, 7.6, top + 1.4), (side * 3.8, 8.0, top + 1.8)],
                0.4,
                STEEL,
                (1, 1),
                8,
            )
        self.box((10.4, 21.6), (9.0, 19.2), (top, top + 0.5), "b9bdb6", 0.1, (2, 1))  # the rack
        for k in range(4):
            x = 12.2 + 2.2 * k
            self.scene.thing(1, 1)
            self.scene.ball((x, 14.0, self.level + top + 3.8), (0.4, 3.4, 3.4), "eeeae0", around=18, down=12)
        self.turned(-10.6, 8.4, top, [(0.9, 0), (0.9, 3.2), (0.4, 3.8), (0.4, 4.6)], "9dbb8c", (1, 1))  # the soap

    def hood(self, y0, y1):
        x, scene = self.EAST, self.scene
        scene.thing(3, 2)
        ring = [(x - 12, y0, 42), (x, y0, 42), (x, y1, 42), (x - 12, y1, 42)]
        head = [(x - 6, y0 + 4, 50), (x, y0 + 4, 50), (x, y1 - 4, 50), (x - 6, y1 - 4, 50)]
        faces = [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
        scene.add([(p, q, self.level + z) for p, q, z in ring + head], faces, "7d8587")
        self.box((x - 6, x), (y0 + 4, y1 - 4), (50, CEILING), "7d8587", 0.1)


class Bathroom(Room):
    """A bay wide and 2.8 m deep: the tub along the west wall, the toilet and the sink on the east one with its mirror and
    the lamp over it. The lower sash has frosted glass."""

    BACK = 76.0
    WINDOWS = (
        (Place("bathroom_towels", 9.0),),
        (Place("bathroom_mirror", 50.0, "west"),),
        (Place("bathroom_shower", 31.0, "east"),),
    )
    HANGS = {
        ("bathroom_towels", True): Hung("d8c48e", "tied", 6.0),
        ("bathroom_mirror", True): Hung(blind=0.2, cloth="e6c98c"),
        ("bathroom_shower", True): Hung(blind=0.16, cloth="e9dcc0"),
    }

    @classmethod
    def light(cls, _place, _mirrored):
        return WHITE

    def furnish(self):
        floor = lambda *where: tiles(*where, 3.9, ("dfe2df", "c3cccb"))  # noqa: E731
        self.shell("9fb9bd", floor, (-26.0, -6.0), "e3e3de")
        west, east, back = self.WEST, self.EAST, self.BACK
        for z in range(5):  # white tiles all round, 1.3 m high, and the band of darker ones that ends them
            low = self.SKIRTING + 5.6 * z
            for x in (west, east - 0.3):
                for j in range(12):
                    y = INSIDE + 5.9 * j
                    self.box((x, x + 0.3), (y, min(y + 5.75, back)), (low, low + 5.45), "e9ecea", 0, (0, 1))
            for a, b in ((west, -28.4), *((-3.6 + 5.8 * k, min(2.05 + 5.8 * k, east)) for k in range(6))):
                self.box((a, b), (back - 0.3, back), (low, low + 5.45), "e9ecea", 0, (0, 1))
        band = (self.SKIRTING + 28.0, self.SKIRTING + 29.6)
        for x in (west, east - 0.6):
            self.box((x, x + 0.6), (INSIDE, back), band, "47656c", 0.1, (2, 1))
        for a, b in ((west, -28.4), (-3.6, east)):
            self.box((a, b), (back - 0.6, back), band, "47656c", 0.1, (2, 1))
        self.tub()
        self.toilet()
        self.basin()
        self.box((-11.0, 3.0), (26.0, 46.0), (0, 0.6), "8fb0b4", 0.2, (2, 1))  # the mat before the tub
        self.towels()

    def towels(self):
        """Two on their rail on the back wall, a step from the sink."""
        y = self.BACK - 2.6
        self.tube([(-0.6, self.BACK, 29), (-0.6, y, 29), (18.6, y, 29), (18.6, self.BACK, 29)], 0.45, STEEL)
        for (a, b), foot, color in (((0.8, 8.2), 11.0, "4f8088"), ((10.0, 17.4), 14.0, "c3ae88")):
            self.box((a, b), (y - 0.9, y - 0.35), (foot, 29.7), color, 0.3, (2, 2))
            self.box((a, b), (y + 0.35, y + 0.9), (foot + 4, 29.7), color, 0.3, (1, 1))
            self.box((a, b), (y - 0.9, y + 0.9), (29.2, 30.0), color, 0.3, None)

    def at_the_window(self, hung):
        self.frosted()
        super().at_the_window(hung)

    def tub(self):
        """Along the west wall. Where that has the window, the tub is at the front one, which has none then."""
        begun, lamps = self.scene.now + 1, len(self.scene.lamps)
        self.tub_at_the_wall()
        if self.place.wall == "west":
            things = range(begun, self.scene.now + 1)
            self.moved(lambda x, y: (INSIDE - y - self.WEST, x - self.WEST + INSIDE), things, lamps)

    def tub_at_the_wall(self):
        west, white, high = self.WEST, "eceeea", 14.0
        x0, x1, y0, y1 = west + 0.3, west + 18.3, 6.4, 48.0
        self.scene.thing(3, 2)
        for x, y, z in (((x0, x1), (y0, y1), (0, 3.4)), ((x0, x0 + 2), (y0, y1), (3.4, high)), ((x1 - 2, x1), (y0, y1), (3.4, high)),
                        ((x0, x1), (y0, y0 + 3), (3.4, high)), ((x0, x1), (y1 - 2.4, y1), (3.4, high))):  # fmt: skip
            self.box(x, y, z, white, 0.0, None)
        self.tube([(x0 + 8, y1 + 0.2, 20), (x0 + 8, y1 - 5, 20), (x0 + 8, y1 - 5, 18.6)], 0.6, STEEL)
        self.box((x0, x1), (y1, y1 + 1.4), (0, 48), "e9ecea", 0.1)  # the short wall its pipes are in
        self.tube([(x1 - 1, INSIDE, 48), (x1 - 1, y1 + 1, 48)], 0.55, "5b6a6d")
        # The curtain, drawn half along the tub to dry, in broad stripes, on the rings of its rod.
        long, stripes = 19.0, 7
        for k in range(stripes):

            def cloth(u, v, k=k):
                along = (k + u) / stripes
                return (x1 - 1 + 1.2 * math.sin(TAU * 6 * along), y1 - 0.6 - long * along, self.level + 46.4 - 38 * v)

            self.scene.thing(2, 2)
            self.scene.sheet(16, 12, cloth, ("3f98a0", "f1efe4")[k % 2])
            self.tube([(x1 - 1, y1 - 0.6 - long * (k + 0.5) / stripes, z) for z in (45.8, 48.8)], 0.4, STEEL, (1, 1), 6)

    def toilet(self):
        east, white = self.EAST, "eceeea"
        self.box((east - 5.6, east - 0.4), (17.0, 27.0), (12.0, 24.0), white, 0.6)
        self.turned(east - 11.4, 22.0, 0, [(3.2, 0), (2.8, 5), (4.4, 8.6), (4.7, 10)], white, (3, 2))
        self.turned(east - 11.4, 22.0, 10.0, [(4.9, 0), (4.9, 0.9), (4.2, 1.2)], "f4f5f2", (2, 1))
        self.box((east - 9, east - 5), (19, 25), (0, 10), white, 0.5)

    def basin(self):
        """The sink, its mirror with the lamp over it."""
        east, white = self.EAST, "eceeea"
        self.turned(east - 5.6, 50.0, 0, [(2.2, 0), (1.6, 6), (1.6, 17)], white, (3, 2))
        self.scene.thing(3, 2)
        self.box((east - 11.6, east - 0.4), (43.0, 57.0), (17.0, 21.4), white, 1.0, None)
        self.turned(east - 6.4, 50.0, 21.2, [(4.4, 0), (4.4, 0.3)], "c9d2d2", (1, 1))
        self.tube([(east - 1.6, 50, 21.4), (east - 1.6, 50, 24), (east - 4.4, 50, 24)], 0.45, STEEL, (1, 1))
        self.box((east - 1.2, east - 0.3), (43.0, 57.0), (29.0, 47.0), "b4d0d8", 0.2)
        self.scene.thing(0, 0)
        x = east - 1.25
        streaks = ((44.0, 49.0), (51.5, 53.5))  # the light it throws back
        for a, b in streaks:
            corners = [(x, a, 29.0), (x, b, 29.0), (x, b + 3.0, 46.0), (x, a + 3.0, 46.0)]
            self.scene.add([(p, q, self.level + z) for p, q, z in corners], [(0, 3, 2, 1)], "e9f5f3")
        self.scene.thing(2, 2)
        y0, y1, low, top = 42.0, 58.0, 28.6, 48.0
        for y, z in (((y0, y0 + 1.6), (low, top)), ((y1 - 1.6, y1), (low, top)), ((y0, y1), (top - 1.6, top))):
            self.box((east - 1.7, east - 0.3), y, z, WOOD, 0.2, None)
        self.box((east - 1.6, east - 0.2), (42.0, 58.0), (27.6, 28.6), STEEL, 0.2, (1, 1))
        self.turned(east - 2.6, 47.5, 28.6, [(0.8, 0), (0.9, 2.4)], "8fb0b4", (1, 1))
        self.box((east - 1.6, east - 0.3), (45.0, 55.0), (50.0, 52.4), STEEL, 0.2, (1, 1))
        color = "fbfaf0" if self.on else MILK
        self.box(
            (east - 3.6, east - 1.6), (45.4, 54.6), (50.2, 52.2), color, 0.5, (2, 1), "glow" if self.on else "solid"
        )
        self.lamp(east - 6.0, 50.0, 51.0, 7.0, 3.0)


class LivingRoom(Room):
    """Two bays wide and 4.1 m deep. The sofa stands at the west wall and looks across the room at the television on its
    chest at the east one; between them a rug and a low table. One home has the floor lamp on, another the television
    alone."""

    EAST, BACK = 95.0, 108.0
    WINDOWS = (
        (Place("living_shelves", 5.0), Place("living_doorway", 69.0)),
        (Place("living_lamp", -17.0, "back"), Place("living_books", 47.0, "back")),
    )
    HANGS = {
        ("living_shelves", False): Hung("b0694a", "tied", 7.0),
        ("living_doorway", False): Hung("b0694a", "tied", 7.0, sill="plant", sill_at=4.0),
        ("living_shelves", True): Hung("c9c1ae", wide=5.5),
        ("living_doorway", True): Hung("c9c1ae", wide=5.5, sill="gray cat", sill_at=4.0),
        ("living_lamp", False): Hung("c98a52", "tied", 6.0),
        ("living_books", False): Hung("c98a52", "tied", 6.0, sill="white cat"),
        ("living_lamp", True): Hung("7f9a78", "tied", 6.5, box=WHITE_ONES),
        ("living_books", True): Hung("7f9a78", "tied", 6.5, box=WHITE_ONES),
    }

    @classmethod
    def film(cls, place, mirrored):
        """Whether the television is on and no lamp, as it is in one home of the two."""
        return mirrored and place.wall == "front"

    @classmethod
    def light(cls, place, mirrored):
        return SCREEN if cls.film(place, mirrored) else None

    def furnish(self):
        film = self.film(self.place, self.mirrored)
        self.shell("b59a72", lambda *where: boards(*where), (62.0, 84.0), hall=0.0 if film else 7.0)
        west, east = self.WEST, self.EAST
        self.sofa()
        self.rug((-14.0, 46.0), (33.0, 83.0), "b0a894", "857b68")
        # The low table 45 cm before the sofa, 1.1 m by 55 cm.
        self.table((3.0, 17.0), (44.0, 71.0), 10.4, WOOD)
        self.box((5.0, 11.0), (50.0, 58.0), (10.4, 10.9), "b9b7a4", 0.1, (1, 1))
        self.turned(13.2, 63.0, 10.4, [(1.0, 0), (1.1, 2.4), (0.8, 2.4)], "d9d4c4", (1, 1))
        # The television, 1.1 m wide, on a chest at the east wall.
        self.box((east - 11, east - 0.6), (36.0, 78.0), (1.6, 13.0), WOOD, 0.4)
        for a in (37.0, 57.4):
            self.box((east - 11.5, east - 11), (a, a + 19.6), (3.0, 12.0), blend(WOOD, "ffffff", 0.08), 0.2, (1, 1))
        self.box((east - 7.4, east - 4.0), (50, 64), (13.0, 14.2), "2e3033", 0.3, (1, 1))
        self.box((east - 6.6, east - 5.2), (43.0, 71.0), (14.2, 30.6), "2e3033", 0.3)
        screen = "b4d2ea" if self.on and film else "2f363b"
        self.box(
            (east - 6.8, east - 6.5), (43.9, 70.1), (15.1, 29.8), screen, 0, (0, 0), "glow" if self.on and film else "solid"
        )
        for a in (49.0, 57.0, 65.0) if film else ():
            self.lamp(east - 10.0, a, 22.0, 10.0, 5.0)
        # Shelves at the back wall, a picture over the sofa, a floor lamp in the corner at its end.
        if self.place.wall == "back":  # that wall's things stand at the one opposite, the shelves beside the door
            self.bookcase(31.0, 59.0, 5, 45.0)
        else:
            self.bookcase(2.0, 34.0, 5, 18.0)
            self.picture((42.0, 55.0), (27.0, 44.0), WOOD_DARK, "ddd8c8", ((0.25, 0.75), (0.2, 0.8), "7d6a5c"))
        # A wide picture between them and the lamp, and a small one by the door.
        hills = ((0.0, 1.0), (0.0, 0.42), "5e7360"), ((0.35, 1.0), (0.42, 0.6), "7f9180")
        self.picture((-19.0, -1.0), (24.0, 41.0), WOOD_DARK, "d9d6c6", *hills)
        self.box((west, west + 0.9), (44.0, 70.0), (34.0, 50.0), WOOD_DARK, 0.2)
        self.box((west + 0.9, west + 1.1), (45.4, 68.6), (35.4, 48.6), "a9b7a8", 0, (0, 0))
        self.box((west + 0.9, west + 1.2), (45.4, 68.6), (35.4, 40.6), "6f8468", 0, (0, 0))
        x, y = west + 9, self.BACK + INSIDE - 97 if self.place.wall == "back" else 97.0
        self.turned(x, y, 0, [(4.4, 0), (4.2, 0.8), (0.7, 1.4), (0.5, 36)], BRASS_DARK)
        shade = [(6.0, 0), (4.0, 8.0)]
        if film:
            self.turned(x, y, 35, shade, "d9cdb0")
        else:
            self.glowing(x, y, 35, shade, "ffeebc")
            self.lamp(x, y, 39, 16.0, 3.0)

    def sofa(self):
        """Two meters and ten long, 88 cm deep, with two cushions to sit on."""
        west, blue = self.WEST + 0.8, "3d72a8"
        y0, y1, soft = 30.0, 84.0, blend(blue, "ffffff", 0.14)
        self.box((west, west + 21), (y0 + 1, y1 - 1), (2.0, 7.6), blend(blue, "000000", 0.15), 0.5)
        self.box((west, west + 6.4), (y0 + 1, y1 - 1), (7.0, 21.0), blue, 1.6)
        for a, b in ((y0, y0 + 5.4), (y1 - 5.4, y1)):
            self.box((west, west + 21.6), (a, b), (2.0, 15.4), blue, 1.5)
        middle = (y0 + y1) / 2
        for a, b in ((y0 + 5.6, middle - 0.1), (middle + 0.1, y1 - 5.6)):
            self.box((west + 6.0, west + 22.0), (a, b), (7.4, 11.2), soft, 1.2)
            self.box((west + 5.0, west + 9.0), (a + 0.6, b - 0.6), (11.0, 21.6), soft, 1.6)
        self.box((west + 8.6, west + 12.4), (y1 - 16.4, y1 - 6.6), (11.2, 20.0), "c2b48e", 1.6)

    def at_the_window(self, hung):
        self.radiator()
        self.stool()
        super().at_the_window(hung)


class Bedroom(Room):
    """Two bays wide and 3.6 m deep. The bed's head is at the east wall, a small table on either side of it, the far one with a lamp, the
    wardrobe stands opposite and a chest of drawers at the back wall. """

    WEST = -95.0
    WINDOWS = ((Place("bedroom_drawers", -46.6), Place("bedroom_bed", 17.4)),)
    HANGS = {
        ("bedroom_drawers", False): Hung("a87f9a", "tied", 7.0),
        ("bedroom_bed", False): Hung("a87f9a", "tied", 6.0),
        ("bedroom_drawers", True): Hung(blind=0.24, cloth="e6cf9c", box=YELLOW),
        ("bedroom_bed", True): Hung(blind=0.24, cloth="e6cf9c"),
    }

    def furnish(self):
        self.shell("bd8f7a", lambda *where: boards(*where), (-88.0, -67.0), hall=0.0)
        west, east, back = self.WEST, self.EAST, self.BACK
        self.rug((-34.0, 4.0), (26.0, 84.0), "b3a88f", "8c8370")
        self.bed()
        for y0, on in ((22.6, False), (75.4, True)):  # the two small tables
            self.box((east - 11, east - 0.6), (y0, y0 + 11), (1.6, 13.4), WOOD, 0.3)
            self.box((east - 11.5, east - 11), (y0 + 1, y0 + 10), (7.6, 12.4), blend(WOOD, "ffffff", 0.1), 0.2, (1, 1))
            x, y = east - 7.4, y0 + 5.5
            if not on:  # a book and an alarm clock on the one nearer to the window
                self.box((x - 3.0, x + 1.6), (y - 2.6, y + 1.4), (13.4, 14.4), "a4563f", 0.1, (1, 1))
                self.turned(x + 4.0, y + 2.6, 13.4, [(1.5, 0), (1.5, 2.6), (0.5, 3.0)], "8fa3a6", (1, 1))
                continue
            self.turned(x, y, 13.4, [(2.2, 0), (2.2, 0.8), (0.7, 1.4), (0.7, 8.4)], WOOD_DARK)
            shade = [(4.8, 0), (3.0, 5.0)]
            self.glowing(x, y, 21.0, shade, "ffd37c")
            self.lamp(x, y, 23.0, 16.0, 2.4)
        # The wardrobe, 1.6 m wide, and the chest of drawers.
        self.box((west + 0.6, west + 15), (24.0, 64.0), (2.0, 54.0), WOOD_LIGHT, 0.5)
        self.box((west + 0.6, west + 16), (23.4, 64.6), (54.0, 55.6), WOOD, 0.3)
        for a in (25.0, 44.4):
            self.box(
                (west + 15, west + 15.6), (a, a + 18.6), (4.0, 52.0), blend(WOOD_LIGHT, "ffffff", 0.12), 0.3, (1, 1)
            )
        self.box((-61, -29), (back - 12, back - 0.9), (1.6, 21.0), WOOD, 0.4)
        for z in (3.0, 9.0, 15.0):
            for a in (-60.0, -44.6):
                self.box((a, a + 14.6), (back - 12.5, back - 12), (z, z + 5.4), blend(WOOD, "ffffff", 0.1), 0.2, (1, 1))
                self.box((a + 6.3, a + 8.3), (back - 13.2, back - 12.5), (z + 2.2, z + 3.4), BRASS, 0.2, (0, 0))
        self.box((-55, -35), (back - 1.4, back - 0.4), (26, 50), WOOD_DARK, 0.3)
        self.box((-54, -36), (back - 1.6, back - 1.3), (27, 49), "cfdcdc", 0, (1, 1))
        # Behind the bed a low case of books, and a picture over it.
        self.bookcase(-16.0, -1.0, 2)
        shore = ((0.0, 1.0), (0.0, 0.3), "8a8f78"), ((0.0, 1.0), (0.3, 0.62), "5f7f8d")
        self.picture((-15.0, -2.0), (25.4, 41.0), WOOD_DARK, "dfdccd", *shore)

    def bed(self):
        """1.5 by 2 m, the blanket turned back below the pillows, a quilt over its foot."""
        east, (y0, y1), blue = self.EAST, (36.0, 73.0), "3f7d92"
        self.box((east - 2.6, east - 0.6), (y0 - 1, y1 + 1), (0, 27.0), WOOD, 0.6)
        self.box((east - 52, east - 2), (y0, y1), (3.0, 7.0), WOOD, 0.4)
        self.box((east - 51, east - 2.6), (y0 + 0.5, y1 - 0.5), (7.0, 13.0), "e6e1d4", 1.2)
        for a in (y0 + 2, y0 + 19.6):
            self.box((east - 13.6, east - 3.2), (a, a + 15.4), (12.4, 16.6), "9dbbd2", 1.9)
        self.box((east - 51.6, east - 20), (y0 - 0.4, y1 + 0.4), (5.4, 14.0), blue, 1.3)
        self.box((east - 21, east - 15.6), (y0 - 0.5, y1 + 0.5), (6.0, 14.5), "e9e5da", 1.2)
        self.box((east - 52.2, east - 36), (y0 - 0.9, y1 + 0.9), (4.6, 14.7), "c3b795", 1.2)

    def at_the_window(self, hung):
        self.radiator()
        self.stool()
        super().at_the_window(hung)


class TallBare(houses.TallWindow):
    """The other window of a room with tall ones."""

    def room(self):
        pass


class TallLivingRoom(LivingRoom, houses.TallWindow):
    """The same room, whose windows reach down to a foot from the floor."""

    TALL, BEFORE, SECOND = True, "balustrade", TallBare
    WINDOWS = LivingRoom.WINDOWS[:1]


class TallBedroom(Bedroom, houses.TallWindow):
    """The same room, whose windows reach down to a foot from the floor."""

    TALL, BEFORE, SECOND = True, "balustrade", TallBare
    WINDOWS = Bedroom.WINDOWS[:1]


ROOMS = {"kitchen": Kitchen, "bathroom": Bathroom, "living": LivingRoom, "bedroom": Bedroom}
TALL_ROOMS = (TallLivingRoom, TallBedroom)
