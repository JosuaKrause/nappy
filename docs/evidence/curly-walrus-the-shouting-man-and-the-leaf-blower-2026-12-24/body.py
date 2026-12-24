"""The body both men have: the size and the walk of the crowd's modelled pedestrian, seen by the crowd's camera.

The way a figure is made is the policeman's (`policeman.py` of `quiet-puffin-blender-policeman-2026-12-14`), run from its own folder: every
surface is a grid of points laid anew over the joints for each picture, two tones, one line round each part. **The measures are the crowd's**
(`walker.py` of `speckled-magpie-blender-walker-2026-12-13`): hips, shoulders, head and shoes at its heights, 42 pixels from the sole to the
hair at 25 pixels a meter, the camera 40 degrees down, and 34.9 pixels of ground to a walk of two steps, over which a standing foot keeps its
spot. Only the arms are longer, as long as a real body's, since both men do what they do with their arms.

One unit is one pixel of the game's picture; a man stands over the origin on z = 0 and faces +x, y is to his left.
"""

import math
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
POLICEMAN = EVIDENCE / "quiet-puffin-blender-policeman-2026-12-14"
sys.path.insert(0, str(POLICEMAN))
import policeman as base  # noqa: E402

PITCH = 40.0
DOWN, UPRIGHT = math.sin(math.radians(PITCH)), math.cos(math.radians(PITCH))
# A step on the game's ground is as long down the screen as across it, and the camera shortens the scene's: so a way on a slant is turned further.
SLANT = math.degrees(math.atan2(1.0 / DOWN, 1.0))
VIEWS = {"side": 0.0, "front_diagonal": -SLANT, "front": -90.0, "front_diagonal_west": SLANT - 180.0}
VIEWS |= {"side_west": 180.0, "back_diagonal_west": 180.0 - SLANT, "back": 90.0, "back_diagonal": SLANT}
# How the game names the ways, and the view of the model each is.
WAYS = {"east": "side", "south-east": "front_diagonal", "south": "front", "south-west": "front_diagonal_west"}
WAYS |= {"west": "side_west", "north-west": "back_diagonal_west", "north": "back", "north-east": "back_diagonal"}

HIP, NECK, HEAD = 21.3, 30.5, 36.3  # heights of the hips, the neck and the head's middle
CYCLE = math.pi / 0.09  # the ground of one walk of two steps
PICTURES = 32  # of one such walk

OWN = {
    "PITCH": PITCH, "DOWN": DOWN, "UPRIGHT": UPRIGHT, "VIEWS": VIEWS, "up": lambda height: height,
    "LIGHT": np.array((0.0, -0.45, 0.89)) / np.linalg.norm((0.0, -0.45, 0.89)), "SHADE": 0.84, "OUTLINE": 0.5,
    "HIP_HIGH": HIP, "ANKLE": 1.9, "HEEL": -2.3, "BALL": 2.9, "TOE": 5.0, "HIP_WIDE": 2.5, "FEET_WIDE": 2.7,
    "THIGH": 0.5 * (HIP - 1.9) + 0.02, "SHIN": 0.5 * (HIP - 1.9) + 0.02, "WAIST": 23.3, "NAPE": NECK, "BELT": (18.9, 21.0),
    "SHOULDER": np.array((-0.2, 6.2, 29.0)), "SLEEVE_ROOT": np.array((-0.2, 4.0, 29.9)), "UPPER_ARM": 7.6, "FORE_ARM": 7.4,
    "SKULL": np.array((0.2, 0.0, HEAD)), "through_the_jacket": lambda _man, _group: 0.0, "head_of": lambda _man, _group: None,
}  # fmt: skip
for _name, _value in OWN.items():
    if not hasattr(base, _name):
        raise SystemExit(f"policeman.py has no {_name}")
    setattr(base, _name, _value)

AROUND, ROUND, SIGNED = base.AROUND, base.ROUND, base.SIGNED
Move, Surface = base.Move, base.Surface
curve, lay, painted, ramp, toned, tube, turn, unit = (
    getattr(base, name) for name in ("curve", "lay", "painted", "ramp", "toned", "tube", "turn", "unit")
)
SKULL = base.SKULL


def walk(frame):
    """How he steps in one of the pictures of a walk, as the crowd's people do."""
    gait = base.Gait(POLICEMAN / "walk.json", CYCLE)
    # A shoe lands a little nearer to him than the clip's, as the crowd's.
    gait.reach = CYCLE / 4.0 + 1.4
    return gait.pose(frame % PICTURES, PICTURES)


def stand(pose):
    """`policeman.stand()`, with the head turned, tipped and thrust forward as the pose says, and a hand where it is asked to be.

    An arm may have `at`, where the hand is, in the chest's own ways, and `elbow`, the way its elbow points, in the place of its bones.
    """
    plain = {"upper": (0.0, 0.1, -1.0), "fore": (0.0, 0.1, -1.0)}
    made = base.stand(pose | {name: plain | pose[name] for name in "LR"})
    tipped = Move.about((-0.4, 0.0, NECK), turn("Z", pose.get("look", 0.0)) @ turn("Y", pose.get("nod", 0.0)))
    made["head"] = Move(to=(pose.get("thrust", 0.0), 0.0, 0.0)) @ made["head"] @ tipped
    made["open"] = pose.get("open", 0.0)
    for name, side in (("L", 1.0), ("R", -1.0)):
        arm = pose[name]
        made[name]["open"] = arm.get("palm", 0.0)
        if "at" in arm:
            hand = made["chest"] @ np.array(arm["at"], dtype=float)
            shoulder = made[name]["shoulder"]
            far = np.linalg.norm(hand - shoulder)
            longest = base.UPPER_ARM + base.FORE_ARM - 0.05
            if far > longest:
                raise SystemExit(f"hand {name} is {far:.1f} from its shoulder, the arm {longest:.1f} long")
            pole = np.array(arm.get("elbow", (-0.6, 0.8, -0.6)), dtype=float) * (1.0, side, 1.0)
            elbow = base.bent(shoulder, hand, base.UPPER_ARM, base.FORE_ARM, pole)
            made[name] |= {"elbow": elbow, "hand": hand, "fore": unit(hand - elbow)}
    return made


def feet_keep_their_spot(poses):
    """How far a standing foot strays from its spot on the ground he covers over a walk, and from the ground itself; it stops at a tenth of a pixel."""
    spots, off, high = {}, 0.0, 0.0
    for n, each in enumerate(poses):
        made = stand(each)
        for name in "LR":
            if made[name]["stands"]:
                # Up on its heel, the heel is what stands.
                sole = each[name]["leg"]["sole"]
                end = base.HEEL if sole > 0.0 else base.BALL
                at = made[name]["foot"] @ np.array((end, 0.0, 0.0)) - (end, 0.0, 0.0)
                spot = at[0] + CYCLE * n / PICTURES
                run = spots.setdefault(name, [])
                if not run or n - run[-1][0] > 1:
                    run.clear()
                run.append((n, spot))
                off, high = max(off, abs(spot - run[0][1])), max(high, abs(at[2]))
    if off > 0.1 or high > 0.1:
        raise SystemExit(f"a standing foot slides {off:.2f} px and is {high:.2f} px off the ground")
    return {"a standing foot slides at most": round(float(off), 3), "is off the ground at most": round(float(high), 3)}


def steadied(stance, view):
    """The stance with his head moved by up to half a pixel each way, so that its middle is on a pixel's corner in every picture."""
    facing = turn("Z", VIEWS[view])
    x, deep, high = facing @ (stance["head"] @ SKULL)
    y = deep * DOWN + high * UPRIGHT
    move = np.array((round(x) - x, 0.0, 0.0)) + (round(y) - y) * np.array((0.0, DOWN, UPRIGHT))
    return stance | {"head": Move(to=facing.T @ move) @ stance["head"]}


def hand(name, color):
    """A fist that opens into a flat hand with its fingers spread, as `open` of the arm goes from 0 to 1."""
    rows = np.linspace(0.0, math.pi, 28)

    def laid(stance):
        arm = stance[name]
        open_ = float(arm["open"])
        middles = arm["hand"] + np.outer(-np.cos(rows) * (1.8 + 0.9 * open_) + 0.9 * open_, arm["fore"])
        thick = (1.65 - 0.55 * open_) * np.sin(rows) ** 0.8 + 0.01
        # Open, it is widest at the ends of its fingers.
        broad = (1.6 + 0.65 * open_) * np.sin(rows) ** 0.7 * (1.0 - 0.25 * open_ * np.cos(rows)) + 0.01
        return tube(middles, thick, broad)

    return Surface(f"hand.{name}", f"hand.{name}", laid, painted((len(rows) - 1, AROUND), color), 0.9)


def rings(heights, ahead, behind, wide, square=1.0):
    """Level rings: how far each reaches ahead, behind and to each side."""
    cos, sin = [np.sign(v) * np.abs(v) ** square for v in (np.cos(ROUND), np.sin(ROUND))]
    made = np.empty((len(heights), AROUND, 3))
    made[..., 0] = ((ahead + behind) / 2.0)[:, None] + ((ahead - behind) / 2.0)[:, None] * cos
    made[..., 1] = wide[:, None] * sin
    made[..., 2] = heights[:, None]
    return made


def follows(stance, rest, low, high):
    """Points of the trunk where the stance has them: the chest's over `high`, the hips' under `low`, between them some of both."""
    share = ramp(rest[..., 2], low, high)[..., None]
    return (stance["chest"] @ rest) * share + (stance["pelvis"] @ rest) * (1.0 - share)


def swung(stance, rest, laid, hip=HIP - 1.0):
    """The cloth below the hips, `laid`, swung about them: before him with the thigh that is ahead, behind him with the other."""
    hangs = np.clip(hip - rest[..., 2], 0.0, None)
    left, front = ramp(rest[..., 1], -2.6, 2.6), ramp(rest[..., 0], -3.5, 3.5)
    swings = {}
    for name in "LR":
        way = stance[name]["knee"] - stance[name]["hip"]
        swings[name] = math.atan2(way[0], max(-way[2], 1.0))
    ahead, behind = [], []
    for own, other in (("L", "R"), ("R", "L")):
        ahead.append(max(swings[own], 0.35 * swings[other], -0.07))
        behind.append(min(swings[own], 0.35 * swings[other], 0.07))
    before = left * ahead[0] + (1.0 - left) * ahead[1]
    after = left * behind[0] + (1.0 - left) * behind[1]
    angle = (front * before + (1.0 - front) * after) * ramp(hangs, 0.0, 3.0)
    laid[..., 0] += hangs * np.sin(angle)
    laid[..., 2] += hangs * (1.0 - np.cos(angle))
    return laid
