"""The man who shouts: a man in a bad way in a long coat that hangs open, who walks up and down and shouts at nobody.

His round is two walks of two steps, 64 pictures. In the first his left arm, the far one going east, flies up and shakes, in the second he spreads both arms and
throws them down. He leans into it, his head is thrown forward and up, and his mouth is wide open on every shout. Nothing on him is on one
side alone, so the three western ways can be the eastern ones mirrored: he then shouts with the other arm.
"""

import math

import body
import numpy as np
from body import AROUND, HEAD, HIP, ROUND, SIGNED, SKULL, Surface, base, curve, lay, painted, ramp, toned, tube, turn

COAT, LINING, SHIRT, TROUSERS, SHOE = "8f4f35", "5c3426", "d9d0bd", "4a4f5e", "3a2f2c"
SKIN, STUBBLE, HAIR, MOUTH, TEETH, EYE = "dca27a", "b08466", "5d4f45", "4a1518", "efe6d6", "221f28"
HEM = 10.6
ROUND_PICTURES = 2 * body.PICTURES

# ---------------------------------------------------------------- what he wears ---

COAT_ROUND = curve([(HEM, 6.0, -5.8, 7.2), (15.0, 5.6, -5.4, 6.8), (20.0, 5.1, -4.9, 6.3), (24.0, 5.0, -4.7, 6.2), (28.0, 4.7, -4.4, 6.3),
                    (29.8, 3.9, -3.9, 5.5), (31.2, 2.7, -3.0, 3.7)])  # fmt: skip
OPENS = curve([(HEM, 62.0), (16.0, 57.0), (24.0, 48.0), (29.0, 33.0), (31.2, 24.0)])  # how far from ahead each edge of it hangs, in degrees
OUTSIDE = 104  # how many of a ring's points are the cloth's outside; the rest run back along its inside


def coat():
    heights = np.linspace(HEM, 31.2, 130)
    ahead, behind, wide = COAT_ROUND(heights).T
    opens = OPENS(heights)[:, 0]
    out, back = np.linspace(0.0, 1.0, OUTSIDE), np.linspace(1.0, 0.0, AROUND - OUTSIDE)
    turns = np.radians(opens[:, None] + (360.0 - 2.0 * opens[:, None]) * np.concatenate([out, back])[None, :])
    thin = np.concatenate([np.zeros(OUTSIDE), np.full(AROUND - OUTSIDE, 0.45)])[None, :]
    cos, sin = [np.sign(v) * np.abs(v) ** 0.92 for v in (np.cos(turns), np.sin(turns))]
    rest = np.empty((len(heights), AROUND, 3))
    rest[..., 0] = ((ahead + behind) / 2.0)[:, None] + (((ahead - behind) / 2.0)[:, None] - thin) * cos
    rest[..., 1] = (wide[:, None] - thin) * sin
    rest[..., 2] = heights[:, None]
    # The edges of the front stand out from him, further down more.
    share = np.concatenate([out, back])
    edge = np.exp(-np.minimum(share, 1.0 - share) / 0.05)[None, :] * ramp(-heights, -29.0, -14.0)[:, None]
    rest[..., 0] += 0.9 * edge
    rest[..., 1] += 1.1 * edge * np.sign(rest[..., 1])

    def laid(stance):
        return body.swung(stance, rest, body.follows(stance, rest, 20.0, 25.0))

    high = ((heights[:-1] + heights[1:]) / 2.0)[:, None]
    column = (np.arange(AROUND) + 0.5)[None, :]
    colors = painted((len(heights) - 1, AROUND), COAT)
    lay(colors, column > OUTSIDE - 1, LINING)
    lay(colors, high < HEM + 0.8, toned(COAT, 0.72))
    lay(colors, (np.abs(column - 0.5 * OUTSIDE) < 0.6) & (high < 20.0), toned(COAT, 0.72))
    # The collar and the turned-back edge of it down to the belly.
    lay(colors, ((column < 5.0) | ((column > OUTSIDE - 6.0) & (column < OUTSIDE - 1))) & (high > 21.0), toned(COAT, 0.72))
    return Surface("coat", "coat", laid, colors, 0.84)


SHIRT_ROUND = curve([(16.4, 4.3, -3.9, 5.0), (20.0, 4.3, -3.8, 5.0), (24.0, 4.1, -3.7, 5.0), (28.0, 4.0, -3.6, 5.2), (30.2, 2.9, -2.9, 3.6),
                     (31.8, 2.2, -2.4, 2.5)])  # fmt: skip


def shirt():
    """An undershirt that hangs over the trousers, and his neck over it."""
    heights = np.linspace(16.4, 31.8, 90)
    rest = body.rings(heights, *SHIRT_ROUND(heights).T, 0.9)

    def laid(stance):
        return body.swung(stance, rest, body.follows(stance, rest, 20.0, 25.0), HIP - 2.0)

    high = ((heights[:-1] + heights[1:]) / 2.0)[:, None]
    round_ = (SIGNED + 180.0 / AROUND)[None, :]
    colors = painted((len(heights) - 1, AROUND), SHIRT)
    across = np.abs(round_)
    lay(colors, high > 29.0 + 1.4 * ramp(across, 0.0, 70.0), SKIN)
    return Surface("shirt", "shirt", laid, colors, 0.86)


def sleeve(name):
    side = 1.0 if name == "L" else -1.0
    places = np.linspace(0.0, 2.68, 70)
    shape = curve([(0.0, 1.5, 1.4), (0.5, 2.4, 2.1), (1.0, 2.6, 2.3), (1.5, 2.3, 2.1), (2.0, 2.2, 2.05), (2.5, 2.25, 2.1), (2.68, 2.3, 2.15)])
    ahead, aside = shape(places).T

    def laid(stance):
        arm = stance[name]
        return tube(base.limb([arm["root"], arm["shoulder"], arm["elbow"], arm["hand"]], 0.3, places), ahead, aside, (0.15, 1.0, 0.35 * side))

    colors = painted((len(places) - 1, AROUND), COAT)
    lay(colors, ((places[:-1] + places[1:]) / 2.0)[:, None] > 2.55, toned(COAT, 0.72))
    return Surface(f"sleeve.{name}", f"arm.{name}", laid, colors, 0.84)


# ---------------------------------------------------------------- his head ---

FACE = curve([(-5.6, 0.6, -0.4, 0.6), (-5.2, 2.6, -1.6, 2.2), (-4.0, 4.2, -3.2, 3.7), (-2.0, 4.9, -4.3, 4.7), (0.0, 5.1, -4.8, 5.0),
              (2.4, 4.9, -4.9, 4.9), (4.0, 3.8, -4.1, 3.9), (5.0, 1.8, -2.2, 2.0), (5.3, 0.4, -0.4, 0.4)])  # fmt: skip
LIP, CHIN = -1.7, -2.3  # the edges of his mouth when it is shut
GAPES = 3.0  # how far his chin drops when it is wide open


def head():
    # Rows lie close where the mouth is: shut, it is a line, and it is these rows that part.
    heights = np.concatenate([np.linspace(-5.6, CHIN, 34), np.linspace(CHIN, LIP, 24)[1:], np.linspace(LIP, 5.3, 60)[1:]])
    rest = body.rings(heights, *FACE(heights).T)
    nose = np.exp(-((rest[..., 1] / 0.95) ** 2)) * (np.cos(ROUND) > 0.0)
    rest[..., 0] += nose * (1.5 * np.exp(-(((heights + 0.1) / 1.0) ** 2)))[:, None]
    front = ramp(rest[..., 0], -3.0, 1.0)
    drops = ramp(-heights, -LIP, -CHIN)[:, None] * front
    # Open, it is hollow, so that it shows from his side as well.
    inside = np.exp(-(((heights - 0.5 * (LIP + CHIN)) / 0.3) ** 4))[:, None] * (np.cos(ROUND) > 0.0) * np.exp(-((rest[..., 1] / 2.7) ** 4))

    def laid(stance):
        made = rest.copy()
        gape = GAPES * stance["open"]
        made[..., 2] -= gape * drops
        # The jaw swings down about the ears: it goes back a little, and the cheeks draw in.
        made[..., 0] -= 0.25 * gape * drops + 2.4 * stance["open"] * inside
        made[..., 1] *= 1.0 - 0.05 * stance["open"] * drops
        return stance["head"] @ (made + SKULL)

    high = ((heights[:-1] + heights[1:]) / 2.0)[:, None]
    round_ = (SIGNED + 180.0 / AROUND)[None, :]
    across = np.sin(np.radians(round_)) * 4.9
    ahead = np.abs(round_) < 80.0
    colors = painted((len(high), AROUND), SKIN)
    lay(colors, (high < -0.6 - 0.9 * (np.abs(across) < 1.6)) & (np.abs(round_) < 112.0), STUBBLE)
    mouth = 2.9 * np.sqrt(np.clip(1.0 - ((high - 0.5 * (LIP + CHIN)) / 0.36) ** 2 * 0.55, 0.0, 1.0))
    lay(colors, ahead & (high < LIP) & (high > CHIN) & (np.abs(across) < mouth), MOUTH)
    lay(colors, ahead & (high < LIP) & (high > LIP - 0.13) & (np.abs(across) < 2.0), TEETH)
    # His eyes under brows drawn down to the nose.
    aside = np.abs(across)
    lay(colors, ahead & (np.abs(aside - 2.1) < 0.95) & (np.abs(high - 1.35) < 0.65), EYE)
    lay(colors, ahead & (aside > 0.6) & (aside < 3.6) & (np.abs(high - 2.05 - 0.38 * (aside - 0.6)) < 0.5), HAIR)
    lay(colors, (np.abs(round_) > 118.0) | ((np.abs(round_) > 92.0) & (high > -1.0)) | (high > 4.0), HAIR)
    return Surface("head", "head", laid, colors, 0.9, -0.15)


def hair():
    """Hair that nobody has combed for a while: thin over the brow, in tufts on top and behind, over the ears and down to the collar."""
    turns = np.linspace(0.0, math.pi, 70)
    way = np.stack([np.sin(turns)[:, None] * np.cos(ROUND), np.sin(turns)[:, None] * np.sin(ROUND), np.repeat(np.cos(turns)[:, None], AROUND, 1)], -1)
    brow = 0.70 - 0.12 * np.abs(way[..., 1])
    line = -0.72 + (brow + 0.72) * ramp(way[..., 0], -0.18, 0.12)
    reach = 1.0 - 0.24 * ramp((line - way[..., 2]) / 0.18, -0.2, 0.7)
    tufts = np.zeros(way.shape[:2])
    # Same on both sides of him, so that his mirrored picture is his own.
    for ahead, aside, up, size in ((0.5, 0.45, 0.85, 0.2), (0.0, 0.5, 1.0, 0.24), (-0.75, 0.35, 0.8, 0.26), (-0.25, 1.0, 0.35, 0.24),
                                   (-0.95, 0.0, 0.2, 0.16), (-0.85, 0.65, -0.25, 0.26), (-0.35, 0.9, -0.45, 0.2), (-0.9, 0.0, -0.6, 0.18)):  # fmt: skip
        for side in (1.0, -1.0) if aside else (1.0,):
            spot = base.unit((ahead, side * aside, up))
            tufts = np.maximum(tufts, size * np.clip(1.0 - np.arccos(np.clip(way @ spot, -1.0, 1.0)) / 0.42, 0.0, 1.0) ** 1.3)
    rest = way * np.array((5.3, 5.3, 5.5)) * (reach * (1.0 + tufts))[..., None]
    colors = painted((len(turns) - 1, AROUND), HAIR)
    return Surface("hair", "head", lambda stance: stance["head"] @ (rest + SKULL + (0.0, 0.0, 0.1)), colors, 0.8, 0.25)


def surfaces(far):
    base.TROUSERS, base.BLACK = TROUSERS, SHOE
    made = [coat(), shirt(), head(), hair()]
    for name in "LR":
        made += [sleeve(name), body.hand(name, SKIN), base.leg(name, name == far), base.shoe(name)]
    return made


# ---------------------------------------------------------------- how he shouts ---

DOWN_BY_HIM = ((0.0, 0.45, -1.0), (0.55, 0.15, -0.9))
AT_THE_READY = ((-0.35, 0.55, -0.75), (0.85, -0.1, 0.55))
UP_HIGH = ((0.55, 0.6, 0.55), (0.42, 0.0, 1.0))
SHAKEN = ((0.5, 0.75, 0.05), (0.75, 0.0, 0.8))
CHOPS = ((0.85, 0.35, 0.15), (1.0, 0.05, 0.12))
BACK_OUT = ((-0.55, 0.75, -0.75), (-0.05, 0.75, -0.55))
SPREAD = ((0.1, 1.0, -0.12), (0.35, 0.6, 0.85))
WIDE = ((0.1, 1.0, 0.2), (0.25, 0.7, 0.95))
THROWN = ((0.3, 0.6, -0.8), (0.95, 0.25, -0.35))
RAISED = ((0.2, 0.75, -0.35), (0.85, 0.25, 0.5))

# When, in walks of two steps; the left arm and whether that hand is open, the right arm and its hand; how far he leans, is turned to his right,
# looks to his right, tips his head down, thrusts it forward; how wide his mouth is open.
SHOUTS = [
    (0.00, AT_THE_READY, 0.0, DOWN_BY_HIM, 0.0, 9.0, -14.0, 6.0, 0.0, 0.6, 0.35),
    (0.14, UP_HIGH, 0.9, BACK_OUT, 0.3, 15.0, 10.0, 0.0, -14.0, 1.6, 1.0),
    (0.24, SHAKEN, 0.6, BACK_OUT, 0.3, 14.0, 4.0, 0.0, -9.0, 1.4, 0.55),
    (0.34, UP_HIGH, 1.0, BACK_OUT, 0.3, 16.0, 11.0, 0.0, -15.0, 1.8, 1.0),
    (0.44, SHAKEN, 0.7, BACK_OUT, 0.3, 14.0, 5.0, 0.0, -9.0, 1.4, 0.6),
    (0.55, UP_HIGH, 1.0, BACK_OUT, 0.3, 15.0, 11.0, 0.0, -13.0, 1.6, 1.0),
    (0.67, CHOPS, 0.8, BACK_OUT, 0.3, 18.0, 16.0, -4.0, -6.0, 2.0, 1.0),
    (0.80, CHOPS, 0.6, DOWN_BY_HIM, 0.0, 14.0, 10.0, -2.0, -2.0, 1.2, 0.5),
    (0.95, DOWN_BY_HIM, 0.0, DOWN_BY_HIM, 0.0, 8.0, 0.0, 0.0, 4.0, 0.4, 0.15),
    (1.12, SPREAD, 1.0, SPREAD, 1.0, 3.0, 0.0, 6.0, -14.0, 0.6, 0.95),
    (1.24, WIDE, 1.0, WIDE, 1.0, 1.0, 0.0, 3.0, -20.0, 0.4, 1.0),
    (1.36, SPREAD, 1.0, SPREAD, 1.0, 4.0, 0.0, -4.0, -14.0, 0.8, 0.7),
    (1.50, THROWN, 0.2, THROWN, 0.2, 18.0, 0.0, 0.0, -8.0, 2.0, 1.0),
    (1.62, RAISED, 0.0, RAISED, 0.0, 13.0, 0.0, 0.0, -8.0, 1.4, 0.5),
    (1.74, THROWN, 0.2, THROWN, 0.2, 18.0, 0.0, 0.0, -8.0, 2.0, 1.0),
    (1.88, DOWN_BY_HIM, 0.0, DOWN_BY_HIM, 0.0, 11.0, -8.0, 4.0, 0.0, 0.9, 0.3),
]


def _row(shout):
    when, left, left_open, right, right_open, *rest = shout
    ways = [body.unit(bone) for bone in (*left, *right)]
    return (when, *(value for way in ways for value in way), left_open, right_open, *rest)


_ROWS = [_row(shout) for shout in SHOUTS]
_TOLD = curve([(row[0] + round_, *row[1:]) for round_ in (-2.0, 0.0, 2.0) for row in _ROWS])


def pose(frame):
    """How he is in one picture of his round: the crowd's steps under him, the shout over them."""
    told = _TOLD(2.0 * (frame % ROUND_PICTURES) / ROUND_PICTURES)[0]
    step = body.walk(frame)
    made = {"hips": step["hips"], "hip_turn": step["hip_turn"], "feet": step["feet"]}
    made |= dict(zip(("lean", "shoulder_turn", "look", "nod", "thrust", "open"), (float(v) for v in told[14:20]), strict=True))
    made["shoulder_turn"], made["look"] = -made["shoulder_turn"], -made["look"]
    # What he does with his arms takes the place of the swing of a walk, and a little of that stays.
    made["shoulder_turn"] += 0.3 * step["shoulder_turn"]
    for name, start in (("L", 0), ("R", 6)):
        swing = 0.12 * float(step[name]["upper"][0])
        made[name] = {"leg": step[name]["leg"], "upper": told[start : start + 3] + (swing, 0.0, 0.0), "fore": told[start + 3 : start + 6]}
        made[name]["palm"] = float(told[12 if name == "L" else 13])
    return made


# Seen from his side he shouts a little toward the viewer, or his mouth would be a notch in his profile. And there he spreads his arms with his
# chest turned the same way, one ahead of him and one behind, or the one would hide the other.
LOOKS, OPENS_UP = 26.0, 40.0
SPREADS = (0.92, 1.08, 1.84, 2.0)  # from when to when, in walks


def stance(frame, view):
    told = pose(frame)
    if view.startswith("side"):
        side = 1.0 if view.endswith("_west") else -1.0
        at, (a, b, c, d) = 2.0 * (frame % ROUND_PICTURES) / ROUND_PICTURES, SPREADS
        turned = side * OPENS_UP * float(ramp(at, a, b) * (1.0 - ramp(at, c, d)))
        told["look"] += side * LOOKS
        told["shoulder_turn"] += side * 8.0 + 0.7 * turned
        for name, own in (("L", 1.0), ("R", -1.0)):
            for bone in ("upper", "fore"):
                told[name][bone] = (turn("Z", turned) @ (told[name][bone] * (1.0, own, 1.0))) * (1.0, own, 1.0)
    return body.steadied(body.stand(told), view)


__all__ = ["HEAD", "ROUND_PICTURES", "stance", "surfaces", "turn"]
