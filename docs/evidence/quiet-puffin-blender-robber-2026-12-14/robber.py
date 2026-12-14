"""Models the robber in Blender and renders him waiting, warning her, coming at her, lunging, running and fleeing.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python robber.py -- --out DIR

He is made with the policeman's script, `policeman.py` in the folder of evidence beside this one: its camera, its
scale, its line, its skeleton, its legs, shoes, sleeves and hands, its gaits (`walk.json`, `jog.json`,
`sprint.json`) and its checks. This file holds what is his own: the colors, the hood, the coat, the handbag, the
poses and the walk with which he comes at her.

Nothing on him is on one side and he is lit from neither, so a western picture is the eastern one mirrored, half a
cycle later. All eight views are rendered all the same, and `compose.py` counts what differs.

For every picture it writes `<name>_<view>_<frame>.png`, the game's picture, and `<name>_<view>_<frame>@6x.png`, the
same render finer than the game ever shows it. `report.json` has the canvases, the anchors and what the checks
measured. It stops when a standing foot leaves the ground, when a leg comes through the coat at all, or when a pixel of his hood changes from one picture of a gait to the next in a view.
"""

import argparse
import json
import math
import sys
from pathlib import Path

import bpy
import numpy as np

HERE = Path(__file__).resolve().parent
POLICEMAN = HERE.parent / "quiet-puffin-blender-policeman-2026-12-14"
sys.path.insert(0, str(POLICEMAN))
import policeman as base  # noqa: E402
from policeman import AROUND, ROUND, SIGNED, Move, Surface, lay, painted, planted, ramp, toned, tube, turn, unit, up  # noqa: E402

# ---------------------------------------------------------------- what is his own ---

# The game's colors of him (`art/events/robber_*.svg`).
COAT, DARK, VOID, SKIN = "353a46", "2b303a", "141419", "d9a878"
BAG, FLAP, CLASP = "c4503c", "9c5a36", "e8b64a"
HOOD_MIDDLE = np.array((0.75, 0.0, up(33.1)))
HOOD = 6.9
HEM = 10.2

# These take the place of the policeman's in his script, whose functions read them: the colors of the sleeves, the
# legs and the shoes, narrower and higher shoulders, a longer neck for the hood, and a light from neither side.
OWN = {
    "SLEEVE": DARK,
    "TROUSERS": "26262e",
    "BLACK": "17171c",
    "LIGHT": unit((0.0, -0.58, 0.81)),
    "SHOULDER": np.array((-0.2, 6.0, up(24.8))),
    "SLEEVE_ROOT": np.array((-0.1, 3.9, up(25.8))),
    "NAPE": up(27.4),
    "SKULL": HOOD_MIDDLE,
}
for name, value in OWN.items():
    if not hasattr(base, name):
        raise SystemExit(f"policeman.py has no {name}")
    setattr(base, name, value)

# ---------------------------------------------------------------- his shapes ---

COAT_ROUND = base.curve(
    [(HEM, 4.9, -4.8, 6.3), (13.0, 4.8, -4.7, 6.2), (17.2, 4.7, -4.6, 6.1), (21.0, 4.7, -4.5, 6.1), (24.4, 4.4, -4.1, 6.1), (26.0, 3.6, -3.7, 5.2), (27.4, 2.3, -2.7, 2.7)]
)
HIP = base.HIP_HIGH
LINING = np.array((0.02, 0.4, 0.75, 0.95))  # rings inside the hem, so that the coat is open below and dark in there


def coat():
    heights = np.linspace(HEM, 27.4, 150)
    ahead, behind, wide = COAT_ROUND(heights).T
    cos, sin = [np.sign(v) * np.abs(v) ** 0.9 for v in (np.cos(ROUND), np.sin(ROUND))]
    rest = np.empty((len(heights), AROUND, 3))
    rest[..., 0] = ((ahead + behind) / 2.0)[:, None] + ((ahead - behind) / 2.0)[:, None] * cos
    rest[..., 1] = wide[:, None] * sin
    rest[..., 2] = up(heights)[:, None]
    share_up = ramp(heights, 17.5, 22.0)[:, None, None]
    hangs = np.clip(HIP - rest[..., 2], 0.0, None)
    left, front = ramp(rest[..., 1], -2.6, 2.6), ramp(np.cos(ROUND), -0.75, 0.75)[None, :]

    def laid(stance):
        made = (stance["chest"] @ rest) * share_up + (stance["pelvis"] @ rest) * (1.0 - share_up)
        # Below the hip the cloth swings about it: before him with the thigh that is ahead, behind him with the other.
        swings = {}
        for name in "LR":
            way = stance[name]["knee"] - stance[name]["hip"]
            swings[name] = math.atan2(way[0], max(-way[2], 1.0))
        ahead_, behind_ = [], []
        for own, other in (("L", "R"), ("R", "L")):
            ahead_.append(max(swings[own], 0.35 * swings[other], -0.07))
            behind_.append(min(swings[own], 0.35 * swings[other], 0.07))
        before = left * ahead_[0] + (1.0 - left) * ahead_[1]
        after = left * behind_[0] + (1.0 - left) * behind_[1]
        angle = (front * before + (1.0 - front) * after) * ramp(hangs, 0.0, 3.0)
        made[..., 0] += hangs * np.sin(angle)
        made[..., 2] += hangs * (1.0 - np.cos(angle))
        rim = made[0]
        middle = rim.mean(axis=0)
        inside = middle + (rim - middle) * LINING[:, None, None] + (1.0 - LINING)[:, None, None] * np.array((0.0, 0.0, 1.6))
        return np.concatenate([inside, made])

    high = np.concatenate([np.full(len(LINING), 0.0), (heights[:-1] + heights[1:]) / 2.0])[:, None]
    round_ = (SIGNED + 180.0 / AROUND)[None, :]
    across = np.concatenate([np.zeros(len(LINING)), wide[:-1]])[:, None] * np.sin(np.radians(round_))
    colors = painted((len(high), AROUND), COAT)
    # The skirt is darker than the body of it, as today.
    lay(colors, high < 15.0, DARK)
    lay(colors, np.abs(high - 15.0) < 0.28, base.LINE)
    # Its closing in front, its seam behind.
    lay(colors, (np.abs(across) < 0.3) & (high > 1.0) & (high < 24.5), toned(COAT, 0.72))
    lay(colors, high < 1.0, VOID)
    return Surface("coat", "coat", laid, colors, 0.85)


def cowl():
    """The folds in which the hood lies on his shoulders."""
    rows = np.linspace(0.0, 1.0, 40)
    shape = base.curve([(0.0, 4.9, -4.6, 5.6, 24.6), (0.25, 5.1, -4.9, 5.9, 25.6), (0.6, 4.8, -4.9, 5.4, 27.4), (1.0, 3.6, -4.0, 4.2, 29.4)])
    ahead, behind, wide, high = shape(rows).T
    rest = np.empty((len(rows), AROUND, 3))
    rest[..., 0] = ((ahead + behind) / 2.0)[:, None] + ((ahead - behind) / 2.0)[:, None] * np.cos(ROUND)
    rest[..., 1] = wide[:, None] * np.sin(ROUND)
    rest[..., 2] = up(high[:, None] - 0.9 * np.clip(np.cos(ROUND), 0.0, 1.0))
    return Surface("cowl", "cowl", lambda stance: stance["chest"] @ rest, painted((len(rows) - 1, AROUND), DARK), 0.85)


# The opening of the hood, as how far round its ball it is from straight ahead: up and down, and to the sides.
OPEN_HIGH, OPEN_WIDE, LOOKS_DOWN = 42.0, 57.0, -8.0


def hood():
    """A ball of cloth round his head, drawn out a little behind, open in front and hollow."""
    reach = 1.0 / np.sqrt((np.cos(ROUND) / OPEN_HIGH) ** 2 + (np.sin(ROUND) / OPEN_WIDE) ** 2)
    outer, inner = np.linspace(0.0, 1.0, 100), np.linspace(0.0, 1.0, 14)[1:]
    turns = np.radians(outer[:, None] * (180.0 - reach)[None, :])
    back, aside = -np.cos(turns), np.sin(turns)
    ball = np.stack([back, aside * np.sin(ROUND), aside * np.cos(ROUND)], axis=-1)
    tip = unit((-1.0, 0.0, 0.55))
    ball *= HOOD * (1.0 + 0.1 * np.exp(-((1.0 - ball @ tip) / 0.22)))[..., None]
    rim = ball[-1]
    lining = np.stack([rim * (1.0 - 0.97 * s**1.2, 1.0 - 0.97 * s**3, 1.0 - 0.97 * s**3) - (1.5 * s, 0.0, 0.0) for s in inner])
    rest = np.concatenate([ball, lining]) @ turn("Y", LOOKS_DOWN).T
    colors = painted((len(rest) - 1, AROUND), DARK)
    colors[len(outer) - 1 :] = base.linear(VOID)
    # The fold behind, where it gathers over the nape.
    middle = (rest[:-1] + rest[1:]) / 2.0
    fold = (middle[..., 0] < -1.5) & (np.abs(middle[..., 2] + 4.3 - 0.05 * middle[..., 1] ** 2) < 0.4) & (np.abs(middle[..., 1]) < 4.0)
    lay(colors, fold, COAT)
    return Surface("hood", "cap", lambda stance: stance["head"] @ (rest + HOOD_MIDDLE), colors, 0.85)


def face(chin):
    """What is in the hood: nothing but the dark, and the edge of a chin where he looks back."""
    rows = np.linspace(0.0, math.pi, 60)
    rest = np.empty((len(rows), AROUND, 3))
    rest[..., 0] = 1.2 + 4.9 * np.sin(rows)[:, None] * np.cos(ROUND)
    rest[..., 1] = 4.6 * np.sin(rows)[:, None] * np.sin(ROUND)
    rest[..., 2] = -4.6 * np.cos(rows)[:, None]
    colors = painted((len(rows) - 1, AROUND), VOID)
    if chin:
        high = -4.6 * np.cos((rows[:-1] + rows[1:]) / 2.0)[:, None]
        lay(colors, (np.abs(high + 2.9) < 0.75) & (np.abs(SIGNED)[None, :] < 38.0), base.SHADED)
    rest = rest @ turn("Y", LOOKS_DOWN).T
    return Surface("face", "head", lambda stance: stance["head"] @ (rest + HOOD_MIDDLE), colors, None)


def hand(name):
    """The policeman's closed hand, larger by what the pose asks for: the hand she has to see coming."""
    rows = np.linspace(0.0, math.pi, 28)

    def laid(stance):
        arm = stance[name]
        size = float(arm["palm"] or 1.0)
        middles = arm["hand"] + np.outer((-np.cos(rows) * 1.75 + 0.5 * (size - 1.0)) * size, arm["fore"])
        return tube(middles, 1.6 * size * np.sin(rows) ** 0.8 + 0.01, 1.5 * size * np.sin(rows) ** 0.8 + 0.01)

    return Surface(f"hand.{name}", f"hand.{name}", laid, painted((len(rows) - 1, AROUND), SKIN), 0.9)


# The handbag under his arm: its middle beside his chest, its half length, thickness and height, and how far its
# broad side is turned from straight out to ahead, so that it shows from before and from behind as well.
BAG_AT, BAG_HALF, BAG_TURNED = np.array((0.8, 7.9, up(20.9))), (4.3, 1.8, 3.9), 34.0


def handbag(side):
    """The bag he snatched, with its flap and its clasp, and the strap over it."""
    rows = np.linspace(-1.0, 1.0, 60)
    full = (1.0 - np.abs(rows) ** 10) ** 0.5 * (1.06 - 0.1 * rows)
    cos, sin = [np.sign(v) * np.abs(v) ** 0.45 for v in (np.cos(ROUND), np.sin(ROUND))]
    rest = np.stack([BAG_HALF[0] * full[:, None] * cos, BAG_HALF[1] * full[:, None] * sin, np.repeat(BAG_HALF[2] * rows[:, None], AROUND, axis=1)], axis=-1)
    way = turn("Z", -BAG_TURNED)
    mirror = np.array((1.0, side, 1.0))
    high = ((rows[:-1] + rows[1:]) / 2.0)[:, None]
    along = ((rest[:-1] + rest[1:]) / 2.0)[..., 0]
    colors = painted((len(rows) - 1, AROUND), BAG)
    lay(colors, high > 0.3, FLAP)
    lay(colors, np.abs(high - 0.3) < 0.07, base.LINE)
    lay(colors, np.hypot(along, (high - 0.26) * BAG_HALF[2]) < 0.95, CLASP)

    def placed(stance, points):
        return stance["chest"] @ ((points @ way.T + BAG_AT) * mirror)

    arc = np.linspace(0.0, math.pi, 30)
    strap = np.stack([2.5 * np.cos(arc), np.zeros(30), BAG_HALF[2] - 0.3 + 2.7 * np.sin(arc)], axis=1)
    return [
        Surface("bag", "bag", lambda stance: placed(stance, rest), colors, 0.85),
        Surface("strap", "strap", lambda stance: tube(placed(stance, strap), np.full(30, 0.55), np.full(30, 0.55)), painted((29, AROUND), FLAP), None),
    ]


def surfaces(kind):
    """His parts, for the leg that is far from the camera and the arm the bag is under, "-" for neither."""
    far, bag = kind
    made = [coat(), cowl(), hood(), face(bag != "-")]
    for name in "LR":
        made += [base.sleeve(name), hand(name), base.leg(name, name == far), base.shoe(name)]
    return made + ([] if bag == "-" else handbag(1.0 if bag == "L" else -1.0))


def through_the_coat(man, group):
    """How much of his coat a leg that comes through it spoils, in pixels of the game's picture.

    That is where a leg shows with the coat both over and under it, and the line `policeman.picture()` draws round
    such a place, which is most of what is seen of a small one.
    """
    coated = group == man.groups.index("coat") + 1
    legs = np.isin(group, [man.groups.index(f"leg.{name}") + 1 for name in "LR"])
    hole = legs & np.logical_or.accumulate(coated[::-1])[::-1] & np.logical_or.accumulate(coated)
    spoiled = hole.copy()
    if hole.any():
        for dy, dx in base.round_about(base.FOLD / 2.0):
            spoiled |= base.moved(hole, dy, dx) & (group > 0)
    return float(spoiled.sum()) / base.SCALE**2


base.surfaces, base.through_the_jacket = surfaces, through_the_coat

# ---------------------------------------------------------------- how he stands ---

POCKET = {"upper": (-0.24, 0.2, -1.0), "fore": (0.5, -0.8, -0.55)}
REACHES, HELD_OUT = 1.45, 1.2  # how much larger the hand is that reaches for her, and the two he holds out
# The arms' two bones are directions ahead, away from him, up, as in the policeman's.
POSES = {
    "waiting": {"hips": 0.99, "lean": 4.0, "L": {"leg": planted(2.9)} | POCKET, "R": {"leg": planted(2.9)} | POCKET},
    # He warns her where he stands, both feet down and both hands held out low: from the side and from behind at a
    # slant the near hand before him and the far one behind, so that each shows beside his coat.
    "alert": {
        "hips": 0.95,
        "feet": 3.4,
        "lean": 9.0,
        "L": {"leg": planted(-1.8), "upper": (-1.0, 0.45, -1.0), "fore": (-0.75, 0.25, -0.95), "palm": HELD_OUT},
        "R": {"leg": planted(7.4), "upper": (0.35, 0.4, -1.0), "fore": (1.0, 0.15, -0.1), "palm": HELD_OUT},
    },
    "lunging": {
        "hips": 0.87,
        "feet": 1.9,
        "lean": 20.0,
        "shoulder_turn": 26.0,
        "hip_turn": 4.0,
        "L": {"leg": planted(-8.8, -38.0), "upper": (-0.8, 0.55, -0.5), "fore": (0.35, 0.45, -0.8)},
        "R": {"leg": planted(11.0), "upper": (0.95, 0.3, -0.05), "fore": (1.0, 0.15, 0.1), "palm": REACHES},
    },
}
# The views in which he reaches with the other hand, the one that stands clear of him: the policeman's.
OTHER_HAND = {"lunging": base.OTHER_HAND["lunging"], "alert": [view for view in base.VIEWS if view.endswith("_west")]}

# The ground one cycle covers in the scene, over which a standing foot keeps its spot going east or west.
CYCLES = {"creep": 38.0, "walk": base.CYCLES["walk"], "jog": base.CYCLES["jog"], "sprint": base.CYCLES["sprint"], "fleeing": base.CYCLES["sprint"]}
CYCLES["fleeing_left"] = CYCLES["fleeing"]  # the bag under his left arm whichever way he runs, to compare
TABLES = {"creep": "walk", "fleeing": "sprint", "fleeing_left": "sprint"}
FRAMES = base.FRAMES
LOOKS_BACK = 125.0  # how far the hood is turned over the shoulder while he flees


def bag_arm(name, view):
    """The arm the bag is under: the one nearer the camera, and his left going south or north."""
    return "L" if name == "fleeing_left" or view.endswith("_west") or view in ("front", "back") else "R"


# How the forearm nearer the camera rises as he comes at her, by view, so that the hand shows about as high as today's.
RISES = {"side": 0.3, "front_diagonal": 0.15, "back_diagonal": -0.05}


def creeping(pose, view):
    """The library's walk made low and wary: his knees bent, his hands out of the coat and held out low.

    The hand nearer the camera is seen lower than the other, so he holds it higher, and both show at one height.
    """
    made = pose | {"hips": pose["hips"] * 0.92, "feet": 3.4, "lean": 13.0, "shoulder_turn": 0.6 * pose["shoulder_turn"]}
    near = "" if view in ("front", "back") else "L" if view.endswith("_west") else "R"
    for name in "LR":
        swing = float(pose[name]["upper"][0])
        if name == near:
            out, ahead, rises = 0.45, 0.85, RISES[view.removesuffix("_west")]
        else:
            out, ahead, rises = 0.62, 0.2 if view.startswith("back") else 0.85, -0.5 if view == "front" else -0.75
        bones = {"upper": (0.05 + 1.0 * swing, out, -1.0), "fore": (ahead + 0.5 * swing, 0.3, rises)}
        made[name] = pose[name] | bones | {"palm": HELD_OUT}
    return made


def fleeing(pose, arm):
    """The sprint, more upright, with one arm clamped over the bag; that arm goes with his chest."""
    made = pose | {"lean": 0.55 * pose["lean"], "mean lean": 0.55 * pose["mean lean"], "shoulder_turn": 0.5 * pose["shoulder_turn"]}
    side = np.array((1.0, 1.0 if arm == "L" else -1.0, 1.0))
    chest = turn("Y", made["lean"]) @ turn("Z", made["shoulder_turn"])
    held = {"upper": (-0.62, 0.55, -1.0), "fore": (1.0, 0.1, -0.42)}
    return made | {arm: pose[arm] | {bone: (chest @ (unit(way) * side)) * side for bone, way in held.items()}}


# From before at a slant it is the far hand that is ahead, and straight from before and from behind both are alike.
ALIKE = {"leg": planted(2.9), "upper": (0.1, 0.75, -1.0), "fore": (0.5, 0.45, -0.6), "palm": HELD_OUT}
ALIKE_BEHIND = ALIKE | {"upper": (0.0, 0.75, -1.0), "fore": (0.1, 0.5, -0.8)}
SLANTED = {
    "L": {"leg": planted(6.9), "upper": (0.6, 0.6, -1.0), "fore": (0.7, 0.3, -0.75), "palm": HELD_OUT},
    "R": {"leg": planted(-1.1), "upper": (-0.55, 0.75, -0.8), "fore": (-0.15, 0.6, -0.5), "palm": HELD_OUT},
}
# Seen from the front the hand comes at the viewer before his chest, as today, where it shows on the dark coat.
REACH_FROM_THE_FRONT = {"upper": (0.85, 0.1, -0.5), "fore": (1.0, -0.45, 0.2)}


def posed(name, view):
    """One of his still poses as it is drawn in a view."""
    pose = POSES[name]
    if name == "lunging" and view == "front":
        pose = pose | {"R": pose["R"] | REACH_FROM_THE_FRONT}
    if name == "alert" and view in ("front", "back"):
        pose = pose | dict.fromkeys("LR", ALIKE if view == "front" else ALIKE_BEHIND)
    if name == "alert" and view.startswith("front_diagonal"):
        pose = pose | SLANTED
    return base.changed(pose) if view in OTHER_HAND.get(name, ()) else pose


def stances(name, view):
    """Where his joints are in each picture of a pose or a gait, as a view shows it, his hood on whole pixels."""
    if name in POSES:
        return [steadied(base.stand(posed(name, view)), view)]
    gait = gait_of(name)
    lean, made = float(np.mean(gait.table["lean"])), []
    for frame in range(FRAMES):
        pose = gait.pose(frame, FRAMES) | {"mean lean": lean}
        if name == "creep":
            pose = creeping(pose, view) | {"mean lean": 13.0}
        elif name != "walk":
            pose |= {"feet": 1.3}
        turned = 0.0
        if name.startswith("fleeing"):
            arm = bag_arm(name, view)
            pose, turned = fleeing(pose, arm), LOOKS_BACK if arm == "L" else -LOOKS_BACK
        stance = base.stand(pose)
        stance["head"] = stance["head"] @ Move.about(HOOD_MIDDLE, turn("Z", turned))
        made.append(steadied(stance, view))
    return made


def gait_of(name):
    return base.Gait(POLICEMAN / f"{TABLES.get(name, name)}.json", CYCLES[name])


def steadied(stance, view):
    """The stance with his head moved by up to half a pixel each way, so that the hood's middle is on a pixel's corner.

    Its opening is then the same dark pixels in every picture of a gait, and only moves by whole ones.
    """
    facing = turn("Z", base.VIEWS[view])
    x, deep, high = facing @ (stance["head"] @ HOOD_MIDDLE)
    y = deep * base.DOWN + high * base.UPRIGHT
    move = np.array((round(x) - x, 0.0, 0.0)) + (round(y) - y) * np.array((0.0, base.DOWN, base.UPRIGHT))
    return stance | {"head": Move(to=facing.T @ move) @ stance["head"], "eye": (round(x), -round(y))}


# ---------------------------------------------------------------- all of it ---


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    names = [*POSES, *CYCLES]
    parser = argparse.ArgumentParser(prog="robber.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--view", action="append", choices=list(base.VIEWS), help="one view (repeatable; all eight)")
    parser.add_argument("--only", action="append", choices=names, help="one pose or gait (repeatable; all of them)")
    options = parser.parse_args(given)
    out = options.out.resolve()
    out.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    men = {}
    scene = base.set_up()
    report = {"pitch": base.PITCH, "canvas": {}, "anchor": {}, "through the coat": {}, "the hood changes": {}, "gaits": {}}
    wanted = options.only or names
    for name in wanted:
        if name in CYCLES:
            gait = gait_of(name)
            feet = base.feet_of(gait, FRAMES)
            report["gaits"][name] = {"cycle": gait.cycle, "stands until": gait.until, "clip seconds": gait.table["seconds"], "feet": feet}
            if feet["off the ground"] > 0.01:
                raise SystemExit(f"{name}: a standing foot is off the ground")
    for view in options.view or base.VIEWS:
        far = "-" if view in ("front", "back") else "R" if view.endswith("_west") else "L"
        for name in wanted:
            kind = (far, bag_arm(name, view) if name.startswith("fleeing") else "-")
            if kind not in men:
                men[kind] = base.Man(kind)
            man = men[kind]
            for other in men.values():
                other.show(other is man)
            rows, boxes = stances(name, view), []
            for stance in rows:
                man.stand(stance, view)
                boxes.append(man.box())
            canvas, anchor = base.whole(boxes)
            report["canvas"].setdefault(name, {})[view], report["anchor"].setdefault(name, {})[view] = canvas, anchor
            pictures, heads, worst = [], [], 0.0
            for frame, stance in enumerate(rows):
                man.stand(stance, view)
                base.frame_up(scene, canvas, anchor)
                pixels, out_of_it, his_head = base.picture(scene, man, out)
                worst = max(worst, out_of_it)
                pictures.append(base.reduced(pixels, base.SCALE))
                heads.append(his_head)
                base.save(out / f"{name}_{view}_{frame}.png", pictures[-1])
                base.save(out / f"{name}_{view}_{frame}@{base.LARGE}x.png", base.reduced(pixels, base.SCALE // base.LARGE))
            if worst > 0.0:
                raise SystemExit(f"{name}, {view}: a leg comes through the coat and spoils {worst:.4f} px of it")
            report["through the coat"].setdefault(name, {})[view] = round(worst, 4)
            told = f"canvas {canvas}, anchor {anchor}, no leg through the coat"
            if name in CYCLES:
                off, counted = base.changes_of(pictures, heads, anchor, [stance["eye"] for stance in rows])
                report["the hood changes"].setdefault(name, {})[view] = round(off, 1)
                told += f", his hood changes by at most {off:.1f} of 255 over {counted} pixels"
                if off > base.HEAD_KEEPS or counted < 60:
                    raise SystemExit(f"{name}, {view}: his hood changes by {off:.1f} of 255 over {counted} pixels")
            print(f"{name}, {view}: {told}")
    (out / "report.json").write_text(json.dumps(report, indent=1) + "\n")


if __name__ == "__main__":
    main()
