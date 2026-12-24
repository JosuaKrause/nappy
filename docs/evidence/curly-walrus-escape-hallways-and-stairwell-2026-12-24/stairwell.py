"""A stairwell of the escape as one model, looked into over its south wall: ten columns by eighteen rows of the building's
plan (`InteriorMap.STAIRWELL_ROWS`), its three doors, its three landings and its two flights where the plan has them.

x and z are the hallway's, a column being 32 units wide. y runs from the wall of the upper two doors, at 0, toward the
eye, where it is negative. `row(y, z)` is the row of the plan's picture a point shows at.

It is a real stair: the flight from the top goes down to the east along the back wall and the next one comes back in
front of it. So the wall under the upper flight stands one flight nearer, and the lobby's door is in that wall. Each
flight is 192 units long and falls 192 rows of the picture.
"""

import itertools
import math

import inside
import lobby
from drawing import C, S, blend
from inside import IRON, IRON_LIGHT, RED_LAMP, THICK, WOOD_DARK, WOOD_LIGHT, Light, cut_block

WEST, EAST = 32.0, 288.0  # the shaft's side walls
FOOT, HEAD_OF_IT = 256.0, 64.0  # where the flights end
LANE = 64.0 / S  # how wide a flight is
OVER = 80.0 / S  # how far the top landing reaches out: half a row more than a flight
SHAFT = 144.0 / S  # from the back wall to the south wall
TOP, MIDDLE, BOTTOM = 384.0 / C, 192.0 / C, 0.0
CEILING = TOP + 112.0
RISERS = 24
RISE, RUN = MIDDLE / RISERS, (FOOT - HEAD_OF_IT) / (RISERS - 1)
DADO, RAIL = 38.0, 27.0
BAND = 13.0  # the stringer, from the steps down
GREEN, GREEN_LINE = "6d7d74", "46534d"  # the enamel paint of the walls' lower part
TREAD, RISER, STEEL = "a3a5a6", "5a5f63", "4d5a58"
DOOR, DOOR_LIGHT = "7b4a3c", "8f5a49"
RED_POINTS = "c9402f"


def row(y, z):
    return 432.0 - y * S - z * C


class Stairwell:
    """Builds it into `scene`. `unseen` are the numbers of what stands between it and the eye, `rails` those of the rails
    toward the eye, which are drawn over her."""

    def __init__(self, scene):
        self.scene = scene
        self.plaster, self.stones = lobby.PLASTER, lobby.SLATE
        self.shell()
        self.landings()
        self.flight(HEAD_OF_IT, 1, TOP, 0.0)
        self.flight(FOOT, -1, MIDDLE, -LANE)
        self.dados()
        for x, y, z, number, at in ((48.0, 0.0, TOP, 3, (92, 42)), (272.0, 0.0, MIDDLE, 2, (236, 74)), (48.0, -LANE, BOTTOM, 1, (98, 96))):
            self.door(x, y, z)
            self.fixtures(x, y, z)
            self.number(number, at[0], y, z + at[1])
        self.fixture_lamp(160.0, 0.0, self.level(160.0) + 78.0)
        self.fixture_lamp(160.0, -LANE, self.level(160.0) - MIDDLE + 74.0)
        self.conduit()
        self.standpipe(78.0)
        self.cracks()
        self.wall_rails()
        mark = scene.now
        self.open_rails()
        self.rails = frozenset(range(mark + 1, scene.now + 1))
        mark = scene.now
        scene.thing(0, 0)
        scene.box((WEST, -SHAFT - THICK, inside_low() + 1), (EAST, -SHAFT, CEILING), self.plaster)
        scene.box((WEST - THICK, -SHAFT - THICK, CEILING), (EAST + THICK, -0.1, CEILING + 1), lobby.CEILING)
        self.unseen = frozenset(range(mark + 1, scene.now + 1))

    def canvas(self):
        """What a render of it needs: the picture's left edge, its foot and its size. Its top is row -48 of the plan."""
        west, foot, top = round(WEST - THICK) - 2, 432 - 588, 432 + 48
        return west, foot, (round(EAST + THICK) + 2 - west, top - foot)

    @staticmethod
    def level(x):
        """How high the line through the upper flight's steps is over `x`."""
        return TOP - (x - HEAD_OF_IT) / (FOOT - HEAD_OF_IT) * MIDDLE

    def lights(self):
        spots = [(48.0, 0.0, TOP + 81), (272.0, 0.0, MIDDLE + 81), (48.0, -LANE, 81.0)]
        between = [(160.0, 0.0, self.level(160.0) + 78.0), (160.0, -LANE, self.level(160.0) - MIDDLE + 74.0)]
        lamps = [((x, y - 6.0, z), 15.0, 2.2) for x, y, z in spots + between]
        red = [((x, y - 6.0, z + 16.0), 6.0, 1.8) for x, y, z in spots]
        return {"lamps": Light(lamps), "red": Light(red)}

    # ------------------------------------------------------------- the shell ---

    def plate(self, points, y0, y1, color, kind="solid"):
        """A flat with the outline `points` (x, z), from `y0` back to `y1`."""
        n = len(points)
        both = [(x, y, z) for y in (y0, y1) for x, z in points]
        sides = [(k, (k + 1) % n, n + (k + 1) % n, n + k) for k in range(n)]
        self.scene.add(both, [tuple(range(n)), tuple(range(n, 2 * n))[::-1], *sides], color, kind=kind)

    def shell(self):
        scene = self.scene
        scene.thing(3, 2)
        scene.box((WEST, 0.0, MIDDLE - 12.0), (EAST, THICK, CEILING), self.plaster)
        cut_block(scene, (WEST - THICK, 0.0, CEILING), (EAST + THICK, THICK, CEILING + 0.6))
        for a, b in ((WEST - THICK, WEST), (EAST, EAST + THICK)):
            cut_block(scene, (a, -SHAFT - THICK, -2.0), (b, 0.0, CEILING + 0.6))
        # The wall under the upper flight, a flight nearer, with the lobby's door in it.
        scene.thing(3, 2)
        under = [(WEST, -2.0), (EAST, -2.0), (EAST, MIDDLE - 9.0), (FOOT, MIDDLE - 9.0), (HEAD_OF_IT, TOP - 9.0), (WEST, TOP - 9.0)]
        self.plate(under, -LANE, -LANE + 6.0, self.plaster)
        # And the one under the lower flight.
        scene.thing(3, 2)
        under = [(HEAD_OF_IT + 6, -2.0), (EAST, -2.0), (EAST, MIDDLE - 9.0), (FOOT, MIDDLE - 9.0), (HEAD_OF_IT + 6, 0.0)]
        self.plate(under, -2 * LANE + 0.6, -2 * LANE + 5.0, self.plaster)
        cut_block(scene, (WEST, -SHAFT - THICK, -2.0), (EAST, -SHAFT, inside_low()))

    def landings(self):
        scene = self.scene
        places = [
            (WEST, HEAD_OF_IT, 0.0, -OVER, TOP),
            (FOOT, EAST, 0.0, -SHAFT, MIDDLE),
            (WEST, EAST, -LANE, -SHAFT, BOTTOM),
        ]
        for x0, x1, back, front, z in places:
            scene.thing(3, 2)
            scene.box((x0, front, z - 8.0), (x1, back, z - 0.3), STEEL)
            across, along = round((x1 - x0) / 8.0), round((back - front) / 12.45)
            for j, i in itertools.product(range(along), range(across)):
                a, b = x0 + (x1 - x0) * i / across, back - (back - front) * (j + 1) / along
                c, d = x0 + (x1 - x0) * (i + 1) / across, back - (back - front) * j / along
                scene.thing(1, 1)
                scene.box((a + 0.25, b + 0.35, z - 0.9), (c - 0.25, d - 0.35, z), self.stones[(3 * i + 5 * j + i * j) % 4], 0.1)
        # The middle landing ends at the south wall, which is cut here as at the foot of the picture.
        cut_block(scene, (FOOT, -SHAFT - THICK, MIDDLE - 9.0), (EAST, -SHAFT, MIDDLE + inside_low()))

    # ------------------------------------------------------------- a flight ---

    def flight(self, x, way, z, back):
        """The steps from (`x`, `z`) down to the side `way`: stone treads with a nosing on steel risers, and the stringer
        under their ends."""
        scene, front = self.scene, back - LANE
        cloth, cloth_edge, cloth_back = inside.STAIR_CLOTH
        far, near = back - 27.0, front + 25.0
        for k in range(RISERS - 1):
            a, b, level = x + way * RUN * k, x + way * RUN * (k + 1), z - RISE * (k + 1)
            scene.thing(1, 1)
            scene.box((a - way * 0.4, front + 0.6, level - 1.0), (a + way * 0.5, back, level + RISE - 1.7), RISER)
            scene.thing(2, 2)
            tone = blend(TREAD, self.stones[k % 4], 0.25)
            scene.box((a, front - 0.5, level - 2.2), (b + way * 1.1, back, level), tone, 0.25)
            edge, foot = sorted((b - way * 0.6, b + way * 1.0)), sorted((a + way * 0.4, a + way * 2.6))
            for y0, y1, lit, shade in ((front - 0.4, back - 0.6, "eae5d6", "77797b"), (near, far, cloth_edge, cloth_back)):
                on = 0.0 if lit == "eae5d6" else 0.35
                if on:  # the lobby's runner, laid down the middle of the steps
                    scene.thing(0, 0)
                    scene.box((a + way * 0.4, y0, level), (b + way * 1.0, y1, level + on), cloth)
                scene.thing(0, 0)  # the front edge of the tread in the light, and at its back the shade of the riser
                scene.box((edge[0], y0, level + on), (edge[1], y1, level + on + 0.12), lit)
                scene.box((foot[0], y0, level + on), (foot[1], y1, level + on + 0.1), shade)
        end = x + way * (FOOT - HEAD_OF_IT)
        scene.thing(3, 2)
        outline = []  # a sawn stringer: its upper edge steps with the treads
        for k in range(RISERS - 1):
            level = z - RISE * (k + 1) - 1.7
            outline += [(x + way * RUN * k, level), (x + way * RUN * (k + 1), level)]
        lower = [(end, z - MIDDLE - (2.0 if z > MIDDLE else 0.0)), (end - way * 1.0, z - MIDDLE - (BAND if z > MIDDLE else 2.0))]
        if z <= MIDDLE:
            lower = [(end, 0.0), (end - way * (BAND * RUN / RISE), 0.0)]
        self.plate(outline + lower + [(x, z - RISE - BAND)], front, front + 1.4, STEEL)

    # ------------------------------------------------------------- the walls ---

    def dados(self):
        """The walls' lower part in green enamel, with a line along its top. It goes down with the steps."""
        a, b = HEAD_OF_IT, FOOT
        self.dado([(WEST, TOP), (a, TOP), (b, MIDDLE), (EAST, MIDDLE)], 0.0)
        end = b - 17.0  # there the upper flight's stringer comes down on it
        self.dado([(WEST, 0.0), (a, 0.0), (end, MIDDLE * (end - a) / (b - a))], -LANE)
        self.dado([(a + 6.0, 0.0), (EAST, 0.0)], -2 * LANE + 0.6, clip=True)

    def dado(self, line, y, clip=False):
        scene = self.scene
        if clip:  # under the lower flight it ends at the stringer
            x0 = HEAD_OF_IT + (DADO + BAND + RISE) / MIDDLE * (FOOT - HEAD_OF_IT)
            points = [(line[0][0], 0.0), (line[1][0], 0.0), (line[1][0], DADO), (x0, DADO)]
            top = [(x0, DADO), (line[1][0], DADO)]
        else:
            points = line + [(x, z + DADO) for x, z in reversed(line)]
            top = [(x, z + DADO) for x, z in line]
        scene.thing(0, 1)
        for (p, q), (r, s) in itertools.pairwise(top):
            low = (0.0, 0.0) if clip else (q - DADO, s - DADO)
            self.plate([(p, low[0]), (r, low[1]), (r, s), (p, q)], y - 0.35, y, GREEN)
        if clip:
            self.plate([points[0], (x0, 0.0), (x0, DADO)], y - 0.35, y, GREEN)
        scene.thing(0, 0)
        for (p, q), (r, s) in itertools.pairwise(top):
            self.plate([(p, q - 0.9), (r, s - 0.9), (r, s + 0.9), (p, q + 0.9)], y - 0.6, y, GREEN_LINE)

    def door(self, x, y, z):
        """A fire door of steel: its frame, a pane of wired glass, the plate one pushes, the closer on top."""
        scene, half, high = self.scene, 12.6, inside.DOOR_HIGH
        scene.thing(3, 2)
        scene.frame(x - half - 2.2, x + half + 2.2, z, z + high + 2.2, y - 1.8, y + 0.2, (2.2, 2.2, 0, 2.2), IRON, 0.25)
        scene.thing(2, 2)
        scene.box((x - half, y - 0.9, z + 0.4), (x + half, y, z + high), DOOR, 0.1)
        scene.thing(2, 1)
        scene.frame(x - 5.6, x + 5.6, z + 38.0, z + 60.0, y - 1.5, y - 0.5, 1.2, DOOR_LIGHT, 0.2)
        scene.thing(0, 0)
        scene.box((x - 4.4, y - 1.05, z + 39.2), (x + 4.4, y - 0.9, z + 58.8), "2f3440")
        for a in (-1.5, 1.5):  # the wire in the glass
            scene.box((x + a - 0.15, y - 1.15, z + 39.2), (x + a + 0.15, y - 1.0, z + 58.8), "6b7078")
        for b in (43.6, 48.0, 52.4):
            scene.box((x - 4.4, y - 1.15, z + b), (x + 4.4, y - 1.0, z + b + 0.3), "6b7078")
        scene.thing(1, 1)
        scene.box((x - half + 1.0, y - 1.3, z + 1.6), (x + half - 1.0, y - 0.8, z + 10.0), "8d8f8c", 0.2)
        side = 1 if x < 100 else -1
        scene.box((x + side * 7.0, y - 1.4, z + 25.0), (x + side * 10.2, y - 0.8, z + 35.0), "a89a74", 0.2)
        scene.tube([(x + side * 8.3, y - 1.4, z + 29.0), (x + side * 8.3, y - 3.2, z + 29.0), (x + side * 4.4, y - 3.2, z + 29.0)], 0.6, "c2b48a", 8)
        scene.thing(1, 1)
        scene.box((x - 7.0, y - 2.6, z + high - 4.6), (x + 1.0, y - 0.8, z + high - 1.8), IRON_LIGHT, 0.2)

    def fixture_lamp(self, x, y, z):
        """The lobby's round lamp."""
        self.lit = True
        lobby.Lobby.lamp(self, x, y, -1, z, r=4.6)

    def fixtures(self, x, y, z):
        """Over a door its lamp, and over that the emergency lamp on the box with its battery."""
        self.fixture_lamp(x, y, z + 81.0)
        scene, high = self.scene, z + 97.0
        scene.thing(3, 2)
        scene.box((x - 7.5, y - 3.0, high - 3.4), (x + 7.5, y, high + 3.4), "8b8a80", 0.4)
        for side in (-1, 1):
            scene.thing(2, 1)
            scene.ball((x + side * 4.2, y - 3.4, high), (2.5, 2.2, 2.5), RED_LAMP, kind="glow", around=20, down=14)

    def conduit(self):
        """The steel pipe with the lamps' wires, on the wall from lamp to lamp."""
        scene, upper, lower = self.scene, self.level(160.0) + 86.0, self.level(160.0) - MIDDLE + 82.0
        for path in (
            [(160.0, CEILING), (160.0, upper - 2.0)],
            [(160.0, TOP + 97.0), (56.0, TOP + 97.0)],
            [(272.0, CEILING), (272.0, MIDDLE + 101.0)],
        ):
            self.pipe(path, 0.0, 0.7, "a09a89")
        under = self.level(160.0) - 12.0
        self.pipe([(160.0, under), (160.0, lower - 2.0)], -LANE, 0.7, "a09a89")
        self.pipe([(160.0, 224.0), (48.0, 224.0), (48.0, 101.0)], -LANE, 0.7, "a09a89")
        for x, y, z in ((160.0, 0.0, TOP + 97.0), (160.0, -LANE, 224.0)):
            scene.thing(1, 1)
            scene.box((x - 2.4, y - 2.0, z - 2.4), (x + 2.4, y, z + 2.4), "8f8b80", 0.3)

    def pipe(self, path, y, radius, color):
        self.scene.thing(1, 1)
        out = y - radius - 0.4
        self.scene.tube([(x, out, z) for x, z in path], radius, color, 8)
        for (a, p), (b, q) in itertools.pairwise(path):  # its clamps
            for k in range(1, round(math.dist((a, p), (b, q)) / 60.0) + 1):
                t = k / (round(math.dist((a, p), (b, q)) / 60.0) + 1)
                x, z, r = a + (b - a) * t, p + (q - p) * t, radius + 0.6
                self.scene.box((x - r, out - r, z - r), (x + r, y, z + r), IRON_LIGHT, 0.2)

    def standpipe(self, x):
        """The fire department's water pipe: from the upper flight down through the lower one, a valve for a hose on it."""
        scene, y, red = self.scene, -LANE, "a23a2c"
        self.pipe([(x, self.level(x) - 12.0), (x, 14.0)], y, 1.9, red)
        z = 70.0
        scene.thing(2, 1)
        scene.tube([(x, y - 2.3, z), (x, y - 7.5, z)], 1.7, red, 10)
        scene.thing(1, 1)
        scene.tube([(x, y - 7.5, z + 0.6), (x, y - 8.6, z - 3.6)], 1.6, "c2a25a", 10)
        scene.turned((x, y - 5.0, z + 2.6), [(2.6, 0.0), (2.8, 0.5), (2.6, 1.0)], "c9583f", 14)

    def cracks(self):
        """The shelling has cracked the plaster: from the corners of the doors and of the flights, as plaster cracks."""
        for y, points in (
            (0.0, [(200, 556), (207, 549), (206, 541), (214, 533), (221, 531), (226, 522)]),
            (0.0, [(214, 533), (212, 524), (217, 516)]),
            (0.0, [(258, 318), (251, 326), (250, 337), (242, 345), (240, 356), (231, 362)]),
            (0.0, [(250, 337), (256, 345), (255, 352)]),
            (-LANE, [(34, 330), (41, 322), (43, 311), (52, 304), (54, 293), (62, 288)]),
            (-LANE, [(43, 311), (37, 303), (38, 296)]),
            (-LANE, [(118, 330), (113, 319), (120, 309), (117, 298), (126, 288)]),
            (-LANE, [(120, 309), (129, 306), (133, 298)]),
            (-2 * LANE + 0.6, [(240, 200), (233, 189), (236, 178), (227, 168), (229, 155)]),
        ):
            self.scene.thing(0, 0)
            n = len(points)
            radii = [0.75 * (1 - 0.75 * k / (n - 1)) for k in range(n)]
            self.scene.tube([(x, y - 0.1, z) for x, z in points], radii, "7d7663", 5)

    def number(self, digit, x, y, z):
        """The number of the floor, stenciled on the wall beside the way in."""
        def arc(at, r, first, last, squash=1.0):
            turns = [math.radians(first + (last - first) * k / 12) for k in range(13)]
            return [(at[0] + r * math.cos(t), at[1] + r * squash * math.sin(t)) for t in turns]

        strokes = {
            1: [(-3.6, 11.0), (0.6, 14.0), (0.6, 0.0)],
            2: [*arc((0.0, 10.2), 4.0, 160, -30), (-4.2, 0.0), (4.6, 0.0)],
            3: [*arc((0.0, 10.6), 3.6, 150, -80), *arc((0.0, 3.6), 4.0, 80, -150)],
        }[digit]
        self.scene.thing(0, 0)
        base = z
        self.scene.tube([(x + a, y - 0.1, base + b) for a, b in strokes], 1.25, GREEN_LINE, 8)

    # ------------------------------------------------------------- the rails ---

    def wall_rails(self):
        for y, line in (
            (0.0, [(HEAD_OF_IT + 2, TOP), (FOOT - 2, MIDDLE)]),
            (-LANE, [(HEAD_OF_IT + 2, 0.0), (FOOT - 22, MIDDLE * 172 / 192)]),
        ):
            (a, p), (b, q) = line
            self.scene.thing(2, 1)
            self.scene.tube([(a, y - 3.0, p + RAIL), (b, y - 3.0, q + RAIL)], 1.0, WOOD_LIGHT, 10)
            for t in (0.05, 0.35, 0.65, 0.95):
                x, z = a + (b - a) * t, p + (q - p) * t + RAIL
                self.scene.tube([(x, y - 3.0, z - 0.6), (x, y - 2.4, z - 3.0), (x, y, z - 3.2)], 0.5, IRON, 6)

    def open_rails(self):
        """The rails toward the eye: a newel at each end of a flight, bars of iron on the steps, a wooden handrail."""
        near, front = -LANE + 2.2, -OVER + 2.0
        self.rail((HEAD_OF_IT + 1.0, near, TOP), (FOOT - 1.0, near, MIDDLE))
        self.rail((HEAD_OF_IT + 1.0, -2 * LANE + 2.2, 0.0), (FOOT - 1.0, -2 * LANE + 2.2, MIDDLE))
        self.rail((WEST + 1.0, front, TOP), (HEAD_OF_IT - 1.4, front, TOP))
        self.rail((HEAD_OF_IT - 1.4, front, TOP), (HEAD_OF_IT - 1.4, near, TOP))
        self.rail((FOOT + 1.4, -SHAFT, MIDDLE), (FOOT + 1.4, -2 * LANE + 2.2, MIDDLE))
        self.rail((HEAD_OF_IT - 1.4, -SHAFT, 0.0), (HEAD_OF_IT - 1.4, -2 * LANE + 2.2, 0.0))
        for x, y, z in (
            (HEAD_OF_IT - 0.6, near, TOP),
            (FOOT + 0.6, near, MIDDLE),
            (HEAD_OF_IT - 0.6, -2 * LANE + 2.2, 0.0),
            (FOOT + 0.6, -2 * LANE + 2.2, MIDDLE),
            (HEAD_OF_IT - 1.6, front, TOP),
        ):
            self.newel(x, y, z)

    def rail(self, a, b):
        scene, long = self.scene, max(abs(a[0] - b[0]), abs(a[1] - b[1]) * S)
        count = max(round(long / (2 * RUN)), 2)
        scene.thing(1, 1)
        for k in range(count):
            t = (k + 0.5) / count
            x, y, z = (p + (q - p) * t for p, q in zip(a, b, strict=True))
            scene.tube([(x, y, z - 2.0), (x, y, z + RAIL)], 0.5, IRON, 6)
        scene.tube([(p, q, z + 4.0) for p, q, z in (a, b)], 0.55, IRON, 6)
        scene.thing(2, 1)
        scene.tube([(p, q, z + RAIL) for p, q, z in (a, b)], 1.35, WOOD_LIGHT, 10)

    def newel(self, x, y, z):
        scene = self.scene
        scene.thing(3, 2)
        scene.box((x - 1.9, y - 1.9, z - 1.0), (x + 1.9, y + 1.9, z + RAIL + 3.0), WOOD_DARK, 0.35)
        scene.ball((x, y, z + RAIL + 4.4), (2.2, 2.2, 2.0), WOOD_LIGHT, around=16, down=10)


def inside_low():
    """How high a wall stands where it is cut low, as the hallways' south wall."""
    return 6.0
