"""The lobby of her building as one model, true to her size, laid out as the escape has it.

A unit is 4 cm, one pixel across the picture. The room stands in its own frame, as the escape shows it: x runs along it
from the stairwell door on the left, y from the wall with the three passages to the wall on the street, z up from its floor.
The escape's plan (`src/interior/interior_map.gd`, `_build_lobby()`) says where everything is, one column 32 units wide; its two
tiles of floor are 64 rows of the picture, so the room is `DEEP` units deep.

- On the street's wall: the brown double door in column 6, the elevator in column 9, a round lamp in columns 4 and 8 and
  a window in every other column.
- Opposite: the open passages to the stairwells in columns 0 and 14 and to the basement's stairs in column 6, right
  across from the street door. The escape looks over this wall and never shows it. So what is on it beside the passages
  is this model's: the same plaster and base, and a round lamp on either side of the basement's passage.

`Lobby` builds it into a scene of `drawing.py`. It is whole with its ceiling; a picture that looks in from above leaves
`Lobby.over` and `Lobby.south` unseen. `HomeDoor` is her street door with this room behind it.

The shapes, the camera and the light are those of the fronts, run from their folders and changed in nothing.
"""

import random
import sys
from pathlib import Path

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path[1:1] = [
    str(HERE.parent / "azure-lynx-all-the-fronts-2026-12-19"),
    str(HERE.parent / "azure-lynx-one-shop-one-door-2026-12-15"),
]

import houses  # noqa: E402
from drawing import S, blend, up  # noqa: E402
from fronts import FLOOR  # noqa: E402
from kit import disc, slab  # noqa: E402

COLUMN, COLUMNS = 32.0, 15
LONG, DEEP, HIGH = COLUMN * COLUMNS, 64.0 / S, FLOOR - 4.0
STREET_DOOR, ELEVATOR, LAMPS = 6, 9, (4, 8)
WINDOWS = (0, 1, 2, 3, 5, 7, 10, 11, 12, 13, 14)
STAIRWELLS, BASEMENT = (0, 14), 6
PLASTER, CEILING = "c6c4b6", "d6d3c8"
WOOD, WOOD_LIGHT, WOOD_DARK = "5d4338", "765648", "3f2e29"
SLATE = ("838b9a", "8a909e", "7d8593", "878c98")  # the floor's stones, and what is between them
JOINT = "60646c"
# With the lamps off. The pipeline tints lamplight yellow and a room without a lamp blue, so stone that is gray under the lamps
# comes out blue without them: these are the same stone and plaster for the eye, and as dark as a room is in a blackout.
SLATE_UNLIT, JOINT_UNLIT = ("716d69", "76726d", "6b6764", "736f6a"), "575350"
PLASTER_UNLIT, CEILING_UNLIT = "a39b8d", "aba496"
STEEL, STEEL_LIGHT, STEEL_DARK = "7d8388", "989da0", "4c5259"
METAL, METAL_DARK = "8a7a5c", "5f5440"
GLASS, GLASS_NEAR, DEAD_GLASS = "eebd6c", "ffe3a8", "8e8a82"
NIGHT = "3b3a46"
RUNNER = ("40585c", "627572", "b3aa92")  # its cloth, the pattern woven into it and its fringe
RUNNER_UNLIT = ("3d4a47", "525d58", "837a6b")
BARE, STEP = 17.0, 14.0  # how much bare stone lies between it and the sill, and how far its bands are apart
BROWN = houses.HERS  # her street door, from inside too
BASE = 13.0  # how high the wooden base of the walls is
PASSAGE, PASSAGE_HIGH = 20.0, 50.0
STREET_HIGH = up(44)


def middle(column):
    return (column + 0.5) * COLUMN


class Lobby:
    """Builds the room into `scene`. With `street_door` the brown double door stands in its opening; her front has its
    own there. After it `within` has the numbers of the room's things, `ground` those of its floor, `over` those of its ceiling and `south` those of the
    wall with the passages and what lies behind it."""

    def __init__(self, scene, street_door=True, lit=True, seed=3):
        self.scene, self.lit, self.chance = scene, lit, random.Random(seed)
        self.stones, self.joint = (SLATE, JOINT) if lit else (SLATE_UNLIT, JOINT_UNLIT)
        self.plaster, self.ceiling = (PLASTER, CEILING) if lit else (PLASTER_UNLIT, CEILING_UNLIT)
        first = len(scene.lines)
        self.floor()
        self.runner()
        self.ground = range(first, len(scene.lines))
        self.ends()
        self.streets_wall(street_door)
        mark = len(scene.lines)
        self.passages_wall()
        self.south = range(mark, len(scene.lines))
        scene.thing(3, 2)
        scene.box((-2, -2, HIGH), (LONG + 2, DEEP + 1.4, HIGH + 1), self.ceiling)
        self.over = range(scene.now, scene.now + 1)
        self.within = range(first, len(scene.lines))

    # -------------------------------------------------------------- the shell ---

    def floor(self):
        """Gray stone tiles, as deep as wide on the screen, four to a column of the escape's plan, each with a tone of its
        own."""
        scene = self.scene
        scene.thing(2, 1)
        scene.box((0, 0, -2), (LONG, DEEP, -0.25), self.joint)
        wide, deep = COLUMN / 4, DEEP / 8
        for row in range(8):
            for n in range(4 * COLUMNS):
                stone, x, y = self.chance.choice(self.stones), n * wide, row * deep
                scene.box((x + 0.3, y + 0.45, -0.8), (x + wide - 0.3, y + deep - 0.45, 0.0), stone, 0.1)

    def runner(self):
        """A runner on the way from the street door to the basement's passage. It lies on the stones: woven bands run across
        it at even steps, and it ends in a hem with a fringe `BARE` units before the street door's sill."""
        scene, x, half = self.scene, middle(STREET_DOOR), 5.6
        cloth, band, thread = RUNNER if self.lit else RUNNER_UNLIT
        near, far = DEEP - BARE, 6.0
        scene.thing(1, 1)
        scene.box((x - half, far, 0.0), (x + half, near, 0.3), cloth, 0.1)
        scene.thing(0, 0)
        for y in (far + 1.2, near - 1.2):  # the hems
            scene.box((x - half, y - 1.2, 0.2), (x + half, y + 1.2, 0.36), band)
        y = near - STEP
        while y > far + 4.0:  # a band, and halfway to the next a row of three small diamonds
            scene.box((x - half, y - 1.0, 0.2), (x + half, y + 1.0, 0.34), band)
            for across in (-3.4, 0.0, 3.4):
                m, z = y + STEP / 2, 0.36
                points = [(x + across - 1.2, m, z), (x + across, m - 1.9, z), (x + across + 1.2, m, z), (x + across, m + 1.9, z)]
                scene.add(points, [(0, 1, 2, 3)], band)
            y -= STEP
        for end, way in ((near, 1), (far, -1)):
            for n in range(8):
                a = x - half + 0.35 + n * (2 * half - 0.7) / 7
                scene.tube([(a, end, 0.2), (a + 0.2, end + way * 2.6, 0.12)], 0.3, thread, 5)

    def ends(self):
        for x, side in ((0.0, 1), (LONG, -1)):
            self.scene.thing(3, 2)
            self.scene.box((x - 2 * side, -2, -2), (x, DEEP + 1.4, HIGH), self.plaster)
            self.scene.thing(2, 1)
            self.base_along(x, side)

    def base_along(self, x, side):
        """The base of a wall at one end of the room."""
        scene = self.scene
        scene.box((x, 0.0, 0.0), (x + side * 0.8, DEEP, BASE), WOOD)
        scene.box((x, 0.0, 0.0), (x + side * 1.3, DEEP, 2.4), WOOD_DARK, 0.2)
        scene.box((x, 0.0, BASE), (x + side * 1.6, DEEP, BASE + 1.4), WOOD_LIGHT, 0.3)

    def wall(self, y, into, holes):
        """A wall along the room at `y`, the room on its side `into` (1 north of it, -1 south), with `holes` (x0, x1, how
        high) that stand on the floor, and its base between them: a foot, boards, a rail."""
        scene = self.scene
        thick = 1.4
        a, b = sorted((y, y - into * thick))
        scene.thing(3, 2)
        x = 0.0
        for x0, x1, high in (*sorted(holes), (LONG, LONG, 0.0)):
            scene.box((x, a, -2.0), (x0, b, HIGH), self.plaster)
            if high:
                scene.box((x0, a, high), (x1, b, HIGH), self.plaster)
            x = x1
        x = 0.0
        for x0, x1, _high in (*sorted(holes), (LONG, LONG, 0.0)):
            if x0 - x > 1.0:
                scene.thing(2, 1)
                scene.box((x, y, 0.0), (x0, y + into * 0.8, BASE), WOOD)
                count = max(round((x0 - x) / 16.0), 1)
                for k in range(count):  # a flat raised in each stretch of it
                    c, d = x + (x0 - x) * k / count + 1.6, x + (x0 - x) * (k + 1) / count - 1.6
                    scene.box((c, y, 4.4), (d, y + into * 1.2, BASE - 1.8), blend(WOOD, WOOD_LIGHT, 0.35), 0.3)
                scene.box((x, y, 0.0), (x0, y + into * 1.4, 2.4), WOOD_DARK, 0.2)
                scene.thing(2, 1)
                scene.box((x, y, BASE), (x0, y + into * 1.7, BASE + 1.4), WOOD_LIGHT, 0.3)
            x = x1

    def casing(self, x0, x1, high, y, into, wide=2.2, color=WOOD):
        """The wood round an opening."""
        a, b = sorted((y - into * 1.4, y + into * 1.5))
        self.scene.thing(3, 2)
        self.scene.frame(x0 - wide, x1 + wide, 0.0, high + wide, a, b, (wide, wide, 0, wide), color, 0.3)
        self.scene.thing(2, 1)
        a, b = sorted((y, y + into * 2.4))
        self.scene.box((x0 - wide - 0.8, a, high + wide), (x1 + wide + 0.8, b, high + wide + 1.4), WOOD_LIGHT, 0.3)

    # -------------------------------------------------------------- the wall on the street ---

    def streets_wall(self, street_door):
        half = 16.0 if not street_door else 19.0
        door, lift = middle(STREET_DOOR), middle(ELEVATOR)
        high = houses.HouseDoor.OPEN if not street_door else STREET_HIGH - 2.0
        holes = [(door - half, door + half, high), (lift - 15.0, lift + 15.0, 53.0)]
        self.wall(DEEP, -1, holes)
        if street_door:
            self.street_door(door, half, high)
        self.elevator(lift)
        for column in WINDOWS:
            self.window(middle(column))
        for column in LAMPS:
            self.lamp(middle(column), DEEP, -1)

    def street_door(self, x, half, high):
        """The two brown leaves from inside, shut: two panels and a knob each."""
        scene, y = self.scene, DEEP
        self.casing(x - half, x + half, high, y, -1, 2.0, BROWN.paint)
        scene.box((x - half, y - 0.4, -2.0), (x + half, y + 3.0, 0.4), WOOD_DARK)  # the sill
        for side in (-1, 1):
            a, b = sorted((x + side * 0.15, x + side * half))
            scene.thing(3, 2)
            scene.box((a, y + 0.6, 0.3), (b, y + 2.4, high), BROWN.paint, 0.2)
            for c, d in ((4.0, 21.0), (26.0, high - 4.0)):
                scene.raised(a + 3.0, b - 3.0, c, d, y + 0.6, 0.7, 1.0, BROWN.panel)
            scene.thing(2, 1)
            scene.ball((x + side * 2.2, y - 0.6, 23.5), (1.1, 1.1, 1.1), "d4b26e", around=12, down=8)
        scene.thing(2, 1)
        scene.tube([(x, y + 0.4, 0.4), (x, y + 0.4, high - 0.3)], 0.5, blend(BROWN.paint, "ffffff", 0.12), 8)

    def elevator(self, x):
        """Two leaves of steel in a steel frame, a dial over them and the button beside."""
        scene, y, half, high = self.scene, DEEP, 15.0, 53.0
        scene.thing(3, 2)
        scene.frame(x - half, x + half, 0.0, high, y - 1.6, y + 1.4, (2.4, 2.4, 0, 2.4), STEEL, 0.3)
        for side in (-1, 1):
            a, b = sorted((x + side * 0.15, x + side * (half - 2.4)))
            scene.thing(2, 2)
            scene.box((a, y + 0.6, 0.4), (b, y + 1.6, high - 2.4), STEEL_DARK, 0.15)
            scene.raised(a + 1.6, b - 1.6, 4.0, high - 6.0, y + 0.6, 0.4, 0.7, blend(STEEL_DARK, STEEL, 0.3))
        scene.thing(2, 1)
        scene.box((x - half, y - 2.4, 0.0), (x + half, y + 1.4, 0.35), STEEL_LIGHT)
        scene.box((x - 5.0, y - 1.0, high + 2.0), (x + 5.0, y, high + 6.0), STEEL_DARK, 0.3)
        scene.box((x + half + 3.0, y - 0.8, 24.0), (x + half + 6.0, y, 30.0), STEEL_LIGHT, 0.2)
        scene.ball((x + half + 4.5, y - 0.8, 27.0), (0.8, 0.5, 0.8), WOOD_DARK, around=10, down=6)

    def window(self, x):
        """A window of four panes, the night or the street's gray behind it."""
        scene, y, half, z0, z1 = self.scene, DEEP, 10.0, 18.0, 44.0
        scene.thing(3, 2)
        scene.frame(x - half, x + half, z0, z1, y - 1.0, y, 1.8, WOOD, 0.2)
        scene.box((x - half + 1.0, y - 0.3, z0 + 1.0), (x + half - 1.0, y - 0.1, z1 - 1.0), NIGHT)
        scene.thing(1, 1)
        scene.box((x - 0.4, y - 0.8, z0 + 1.8), (x + 0.4, y - 0.3, z1 - 1.8), WOOD_LIGHT)
        m = (z0 + z1) / 2
        scene.box((x - half + 1.8, y - 0.8, m - 0.4), (x + half - 1.8, y - 0.3, m + 0.4), WOOD_LIGHT)
        scene.thing(3, 2)
        scene.box((x - half - 1.0, y - 2.6, z0 - 1.6), (x + half + 1.0, y, z0), blend(self.plaster, "ffffff", 0.25), 0.3)

    def lamp(self, x, y, into, z=39.0, r=4.0, power=3.0):
        """A round lamp on the wall: a plate, an arm, a globe of milk glass under a cap."""
        scene, out = self.scene, y + into * 6.0
        scene.thing(3, 2)
        a, b = sorted((y, y + into * 0.8))
        scene.box((x - 1.8, a, z - 5.0), (x + 1.8, b, z + 5.0), METAL, 0.4)
        scene.tube([(x, y, z + r + 1.6), (x, y + into * 3.0, z + r + 2.6), (x, out, z + r + 1.4)], 0.55, METAL_DARK, 8)
        scene.turned((x, out, z + r * 0.72), [(r * 0.8, 0), (r * 0.8, 0.7), (1.0, 2.0), (0.6, 2.6)], METAL, 20)
        scene.thing(3, 2)
        if not self.lit:
            scene.ball((x, out, z), (r,) * 3, DEAD_GLASS, around=28, down=18)
            return
        scene.ball((x, out, z), (r,) * 3, GLASS, kind="glow", around=28, down=18)
        scene.ball((x, out + into * r * 0.45, z + r * 0.2), (r * 0.78,) * 3, GLASS_NEAR, kind="glow", around=28, down=18)
        scene.lamp((x, out, z), power, 2.0)

    # -------------------------------------------------------------- the wall across from it ---

    def passages_wall(self):
        half = PASSAGE / 2
        spots = [middle(c) for c in (STAIRWELLS[0], BASEMENT, STAIRWELLS[1])]
        self.wall(0.0, 1, [(x - half, x + half, PASSAGE_HIGH) for x in spots])
        for x in spots:
            self.casing(x - half, x + half, PASSAGE_HIGH, 0.0, 1)
            self.behind(x, down=x == middle(BASEMENT))
        for side in (-1, 1):
            self.lamp(middle(BASEMENT) + side * 18.5, 0.0, 1, power=5.0)

    def behind(self, x, down):
        """What lies behind a passage: a landing between plastered walls, and for the basement its stairs, down and
        away, with a rail."""
        scene, half, landing, far = self.scene, PASSAGE / 2, 14.0, 62.0 if down else 34.0
        bottom, high = -44.0 if down else -2.0, PASSAGE_HIGH + 6.0
        scene.thing(3, 2)
        for side in (-1, 1):
            a, b = sorted((x + side * half, x + side * (half + 1.2)))
            scene.box((a, -far, bottom), (b, -1.4, high), self.plaster)
        scene.box((x - half, -far - 1.2, bottom), (x + half, -far, high), self.plaster)
        scene.box((x - half, -far, high), (x + half, -1.4, high + 1.0), self.ceiling)
        scene.thing(2, 1)
        scene.box((x - half, -(landing if down else far), -2.0), (x + half, 0.0, -0.05), self.stones[2])
        if not down:
            return
        for n in range(8):
            y, z = -landing - 6.0 * n, -4.6 * (n + 1)
            scene.thing(2, 1)
            scene.box((x - half, y - 6.0, z - 3.0), (x + half, y, z), self.stones[n % 2], 0.2)
        scene.thing(2, 1)
        side = x + half - 1.8
        scene.tube([(side, -3.0, 22.0), (side, -landing, 22.0), (side, -far + 1.0, -14.0)], 0.7, WOOD_LIGHT, 10)


def set_down(scene, lobby, lamps_before, at):
    """Turns a lobby built at its own origin half round, so that its street door faces south as her front does, and sets it
    down with the middle of that door's foot, on the street wall's inside, at `at`."""
    x0, y0, z0 = at
    door = middle(STREET_DOOR)

    def there(p):
        return (x0 + door - p[0], y0 + DEEP - p[1], z0 + p[2])

    for key, (points, _faces) in scene.parts.items():
        if key[0] in lobby.within:
            points[:] = [there(p) for p in points]
    for k in range(lamps_before, len(scene.lamps)):
        place, *how = scene.lamps[k]
        scene.lamps[k] = (there(place), *how)


class HomeDoor(houses.HomeDoor):
    """Her street door, in every state, with the lobby behind it in place of a private house's hall."""

    LIT = True
    INSIDE = 6.6  # where the street wall's inside is

    def hall(self):
        scene, dx = self.scene, self.scene.dx
        scene.dx, lamps = 0.0, len(scene.lamps)
        self.lobby = Lobby(scene, street_door=False, lit=self.LIT)
        set_down(scene, self.lobby, lamps, (dx, self.INSIDE, self.LEVEL))
        scene.dx = dx
        scene.thing(3, 1)  # the plaster beside the leaves, and the stone they shut on
        for side in (-1, 1):
            a, b = sorted((side * 16.0, side * 17.0))
            scene.box((a, self.DEEP + 1.5, 0), (b, self.INSIDE, self.OPEN), self.lobby.plaster)
        scene.box((-16.0, self.DEEP - 1.0, 0.0), (16.0, self.INSIDE, self.LEVEL), self.lobby.joint)
        self.lobby.within = range(self.lobby.within.start, scene.now + 1)

    def leaves(self):
        """The leaves, and on a sealed door that stands open what is left of the raid's seal: seen from the street the turned
        leaves show hardly more than their edges, so the paper on them would not be seen."""
        super().leaves()
        if not (self.opened and self.sealed):
            return
        scene = self.scene
        for z, turn in ((self.LEVEL + 33.3, 0.05), (self.LEVEL + 52.3, -0.08)):  # the cut strips hang from the frame
            scene.thing(2, 1)
            torn = [(0.4, 1.6), (-3.6, 1.3), (-4.4, -4.6), (-3.0, -6.6), (-1.9, -4.9), (-0.4, -5.6), (0.4, -1.6)]
            slab(scene, (15.2, 1.6, z), torn, 0.15, houses.PAPER, turn)
            scene.thing(0, 0)
            slab(scene, (13.2, 1.4, z - 1.6), disc(1.3, 12), 0.1, houses.STAMP)
        scene.thing(2, 1)  # the notice has come off its leaf along one side and stands away from it
        z = self.LEVEL + 41.5
        flap = [(-3.0, 7.4), (2.4, 6.0), (2.8, -5.4), (1.0, -7.2), (-3.0, -6.0)]
        slab(scene, (-9.6, 9.0, z), flap, 0.18, houses.PAPER)
        scene.thing(0, 0)
        slab(scene, (-9.6, 8.7, z), [(-2.4, 4.4), (1.9, 3.4), (1.9, 5.0), (-2.4, 6.1)], 0.08, houses.PRINT)
        for row in (1.6, -0.6):
            slab(scene, (-9.6, 8.7, z), [(-2.4, row), (1.6, row - 0.7), (1.6, row), (-2.4, row + 0.7)], 0.06, "8a857a")
        slab(scene, (-8.9, 8.7, z - 3.8), disc(1.5, 12), 0.1, houses.STAMP)
