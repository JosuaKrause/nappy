"""Models the policeman on foot in Blender and renders him standing, walking, running and in his other poses.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python policeman.py -- --out DIR

One unit in the scene is one pixel of the game's picture. He stands over the origin on z = 0 and faces +x.
Every surface of him is a grid of points that is laid again over his joints for each picture, so no skin is
stretched, and a mark painted on a grid (the badge, the belt, the collar) keeps its place on the cloth. The
walk, the jog and the sprint come from `walk.json`, `jog.json` and `sprint.json` beside this file, the other
poses from `POSES` below.

How he is lit and how the lines are drawn from a second render follow the modelled pedestrian and the
modelled mother (speckled-magpie, golden-magpie). His badge and his baton are on his left, so every one of the eight directions
is rendered and none is mirrored.

For every picture it writes `<name>_<view>_<frame>.png`, the game's picture, each pixel the mean of its
block, and `<name>_<view>_<frame>@6x.png`, the same render at six times the size, which the game never shows.
`report.json` has the canvases, the anchors and what the checks measured. It stops when
a standing foot leaves the ground, when more than a pixel of a leg comes through the jacket, or when a pixel of
his face or his cap changes from one picture of a gait to the next in a view.
"""

import argparse
import json
import math
import sys
from pathlib import Path

import bpy
import numpy as np

# ---------------------------------------------------------------- the pictures ---

# How far the camera looks down from level: the modelled mother's, whom he runs after.
PITCH = 25.0
DOWN, UPRIGHT = math.sin(math.radians(PITCH)), math.cos(math.radians(PITCH))
# View name: how far he is turned from east, in degrees against the clock.
VIEWS = {"side": 0.0, "front_diagonal": -45.0, "front": -90.0, "front_diagonal_west": -135.0}
VIEWS |= {"side_west": 180.0, "back_diagonal_west": 135.0, "back": 90.0, "back_diagonal": 45.0}
SCALE, LARGE = 12, 6  # times the game's size: rendered, and kept large

# The game's colors of him (`art/events/policeman_*.svg`).
TUNIC, SLEEVE, TROUSERS, BLACK = "31497a", "263a63", "1f2740", "17171c"
CAP, BAND, SILVER = "22304f", "121218", "d8dde4"
SKIN, HAIR, EYE, LINE = "d9a878", "3a2b26", "221f28", "3b2d32"
SHADED, NOSE = "9c6f52", "c98f62"
SHADE = 0.8  # what a surface keeps of its color where it turns from the light
FAR = 0.8  # what the far leg keeps of it
LIGHT = np.array((-0.3, -0.5, 0.8)) / np.linalg.norm((-0.3, -0.5, 0.8))
OUTLINE, FOLD = 0.5, 0.7

# ---------------------------------------------------------------- his measures ---

# Heights are given as the picture has them and laid into the scene `1 / UPRIGHT` as high, so that the camera
# sees them at that height. Every other length is the scene's.


def up(height):
    return height / UPRIGHT


HIP_HIGH = up(16.6)
ANKLE, HEEL, BALL, TOE = 2.0, -2.2, 2.9, 5.0
HIP_WIDE, FEET_WIDE = 2.7, 3.0
THIGH = SHIN = 0.5 * (HIP_HIGH - ANKLE) + 0.02
WAIST, NAPE = up(17.5), up(26.6)
SHOULDER = np.array((-0.3, 6.7, up(24.6)))
SLEEVE_ROOT = np.array((-0.2, 4.4, up(25.6)))
UPPER_ARM, FORE_ARM = 6.8, 6.9  # to the elbow, and from it to the middle of the hand
HEM, COAT_TOP = 13.2, 27.4
BATON = 9.6

# ---------------------------------------------------------------- small tools ---


def ramp(value, low, high):
    t = np.clip((np.asarray(value, dtype=float) - low) / (high - low), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def curve(keys):
    """A smooth line through (place, value, ...) rows that never overshoots a row."""
    rows = np.array(sorted(keys), dtype=float)
    xs, ys = rows[:, 0], rows[:, 1:]
    slopes = np.diff(ys, axis=0) / np.diff(xs)[:, None]
    tangents = np.zeros_like(ys)
    tangents[0], tangents[-1] = slopes[0], slopes[-1]
    before, after = slopes[:-1], slopes[1:]
    same = before * after > 0.0
    tangents[1:-1][same] = (2.0 * before * after)[same] / (before + after)[same]

    def at(x):
        x = np.clip(np.atleast_1d(np.asarray(x, dtype=float)), xs[0], xs[-1])
        n = np.clip(np.searchsorted(xs, x, side="right") - 1, 0, len(xs) - 2)
        gap = (xs[n + 1] - xs[n])[:, None]
        t = (x - xs[n])[:, None] / gap
        a, b, ta, tb = ys[n], ys[n + 1], tangents[n] * gap, tangents[n + 1] * gap
        return (2 * t**3 - 3 * t**2 + 1) * a + (t**3 - 2 * t**2 + t) * ta + (3 * t**2 - 2 * t**3) * b + (t**3 - t**2) * tb

    return at


def unit(vectors):
    vectors = np.asarray(vectors, dtype=float)
    return vectors / np.maximum(np.linalg.norm(vectors, axis=-1, keepdims=True), 1e-9)


def toned(code, share):
    return "".join(f"{min(255, round(int(code[i : i + 2], 16) * share)):02x}" for i in (0, 2, 4))


def linear(code):
    channels = np.array([int(code[i : i + 2], 16) / 255.0 for i in (0, 2, 4)])
    return np.where(channels <= 0.04045, channels / 12.92, ((channels + 0.055) / 1.055) ** 2.4)


def turn(axis, degrees):
    """A turn about an axis, right-handed."""
    c, s = math.cos(math.radians(degrees)), math.sin(math.radians(degrees))
    return np.array({"X": ((1, 0, 0), (0, c, -s), (0, s, c)), "Y": ((c, 0, s), (0, 1, 0), (-s, 0, c)), "Z": ((c, -s, 0), (s, c, 0), (0, 0, 1))}[axis])


class Move:
    """A turn, then a shift."""

    def __init__(self, turned=None, to=(0.0, 0.0, 0.0)):
        self.turned, self.to = np.eye(3) if turned is None else np.asarray(turned), np.asarray(to, dtype=float)

    def __matmul__(self, other):
        if isinstance(other, Move):
            return Move(self.turned @ other.turned, self.turned @ other.to + self.to)
        return np.asarray(other) @ self.turned.T + self.to

    @staticmethod
    def about(point, turned):
        point = np.asarray(point, dtype=float)
        return Move(turned, point - turned @ point)


# ---------------------------------------------------------------- how he stands ---


class Gait:
    """One cycle of two steps, read from its table. A phase counts eighths of it, from the left foot's touch.

    `cycle` is the ground one cycle covers in the scene, over which a standing foot keeps its spot.
    """

    def __init__(self, path, cycle, bend=1.0):
        self.table, self.cycle, self.bend = json.loads(path.read_text()), cycle, bend
        self.until = self.table["stands_until"]
        # The foot comes as far ahead of him as it is behind him at the push, round the clip's own middle.
        self.reach = self.table["ball_at_mid_stance"] * HIP_HIGH + cycle * self.until / 16.0

    def told(self, column, phase):
        rows = np.array(self.table[column], dtype=float)
        at = (phase % 8.0) * len(rows) / 8.0
        before = math.floor(at + 1e-9)
        part = at - before
        return rows[before % len(rows)] * (1.0 - part) + rows[(before + 1) % len(rows)] * part

    def pose(self, frame, frames):
        first = 8.0 * frame / frames
        made = {"hips": float(self.told("hips", first)), "feet": self.table.get("feet_wide", FEET_WIDE)}
        for name in ("hip_turn", "shoulder_turn", "lean"):
            made[name] = float(self.told(name, first))
        for name, phase in (("L", first), ("R", (first + 4.0) % 8.0)):
            leg = {"sole": float(self.told("sole", phase)), "toes": float(self.told("toes", phase))}
            if phase <= self.until + 1e-6:
                leg["ball"] = self.reach - self.cycle * phase / 8.0
            else:
                leg |= {"thigh": float(self.told("thigh", phase)), "knee": float(self.told("knee", phase))}
            made[name] = {"leg": leg, "upper": self.told("upper_arm", phase), "fore": self.told("fore_arm", phase)}
        return made


def planted(ball, sole=0.0, aside=None):
    leg = {"ball": ball, "sole": sole, "toes": 0.0}
    return leg if aside is None else leg | {"aside": aside}


# His poses that stand still, in the same words: the arms' two bones are directions ahead, away from him, up.
# `baton` is where it points from his left hand, and without it hangs at his left hip.
POSES = {
    "waiting": {
        "hips": 1.0,
        "L": {"leg": planted(3.3), "upper": (-0.08, 0.2, -1.0), "fore": (0.22, 0.02, -1.0)},
        "R": {"leg": planted(2.5), "upper": (-0.08, 0.2, -1.0), "fore": (0.22, 0.02, -1.0)},
    },
    "alert": {
        "hips": 0.975,
        "feet": 3.7,
        "lean": 1.0,
        "L": {"leg": planted(4.6), "upper": (0.9, 0.5, 0.65), "fore": (0.8, 0.2, 1.0), "palm": True},
        "R": {"leg": planted(1.6), "upper": (-0.12, 0.3, -1.0), "fore": (0.25, 0.0, -1.0)},
    },
    "lunging": {
        "hips": 0.88,
        "feet": 1.8,
        "lean": 17.0,
        "shoulder_turn": 26.0,
        "hip_turn": 4.0,
        "L": {"leg": planted(-8.6, -38.0), "upper": (-0.75, 0.6, -0.45), "fore": (0.1, 0.75, -0.3)},
        "R": {"leg": planted(11.0), "upper": (0.95, 0.3, -0.05), "fore": (1.0, 0.2, 0.1)},
        "baton": (-0.35, 0.35, 1.0),
    },
    "gripping": {
        "hips": 0.94,
        "feet": 1.8,
        "lean": 8.0,
        "shoulder_turn": -24.0,
        "L": {"leg": planted(8.2, 8.0), "upper": (0.1, 0.3, -1.0), "fore": (0.45, 0.1, -0.8)},
        "R": {"leg": planted(-4.8, -30.0), "upper": (-0.72, 0.62, -0.1), "fore": (-0.8, 0.45, 0.35)},
        "baton": (0.5, 0.25, -1.0),
    },
}
# The views in which he does it with the other hand, as today's drawings do: the near hand seen from the side, and
# in a diagonal the one that stands clear of his cap and his body. The badge and the baton at his hip keep their side.
OTHER_HAND = {
    "alert": ("side", "back_diagonal", "front_diagonal_west"),
    "lunging": ("side_west", "front_diagonal", "back_diagonal_west"),
    "gripping": ("side_west", "back_diagonal", "front_diagonal_west"),
}
# Seen from the side the raised arm goes straight at her, so that the palm stands clear of his face.
ARM_FROM_THE_SIDE = {"upper": (0.95, -0.25, 0.75), "fore": (1.0, -0.3, 0.8), "palm": True}


def posed(name, view):
    """One of his still poses as it is drawn in a view."""
    pose = POSES[name]
    if name == "alert" and view.startswith("side"):
        pose = pose | {"L": pose["L"] | ARM_FROM_THE_SIDE}
    return changed(pose) if view in OTHER_HAND.get(name, ()) else pose


def changed(pose):
    """The same pose with his two sides exchanged."""
    made = pose | {"L": pose["R"], "R": pose["L"], "baton in": "R"}
    return made | {name: -pose[name] for name in ("hip_turn", "shoulder_turn") if name in pose}


# In a run and a chase he holds the baton up in his left hand: across the forearm, its tip ahead of the fist.
BATON_RUNNING = (0.25, 0.35, 1.0)


def bent(start, end, upper, lower, pole):
    """The joint between the two bones of a limb, on the side that `pole` points to."""
    way = end - start
    length = float(np.linalg.norm(way))
    if length >= upper + lower:
        raise SystemExit(f"a limb reaches {upper + lower:.2f} and is asked for {length:.2f}")
    along = (upper**2 - lower**2 + length**2) / (2.0 * length)
    way = way / length
    out = unit(np.asarray(pole, dtype=float) - way * np.dot(pole, way))
    return start + way * along + out * math.sqrt(upper**2 - along**2)


def foot_at(ball, sole, aside):
    """The ankle of a foot whose ball, or whose heel when the toes are up, is on the ground."""
    slope = math.radians(sole)
    hinge = HEEL if sole > 0.0 else BALL
    spot = ball - BALL + hinge
    return np.array((spot - hinge * math.cos(slope) - ANKLE * math.sin(slope), aside, -hinge * math.sin(slope) + ANKLE * math.cos(slope)))


def stand(pose):
    """Where every joint is, in the scene, when he faces +x."""
    lean, hip_turn, twist = (pose.get(name, 0.0) for name in ("lean", "hip_turn", "shoulder_turn"))
    wide = pose.get("feet", FEET_WIDE)
    hips = HIP_HIGH * pose["hips"]
    legs = {}
    for name, side in (("L", 1.0), ("R", -1.0)):
        leg = pose[name]["leg"]
        root = turn("Z", hip_turn) @ np.array((0.0, side * HIP_WIDE, 0.0))
        legs[name] = leg, root
        if "ball" in leg:
            ankle = foot_at(leg["ball"], leg["sole"], side * wide)
            flat = math.hypot(ankle[0] - root[0], ankle[1] - root[1])
            hips = min(hips, ankle[2] + math.sqrt(max(0.0, (THIGH + SHIN - 0.06) ** 2 - flat**2)))
    pelvis = Move(to=(0.0, 0.0, hips - HIP_HIGH)) @ Move(turn("Z", hip_turn))
    chest = pelvis @ Move.about((0.0, 0.0, WAIST), turn("Z", -hip_turn) @ turn("Y", lean) @ turn("Z", twist))
    # His face stays up and on the way he goes, and nods in no picture of a gait.
    head = chest @ Move.about((-0.4, 0.0, NAPE), turn("Z", -twist) @ turn("Y", 0.25 * pose.get("mean lean", lean) - lean))
    made = {"pelvis": pelvis, "chest": chest, "head": head, "hips": hips}
    for name, side in (("L", 1.0), ("R", -1.0)):
        leg, root = legs[name]
        hip = root + (0.0, 0.0, hips)
        sole, toes = leg["sole"], leg["toes"]
        if "ball" in leg:
            ankle = foot_at(leg["ball"], sole, side * wide)
            toes = max(sole, 0.0)
        else:
            thigh, shin = math.radians(leg["thigh"]), math.radians(leg["thigh"] - leg["knee"])
            ankle = hip + THIGH * np.array((math.sin(thigh), 0.0, -math.cos(thigh))) + SHIN * np.array((math.sin(shin), 0.0, -math.cos(shin)))
            ankle[1] = side * wide
            slope = math.radians(sole)
            ankle[2] += max(0.0, *(-(ankle[2] + end * math.sin(slope) - ANKLE * math.cos(slope)) for end in (HEEL, TOE)))
            reach = np.linalg.norm(ankle - hip)
            if reach > THIGH + SHIN - 0.05:
                ankle = hip + (ankle - hip) * (THIGH + SHIN - 0.05) / reach
        knee = bent(hip, ankle, THIGH, SHIN, (1.0, 0.0, 0.0))
        foot = Move(turn("Y", -sole), ankle) @ Move(to=(0.0, 0.0, -ANKLE))
        arm = pose[name]
        mirror = np.array((1.0, side, 1.0))
        shoulder = chest @ (SHOULDER * mirror)
        elbow = shoulder + UPPER_ARM * unit(np.array(arm["upper"])) * mirror
        fore = unit(np.array(arm["fore"])) * mirror
        made[name] = {
            "hip": hip,
            "knee": knee,
            "ankle": ankle,
            "foot": foot,
            "toes": foot @ Move.about((BALL, 0.0, 0.0), turn("Y", sole - toes)),
            "root": chest @ (SLEEVE_ROOT * mirror),
            "shoulder": shoulder,
            "elbow": elbow,
            "hand": elbow + FORE_ARM * fore,
            "fore": fore,
            "palm": arm.get("palm", False),
            "stands": "ball" in leg,
        }
    if "baton" in pose:
        holds = pose.get("baton in", "L")
        hand = made[holds]["hand"]
        way = unit(np.array(pose["baton"]) * (1.0, 1.0 if holds == "L" else -1.0, 1.0))
        made["baton"] = (hand - way * 1.9, hand + way * (BATON - 1.9))
    else:
        top = pelvis @ np.array((-2.6, 5.9, up(17.0)))
        made["baton"] = (top, top + BATON * unit((-0.16, 0.16, -1.0)))
    return made


# The edges of an eye, as turns from ahead round his head, and its height over the head's middle.
EYES, EYE_HIGH, EYE_ROUND = (11.8, 37.8), -0.85, 4.9


def steadied(stance, view):
    """The stance with his head moved by up to half a pixel each way, so that it stands on the game's pixels.

    The eye nearer the camera fills a row of them, and across two whole ones or, from the side, one. The head
    is turned the same in every picture of a gait, so his face and his cap are the same pixels in each and only
    move by whole ones; left where the body carries it, an eye would be dark in one picture and gone in the next.
    """
    facing = turn("Z", VIEWS[view])
    near = math.radians(1.0) * np.array(EYES) * (1.0 if view.endswith("_west") else -1.0)
    edges = SKULL + np.stack([EYE_ROUND * np.cos(near), EYE_ROUND * np.sin(near), np.full(2, up(EYE_HIGH))], axis=1)
    x, deep, high = np.mean((stance["head"] @ edges) @ facing.T, axis=0)
    y = deep * DOWN + high * UPRIGHT
    right = (math.floor(x) + 0.5 if view.startswith("side") else round(x)) - x
    move = np.array((right, 0.0, 0.0)) + (math.floor(y) + 0.5 - y) * np.array((0.0, DOWN, UPRIGHT))
    return stance | {"head": Move(to=facing.T @ move) @ stance["head"], "eye": (math.floor(x + right), math.floor(-y - (math.floor(y) + 0.5 - y)))}


# ---------------------------------------------------------------- his shapes ---

AROUND = 144
ROUND = np.arange(AROUND) * math.tau / AROUND
DEGREES = np.degrees(ROUND)
SIGNED = (DEGREES + 180.0) % 360.0 - 180.0  # 0 ahead, 90 at his left


def tube(middles, ahead, aside, left=(0.0, 1.0, 0.0)):
    """Rings round a bent line. A ring's first column is ahead of him and its second quarter at his left."""
    middles = np.asarray(middles, dtype=float)
    along = unit(np.gradient(middles, axis=0))
    left = np.broadcast_to(np.asarray(left, dtype=float), along.shape)
    across = unit(left - along * np.sum(left * along, axis=1, keepdims=True))
    front = np.cross(along, across)
    ring = np.cos(ROUND)[None, :, None] * front[:, None, :] * np.asarray(ahead)[:, None, None]
    ring = ring + np.sin(ROUND)[None, :, None] * across[:, None, :] * np.asarray(aside)[:, None, None]
    return middles[:, None, :] + ring


def limb(points, rounded, places):
    """A line through joints with its corners rounded. Place 1.5 is halfway from the second joint on."""
    made = []
    for place in places:
        joint = round(place)
        off = place - joint
        if 0 < joint < len(points) - 1 and abs(off) < rounded:
            before = points[joint] + (points[joint - 1] - points[joint]) * rounded
            after = points[joint] + (points[joint + 1] - points[joint]) * rounded
            t = (off + rounded) / (2.0 * rounded)
            made.append((1 - t) ** 2 * before + 2 * t * (1 - t) * points[joint] + t * t * after)
        else:
            n = min(int(place), len(points) - 2)
            made.append(points[n] + (points[n + 1] - points[n]) * (place - n))
    return np.array(made)


def painted(shape, base):
    return np.tile(linear(base), (*shape, 1))


def lay(colors, where, code):
    colors[np.broadcast_to(where, colors.shape[:2])] = linear(code)


class Surface:
    """One part: the group its line runs round, the color of each face, and where its grid is for a stance."""

    def __init__(self, name, group, laid, colors, shade=SHADE, turns_at=0.05):
        self.name, self.group, self.laid, self.colors, self.shade, self.turns_at = name, group, laid, colors, shade, turns_at


# Height, how far the tunic reaches ahead and behind, and to each side.
COAT = curve([(HEM, 4.7, -4.5, 6.3), (15.4, 4.3, -4.1, 5.8), (17.2, 4.1, -3.9, 5.5), (19.4, 4.3, -3.9, 5.8), (22.4, 4.7, -4.2, 6.6), (24.6, 4.4, -4.1, 6.7), (26.0, 3.4, -3.5, 5.3), (26.9, 2.5, -2.9, 3.3), (COAT_TOP, 2.1, -2.5, 2.4)])
BELT = (15.5, 17.9)


def tunic():
    heights = np.linspace(HEM, COAT_TOP, 140)
    ahead, behind, wide = COAT(heights).T
    cos, sin = [np.sign(v) * np.abs(v) ** 0.88 for v in (np.cos(ROUND), np.sin(ROUND))]
    rest = np.empty((len(heights), AROUND, 3))
    rest[..., 0] = ((ahead + behind) / 2.0)[:, None] + ((ahead - behind) / 2.0)[:, None] * cos
    rest[..., 1] = wide[:, None] * sin
    rest[..., 2] = up(heights)[:, None]
    # The belt stands a little out of the cloth.
    proud = 1.0 + 0.045 * ((heights > BELT[0]) & (heights < BELT[1]))
    rest[..., :2] *= proud[:, None, None]
    share_up = ramp(heights, 17.5, 22.0)[:, None, None]
    loose = ramp(-heights, -BELT[0], -HEM)[:, None]
    left = ramp(rest[..., 1], -2.4, 2.4)

    def laid(stance):
        made = (stance["chest"] @ rest) * share_up + (stance["pelvis"] @ rest) * (1.0 - share_up)
        low = HIP_HIGH - up(HEM)
        pushes = []
        for name in "LR":
            hip, knee = stance[name]["hip"], stance[name]["knee"]
            pushes.append((knee[0] - hip[0]) / max(hip[2] - knee[2], 4.0) * low)
        push = left * pushes[0] + (1.0 - left) * pushes[1]
        against = np.clip(np.sign(push) * np.cos(ROUND)[None, :] * 1.4, 0.0, 1.0)
        made[..., 0] += push * loose * (0.15 + 0.4 * against)
        made[..., 2] += 0.28 * np.abs(push) * loose * against
        # No thigh comes through: the cloth lies outside each of them, before and behind.
        for name in "LR":
            hip, knee = stance[name]["hip"], stance[name]["knee"]
            down = np.clip((hip[2] - made[..., 2]) / max(hip[2] - knee[2], 3.0), 0.0, 1.0)
            middle = hip + (knee - hip) * down[..., None]
            slope = THIGH / max(hip[2] - knee[2], 4.0)
            wide_ = 1.0 - np.clip((made[..., 1] - middle[..., 1]) / 3.5, -1.0, 1.0) ** 2
            reach = 3.0 * slope * np.sqrt(wide_) * ramp(down, 0.0, 0.2) * ramp(-heights, -15.6, -15.0)[:, None]
            cos_ = np.cos(ROUND)[None, :]
            made[..., 0] = np.where(cos_ > 0.1, np.maximum(made[..., 0], middle[..., 0] + reach - 8.0 * (reach < 0.05)), made[..., 0])
            made[..., 0] = np.where(cos_ < -0.1, np.minimum(made[..., 0], middle[..., 0] - reach + 8.0 * (reach < 0.05)), made[..., 0])
        return made

    high = ((heights[:-1] + heights[1:]) / 2.0)[:, None]
    round_ = (SIGNED + 180.0 / AROUND)[None, :]
    # Where a face is across his front, in pixels to his left.
    front = np.abs(round_) < 90.0
    across = wide[:-1, None] * np.sin(np.radians(round_))
    colors = painted((len(heights) - 1, AROUND), TUNIC)
    lay(colors, high < HEM + 0.45, toned(TUNIC, 0.7))
    # The seam behind, the front's closing.
    lay(colors, (np.abs(across) < 0.22) & ~front & (high > BELT[1]), toned(TUNIC, 0.72))
    # The white of the collar, open in a V, with the tie in it.
    open_ = np.clip((high - 21.6) * 0.52, 0.0, 2.4)
    lay(colors, front & (np.abs(across) < open_ + 0.45) & (high > 21.4), LINE)
    lay(colors, front & (np.abs(across) < open_), SILVER)
    lay(colors, front & (np.abs(across) < 0.55) & (high > 20.6), BLACK)
    lay(colors, (high > BELT[0]) & (high < BELT[1]), BLACK)
    lay(colors, front & (np.abs(across) < 1.25) & (high > BELT[0] + 0.25) & (high < BELT[1] - 0.25), SILVER)
    # The badge, a shield on his left breast.
    at, middle = across - 3.5, 21.9
    half = np.where(high > middle - 0.3, 1.25, 1.25 * np.clip((high - middle + 1.75) / 1.45, 0.0, 1.0))
    lay(colors, front & (np.abs(at) < half + 0.4) & (high > middle - 2.1) & (high < middle + 1.75), LINE)
    lay(colors, front & (np.abs(at) < half) & (high < middle + 1.35), SILVER)
    return Surface("tunic", "coat", laid, colors)


SLEEVE_ROUND = curve([(0.0, 1.3, 1.2), (0.5, 2.0, 1.8), (1.0, 2.3, 2.0), (1.5, 2.1, 1.9), (2.0, 1.95, 1.8), (2.5, 1.75, 1.7), (2.74, 1.7, 1.7)])


def sleeve(name):
    side = 1.0 if name == "L" else -1.0
    places = np.linspace(0.0, 2.74, 70)
    ahead, aside = SLEEVE_ROUND(places).T

    def laid(stance):
        arm = stance[name]
        return tube(limb([arm["root"], arm["shoulder"], arm["elbow"], arm["hand"]], 0.3, places), ahead, aside, (0.15, 1.0, 0.35 * side))

    colors = painted((len(places) - 1, AROUND), SLEEVE)
    lay(colors, ((places[:-1] + places[1:]) / 2.0)[:, None] > 2.62, toned(SLEEVE, 0.7))
    return Surface(f"sleeve.{name}", f"arm.{name}", laid, colors)


def hand(name):
    rows = np.linspace(0.0, math.pi, 28)

    def laid(stance):
        arm = stance[name]
        if arm["palm"]:  # open, bent up at the wrist, its flat to what is ahead of him
            middles = arm["hand"] + np.outer(-np.cos(rows) * 2.6 + 0.9, unit(arm["fore"] + (0.0, 0.0, 1.4)))
            return tube(middles, 1.35 * np.sin(rows) ** 0.7 + 0.01, 1.9 * np.sin(rows) ** 0.6 + 0.01)
        middles = arm["hand"] + np.outer(-np.cos(rows) * 1.75, arm["fore"])
        return tube(middles, 1.6 * np.sin(rows) ** 0.8 + 0.01, 1.5 * np.sin(rows) ** 0.8 + 0.01)

    return Surface(f"hand.{name}", f"hand.{name}", laid, painted((len(rows) - 1, AROUND), SKIN), 0.9)


LEG_ROUND = curve([(0.2, 1.7, 2.2), (0.65, 2.5, 2.3), (1.0, 2.2, 1.95), (1.4, 2.05, 1.8), (1.9, 1.85, 1.7)])


def leg(name, far):
    places = np.linspace(0.2, 1.93, 70)
    ahead, aside = LEG_ROUND(places).T

    def laid(stance):
        each = stance[name]
        made = tube(limb([each["hip"], each["knee"], each["ankle"]], 0.24, places), ahead, aside)
        # A raised thigh lies flat under the belt, so that the skirt of the tunic can go over it.
        under = stance["hips"] - HIP_HIGH + up(BELT[0] - 0.9)
        made[..., 2] = np.where(made[..., 0] > 1.5, np.minimum(made[..., 2], under), made[..., 2])
        return made

    return Surface(f"leg.{name}", f"leg.{name}", laid, painted((len(places) - 1, AROUND), toned(TROUSERS, FAR if far else 1.15)), 0.85)


SHOE = curve([(HEEL, 0.8, 1.8), (-1.8, 1.35, 2.9), (-0.8, 1.6, 3.5), (0.6, 1.6, 3.4), (1.6, 1.7, 2.7), (2.9, 1.75, 2.1), (4.0, 1.5, 1.7), (4.7, 1.0, 1.2), (TOE, 0.45, 0.7)])


def shoe(name):
    along = np.linspace(HEEL, TOE, 50)
    wide, high = SHOE(along).T
    cos, sin = np.cos(ROUND), np.sin(ROUND)
    above = np.clip(sin, 0.0, 1.0)
    rest = np.empty((len(along), AROUND, 3))
    rest[..., 0] = along[:, None]
    rest[..., 1] = wide[:, None] * np.sign(cos) * np.abs(cos) ** 0.6 * (1.0 - 0.2 * above)
    rest[..., 2] = np.where(sin > 0.0, 0.5 + (high[:, None] - 0.5) * above**0.85, 0.5 * (1.0 - np.abs(sin) ** 0.35))
    bend = ramp(along, BALL - 0.7, BALL + 0.7)[:, None, None]

    def laid(stance):
        return (stance[name]["foot"] @ rest) * (1.0 - bend) + (stance[name]["toes"] @ rest) * bend

    return Surface(f"shoe.{name}", f"shoe.{name}", laid, painted((len(along) - 1, AROUND), BLACK), None)


# The head over its middle, heights as the picture has them: ahead, behind, aside.
SKULL = np.array((0.3, 0.0, up(31.6)))
FACE = curve([(-5.5, 1.8, -0.4, 0.9), (-5.1, 3.2, -1.6, 2.4), (-3.8, 4.5, -3.4, 4.0), (-1.6, 4.9, -4.4, 4.9), (0.6, 4.9, -4.7, 5.0), (2.6, 4.6, -4.7, 4.9), (3.6, 3.6, -4.0, 4.2), (4.2, 1.0, -1.0, 1.2)])


def head():
    heights = np.linspace(-5.5, 4.2, 90)
    ahead, behind, wide = FACE(heights).T
    rest = np.empty((len(heights), AROUND, 3))
    rest[..., 0] = ((ahead + behind) / 2.0)[:, None] + ((ahead - behind) / 2.0)[:, None] * np.cos(ROUND)
    rest[..., 1] = wide[:, None] * np.sin(ROUND)
    rest[..., 2] = up(heights)[:, None]
    nose = np.exp(-((rest[..., 1] / 0.9) ** 2)) * (np.cos(ROUND) > 0.0)
    rest[..., 0] += nose * (1.5 * np.exp(-(((heights + 2.3) / 0.95) ** 2)))[:, None]
    high = ((heights[:-1] + heights[1:]) / 2.0)[:, None]
    round_ = (SIGNED + 180.0 / AROUND)[None, :]
    colors = painted((len(heights) - 1, AROUND), SKIN)
    # Hair over the ears and down to the collar: from behind there is nothing but hair under the cap.
    edge = 106.0 + 14.0 * ramp(-high, 1.0, 4.2)
    lay(colors, np.abs(round_) > edge - 6.0, LINE)
    lay(colors, np.abs(round_) > edge, HAIR)
    # The peak shades his brow, and his eyes are slits at the lower edge of the shade.
    front = np.abs(round_) < 80.0
    across = np.sin(np.radians(round_)) * EYE_ROUND
    lay(colors, front & (high > -0.55), SHADED)
    lay(colors, front & (np.abs(np.abs(across) - 2.0) < 1.0) & (np.abs(high - EYE_HIGH) < 0.6), EYE)
    lay(colors, (np.abs(across) < 0.5) & front & (np.abs(high + 2.9) < 0.45), NOSE)
    return Surface("head", "head", lambda stance: stance["head"] @ (rest + SKULL), colors, 0.9, -0.15)


# The cap: from the band up, how far it reaches ahead, behind and aside, and how high over the head's middle
# the ring is ahead and behind. It is worn level and its crown is wider than the band.
CROWN = curve([(0.0, 5.2, -5.2, 5.3, 1.5, 1.5), (0.28, 5.3, -5.3, 5.4, 3.3, 3.1), (0.3, 5.3, -5.3, 5.4, 3.35, 3.15), (0.55, 6.1, -5.9, 6.9, 6.0, 4.1), (0.62, 6.1, -6.0, 7.1, 6.4, 4.4), (0.7, 5.8, -5.7, 6.8, 6.6, 4.7), (0.85, 3.8, -3.8, 4.4, 6.4, 5.0), (1.0, 0.1, -0.1, 0.1, 5.9, 5.5)])


def cap():
    rows = np.linspace(0.0, 1.0, 110)
    ahead, behind, wide, high_front, high_back = CROWN(rows).T
    share = ((np.cos(ROUND) + 1.0) / 2.0)[None, :]
    rest = np.empty((len(rows), AROUND, 3))
    rest[..., 0] = ((ahead + behind) / 2.0)[:, None] + ((ahead - behind) / 2.0)[:, None] * np.cos(ROUND)
    rest[..., 1] = wide[:, None] * np.sin(ROUND)
    rest[..., 2] = up(high_front[:, None] * share + high_back[:, None] * (1.0 - share))
    middle = ((rows[:-1] + rows[1:]) / 2.0)[:, None]
    round_ = (SIGNED + 180.0 / AROUND)[None, :]
    colors = painted((len(rows) - 1, AROUND), CAP)
    lay(colors, middle < 0.29, BAND)
    lay(colors, (middle > 0.27) & (middle < 0.31), LINE)
    # The silver badge over the visor.
    reach = np.hypot(np.radians(round_) * 5.8, (middle - 0.44) * 11.0)
    lay(colors, (reach < 1.45) & (np.abs(round_) < 60.0), LINE)
    lay(colors, (reach < 1.05) & (np.abs(round_) < 60.0), SILVER)
    return Surface("cap", "cap", lambda stance: stance["head"] @ (rest + SKULL), colors, 0.8, 0.2)


def visor():
    """A curved peak over the eyes, a closed blade: out from the band and back under itself."""
    turns = np.radians(np.linspace(-66.0, 66.0, AROUND))
    out = np.concatenate([np.linspace(0.0, 1.0, 14), np.linspace(1.0, 0.0, 14)])
    under = np.concatenate([np.zeros(14), np.full(14, 0.45)])
    reach = 2.4 * np.cos(turns * 90.0 / 70.0) ** 0.6
    rest = np.empty((len(out), AROUND, 3))
    rest[..., 0] = np.cos(turns) * (4.9 + reach * out[:, None]) - 0.1
    rest[..., 1] = np.sin(turns) * (5.1 + reach * out[:, None] * 0.75)
    rest[..., 2] = up(2.5 - 0.5 * out[:, None] - under[:, None] - 0.5 * (1.0 - np.cos(turns)))
    return Surface("visor", "cap", lambda stance: stance["head"] @ (rest + SKULL), painted((len(out) - 1, AROUND), BAND), None)


def baton():
    rows = np.linspace(0.0, 1.0, 40)
    thick = np.where(rows < 0.22, 0.75, 0.85) * np.sqrt(np.clip(1.0 - np.abs(2.0 * rows - 1.0) ** 24, 0.02, 1.0))

    def laid(stance):
        start, end = stance["baton"]
        line = start + (end - start) * rows[:, None]
        return tube(line, thick, thick, (1.0, 0.3, 0.0))

    return Surface("baton", "baton", laid, painted((len(rows) - 1, AROUND), BLACK), None)


def surfaces(far):
    made = [tunic(), head(), cap(), visor(), baton()]
    for name in "LR":
        made += [sleeve(name), hand(name), leg(name, name == far), shoe(name)]
    return made


# ---------------------------------------------------------------- the scene ---


def material(name, code=None, shade=None, turns_at=0.05):
    """One flat color, or the colors painted on the faces in two flat steps."""
    made = bpy.data.materials.new(name)
    if made.node_tree is None:
        made.use_nodes = True
    nodes, links = made.node_tree.nodes, made.node_tree.links
    nodes.clear()
    out, glow = nodes.new("ShaderNodeOutputMaterial"), nodes.new("ShaderNodeEmission")
    links.new(glow.outputs[0], out.inputs["Surface"])
    if code is not None:
        glow.inputs["Color"].default_value = (*linear(code), 1.0)
        return made
    paint = nodes.new("ShaderNodeVertexColor")
    paint.layer_name = "paint"
    links.new(paint.outputs["Color"], glow.inputs["Color"])
    if shade is None:
        return made
    geometry, facing = nodes.new("ShaderNodeNewGeometry"), nodes.new("ShaderNodeVectorMath")
    facing.operation = "DOT_PRODUCT"
    facing.inputs[1].default_value = LIGHT
    links.new(geometry.outputs["Normal"], facing.inputs[0])
    lit = nodes.new("ShaderNodeMath")
    lit.operation = "GREATER_THAN"
    lit.inputs[1].default_value = turns_at
    links.new(facing.outputs["Value"], lit.inputs[0])
    steps = nodes.new("ShaderNodeMapRange")
    steps.inputs["To Min"].default_value = shade**2.2  # in linear light
    steps.inputs["To Max"].default_value = 1.0
    links.new(lit.outputs[0], steps.inputs["Value"])
    links.new(steps.outputs["Result"], glow.inputs["Strength"])
    return made


class Man:
    """His meshes, one set of them, laid anew for every picture."""

    def __init__(self, far):
        self.parts = surfaces(far)
        self.groups = sorted({part.group for part in self.parts})
        marks = {group: material(f"mark {group}", f"{n + 1:02x}0000") for n, group in enumerate(self.groups)}
        self.meshes = {}
        for part in self.parts:
            rows = part.colors.shape[0] + 1
            points = rows * AROUND
            quads = [(r * AROUND + i, (r + 1) * AROUND + i, (r + 1) * AROUND + (i + 1) % AROUND, r * AROUND + (i + 1) % AROUND) for r in range(rows - 1) for i in range(AROUND)]
            quads += [tuple(range(AROUND)), tuple((rows - 1) * AROUND + i for i in reversed(range(AROUND)))]
            mesh = bpy.data.meshes.new(part.name)
            mesh.from_pydata(np.zeros((points, 3)).tolist(), [], quads)
            paint = mesh.color_attributes.new("paint", "FLOAT_COLOR", "CORNER")
            flat = part.colors.reshape(-1, 3)
            corners = np.concatenate([np.repeat(flat, 4, axis=0), np.repeat(flat[:1], AROUND, axis=0), np.repeat(flat[-1:], AROUND, axis=0)])
            paint.data.foreach_set("color", np.concatenate([corners, np.ones((len(corners), 1))], axis=1).astype(np.float32).ravel())
            mesh.materials.append(material(part.name, None, part.shade, part.turns_at))
            mesh.shade_smooth()
            thing = bpy.data.objects.new(part.name, mesh)
            bpy.context.collection.objects.link(thing)
            self.meshes[part.name] = thing, mesh.materials[0], marks[part.group]
        self.grids = {}

    def stand(self, stance, view):
        facing = turn("Z", VIEWS[view])
        for part in self.parts:
            grid = part.laid(stance) @ facing.T
            self.grids[part.name] = grid
            mesh = self.meshes[part.name][0].data
            mesh.vertices.foreach_set("co", grid.astype(np.float32).ravel())
            mesh.update()

    def show(self, shown, marks=False):
        for thing, own, mark in self.meshes.values():
            thing.hide_render = not shown
            thing.data.materials[0] = mark if marks else own

    def box(self):
        """What his picture covers, in pixels from the spot he stands over, the outline included."""
        points = np.concatenate([grid.reshape(-1, 3) for grid in self.grids.values()])
        xs, ys = points[:, 0], -(points[:, 1] * DOWN + points[:, 2] * UPRIGHT)
        return [float(v) for v in (xs.min() - OUTLINE, ys.min() - OUTLINE, xs.max() + OUTLINE, ys.max() + OUTLINE)]


def set_up():
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.use_denoising = False
    scene.cycles.max_bounces = 0
    scene.render.film_transparent = True
    scene.render.dither_intensity = 0.0
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    camera = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    camera.data.type = "ORTHO"
    camera.data.clip_end = 1000.0
    scene.collection.objects.link(camera)
    scene.camera = camera
    return scene


def frame_up(scene, canvas, anchor):
    """Points the camera so that the spot he stands over falls on the anchor of the canvas."""
    from mathutils import Matrix, Vector

    above, back = Vector((0.0, DOWN, UPRIGHT)), Vector((0.0, -UPRIGHT, DOWN))
    middle = Vector((canvas[0] / 2.0 - anchor[0], 0.0, 0.0)) + above * (anchor[1] - canvas[1] / 2.0)
    camera = scene.camera
    camera.data.ortho_scale = max(canvas)
    camera.location = middle + back * 200.0
    camera.rotation_euler = Matrix((Vector((1.0, 0.0, 0.0)), above, back)).transposed().to_euler()
    scene.render.resolution_x, scene.render.resolution_y = canvas[0] * SCALE, canvas[1] * SCALE


def rendered(scene, path, samples, filtered):
    scene.cycles.samples, scene.cycles.filter_width = samples, filtered
    scene.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)
    picture = bpy.data.images.load(str(path))
    picture.alpha_mode = "STRAIGHT"
    picture.colorspace_settings.name = "Non-Color"
    width, height = picture.size
    pixels = np.empty(width * height * 4, dtype=np.float32)
    picture.pixels.foreach_get(pixels)
    bpy.data.images.remove(picture)
    path.unlink()
    return pixels.reshape(height, width, 4)


def save(path, pixels):
    height, width = pixels.shape[:2]
    made = bpy.data.images.new("finished", width, height, alpha=True)
    made.pixels.foreach_set(pixels.astype(np.float32).ravel())
    made.filepath_raw, made.file_format = str(path), "PNG"
    made.save()
    bpy.data.images.remove(made)


def moved(grid, dy, dx):
    made = np.zeros_like(grid)
    height, width = grid.shape[:2]
    made[max(dy, 0) : height + min(dy, 0), max(dx, 0) : width + min(dx, 0)] = grid[max(-dy, 0) : height + min(-dy, 0), max(-dx, 0) : width + min(-dx, 0)]
    return made


def round_about(width):
    reach = width * SCALE
    span = range(-math.ceil(reach), math.ceil(reach) + 1)
    steps = sorted((dy * dy + dx * dx, dy, dx) for dy in span for dx in span)
    return [(dy, dx) for far, dy, dx in steps if 0 < far <= reach * reach]


def picture(scene, man, folder):
    """Him as he stands, with his line round him and half of one on each side of every edge between two parts."""
    man.show(True)
    drawn = rendered(scene, folder / "pass.png", 4, 1.5)
    # One ray a pixel, so that no pixel holds a mixture of two marks.
    man.show(True, marks=True)
    marks = rendered(scene, folder / "pass.png", 1, 0.01)
    man.show(True)
    group = np.where(marks[..., 3] > 0.5, np.rint(marks[..., 0] * 255.0), 0).astype(int)
    solid = group > 0
    folded, grown = np.zeros_like(solid), solid.copy()
    for dy, dx in round_about(FOLD / 2.0):
        beside = moved(group, dy, dx)
        folded |= solid & (beside != 0) & (beside != group)
    for dy, dx in round_about(OUTLINE):
        grown |= moved(solid, dy, dx)
    line = np.array([int(LINE[i : i + 2], 16) / 255.0 for i in (0, 2, 4)] + [1.0], dtype=np.float32)
    whole = np.where((solid & ~folded)[..., None], drawn, line)
    whole[..., 3] = grown
    return whole, through_the_jacket(man, group), head_of(man, group)


def reduced(pixels, by):
    """Each pixel the mean of its block, weighted by alpha."""
    high, wide = pixels.shape[0] // by, pixels.shape[1] // by
    blocks = pixels.astype(np.float64).reshape(high, by, wide, by, 4)
    alpha = blocks[..., 3].mean(axis=(1, 3))
    colour = (blocks[..., :3] * blocks[..., 3:]).mean(axis=(1, 3))
    colour = np.divide(colour, alpha[..., None], out=np.zeros_like(colour), where=alpha[..., None] > 1e-9)
    levels = np.rint(np.dstack([colour, alpha]) * 255.0)
    levels[levels[..., 3] == 0] = 0
    return levels / 255.0


# ---------------------------------------------------------------- the checks ---


def through_the_jacket(man, group):
    """How much of a leg shows with the tunic both over and under it, in pixels of the game's picture."""
    coat = group == man.groups.index("coat") + 1
    legs = np.isin(group, [man.groups.index(f"leg.{name}") + 1 for name in "LR"])
    over, under = np.logical_or.accumulate(coat[::-1])[::-1], np.logical_or.accumulate(coat)
    return float((legs & over & under).sum()) / SCALE**2


def head_of(man, group):
    """The pixels of the game's picture that are his face and his cap alone, with no other part beside them."""
    his = np.isin(group, [man.groups.index(name) + 1 for name in ("head", "cap")])
    high, wide = (v // SCALE for v in group.shape)

    def blocks(grid):
        return grid.reshape(high, SCALE, wide, SCALE)

    other = blocks((group > 0) & ~his).any(axis=(1, 3))
    beside = np.logical_or.reduce([moved(other, dy, dx) for dy in (-1, 0, 1) for dx in (-1, 0, 1)])
    return blocks(his).all(axis=(1, 3)) & ~beside


def changes_of(pictures, heads, anchor, spots):
    """How much any pixel of his face and his cap changes over a gait's pictures, of 255, laid on his eyes.

    `spots` is where the near eye is in each picture, in whole pixels from the anchor. A pixel counts in the
    pictures in which no arm, coat or baton is at it.
    """
    size = 24
    laid = np.full((len(pictures), 2 * size, 2 * size, 3), np.nan)
    for n, (pixels, his, (x, y)) in enumerate(zip(pictures, heads, spots, strict=True)):
        rows, columns = np.nonzero(his)
        # A picture's rows run from its lowest to its highest.
        down = pixels.shape[0] - 1 - rows - anchor[1] - y
        laid[n, down + size, columns - anchor[0] - x + size] = pixels[rows, columns, :3]
    seen = np.isfinite(laid[..., 0]).sum(axis=0) > 1
    return float((np.nanmax(laid[:, seen], axis=0) - np.nanmin(laid[:, seen], axis=0)).max() * 255.0), int(seen.sum())


def feet_of(gait, frames):
    """How far the ball of a standing foot is off its spot on the ground he covers, and how far off the ground it is."""
    spots = {}
    for frame in range(frames):
        stance = stand(gait.pose(frame, frames))
        for name, start in (("L", 0), ("R", frames // 2)):
            count = (frame - start) % frames
            if stance[name]["stands"]:
                ball = stance[name]["foot"] @ np.array((BALL, 0.0, 0.0))
                heel = stance[name]["foot"] @ np.array((HEEL, 0.0, 0.0))
                spots.setdefault(name, []).append((count, ball + (gait.cycle * count / frames, 0.0, 0.0), min(ball[2], heel[2])))
    off = max(abs(spot[0] - min(each, key=lambda row: row[0])[1][0]) for each in spots.values() for _count, spot, _low in each)
    return {"pictures a foot stands in": len(spots["L"]), "off its spot": round(float(off), 3), "off the ground": round(float(max(abs(z) for each in spots.values() for _c, _s, z in each)), 3)}


def whole(boxes):
    """The smallest canvas of whole pixels that holds every box, as wide to one side of him as to the other."""
    half = math.ceil(max(max(-box[0], box[2]) for box in boxes) - 0.02)
    above, below = math.ceil(max(-box[1] for box in boxes) - 0.02), math.ceil(max(box[3] for box in boxes) - 0.02)
    return (2 * half, above + below), (half, above)


# ---------------------------------------------------------------- all of it ---

# The ground one cycle covers in the scene, over which a standing foot keeps its spot going east or west.
CYCLES = {"walk": 38.0, "jog": 121.3, "sprint": 86.7}
FRAMES = 8
# How much a pixel of his face and cap may change over the pictures of a gait, of 255: the rays' own scatter.
HEAD_KEEPS = 6.0


def main():
    here = Path(__file__).resolve().parent
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    names = [*POSES, *CYCLES]
    parser = argparse.ArgumentParser(prog="policeman.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--view", action="append", choices=list(VIEWS), help="one view (repeatable; all eight)")
    parser.add_argument("--only", action="append", choices=names, help="one pose or gait (repeatable; all of them)")
    options = parser.parse_args(given)
    out = options.out.resolve()
    out.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    men = {far: Man(far) for far in "LR-"}
    scene = set_up()
    report = {"pitch": PITCH, "canvas": {}, "anchor": {}, "through the jacket": {}, "the head changes": {}, "gaits": {}}
    wanted = options.only or names
    poses = {}
    for name in wanted:
        if name in POSES:
            poses[name] = {view: [steadied(stand(posed(name, view)), view)] for view in VIEWS}
            continue
        gait = Gait(here / f"{name}.json", CYCLES[name])
        rows, lean = [], float(np.mean(gait.table["lean"]))
        for frame in range(FRAMES):
            pose = gait.pose(frame, FRAMES) | {"mean lean": lean}
            if name != "walk":
                pose |= {"baton": BATON_RUNNING, "feet": 1.3}
            rows.append(stand(pose))
        poses[name] = {view: [steadied(stance, view) for stance in rows] for view in VIEWS}
        report["gaits"][name] = {"cycle": gait.cycle, "stands until": gait.until, "clip seconds": gait.table["seconds"], "feet": feet_of(gait, FRAMES)}
        if report["gaits"][name]["feet"]["off the ground"] > 0.01:
            raise SystemExit(f"{name}: a standing foot is off the ground")
        print(name, report["gaits"][name])
    for view in options.view or VIEWS:
        man = men["-" if view in ("front", "back") else "R" if view.endswith("_west") else "L"]
        for other in men.values():
            other.show(other is man)
        for name in wanted:
            boxes, worst = [], 0.0
            for stance in poses[name][view]:
                man.stand(stance, view)
                boxes.append(man.box())
            canvas, anchor = whole(boxes)
            report["canvas"].setdefault(name, {})[view], report["anchor"].setdefault(name, {})[view] = canvas, anchor
            pictures, heads = [], []
            for frame, stance in enumerate(poses[name][view]):
                man.stand(stance, view)
                frame_up(scene, canvas, anchor)
                pixels, out_of_it, his_head = picture(scene, man, out)
                worst = max(worst, out_of_it)
                pictures.append(reduced(pixels, SCALE))
                heads.append(his_head)
                save(out / f"{name}_{view}_{frame}.png", pictures[-1])
                save(out / f"{name}_{view}_{frame}@{LARGE}x.png", reduced(pixels, SCALE // LARGE))
            if worst > 1.0:
                raise SystemExit(f"{name}, {view}: {worst:.2f} px of a leg through the jacket")
            report["through the jacket"].setdefault(name, {})[view] = round(worst, 2)
            if name in CYCLES:
                off, counted = changes_of(pictures, heads, anchor, [stance["eye"] for stance in poses[name][view]])
                if off > HEAD_KEEPS or counted < 60:
                    raise SystemExit(f"{name}, {view}: his face or cap changes by {off:.1f} of 255 over {counted} pixels")
                report["the head changes"].setdefault(name, {})[view] = round(off, 1)
                print(f"{name}, {view}: his face and cap change by at most {off:.1f} of 255 over {counted} pixels")
            print(f"{name}, {view}: canvas {canvas}, anchor {anchor}, at most {worst:.2f} px of a leg through the jacket")
    (out / "report.json").write_text(json.dumps(report, indent=1) + "\n")


if __name__ == "__main__":
    main()
