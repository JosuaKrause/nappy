"""A hallway of the escape as one model: fifteen columns of 32 units and two rows of floor, as `InteriorMap._build_hallway()`
lays it out, looked into over its south wall.

Its frame is the lobby's: x from the left end, y from the south wall to the wall with the windows, z up from the floor.

- North wall: a window in every second column, a lamp in the columns between, the dead elevator in the middle.
- South wall, which is cut low: the passages to the stairwells in the first and the last column and the shut doors of
  the apartments between them, hers in the middle. A floor has three, as many as fit behind the ten windows of the
  house's front, and from each door to the next it is four columns; across from each stands a lamp or the elevator.
- On the top floor the ceiling has come down over the columns 8 and 9, from wall to wall.
"""

import math
import random

import inside
import lobby
from drawing import S, blend
from inside import CUT, CUT_TOP, THICK, WOOD, WOOD_DARK, WOOD_LIGHT, Light, cut_block, pierced
from inside import DOOR_HIGH, HIGH
from lobby import COLUMN, DEEP, LONG, middle

WINDOWS, LAMPS, ELEVATOR = (0, 2, 4, 6, 8, 10, 12, 14), (1, 3, 5, 9, 11, 13), 7
STAIRS, APARTMENTS = (0, 14), (3, 7, 11)
ELEVATOR_HALF = 17.0
RADIATORS = (2, 12)
CHANDELIER = 6
SILL, HEAD, HALF = 31.0, 77.0, 13.4  # the fronts' windows, their sill at her waist
BASE = 17.0
LOW = 8.0  # how high the south wall stands where it is cut
MATS = {3: ("7a5b41", "4f3a2a"), 7: ("8a4a3a", "5a2e25"), 11: ("5f665a", "3f443b")}
LEAF, LEAF_EDGE = "8a5234", "c08a5c"
TORN = [(251, 79.4), (256, 75), (263, 76), (268, 68), (277, 69), (280, 62), (286, 58), (291, 60), (297, 55), (302, 61)]
TORN += [(311, 64), (313, 71), (325, 73), (329, 79.4)]
PLASTER_BACK, LATH, JOIST = "d9d5c8", "9c7a52", "6e5039"


class Hallway(lobby.Lobby):
    """Builds a hallway into `scene`, with the ceiling down where `fallen`. `unseen` are the numbers of what stands between
    it and the eye, `hanging` those of the chandelier. With `burning` the stairs behind its west end are on fire, and the
    fire's light comes in at their opening as one more layer of light."""

    def __init__(self, scene, fallen, seed=3, burning=False):
        self.burning = burning
        self.scene, self.lit, self.chance = scene, True, random.Random(seed)
        self.stones, self.joint = lobby.SLATE, lobby.JOINT
        self.plaster, self.ceiling = lobby.PLASTER, lobby.CEILING
        self.floor()
        self.borders()
        self.long_runner(fallen)
        self.sides()
        self.north_wall()
        self.south_wall()
        mark = scene.now
        self.over_the_wall()
        self.unseen = frozenset(range(mark + 1, scene.now + 1))
        mark = scene.now
        self.chandelier(middle(CHANDELIER))
        self.hanging = frozenset(range(mark + 1, scene.now + 1))
        if fallen:
            Collapse(scene, self.plaster)
            self.torn()

    def lights(self):
        lamps = [((middle(c), DEEP - 11.0, 55.0), 3.8, 2.0) for c in LAMPS]
        lamps += [((middle(CHANDELIER) + a, 56.0, 69.0), 1.6, 1.6) for a in (-9.0, 9.0)]
        red = [((middle(c), -22.0, 76.0), 2.8, 2.0) for c in STAIRS]
        lamps += [((middle(c), -30.0, 60.0), 1.5, 2.0) for c in (*APARTMENTS, *STAIRS)]
        fire = [((middle(0) + a, -44.0 + b, up), 13.0, 7.0) for a, b, up in ((-4.0, 0.0, 16.0), (4.0, 4.0, 34.0))]
        return {
            **({"fire": Light(fire)} if self.burning else {}),
            "lamps": Light(lamps),
            "windows": Light(sun=((0.34, 0.80, 0.62), 5.0, 1.5), sky=2.2),
            "red": Light(red),
        }

    # ------------------------------------------------------------- the shell ---

    def borders(self):
        """A course of darker stone along both walls."""
        scene, dark = self.scene, blend(self.joint, "3a3d46", 0.45)
        for y0, y1 in ((0.0, 5.0), (DEEP - 7.0, DEEP)):
            for n in range(2 * lobby.COLUMNS):
                scene.thing(1, 1)
                tone = blend(dark, "ffffff", self.chance.uniform(0.0, 0.07))
                scene.box((n * 16 + 0.25, y0, -0.5), (n * 16 + 15.75, y1, 0.12), tone, 0.1)

    def long_runner(self, fallen):
        """The lobby's runner, laid along the hallway from stairwell to stairwell."""
        scene, (cloth, band, thread) = self.scene, lobby.RUNNER
        y0, y1, x0, x1 = 31.0, 67.0, 40.0, LONG - 40.0
        scene.thing(1, 1)
        scene.box((x0, y0, 0.0), (x1, y1, 0.3), cloth, 0.1)
        scene.thing(0, 0)
        for y in (y0 + 3.4, y1 - 3.4):
            scene.box((x0, y - 1.1, 0.2), (x1, y + 1.1, 0.36), band)
        x = x0 + 12.0
        while x < x1 - 8.0:
            for y, r in ((49.0, 3.4), (41.0, 1.7), (57.0, 1.7)):
                scene.add([(x - r, y, 0.4), (x, y - r * 1.5, 0.4), (x + r, y, 0.4), (x, y + r * 1.5, 0.4)], [(0, 1, 2, 3)], band)
            x += 16.0
        for x, way in ((x0, -1), (x1, 1)):
            for n in range(18):
                y = y0 + 0.8 + n * (y1 - y0 - 1.6) / 17
                scene.tube([(x, y, 0.2), (x + way * 2.4, y + 0.2, 0.12)], 0.35, thread, 5)

    def sides(self):
        for a, b, x, side in ((-THICK, 0.0, 0.0, 1), (LONG, LONG + THICK, LONG, -1)):
            cut_block(self.scene, (a, -THICK, -2.0), (b, DEEP + THICK, HIGH))
            self.scene.thing(2, 1)
            self.base_along(x, side)

    def north_wall(self):
        scene = self.scene
        lift = middle(ELEVATOR)
        openings = [(middle(c) - HALF, middle(c) + HALF, SILL, HEAD) for c in WINDOWS]
        shaft = (lift - ELEVATOR_HALF, lift + ELEVATOR_HALF, -2.0, DOOR_HIGH + 3.0)
        scene.thing(3, 2)
        pierced(scene, 0.0, LONG, -2.0, HIGH, DEEP, DEEP + THICK, [*openings, shaft], self.plaster)
        scene.box((shaft[0], DEEP + THICK - 1, -2.0), (shaft[1], DEEP + THICK, DOOR_HIGH + 3.0), self.plaster)
        cut_block(scene, (0.0, DEEP, HIGH), (LONG, DEEP + THICK, HIGH + 0.6))
        self.base(((0.0, shaft[0]), (shaft[1], LONG)))
        scene.thing(2, 1)  # the picture rail
        scene.box((0.0, DEEP - 1.0, HIGH - 11.0), (LONG, DEEP, HIGH - 9.4), WOOD, 0.3)
        for column in WINDOWS:
            inside.window(scene, middle(column), DEEP, HALF, SILL, HEAD, self.plaster)
        for column in RADIATORS:
            inside.radiator(scene, middle(column), DEEP - 1.2)
        self.elevator(lift)
        self.notice(lift)
        for column in LAMPS:
            inside.sconce(scene, middle(column), DEEP, 66.0)

    def base(self, stretches):
        """The lobby's wooden base along the north wall: a foot, raised flats, a rail."""
        scene, y = self.scene, DEEP
        for x0, x1 in stretches:
            scene.thing(2, 1)
            scene.box((x0, y - 0.8, 0.0), (x1, y, BASE), WOOD)
            count = round((x1 - x0) / 16.0)
            for k in range(count):
                c, d = x0 + (x1 - x0) * k / count + 1.6, x0 + (x1 - x0) * (k + 1) / count - 1.6
                scene.box((c, y - 1.2, 5.0), (d, y, BASE - 2.2), blend(WOOD, WOOD_LIGHT, 0.35), 0.3)
            scene.box((x0, y - 1.4, 0.0), (x1, y, 2.4), WOOD_DARK, 0.2)
            scene.thing(2, 1)
            scene.box((x0, y - 1.7, BASE), (x1, y, BASE + 1.4), WOOD_LIGHT, 0.3)

    def notice(self, x):
        """OUT OF ORDER, taped over the gap of the elevator's doors."""
        scene, y = self.scene, DEEP
        scene.thing(2, 1)
        scene.box((x - 7.5, y - 0.6, 38.0), (x + 7.5, y - 0.3, 52.0), "e6dfcc")
        scene.thing(0, 0)
        for z, half in ((48.2, 4.0), (44.2, 2.2), (40.2, 5.4)):  # its three words
            scene.box((x - half, y - 0.8, z), (x + half, y - 0.55, z + 2.1), "9b3a30")

    def south_wall(self):
        """The wall one looks over, seen from behind: it is cut low, and its top runs along the room from end to end. The
        doorways are cut into it. Through them one sees the floor beyond: the flats' boards behind their shut doors, and at
        both ends the stairwells' landings, with no door."""
        scene, half = self.scene, 13.0
        doorways = sorted((middle(c) - half, middle(c) + half, c in STAIRS) for c in (*STAIRS, *APARTMENTS))
        x = 0.0
        for a, b, _open in [*doorways, (LONG, LONG, False)]:
            if a - x > 0.1:
                cut_block(scene, (x, -THICK, -2.0), (a, 0.0, LOW))
            x = b
        for a, b, is_open in doorways:
            if not is_open:
                self.framed(a, b)
            for c, d in ((a, a + 1.4), (b - 1.4, b)):  # the lining of the doorway, cut with the wall
                scene.thing(0, 0)
                scene.box((c, -THICK - 0.8, 0.0), (d, 0.8, LOW + 0.4), "a58a72", kind="cut")
            self.beyond(a, b, is_open)
            if is_open:
                scene.thing(1, 1)
                scene.box((a + 1.4, -THICK, -1.0), (b - 1.4, 0.0, 0.1), self.stones[1], 0.1)
                continue
            # The door, shut on the hallway's side, cut with the wall: its edge, lighter, over the panels it turns to the flat.
            for z0, z1, y0, y1, tone in ((-1.0, LOW - 0.3, -4.4, 0.0, LEAF), (LOW - 0.3, LOW, -4.4, 0.0, LEAF_EDGE)):
                scene.thing(1, 1)
                scene.box((a + 1.4, y0, z0), (b - 1.4, y1, z1), tone)
            wide = (b - a - 2.8) / 2
            for k in range(2):
                scene.thing(0, 0)
                c = a + 1.4 + k * wide
                scene.box((c + 2.0, -4.6, 0.4), (c + wide - 2.0, -4.4, LOW - 2.0), blend(LEAF, "2a1a14", 0.45))
        for column, (cloth, edge) in MATS.items():
            self.mat(middle(column), cloth, edge)
        self.by_the_doors()

    def beyond(self, a, b, is_open):
        """The floor beyond a doorway, which is lost in the dark after a step or two."""
        scene, rows = self.scene, 7 if is_open else 5
        for n in range(rows):
            y = -THICK - 0.3 - n * 5.0
            dark = min(1.0, (n / (rows - 1)) ** 1.2)
            for k in range(3 if is_open else 1):
                wide = (b - a - 2.8) / (3 if is_open else 1)
                x = a + 1.4 + k * wide
                tone = self.stones[(n // 2 + k) % 4] if is_open else blend("5b5048", "52473f", n % 2)
                scene.thing(1 if n < 4 else 0, 1 if n < 4 else 0)
                if self.burning and is_open and a < LONG / 2:
                    dark *= 0.35
                scene.box((x, y - 5.0, -1.0), (x + wide - 0.3, y - 0.2, 0.0), blend(tone, "18171c", dark), 0.1)

    def framed(self, a, b):
        """What shows of an apartment's door from the hallway: the wide casing on both sides of it, on its plinths, the wooden
        saddle on its threshold, and the light of the flat under it while there is power."""
        scene = self.scene
        for side, edge in ((-1, a), (1, b)):
            c, d = sorted((edge, edge + side * 5.0))
            scene.thing(2, 1)
            scene.box((c, 0.0, 0.0), (d, 2.4, LOW + 0.6), WOOD, 0.2)
            scene.box((min(edge, edge + side * 1.6), 0.0, 0.0), (max(edge, edge + side * 1.6), 3.2, LOW + 1.0), WOOD_LIGHT, 0.2)
            scene.thing(1, 1)
            scene.box((c - 0.5, 0.0, 0.0), (d + 0.5, 3.8, 3.2), WOOD_DARK, 0.2)
        scene.thing(2, 1)
        scene.box((a, -1.0, 0.0), (b, 5.0, 0.9), "a07c52", 0.3)
        scene.thing(0, 0)
        scene.box((a + 1.6, 0.1, 0.9), (b - 1.6, 1.5, 1.05), inside.UNDER_A_DOOR, kind="glow")

    def mat(self, x, cloth, edge):
        """A door mat of coir: its border, two stripes, and the short pile at its ends."""
        scene, near, far, half = self.scene, 7.0, 22.0, 12.5
        scene.thing(2, 1)
        scene.box((x - half, near, 0.1), (x + half, far, 0.9), edge, 0.2)
        scene.thing(0, 0)
        scene.box((x - half + 1.8, near + 1.8, 0.2), (x + half - 1.8, far - 1.8, 1.1), cloth, 0.2)
        for y in (near + 4.4, far - 4.4):
            scene.thing(0, 0)
            scene.box((x - half + 3.4, y - 0.7, 0.2), (x + half - 3.4, y + 0.7, 1.25), edge)

    def by_the_doors(self):
        """What the neighbors left at their doors: today's paper, folded, and a pair of rubber boots."""
        scene, x = self.scene, middle(APARTMENTS[-1]) + 20.5
        for up, turn in ((0.0, 0.0), (1.5, 0.6)):
            scene.thing(2, 1)
            scene.box((x - 4.5 + turn, 6.0, up), (x + 4.5 + turn, 12.6, up + 1.5), "d9d5c6", 0.3)
        scene.thing(0, 0)
        for y in (7.6, 9.0, 10.4):
            scene.box((x - 3.2, y - 0.25, 3.0), (x + 3.6, y + 0.25, 3.1), "7d7a72")
        x = middle(APARTMENTS[0]) - 21.0
        for a in (-2.6, 2.6):
            scene.thing(2, 1)
            scene.turned((x + a, 5.4, 1.0), [(1.7, 0.0), (1.7, 5.0), (2.1, 9.0), (2.1, 9.4)], "39463f", 14)
            scene.ball((x + a, 7.8, 1.5), (1.9, 3.6, 1.6), "39463f", around=14, down=10)

    def over_the_wall(self):
        """What one does not see: the rest of the south wall, the ceiling, the walls round the landings."""
        scene = self.scene
        scene.thing(0, 0)
        open_ = [(middle(c) - 13.0, middle(c) + 13.0, -2.0, DOOR_HIGH) for c in STAIRS]
        pierced(scene, 0.0, LONG, LOW + 1, HIGH, -THICK, -0.1, open_, self.plaster)
        scene.box((-THICK, -THICK, HIGH), (LONG + THICK, DEEP - 0.1, HIGH + 1), self.ceiling)
        for c in (*STAIRS, *APARTMENTS):
            x = middle(c)
            for a in (x - 14.6, x + 13.1):
                scene.box((a, -48.0, -2.0), (a + 1.5, -THICK, 90.0), self.plaster)
            scene.box((x - 14.0, -49.0, -2.0), (x + 14.0, -48.0, 90.0), self.plaster)
            scene.box((x - 14.0, -49.0, 90.0), (x + 14.0, -THICK, 91.0), self.ceiling)

    def elevator(self, x):
        """The lobby's elevator, at the size of a door beside her: two leaves of steel in a steel frame, a dial over them
        and the button beside."""
        scene, y, half, high = self.scene, DEEP, ELEVATOR_HALF, DOOR_HIGH + 3.0
        steel, light, dark = lobby.STEEL, lobby.STEEL_LIGHT, lobby.STEEL_DARK
        scene.thing(3, 2)
        scene.frame(x - half, x + half, 0.0, high, y - 1.6, y + 1.4, (3.0, 3.0, 0, 3.0), steel, 0.3)
        for side in (-1, 1):
            a, b = sorted((x + side * 0.15, x + side * (half - 3.0)))
            scene.thing(2, 2)
            scene.box((a, y + 0.6, 0.4), (b, y + 1.6, high - 3.0), dark, 0.15)
            scene.raised(a + 2.0, b - 2.0, 5.0, high - 8.0, y + 0.6, 0.4, 0.7, blend(dark, steel, 0.3))
        scene.thing(2, 1)
        scene.box((x - half, y - 2.4, 0.0), (x + half, y + 1.4, 0.35), light)
        scene.box((x - 6.0, y - 1.0, high + 2.0), (x + 6.0, y, high + 7.5), dark, 0.3)
        scene.box((x + half + 1.2, y - 0.8, 33.0), (x + half + 4.6, y, 41.0), light, 0.2)
        scene.ball((x + half + 2.9, y - 0.8, 37.0), (1.0, 0.5, 1.0), WOOD_DARK, around=10, down=6)

    def lath(self, a, b, color):
        ring = [(p, y, q + z) for p, y, q in (a, b) for y, z in ((y - 0.4, -0.7), (y - 0.4, 0.7), (y + 0.4, 0.7), (y + 0.4, -0.7))]
        self.scene.add(ring, [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)], color)

    def torn(self):
        """Where the ceiling tore off the wall: the plaster is gone up there, and the laths it was on show."""
        scene, y = self.scene, DEEP - 0.3
        edge = [(x, z + HIGH - 80.0) for x, z in TORN]
        scene.thing(3, 2)
        n = len(edge)
        points = [(x, d, z) for d in (y - 0.6, y + 0.2) for x, z in edge]
        scene.add(points, [tuple(range(n))], "4a3a2f")
        chance = random.Random(4)
        for k in range(9):
            z = HIGH - 22.4 + 2.5 * k
            over = [x for (x, p), (u, q) in zip(edge, edge[1:], strict=False) if (p - z) * (q - z) <= 0 for x in ((x + u) / 2,)]
            if len(over) < 2:
                continue
            a, b = min(over) + chance.uniform(0, 5), max(over) - chance.uniform(0, 5)
            gap = chance.uniform(a + 8, max(b - 14, a + 9)) if chance.random() < 0.6 else b
            for c, d in ((a, gap), (gap + chance.uniform(5, 11), b)):  # some are broken in two
                if d - c > 2:
                    scene.thing(1, 1)
                    tilt = chance.uniform(-0.7, 0.7)
                    self.lath((c, y - 1.2, z - tilt), (d, y - 1.2, z + tilt), chance.choice((LATH, "846544", "77593c")))

    def chandelier(self, x, y=58.0, z=81.0):
        """Three tulips on curved arms round a turned stem of brass, on a chain from its plate at the ceiling, high enough that
        she walks under it upright. The ceiling is not
        there to be seen, so the plate sits where the wall's upper edge runs behind it, over where the room's light ends: it and
        the chain have their own color and no shade."""
        scene, metal, dark, light = self.scene, lobby.METAL, lobby.METAL_DARK, inside.BRASS_LIGHT
        top = HIGH + (DEEP - y) * S / 0.766 - 3.6
        scene.thing(2, 1)
        scene.turned((x, y, top), [(0.8, 0.0), (2.2, 0.8), (5.6, 2.2), (6.2, 3.4), (6.2, 4.0)], dark, 24, kind="glow")
        inside.chain(scene, x, y, z + 14.0, top + 0.6, dark)
        scene.thing(3, 1)
        stem = [(0.4, 0.0), (1.5, 0.9), (0.8, 2.2), (2.6, 4.2), (3.4, 6.0), (2.8, 7.8), (1.3, 9.2), (1.8, 10.4), (1.1, 11.6), (1.7, 14.0), (0.9, 16.4), (0.6, 18.4)]
        scene.turned((x, y, z - 4.0), stem, metal, 22)
        scene.thing(0, 0)
        scene.turned((x, y, z + 1.7), [(3.55, 0.0), (3.55, 0.7)], light, 22)
        for turn in (0.5 * math.pi, 0.5 * math.pi + math.tau / 3, 0.5 * math.pi + 2 * math.tau / 3):
            c, s = math.cos(turn), math.sin(turn)
            path = [(2.6, 2.0), (5.6, -1.2), (9.2, 0.6), (12.6, 4.6), (15.0, 4.6), (15.8, 2.4)]
            scene.thing(2, 1)
            scene.tube([(x + c * r, y + s * r, z + up) for r, up in path], 0.8, metal, 10)
            scene.ball((x + c * 5.6, y + s * 5.6, z - 2.6), (0.9, 0.9, 1.3), dark, around=12, down=8)
            inside.shade(scene, x + c * 15.8, y + s * 15.8, z + 0.2, 0.92)


class Collapse:
    """The ceiling that has come down over two columns: its joists, its laths and its plaster in slabs, and their dust. There
    is no brick in it, since there is none in a ceiling. `West` and `EAST` are its columns' edges."""

    WEST, EAST = 8 * COLUMN, 10 * COLUMN

    def __init__(self, scene, plaster, seed=11):
        self.scene, self.plaster, self.chance = scene, plaster, random.Random(seed)
        self.dust()
        self.joists()
        self.slabs()
        self.laths()
        self.crumbs()

    def rise(self, x, y):
        """How high the heap lies there: from wall to wall, falling off to either side."""
        u = (x - self.WEST) / (self.EAST - self.WEST)
        edge = min(u, 1 - u)
        ragged = 0.06 * math.sin(y * 0.21 + (0 if u < 0.5 else 2)) + 0.04 * math.sin(y * 0.53)
        over = max(0.0, min(1.0, (edge + ragged) / 0.34))
        lumps = 2.4 * math.sin(x * 0.31 + y * 0.17) + 1.8 * math.sin(x * 0.13 - y * 0.29)
        lumps += 1.3 * math.sin(x * 0.9 + 1.0) * math.sin(y * 0.8) + 0.9 * math.sin(x * 1.7 + y * 1.3)
        high = (over**0.7) * (29.0 + 7.0 * math.sin(y * 0.05 + 0.4) + lumps)
        return high * (0.12 + 0.88 * min(1.0, max(0.0, y / 24.0)) ** 0.7)

    def dust(self):
        across, along, scene = 60, 80, self.scene
        points, faces = [], []
        for j in range(along + 1):
            for i in range(across + 1):
                x = self.WEST - 3 + (self.EAST - self.WEST + 6) * i / across
                y = DEEP * j / along
                points.append((x, y, self.rise(x, y) - 0.4))
        for j in range(along):
            for i in range(across):
                k = j * (across + 1) + i
                faces.append((k, k + 1, k + across + 2, k + across + 1))
        scene.thing(1, 1)
        scene.add(points, faces, "b3ada0")

    def beam(self, a, b, wide, high, color, line=2):
        """A squared timber from `a` to `b`."""
        from mathutils import Vector

        a, b = Vector(a), Vector(b)
        way = (b - a).normalized()
        side = way.cross(Vector((0, 0, 1))).normalized() * wide / 2
        above = side.cross(way).normalized() * high / 2
        points = [p + side * i + above * j for p in (a, b) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        self.scene.thing(line, 1)
        self.scene.add(points, [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)], color)

    def joists(self):
        w, tones = self.WEST, (JOIST, "7a5a40", "644833")
        lying = [
            ((w + 10, 97, 80), (w + 30, 20, 24)),
            ((w + 50, 98, 74), (w + 25, 34, 28)),
            ((w + 58, 60, 14), (w + 10, 10, 26)),
            ((w + 6, 64, 18), (w + 57, 84, 46)),
        ]
        for n, (a, b) in enumerate(lying):
            self.beam(a, b, 4.4, 7.4, tones[n % 3], 3)

    def slabs(self):
        """Plaster that came down in sheets: white paint on one side, gray on the other, the marks of the laths on it."""
        chance, scene = self.chance, self.scene
        from mathutils import Euler, Vector

        for n in range(26):
            x = chance.uniform(self.WEST + 9, self.EAST - 9)
            y = 6 + (n + 0.5) * (DEEP - 12) / 26 + chance.uniform(-4, 4)
            r = chance.uniform(6.5, 14.0)
            turn = Euler((chance.uniform(-0.55, 0.35), chance.uniform(-0.45, 0.45), chance.uniform(0, 6.28)))
            count = chance.choice((5, 6, 7))
            ring = []
            for k in range(count):
                a = math.tau * (k + chance.uniform(-0.28, 0.28)) / count
                ring.append((math.cos(a) * r * chance.uniform(0.75, 1.1), math.sin(a) * r * chance.uniform(0.7, 1.0)))
            at = Vector((x, min(max(y, 9), DEEP - 9), self.rise(x, y) + 2.6))
            painted = chance.random() < 0.62
            face = blend(lobby.CEILING, "ffffff", 0.1) if painted else "b9b2a3"
            for level, color in ((0.0, "aea799"), (1.7, face)):
                scene.thing(3, 2) if level == 0.0 else scene.thing(1, 1)
                low, high = (level, level + (1.7 if level == 0.0 else 0.35))
                points = [at + turn.to_matrix() @ Vector((p, q, z)) for z in (low, high) for p, q in ring]
                sides = [(k, (k + 1) % count, count + (k + 1) % count, count + k) for k in range(count)]
                scene.add(points, [*sides, tuple(range(count))[::-1], tuple(range(count, 2 * count))], color)
            if not painted:  # the ridges where the plaster was pressed between the laths
                for v in (-0.45, -0.1, 0.25):
                    ends = [at + turn.to_matrix() @ Vector((u * r, v * r, 2.2)) for u in (-0.6, 0.6)]
                    scene.thing(0, 0)
                    scene.tube(ends, 0.45, "958d7e", 5)

    def laths(self):
        """Thin strips of wood, broken, some still side by side."""
        chance = self.chance
        for _ in range(30):
            x, y = chance.uniform(self.WEST + 6, self.EAST - 6), chance.uniform(6, DEEP - 8)
            turn, long = chance.uniform(0, 3.14), chance.uniform(9, 17)
            a = (x - math.cos(turn) * long / 2, y - math.sin(turn) * long / 2)
            b = (x + math.cos(turn) * long / 2, y + math.sin(turn) * long / 2)
            z = self.rise(x, y) + 3.4
            tone = chance.choice((LATH, "8a6a46", "ab8a60"))
            self.beam((*a, z + chance.uniform(-2, 5)), (*b, z + chance.uniform(-2, 5)), 1.5, 0.6, tone, 1)

    def crumbs(self):
        """What rolled away from it, over the floor on both sides."""
        chance, scene = self.chance, self.scene
        for _ in range(46):
            side = chance.choice((-1, 1))
            edge = self.WEST + 4 if side < 0 else self.EAST - 4
            x, y, r = edge + side * chance.expovariate(0.16), chance.uniform(4, DEEP - 6), chance.uniform(0.7, 2.0)
            scene.thing(1, 1)
            scene.ball((x, y, r * 0.45), (r, r * 0.8, r * 0.6), chance.choice(("c9c4b6", "b0a99b", "dcd8cc")), 0.6, 0.0, around=6, down=4)


__all__ = ["CUT", "CUT_TOP", "Hallway"]
