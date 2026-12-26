"""The escape's basement as one model, looked into from the south: seven columns by fourteen rows of the building's plan
(`InteriorMap._build_basement()`), its three stretches, the two passages between them, the stair she comes down and the exit.

x is the plan's, a column being 32 units wide. `at(row)` is the depth at which the floor shows at a row of pixels of the
plan, counted from the wall with the exit; the floor is at z 0. So she stands in the picture where she stands in the plan.

- What stands is every wall that faces the eye, `HIGH` units of it; every other wall is cut low, so that no ground she can
  walk on is hidden.
- The exit is as the player drew it: up a few steps, in a recess behind the wall, its sign over it.
- Along the walls runs the building's steam pipe. Where it goes down into the floor there is a grate over its trench.
"""

import itertools
import math
import random
import sys
from pathlib import Path

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path.insert(1, str(HERE.parent / "curly-walrus-escape-hallways-and-stairwell-2026-12-24"))

import inside  # noqa: E402  isort: skip  (it adds the folders of the shapes)
import lobby  # noqa: E402
from drawing import C, S, blend  # noqa: E402
from inside import CUT, CUT_TOP, IRON, IRON_LIGHT, THICK, Light  # noqa: E402
from mathutils import Euler, Vector  # noqa: E402

TILE = 32.0
HIGH, LOW, DADO = 80.0, 6.0, 30.0
WIDE, ROWS = 7 * TILE, 14 * TILE
# The floor, in tiles: column, row, how many of each. The stair and the door behind it are not in it.
STRETCHES = ((0, 10, 5, 2), (4, 8, 1, 2), (2, 6, 5, 1), (2, 7, 1, 1), (4, 7, 3, 1), (2, 2, 1, 4), (0, 0, 5, 2))
VENTS = ((144.0, 304.0), (112.0, 208.0), (80.0, 112.0))
PUDDLE, DEBRIS = (112.0, 367.0), (176.0, 240.0)
RECESS = (32.0, 64.0)
STEPS, RISE, RUN = 2, 6.0, 9.0  # the steps up to the exit
SILL = STEPS * RISE
DOOR_Y = STEPS * RUN + 13.0  # how far behind the wall the exit is
OVER_EXIT = SILL + 97.0
FLIGHT, LANDING = 8, 40.0  # the steps down from the lobby, and how high they start

BRICK = ("8d5a48", "96634f", "7f5042", "885444")
MORTAR, PAINT, PAINT_MORTAR = "6a5850", ("566068", "5b656d", "525b63"), "434c53"
PAINT_LINE = "3a4249"
CONCRETE, JOINT = ("83857f", "888a84", "7e807b", "858680"), "55575a"
BARE, WET, DUST = "91918a", "6a6a67", "979286"
WATER = "3a5464"
WRAP, WRAP_BAND = "b9b2a0", "8d8778"
COPPER, STEEL, RED = "9a6a4a", "8d9296", "a83c2e"
SIGN, LETTERS = "1f8f4e", "f4fff2"
BULB = "fff3cf"


def at(row):
    return -row / S


def cells():
    return {(c + i, r + j) for c, r, wide, high in STRETCHES for i in range(wide) for j in range(high)}


class Basement:
    """Builds it into `scene`. `unseen` are the numbers of what stands between it and the eye."""

    def __init__(self, scene, seed=5):
        self.scene, self.chance = scene, random.Random(seed)
        self.floor()
        self.wear()
        self.walls()
        self.low_walls()
        self.exit()
        self.stair()
        self.pipes()
        for x, row in VENTS:
            self.grate(x, row)
        self.puddle()
        self.debris()
        self.panel(35.0, at(320))
        self.standpipe(124.0, 0.0)
        for x, y in self.lamp_places():
            self.battery_lamp(x, y)
        mark = scene.now
        self.above()
        self.unseen = frozenset(range(mark + 1, scene.now + 1))

    def canvas(self):
        """What a render needs: the picture's left edge, its foot and its size. Its upper left corner is (-9, -118) of the plan."""
        west, top, foot = -9, 118, -484
        return west, foot, (round(WIDE) + 18, top - foot)

    @staticmethod
    def lamp_places():
        return ((110.0, at(320)), (140.0, at(192)), (92.0, 0.0))

    def lights(self):
        lamps = [((x, y - 9.0, 62.0), 5.0, 2.0) for x, y in self.lamp_places()]
        lamps += [((48.0, DOOR_Y - 13.0, OVER_EXIT - 8.0), 2.6, 2.0)]
        lamps += [((80.0, at(470), LANDING + 50.0), 1.6, 3.0)]  # what comes down from the lobby
        green = [((48.0, DOOR_Y - 9.0, SILL + 80.0), 3.4, 3.0), ((48.0, -8.0, 40.0), 1.2, 6.0)]
        return {"lamps": Light(lamps, sky=0.0), "exit": Light(green)}

    # ------------------------------------------------------------- the floor ---

    def floor(self):
        """Concrete, poured in fields a tile wide, with the joints between them."""
        scene = self.scene
        scene.thing(1, 1)
        for c, r, wide, high in STRETCHES:
            scene.box((c * TILE, at((r + high) * TILE), -2.0), ((c + wide) * TILE, at(r * TILE), -0.3), JOINT)
        for c, r in sorted(cells()):
            scene.thing(0, 0)
            tone = CONCRETE[(c * 3 + r * 5 + c * r) % 4]
            scene.box(
                (c * TILE + 0.3, at((r + 1) * TILE) + 0.45, -1.0),
                ((c + 1) * TILE - 0.3, at(r * TILE) - 0.45, 0.0),
                tone,
            )

    def blot(self, x, row, wide, high, color, z, seed, ragged=0.22, kind="solid"):
        """A flat patch with an uneven edge, `wide` and `high` pixels from its middle."""
        chance, count = random.Random(seed), 40
        waves = [(k, chance.uniform(0.3, 1.0) * ragged / k**0.6, chance.uniform(0, 6.28)) for k in (2, 3, 5, 7)]
        ring = []
        for n in range(count):
            a = math.tau * n / count
            r = 1.0 + sum(size * math.sin(k * a + off) for k, size, off in waves)
            ring.append((x + math.cos(a) * r * wide, at(row - math.sin(a) * r * high), z))
        self.scene.add(ring, [tuple(range(count))], color, kind=kind)

    def ribbon(self, line, wide, color, z, chance, ragged=1.0):
        """A band along the points (x, row) of `line`, `wide` pixels to either side, its edges uneven."""
        edges, off = [[], []], [chance.uniform(0, 6.28) for _ in range(6)]
        for n, (x, row) in enumerate(line):
            (a, p), (b, q) = line[max(n - 1, 0)], line[min(n + 1, len(line) - 1)]
            long = math.dist((a, p), (b, q)) or 1.0
            for side in (0, 1):
                waves = (
                    1.6 * math.sin(n * 0.31 + off[side])
                    + 1.2 * math.sin(n * 0.83 + off[2 + side])
                    + 0.7 * math.sin(n * 1.9 + off[4 + side])
                )
                away = (wide + ragged * waves) * (1 if side else -1)
                edges[side].append((x - (q - p) / long * away, at(row + (b - a) / long * away), z))
        n = len(line)
        self.scene.add(edges[0] + edges[1], [(k, k + 1, n + k + 1, n + k) for k in range(n - 1)], color)

    def wear(self):
        """The gray paint is worn off along the way everybody walks, and the concrete is cracked."""
        scene, chance = self.scene, random.Random(8)
        scene.thing(0, 0)
        way = [
            (80, 384),
            (84, 366),
            (104, 350),
            (136, 336),
            (144, 318),
            (144, 262),
            (138, 236),
            (122, 209),
            (92, 209),
            (80, 190),
            (80, 70),
            (68, 42),
            (48, 20),
            (48, 0),
        ]
        line = [
            (a + (b - a) * t / 12, p + (q - p) * t / 12)
            for (a, p), (b, q) in itertools.pairwise(way)
            for t in range(12)
        ]
        for _ in range(8):  # the corners of the way are walked round
            line = [
                line[0],
                *(
                    tuple((u + 2 * v + w) / 4 for u, v, w in zip(*three, strict=True))
                    for three in zip(line, line[1:], line[2:], strict=False)
                ),
                line[-1],
            ]
        self.ribbon(line, 9.5, blend(BARE, CONCRETE[0], 0.5), 0.03, chance)
        self.ribbon(line, 6.0, BARE, 0.05, chance)
        damp = blend(CONCRETE[0], WET, 0.55)  # damp has come up along the walls
        for n, (x, row, wide, high) in enumerate(
            (
                (10, 326, 13, 5),
                (60, 324, 17, 4),
                (20, 378, 16, 5),
                (152, 376, 9, 6),
                (74, 246, 8, 9),
                (214, 200, 8, 8),
                (150, 197, 16, 4),
                (212, 250, 9, 5),
                (70, 100, 5, 14),
                (92, 160, 4, 15),
                (12, 8, 11, 6),
                (150, 58, 9, 6),
                (100, 5, 18, 4),
            )
        ):
            scene.thing(0, 0)
            self.blot(x, row, wide, high, damp, 0.02 + n * 0.0005, 90 + n, 0.35)
        for path in (
            [(8, 336), (17, 341), (24, 339), (33, 347), (45, 350), (52, 358)],
            [(33, 347), (36, 356), (31, 365)],
            [(222, 212), (210, 216), (203, 213), (192, 219), (187, 227)],
            [(128, 44), (118, 40), (112, 45), (101, 43), (96, 51), (99, 60)],
            [(65, 150), (73, 153), (79, 150), (90, 156)],
            [(158, 268), (150, 272), (146, 270), (137, 276)],
        ):
            scene.thing(0, 0)
            radii = [0.62 * (1 - 0.7 * k / (len(path) - 1)) for k in range(len(path))]
            scene.tube([(x, at(row), 0.0) for x, row in path], radii, "4b4d50", 5)

    # ------------------------------------------------------------- the walls ---

    def walls(self):
        self.wall(0.0, 128.0, at(320), HIGH)
        self.wall(96.0, 224.0, at(192), HIGH, hole=(186.0, 41.0, 15.0, 15.5))
        self.wall(0.0, RECESS[0], 0.0, HIGH)
        self.wall(RECESS[1], 160.0, 0.0, HIGH)

    def wall(self, x0, x1, y, high, low=0.0, hole=None, painted=True):
        """A brick wall whose face is at `y`: up to a man's chest under dark enamel, which has come off here and there; over
        it the bare brick. Shelling has knocked a `hole` (x, z, half as wide, half as high) into it."""
        scene, long, course = self.scene, 64.0 / 9.0, 3.2 / C
        scene.thing(3, 2)
        seed = round(x0 * 7 + y)
        chance = random.Random(seed)
        dado = DADO if painted else -1.0
        n, z = 0, low
        while z < high - 0.1:
            top = min(z + course, high)
            gone = None
            if hole:
                x, mid, wide, up = hole
                off = (z + course / 2 - mid) / up
                if abs(off) < 1:
                    half = wide * math.sqrt(1 - off * off)
                    gone = x - half + chance.uniform(-2.5, 2.5), x + half + chance.uniform(-2.5, 2.5)
            enamel = z < dado
            for a, b in ((x0, gone[0]), (gone[1], x1)) if gone else ((x0, x1),):
                scene.box((a, y, z), (b, y + THICK, top), PAINT_MORTAR if enamel else MORTAR)
            k = math.floor(x0 / long)
            while (left := (k - (0.5 if n % 2 else 0.0)) * long) < x1:
                a, b = max(left, x0), min(left + long - 0.7, x1)
                k += 1
                if b - a < 0.6 or (gone and a < gone[1] and b > gone[0]):
                    continue
                roll = chance.random()
                bare = not enamel or roll < 0.05 or (z > dado - 2.5 * course and roll < 0.22)
                tone = chance.choice(BRICK if bare else PAINT)
                proud = 0.45 if bare == (not enamel) else 0.3
                scene.box((a, y - proud, z), (b, y + 0.6, top - 0.7), tone, 0.12)
            z, n = top, n + 1
        scene.box((x0, y + THICK - 0.2, low), (x1, y + THICK, high), "2c2424")
        if hole:  # the broken stones of the wall's inner half, in its shade
            x, mid, wide, up = hole
            for k in range(15):
                a, b = x + chance.uniform(-0.95, 0.95) * wide, mid - up * 0.9 + up * 1.1 * chance.random() ** 1.6
                size = Vector((chance.uniform(2.0, 3.6), 2.0, chance.uniform(1.2, 2.0)))
                scene.thing(1, 1)
                turn = Euler((0.0, chance.uniform(-0.5, 0.5), 0.0)).to_matrix()
                corners = [
                    Vector((a, y + 5.4, b)) + turn @ Vector((size.x * i, size.y * j, size.z * k))
                    for k in (-1, 1)
                    for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))
                ]
                scene.add(
                    corners,
                    [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)],
                    blend(chance.choice(BRICK), "2c2424", 0.45),
                )
        inside.cut_block(scene, (x0, y, high), (x1, y + THICK, high + 0.6))

    def low_walls(self):
        """Every wall but those that face the eye, cut low."""
        there = cells() | {(2, 12), (2, 13)}
        scene = self.scene

        def cut(x0, r0, x1, r1, more=(0.0, 0.0)):
            """From the pixels (x0, r0) to (x1, r1) of the plan, `more` units beyond them at the back and in front."""
            inside.cut_block(scene, (x0, at(r1) - more[1], -2.0), (x1, at(r0) + more[0], LOW))

        for c, r in sorted(there):
            if r >= 12:
                continue
            x, row = c * TILE, r * TILE
            for side in (-1, 1):
                if (c + side, r) not in there:
                    a = x - THICK if side < 0 else x + TILE
                    cut(a, row, a + THICK, row + TILE)
            if (c, r + 1) not in there:
                cut(x, row + TILE, x + TILE, row + TILE, (0.0, THICK))
        for c, r in itertools.product(range(-1, 8), range(-1, 13)):  # the corners
            here = (c, r) not in there
            for side in (-1, 1):
                if (
                    here
                    and (c + side, r) not in there
                    and (c, r - 1) not in there
                    and (c + side, r - 1) in there
                    and r < 13
                ):
                    x = (c + 1) * TILE - THICK if side > 0 else c * TILE
                    cut(x, r * TILE, x + THICK, r * TILE, (0.0, THICK))
        inside.cut_block(
            scene, (96.0, at(256) - THICK, -2.0), (128.0, at(224), LOW)
        )  # the pier that makes the narrow place
        for j, i in itertools.product(range(7), range(-1, 5)):  # it is of brick, as one sees where it is cut
            a, b = 96.0 + 7.6 * i + (3.8 if j % 2 else 0.0), at(228 + 4.4 * j)
            west, east = max(a, 100.0), min(a + 7.0, 124.0)
            scene.thing(0, 0)
            if east - west > 1.0:
                scene.box(
                    (west, b - 5.6, LOW - 0.2),
                    (east, b, LOW + 0.1),
                    blend(CUT_TOP, BRICK[(i + 2 * j) % 4], 0.45),
                    kind="cut",
                )

    def above(self):
        """What one does not see and the light meets: the walls over the cut, and the ceiling."""
        scene, there = self.scene, cells()
        scene.thing(0, 0)
        for c, r in sorted(there):
            x, row = c * TILE, r * TILE
            scene.box((x, at(row + TILE), HIGH), (x + TILE, at(row), HIGH + 1), MORTAR)
            for side in (-1, 1):
                if (c + side, r) not in there:
                    a = x - 3.0 if side < 0 else x + TILE
                    scene.box((a, at(row + TILE), LOW + 0.8), (a + 3.0, at(row), HIGH), MORTAR)
            if (c, r + 1) not in there and (c, r + 1) != (2, 12):
                scene.box((x, at(row + TILE) - 3.0, LOW + 0.8), (x + TILE, at(row + TILE), HIGH), MORTAR)

    # ------------------------------------------------------------- the ways in and out ---

    def exit(self):
        """The way out: two steps up between the walls of the recess, a door of steel, and the lit sign over it."""
        scene, (x0, x1) = self.scene, RECESS
        for a, b in ((x0 - THICK, x0), (x1, x1 + THICK)):
            inside.cut_block(scene, (a, 0.05, -2.0), (b, DOOR_Y + THICK, OVER_EXIT))
        self.wall(x0, x1, DOOR_Y, OVER_EXIT, low=SILL, painted=False)
        for k in range(STEPS):
            scene.thing(2, 2)
            y = k * RUN
            scene.box((x0, y, -1.0), (x1, DOOR_Y, (k + 1) * RISE), "a3a39a", 0.3)
            scene.thing(0, 0)  # the front edge of each step is painted yellow, as in a cellar
            scene.box((x0 + 0.4, y - 0.15, (k + 1) * RISE - 1.7), (x1 - 0.4, y + 2.2, (k + 1) * RISE + 0.12), "d8b64a")
        x, y, z, half, high = (x0 + x1) / 2, DOOR_Y, SILL, 12.4, inside.DOOR_HIGH
        scene.thing(3, 2)
        scene.frame(
            x - half - 2.2, x + half + 2.2, z, z + high + 2.2, y - 2.0, y + 0.2, (2.2, 2.2, 0, 2.2), "5d666a", 0.25
        )
        scene.thing(2, 2)
        scene.box((x - half, y - 1.0, z + 0.5), (x + half, y, z + high), "aab1ae", 0.15)
        scene.thing(1, 1)
        scene.box(
            (x - half + 1.0, y - 1.4, z + 1.4), (x + half - 1.0, y - 0.9, z + 11.0), "82898a", 0.2
        )  # the kick plate
        for u in (14.0, 38.0, 62.0):  # its hinges
            scene.box((x - half - 0.6, y - 2.4, z + u), (x - half + 1.0, y - 0.9, z + u + 4.6), IRON_LIGHT, 0.2)
        scene.thing(2, 1)  # the bar one pushes with the hip
        for a in (x - half + 2.0, x + half - 4.6):
            scene.box((a, y - 3.8, z + 29.4), (a + 2.6, y - 0.9, z + 35.4), IRON, 0.3)
        scene.box((x - half + 3.6, y - 4.6, z + 30.6), (x + half - 3.6, y - 2.8, z + 34.2), "c8452f", 0.5)
        scene.thing(1, 1)
        scene.box((x - 6.0, y - 3.0, z + high - 5.0), (x + 4.0, y - 0.9, z + high - 1.8), IRON_LIGHT, 0.2)
        self.sign(x, y, z + high + 7.0)

    def sign(self, x, y, z):
        """EXIT, white on green, lit from within by its battery."""
        scene, half, high = self.scene, 14.4, 13.0
        scene.thing(3, 2)
        scene.box((x - half - 1.0, y - 4.4, z - 1.0), (x + half + 1.0, y, z + high + 1.0), "2b3331", 0.4)
        scene.thing(0, 0)
        scene.box((x - half, y - 4.8, z), (x + half, y - 4.2, z + high), SIGN, kind="glow")
        low, top, mid, wide = z + 2.4, z + high - 2.4, z + high / 2, 5.0
        strokes = []
        for n, letter in enumerate("EXIT"):
            a = x - half + 2.2 + n * 6.7
            b = a + wide
            strokes += {
                "E": [((a, low), (a, top)), ((a, top), (b, top)), ((a, mid), (b - 0.8, mid)), ((a, low), (b, low))],
                "X": [((a, low), (b, top)), ((a, top), (b, low))],
                "I": [(((a + b) / 2, low), ((a + b) / 2, top))],
                "T": [((a, top), (b, top)), (((a + b) / 2, low), ((a + b) / 2, top))],
            }[letter]
        for (a, p), (b, q) in strokes:
            scene.tube([(a, y - 5.0, p), (b, y - 5.0, q)], 0.75, LETTERS, 6, kind="glow")

    def stair(self):
        """The stair she comes down: it falls away from the eye, so one sees its treads and the edge of each. Behind it the
        landing, the passage in the cut wall, and what is left of the lobby's floor in the dark."""
        scene, x0, x1 = self.scene, 64.0, 96.0
        deep = (32.0 + LANDING * C) / S / FLIGHT
        back = at(384)
        for k in range(FLIGHT):
            y, z = back - deep * k, LANDING / FLIGHT * (k + 1)
            scene.thing(2, 2)
            scene.box((x0, y - deep - 0.5, -2.0), (x1, y, z), blend("a3a5a6", lobby.SLATE[k % 4], 0.3), 0.2)
            scene.thing(0, 0)
            scene.box((x0 + 0.4, y - 1.8, z), (x1 - 0.4, y - 0.1, z + 0.12), "d3cfc0")
        y = back - deep * FLIGHT
        front = y - 32.0 / S
        for a, b in ((x0 - THICK, x0), (x1, x1 + THICK)):  # the walls beside it, cut a little over the steps
            for k in range(FLIGHT + 1):
                far = back - deep * k
                near, top = (far - deep, LANDING / FLIGHT * (k + 1)) if k < FLIGHT else (front - THICK, LANDING)
                inside.cut_block(scene, (a, near, -2.0), (b, far, top + LOW))
        for n, (i, j) in enumerate(itertools.product(range(4), range(4))):
            scene.thing(1, 1)
            a, b = x0 + 8 * i, y - (y - front) * j / 4
            scene.box(
                (a + 0.25, b - 12.1, LANDING - 2.0), (a + 7.75, b - 0.35, LANDING), lobby.SLATE[(n * 3 + i) % 4], 0.1
            )
        for n in range(7):
            dark = min(1.0, ((n + 1) / 7) ** 1.1)
            for k in range(3):
                a = x0 + 32.0 * k / 3
                scene.thing(0, 0)
                b = front - n * 5.0
                scene.box(
                    (a + 0.2, b - 5.0, LANDING - 2.0),
                    (a + 10.4, b - 0.2, LANDING),
                    blend(lobby.SLATE[(n + k) % 4], "18171c", dark),
                )

    # ------------------------------------------------------------- the pipes ---

    def pipe(self, path, radius, color, every=0.0, band=None, line=2, seam=1):
        """A pipe with its couplings: at both ends of a straight piece, and one `every` so many units between."""
        scene = self.scene
        scene.thing(line, seam)
        scene.tube(path, radius, color, 14)
        for a, b in itertools.pairwise(Vector(p) for p in path):
            long = (b - a).length
            if long < 8:
                continue
            marks = [2.0, long - 2.0]
            if every:
                marks += [every * k for k in range(1, int(long / every) + 1) if 6 < every * k < long - 6]
            way = (b - a) / long
            for m in marks:
                scene.tube(
                    [a + way * (m - 0.9), a + way * (m + 0.9)], radius + 0.45, band or blend(color, "000000", 0.2), 14
                )

    def pipes(self):
        """The steam main in its white wrapping and the two water pipes under the ceiling. The main goes down into the floor
        beside each grate that has a wall behind it."""
        a, b, c = at(320), at(192), 0.0
        self.pipe([(0.0, a - 5.4, 72.0), (120.0, a - 5.4, 72.0), (120.0, a - 5.4, 0.0)], 3.7, WRAP, 26.0, WRAP_BAND)
        self.pipe([(0.0, a - 2.2, 64.4), (113.0, a - 2.2, 64.4), (113.0, a - 2.2, HIGH)], 1.4, COPPER, 40.0)
        self.pipe([(224.0, b - 5.4, 72.0), (105.0, b - 5.4, 72.0), (105.0, b - 5.4, 0.0)], 3.7, WRAP, 26.0, WRAP_BAND)
        self.pipe([(224.0, b - 2.2, 64.4), (96.0, b - 2.2, 64.4)], 1.4, COPPER, 40.0)
        self.pipe([(160.0, c - 5.4, 72.0), (64.0, c - 5.4, 72.0)], 3.7, WRAP, 26.0, WRAP_BAND)
        self.pipe([(160.0, c - 2.2, 64.4), (64.0, c - 2.2, 64.4)], 1.4, COPPER, 40.0)
        for x, y in ((120.0, a - 5.4), (105.0, b - 5.4)):  # the collar where it goes into the floor
            self.scene.thing(2, 1)
            self.scene.turned((x, y, 0.0), [(5.8, 0.0), (5.8, 0.8), (4.4, 1.8)], IRON_LIGHT, 20)
        for y, spots in ((a, (22, 74)), (b, (152, 204)), (c, (84, 136))):  # what holds the pipes to the wall
            for x in spots:
                self.scene.thing(1, 1)
                self.scene.box((x - 1.3, y - 9.6, 67.2), (x + 1.3, y, 68.2), IRON, 0.2)
                self.scene.box((x - 1.3, y - 1.0, 61.6), (x + 1.3, y, HIGH), IRON, 0.2)

    def grate(self, x, row):
        """The cast-iron grate over the trench of the steam pipe, which one sees under it."""
        scene, y, half, deep = self.scene, at(row), 13.4, 15.5
        scene.thing(0, 0)
        self.blot(x, row, 15.4, 13.2, WET, 0.02, round(row), 0.10)
        scene.thing(1.5, 1)
        scene.box((x - half, y - deep, 0.0), (x + half, y + deep, 0.12), "101014")
        scene.thing(0, 0)
        scene.box((x - half, y - 2.2, 0.0), (x + half, y + 4.4, 0.16), "4d4943")  # the wrapped pipe down in the trench
        scene.box((x - half, y + 1.6, 0.0), (x + half, y + 3.2, 0.2), "6b665c")
        for a, b, c, d in (
            (-half, half, -deep, -deep + 2.6),
            (-half, half, deep - 2.6, deep),
            (-half, -half + 1.8, -deep, deep),
            (half - 1.8, half, -deep, deep),
        ):
            scene.thing(1, 1)
            scene.box((x + a, y + c, 0.1), (x + b, y + d, 0.8), "71767c", 0.2)
        for k in range(7):
            a = x - half + 1.8 + (k + 0.5) * (2 * half - 3.6) / 7
            scene.thing(0, 0)
            scene.box((a - 0.8, y - deep + 1, 0.2), (a + 0.8, y + deep - 1, 0.7), "8a9096", 0.15)
        scene.box((x - half + 1, y - 1.3, 0.3), (x + half - 1, y + 1.3, 0.75), "7d8389", 0.15)

    # ------------------------------------------------------------- what lies there ---

    def puddle(self):
        """Water that drips from the pipe's elbow, runs over the floor to its lowest place and stands there."""
        x, row = PUDDLE
        self.scene.thing(0, 0)
        run = [(113.0 + 1.6 * math.sin(k * 0.45), 320.0 + 2.0 * k) for k in range(22)]
        self.ribbon(run, 2.6, WET, 0.10, random.Random(6), 0.45)
        self.blot(x, row, 17.5, 9.6, WET, 0.12, 71, 0.10)
        self.scene.thing(0, 1)
        self.blot(x, row, 14.6, 7.4, WATER, 0.2, 71, 0.10, kind="water")
        self.scene.thing(0, 0)  # the run of it down the wall
        self.scene.box((112.0, at(320) - 0.6, 0.0), (114.6, at(320) + 0.3, 62.0), "4a4a4c")

    def lying(self, x, row, turn, size=(7.0, 3.5, 2.3), color=None, tilt=(0.0, 0.0), z=0.0):
        """A brick on the floor, broken ones shorter."""
        a, b, c = (v / 2 for v in size)
        frame = Euler((tilt[0], tilt[1], turn)).to_matrix()
        middle = Vector((x, at(row), z + c + 0.05))
        points = [
            middle + frame @ Vector((a * i, b * j, c * k))
            for k in (-1, 1)
            for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))
        ]
        self.scene.thing(1.5, 1)
        faces = [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
        self.scene.add(points, faces, color or self.chance.choice(BRICK))

    def debris(self):
        """The bricks the shelling knocked out of the wall: the most at its foot under the hole, fewer the farther they
        flew, in the mortar's dust. They stop her nowhere in the game, so all lie flat, one layer, and apart where she walks."""
        scene, chance, (x, row) = self.scene, random.Random(21), DEBRIS
        foot = 192.0  # the wall's
        scene.thing(0, 0)
        for n, (a, b, wide, high, thin) in enumerate(
            (
                (9, foot + 7, 21, 6, 0.0),
                (8, foot + 16, 15, 9, 0.3),
                (0, row, 14, 8, 0.6),
                (-12, row - 14, 5, 4, 0.7),
                (18, row - 10, 6, 4, 0.7),
            )
        ):
            self.blot(x + a, b, wide, high, blend(DUST, CONCRETE[0], thin), 0.16 - 0.01 * n, 31 + n, 0.42)
        near = [
            (-10 + 3.0 * k + chance.uniform(-1, 1), foot + 3.0 + 4.6 * (k % 3) + chance.uniform(-1, 1))
            for k in range(14)
        ]
        far = [
            (-6, 216),
            (8, 217),
            (20, 214),
            (1, 224),
            (13, 226),
            (-11, 231),
            (4, 235),
            (-3, 242),
            (11, 243),
            (-12, 246),
            (6, 250),
        ]
        for n, (a, b) in enumerate(near + far):
            size = (chance.choice((7.0, 7.0, 4.2, 3.4)), 3.5, 2.3)
            self.lying(
                x + a, b, chance.uniform(0, 3.14), size, blend(BRICK[n % 4], "c9b9a4", chance.uniform(0.05, 0.3))
            )
        for _ in range(44):
            a, b, size = chance.gauss(6, 11), foot + 2.0 + abs(chance.gauss(0, 24)), chance.uniform(0.6, 1.3)
            if b < 252:
                scene.thing(1, 0)
                scene.ball(
                    (x + a, at(b), size * 0.4),
                    (size, size * 0.8, size * 0.7),
                    chance.choice(("b7ad9d", "8f6656", "c7bfb0")),
                    around=6,
                    down=4,
                )

    # ------------------------------------------------------------- on the walls ---

    def panel(self, x, y):
        """The house's electric panel, dead: a steel cabinet with its door, and the conduits to the ceiling."""
        scene, half, z0, z1 = self.scene, 12.0, 24.0, 58.0
        for a in (-6.0, 0.0, 6.0):
            self.pipe([(x + a, y - 1.3, z1 - 1), (x + a, y - 1.3, 71.0)], 0.9, STEEL, line=1)
        scene.thing(3, 2)
        scene.box((x - half, y - 5.0, z0), (x + half, y, z1), "767d80", 0.4)
        scene.thing(2, 1)
        scene.box((x - half + 1.2, y - 5.8, z0 + 1.2), (x + half - 1.2, y - 4.9, z1 - 1.2), "878e90", 0.3)
        scene.thing(1, 1)
        scene.box((x + half - 4.0, y - 6.8, z0 + 14.0), (x + half - 2.6, y - 5.6, z0 + 20.0), IRON, 0.2)
        for k in range(4):  # the slots that let its warmth out
            for z in (z1 - 5.4 - 2.4 * k, z0 + 4.6 + 2.4 * k):
                scene.box((x - 7.4, y - 6.3, z - 0.55), (x + 4.4, y - 5.7, z + 0.55), "5a6164", 0.1)
        for z in (z0 + 7.0, z1 - 7.0):  # its hinges
            scene.box((x - half - 0.5, y - 6.4, z - 2.0), (x - half + 1.4, y - 4.8, z + 2.0), IRON_LIGHT, 0.2)

    def standpipe(self, x, y):
        """The fire department's pipe, floor to ceiling, and on its valve the rack with the folded hose."""
        scene = self.scene
        self.pipe([(x, y - 11.6, 0.0), (x, y - 11.6, HIGH)], 2.6, RED, 34.0)
        z = 52.0
        scene.thing(2, 1)
        scene.tube([(x, y - 11.6, z), (x + 9.0, y - 11.6, z)], 2.0, RED, 12)
        scene.turned_out((x + 9.0, y - 11.6, z), [(3.0, 0.0), (3.2, 1.2), (3.0, 2.4)], "c9583f", 14)
        scene.thing(2, 1)
        scene.box((x + 5.0, y - 13.6, z - 6.0), (x + 25.0, y - 8.6, z - 4.0), RED, 0.3)
        for k in range(6):  # the hose, hung in folds over the rack
            a = x + 6.6 + k * 3.2
            low = z - 34.0 + 2.2 * math.sin(k * 1.9)
            scene.thing(1.5, 1)
            scene.box(
                (a - 1.3, y - 13.0 + 0.5 * (k % 2), low),
                (a + 1.3, y - 9.6, z - 5.6),
                "b3a888" if k % 2 else "a1967a",
                0.6,
            )
        scene.thing(1, 1)
        scene.box((x + 7.0, y - 9.0, 0.0 + z - 5.6), (x + 9.0, y, z - 4.4), IRON, 0.2)
        scene.box((x + 21.0, y - 9.0, 0.0 + z - 5.6), (x + 23.0, y, z - 4.4), IRON, 0.2)

    def battery_lamp(self, x, y, z=57.0):
        """The stairwell's emergency lamp on its battery box, here with clear bulbs."""
        scene = self.scene
        scene.thing(3, 2)
        scene.box((x - 7.5, y - 4.0, z - 3.6), (x + 7.5, y, z + 3.6), "a5a498", 0.4)
        for side in (-1, 1):
            scene.thing(2, 1)
            scene.ball((x + side * 4.0, y - 4.6, z), (3.1, 2.6, 3.1), BULB, kind="glow", around=20, down=14)


__all__ = ["CUT", "CUT_TOP", "Basement"]
