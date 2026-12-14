"""Models a firefighter in Blender and renders him standing, walking, at the hose and carrying a hook.

Run by Blender, with no window and nothing installed beside it, from anywhere in the repository:

    blender --background --factory-startup --python firefighter.py -- --out DIR

He is built with the modelled policeman's script, `policeman.py`, and a few shapes of the modelled guard's,
`guard.py`, both in the folders named by `EVIDENCE` below, read and not changed: the camera, the scale, the line,
the joints, the walk (`walk.json`), the way a head is laid on whole pixels, the trousers, the boots and the checks.
What is here is what differs: his coat with its bright bands, his helmet, the bottle on his back, his gloves, his
poses, and what he holds.

Nothing he wears is on one side only, so a western picture is the eastern one mirrored; `--check-mirror` renders
the western ones as well and the report says how many pixels differ. What he holds is in the hand the viewer sees,
his right in the eastern pictures, so a mirrored one has it in his left.

For every picture it writes `<name>_<view>_<frame>.png`, the game's picture, and `<name>_<view>_<frame>@6x.png`,
the same render at six times the size, which the game never shows. `report.json` has the canvases, the anchors,
where his hose meets the ground and where its water leaves it, and what the checks measured. It stops when a
standing foot leaves the ground, when a leg comes through the coat, or when a pixel of his face or his helmet changes
from one picture of a walk to the next in a view.
"""

import argparse
import json
import math
import sys
from pathlib import Path

import bpy
import numpy as np

HERE = Path(__file__).resolve().parent
EVIDENCE = HERE.parent
sys.dont_write_bytecode = True
for folder in ("quiet-puffin-blender-policeman-2026-12-14", "quiet-puffin-blender-guard-2026-12-14"):
    sys.path.insert(0, str(EVIDENCE / folder))

import guard  # noqa: E402
import policeman as man  # noqa: E402
from policeman import AROUND, ROUND, SIGNED, Surface, curve, lay, painted, planted, ramp, toned, tube, up  # noqa: E402

# ---------------------------------------------------------------- his colors ---

COAT, SLEEVE, TROUSERS = "45444c", "3b3a42", "3a3942"
BAND = "cdea2c"  # the bright yellow-green on the coat, the sleeves, the legs and the helmet
HELMET, HOOD, GLOVE, BOOT = "2c2b31", "232228", "a5875c", "221f28"
BOTTLE, VALVE, HARNESS, SHIELD = "c6c9c2", "55565a", "29282e", "9c3a2e"
HOSE, EMPTY, COUPLING, NOZZLE, WOUND = "e6dcc0", "cdbf98", "8f9498", "c23a2c", "948760"
POLE, HOOK, AX = "b98f52", "b9bec2", "c23a2c"
LINE = man.LINE
# The sleeves, the legs, the shoes and the hands are the policeman's shapes and read their colors from his script.
man.SLEEVE, man.TROUSERS, man.BLACK, man.SKIN = SLEEVE, toned(TROUSERS, 1.0 / 1.15), BOOT, GLOVE
SKIN = "d9a878"

# ---------------------------------------------------------------- how he stands ---

HANGING = {"upper": (-0.06, 0.3, -1.0), "fore": (0.2, 0.04, -1.0)}
FRAMES = man.FRAMES
PULL = 4  # the pictures of the men at the hose, who give way to it and lean into it again
STANDING = {"hips": 1.0, "feet": 3.6, "L": {"leg": planted(2.9)} | HANGING, "R": {"leg": planted(2.9)} | HANGING}


def at_the_hose(frame, leans, turned):
    """His feet apart, one ahead, his knees bent and his weight against the hose, in one of its pictures."""
    sway = math.cos(math.tau * frame / PULL)
    return {
        "hips": 0.93 - 0.012 * sway,
        "feet": 3.4,
        "lean": leans + 1.5 * sway,
        "mean lean": leans,
        "shoulder_turn": turned,
        "L": {"leg": planted(10.4)} | HANGING,
        "R": {"leg": planted(-3.6, -8.0)} | HANGING,
    }


def in_his_frame(stance, ahead, aside, high):
    """A spot over the ground beside him, moved with his chest by half of what it moves."""
    spot = np.array((ahead, aside, up(high)))
    return 0.5 * (spot + stance["chest"] @ spot)


def grips(stance, spots):
    """The stance with each hand where it is told to be, the elbow hanging below and outside of it."""
    made = dict(stance)
    for name, spot in spots.items():
        arm, side = stance[name], 1.0 if name == "L" else -1.0
        way = spot - arm["shoulder"]
        reach = man.UPPER_ARM + man.FORE_ARM - 0.3
        hand = arm["shoulder"] + way * min(1.0, reach / np.linalg.norm(way))
        elbow = man.bent(arm["shoulder"], hand, man.UPPER_ARM, man.FORE_ARM, (-0.5, 0.8 * side, -1.0))
        made[name] = arm | {"elbow": elbow, "hand": hand, "fore": man.unit(hand - elbow)}
    return made


HOSE_ROUND, FLAT = 1.35, (1.9, 0.5)  # how thick it is full of water, and half as wide and as high when it is empty


def lead(frame):
    """He holds the end of the hose: the left hand at the nozzle, the right at his hip, leaning back against it."""
    stance = guard.stand(at_the_hose(frame, -20.0, -30.0))
    rear, front = in_his_frame(stance, 2.6, -6.6, 18.6), in_his_frame(stance, 9.4, -3.6, 21.4)
    tip = front + 6.4 * man.unit((1.0, 0.05, 1.5))
    ground = [(-9.5, -8.0, 4.0), (-15.0, -7.4, HOSE_ROUND), (-20.0, -6.0, HOSE_ROUND)]
    return grips(stance, {"R": rear, "L": front}) | {
        "hose": np.array([*ground[::-1], (-3.4, -7.6, up(14.0)), rear, front]),
        "nozzle": (front, tip),
    }


def second(frame):
    """He stands behind the first and bears the weight of the hose, which lies on the ground before and behind him."""
    stance = guard.stand(at_the_hose(frame + 1, 9.0, -14.0))
    rear, front = in_his_frame(stance, 1.6, -6.8, 16.4), in_his_frame(stance, 8.2, -5.0, 16.6)
    path = [(-20.0, -6.0, HOSE_ROUND), (-14.5, -7.0, HOSE_ROUND), (-7.0, -7.6, up(9.0)), rear, front]
    path += [(15.0, -5.4, up(8.0)), (21.0, -5.6, HOSE_ROUND), (26.0, -6.0, HOSE_ROUND)]
    return grips(stance, {"R": rear, "L": front}) | {"hose": np.array(path)}


POLE_LONG, POLE_HELD, POLE_WAY = 40.0, 15.0, man.unit((1.0, -0.06, 0.62))


def with_the_hook(stance):
    """The long hook in his right hand, its iron ahead of him and up; the arm hardly swings with it."""
    spot = in_his_frame(stance, 3.4, -7.4, 17.2)
    stance = grips(stance, {"R": spot})
    low = stance["R"]["hand"] - POLE_WAY * POLE_HELD
    return stance | {"pole": (low, low + POLE_WAY * POLE_LONG)}


def leaning_on_it(stance):
    """The hook upright beside him, its foot on the ground and his right hand round it."""
    low = np.array((8.4, -7.8, 0.0))
    return grips(stance, {"R": low + (0.0, 0.0, up(21.0))}) | {
        "pole": (low, low + POLE_LONG * man.unit((0.0, -0.03, 1.0)))
    }


def hauling(frame):
    """He walks out with the end of the hose in his right hand, and the flat hose trails from it over the ground."""
    stance = walking(frame)
    stance = grips(stance, {"R": in_his_frame(stance, 3.6, -7.6, 16.4)})
    hand = stance["R"]["hand"]
    ground = [(-22.0, -5.6, FLAT[1]), (-16.0, -7.2, FLAT[1]), (-10.0, -8.0, 2.4)]
    return stance | {
        "hose": np.array([*ground, (-3.0, -8.2, up(11.0)), hand]),
        "nozzle": (hand, hand + 6.4 * man.unit((1.0, 0.0, 0.3))),
    }


ROLL = 6.2  # the radius of the hose rolled up


def with_the_roll(frame):
    """He walks with the rolled hose against his right side, his arm round it."""
    stance = walking(frame)
    middle = in_his_frame(stance, 1.6, -8.6, 15.6)
    return grips(stance, {"R": middle + (2.6, -1.4, -3.4)}) | {"roll": (middle, np.array((0.0, 1.0, 0.0)), ROLL)}


AX_LONG, AX_HELD = 23.0, 15.0


def with_the_ax(stance, high=15.4):
    """The ax low at his right side, his hand near its head, the blade turned to the ground and the handle behind."""
    spot = in_his_frame(stance, 2.4, -7.9, high)
    stance = grips(stance, {"R": spot})
    way = man.unit((1.0, -0.05, 0.16))
    low = stance["R"]["hand"] - way * AX_HELD
    return stance | {"ax": (low, low + way * AX_LONG, man.unit((0.16, 0.0, -1.0)))}


def walking(frame):
    gait = guard.gait_of("walk")
    pose = gait.pose(frame, FRAMES) | {"mean lean": float(np.mean(gait.table["lean"]))}
    return guard.stand(pose)


# Each name: what he holds, how many pictures, how he stands in one, and the views it is rendered in.
EAST = ("side", "front_diagonal", "front", "back_diagonal", "back")
WEST = ("side_west", "front_diagonal_west", "back_diagonal_west")
MADE = {
    "standing": ("nothing", 1, lambda _frame: guard.stand(STANDING), EAST),
    "walk": ("nothing", FRAMES, walking, EAST),
    "lead": ("nozzle", PULL, lead, ("side", "back_diagonal", "back")),
    "second": ("hose", PULL, second, ("side", "back_diagonal", "back")),
    "lead_flat": ("the empty nozzle", 1, lead, ("back_diagonal",)),
    "second_flat": ("the empty hose", 1, second, ("back_diagonal",)),
    "hauling": ("the empty nozzle", FRAMES, hauling, ("back_diagonal",)),
    "with_the_roll": ("the roll", FRAMES, with_the_roll, ("back_diagonal",)),
    "hook": ("hook", FRAMES, lambda frame: with_the_hook(walking(frame)), ("side", "back_diagonal")),
    "ax": ("ax", FRAMES, lambda frame: with_the_ax(walking(frame)), ("side", "back_diagonal")),
    "ax_standing": (
        "ax",
        1,
        lambda _frame: with_the_ax(guard.stand(STANDING)),
        ("side", "back_diagonal"),
    ),
    "hook_standing": (
        "hook",
        1,
        lambda _frame: leaning_on_it(guard.stand(STANDING)),
        ("side", "back_diagonal", "back"),
    ),
}


def mirrored(stance):
    """The same man with his two sides exchanged, as a mirrored picture shows him."""
    flip = np.array((1.0, -1.0, 1.0))

    def turned(move):
        return man.Move(np.diag(flip) @ move.turned @ np.diag(flip), move.to * flip)

    made = {}
    for name, value in stance.items():
        if name in "LR":
            other = {
                joint: turned(told)
                if isinstance(told, man.Move)
                else told * flip
                if isinstance(told, np.ndarray)
                else told
                for joint, told in value.items()
            }
            made["R" if name == "L" else "L"] = other
        elif isinstance(value, man.Move):
            made[name] = turned(value)
        elif isinstance(value, tuple):
            made[name] = tuple(one * flip if isinstance(one, np.ndarray) else one for one in value)
        else:
            made[name] = value * flip if isinstance(value, np.ndarray) else value
    return made


# ---------------------------------------------------------------- his clothes ---

# Height, how far the coat reaches ahead and behind, and to each side: longer and wider than the guard's.
man.HEM = guard.HEM = HEM = 11.6
COAT_TOP = man.COAT_TOP
BODY = curve(
    [
        (HEM, 5.4, -5.2, 7.0),
        (14.4, 5.0, -5.0, 6.7),
        (18.0, 4.8, -4.8, 6.4),
        (20.4, 4.8, -4.5, 6.4),
        (22.6, 4.9, -4.5, 6.8),
        (24.6, 4.5, -4.3, 6.8),
        (26.0, 3.7, -3.8, 5.5),
        (26.9, 3.1, -3.4, 4.0),
        (COAT_TOP, 2.8, -3.1, 3.4),
    ]
)
# The middles of the bands and half of how high they are.
CHEST_BAND, HEM_BAND, HALF_BAND = 21.9, 13.7, 1.1
SLEEVE_BANDS, SLEEVE_HALF = (1.42, 2.36), 0.15  # along the arm, 1 the shoulder, 2 the elbow, 3 the hand
LEG_BAND, LEG_HALF = 1.46, 0.09  # along the leg, 1 the knee, 2 the ankle
BELT, STRAP, STRAP_HALF = (16.9, 18.4), 3.5, 0.6  # of the harness: its heights, and how far aside a strap lies


def raised(part, high):
    """The same part with some of it standing out of it, by as much as `high` says at each point of its grid.

    So a band, a belt or a sole is a thing with an edge and a thickness on whatever it lies on, in every pose.
    """
    under = part.laid

    def laid(stance):
        grid = under(stance)
        along = np.gradient(grid, axis=0)
        around = np.roll(grid, -1, axis=1) - np.roll(grid, 1, axis=1)
        out = man.unit(np.cross(around, along))
        if np.sum(out * (grid - grid.mean(axis=1, keepdims=True))) < 0.0:
            out = -out
        return grid + out * np.broadcast_to(high, grid.shape[:2])[..., None]

    return Surface(part.name, part.group, laid, part.colors, part.shade, part.turns_at)


def turned(ends, profile, squeezed=1.0):
    """A part turned on a lathe: rows of how far along it they are and how far out, which may go back into it."""
    profile = np.asarray(profile, dtype=float)

    def laid(stance):
        start, end = ends(stance)
        way = man.unit(end - start)
        side = man.unit(np.cross(way, (0.31, 0.17, 1.0) if abs(way[2]) < 0.9 else (1.0, 0.0, 0.0)))
        other = np.cross(way, side)
        ring = np.cos(ROUND)[:, None] * side + np.sin(ROUND)[:, None] * other * squeezed
        return (start + (end - start) * profile[:, :1])[:, None, :] + profile[:, 1][:, None, None] * ring

    return laid


def filled(rows, steps=8):
    """The rows of a profile with steps between them, so that a corner stays a corner."""
    rows = np.asarray(rows, dtype=float)
    parts = [np.linspace(a, b, steps, endpoint=False) for a, b in zip(rows[:-1], rows[1:], strict=True)]
    return np.concatenate([*parts, rows[-1:]])


def banded(colors, at, middle, half, edge):
    """A bright band with its dark edge."""
    lay(colors, np.abs(at - middle) < half + edge, LINE)
    lay(colors, np.abs(at - middle) < half, BAND)


def coat():
    """His coat: the bands sewn on it, the flap over its closing with two clasps, the collar, and the harness.

    The harness is its belt and its straps; they lie on the coat and move with it.
    """
    cut = guard.BODY, guard.STRIPE_HIGH
    guard.BODY = BODY
    laid = guard.coat().laid
    guard.BODY, guard.STRIPE_HIGH = cut
    heights = np.linspace(HEM, COAT_TOP, 140)

    def places(heights, round_):
        across = BODY(heights).T[2][:, None] * np.sin(np.radians(round_))[None, :]
        high, front = heights[:, None], (np.abs(round_) < 90.0)[None, :]
        belt = (high > BELT[0]) & (high < BELT[1])
        # Down his breast to the belt, and behind from the shoulders to the plate.
        strap = (np.abs(np.abs(across) - STRAP) < STRAP_HALF) & (high > np.where(front, BELT[1], 23.0)) & (high < 26.4)
        clasp = front & (np.abs(across) < 1.0) & (np.abs(np.abs(high - 22.0) - 2.4) < 0.4)
        return high, across, front, belt, strap, clasp

    high, across, front, belt, strap, clasp = places((heights[:-1] + heights[1:]) / 2.0, SIGNED + 180.0 / AROUND)
    colors = painted((len(heights) - 1, AROUND), COAT)
    lay(colors, (np.abs(np.abs(across) - 1.3) < 0.16) & front, LINE)
    for middle in (CHEST_BAND, HEM_BAND):
        banded(colors, np.broadcast_to(high, colors.shape[:2]), middle, HALF_BAND, 0.3)
    lay(colors, belt | strap, HARNESS)
    lay(colors, clasp, HARNESS)  # in bare metal they were specks that came and went as he walked
    high, across, front, belt, strap, clasp = places(heights, SIGNED)
    stands = 0.35 * ((np.abs(across) < 1.3) & front) + 0.4 * ramp(high, 25.9, 26.2)
    for middle in (CHEST_BAND, HEM_BAND):
        stands = np.maximum(stands, 0.45 * (np.abs(high - middle) < HALF_BAND + 0.2))
    return raised(Surface("coat", "coat", laid, colors), np.where(belt | strap, 0.8, stands + 0.3 * clasp))


def sleeve(name):
    made = man.sleeve(name)
    places = np.linspace(0.0, 2.74, 70)
    at = ((places[:-1] + places[1:]) / 2.0)[:, None]
    made.colors = painted(made.colors.shape[:2], SLEEVE)
    stands = 0.25 * (places > 2.6)
    for middle in SLEEVE_BANDS:
        banded(made.colors, np.broadcast_to(at, made.colors.shape[:2]), middle, SLEEVE_HALF, 0.04)
        stands = np.maximum(stands, 0.4 * (np.abs(places - middle) < SLEEVE_HALF + 0.03))
    return raised(made, stands[:, None])


def leg(name, far):
    """The trouser with its band and the pad on its knee, over a boot whose shaft has a thick rim."""
    made = guard.leg(name, far)
    places = np.linspace(0.2, 1.93, 70)
    at = ((places[:-1] + places[1:]) / 2.0)[:, None]
    banded(made.colors, np.broadcast_to(at, made.colors.shape[:2]), LEG_BAND, LEG_HALF, 0.03)
    stands = 0.4 * (np.abs(places - LEG_BAND) < LEG_HALF + 0.02) + 0.35 * (
        np.abs(places - guard.BOOT_FROM - 0.03) < 0.04
    )
    pad = 0.35 * ((places > 0.86) & (places < 1.2))[:, None] * ramp(np.cos(ROUND), 0.2, 0.5)[None, :]
    return raised(made, stands[:, None] + pad)


def boot(name):
    """The guard's boot on a thick sole that stands out round it, with a cap over the toes."""
    made = guard.boot(name)
    along = np.linspace(man.HEEL, man.TOE, 50)[:, None]
    low = (np.sin(ROUND) < 0.12)[None, :]
    made.shade = 0.8
    return raised(made, 0.35 * low + 0.2 * ((along > 3.1) & ~low))


def glove(name):
    """A fist in a thick glove: its wide cuff over the sleeve, the fist itself and the thumb across it."""
    side = 1.0 if name == "L" else -1.0
    cuff = filled([(0.0, 0.5), (0.0, 2.15), (0.5, 2.1), (1.0, 1.65), (1.0, 0.4)], 6)

    def wrist(stance):
        arm = stance[name]
        return arm["hand"] - 2.5 * arm["fore"], arm["hand"] - 0.8 * arm["fore"]

    rows = np.linspace(0.0, math.pi, 20)

    def thumb(stance):
        arm = stance[name]
        fore = arm["fore"]
        inward = man.unit(np.cross(fore, (0.0, 0.0, side)) + 1e-6)
        start = arm["hand"] - 0.6 * fore + 1.1 * inward + (0.0, 0.0, 0.7)
        line = start + np.outer((1.0 - np.cos(rows)) * 1.2, man.unit(fore + (0.0, 0.0, 0.35)))
        return tube(line, 0.75 * np.sin(rows) ** 0.6 + 0.01, 0.75 * np.sin(rows) ** 0.6 + 0.01, (0.1, 0.3, 1.0))

    group = f"hand.{name}"
    return [
        raised(man.hand(name), 0.2 * np.abs(np.sin(np.linspace(0.0, 4.0 * math.pi, 28)))[:, None]),
        Surface(f"cuff.{name}", group, turned(wrist, cuff), painted((len(cuff) - 1, AROUND), GLOVE), 0.85),
        Surface(f"thumb.{name}", group, thumb, painted((len(rows) - 1, AROUND), GLOVE), 0.85),
    ]


def bottle():
    """What he breathes from: the plate on his back, the pale bottle strapped upright on it, its neck and its valve."""

    def on_his_back(low, top):
        return lambda stance: (stance["chest"] @ np.array(low), stance["chest"] @ np.array(top))

    plate = filled([(0.0, 0.1), (0.0, 2.6), (0.75, 3.1), (1.0, 2.4), (1.0, 0.1)])
    back = on_his_back((-5.0, 0.0, up(17.0)), (-4.6, 0.0, up(26.4)))

    def flat(stance):
        # As thin as a plate: pressed toward its own middle the way he faces.
        grid = turned(back, plate)(stance)
        ahead = stance["chest"].turned @ np.array((1.0, 0.0, 0.0))
        middle = grid.mean(axis=1, keepdims=True)
        return grid - 0.65 * np.sum((grid - middle) * ahead, axis=2, keepdims=True) * ahead

    # From the valve's wheel at the bottom over the neck and the shoulders to the round top.
    rows = [(0.0, 0.1), (0.0, 1.3), (0.045, 1.3), (0.05, 0.8), (0.1, 0.8), (0.115, 1.6), (0.15, 2.3), (0.2, 2.65)]
    rows += [
        (0.5, 2.75),
        (0.502, 2.98),
        (0.57, 2.98),
        (0.572, 2.75),
        (0.82, 2.7),
        (0.9, 2.35),
        (0.96, 1.55),
        (1.0, 0.1),
    ]
    shape = filled(rows)
    colors = painted((len(shape) - 1, AROUND), BOTTLE)
    at = ((shape[:-1, 0] + shape[1:, 0]) / 2.0)[:, None]
    lay(colors, at < 0.108, VALVE)
    lay(colors, np.abs(at - 0.536) < 0.036, VALVE)
    tank = on_his_back((-7.7, 0.0, up(15.4)), (-6.8, 0.0, up(27.6)))
    return [
        Surface("plate", "bottle", flat, painted((len(plate) - 1, AROUND), HARNESS), 0.8, 0.1),
        Surface("bottle", "bottle", turned(tank, shape), colors, 0.78, 0.25),
    ]


def head():
    """The policeman's head in a thick dark hood that leaves the face free: his shaded brow, his eyes and his nose."""
    made = man.head()
    heights = np.linspace(-5.5, 4.2, 90)

    def edge(high):
        return 70.0 - 22.0 * ramp(-high, 3.6, 5.2)

    high = ((heights[:-1] + heights[1:]) / 2.0)[:, None]
    round_ = (SIGNED + 180.0 / AROUND)[None, :]
    colors = painted(made.colors.shape[:2], SKIN)
    across = np.sin(np.radians(round_)) * man.EYE_ROUND
    front = np.abs(round_) < 80.0
    lay(colors, front & (high > -0.35), man.SHADED)
    lay(colors, front & (np.abs(np.abs(across) - 2.0) < 1.0) & (np.abs(high - man.EYE_HIGH) < 0.6), man.EYE)
    lay(colors, (np.abs(across) < 0.5) & front & (np.abs(high + 2.9) < 0.45), man.NOSE)
    lay(colors, np.abs(round_) > edge(high), HOOD)
    cloth = np.abs(SIGNED)[None, :] > edge(heights[:, None])
    return raised(Surface("head", "head", made.laid, colors, 0.9, -0.15), 0.35 * cloth)


# The helmet from its top down to the brim's edge and back under it, at heights over the head's middle: how far out it
# is ahead, behind and aside, and how high ahead, aside and behind. The brim is long behind and hangs there.
SHELL = curve(
    [
        (0.0, 0.1, -0.1, 0.1, 8.2, 8.2, 8.2),
        (0.2, 3.3, -3.4, 3.1, 7.8, 7.8, 7.7),
        (0.42, 5.1, -5.3, 4.9, 6.0, 5.9, 5.8),
        (0.6, 5.6, -5.8, 5.4, 3.5, 3.4, 3.1),
        (0.66, 5.9, -6.1, 5.7, 3.0, 2.9, 2.4),
        (0.8, 7.4, -8.4, 7.0, 2.5, 2.3, 1.0),
        (0.86, 7.9, -9.5, 7.5, 2.1, 1.9, 0.2),
        (0.92, 7.4, -8.9, 7.0, 1.7, 1.5, -0.2),
        (1.0, 4.8, -4.9, 4.8, 2.0, 1.9, 1.2),
    ]
)
PATCHES, PATCH_HALF = (45.0, 90.0, 135.0, 180.0), 15.6  # round his head, on either side; the shield is in front


def helmet():
    rows = np.linspace(0.0, 1.0, 150)
    ahead, behind, wide, high_front, high_side, high_back = SHELL(rows).T
    cos, sin = np.cos(ROUND)[None, :], np.sin(ROUND)[None, :]
    rest = np.empty((len(rows), AROUND, 3))
    rest[..., 0] = np.where(cos > 0.0, ahead[:, None] * cos, -behind[:, None] * cos)
    rest[..., 1] = wide[:, None] * sin
    end = np.where(cos > 0.0, high_front[:, None], high_back[:, None])
    rest[..., 2] = up(high_side[:, None] + (end - high_side[:, None]) * cos**2)
    # The ridge over the top from the brow to the nape.
    ridge = np.exp(-((rest[..., 1] / 0.8) ** 2)) * ramp(-rows, -0.56, -0.4)[:, None]
    rest[..., 2] += 0.35 * ridge
    middle = ((rows[:-1] + rows[1:]) / 2.0)[:, None]
    round_ = (SIGNED + 180.0 / AROUND)[None, :]
    colors = painted((len(rows) - 1, AROUND), HELMET)
    for at in PATCHES:
        off = np.abs(np.abs(round_) - at)
        lay(colors, (off < PATCH_HALF) & (middle > 0.36) & (middle < 0.585), BAND)
    lay(colors, np.abs(middle - 0.63) < 0.03, LINE)
    at, row = np.abs(SIGNED)[None, :], rows[:, None]
    stands = 0.3 * (np.abs(row - 0.61) < 0.02) + 0.3 * (np.abs(row - 0.86) < 0.03)
    for patch in PATCHES:
        stands = np.maximum(stands, 0.35 * ((np.abs(at - patch) < PATCH_HALF) & (row > 0.35) & (row < 0.59)))
        # A rib between it and the next.
        rib = np.exp(-(((at - patch + 22.5) / 4.0) ** 2)) * ramp(row, 0.08, 0.2) * ramp(-row, -0.58, -0.5)
        stands = np.maximum(stands, 0.35 * rib)
    made = Surface("helmet", "cap", lambda stance: stance["head"] @ (rest + man.SKULL), colors, 0.8, 0.2)
    return [raised(made, stands), shield()]


def shield():
    """The leather shield that stands before the crown: plain, with no name and no number."""
    rows = filled([(0.0, 0.1), (0.0, 0.7), (0.3, 1.8), (0.85, 2.1), (1.0, 1.5), (1.0, 0.1)])

    def ends(stance):
        return tuple(stance["head"] @ (man.SKULL + spot) for spot in ((6.5, 0.0, up(3.1)), (5.7, 0.0, up(6.8))))

    def flat(stance):
        grid = turned(ends, rows)(stance)
        ahead = stance["head"].turned @ np.array((1.0, 0.0, 0.0))
        middle = grid.mean(axis=1, keepdims=True)
        return grid - 0.75 * np.sum((grid - middle) * ahead, axis=2, keepdims=True) * ahead

    colors = painted((len(rows) - 1, AROUND), SHIELD)
    return Surface("shield", "cap", flat, colors, 0.85)


# ---------------------------------------------------------------- what he holds ---


def spline(points, count, sharp=0.5):
    """A smooth line through every point."""
    points = np.asarray(points, dtype=float)
    way = np.concatenate([[0.0], np.cumsum(np.linalg.norm(np.diff(points, axis=0), axis=1) ** sharp)])
    at = np.linspace(0.0, way[-1], count)
    slopes = np.gradient(points, way, axis=0)
    n = np.clip(np.searchsorted(way, at, side="right") - 1, 0, len(way) - 2)
    gap = (way[n + 1] - way[n])[:, None]
    t = (at - way[n])[:, None] / gap
    a, b, ta, tb = points[n], points[n + 1], slopes[n] * gap, slopes[n + 1] * gap
    return (2 * t**3 - 3 * t**2 + 1) * a + (t**3 - 2 * t**2 + t) * ta + (3 * t**2 - 2 * t**3) * b + (t**3 - t**2) * tb


def hose(ends, flat=False):
    """The hose through his hands, full of water or still flat. A coupling closes each end that lies on the ground,
    where the next piece begins."""
    count = 260
    at = np.arange(count)
    metal = np.zeros(count, dtype=bool)
    for end in ends:
        metal |= (at < 11) if end == 0 else (at > count - 12)
    # A coupling is thicker than the hose, with a ring of its own in its middle.
    thick = HOSE_ROUND + 0.3 * metal

    def laid(stance):
        if flat:
            low, wide = np.where(metal, 1.2, FLAT[1]), np.where(metal, 1.5, FLAT[0])
            return tube(spline(stance["hose"], count), low, wide)
        return tube(spline(stance["hose"], count), thick, thick, (0.0, 0.0, 1.0))

    colors = painted((count - 1, AROUND), EMPTY if flat else HOSE)
    lay(colors, metal[1:, None] & metal[:-1, None], COUPLING)
    return Surface("hose", "hose", laid, colors, 0.8, 0.1)


def roll(name="roll", group="roll", told=None):
    """The hose rolled up, its windings seen on its two faces: its middle, the way through it, and its radius."""

    def ends(stance):
        middle, way, _far = told or stance["roll"]
        return middle - 1.9 * way, middle + 1.9 * way

    def laid(stance):
        far = (told or stance["roll"])[2]
        shape = filled([(0.0, 0.1), (0.0, 1.0), (1.0, 1.0), (1.0, 0.1)], 24)
        return turned(ends, shape * (1.0, far))(stance)

    out = np.abs(np.linspace(0.0, 3.0, 73)[:-1] + 1.0 / 48.0 - 1.5) - 0.5  # 0 at the edge of a face, 1 in its middle
    colors = painted((72, AROUND), EMPTY)
    lay(colors, ((out > 0.28) & (out < 0.42))[:, None], WOUND)
    lay(colors, (out > 0.72)[:, None], WOUND)
    return Surface(name, group, laid, colors, 0.85, 0.1)


def nozzle():
    """The end of the hose: its coupling, the valve with the bow that opens it, and the red mouth, which is open."""
    rows = [(0.0, 0.1), (0.0, 1.75), (0.16, 1.75), (0.18, 1.35), (0.28, 1.35), (0.34, 1.6), (0.48, 1.6), (0.54, 1.2)]
    rows += [(0.6, 1.2), (0.64, 1.5), (0.94, 2.0), (1.0, 2.0), (1.0, 1.4), (0.8, 0.9), (0.8, 0.05)]
    shape = filled(rows, 6)
    colors = painted((len(shape) - 1, AROUND), COUPLING)
    at = ((shape[:-1, 0] + shape[1:, 0]) / 2.0)[:, None]
    lay(colors, at > 0.57, NOZZLE)
    lay(colors, np.arange(len(colors))[:, None] >= 6 * 12, VALVE)
    turns = np.linspace(0.0, math.pi, 40)

    def bow(stance):
        start, end = stance["nozzle"]
        way = man.unit(end - start)
        side = man.unit(np.cross(way, (0.0, 0.0, 1.0)))
        over = np.cross(side, way)
        line = (
            start
            + (end - start) * 0.41
            + np.outer(np.cos(turns) * 1.8, side)
            + np.outer(np.sin(turns) * 2.7, over - 0.5 * way)
        )
        return tube(line, np.full(40, 0.42), np.full(40, 0.42), way)

    return [
        Surface("nozzle", "nozzle", turned(lambda stance: stance["nozzle"], shape), colors, 0.8, 0.1),
        Surface("bow", "nozzle", bow, painted((39, AROUND), VALVE), None),
    ]


def pole():
    """The long hook: a round shaft in an iron sleeve, the spike that goes on from it and the claw that turns back."""
    rows = [
        (0.0, 0.1),
        (0.0, 0.85),
        (0.03, 0.85),
        (0.032, 0.7),
        (0.86, 0.7),
        (0.862, 1.0),
        (0.93, 0.95),
        (1.0, 0.25),
        (1.0, 0.05),
    ]
    shape = filled(rows, 10)
    colors = painted((len(shape) - 1, AROUND), POLE)
    lay(colors, ((shape[:-1, 0] + shape[1:, 0]) / 2.0)[:, None] > 0.861, HOOK)
    turns = np.linspace(0.0, 0.62 * math.pi, 30)

    def claw(stance):
        start, end = stance["pole"]
        way = man.unit(end - start)
        # Down where the pole slants; where it stands upright, away from him, so that it shows from behind him too.
        across = man.unit(np.cross(way, (0.0, 1.0, 0.0)))
        across = man.unit((0.7, np.sign(start[1]), 0.0)) if way[2] > 0.95 else across if across[2] < 0.0 else -across
        line = end - 3.4 * way + np.outer(np.sin(turns) * 3.2, across) + np.outer((np.cos(turns) - 1.0) * 1.5, way)
        thick = 0.85 - 0.5 * turns / turns[-1]
        return tube(line, thick, thick, (0.0, 1.0, 0.0))

    return [
        Surface("pole", "pole", turned(lambda stance: stance["pole"], shape), colors, 0.85, 0.0),
        Surface("claw", "pole", claw, painted((29, AROUND), HOOK), None),
    ]


def ax():
    """The ax: a wooden handle that swells at its foot, and a red head on it, the blade to one side and its edge bare
    steel, a pick to the other."""
    rows = [(0.0, 0.1), (0.0, 0.95), (0.06, 1.05), (0.16, 0.72), (0.9, 0.72), (1.0, 0.8), (1.0, 0.1)]
    shape = filled(rows, 10)
    handle = turned(lambda stance: stance["ax"][:2], shape)
    # Along the head from the pick's point to the blade's edge: how far from the handle, half as high, half as thick.
    head = curve(
        [
            (0.0, -5.6, 0.15, 0.15),
            (0.3, -2.2, 0.85, 0.7),
            (0.4, -1.3, 1.5, 1.25),
            (0.54, 1.3, 1.5, 1.25),
            (0.68, 2.6, 1.75, 0.8),
            (0.9, 5.0, 3.1, 0.4),
            (0.98, 5.7, 3.3, 0.2),
            (1.0, 5.75, 0.1, 0.05),
        ]
    )(np.linspace(0.0, 1.0, 60))

    def laid(stance):
        start, end, blade = stance["ax"]
        way = man.unit(end - start)
        return tube(end - 1.4 * way + head[:, :1] * blade, head[:, 1], head[:, 2], np.cross(way, blade))

    colors = painted((59, AROUND), AX)
    out = ((head[:-1, 0] + head[1:, 0]) / 2.0)[:, None]
    lay(colors, (out > 4.3) | (out < -4.0), HOOK)
    return [
        Surface("handle", "ax", handle, painted((len(shape) - 1, AROUND), POLE), 0.85, 0.0),
        Surface("ax", "ax", laid, colors, 0.8, 0.1),
    ]


HOLDS = {
    "ax": lambda: ax(),
    "nothing": lambda: [],
    "nozzle": lambda: [hose((0,)), *nozzle()],
    "hose": lambda: [hose((0, 1))],
    "the empty nozzle": lambda: [hose((0,), flat=True), *nozzle()],
    "the empty hose": lambda: [hose((0, 1), flat=True)],
    "the roll": lambda: [roll()],
    "hook": lambda: pole(),
}


def dressed(holds):
    def surfaces(far):
        made = [coat(), head(), *helmet(), *bottle(), *HOLDS[holds]()]
        for name in "LR":
            made += [sleeve(name), *glove(name), leg(name, name == far), boot(name)]
        return made

    return surfaces


# ------------------------------------------------------------- the hose on the ground ---


PIECES = 8  # the hose on the ground comes into view, and fills, in so many steps


def hose_on_the_ground(scene, out):
    """The hose along the ground, as `layout.json` lays it, from the second man to the truck: flat as it is rolled
    out, round when it is full, and the roll at each of its stops on the way, all on one canvas with one anchor, the
    truck's middle. The game draws the ground from straight above and its figures from the side, so a way on the
    ground is as long north as it is east, and only the hose's roundness and the end that rises are seen as he is."""
    points = np.array(json.loads((HERE / "layout.json").read_text())["hose"]["points"], dtype=float)
    path = np.stack([points[:, 0], -points[:, 1] / man.DOWN, up(points[:, 2])], axis=1)
    count = 700
    # Even steps on the picture, so that its bends are as smooth going north as going east.
    flat = path * (1.0, man.DOWN, man.UPRIGHT)
    line = spline(flat, count, 0.7) / (1.0, man.DOWN, man.UPRIGHT)
    metal = np.zeros(count, dtype=bool)
    metal[:14] = metal[-18:] = True
    colors = {name: painted((count - 1, AROUND), color) for name, color in (("hose_lying", HOSE), ("hose_flat", EMPTY))}
    for paint in colors.values():
        lay(paint, metal[1:, None], COUPLING)
    full, above = HOSE_ROUND + 0.3 * metal, np.array((0.0, 0.0, 1.0))
    low, wide = np.where(metal, 1.1, FLAT[1]), np.where(metal, 1.5, FLAT[0])
    grids = {
        "hose_lying": tube(line + HOSE_ROUND * above, full, full, above),
        "hose_flat": tube(line + low[:, None] * above, wide, low, above),
    }
    made = {
        name: [Surface("hose", "hose", lambda _s, g=grid: g, colors[name], 0.8, 0.1)] for name, grid in grids.items()
    }
    gone = np.concatenate([[0.0], np.cumsum(np.linalg.norm(np.diff(line * (1.0, man.DOWN, 1.0), axis=0), axis=1))])
    for n in range(PIECES):
        share = n / PIECES
        at = int(np.searchsorted(gone, share * gone[-1]))
        ahead = man.unit((line[min(at + 12, count - 1)] - line[max(at - 12, 0)]) * (1.0, man.DOWN, 0.0))
        radius = 1.8 + (ROLL - 2.6) * math.sqrt(1.0 - share)
        told = (line[at] * (1.0, 1.0, 0.0) + radius * above, np.cross(above, ahead), radius)
        made[f"hose_roll_{n}"] = [roll("hose roll", "hose", told)]
        grids[f"hose_roll_{n}"] = made[f"hose_roll_{n}"][0].laid(None)
    points = np.concatenate([grid.reshape(-1, 3) for grid in grids.values()])
    xs, ys = points[:, 0], -(points[:, 1] * man.DOWN + points[:, 2] * man.UPRIGHT)
    left, top, right, bottom = (math.floor(v) for v in (xs.min() - 1, ys.min() - 1, xs.max() + 2, ys.max() + 2))
    canvas, anchor = (right - left, bottom - top), (-left, -top)
    for name, parts in made.items():
        man.surfaces = lambda _far, parts=parts: [*parts, *unseen()]
        shown = man.Man("-")
        shown.stand(None, "side")
        man.frame_up(scene, canvas, anchor)
        pixels, _none, _head = man.picture(scene, shown, out)
        man.save(out / f"{name}.png", man.reduced(pixels, man.SCALE))
        man.save(out / f"{name}@{man.LARGE}x.png", man.reduced(pixels, man.SCALE // man.LARGE))
        shown.show(False)
    along = line[np.searchsorted(gone, np.linspace(0.0, gone[-1], 121)).clip(0, count - 1)]
    seen_at = np.stack([along[:, 0], -(along[:, 1] * man.DOWN + along[:, 2] * man.UPRIGHT)], axis=1)
    return {"canvas": canvas, "anchor": anchor, "pieces": PIECES, "line": np.round(seen_at, 1).tolist()}


def unseen():
    """Specks far under the ground that carry the names the checks of a man ask for."""
    speck = np.zeros((3, AROUND, 3)) + (0.0, 0.0, -900.0)
    names = {"coat": "coat", "head": "head", "cap": "cap", "leg.L": "leg.L", "leg.R": "leg.R"}
    return [
        Surface(name, group, lambda _stance: speck, painted((2, AROUND), LINE), None) for name, group in names.items()
    ]


# ---------------------------------------------------------------- all of it ---


def seen(spot, view):
    """Where a spot of the scene is in the picture, in pixels right of and below where he stands."""
    x, deep, high = np.asarray(spot) @ man.turn("Z", man.VIEWS[view]).T
    return [round(float(x), 1), round(float(-(deep * man.DOWN + high * man.UPRIGHT)), 1)]


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="firefighter.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--view", action="append", choices=EAST, help="one view (repeatable; all five)")
    parser.add_argument(
        "--only",
        action="append",
        choices=[*MADE, "hose"],
        help="one pose or gait, or the hose on the ground (repeatable; all of them)",
    )
    parser.add_argument("--blend", type=Path, help="write the scene too, with the four men of the street in a row")
    parser.add_argument("--check-mirror", action="store_true", help="render the western views too and compare")
    options = parser.parse_args(given)
    out = options.out.resolve()
    out.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    man.head_of, man.through_the_jacket = HEAD_OF, guard.on_his_coat
    scene = man.set_up()
    wanted = [name for name in MADE if not options.only or name in options.only]
    men = {}
    for holds in dict.fromkeys(MADE[name][0] for name in wanted):
        man.surfaces = dressed(holds)
        men |= {(holds, far): man.Man(far) for far in "LR-"}
    report = {
        "pitch": man.PITCH,
        "canvas": {},
        "anchor": {},
        "spots": {},
        "the head changes": {},
        "pixels a mirrored picture gets wrong": {},
    }
    gait = guard.gait_of("walk")
    report["walk"] = {"cycle": gait.cycle, "stands until": gait.until, "feet": man.feet_of(gait, FRAMES)}
    if report["walk"]["feet"]["off the ground"] > 0.01:
        raise SystemExit("a standing foot is off the ground")
    if not options.only or "hose" in options.only:
        report["hose on the ground"] = hose_on_the_ground(scene, out)
        print("the hose on the ground", report["hose on the ground"]["canvas"])
    kept = {}
    for view in [
        *(options.view or EAST),
        *(v for v in WEST if options.check_mirror and v.removesuffix("_west") in (options.view or EAST)),
    ]:
        east = view.removesuffix("_west")
        for name in wanted:
            holds, count, stood, views = MADE[name]
            if east not in views:
                continue
            shown = men[holds, "-" if view in ("front", "back") else "L" if view == east else "R"]
            for other in men.values():
                other.show(other is shown)
            stances = [stood(frame) for frame in range(count)]
            if view != east:
                stances = [mirrored(stance) for stance in stances]
            stances = [man.steadied(stance, view) for stance in stances]
            boxes = []
            for stance in stances:
                shown.stand(stance, view)
                boxes.append(shown.box())
            canvas, anchor = man.whole(boxes)
            pictures, heads = [], []
            for frame, stance in enumerate(stances):
                shown.stand(stance, view)
                man.frame_up(scene, canvas, anchor)
                pixels, spoiled, face = man.picture(scene, shown, out)
                if spoiled > 0.5:
                    raise SystemExit(
                        f"{name}, {view}, {frame}: a leg comes through the coat and spoils {spoiled:.2f} px of it"
                    )
                pictures.append(man.reduced(pixels, man.SCALE))
                heads.append(face)
                if view == east:
                    man.save(out / f"{name}_{view}_{frame}.png", pictures[-1])
                    man.save(
                        out / f"{name}_{view}_{frame}@{man.LARGE}x.png", man.reduced(pixels, man.SCALE // man.LARGE)
                    )
            if count == FRAMES:
                off, counted = man.changes_of(pictures, heads, anchor, [stance["eye"] for stance in stances])
                print(f"{name}, {view}: his face and helmet change by at most {off:.1f} of 255 over {counted} pixels")
                if view == east and (off > man.HEAD_KEEPS or counted < 60):
                    raise SystemExit(
                        f"{name}, {view}: his face or helmet changes by {off:.1f} of 255 over {counted} pixels"
                    )
                report["the head changes"].setdefault(name, {})[view] = round(off, 1)
            if view != east:
                wrong = guard.mirrored_off(kept[name, east], pictures, view, "standing")
                report["pixels a mirrored picture gets wrong"].setdefault(name, {})[view] = wrong
                print(f"{name}, {view}: the mirrored picture differs in {wrong} pixels")
                continue
            kept[name, view] = pictures
            report["canvas"].setdefault(name, {})[view], report["anchor"].setdefault(name, {})[view] = canvas, anchor
            if "hose" in stances[0]:
                spots = {"hose behind": seen(stances[0]["hose"][0], view)}
                spots["water" if "nozzle" in stances[0] else "hose ahead"] = [
                    seen(stance["nozzle"][1] if "nozzle" in stance else stance["hose"][-1], view) for stance in stances
                ]
                report["spots"].setdefault(name, {})[view] = spots
            print(f"{name}, {view}: canvas {canvas}, anchor {anchor}")
    (out / "report.json").write_text(json.dumps(report, indent=1) + "\n")
    if options.blend:
        in_a_row(options.blend.resolve(), out)


def in_a_row(path, pictures):
    """The four men who stand round the truck, side by side in one scene that can be opened and looked at.

    Their surfaces are in far larger steps here than in the pictures, so that the file stays small.
    """
    for thing in [thing for thing in bpy.data.objects if thing.type == "MESH"]:
        bpy.data.meshes.remove(thing.data)
    for n, name in enumerate(("lead", "second", "standing", "ax")):
        holds, _count, stood, _views = MADE[name]
        stance = stood(0)
        for part in dressed(holds)("-"):
            grid = part.laid(stance)
            rows = np.unique(np.linspace(0, len(grid) - 1, max(8, len(grid) // 3)).round().astype(int))
            columns = np.arange(0, AROUND, AROUND // 24)
            points, wide = grid[np.ix_(rows, columns)], len(columns)
            quads = [
                (r * wide + i, (r + 1) * wide + i, (r + 1) * wide + (i + 1) % wide, r * wide + (i + 1) % wide)
                for r in range(len(rows) - 1)
                for i in range(wide)
            ]
            mesh = bpy.data.meshes.new(f"{name} {part.name}")
            mesh.from_pydata((points.reshape(-1, 3) + (0.0, 69.0 - 46.0 * n, 0.0)).tolist(), [], quads)
            colors = part.colors[np.ix_((rows[:-1] + rows[1:]) // 2, columns + 3)].reshape(-1, 3)
            paint = mesh.color_attributes.new("paint", "FLOAT_COLOR", "CORNER")
            corners = np.repeat(np.concatenate([colors, np.ones((len(colors), 1))], axis=1), 4, axis=0)
            paint.data.foreach_set("color", corners.astype(np.float32).ravel())
            mesh.materials.append(man.material(mesh.name, None, part.shade, part.turns_at))
            bpy.context.collection.objects.link(bpy.data.objects.new(mesh.name, mesh))
    bpy.ops.outliner.orphans_purge(do_recursive=True)
    # No folder of the machine stays in the file.
    # A shorter path leaves the rest of a longer one behind it, so each is first written over.
    bpy.context.scene.render.filepath = "/" * 1000
    bpy.context.scene.render.filepath = "//"
    for screen in bpy.data.screens:
        for space in (space for area in screen.areas for space in area.spaces):
            if space.type == "FILE_BROWSER" and space.params:
                space.params.directory = b"/" * 400
                space.params.directory = b"//"
    bpy.context.preferences.filepaths.save_version = 0
    # Read back with nothing packed: every folder on the way to where it is written, or to where the pictures went.
    bpy.ops.wm.save_as_mainfile(filepath=str(path), compress=False)
    written = path.read_bytes()
    folders = {
        part for place in (path, pictures, Path.home(), EVIDENCE) for part in place.parent.parts if len(part) > 2
    }
    told = [name for part in folders for name in (f"/{part}", f"{part}/") if name.encode() in written]
    told += ["pass.png"] if b"pass.png" in written else []
    if told:
        path.unlink()
        raise SystemExit(f"the scene's file names folders of this machine: {told}")
    bpy.ops.wm.save_as_mainfile(filepath=str(path), compress=True)


HEAD_OF = man.head_of

if __name__ == "__main__":
    main()
