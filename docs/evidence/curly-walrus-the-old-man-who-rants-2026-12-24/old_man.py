"""The man who shouts: an old man, hooded, gray and bearded, stooped in a long heavy coat, who shuffles up and down and rants at nobody.

He has one walk of 32 pictures in which he mutters, one hand shaking low before him, and two walks, 64 pictures, in which he rants: his fist goes
up beside his head and shakes, then he jabs a finger at whoever is not there, his head thrust out with every word. The rant begins and ends as
the muttering does, so either can follow the other at the end of a walk. His other hand holds his coat shut in all of them. Nothing on him but
what his hands do is on one side alone, so the three western ways are the eastern ones mirrored: he then rants with the other hand.
"""

import math
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "curly-walrus-the-shouting-man-and-the-leaf-blower-2026-12-24"))
import body  # noqa: E402
from body import AROUND, NECK, ROUND, SIGNED, SKULL, Surface, base, curve, lay, painted, ramp, toned, tube, turn  # noqa: E402

COAT, HOOD, LINING, TROUSERS, SHOE = "6b5b4a", "584a3d", "2a2523", "3f3a36", "262226"
UNDER, PATCH = "38302b", "857460"  # the sweater in the open front of the coat, the patches on it
SKIN, GRAY, BROW, MOUTH, TEETH, EYE = "cb9a7a", "8a847c", "68625c", "3a1013", "d8ceb8", "221f28"
HOLLOW = "a57a62"  # his cheeks and the sockets of his eyes

# The ground of one walk of two steps: shorter steps than the crowd's 34.9 pixels.
CYCLE = 30.0
body.CYCLE = CYCLE
PICTURES = body.PICTURES
MUTTERS, RANTS = PICTURES, 2 * PICTURES
ROUND_PICTURES = MUTTERS + RANTS

# ---------------------------------------------------------------- what he wears ---

HEM = 9.6
# Straight from his shoulders to its hem, as a heavy coat hangs on somebody thin.
COAT_ROUND = curve([(HEM, 4.5, -4.7, 6.4), (14.0, 4.4, -4.7, 6.3), (18.0, 4.3, -4.6, 6.2), (21.4, 4.2, -4.5, 6.1), (25.0, 4.2, -4.6, 6.3), (27.5, 4.0, -4.8, 6.6),
                    (29.6, 3.2, -4.4, 5.8), (31.4, 2.6, -3.6, 4.2), (32.4, 2.2, -3.0, 3.0)])  # fmt: skip


def coat():
    """A long heavy coat to under his knees, hanging open and straight from his shoulders; its hem is frayed."""
    heights = np.linspace(HEM, 32.4, 140)
    rest = body.rings(heights, *COAT_ROUND(heights).T, 0.85)
    # It hangs in folds, the deeper the further down.
    fold = 0.45 * ramp(-heights, -20.0, -HEM)[:, None] * np.cos(5.0 * ROUND + 0.6)
    rest[..., 0] += fold * np.cos(ROUND)
    rest[..., 1] += fold * np.sin(ROUND)
    frayed = 0.55 * np.cos(7.0 * ROUND + 1.1) + 0.45 * np.cos(17.0 * ROUND)
    rest[..., 2] += frayed[None, :] * ramp(-heights, -HEM - 3.0, -HEM)[:, None]

    def laid(stance):
        return body.swung(stance, rest, body.follows(stance, rest, 19.0, 25.0))

    high = ((heights[:-1] + heights[1:]) / 2.0)[:, None]
    round_ = (SIGNED + 180.0 / AROUND)[None, :]
    colors = painted((len(heights) - 1, AROUND), COAT)
    lay(colors, high < HEM + 1.3, toned(COAT, 0.74))
    # It hangs open, wider toward the hem; above, its lapels lie over his chest.
    gap = 7.0 + 1.1 * np.clip(24.0 - high, 0.0, None) + 2.2 * np.clip(high - 24.0, 0.0, None)
    lay(colors, (np.abs(round_ - 4.0) < gap + 6.0) & (high < 30.0), toned(COAT, 0.76))
    lay(colors, (np.abs(round_ - 4.0) < gap) & (high < 30.0), UNDER)
    lay(colors, (np.abs(np.abs(round_) - 178.0) < 5.0) & (high < 17.0), toned(COAT, 0.72))
    # The flaps of its pockets, and a patch on his back.
    lay(colors, (np.abs(np.abs(round_) - 62.0) < 16.0) & (np.abs(high - 17.6) < 0.6), toned(COAT, 0.7))
    lay(colors, (np.abs(round_) > 158.0) & (np.abs(high - 25.6) < 1.7), PATCH)
    return Surface("coat", "coat", laid, colors, 0.84)


def sleeve(name):
    side = 1.0 if name == "L" else -1.0
    places = np.linspace(0.0, 2.52, 70)
    shape = curve([(0.0, 1.7, 1.6), (0.5, 2.3, 2.2), (1.0, 2.4, 2.2), (1.5, 2.2, 2.1), (2.0, 2.1, 2.0), (2.52, 2.3, 2.2)])
    ahead, aside = shape(places).T

    def laid(stance):
        arm = stance[name]
        return tube(base.limb([arm["root"], arm["shoulder"], arm["elbow"], arm["hand"]], 0.3, places), ahead, aside, (0.15, 1.0, 0.35 * side))

    colors = painted((len(places) - 1, AROUND), COAT)
    lay(colors, ((places[:-1] + places[1:]) / 2.0)[:, None] > 2.36, toned(COAT, 0.7))
    # Worn through at the elbow, and patched.
    lay(colors, (np.abs((places[:-1] + places[1:]) / 2.0 - 1.45)[:, None] < 0.22) & (np.cos(ROUND - math.pi) > 0.35)[None, :], PATCH)
    return Surface(f"sleeve.{name}", f"arm.{name}", laid, colors, 0.84)


def finger(name):
    """The finger he points with: out of his fist by as much as the stance says."""
    rows = np.linspace(0.0, 1.0, 20)

    def laid(stance):
        arm = stance[name]
        out = 1.0 + 3.6 * float(arm["points"])
        middles = arm["hand"] + np.outer(rows * out, arm["fore"]) + np.array((0.0, 0.0, 0.35))
        thick = 0.95 * np.sqrt(np.clip(1.0 - rows**6, 0.0, 1.0)) + 0.01
        return tube(middles, thick, thick)

    return Surface(f"finger.{name}", f"hand.{name}", laid, painted((len(rows) - 1, AROUND), SKIN), 0.92)


# ---------------------------------------------------------------- his head ---

FACE = curve([(-5.8, 0.6, -0.4, 0.6), (-5.4, 2.6, -1.6, 1.9), (-4.0, 4.1, -3.2, 3.1), (-2.0, 4.6, -4.2, 3.8), (0.0, 4.7, -4.5, 4.1),
              (2.4, 4.8, -4.5, 4.2), (4.0, 3.7, -3.8, 3.5), (5.0, 1.8, -2.2, 2.0), (5.3, 0.4, -0.4, 0.4)])  # fmt: skip
LIP, CHIN = -1.7, -2.3  # the edges of his mouth when it is shut
LONG = 3.7  # his beard, below his lip
GAPES = 3.6  # how far his chin drops when it is wide open


def _drop(rest):
    """How much of his jaw's fall a point below his lip follows."""
    return ramp(-rest[..., 2], -LIP, -CHIN) * ramp(rest[..., 0], -3.0, 1.0)


def head():
    # Rows lie close where the mouth is: shut, it is a line, and it is these rows that part.
    heights = np.concatenate([np.linspace(-5.8, CHIN, 34), np.linspace(CHIN, LIP, 24)[1:], np.linspace(LIP, 5.3, 60)[1:]])
    rest = body.rings(heights, *FACE(heights).T)
    nose = np.exp(-((rest[..., 1] / 1.05) ** 2)) * (np.cos(ROUND) > 0.0)
    rest[..., 0] += nose * (2.0 * np.exp(-(((heights - 0.1) / 1.1) ** 2)))[:, None]
    drops = _drop(rest)
    inside = np.exp(-(((heights - 0.5 * (LIP + CHIN)) / 0.3) ** 4))[:, None] * (np.cos(ROUND) > 0.0) * np.exp(-((rest[..., 1] / 2.7) ** 4))

    def laid(stance):
        made = rest.copy()
        gape = GAPES * stance["open"]
        made[..., 2] -= gape * drops
        made[..., 0] -= 0.25 * gape * drops + 2.4 * stance["open"] * inside
        return stance["head"] @ (made + SKULL)

    high = ((heights[:-1] + heights[1:]) / 2.0)[:, None]
    round_ = (SIGNED + 180.0 / AROUND)[None, :]
    across = np.sin(np.radians(round_)) * 4.3
    aside = np.abs(across)
    ahead = np.abs(round_) < 80.0
    colors = painted((len(high), AROUND), SKIN)
    lay(colors, ahead & (aside > 2.1) & (high < 0.6), HOLLOW)
    # Gray everywhere but round his eyes, his nose and his hollow cheeks.
    lay(colors, (np.abs(round_) > 74.0) | (high > 3.5 - 0.10 * aside) | (high < -1.05 - 0.12 * aside), GRAY)
    mouth = 2.8 * np.sqrt(np.clip(1.0 - ((high - 0.5 * (LIP + CHIN)) / 0.36) ** 2 * 0.55, 0.0, 1.0))
    lay(colors, ahead & (high < LIP) & (high > CHIN) & (aside < mouth), MOUTH)
    lay(colors, ahead & (high < LIP) & (high > LIP - 0.1) & (aside < 1.4), TEETH)
    lay(colors, ahead & (np.abs(aside - 2.1) < 1.35) & (np.abs(high - 1.1) < 1.0), HOLLOW)
    lay(colors, ahead & (np.abs(aside - 2.0) < 1.0) & (np.abs(high - 1.15) < 0.7), EYE)
    lay(colors, ahead & (aside > 0.7) & (aside < 3.5) & (np.abs(high - 2.05 - 0.15 * (aside - 0.7)) < 0.42), BROW)
    return Surface("head", "head", laid, colors, 0.9, -0.15)


def beard():
    """His beard: from his ears round under his chin to his collar, uncut and uneven, and it goes with his jaw."""
    down = np.linspace(0.0, 1.0, 60)
    # How far below the lip, how far ahead of the skull's middle the bulk of it is, how deep and how wide.
    shape = curve([(0.0, 2.4, 1.4, 2.8), (0.2, 2.4, 2.4, 3.4), (0.5, 2.4, 2.4, 3.3), (0.8, 2.5, 1.9, 2.6), (0.95, 2.6, 1.3, 1.8), (1.0, 2.7, 0.25, 0.3)])
    middle, deep, wide = shape(down).T
    tufts = 1.0 + 0.13 * np.cos(9.0 * ROUND)[None, :] * ramp(down, 0.3, 0.8)[:, None]
    rest = np.empty((len(down), AROUND, 3))
    rest[..., 0] = middle[:, None] + deep[:, None] * tufts * np.cos(ROUND)
    rest[..., 1] = wide[:, None] * tufts * np.sin(ROUND)
    rest[..., 2] = (CHIN - 0.35 - LONG * down)[:, None] - 0.7 * np.cos(4.0 * ROUND + 0.8)[None, :] * down[:, None]
    colors = painted((len(down) - 1, AROUND), GRAY)

    def laid(stance):
        gape = GAPES * stance["open"]
        made = rest.copy()
        made[..., 2] -= gape * 0.95
        made[..., 0] -= 0.2 * gape
        # The end of it swings with his head and lies on his coat.
        made[..., 0] += 0.6 * down[:, None] ** 2
        return stance["head"] @ (made + SKULL)

    lay(colors, (np.cos(9.0 * ROUND) < -0.7)[None, :] & (((down[:-1] + down[1:]) / 2.0)[:, None] > 0.35), BROW)
    return Surface("beard", "head", laid, colors, 0.86, 0.1)


def moustache():
    """What hangs over his lip on both sides of the mouth."""
    along = np.linspace(-1.0, 1.0, 50)
    middles = np.stack([4.8 - 1.5 * along**2, 2.8 * along, -1.05 - 1.0 * np.abs(along) ** 1.5], -1)
    thick = 0.75 * np.sqrt(np.clip(1.0 - along**4, 0.0, 1.0)) + 0.02
    rest = tube(middles, thick, thick, (1.0, 0.0, 0.0))
    return Surface("moustache", "head", lambda stance: stance["head"] @ (rest + SKULL), painted((len(along) - 1, AROUND), GRAY), 0.86, 0.1)


def locks():
    """The gray hair that shows at his brow and down his temples, under the edge of the hood."""
    along = np.linspace(-1.0, 1.0, 90)
    angle = np.radians(62.0) * along
    waves = 0.55 * np.cos(np.pi * 5.0 * along + 0.7 * np.abs(along))
    middles = np.stack([2.6 + 1.2 * np.cos(angle), 4.3 * np.sin(angle), 0.4 + 4.0 * np.cos(angle) + waves], -1)
    thick = (0.42 + 0.34 * np.cos(np.pi * 6.0 * along + 0.8)) * np.sqrt(np.clip(1.0 - along**4, 0.0, 1.0)) + 0.02
    rest = tube(middles, thick, thick, (1.0, 0.0, 0.0))
    return Surface("locks", "head", lambda stance: stance["head"] @ (rest + SKULL), painted((len(along) - 1, AROUND), GRAY), 0.84, 0.15)


def hood():
    """The hood of the sweater he has on under the coat, up over his head, as dark as the coat: it opens round his face, and it is hollow."""
    # From the back of it to its edge, then back along the inside. How far ahead, how wide, how high above and below the skull's middle.
    outside = curve([(0.0, -6.4, 0.3, 0.6, 0.2), (0.12, -6.0, 2.5, 3.4, -2.6), (0.35, -4.3, 4.4, 5.4, -5.4), (0.6, -1.7, 5.2, 6.4, -7.4), (0.85, 0.3, 5.3, 6.4, -8.0),
                     (1.0, 1.7, 5.1, 6.1, -8.0)])  # fmt: skip
    out = np.linspace(0.0, 1.0, 70)
    ahead, wide, top, bottom = outside(out).T
    back = np.linspace(0.0, 1.0, 22)[1:]
    ahead = np.concatenate([ahead, 1.7 - 3.0 * back])
    wide, top, bottom = (np.concatenate([own, own[-1] + sign * np.minimum(back * 5.0, 1.0) * 0.9]) for own, sign in ((wide, -1.0), (top, -1.0), (bottom, 1.0)))
    middle, tall = (top + bottom) / 2.0, (top - bottom) / 2.0
    rest = np.empty((len(ahead), AROUND, 3))
    # A ring stands upright: its first column is at the top.
    rest[..., 1] = -wide[:, None] * np.sin(ROUND) * (1.0 - 0.10 * np.clip(-np.cos(ROUND), 0.0, 1.0))
    rest[..., 2] = middle[:, None] + tall[:, None] * np.cos(ROUND)
    rest[..., 0] = ahead[:, None] - 0.10 * (rest[..., 2] - 2.0) + 0.9 * np.exp(-((ROUND - np.where(ROUND > math.pi, math.tau, 0.0)) ** 2) / 0.25)[None, :]
    colors = painted((len(ahead) - 1, AROUND), HOOD)
    lay(colors, (np.arange(len(ahead) - 1) > 69)[:, None], LINING)
    lay(colors, (np.abs(np.arange(len(ahead) - 1) - 66) < 4)[:, None], toned(HOOD, 0.74))

    def laid(stance):
        high = (stance["head"] @ (rest + SKULL), stance["chest"] @ (rest + SKULL + (1.5, 0.0, -0.5)))
        share = ramp(rest[..., 2], -7.5, -2.0)[..., None]
        return high[0] * share + high[1] * (1.0 - share)

    return Surface("hood", "hood", laid, colors, 0.84)


def surfaces(far):
    base.TROUSERS, base.BLACK = TROUSERS, SHOE
    made = [coat(), head(), beard(), moustache(), locks(), hood(), finger("L")]
    for name in "LR":
        made += [sleeve(name), body.hand(name, SKIN), base.leg(name, name == far), base.shoe(name)]
    return made


# ---------------------------------------------------------------- how he walks ---

LIFTS = 1.3  # how high a foot comes off the ground
REACH = CYCLE / 4.0 + 1.2


def _walk(frame):
    """A walk of short flat steps: a standing foot keeps its spot over the ground he covers, the other is drawn past it close to the ground."""
    gait = base.Gait(body.POLICEMAN / "walk.json", CYCLE)
    phase = 8.0 * (frame % PICTURES) / PICTURES
    made = {"hips": 0.972 + 0.5 * (float(gait.told("hips", phase)) - 0.975), "hip_turn": float(gait.told("hip_turn", phase)), "feet": 3.0}
    made["shoulder_turn"] = float(gait.told("shoulder_turn", phase))
    for name, own in (("L", phase), ("R", (phase + 4.0) % 8.0)):
        if own <= 4.0 + 1e-6:
            leg = {"sole": 0.45 * float(gait.told("sole", own)), "ball": REACH - CYCLE * own / 8.0}
            leg["toes"] = 0.45 * float(gait.told("toes", own))
        else:
            share = (own - 4.0) / 4.0
            eased = share * share * (3.0 - 2.0 * share)
            leg = {"ball in the air": REACH - CYCLE / 2.0 * (1.0 - eased), "lift": LIFTS * math.sin(math.pi * share) ** 0.8}
            leg["sole"] = 0.45 * (float(gait.told("sole", 4.0)) * (1.0 - eased) + float(gait.told("sole", 0.0)) * eased)
            leg["toes"] = leg["sole"]
        made[name] = {"leg": leg}
    return made


def _in_the_air(pose):
    """The pose with the bones of the leg that swings, from where its foot is to be."""
    for name, other, side in (("L", "R", 1.0), ("R", "L", -1.0)):
        leg = pose[name]["leg"]
        if "ball" in leg:
            continue
        # How high his hips are is what the standing leg allows.
        hips = base.HIP_HIGH * pose["hips"]
        stands = pose[other]["leg"]
        hip = turn("Z", pose["hip_turn"]) @ np.array((0.0, -side * base.HIP_WIDE, 0.0))
        ankle = base.foot_at(stands["ball"], stands["sole"], -side * pose["feet"])
        longest = (base.THIGH + base.SHIN - 0.06) ** 2
        hips = min(hips, ankle[2] + math.sqrt(longest - (ankle[0] - hip[0]) ** 2 - (ankle[1] - hip[1]) ** 2))
        hip = turn("Z", pose["hip_turn"]) @ np.array((0.0, side * base.HIP_WIDE, 0.0))
        aim = base.foot_at(leg["ball in the air"], leg["sole"], 0.0)
        ahead, below = aim[0] - hip[0], hips - aim[2] - leg["lift"]
        far = min(math.hypot(ahead, below), base.THIGH + base.SHIN - 0.08)
        fold = math.degrees(math.acos((base.THIGH**2 + base.SHIN**2 - far**2) / (2.0 * base.THIGH * base.SHIN)))
        up = math.degrees(math.acos((base.THIGH**2 + far**2 - base.SHIN**2) / (2.0 * base.THIGH * far)))
        leg |= {"knee": 180.0 - fold, "thigh": math.degrees(math.atan2(ahead, below)) + up}
    return pose


# ---------------------------------------------------------------- how he rants ---

# Where his ranting hand is, in the chest's own ways: ahead, to its side, up.
BASE = (5.4, 6.6, 19.0)
LOW = (7.6, 6.2, 21.6)
FIST_UP, FIST_BACK = (6.4, 9.4, 40.6), (8.8, 8.8, 35.8)
DRAWN, JAB = (5.0, 9.6, 40.2), (9.0, 9.0, 36.4)
# Raised, his hand is beside his head and never before his face: how much further ahead and up he has it, by the side he is seen from.
BESIDE = {"front": (-2.5, 0.0, 1.2), "front_diagonal": (1.5, 0.0, -0.6), "side": (3.8, 0.0, -2.0), "back_diagonal": (1.5, 0.0, -0.6), "back": (-1.0, 0.0, 0.6)}
HOLDS = (5.8, -1.8, 23.4)  # his other hand, at the edge of his coat

# When, in walks; his hand; how far the finger is out; how far he leans, is turned to his left, looks to his left, tips his head down, thrusts it
# forward; how wide his mouth is open.
MUTTERING = [
    (0.00, BASE, 0.0, 9.0, 0.0, 0.0, 2.0, 1.2, 0.10),
    (0.14, LOW, 0.2, 10.0, 0.0, 4.0, 6.0, 2.0, 0.50),
    (0.28, BASE, 0.2, 9.0, 0.0, 8.0, 1.0, 1.0, 0.08),
    (0.42, LOW, 0.3, 10.0, 0.0, 10.0, 5.0, 1.9, 0.45),
    (0.56, BASE, 0.1, 9.0, 0.0, 6.0, 0.0, 0.9, 0.05),
    (0.72, LOW, 0.1, 10.0, 0.0, 0.0, 5.0, 1.8, 0.40),
    (0.86, BASE, 0.0, 9.0, 0.0, -2.0, 1.0, 1.1, 0.10),
]
RANTING = [
    (0.00, BASE, 0.0, 9.0, 0.0, 0.0, 2.0, 1.2, 0.10),
    (0.16, FIST_UP, 0.0, 6.0, 5.0, 6.0, -12.0, 1.8, 1.00),
    (0.32, FIST_BACK, 0.0, 10.0, 2.0, 12.0, -2.0, 3.0, 0.45),
    (0.47, FIST_UP, 0.0, 6.0, 5.0, 14.0, -13.0, 1.8, 1.00),
    (0.62, FIST_BACK, 0.0, 10.0, 2.0, 12.0, -2.0, 3.0, 0.40),
    (0.76, FIST_UP, 0.1, 6.0, 5.0, 4.0, -13.0, 1.8, 1.00),
    (0.93, DRAWN, 0.8, 6.0, 6.0, -6.0, -2.0, 0.6, 0.20),
    (1.07, JAB, 1.0, 12.0, -6.0, -14.0, -8.0, 3.4, 1.00),
    (1.21, DRAWN, 1.0, 7.0, 5.0, -16.0, -1.0, 0.9, 0.25),
    (1.35, JAB, 1.0, 12.0, -6.0, -14.0, -9.0, 3.6, 1.00),
    (1.49, DRAWN, 1.0, 7.0, 5.0, -8.0, -1.0, 0.9, 0.25),
    (1.63, JAB, 1.0, 12.0, -6.0, 0.0, -8.0, 3.4, 0.95),
    (1.82, LOW, 0.4, 10.0, 0.0, 2.0, 4.0, 1.8, 0.30),
]


def _told(rows, walks):
    flat = [(when, *hand, *rest) for when, hand, *rest in rows]
    return curve([(row[0] + round_, *row[1:]) for round_ in (-walks, 0.0, walks) for row in flat])


_MUTTERING, _RANTING = _told(MUTTERING, 1.0), _told(RANTING, 2.0)


def pose(frame):
    """How he is in one of his pictures: 0 to 31 mutters, 32 to 95 rants."""
    frame %= ROUND_PICTURES
    told = (_MUTTERING(frame / PICTURES) if frame < MUTTERS else _RANTING((frame - MUTTERS) / PICTURES))[0]
    made = _in_the_air(_walk(frame))
    points, lean, turned, look, nod, thrust, wide = (float(v) for v in told[3:10])
    made |= {"lean": lean, "mean lean": 8.0, "look": look, "nod": nod, "thrust": thrust, "open": float(np.clip(wide, 0.0, 1.0))}
    made["shoulder_turn"] = turned + 0.35 * made["shoulder_turn"]
    made["L"] |= {"at": tuple(told[:3]), "elbow": (-0.5, 0.9, -0.7), "points": float(np.clip(points, 0.0, 1.0))}
    made["R"] |= {"at": HOLDS, "elbow": (-0.3, 1.0, -0.8)}
    return made


LOOKS = 30.0  # seen from his side he turns his face a little toward the viewer, or his mouth would be a notch in his profile


def stance(frame, view):
    told = pose(frame)
    if view.startswith("side"):
        side = 1.0 if view.endswith("_west") else -1.0
        told["look"] += side * LOOKS
        told["shoulder_turn"] += side * 8.0
    up = float(ramp(np.array(told["L"]["at"][2]), 24.0, 34.0))
    told["L"]["at"] = tuple(np.array(told["L"]["at"]) + up * np.array(BESIDE[view.removesuffix("_west")]))
    made = body.stand(told)
    made["L"]["points"] = told["L"]["points"]
    return body.steadied(made, view)


__all__ = ["NECK", "ROUND_PICTURES", "stance", "surfaces"]
