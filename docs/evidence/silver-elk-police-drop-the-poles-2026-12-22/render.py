"""Renders the policeman walking with the barrier's poles, for the clips of how he puts the barrier up.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python-exit-code 1 --python render.py -- --carry handful --line L --way west --out DIR

He is the model of `policeman.py` (quiet-puffin), read from its own folder, in the 32 pictures of his approved walk: the
same legs, body, head and light. **Only his arms and what he carries differ.** `--line` is the side of him the barrier goes
up on, his left (L) or his right (R). `--carry` is one of two ways to carry the poles:

- `handful`: he holds the bundle upright in the hand on the barrier's side, and the other arm swings as it does in his walk.
- `underarm`: he holds the bundle level under the far arm, and the hand on the barrier's side is held out. `--reach` is how
  far that hand has gone back to the bundle, from 0 (out at his side) to 1 (at the poles), and with `--held` it has the
  next pole in it.

It writes `<carry>_<line>_<way>_<0 to 31>.png`, 72x64 with the ground he stands on at (36, 50), and beside them
`<carry>_<line>_<way>.json`: for each picture where the middle of that hand is, in the game's pixels from the ground he
stands on, y down.
"""

import argparse
import json
import math
import sys
from pathlib import Path

import bpy
import numpy as np

sys.dont_write_bytecode = True
MODEL = Path(__file__).resolve().parent.parent / "quiet-puffin-blender-policeman-2026-12-14"
sys.path.insert(0, str(MODEL))

import policeman as man  # noqa: E402

PICTURES, CANVAS, ANCHOR = 32, (72, 64), (36, 50)
WAYS = {
    "east": "side",
    "south-east": "front_diagonal",
    "south": "front",
    "south-west": "front_diagonal_west",
    "west": "side_west",
    "north-west": "back_diagonal_west",
    "north": "back",
    "north-east": "back_diagonal",
}
# The pole of `art/closures/cordon_post.svg`, from its foot up: height, how thick, and the color above that height.
FOOT, STEEL, LIT, WHITE, BLUE, CAP = "2a2d36", "454e5c", "6d7686", "e8ecf0", "31497a", "d8dde4"
POLE = [
    (0.0, 2.9, FOOT),
    (1.2, 2.9, FOOT),
    (1.6, 1.0, STEEL),
    (12.6, 1.0, STEEL),
    (12.6, 1.7, WHITE),
    (14.0, 1.7, BLUE),
    (16.2, 1.7, WHITE),
    (17.6, 1.7, WHITE),
    (17.6, 1.0, STEEL),
    (18.8, 1.0, STEEL),
    (18.8, 1.4, CAP),
    (20.6, 1.4, CAP),
]
# Where on the pole the hand is, and the poles of a bundle: across it both ways, and how much higher than the lowest.
GRIP = 9.4
BUNDLE = [(2.3, 0.0, 0.0), (-2.3, 0.0, 0.0), (0.0, 2.3, 1.6), (0.0, -2.3, 1.6)]


def rows_of_the_pole():
    heights, thick, colors = [], [], []
    for n, (high, wide, code) in enumerate(POLE):
        heights.append(high)
        thick.append(wide)
        if n < len(POLE) - 1:
            colors.append(code)
    return np.array(heights), np.array(thick), colors


def pole(n, spot, what="poles"):
    """One pole, which the stance says the place and the way of: `poles` and `next` are (middle of the grip, way up)."""
    heights, thick, codes = rows_of_the_pole()
    aside, ahead, higher = spot

    def laid(stance):
        grip, way = stance[what]
        way = man.unit(way)
        first = man.unit(np.cross(way, (0.0, 1.0, 0.0) if abs(way[1]) < 0.9 else (1.0, 0.0, 0.0)))
        second = np.cross(way, first)
        middle = grip + first * ahead + second * aside
        up = man.up(heights - GRIP + higher)[:, None]
        ring = np.cos(man.ROUND)[None, :, None] * first + np.sin(man.ROUND)[None, :, None] * second
        return (middle + way * up)[:, None, :] + ring * thick[:, None, None]

    colors = np.stack([np.tile(man.linear(code), (man.AROUND, 1)) for code in codes])
    return man.Surface(f"pole.{n}", f"pole.{n}", laid, colors, 0.85)


def fingers(name):
    """His fist round the bundle: a band of skin, since the poles would hide the hand they are in."""
    high = np.array([-1.6, -1.5, 0.0, 1.5, 1.6])

    def laid(stance):
        grip, way = stance["poles"]
        way = man.unit(way)
        first = man.unit(np.cross(way, (0.0, 1.0, 0.0) if abs(way[1]) < 0.9 else (1.0, 0.0, 0.0)))
        second = np.cross(way, first)
        thick = np.array([2.4, 3.3, 3.6, 3.3, 2.4])
        ring = np.cos(man.ROUND)[None, :, None] * first + np.sin(man.ROUND)[None, :, None] * second
        return (grip + way * high[:, None])[:, None, :] + ring * thick[:, None, None]

    return man.Surface("fingers", f"hand.{name}", laid, man.painted((len(high) - 1, man.AROUND), man.SKIN), 0.9)


def reaching(stance, name, side, hand, pole_of_the_elbow):
    """The stance with one hand put at a place, its elbow bent to the side given."""
    arm = stance[name]
    reach = hand - arm["shoulder"]
    far = float(np.linalg.norm(reach))
    most = man.UPPER_ARM + man.FORE_ARM - 0.05
    if far > most:
        hand = arm["shoulder"] + reach * most / far
    way = np.array(pole_of_the_elbow) * (1.0, side, 1.0)
    elbow = man.bent(arm["shoulder"], hand, man.UPPER_ARM, man.FORE_ARM, way)
    return stance | {name: arm | {"elbow": elbow, "hand": hand, "fore": man.unit(hand - elbow)}}


def carrying(stance, carry, line, phase, reach, view):
    """His arms with the poles: `line` is the side the barrier goes up on."""
    side = 1.0 if line == "L" else -1.0
    far = "R" if line == "L" else "L"
    bob = stance["hips"] - man.HIP_HIGH
    sway = 1.0 * math.sin(math.tau * phase + (0.0 if line == "L" else math.pi))
    # With the barrier behind him, seen from the front of the screen, his hand is higher, or his back would hide it.
    behind = {"east": 1.0, "west": 1.0}.get(view, 0.0) * (1.0 if (view == "east") == (line == "L") else 0.0)
    out = np.array((1.2 + sway, side * (11.4 if carry == "handful" else 14.6), man.up(16.5 + 3.0 * behind) + bob))
    if carry == "handful":
        made = reaching(stance, line, side, out, (-0.6, 0.1, -1.0))
        return made | {"poles": (made[line]["hand"] + (0.0, side * 1.0, 0.0), np.array((0.05, 0.0, 1.0)))}
    level = man.unit(np.array((1.0, side * 0.10, 0.16)))
    bundle = np.array((3.4, -side * 7.6, man.up(17.2) + bob))
    made = reaching(stance, far, -side, bundle + (0.6, 0.0, -1.0), (-1.0, 0.7, -0.5))
    grab = bundle + level * man.up(7.0)
    r = reach * reach * (3.0 - 2.0 * reach)
    hand = out * (1.0 - r) + grab * r
    hand[0] += 7.0 * math.sin(math.pi * r)  # round his front
    made = reaching(made, line, side, hand, (-0.6, 0.6, -1.0))
    upright = np.array((0.05, 0.0, 1.0))
    return made | {"poles": (bundle, level), "next": (made[line]["hand"], man.unit(upright * (1.0 - r) + level * r))}


def on_the_picture(point, view):
    x, deep, high = man.turn("Z", man.VIEWS[view]) @ point
    return [round(float(x), 3), round(float(-(deep * man.DOWN + high * man.UPRIGHT)), 3)]


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(prog="render.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--carry", choices=["handful", "underarm"], required=True, help="how he carries the poles")
    parser.add_argument("--line", choices=["L", "R"], required=True, help="the side of him the barrier goes up on")
    parser.add_argument("--way", choices=list(WAYS), action="append", help="one way he faces (repeatable; all eight)")
    parser.add_argument("--picture", type=int, action="append", help="one picture of the 32 (repeatable; all of them)")
    parser.add_argument("--reach", type=float, action="append", help="0 to 1, underarm alone (repeatable; 0)")
    parser.add_argument("--held", action="store_true", help="underarm alone: the next pole is in the hand that reaches")
    parser.add_argument("--threads", type=int, default=6, help="for the renderer (6)")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    options = parser.parse_args(given)
    out = options.out.resolve()
    out.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    his = man.surfaces

    def surfaces(far):
        made = [part for part in his(far)]
        made += [pole(n, spot) for n, spot in enumerate(BUNDLE)]
        if options.held:
            made.append(pole("next", (0.0, 0.0, 0.0), "next"))
        return made + ([fingers(options.line)] if options.carry == "handful" else [])

    man.surfaces = surfaces
    men = {far: man.Man(far) for far in "LR-"}
    scene = man.set_up()
    scene.render.threads_mode, scene.render.threads = "FIXED", options.threads
    gait = man.Gait(MODEL / "walk.json", man.CYCLES["walk"])
    lean = {"mean lean": float(np.mean(gait.table["lean"]))}
    scratch = out / f"pass-{options.carry}-{options.line}-{(options.way or ['all'])[0]}-{options.held}"
    scratch.mkdir(exist_ok=True)
    for way in options.way or WAYS:
        view = WAYS[way]
        shown = men["-" if view in ("front", "back") else "R" if view.endswith("_west") else "L"]
        for other in men.values():
            other.show(other is shown)
        for reach in options.reach or [0.0]:
            hands = {}
            name = f"{options.carry}_{options.line}_{way}" + (f"_{'held' if options.held else 'empty'}{round(reach * 100):03d}" if options.reach else "")
            for frame in options.picture or range(PICTURES):
                stance = man.stand(gait.pose(frame, PICTURES) | lean)
                stance = carrying(stance, options.carry, options.line, frame / PICTURES, reach, way)
                stance = man.steadied(stance, view)
                shown.stand(stance, view)
                man.frame_up(scene, CANVAS, ANCHOR)
                pixels, _out_of_it, _head = man.picture(scene, shown, scratch)
                man.save(out / f"{name}_{frame}.png", man.reduced(pixels, man.SCALE))
                hands[frame] = on_the_picture(stance[options.line]["hand"], view)
            (out / f"{name}.json").write_text(json.dumps(hands) + "\n")
    scratch.rmdir()


if __name__ == "__main__":
    main()
