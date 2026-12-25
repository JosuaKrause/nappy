"""Models each parent with the baby in their arms, and renders them standing, walking and running.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --threads 4 --python-exit-code 1 --python carry.py -- --who mother --out DIR

The parent is the one who pushes the stroller in the game: `upright.py` sets the mother up and `his.py` the father, and
their face, hair, clothes, size, legs, steps, camera, light and lines are used as they are. Changed here are the arms, how
far the back leans, where the head looks, and that there is a baby. The baby has the stroller's baby's colors.

Two holds are in it (`HOLDS`): `shoulder`, upright against the parent with its head at the left shoulder, and `arm`, lying
in the bend of the left arm. In both the left arm is under the baby and the right hand on it. An arm is as long as
when it pushes; each hand is laid flat on the blanket where `HOLDS` says, and every run prints how far hand and blanket
are apart, how far a standing foot slides and how long the arms are, and stops when one is off.
"""

import argparse
import json
import math
import runpy
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
UPRIGHT = EVIDENCE / "amber-tapir-her-torso-upright-2026-12-15"
HEADS = EVIDENCE / "golden-magpie-front-diagonals-2026-12-14"
sys.path[:0] = [str(UPRIGHT), str(HEADS)]
import upright  # noqa: E402  isort: skip  (it puts the folders of the figure on the path)
import figure  # noqa: E402
import mother  # noqa: E402
from bob import settings  # noqa: E402
from figure import ROUND, Cloth, Surface, curve, moved, ramp, toned, tube, unit  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

# How each gait is carried, in degrees: the lean of the back, how far the head is turned down and how far to the baby
# at the left, and how far the baby is drawn in, in pixels.
CARRIAGE = {
    "stand": {"lean": 3.0, "down": 24.0, "aside": 20.0, "close": 0.0},
    "walk": {"lean": 5.0, "down": 12.0, "aside": 6.0, "close": 0.0},
    "run": {"lean": 13.0, "down": 5.0, "aside": 0.0, "close": 0.5},
}
# Places are the ones of `figure.py` on a chest that stands straight: ahead, to the left, up. `line` is the middle of the
# wrapped body from its seat to its neck with its half widths, ahead and aside. `head` is the middle of the baby's head,
# `looks` the way its face looks and `crown` the way its crown points. Each hand has a place it is laid at, the way its
# fingers point and the side its elbow goes to. `HIS` is how far the father holds the baby from where she does.
HOLDS = {
    "shoulder": {
        "line": [((5.8, 0.0, 24.1), 0.8, 1.2), ((6.1, 0.1, 24.6), 2.5, 3.2), ((6.5, 0.4, 26.4), 3.0, 3.5), ((6.3, 1.1, 29.0), 2.65, 3.0), ((5.7, 1.9, 31.2), 2.2, 2.6), ((5.1, 2.4, 32.6), 1.6, 1.9)],
        "aside": (0.0, 1.0, 0.0),
        "head": (5.0, 3.1, 33.9),
        "looks": (0.35, -0.9, 0.15),
        "crown": (0.12, 0.18, 1.0),
        "R": {"at": (9.4, 0.9, 29.8), "fingers": (0.1, 0.75, 0.62), "elbow": (-0.2, -1.0, -0.75)},
        "L": {"at": (6.4, -1.0, 23.4), "fingers": (0.35, -0.95, 0.0), "elbow": (-0.6, 0.55, -1.0)},
        "feet": [((7.6, -1.5, 24.6), (0.75, -0.35, -0.6)), ((7.4, 1.9, 24.5), (0.7, 0.4, -0.65))],
    },
    "arm": {
        "line": [((9.0, -3.9, 26.2), 1.0, 1.0), ((8.8, -3.5, 26.2), 2.1, 2.0), ((8.0, -2.1, 26.3), 2.6, 2.5), ((7.0, 0.1, 26.5), 2.7, 2.6), ((6.0, 2.0, 26.9), 2.3, 2.3), ((5.5, 2.9, 27.1), 1.7, 1.7)],
        "aside": (1.0, 0.4, 0.0),
        "head": (5.6, 4.6, 28.6),
        "looks": (0.78, -0.02, 0.62),
        "crown": (-0.25, 0.8, 0.5),
        "R": {"at": (9.2, -1.9, 24.3), "fingers": (0.1, 0.95, 0.1), "elbow": (-0.6, -0.5, -1.0)},
        "L": {"at": (7.4, -0.4, 23.4), "fingers": (0.3, -0.95, 0.0), "elbow": (-0.2, 0.9, -0.7)},
        "feet": [],
    },
}
# How far, in degrees to the parent's left, the baby in the arm has its face turned in each view, so that it is seen
# from in front and from both sides of it; the other views see its cap. From one view to the next it turns less than the parent does.
FACES = {"front": -8.0, "side": -28.0, "front_diagonal": -28.0, "back_diagonal": -28.0, "back": 0.0}
FACES |= {"front_diagonal_west": 28.0, "side_west": 0.0, "back_diagonal_west": 0.0}
HIS = {"shoulder": (0.35, 0.3, -1.1), "arm": (0.35, 0.0, -1.1)}

BLANKET, STRIPE, CAP, SKIN = mother.BLANKET, mother.COVER, mother.BABY_CAP, "e8a878"
SKULL = (2.75, 2.65, 2.9)  # half the baby's head: ahead, aside, up
CANVAS = {"side": ((40, 54), (20, 46)), "front": ((24, 54), (12, 46))}
CANVAS |= {f"{end}_diagonal": ((34, 54), (17, 46)) for end in ("front", "back")} | {"back": CANVAS["front"]}
CANVAS |= {f"{view}_west": CANVAS[view] for view in ("side", "front_diagonal", "back_diagonal")}
REACHED = 2.0  # how far the middle of the palm is from the blanket's outside at most, in pixels of the picture


def frame(looks, crown):
    """The turn that takes a head that looks ahead to one that looks that way with its crown up there."""
    ahead = unit(np.array(looks, dtype=float))
    up = np.array(crown, dtype=float)
    up = unit(up - ahead * up.dot(ahead))
    return np.stack([ahead, np.cross(up, ahead), up], axis=1)


class Hold:
    """The baby in one hold, in the places of the chest, and where the hands lie on it."""

    def __init__(self, name, shift):
        self.name, self.told, self.shift = name, HOLDS[name], np.array(shift)
        self.turned = frame(self.told["looks"], self.told["crown"])
        self.head = np.array(self.told["head"]) + self.shift
        self.body = self.wrapped()
        self.outward = self.normals(self.body)

    def wrapped(self):
        """The blanket round the body, wound round it once so that its edge runs across in front."""
        keys = [(n / (len(self.told["line"]) - 1), *middle, ahead, aside) for n, (middle, ahead, aside) in enumerate(self.told["line"])]
        t = np.linspace(0.0, 1.0, 72)
        x, y, z, ahead, aside = curve(keys)(t).T
        rest = tube(np.stack([x, y, z], axis=1) + self.shift, ahead, aside, left=self.told["aside"])
        middle = rest.mean(axis=1, keepdims=True)
        # Where the cloth lies over itself it stands out, and folds run across the seat and the knees.
        edge = 0.9 + 1.5 * t[:, None]
        over = ramp(np.sin(ROUND[None, :] - edge), 0.0, 0.25) * 0.35
        folds = 0.16 * np.sin(5.0 * ROUND[None, :] + 9.0 * t[:, None]) + 0.12 * np.sin(17.0 * t[:, None] + 2.0 * np.cos(ROUND[None, :]))
        out = rest - middle
        long = np.maximum(np.linalg.norm(out, axis=2, keepdims=True), 1e-6)
        return rest + out / long * ((over + folds) * np.sin(np.pi * t[:, None]) ** 0.4)[..., None]

    @staticmethod
    def normals(grid):
        round_ = np.roll(grid, -1, axis=1) - np.roll(grid, 1, axis=1)
        out = unit(np.cross(round_, np.gradient(grid, axis=0)))
        return out if np.sum(out * (grid - grid.mean(axis=1, keepdims=True))) > 0.0 else -out

    def laid_at(self, name):
        """Where a palm lies on the blanket and the way out of it there."""
        far = np.linalg.norm(self.body - np.array(self.told[name]["at"]) - self.shift, axis=2)
        r, c = np.unravel_index(np.argmin(far[4:-4]), far[4:-4].shape)
        return self.body[r + 4, c], self.outward[r + 4, c]


HELD = {}


def baby_place(gait, name, frame_, frames):
    """How the baby's places on a straight chest are moved: it goes with the back's lean and not with its twist."""
    first = 8.0 * frame_ / frames
    lift = Matrix.Translation((0.0, 0.0, (gait.hips(first) - mother.HIP_REST) * mother.UPRIGHT))
    close = Matrix.Translation((-CARRIAGE[name]["close"], 0.0, 0.0))
    return lift @ mother.turning((0.0, 0.0, mother.WAIST), mother.turn("Y", gait.told("lean", first))) @ close


def head_place(baby, view):
    """The baby's place with its head turned to where `view` sees the face."""
    hold = HELD["hold"]
    middle = Vector(hold.head)
    turned = mother.turn("Z", FACES[view] if hold.name == "arm" else 0.0)
    return baby @ Matrix.Translation(middle) @ turned @ Matrix.Translation(-middle)


def posed(plain):
    """A stance with the baby in it and the head turned to it."""

    def pose(gait, frame_, frames):
        how = CARRIAGE[gait.name]
        mother.HEAD_DOWN = how["down"]
        stance, told = plain(gait, frame_, frames)
        top = stance["head"] @ Vector((-0.2, 0.0, mother.SKULL))
        aside = Matrix.Translation(top) @ mother.turn("Z", how["aside"]) @ Matrix.Translation(-top)
        stance["head"], stance["baby"] = aside @ stance["head"], baby_place(gait, gait.name, frame_, frames)
        stance["baby head"] = stance["baby"]
        reach(stance)
        for name in "RL":
            told[name]["elbow"] = round(stance[name]["bend"], 1)
        return stance, told

    return pose


def reach(stance):
    """Bends both arms so that each palm lies on the blanket."""
    hold = HELD["hold"]
    turned = np.array(stance["baby"])[:3, :3]
    for name in "RL":
        spot, out = hold.laid_at(name)
        spot, out = moved(spot, stance["baby"]), turned @ out
        fingers = turned @ np.array(hold.told[name]["fingers"], dtype=float)
        fingers = unit(fingers - out * fingers.dot(out))
        palm = spot + out * 0.5
        shoulder = Vector(stance[name]["shoulder"])
        elbow, bend = mother.bend_to(shoulder, Vector(palm), mother.UPPER_ARM, mother.FORE_ARM, Vector(hold.told[name]["elbow"]))
        stance[name] |= {"elbow": np.array(elbow), "hand": palm, "out": out, "fingers": fingers, "bend": bend}


def steadied(plain):
    """The baby and the hands go with the head, so that the two faces are the same pixels in each picture."""

    def both(stance, view):
        made = plain(stance, view)
        move = Matrix.Translation(made["head"].translation - stance["head"].translation)
        made |= {name: dict(stance[name]) for name in "RL"}
        made["baby"] = move @ stance["baby"]
        made["baby head"] = head_place(made["baby"], view)
        reach(made)
        return made

    return both


# ---------------------------------------------------------------- the hands ---


def hand_part(name, points, half, flat):
    """A tube over the hand's own places: along the fingers, to the thumb's side, away from the baby."""
    points, half = np.array(points, dtype=float), np.array(half, dtype=float)

    def laid(stance):
        arm = stance[name]
        across = np.cross(arm["out"], arm["fingers"])
        if name == "L":
            across = -across
        axes = np.stack([arm["fingers"], across, arm["out"]])
        return tube(points @ axes + arm["hand"], half * flat, half, left=across)

    return laid


def hands(dress, line, shade, turns_at):
    """An open hand on each side: a palm, four fingers that lie round the blanket, and a thumb."""
    made, plain = [], Cloth(dress.skin, 6.0, 6.0)
    t = np.linspace(0.0, np.pi, 16)
    for name in "RL":
        palm = np.stack([-0.2 - 1.75 * np.cos(t), np.zeros(16), np.full(16, 0.05)], axis=1)
        parts = [("hand", palm, 1.3 * np.sin(t) ** 0.6 + 0.01, 0.5)]
        for n, (side, long) in enumerate(((-0.95, 1.5), (-0.32, 1.95), (0.32, 2.0), (0.95, 1.7))):
            along = np.linspace(0.0, 1.0, 12)
            finger = np.stack([0.9 + long * along, side * (1.0 + 0.15 * along), -0.6 * along**2], axis=1)
            parts.append((f"finger{n}", finger, 0.4 * np.sqrt(1.0 - 0.9 * along**6), 1.0))
        along = np.linspace(0.0, 1.0, 12)
        thumb = np.stack([-0.9 + 1.9 * along, 0.9 + 1.1 * np.sin(1.4 * along), -0.35 * along], axis=1)
        parts.append(("thumb", thumb, 0.45 * np.sqrt(1.0 - 0.9 * along**6), 1.0))
        made += [Surface(f"{part}.{name}", f"hand.{name}", line, shade, plain, hand_part(name, points, half, flat), turns_at=turns_at) for part, points, half, flat in parts]
    return made


# ---------------------------------------------------------------- the baby ---


def carried(rest, part="baby"):
    return lambda stance: moved(rest, stance[part])


def ball(radii, low=-1.0, high=1.0, rows=40):
    """A part of an egg between two heights of it, its first column ahead."""
    z = np.sin(np.linspace(math.asin(low), math.asin(high), rows))
    wide = np.sqrt(np.maximum(1.0 - z**2, 1e-6))
    return np.stack([radii[0] * wide[:, None] * np.cos(ROUND), radii[1] * wide[:, None] * np.sin(ROUND), np.broadcast_to(radii[2] * z[:, None], (rows, len(ROUND)))], axis=2)


def baby_eye(hold, side):
    """An eye on one whole pixel of the game's picture, as the parent's are (`figure.Mark`), where it can be seen."""
    rings = np.linspace(0.02, 1.0, 6)[:, None]
    aside, over = [rings * np.sign(v) * np.abs(v) ** 0.6 * 0.46 for v in (np.cos(ROUND), np.sin(ROUND))]
    way = hold.turned @ unit(np.array((0.9, side * 0.42, 0.0)))
    middle = hold.turned @ np.array((2.45, side * 1.15, 0.2)) + hold.head

    def laid(stance):
        sight = stance["sight"]
        if sight.facing(np.array(stance["baby head"])[:3, :3] @ way) < 0.1:
            return np.tile(moved(hold.head, stance["baby head"]), (len(rings), len(ROUND), 1))
        at = moved(middle, stance["baby head"])
        x, y = sight.seen(at)
        at = at + sight.across * (math.floor(x) + 0.5 - x) - sight.up * (math.floor(y) + 0.5 - y) + sight.nearer * 1.2
        return at + aside[..., None] * sight.across + over[..., None] * sight.up

    return laid


def baby_head(hold):
    """The baby's head: round cheeks, a button nose, ears, and a knitted cap with a turned-up brim."""

    def on(rest):
        return carried(rest @ hold.turned.T + hold.head, "baby head")

    face = ball(SKULL)
    cheeks = np.exp(-(((face[..., 2] + 0.9) / 0.9) ** 2)) * ramp(face[..., 0], -0.5, 1.8)
    face[..., :2] *= 1.0 + 0.1 * cheeks[..., None]
    ear_rows = np.linspace(0.0, np.pi, 14)
    made = []
    skin_line = toned(SKIN, 0.78)
    look = Cloth(SKIN, 14.0, 7.0)
    for side in (32.0, 328.0):
        look.oval("ee9a78", (side, 0.36), (0.75, 0.55))
    made.append(Surface("baby.face", "baby", skin_line, 0.92, look, on(face), turns_at=-0.35))
    for name, side in (("R", -1.0), ("L", 1.0)):
        ear = np.stack([np.full(14, -0.2), np.full(14, side * 2.65), -0.2 - 0.6 * np.cos(ear_rows)], axis=1)
        made.append(Surface(f"baby.ear.{name}", "baby", skin_line, 0.9, Cloth(SKIN, 3.0, 3.0), on(tube(ear, 0.5 * np.sin(ear_rows) + 0.01, 0.4 * np.sin(ear_rows) + 0.01)), turns_at=-0.3))
        made.append(Surface(f"baby.eye.{name}", "baby", skin_line, 1.0, Cloth(figure.EYE, 3.0, 3.0), baby_eye(hold, side)))
    made.append(Surface("baby.nose", "baby", skin_line, 1.0, Cloth(toned(SKIN, 0.9), 3.0, 3.0), on(ball((0.35, 0.35, 0.3), rows=12) + (2.75, 0.0, -0.6))))
    made.append(Surface("baby.mouth", "baby", skin_line, 1.0, Cloth("b5584a", 3.0, 3.0), on(ball((0.25, 0.5, 0.2), rows=12) + (2.5, 0.0, -1.45))))
    # The cap goes further down behind than over the forehead.
    cap = ball(tuple(1.13 * r for r in SKULL), -0.42, 1.0, 44)
    back = ramp(-cap[..., 0], -1.4, 1.6)
    lowest = 1.95 - 3.0 * back
    cap[..., 2] = np.maximum(cap[..., 2], lowest)
    wool = Cloth(CAP, 16.0, 8.0)
    for at in range(0, 360, 24):
        wool.stroke(toned(CAP, 0.82), 0.3, (at, 0.3), (at, 0.98), pointed=False)
    cap_line = toned(CAP, 0.7)
    made.append(Surface("cap", "cap", cap_line, 0.8, wool, on(cap), turns_at=0.0))
    # The brim follows the cap's edge as a soft roll.
    low = 1.95 - 3.0 * ramp(-np.cos(ROUND) * SKULL[0] * 1.1, -1.4, 1.6)
    share = np.sqrt(np.maximum(1.0 - (low / (1.13 * SKULL[2])) ** 2, 0.05))
    edge = np.stack([1.13 * SKULL[0] * share * np.cos(ROUND), 1.13 * SKULL[1] * share * np.sin(ROUND), low + 0.25], axis=1)
    out = unit(edge * (1.0, 1.0, 0.0))
    turns = np.arange(24) * math.tau / 24
    roll = edge[:, None, :] + np.cos(turns)[None, :, None] * out[:, None, :] * 0.42 + np.sin(turns)[None, :, None] * np.array((0.0, 0.0, 0.62))
    roll = np.concatenate([roll, roll[:1]])
    made.append(Surface("cap.brim", "cap", cap_line, 0.85, Cloth(toned(CAP, 1.18), 5.0, 30.0), on(roll), turns_at=0.0))
    return made


def blanket_look():
    look = Cloth(BLANKET, 17.0, 12.0)
    dark, light, edge = toned(BLANKET, 0.76), toned(BLANKET, 1.12), 0.9 * 180.0 / math.pi
    along = 1.5 * 180.0 / math.pi
    # Its border runs across where the cloth ends over itself: a stripe of the stroller's blue beside the hem.
    for off, code, wide in ((7.0, dark, 0.45), (24.0, STRIPE, 0.75)):
        look.stroke(code, wide, *[(edge + off + along * t, t) for t in np.linspace(0.05, 0.97, 8)], pointed=False)
    for a, b, c in (((200, 0.2), (225, 0.4), (238, 0.62)), ((250, 0.15), (280, 0.3), (300, 0.5)), ((310, 0.2), (335, 0.42), (345, 0.7)), ((165, 0.35), (185, 0.55), (190, 0.8))):
        look.stroke(dark, 0.55, a, b, c)
    for a, b in (((212, 0.22), (236, 0.45)), ((262, 0.18), (292, 0.36)), ((322, 0.25), (346, 0.5))):
        look.stroke(light, 0.6, a, b)
    return look


def collar(hold):
    """The blanket's upper edge, turned down round the baby's neck."""
    end, before = hold.body[-6].mean(axis=0), hold.body[-26].mean(axis=0)
    along = unit(end - before)
    ring = hold.body[-13] - hold.body[-13].mean(axis=0)
    middle = hold.body[-13].mean(axis=0) + along * 0.4
    out = unit(ring)
    turns = np.arange(24) * math.tau / 24
    wave = 0.12 * np.sin(5.0 * ROUND)[:, None, None]
    roll = middle + ring[:, None, :] * 1.08 + np.cos(turns)[None, :, None] * out[:, None, :] * 0.6 + (np.sin(turns)[None, :, None] * 0.85 + wave) * along
    return np.concatenate([roll, roll[:1]])


def feet(hold):
    """Two feet in knitted boots of the cap's wool that look out of the blanket below."""
    made, t = [], np.linspace(0.0, 1.0, 20)
    for n, (at, way) in enumerate(hold.told["feet"]):
        way, wool = unit(np.array(way)), Cloth(toned(CAP, 1.2), 4.0, 4.0)
        wool.band(toned(CAP, 1.4), -1.0, 0.45)
        line = np.array(at) + hold.shift + np.outer(-0.8 + 2.9 * t, way) + np.outer(0.5 * np.clip(t - 0.5, 0.0, 1.0), (0.0, 0.0, 1.0))
        half = np.array([1.0, 1.05, 1.1, 0.95, 0.05])
        half = np.interp(t, [0.0, 0.4, 0.7, 0.92, 1.0], half)
        made.append(Surface(f"boot.{n}", f"boot{n}", toned(CAP, 0.7), 0.88, wool, carried(tube(line, half, half * 0.95, left=(0.3, 0.8, 0.5))), turns_at=0.0))
    return made


def hooded(hold):
    """The blanket drawn up over the back of the head, open round the face."""
    rest = ball(tuple(1.26 * r for r in SKULL), -0.98, 1.0, 60) - (0.25, 0.0, 0.0)
    way = unit(rest)
    round_the_face = np.degrees(np.arccos(np.clip(way @ unit(np.array((1.0, 0.0, -0.15))), -1.0, 1.0)))
    rest = rest * (1.0 - 0.3 * ramp(-round_the_face, -92.0, -86.0))[..., None]
    rest = rest * (1.0 + 0.06 * np.exp(-(((round_the_face - 96.0) / 6.0) ** 2)))[..., None]  # its hem
    look = Cloth(toned(BLANKET, 1.04), 20.0, 12.0)
    for at, end in ((130, 165), (180, 180), (230, 195)):
        look.stroke(toned(BLANKET, 0.8), 0.5, (at, 0.25), (end, 0.75))
    return Surface("blanket.hood", "blanket", toned(BLANKET, 0.5), 0.84, look, carried(rest @ hold.turned.T + hold.head, "baby head"), turns_at=0.0)


def baby(hold):
    line = toned(BLANKET, 0.5)
    return [
        Surface("blanket", "blanket", line, 0.82, blanket_look(), carried(hold.body), turns_at=0.0),
        Surface("blanket.collar", "blanket", line, 0.88, Cloth(toned(BLANKET, 1.1), 6.0, 16.0), carried(collar(hold)), turns_at=0.0),
        hooded(hold),
        *feet(hold),
        *baby_head(hold),
    ]


# ---------------------------------------------------------------- all of it ---


def checked(parent, gait, view, frames):
    """How far a standing foot slides, how far each hand is from the blanket and how long the arms are."""
    spots, apart, arms = [], 0.0, []
    for n in range(2 * frames):
        stance, _told = mother.pose(gait, n % frames, frames)
        spots.append(mother.sole_points(stance))
        stance = mother.steadied(stance, view)
        body = moved(HELD["hold"].body, stance["baby"]).reshape(-1, 3)
        for name in "RL":
            arm = stance[name]
            apart = max(apart, float(np.linalg.norm(body - arm["hand"], axis=1).min()))
            arms.append(np.linalg.norm(arm["shoulder"] - arm["elbow"]) + np.linalg.norm(arm["elbow"] - arm["hand"]))
    slid, stride = 0.0, gait.cycle * mother.HER_SIZE / frames
    for name, start in (("R", 0), ("L", frames // 2)):
        standing = [n for n in range(frames) if gait.stands(8.0 * n / frames)] if gait.cycle else []
        for end, sign in (("heel", 1.0), ("toe", -1.0)):
            counts = [n for n in standing if sign * gait.told("sole", 8.0 * n / frames) >= 0.0]
            stood = [spots[start + n][name][end] + np.array((stride * (start + n), 0.0, 0.0)) for n in counts]
            slid = max([slid, *(float(np.linalg.norm(spot - stood[0])) for spot in stood)])
    found = {"slides": round(slid, 3), "palm to blanket": round(apart, 3), "arm": [round(float(end(arms)), 3) for end in (min, max)], "arm pushing": round(mother.UPPER_ARM + mother.FORE_ARM, 3)}
    if slid >= 0.5 or apart > REACHED or max(arms) > mother.UPPER_ARM + mother.FORE_ARM + 0.001:
        raise SystemExit(f"{view}: {found}")
    return found


def main(options):
    """Renders the parent that is set up, in the hold that is asked for."""
    here = Path(mother.__file__).resolve().parent
    HELD["hold"] = Hold(options.hold, HIS[options.hold] if options.who == "father" else (0.0, 0.0, 0.0))
    whole, plain_gait = figure.surfaces, mother.Gait

    def surfaces(dress, far="L"):
        kept, old = [], None
        for part in whole(dress, far):
            if part.name in ("hand.R", "hand.L"):
                old = part
            else:
                kept.append(part)
        return [*kept, *hands(dress, old.line, old.shade, old.turns_at), *baby(HELD["hold"])]

    figure.surfaces = surfaces
    mother.pose, mother.steadied, mother.HER_CANVAS = posed(mother.pose), steadied(mother.steadied), CANVAS
    options.out.mkdir(parents=True, exist_ok=True)
    mother.bpy.ops.wm.read_factory_settings(use_empty=True)
    gaits = {}
    for name in options.gait or CARRIAGE:
        gaits[name] = plain_gait(here / f"{name}.json")
        gaits[name].name = name
        gaits[name].table["lean"] = [CARRIAGE[name]["lean"]] * len(gaits[name].table["lean"])
    counts = {"stand": 1, "walk": options.frames, "run": options.run_frames}
    parents = {far: mother.Parent(figure.MOTHER, far) for far in "LR"}
    first = next(iter(gaits.values()))
    for parent in parents.values():
        parent.stand(mother.pose(first, 0, counts[first.name])[0], "side")
    scene = mother.set_up()
    pens = {far: mother.Pen(scene, parent.rig, options.scale) for far, parent in parents.items()}
    report = {"who": options.who, "hold": options.hold, "her canvas": CANVAS, "checks": {}, "reach": {}}
    for view in options.view or mother.VIEWS:
        far, boxes = "R" if view.endswith("_west") else "L", {}
        for name, gait in gaits.items():
            report["checks"].setdefault(name, {})[view] = checked(parents[far], gait, view, counts[name])
            for n in options.only or range(counts[name]):
                stance, told = mother.pose(gait, n, counts[name])
                parents[far].stand(stance, view)
                mother.frame_up(scene, *CANVAS[view], options.scale)
                mother.save(options.out / f"{options.who}_{name}_{view}_{n}@{options.scale}x.png", pens[far].picture(options.out))
                boxes.setdefault(name, []).append(mother.reach_of(parents[far].rig))
                report.setdefault("elbows", {}).setdefault(name, [told["R"]["elbow"], told["L"]["elbow"]])
        report["reach"][view] = {name: mother.joined(found) for name, found in boxes.items()}
        print(view, report["reach"][view], {name: found[view] for name, found in report["checks"].items()}, flush=True)
        mother.held(view, mother.joined([box for found in boxes.values() for box in found]), CANVAS[view])
    (options.out / "report.json").write_text(json.dumps(report, indent=1) + "\n")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(prog="carry.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--who", choices=["mother", "father"], required=True)
    parser.add_argument("--hold", choices=list(HOLDS), default="arm", help="how the baby is held (arm)")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--view", action="append", choices=list(mother.VIEWS), help="one view (repeatable; all eight)")
    parser.add_argument("--gait", action="append", choices=list(CARRIAGE), help="one gait (repeatable; all three)")
    parser.add_argument("--frames", type=int, default=32, help="pictures of the walk's cycle (32)")
    parser.add_argument("--run-frames", type=int, default=32, help="pictures of the run's cycle (32)")
    parser.add_argument("--only", type=int, action="append", help="one picture of each cycle (repeatable)")
    parser.add_argument("--scale", type=int, default=16, help="times the game's size (16)")
    given = parser.parse_args(sys.argv[sys.argv.index("--") + 1 :])
    given.out = given.out.resolve()
    mother.main = lambda: main(given)
    if given.who == "mother":
        figure.COAT, figure.hood_laid = upright.COAT, upright.hood_laid
        mother.WAIST = upright.LAID["WAIST"]
        sys.argv = ["her.py", "--", "--set", f"AHEAD={upright.LAID['AHEAD']}", "--set", f"HIGH={upright.LAID['HIGH']}"]
        runpy.run_path(str(HEADS / "her.py"), run_name="__main__")
    else:
        sys.argv = ["his.py", "--"]
        runpy.run_path(str(HEADS / "his.py"), run_name="__main__")
