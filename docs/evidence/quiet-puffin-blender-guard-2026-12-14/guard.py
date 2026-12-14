"""Models the guard in Blender and renders him standing, walking, running and in his other poses.

Run by Blender, with no window and nothing installed beside it, from anywhere in the repository:

    blender --background --factory-startup --python guard.py -- --out DIR

He is built with the modelled policeman's script, `policeman.py` in the folder named by `POLICEMAN` below,
which is read and not changed: its camera, its scale, its line, its joints, its walk and its two runs (the
tables `walk.json`, `jog.json` and `sprint.json` there), the way it lays a head on whole pixels, and its
checks. What is here is what differs: his clothes, his helmet, his poses, and a light that comes from neither
side.

Nothing on him is on one side only, so his western pictures are the eastern ones mirrored. `--check-mirror`
renders the western views as well, and the report then says how many pixels differ.

For every picture it writes `<name>_<view>_<frame>.png`, the game's picture, and
`<name>_<view>_<frame>@6x.png`, the same render at six times the size, which the game never shows.
`report.json` has the canvases, the anchors and what the checks measured. It stops when a standing foot leaves
the ground, when a leg comes through the coat at all, or when a pixel of his face or his helmet changes from
one picture of a gait to the next in a view.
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
sys.dont_write_bytecode = True
sys.path.insert(0, str(POLICEMAN))

import policeman as man  # noqa: E402
from policeman import AROUND, ROUND, SIGNED, Gait, Surface, curve, lay, painted, planted, ramp, toned, up  # noqa: E402

# ---------------------------------------------------------------- his colors ---

# The game's colors of him (`art/checkpoints/guard_*.svg`), but for the shade under his visor and his nose, which
# are the modelled policeman's: today's guard has neither.
COAT, SKIRT, STRIPE = "5f6b47", "4a5438", "858a70"
HELMET, VISOR, CLOSING, SEAM = "46513d", "394237", "394237", "46513d"
SKIN, LINE, BOOT = "d9a878", "3b2d32", "221f28"
SHADED, NOSE = "9c6f52", "c98f62"
# The sleeves, the legs and the shoes are the policeman's shapes and read their colors from his script.
man.SLEEVE, man.TROUSERS, man.BLACK = SKIRT, toned("394237", 1.0 / 1.15), BOOT
# The light comes from the viewer's side and from neither of his, so that a mirrored picture is lit as a true one.
LIGHT = np.array((0.0, -0.55, 0.8))
man.LIGHT = LIGHT / np.linalg.norm(LIGHT)

# ---------------------------------------------------------------- how he stands ---

# In the policeman's words: the arms' two bones are directions ahead, away from him, up.
HANGING = {"upper": (-0.06, 0.24, -1.0), "fore": (0.2, 0.02, -1.0)}
POSES = {
    "standing": {
        "hips": 1.0,
        "feet": 3.6,
        "L": {"leg": planted(2.9)} | HANGING,
        "R": {"leg": planted(2.9)} | HANGING,
    },
    "alert": {
        "hips": 0.975,
        "feet": 3.7,
        "lean": 1.0,
        "L": {"leg": planted(4.6), "upper": (0.9, 0.5, 0.65), "fore": (0.8, 0.2, 1.0), "lift": 2.5, "palm": True},
        "R": {"leg": planted(1.6), "upper": (-0.12, 0.3, -1.0), "fore": (0.25, 0.0, -1.0)},
    },
    "lunging": {
        "hips": 0.88,
        "feet": 1.8,
        "lean": 17.0,
        "shoulder_turn": 26.0,
        "hip_turn": 4.0,
        "L": {"leg": planted(-8.6, -38.0), "upper": (-0.8, 0.4, -0.75), "fore": (0.35, 0.25, -0.8)},
        "R": {"leg": planted(11.0), "upper": (0.95, 0.3, -0.05), "fore": (1.0, 0.2, 0.1)},
    },
}
# Walking somebody away: the walk, turned a little to the hand that holds them. The hand is on the collar of the
# passer-by the game draws beside him (`EventPictures.HELD_AT_BY_VIEW`, at most 12 pixels off), or on their
# shoulder where they stand between him and the viewer: so far across the picture from the spot he stands on, so
# far up it, and so much further from the viewer.
HOLDS_AT = {
    "side": (-9.0, 22.5, -4.0),
    "front_diagonal": (-8.0, 29.0, 6.0),
    "front": (-9.0, 27.5, 5.0),
    "back_diagonal": (-0.5, 17.5, -8.5),
    "back": (7.5, 16.0, -7.0),
}
LEADING_TURN = -16.0
# The views in which he does it with the other hand, the one that stands clear of his helmet and his body. A
# western view has the other hand than its eastern one, as a mirrored picture has.
OTHER_HAND = {
    "alert": ("side", "back_diagonal", "front_diagonal_west"),
    "lunging": ("side_west", "front_diagonal", "back_diagonal_west"),
    "leading": ("side_west", "front_diagonal_west", "back_diagonal_west"),
}
# Where the arm that says what he is about to do goes otherwise in a view, so that the hand stands clear of him:
# seen from the side his shoulders turn with it, so that the palm is up beside his helmet and ahead of the visor; seen from the front the arm goes up beside his
# helmet and not at the viewer, who would see it short; and from the front and from behind he reaches out wider.
ARMS = {
    ("alert", "side"): {"turn": -40.0, "upper": (0.9, 0.0, 0.65), "fore": (0.3, 0.0, 1.0)},
    ("alert", "back_diagonal"): {"upper": (0.6, 0.6, 0.9), "fore": (0.5, 0.15, 1.1)},
    ("alert", "front"): {"upper": (0.3, 0.75, 0.75), "fore": (0.15, 0.3, 1.2)},
    ("alert", "back"): {"lift": 1.0, "upper": (0.5, 0.6, 0.7), "fore": (0.3, 0.2, 1.1)},
    ("lunging", "front"): {"upper": (0.75, 0.85, 0.0), "fore": (0.9, 0.75, -0.1)},
    ("lunging", "back"): {"upper": (0.75, 0.75, -0.1), "fore": (1.0, 0.7, 0.0)},
}


def in_hand(name, pose, view):
    """The pose as it is drawn in a view: with the hand that is seen."""
    return man.changed(pose) if view in OTHER_HAND.get(name, ()) else pose


def posed(name, view):
    pose = POSES[name]
    arm = "R" if name == "lunging" else "L"
    other = ARMS.get((name, view.removesuffix("_west")), {})
    pose = pose | {arm: pose[arm] | other, "shoulder_turn": other.get("turn", pose.get("shoulder_turn", 0.0))}
    return in_hand(name, pose, view)


def leading(gait, view, frame, frames):
    """One picture of the walk with one hand on somebody behind him, or beside him where he comes at the viewer."""
    pose = gait.pose(frame, frames)
    return in_hand("leading", pose | {"shoulder_turn": LEADING_TURN + 0.4 * pose["shoulder_turn"]}, view)


def taking_hold(stance, view):
    """The stance with the hand that holds somebody where they are drawn, its elbow hanging below it."""
    across, high, deep = HOLDS_AT[view.removesuffix("_west")]
    west = view.endswith("_west")
    name, side = ("L", 1.0) if west else ("R", -1.0)
    seen = np.array((-across if west else across, deep, (high - deep * man.DOWN) / man.UPRIGHT))
    hand = seen @ man.turn("Z", man.VIEWS[view])
    arm = stance[name]
    elbow = man.bent(arm["shoulder"], hand, man.UPPER_ARM, man.FORE_ARM, (-0.4, 0.7 * side, -1.0))
    return stance | {name: arm | {"elbow": elbow, "hand": hand, "fore": man.unit(hand - elbow)}}


# ---------------------------------------------------------------- his clothes ---

# Height, how far the coat reaches ahead and behind, and to each side: straighter than the policeman's tunic.
HEM, COAT_TOP, SKIRT_TOP = man.HEM, man.COAT_TOP, 18.6
BODY = curve([(HEM, 4.9, -4.7, 6.6), (15.6, 4.6, -4.7, 6.2), (18.4, 4.5, -4.5, 6.0), (20.4, 4.6, -4.1, 6.1), (22.6, 4.8, -4.3, 6.6), (24.6, 4.4, -4.2, 6.7), (26.0, 3.5, -3.6, 5.3), (26.9, 2.7, -3.0, 3.5), (COAT_TOP, 2.3, -2.6, 2.6)])


def coat():
    """His coat. How its skirt hangs over a raised thigh is the policeman's tunic's (`policeman.tunic()`)."""
    cut = man.COAT, man.BELT
    man.COAT, man.BELT = BODY, (15.5, 15.5)  # no belt stands out of it
    laid = man.tunic().laid
    man.COAT, man.BELT = cut
    heights = np.linspace(HEM, COAT_TOP, 140)
    wide = BODY(heights).T[2]
    high = ((heights[:-1] + heights[1:]) / 2.0)[:, None]
    round_ = (SIGNED + 180.0 / AROUND)[None, :]
    front = np.abs(round_) < 90.0
    across = wide[:-1, None] * np.sin(np.radians(round_))
    colors = painted((len(heights) - 1, AROUND), COAT)
    lay(colors, high < SKIRT_TOP, SKIRT)
    lay(colors, np.abs(high - SKIRT_TOP) < 0.3, LINE)
    lay(colors, (np.abs(across) < 0.75) & ~front, SEAM)
    lay(colors, (np.abs(across) < 0.8) & front, CLOSING)
    # The light stripe across his breast.
    lay(colors, front & (np.abs(across) < 4.5) & (np.abs(high - STRIPE_HIGH) < 1.65), LINE)
    lay(colors, front & (np.abs(across) < 4.0) & (np.abs(high - STRIPE_HIGH) < 1.2), STRIPE)
    return Surface("coat", "coat", laid, colors)


STRIPE_HIGH = 22.4


# Along the leg, 1 the knee and 2 the ankle: wider than the policeman's, and gathered where the boot begins.
LEG_ROUND = curve([(0.2, 1.8, 2.3), (0.65, 2.6, 2.4), (1.0, 2.4, 2.15), (1.4, 2.3, 2.1), (1.64, 2.25, 2.1), (1.74, 1.9, 1.75), (1.93, 1.9, 1.8)])


def leg(name, far):
    """The policeman's leg in his colors, the trouser tucked into a boot that comes over the ankle."""
    man.LEG_ROUND = LEG_ROUND
    made = man.leg(name, far)
    places = np.linspace(0.2, 1.93, 70)
    at = ((places[:-1] + places[1:]) / 2.0)[:, None]
    lay(made.colors, at > BOOT_FROM - 0.05, LINE)
    lay(made.colors, at > BOOT_FROM, BOOT)
    return made


BOOT_FROM = 1.72


def boot(name):
    """The policeman's shoe, a sixth wider."""
    shoe = man.SHOE
    man.SHOE = lambda along: shoe(along) * (1.17, 1.08)
    made = man.shoe(name)
    man.SHOE = shoe
    return made


# The helmet, in turns down from its top over the head's middle: 0 is the top, 1 its rim. It comes over the ears
# and to the nape, and stops over the brow.
DOME_AHEAD, DOME_BEHIND, DOME_WIDE, DOME_HIGH = 5.8, 6.0, 5.9, 8.0
RIM_AHEAD, RIM_ASIDE, RIM_BEHIND = 2.6, -0.9, -4.0


def rim_of(round_):
    """How high the helmet's rim is round his head: over the brow ahead, under the ears aside, at the nape behind."""
    away = np.abs(round_)
    made = RIM_AHEAD + (RIM_ASIDE - RIM_AHEAD) * ramp(away, 48.0, 78.0)
    return made + (RIM_BEHIND - RIM_ASIDE) * ramp(away, 80.0, 140.0)


def helmet():
    rows = np.linspace(0.0, 1.0, 110)
    rim = rim_of(SIGNED)[None, :]
    heights = DOME_HIGH - (DOME_HIGH - rim) * (1.0 - np.cos(rows * math.pi / 2.0))[:, None] ** 0.92
    low = np.clip(-heights / 7.0, 0.0, 1.0)
    over = np.clip(heights / DOME_HIGH, 0.0, 1.0)
    thick = np.sqrt(np.clip(1.0 - over**2.35, 0.0, 1.0)) * (1.0 - 0.14 * low**1.5)
    cos, sin = np.cos(ROUND)[None, :], np.sin(ROUND)[None, :]
    rest = np.empty((len(rows), AROUND, 3))
    rest[..., 0] = np.where(cos > 0.0, DOME_AHEAD, DOME_BEHIND) * cos * thick
    rest[..., 1] = DOME_WIDE * sin * thick
    rest[..., 2] = up(heights)
    middle = (heights[:-1] + heights[1:]) / 2.0
    colors = painted((len(rows) - 1, AROUND), HELMET)
    # The band the visor is fixed to goes all the way round.
    lay(colors, np.abs(middle - BAND_HIGH) < 1.25, LINE)
    lay(colors, np.abs(middle - BAND_HIGH) < 0.85, VISOR)
    return Surface("helmet", "cap", lambda stance: stance["head"] @ (rest + man.SKULL), colors, 0.8, 0.2)


BAND_HIGH = 3.1


def visor():
    """The dark visor over his eyes, a closed blade: out from the band, down past the eyes and back under itself."""
    turns = np.radians(np.linspace(-72.0, 72.0, AROUND))
    out = np.concatenate([np.linspace(0.0, 1.0, 14), np.linspace(1.0, 0.0, 14)])
    under = np.concatenate([np.zeros(14), np.full(14, 0.5)])
    reach = 2.5 * np.cos(turns * 90.0 / 76.0) ** 0.7
    rest = np.empty((len(out), AROUND, 3))
    rest[..., 0] = np.cos(turns) * (5.7 + reach * out[:, None] - 0.5 * under[:, None])
    rest[..., 1] = np.sin(turns) * (6.1 + 0.6 * reach * out[:, None] + 0.4 * out[:, None])
    rest[..., 2] = up(4.0 - 1.9 * out[:, None] - 1.4 * under[:, None])
    return Surface("visor", "visor", lambda stance: stance["head"] @ (rest + man.SKULL), painted((len(out) - 1, AROUND), VISOR), None)


def head():
    """The policeman's head without his hair and his eyes, which the helmet and the visor cover."""
    made = man.head()
    heights = np.linspace(-5.5, 4.2, 90)
    high = ((heights[:-1] + heights[1:]) / 2.0)[:, None]
    round_ = (SIGNED + 180.0 / AROUND)[None, :]
    across = np.sin(np.radians(round_)) * man.EYE_ROUND
    colors = painted(made.colors.shape[:2], SKIN)
    lay(colors, (np.abs(round_) < 100.0) & (high > 0.1), SHADED)
    lay(colors, (np.abs(across) < 0.5) & (np.abs(round_) < 80.0) & (np.abs(high + 3.0) < 0.45), NOSE)
    return Surface("head", "head", made.laid, colors, 0.9, -0.15)


def his_head(figure, group):
    """The policeman's `head_of()`, with the visor counted as his: it is a part of its own here, so that a line runs round it."""
    marks = {name: figure.groups.index(name) + 1 for name in ("cap", "visor")}
    return HEAD_OF(figure, np.where(group == marks["visor"], marks["cap"], group))


HEAD_OF = man.head_of


def on_his_coat(figure, group):
    """How much of his coat a leg that comes through it spoils, in pixels of the game's picture.

    That is every place where a leg shows with the coat both over and under it, and the dark line that
    `policeman.picture()` draws round such a place, which is most of what is seen of a small one.
    """
    coated = group == figure.groups.index("coat") + 1
    legs = np.isin(group, [figure.groups.index(f"leg.{name}") + 1 for name in "LR"])
    hole = legs & np.logical_or.accumulate(coated[::-1])[::-1] & np.logical_or.accumulate(coated)
    spoiled = hole.copy()
    if hole.any():
        for dy, dx in man.round_about(man.FOLD / 2.0):
            spoiled |= man.moved(hole, dy, dx) & (group > 0)
    return float(spoiled.sum()) / man.SCALE**2


def surfaces(far):
    made = [coat(), head(), helmet(), visor()]
    for name in "LR":
        made += [man.sleeve(name), man.hand(name), leg(name, name == far), boot(name)]
    return made


def stand(pose):
    """The policeman's joints without his baton, a shoulder carried up with the arm it lifts."""
    stance = man.stand(pose)
    del stance["baton"]
    for name in "LR":
        arm, lift = stance[name], np.array((0.0, 0.0, up(pose[name].get("lift", 0.0))))
        stance[name] = arm | {"root": arm["root"] + 0.5 * lift} | {joint: arm[joint] + lift for joint in ("shoulder", "elbow", "hand")}
    return stance


# ---------------------------------------------------------------- all of it ---

GAITS = ("walk", "leading", "jog", "sprint")
FRAMES = man.FRAMES
EAST, WEST = ("side", "front_diagonal", "front", "back", "back_diagonal"), ("side_west", "front_diagonal_west", "back_diagonal_west")


def stances(name, view):
    """Every picture's joints in a view, his head laid on whole pixels."""
    if name in POSES:
        return [man.steadied(stand(posed(name, view)), view)]
    gait = gait_of(name)
    lean = float(np.mean(gait.table["lean"]))
    made = []
    for frame in range(FRAMES):
        pose = leading(gait, view, frame, FRAMES) if name == "leading" else gait.pose(frame, FRAMES)
        pose |= {"mean lean": lean} | ({"feet": 1.3} if name in ("jog", "sprint") else {})
        stance = stand(pose)
        made.append(man.steadied(taking_hold(stance, view) if name == "leading" else stance, view))
    return made


def gait_of(name):
    table = "walk" if name == "leading" else name
    return Gait(POLICEMAN / f"{table}.json", man.CYCLES[table])


def mirrored_off(pictures, others, view, name):
    """How many pixels of the eastern pictures, mirrored, differ from the western ones rendered for real."""
    step = 0 if name in POSES or name == "leading" else FRAMES // 2
    off = []
    for n, east in enumerate(pictures):
        west = others[(n + step) % len(others)]
        if east.shape != west.shape:
            raise SystemExit(f"{name}, {view}: the mirrored canvas is another")
        flipped = east[:, ::-1]
        seen = np.maximum(flipped[..., 3], west[..., 3]) > 0.5
        shown = [p[..., :3] * p[..., 3:] for p in (flipped, west)]
        off.append(int((seen & (np.abs(shown[0] - shown[1]).max(axis=2) > 25.0 / 255.0)).sum()))
    return off


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    names = [*POSES, *GAITS]
    parser = argparse.ArgumentParser(prog="guard.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--view", action="append", choices=EAST, help="one view (repeatable; all five)")
    parser.add_argument("--only", action="append", choices=names, help="one pose or gait (repeatable; all of them)")
    parser.add_argument("--check-mirror", action="store_true", help="render the western views too and compare")
    options = parser.parse_args(given)
    out = options.out.resolve()
    out.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    man.surfaces, man.head_of, man.through_the_jacket = surfaces, his_head, on_his_coat
    men = {far: man.Man(far) for far in "LR-"}
    scene = man.set_up()
    report = {"pitch": man.PITCH, "canvas": {}, "anchor": {}, "through the coat": {}, "the head changes": {}, "gaits": {}, "pixels a mirrored picture gets wrong": {}}
    wanted = options.only or names
    for name in wanted:
        if name in GAITS and name != "leading":
            gait = gait_of(name)
            feet = man.feet_of(gait, FRAMES)
            report["gaits"][name] = {"cycle": gait.cycle, "stands until": gait.until, "clip seconds": gait.table["seconds"], "feet": feet}
            if feet["off the ground"] > 0.01:
                raise SystemExit(f"{name}: a standing foot is off the ground")
    east_of = {f"{view}_west": view for view in EAST}
    kept = {}
    for view in [*(options.view or EAST), *(v for v in WEST if options.check_mirror and east_of[v] in (options.view or EAST))]:
        shown = men["-" if view in ("front", "back") else "R" if view.endswith("_west") else "L"]
        for other in men.values():
            other.show(other is shown)
        for name in wanted:
            each, worst = stances(name, view), 0.0
            boxes = []
            for stance in each:
                shown.stand(stance, view)
                boxes.append(shown.box())
            canvas, anchor = man.whole(boxes)
            pictures, heads = [], []
            for frame, stance in enumerate(each):
                shown.stand(stance, view)
                man.frame_up(scene, canvas, anchor)
                pixels, out_of_it, face = man.picture(scene, shown, out)
                worst = max(worst, out_of_it)
                pictures.append(man.reduced(pixels, man.SCALE))
                heads.append(face)
                if view in EAST:
                    man.save(out / f"{name}_{view}_{frame}.png", pictures[-1])
                    man.save(out / f"{name}_{view}_{frame}@{man.LARGE}x.png", man.reduced(pixels, man.SCALE // man.LARGE))
            if worst > 0.0:
                raise SystemExit(f"{name}, {view}: a leg comes through the coat and spoils {worst:.2f} px of it")
            report["through the coat"].setdefault(name, {})[view] = round(worst, 2)
            if name in GAITS:
                off, counted = man.changes_of(pictures, heads, anchor, [stance["eye"] for stance in each])
                print(f"{name}, {view}: his face and helmet change by at most {off:.1f} of 255 over {counted} pixels")
                if off > man.HEAD_KEEPS or counted < 60:
                    raise SystemExit(f"{name}, {view}: his face or helmet changes by {off:.1f} of 255 over {counted} pixels")
                report["the head changes"].setdefault(name, {})[view] = round(off, 1)
            if view in WEST:
                made = mirrored_off(kept[name, east_of[view]], pictures, view, name)
                report["pixels a mirrored picture gets wrong"].setdefault(name, {})[view] = made
                print(f"{name}, {view}: the mirrored picture differs in {made} pixels")
                continue
            kept[name, view] = pictures
            report["canvas"].setdefault(name, {})[view], report["anchor"].setdefault(name, {})[view] = canvas, anchor
            print(f"{name}, {view}: canvas {canvas}, anchor {anchor}, no leg through the coat")
    (out / "report.json").write_text(json.dumps(report, indent=1) + "\n")


if __name__ == "__main__":
    main()
