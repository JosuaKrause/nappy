"""Renders what moves behind the houses' windows now and then, frame by frame, from the rooms of
`sandy-penguin-rooms-behind-the-windows-2026-12-22/homes.py`: the same rooms with one thing in them moved.

Run by Blender, with no window and nothing installed beside it, from the root of the repository:

    blender --background --factory-startup --threads 4 --python-exit-code 1 \
        --python moving.py -- --out DIR [--only NAME ...] [--samples N] [--card] [--list]

DIR gets NAME_FRAME.png at the game's size, on the canvas of every other window of the houses. `MOVES` has each mover's frames.
A light that goes on or off needs none: it is the window's lit and its dark picture. `shadow_dark` and `draft_dark` are the two windows
that no other house has, the plain curtain along the tub and the open sash, with the light off. `mirrored_` are those of the home the
other way round, `barred_` those behind the bars of a ground floor. The television's are of the home the other way round, where it is on
in the houses' own pictures, and `straight_film_` those of the other home, where a floor lamp burns when it is off. The cat is in one home.
"""

import argparse
import math
import random
import sys
from dataclasses import dataclass, replace
from pathlib import Path

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "sandy-penguin-rooms-behind-the-windows-2026-12-22"))

import homes  # noqa: E402  (it adds the folders of the models)

import kit  # noqa: E402
import make  # noqa: E402
import numpy as np  # noqa: E402
from drawing import EDGE, FINE, C, S, blend, rgb, save  # noqa: E402
from fronts import BRASS, SASH, TAU  # noqa: E402
from mathutils import Vector  # noqa: E402
from mathutils.bvhtree import BVHTree  # noqa: E402
from rooms import ROOM_SAMPLES, View  # noqa: E402


def posed(kind, **pose):
    """The room `kind` with these of its class's settings."""
    return type(kind.__name__, (kind,), pose)


# ---------------------------------------------------------------------------------- the television's light ---


class Film(homes.LivingRoom):
    """The living room lit by its television alone, at a moment of what is on: how strong its light is and what it does to a
    color. No screen is in sight."""

    shine, tint = 1.0, homes.SCREEN

    @classmethod
    def film(cls, _place, _mirrored):
        return True

    @classmethod
    def light(cls, _place, _mirrored):
        return cls.tint

    def lamp(self, x, y, z, power, size=2.0):
        super().lamp(x, y, z, power * self.shine, size)


# A film by its shots: most of it a middling blue, a night, a bright day, a room in lamplight, a gray street. The one in lamplight stays
# pale: next to the blue a red one would look like a police car's lights.
SHOTS = {
    "still": (1.0, homes.SCREEN),
    "night": (0.22, (0.80, 0.94, 1.22)),
    "day": (2.6, (1.04, 1.12, 1.18)),
    "indoors": (1.0, (0.95, 0.96, 0.98)),
    "street": (0.5, (0.88, 0.99, 1.06)),
}


# ---------------------------------------------------------------------------------- the pot that boils ---


class Boiling(homes.Kitchen):
    """The kitchen with the pot's lid lifted by `lift` at the side of the kettle, as the steam does."""

    lift = 0.0

    def pot(self, x, y):
        first = self.scene.now + 1
        super().pot(x, y)
        hinge, tilt = (y + 3.8, self.level + 28.2), self.lift / 7.6
        for (thing, *_rest), (points, _faces) in self.scene.parts.items():
            if thing in (first + 1, first + 2):  # the lid and its knob
                for k, (a, b, z) in enumerate(points):
                    u, v = b - hinge[0], z - hinge[1]
                    points[k] = (a, hinge[0] + u + v * tilt, hinge[1] + v - u * tilt)


@dataclass(frozen=True)
class Puff:
    """A puff of steam that leaves the pot at the frame `born`: from which side of the lid, how it drifts and how dense it is."""

    born: float
    side: float
    drift: float
    dense: float


class Plume:
    """The steam over the pot, `FRAMES` of it that begin again where they end. A puff rises, widens and thins until the hood
    draws it in."""

    FRAMES, LIFE = 24, 13.0
    LIDS = {8: 0.9, 9: 1.7, 10: 0.6, 12: 1.3, 13: 0.5}  # how far the lid is up, by frame
    POT, RIM, HOOD = (19.4, 48.6), 28.4, 43.0

    def __init__(self, seed=4):
        chance = random.Random(seed)
        self.puffs = [
            Puff(1.5 * k, chance.uniform(-3.4, 3.4), chance.uniform(-1.8, 1.8), chance.uniform(0.45, 0.8)) for k in range(16)
        ]
        self.puffs += [Puff(n + 0.3, -3.8, -1.6, 1.0) for n in (8.0, 9.0, 12.0)]  # what gets out where the lid is up

    def at(self, frame):
        """Its puffs now, each as (where in the room, how wide, how dense)."""
        made, (x, y) = [], self.POT
        for puff in self.puffs:
            age = (frame - puff.born) % self.FRAMES / self.LIFE
            if age < 1.0:
                sway = puff.drift * age + 0.9 * math.sin(TAU * (age * 0.9 + puff.side * 0.13))
                spot = x, y + puff.side * (1.0 - 0.35 * age) + sway * age, self.RIM + (self.HOOD - self.RIM) * age
                made.append((spot, 1.0 + 1.9 * age, puff.dense * min(1.0, 6 * age) * (1.0 - age) ** 0.7))
        return made


class Kept(kit.PartWithRoom):
    """A window whose front is rendered once for all frames of one mover: only what one sees of the room changes."""

    front, fronts = None, {}

    def __init__(self, build, *how):
        if self.front in self.fronts:
            fine, there = self.fronts[self.front]
            self.fine = fine.copy()
            self._look_in(build, *there)
        else:
            super().__init__(build, *how)

    def _look_in(self, build, *there):
        self.fronts.setdefault(self.front, (self.fine.copy(), there))
        super()._look_in(build, *there)


class Steamed(kit.RoomPicture):
    """The kitchen with steam in its air, seen by the room's own camera and hidden by what stands before it."""

    puffs, lid, where, rooms = (), 0.0, (), {}  # the room itself is rendered once for each way its lid is
    STEPS = ((0.14, 0.20), (0.34, 0.40), (0.62, 0.58))  # from so much steam on, so much of what is behind it goes white
    WHITE = "fbf4e2"

    def __init__(self, renders, samples):
        if (self.lid, *self.where) not in self.rooms:
            super().__init__(renders, samples)
            self.rooms[self.lid, *self.where] = self.fine, renders.plain("where")
        fine, where = self.rooms[self.lid, *self.where]
        self.fine = fine.copy()
        far = where[EDGE * FINE : -EDGE * FINE, EDGE * FINE : -EDGE * FINE, 1]
        high, wide = far.shape
        across = renders.west + EDGE + (np.arange(wide) + 0.5) / FINE
        rows = renders.foot + EDGE + (high - np.arange(high) - 0.5) / FINE
        steam = np.zeros((high, wide))
        for (x, y, z), size, dense in self.puffs:
            cloud = np.exp(-((across - x)[None, :] ** 2 + (rows - z * renders.c - y * renders.s)[:, None] ** 2) / (2 * size**2))
            steam += np.where(2000.0 + y * renders.c - z * renders.s < far, dense * cloud, 0.0)
        share = np.zeros_like(steam)
        for least, white in self.STEPS:
            share = np.where(steam >= least, white, share)
        self.fine[..., :3] = self.fine[..., :3] * (1 - share[..., None]) + rgb(self.WHITE) * share[..., None]


# ---------------------------------------------------------------------------------- the shadow on the shower's curtain ---


class Showering(homes.Bathroom):
    """The bathroom while somebody washes their hair. The curtain is drawn along the whole tub, which pulls its folds nearly flat and with
    them its stripes, and on is the lamp a shower has on its own wall, a round one of milk glass, and not the one at the
    mirror. It throws the shadow on the curtain; nobody is seen. `hands` is how much higher either hand is at the head, `up` how
    much higher either elbow, and `nod` how far the head leans, or None for nobody."""

    hands, up, nod = (0.0, 0.0), (0.0, 0.0), 0.0
    STANDS, LAMP, SHINES = (14.2, 35.8), (1.6, 36.0, 46.5), 2.0  # from the west wall, along the tub, and up; how strong it is
    ELBOWS = 6.8, 6.4  # how far out they are
    CLOTH = "efe9d8"  # the curtain's one color: on broad stripes one cannot make out a shadow. None leaves it its stripes

    def lamp(self, *_where):
        """The mirror's, which is off."""

    def tub_at_the_wall(self):
        begun = self.scene.now + 1
        super().tub_at_the_wall()
        rod, end, long, whole = self.scene.dx + self.WEST + 17.3, 47.4, 19.0, 40.0
        curtain = range(self.scene.now - 13, self.scene.now + 1)  # seven stripes and their rings
        for key in [key for key in self.scene.parts if key[0] in curtain and key[0] >= begun]:
            points, faces = self.scene.parts.pop(key)
            drawn = [(rod + (x - rod) * 0.3, end - (end - y) * whole / long, z) for x, y, z in points]
            kind = "shade" if key[3] == "cloth" else key[3]  # it is of plastic, and lets more light through than cloth does
            color = self.CLOTH if self.CLOTH and kind == "shade" else key[1]
            self.scene.parts[(key[0], color, key[2], kind)] = drawn, faces
        x, y, z = self.LAMP
        self.scene.thing(2, 1)
        self.scene.ball((self.WEST + x, y, self.level + z), (1.6, 3.0, 3.0), "fbfaf0" if self.on else homes.MILK,
                        kind="glow" if self.on else "solid")  # fmt: skip
        super().lamp(self.WEST + x + 1.0, y, z, self.SHINES, 0.5)
        self.scene.body = range(self.scene.now + 1, self.scene.now + 1)
        if self.on and self.nod is not None:
            self.somebody()
            self.scene.body = range(self.scene.body.start, self.scene.now + 1)

    def somebody(self):
        """1.6 m tall, plain shapes, who faces the curtain or the wall."""
        x, y = self.WEST + self.STANDS[0], self.STANDS[1]
        skin, foot = "b98d74", 3.4

        def limb(path, radii):
            self.scene.thing(0, 0)
            self.scene.tube([(x + a, y + b, self.level + foot + c) for a, b, c in path], radii, skin, 12)

        def lump(at, radii):
            self.scene.thing(0, 0)
            a, b, c = at
            self.scene.ball((x + a, y + b, self.level + foot + c), radii, skin)

        for side in (-1, 1):
            limb([(0, side * 2.0, 0), (0, side * 2.2, 10), (0, side * 1.9, 20)], [1.1, 1.3, 1.6])
        lump((0, 0, 23.5), (1.7, 3.0, 8.0))
        lump((0, 0, 30.2), (1.4, 3.7, 1.9))
        limb([(0, 0, 31), (0, self.nod * 0.5, 35)], [1.1, 1.1])
        lump((0, self.nod, 37.4), (1.9, 2.2, 2.7))
        for side, out, hand, elbow in zip((-1, 1), self.ELBOWS, self.hands, self.up, strict=True):
            path = [(0, side * 3.0, 30.8), (0.3, side * out, 34.8 + elbow), (0, side * 1.9 + self.nod, 38.0 + hand)]
            limb(path, [0.8, 0.7, 0.6])


class Shadowed(kit.RoomPicture):
    """The bathroom with the shadow on its curtain, one clear tone. `nobody` is whether this is the picture with no one in the
    tub, which all the others are laid on: there each point of the curtain that the body hides from half of the lamp is darker."""

    nobody, kept = False, {}
    TONE = 0.52

    def __init__(self, renders, samples):
        if self.nobody:
            super().__init__(renders, samples)
            self.kept.update(fine=self.fine, where=renders.plain("where"))
            return
        inner = (slice(EDGE * FINE, -EDGE * FINE),) * 2
        where = self.kept["where"][inner]
        things, scene = np.rint(where[..., 0]).astype(int), renders.scene
        curtain = [n for n in scene.things("shade") if n < min(scene.body)]  # and not the frosted pane, which comes later
        high, wide = things.shape
        body, dark = self._body(scene), np.zeros((high, wide), bool)
        (at, _power, size) = scene.lamps[0]
        lamp = [Vector(at) + Vector(off) * size for off in ((0, 0, 0), (0, 0.8, 0), (0, -0.8, 0), (0, 0, 0.8), (0, 0, -0.8))]
        for row, column in zip(*np.nonzero(np.isin(things, curtain)), strict=True):
            deep, level = where[row, column, 1] - 2000.0, renders.foot + EDGE + (high - row - 0.5) / FINE
            y, z = deep * renders.c + level * renders.s, level * renders.c - deep * renders.s
            spot = Vector((renders.west + EDGE + (column + 0.5) / FINE, y, z))
            hidden = sum(body.ray_cast(spot, (to - spot).normalized())[0] is not None for to in lamp)
            dark[row, column] = hidden > len(lamp) / 2
        self.fine = self.kept["fine"].copy()
        self.fine[..., :3] = np.where(dark[..., None], self.fine[..., :3] * self.TONE, self.fine[..., :3])

    @staticmethod
    def _body(scene):
        points, faces = [], []
        for key, (corners, sides) in scene.parts.items():
            if key[0] in scene.body:
                faces += [tuple(len(points) + n for n in side) for side in sides]
                points += corners
        return BVHTree.FromPolygons(points, faces)


# ---------------------------------------------------------------------------------- the cat on the sill ---


class Watching(homes.LivingRoom):
    """The living room with the cat on its sill, whose head is turned by `turn` and whose tail's end is `tail` up."""

    turn, tail = 0.0, 0.0

    def cat(self, x, y):
        since, scene = self.scene.now + 2, self.scene  # after the board it sits on
        super().cat(x, y)
        z, middle, c, s = self.z0 - 0.4, scene.dx + x, math.cos(self.turn), math.sin(self.turn)

        def put(a, b, up):
            if up > 7.25:  # the head turns on its neck
                b += 0.6
                return a * c - b * s + 1.3 * s, a * s + b * c - 0.6, up - 0.5 * abs(s)
            if a > 2.75 and up < 2.6:  # the tail
                t = (a - 2.4) / 4.0
                return a + 0.6 * self.tail * t * (1.4 - t), b, up + 8.0 * self.tail * t**1.5
            return a, b, up

        for key, (points, _faces) in scene.parts.items():
            if key[0] >= since:
                moved = [put(p - middle, q - y, r - z) for p, q, r in points]
                points[:] = [(middle + a, y + b, z + up) for a, b, up in moved]
        if self.turn:  # its muzzle, which one does not tell from the head as long as it looks out
            scene.thing(0, 0)
            scene.ball((x + 2.6 * s, y - 0.6 - 1.8 * c, z + 8.2), (1.0, 1.0, 0.8), homes.FURS["cat"], around=12, down=8)


# ---------------------------------------------------------------------------------- the curtain at an open window ---


class Airing(homes.Bedroom):
    """The bedroom with one window open, its lower sash pushed up by 60 cm, and its curtains let down from their ties. `breath` is
    how far the draft blows them into the room and `phase` where the wave in them is."""

    breath, phase = 0.0, 0.0
    HANGS = homes.Bedroom.HANGS | {
        ("bedroom_drawers", False): homes.Hung("a87f9a", "straight", 5.0),
        ("bedroom_drawers", True): homes.Hung("e6cf9c", "straight", 5.0, box=homes.YELLOW),
    }
    PUSHED = 15.0

    def sashes(self):
        """As the family's, the lower one higher, and before the gap a pane that is there for `Aired` alone."""
        scene, half, z0, z1 = self.scene, self.WIDE / 2, self.z0, self.z1
        middle, off = (z0 + z1) / 2, self.PUSHED
        scene.thing(4, 2)
        scene.frame(-half, half, z0 - 0.2, z1, 1.0, 5.4, (1.1, 1.1, 0.8, 1.0), blend(SASH, "000000", 0.12), 0.15)
        a, b = -half + 1.0, half - 1.0
        for low, high, y, lean in (
            (middle - 0.6, z1 - 0.8, 1.6, 0.012),
            (z0 + 0.4 + off, middle + 0.8 + off, 3.5, -0.008),
        ):
            scene.thing(3, 2)
            scene.frame(a, b, low, high, y, y + 1.5, (1.5, 1.5, 1.7, 1.4), SASH, 0.2)
            scene.box((-0.45, y + 0.1, low), (0.45, y + 1.4, high), SASH, 0.12)
            for side in (-1, 1):
                p, q = sorted((side * 0.4, side * (half - 2.4)))
                scene.thing(0, 0)
                scene.glass(p, q, low + 1.4, high - 1.2, y + 0.6, lean=lean * side)
        for side in (-5, 5):  # the two lifts
            scene.thing(1, 1)
            scene.box((side - 1.1, 2.9, z0 + off + 1.1), (side + 1.1, 3.6, z0 + off + 1.6), BRASS)
        scene.thing(0, 0)
        scene.glass(a + 0.1, b - 0.1, z0 + 0.6, z0 + off + 0.4, 4.1)

    def curtains(self, hung):
        if hung.how != "straight":
            super().curtains(hung)
            return
        half, rod, foot = self.WIDE / 2, self.z1 + 1.8, self.z0 - 4.0
        self.scene.thing(2, 1)
        self.scene.tube([(-half - 7.5, 9.6, rod), (half + 7.5, 9.6, rod)], 0.5, homes.BRASS_DARK)
        for side in hung.sides:
            blown = self.breath * (1.0 if side < 0 else 0.72)

            def cloth(u, v, side=side, blown=blown):
                loose = v**1.6
                wave = math.sin(TAU * (0.8 * v - self.phase) + side * 0.6)
                reach = (6.0 + hung.wide) * (1.0 + 0.62 * blown * loose * (1.0 + 0.35 * wave))
                fold = (1.1 + 0.5 * blown * loose) * math.sin(TAU * u * 5.0 + side)
                into = blown * loose * (8.0 + 2.5 * wave) * (0.35 + 0.65 * u)
                return (side * (half + 6.0 - reach * u), 9.6 + fold + into, rod + (foot - rod) * v + 0.35 * into * u)

            self.scene.thing(3, 2)
            self.scene.sheet(60, 26, cloth, hung.curtains)


class Aired(Kept):
    """A window that stands open: in its gap is no glass, so nothing of the street is mirrored there."""

    def _look_in(self, build, glass, corner, down, how):
        panes, lines, mirrored = glass
        _scene, room = build()
        top = (room.z0 + room.PUSHED + 0.4) * C + 4.1 * S - corner[1]
        mirrored = mirrored.copy()
        mirrored[round(mirrored.shape[0] - top * FINE) :] = 0.0
        super()._look_in(build, (panes, lines, mirrored), corner, down, how)


# ---------------------------------------------------------------------------------- the frames ---


@dataclass(frozen=True)
class Frame:
    """One picture of a window in which something moves: the window, its room as it is then, and what else the picture needs."""

    view: View
    part: type = Kept
    room: type = kit.RoomPicture

    def picture(self, out, samples):
        view, plain, ordinary = self.view, kit.RoomPicture, kit.PartWithRoom
        kit.PartWithRoom = posed(self.part, front=(view.windows[view.which].shows, view.lit, view.mirrored, view.barred))
        kit.RoomPicture = self.room
        try:
            return view.picture(out, samples)
        finally:
            kit.RoomPicture, kit.PartWithRoom = plain, ordinary


def pot(frame, mirrored=False, barred=False):
    """The kitchen at one frame of its steam, `None` before anything boils; `mirrored` in the home the other way round, `barred` behind
    a ground floor's bars."""
    plume, view = Plume(), View(homes.Kitchen, homes.Kitchen.WINDOWS[2], 0, "", True, barred, mirrored)
    kind = posed(Boiling, lift=plume.LIDS.get(frame, 0.0))
    place, level = view.windows[0], kit.up(64) + 1.5
    puffs = tuple(  # as `Room.room` turns the room for a window in its west wall
        ((make.MIDDLE + (y - place.at if mirrored else place.at - y), x - kind.WEST + homes.INSIDE, level + z), size, dense)
        for (x, y, z), size, dense in (() if frame is None else plume.at(frame))
    )
    return Frame(replace(view, kind=kind), room=posed(Steamed, puffs=puffs, lid=kind.lift, where=(mirrored, barred)))


def film(mirrored, barred):
    """The two windows of the living room at each shot, and with the television off."""
    made, front = {}, homes.LivingRoom.WINDOWS[0]
    for which, window in enumerate(("shelves", "doorway")):
        for shot, (shine, tint) in SHOTS.items():
            made[f"film_{window}_{shot}"] = Frame(View(posed(Film, shine=shine, tint=tint), front, which, "", True, barred, mirrored))
        if not mirrored:  # the other home's are the houses' own pictures
            made[f"film_{window}_dark"] = Frame(View(Film, front, which, "", False, barred, mirrored))
    return made


def shadow(mirrored, barred):
    """The shower's window, first with nobody, which the others are laid on."""
    made, bath = {}, View(homes.Bathroom, homes.Bathroom.WINDOWS[2], 0, "", True, barred, mirrored)
    washing = (((0.0, 0.0), (0.0, 0.0), 0.0), ((1.2, -0.8), (1.0, -0.6), 0.3), ((1.8, -1.4), (1.6, -0.8), 0.6),
               ((0.4, 0.6), (0.2, 0.6), 0.1), ((-1.0, 1.6), (-0.8, 1.4), -0.4), ((-0.6, 1.0), (-0.4, 0.8), -0.3))  # fmt: skip
    made["shadow_nobody"] = Frame(replace(bath, kind=posed(Showering, nod=None)), room=posed(Shadowed, nobody=True))
    for n, (hands, elbows, nod) in enumerate(washing):
        made[f"shadow_{n}"] = Frame(replace(bath, kind=posed(Showering, hands=hands, up=elbows, nod=nod)), room=Shadowed)
    made["shadow_dark"] = Frame(replace(bath, kind=posed(Showering, nod=None), lit=False))
    return made


def cat(barred):
    """The cat on the sill of one home's living room."""
    made, sill = {}, View(homes.LivingRoom, homes.LivingRoom.WINDOWS[1], 1, "", True, barred)
    looks = {"still": (0.0, 0.0), "turning": (-0.6, 0.0), "aside": (-1.25, 0.0), "tail_1": (-1.25, 0.45), "tail_2": (-1.25, 1.0),
             "tail_3": (-1.25, 0.7)}  # fmt: skip
    for name, (turn, tail) in looks.items():
        made[f"cat_{name}"] = Frame(replace(sill, kind=posed(Watching, turn=turn, tail=tail)))
    return made


def draft(mirrored, barred):
    """The bedroom's open window through one breath of air, and with its light off."""
    made, bed = {}, View(homes.Bedroom, homes.Bedroom.WINDOWS[0], 0, "", True, barred, mirrored)
    breaths = (0.0, 0.22, 0.55, 0.85, 1.0, 0.88, 0.95, 0.7, 0.45, 0.25, 0.1)
    for n, breath in enumerate(breaths):
        made[f"draft_{n:02}"] = Frame(replace(bed, kind=posed(Airing, breath=breath, phase=n / 6.0)), Aired)
    made["draft_dark"] = Frame(replace(bed, kind=posed(Airing), lit=False), Aired)
    return made


def moves():
    """Every frame by its name."""
    made = {}
    for barred in (False, True):
        bars = "barred_" if barred else ""
        made |= {f"{bars}{name}": frame for name, frame in film(True, barred).items()}
        made |= {f"{bars}straight_{name}": frame for name, frame in film(False, barred).items()}
        if not barred:
            made["pot_still"] = pot(None)
        made |= {f"{bars}{name}": frame for name, frame in cat(barred).items()}
        for mirrored in (False, True):
            home = bars + ("mirrored_" if mirrored else "")
            made |= {f"{home}pot_{n:02}": pot(n, mirrored, barred) for n in range(Plume.FRAMES)}
            made |= {f"{home}{name}": frame for name, frame in (shadow(mirrored, barred) | draft(mirrored, barred)).items()}
    return made


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, help="the folder the frames go to")
    parser.add_argument("--only", nargs="*", help="the frames whose names begin with one of these")
    parser.add_argument("--samples", type=int, default=ROOM_SAMPLES, help=f"rays of light to a fine pixel, {ROOM_SAMPLES} if not given")
    parser.add_argument("--card", action="store_true", help="render on the graphics card, through CUDA")
    parser.add_argument("--list", action="store_true", help="name the frames and render nothing")
    options = parser.parse_args(argv)
    made = {name: frame for name, frame in moves().items() if options.only is None or name.startswith(tuple(options.only))}
    if options.list:
        print("\n".join(made))
        return
    if options.out is None:
        parser.error("--out is needed")
    if not made:
        parser.error("no such frame")
    kit.Rendered.CARD = options.card
    options.out.mkdir(parents=True, exist_ok=True)
    for name, frame in made.items():
        save(frame.picture(options.out, options.samples), options.out / f"{name}.png")
        print("made", name, flush=True)


if __name__ == "__main__":
    main()
