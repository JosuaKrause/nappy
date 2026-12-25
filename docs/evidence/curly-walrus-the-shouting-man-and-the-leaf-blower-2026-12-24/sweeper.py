"""The man with the leaf blower: he stands with his feet planted and sweeps the tube from side to side over a heap of leaves.

The blower is on his back: a housing with the fan's grille, a gray motor and a tank under it, on a frame with straps and a belt. A ribbed hose
runs from it round his right hip to a stiff tube, which he holds by its grip. He wears a cap, red ear protectors, a yellow work jacket,
gloves and boots. The blower is on his right, so every way he faces is a picture of its own.

A sweep there and back is `SWEEP` pictures, and on the way back he is in the pictures of the way there: `REST` + 1 to `REST` + `FURTHEST`
to his left, `REST` in the middle, down to 0 on his right.
"""

import math

import body
import numpy as np
from body import AROUND, HEAD, HIP, ROUND, SIGNED, SKULL, Surface, base, curve, lay, painted, ramp, toned, tube, turn, unit

JACKET, TROUSERS, BOOT, GLOVE = "e0ad3a", "46503f", "4a3222", "3d3f45"
SKIN, HAIR, EYE, CAP, CUP, BAND = "c98f68", "3f2f26", "221f28", "3f6a4a", "c23b2e", "2c2b30"
HOUSING, GRILLE, MOTOR, TANK, FRAME, HOSE, TUBE = "d8602c", "2f2d32", "8f9296", "d9d6cc", "34343a", "2e2d33", "3c3c44"

SWEEP = 40  # pictures of a sweep there and back, 50 ms each: two sweeps to a beat of the noise he makes
FURTHEST = SWEEP // 4
REST = FURTHEST
TURNS = 30.0  # how far the tube turns to each side, in degrees
# The end of the hose at his hip, and the tube from there: how far ahead its mouth is, how high over the ground.
HOSE_ENDS, REACHES, MOUTH_HIGH = np.array((2.0, -7.6, 20.6)), 25.0, 4.6


def share_of(picture):
    """How far to his left the tube is in one of the pictures of a sweep, from -1 to 1."""
    return math.sin(math.tau * picture / SWEEP)


def shown(picture):
    """Which of his pictures shows in one of the pictures of a sweep."""
    quarter, along = divmod(round(picture) % SWEEP, FURTHEST)
    return REST + (along, FURTHEST - along, -along, along - FURTHEST)[quarter]


COUNT = 2 * FURTHEST + 1

# ---------------------------------------------------------------- his clothes ---

JACKET_ROUND = curve([(16.6, 5.4, -5.1, 6.2), (19.0, 5.1, -4.8, 5.9), (22.0, 4.9, -4.6, 5.8), (26.0, 5.0, -4.6, 6.1), (28.6, 4.5, -4.3, 6.1),
                      (30.0, 3.6, -3.7, 5.0), (31.4, 2.6, -2.9, 3.4)])  # fmt: skip


def jacket():
    heights = np.linspace(16.6, 31.4, 120)
    ahead, behind, wide = JACKET_ROUND(heights).T
    rest = body.rings(heights, ahead, behind, wide, 0.9)
    high = ((heights[:-1] + heights[1:]) / 2.0)[:, None]
    round_ = (SIGNED + 180.0 / AROUND)[None, :]
    across = wide[:-1, None] * np.sin(np.radians(round_))
    front = np.abs(round_) < 90.0
    colors = painted((len(heights) - 1, AROUND), JACKET)
    lay(colors, high < 17.5, toned(JACKET, 0.74))
    lay(colors, front & (np.abs(across) < 0.3), toned(JACKET, 0.66))
    # The belt of the blower's frame, and its two straps over his shoulders.
    lay(colors, np.abs(high - 20.6) < 0.8, FRAME)
    lay(colors, front & (np.abs(np.abs(across) - 3.4) < 0.85) & (high > 20.6), FRAME)
    lay(colors, high > 30.4, toned(JACKET, 0.74))

    def laid(stance):
        return body.swung(stance, rest, body.follows(stance, rest, 19.0, 24.0))

    return Surface("jacket", "coat", laid, colors, 0.84)


def sleeve(name):
    side = 1.0 if name == "L" else -1.0
    places = np.linspace(0.0, 2.7, 70)
    shape = curve([(0.0, 1.4, 1.3), (0.5, 2.2, 1.95), (1.0, 2.4, 2.1), (1.5, 2.1, 1.95), (2.0, 2.0, 1.85), (2.7, 1.8, 1.75)])
    ahead, aside = shape(places).T

    def laid(stance):
        arm = stance[name]
        return tube(base.limb([arm["root"], arm["shoulder"], arm["elbow"], arm["hand"]], 0.3, places), ahead, aside, (0.15, 1.0, 0.35 * side))

    colors = painted((len(places) - 1, AROUND), JACKET)
    lay(colors, ((places[:-1] + places[1:]) / 2.0)[:, None] > 2.5, toned(GLOVE, 1.0))
    return Surface(f"sleeve.{name}", f"arm.{name}", laid, colors, 0.84)


# ---------------------------------------------------------------- his head ---

FACE = curve([(-5.3, 0.6, -0.4, 0.6), (-4.9, 2.7, -1.6, 2.3), (-3.8, 4.2, -3.2, 3.8), (-2.0, 4.9, -4.3, 4.7), (0.0, 5.0, -4.8, 5.0),
              (2.4, 4.9, -4.9, 4.9), (4.0, 3.8, -4.1, 3.9), (5.0, 1.8, -2.2, 2.0), (5.3, 0.4, -0.4, 0.4)])  # fmt: skip


def head():
    heights = np.linspace(-5.3, 5.3, 100)
    rest = body.rings(heights, *FACE(heights).T)
    nose = np.exp(-((rest[..., 1] / 0.95) ** 2)) * (np.cos(ROUND) > 0.0)
    rest[..., 0] += nose * (1.5 * np.exp(-(((heights + 0.6) / 1.0) ** 2)))[:, None]
    high = ((heights[:-1] + heights[1:]) / 2.0)[:, None]
    round_ = (SIGNED + 180.0 / AROUND)[None, :]
    across = np.sin(np.radians(round_)) * 4.9
    ahead = np.abs(round_) < 80.0
    colors = painted((len(high), AROUND), SKIN)
    lay(colors, (np.abs(round_) > 104.0) & (high > -3.6), HAIR)
    lay(colors, ahead & (np.abs(np.abs(across) - 2.0) < 0.85) & (np.abs(high - 0.9) < 0.75), EYE)
    lay(colors, ahead & (np.abs(across) < 1.3) & (np.abs(high + 2.9) < 0.32), toned(SKIN, 0.6))
    return Surface("head", "head", lambda stance: stance["head"] @ (rest + SKULL), colors, 0.9, -0.15)


CROWN = curve([(0.0, 5.3, -5.2, 5.25, 2.5), (0.2, 5.4, -5.3, 5.35, 3.3), (0.5, 5.0, -5.0, 5.0, 4.9), (0.8, 3.4, -3.6, 3.5, 6.2), (1.0, 0.1, -0.1, 0.1, 6.6)])


def cap():
    rows = np.linspace(0.0, 1.0, 80)
    ahead, behind, wide, high = CROWN(rows).T
    rest = body.rings(high, ahead, behind, wide)
    colors = painted((len(rows) - 1, AROUND), CAP)
    lay(colors, ((rows[:-1] + rows[1:]) / 2.0)[:, None] < 0.07, toned(CAP, 0.7))
    return Surface("cap", "cap", lambda stance: stance["head"] @ (rest + SKULL), colors, 0.8, 0.2)


def visor():
    """A curved peak over the eyes, a closed blade: out from the band and back under itself."""
    turns = np.radians(np.linspace(-62.0, 62.0, AROUND))
    out = np.concatenate([np.linspace(0.0, 1.0, 14), np.linspace(1.0, 0.0, 14)])
    under = np.concatenate([np.zeros(14), np.full(14, 0.5)])
    reach = 2.0 * np.cos(turns * 90.0 / 66.0) ** 0.6
    rest = np.empty((len(out), AROUND, 3))
    rest[..., 0] = np.cos(turns) * (4.9 + reach * out[:, None])
    rest[..., 1] = np.sin(turns) * (5.0 + reach * out[:, None] * 0.6)
    rest[..., 2] = 3.9 - 0.1 * out[:, None] - under[:, None] - 0.5 * (1.0 - np.cos(turns))
    return Surface("visor", "cap", lambda stance: stance["head"] @ (rest + SKULL), painted((len(out) - 1, AROUND), toned(CAP, 0.75)), None)


def ear_protectors():
    """A red cup over each ear and the band between them over the cap."""
    made = []
    for name, side in (("L", 1.0), ("R", -1.0)):
        rows = np.array((0.0, 0.0, 0.5, 1.7, 2.3, 2.5, 2.5))
        size = np.array((0.02, 1.0, 1.0, 1.0, 0.75, 0.4, 0.02))
        rest = np.empty((len(rows), AROUND, 3))
        rest[..., 0] = -0.6 + 1.9 * size[:, None] * np.cos(ROUND)
        rest[..., 1] = side * (4.5 + rows[:, None])
        rest[..., 2] = 0.3 + 2.5 * size[:, None] * np.sin(ROUND)
        colors = painted((len(rows) - 1, AROUND), CUP)
        lay(colors, np.arange(len(rows) - 1)[:, None] < 2, BAND)
        made.append(Surface(f"cup.{name}", "cup", lambda stance, rest=rest: stance["head"] @ (rest + SKULL), colors, 0.8, 0.25))
    arc = np.radians(np.linspace(-6.0, 186.0, 50))
    line = np.stack([np.full(50, -0.6), 6.0 * np.cos(arc), 1.6 + 5.9 * np.sin(arc)], axis=1) + SKULL
    band = Surface("band", "cup", lambda stance: tube(stance["head"] @ line, np.full(50, 0.65), np.full(50, 0.45), (1.0, 0.0, 0.0)), painted((49, AROUND), BAND), None)
    return [*made, band]


# ---------------------------------------------------------------- the blower ---


def box(name, group, middle, half, color, square=0.35, shade=0.8, rows=40):
    """A box with its edges rounded, fixed to his chest; its rings run from its bottom to its top."""
    up = np.linspace(-1.0, 1.0, rows)
    full = (1.0 - np.abs(up) ** 9) ** 0.4
    cos, sin = [np.sign(v) * np.abs(v) ** square for v in (np.cos(ROUND), np.sin(ROUND))]
    rest = np.stack([half[0] * full[:, None] * cos, half[1] * full[:, None] * sin, np.repeat(half[2] * up[:, None], AROUND, 1)], axis=-1)
    colors = painted((rows - 1, AROUND), color)
    return Surface(name, group, lambda stance: stance["chest"] @ (rest + middle), colors, shade), rest


def blower():
    frame, _ = box("frame", "frame", (-5.6, 0.0, 25.6), (0.7, 4.2, 7.6), FRAME)
    motor, _ = box("motor", "motor", (-8.0, -0.4, 20.8), (2.3, 3.6, 2.4), MOTOR)
    tank, _ = box("tank", "tank", (-8.0, 3.2, 20.0), (2.0, 1.9, 1.9), TANK)
    housing, rest = box("housing", "housing", (-8.4, 0.0, 27.4), (2.7, 4.9, 4.9), HOUSING, 0.5)
    middles = 0.25 * (rest[:-1] + rest[1:] + np.roll(rest[:-1], -1, axis=1) + np.roll(rest[1:], -1, axis=1))
    # The fan behind its grille: a dark round with two bars across it.
    far = np.hypot(middles[..., 1], middles[..., 2])
    behind = middles[..., 0] < -0.5
    lay(housing.colors, behind & (far < 3.5), GRILLE)
    lay(housing.colors, behind & (far < 3.5) & (np.abs(np.abs(middles[..., 2]) - 1.2) < 0.4), toned(HOUSING, 0.7))
    return [frame, motor, tank, housing]


def hose():
    """The ribbed hose from the blower's foot round his right hip."""
    rows = np.linspace(0.0, 1.0, 70)
    ribs = 1.45 + 0.22 * np.sign(np.sin(rows * math.tau * 8.0))

    def laid(stance):
        ways = [stance["chest"] @ np.array(at) for at in ((-8.2, -3.4, 22.6), (-6.4, -8.4, 20.4), (-1.6, -9.6, 20.2))]
        start, a, b, end = *ways, stance["hose"]
        t = rows[:, None]
        line = (1 - t) ** 3 * start + 3 * (1 - t) ** 2 * t * a + 3 * (1 - t) * t * t * b + t**3 * end
        return tube(line, ribs, ribs, (0.0, 0.0, 1.0))

    colors = painted((69, AROUND), HOSE)
    lay(colors, (np.sin(((rows[:-1] + rows[1:]) / 2.0) * math.tau * 8.0) < 0.0)[:, None], toned(HOSE, 1.5))
    return Surface("hose", "tube", laid, colors, None)


def pipe():
    """The stiff tube with a colored ring where it is put together, and its mouth, flat and a little wider."""
    rows = np.linspace(0.0, 1.0, 60)
    wide = 1.3 + 0.45 * ramp(rows, 0.8, 1.0)
    flat = 1.3 - 0.25 * ramp(rows, 0.85, 1.0)

    def laid(stance):
        start, end = stance["hose"], stance["mouth"]
        return tube(start + (end - start) * rows[:, None], flat, wide)

    middle = ((rows[:-1] + rows[1:]) / 2.0)[:, None]
    colors = painted((59, AROUND), TUBE)
    lay(colors, np.abs(middle - 0.5) < 0.035, HOUSING)
    lay(colors, middle > 0.95, toned(TUBE, 0.6))
    return Surface("pipe", "tube", laid, colors, 0.72, 0.3)


def grip():
    def laid(stance):
        root, hand = stance["grip"], stance["R"]["hand"]
        return tube(root + (hand + (hand - root) * 0.35 - root) * np.linspace(0.0, 1.0, 12)[:, None], np.full(12, 0.7), np.full(12, 0.7), (1.0, 0.3, 0.0))

    return Surface("grip", "tube", laid, painted((11, AROUND), BAND), None)


def surfaces(far):
    base.TROUSERS, base.BLACK = TROUSERS, BOOT
    made = [jacket(), head(), cap(), visor(), *ear_protectors(), *blower(), hose(), pipe(), grip()]
    for name in "LR":
        made += [sleeve(name), body.hand(name, GLOVE), base.leg(name, name == far), base.shoe(name)]
    return made


# ---------------------------------------------------------------- how he stands ---


def stance(picture, view):
    """How he stands in one of his `COUNT` pictures. His weight goes over the foot the tube swings to."""
    to_left = math.sin(0.5 * math.pi * (picture - REST) / FURTHEST)
    pose = {
        "hips": 0.985, "feet": 4.0, "lean": 7.0, "mean lean": 7.0, "shoulder_turn": 15.0 * to_left, "hip_turn": 5.0 * to_left,
        "look": 20.0 * to_left, "nod": -11.0,
        "L": {"leg": base.planted(5.2), "at": (5.4, 3.7, 24.6), "elbow": (-0.7, 1.0, -0.6)},
        "R": {"leg": base.planted(0.4)},
    }  # fmt: skip
    made = body.stand(pose)
    # The hips over the planted feet, and everything above them with them.
    aside = np.array((0.0, 1.1 * to_left, 0.0))
    made = body.stand(pose | {"R": pose["R"] | {"at": (4.0, -6.0, 22.0)}})
    for name in ("pelvis", "chest", "head"):
        made[name] = body.Move(to=aside) @ made[name]
    for name in "LR":
        for joint in ("root", "shoulder", "elbow", "hand", "hip"):
            made[name][joint] = made[name][joint] + aside
        made[name]["knee"] = made[name]["knee"] + 0.5 * aside
    way = math.radians(TURNS * to_left)
    start = made["chest"] @ HOSE_ENDS
    mouth = np.array((start[0] + REACHES * math.cos(way), start[1] + REACHES * math.sin(way) + 2.0, MOUTH_HIGH))
    made["hose"], made["mouth"] = start, mouth
    along = unit(mouth - start)
    made["grip"] = start + along * 5.2
    hand = made["grip"] + 2.2 * unit(np.array((0.25, 0.1, 1.0)))
    arm = made["R"]
    elbow = base.bent(arm["shoulder"], hand, base.UPPER_ARM, base.FORE_ARM, (-0.9, -0.7, -0.4))
    arm |= {"elbow": elbow, "hand": hand, "fore": unit(hand - elbow)}
    return body.steadied(made, view)


def blown(picture):
    """Where the air leaves the tube in one of the pictures of a sweep, and which way: in his own ways, on the ground."""
    made = stance(shown(picture), "side")
    way = made["mouth"] - made["hose"]
    return made["mouth"], math.degrees(math.atan2(way[1], way[0]))


__all__ = ["COUNT", "HEAD", "HIP", "blown", "stance", "surfaces", "turn"]
