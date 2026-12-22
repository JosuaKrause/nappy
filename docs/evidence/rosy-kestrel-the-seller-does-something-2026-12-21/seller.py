"""Models the ice cream truck's seller at work and cuts the window out of the truck's picture for every step.

    blender --background --factory-startup --python seller.py -- --out DIR

Run by Blender, with nothing installed beside it. The truck, the camera, the light and the lines are those of
`ice_cream_truck.py` (rosy-kestrel-ice-cream-truck-real-size), run from its own folder; only the seller is posed anew.
Every step is rendered as a whole truck in `DIR/<step>/`. `steps.py` beside this file cuts the small pictures out.
"""

import argparse
import dataclasses
import math
import sys
import types
from pathlib import Path

import bpy

sys.dont_write_bytecode = True
TRUCK = Path(__file__).resolve().parent.parent / "rosy-kestrel-ice-cream-truck-real-size-2026-12-21"


def script(path):
    """The truck's script as a module, without its closing call of its own `main()`."""
    module = types.ModuleType(path.stem)
    module.__file__ = str(path)
    sys.modules[module.__name__] = module
    exec(compile(path.read_text(encoding="utf-8").removesuffix("main()\n"), str(path), "exec"), module.__dict__)
    return module


truck = script(TRUCK / "ice_cream_truck.py")
car, van, mail = truck.car, truck.van, truck.mail
MIDDLE = -21.0  # where along the truck the seller stands
NAPE = 3.4  # how far in from the side the middle of the head is
END_ON = ("north", "south")  # no window is seen; only what is held out past the side is
ASIDE = 12  # columns more on either side of an end-on view, whose own canvas would cut off the cone held out


@dataclasses.dataclass(frozen=True)
class Pose:
    """How the seller is held. A spot is so far along from the middle of the seller (less is toward the truck's rear),
    so far in from the side (less than nothing is out of the window) and so high over the ground. An arm is its
    shoulder, its elbow, its wrist and its hand."""

    resting: tuple  # the arm that leans on the counter in the still picture, and works the scoop
    holding: tuple  # the arm that holds the cone
    lean: tuple = (0.0, 0.0, 0.0)  # how far the shoulders and the head are moved
    turn: float = 0.0  # degrees the head is turned, more is toward the truck's front
    cone: tuple | None = None  # the foot of the cone in the hand
    full: bool = False  # whether there is ice on it
    scoop: tuple | None = None  # the bowl of the scoop
    ball: bool = False  # whether there is ice in it


# Only the head of the truck's own seller changes: its eyes are shut, or it is turned by so many degrees.
SHUT, TURNED = "shut", 38.0
ON_THE_COUNTER = ((5.0, 5.4, 45.8), (7.2, 4.4, 40.6), (6.6, 3.6, 38.8), (3.0, -1.2, 37.6))

# `None` is the seller as `ice_cream_truck.py` has it, the one in the truck's own picture.
STEPS = {
    "still": None,
    "blink": SHUT,
    "looks": TURNED,
    "holds_out": Pose(
        ON_THE_COUNTER,
        ((-5.4, 3.4, 45.0), (-8.0, -0.4, 41.6), (-9.2, -4.4, 41.6), (-10.4, -7.4, 42.4)),
        lean=(-1.2, -1.6, -0.6),
        turn=-14.0,
        cone=(-10.6, -8.0, 40.4),
        full=True,
    ),
    "puts_away": Pose(
        ((4.2, 6.4, 43.4), (6.6, 6.0, 38.4), (4.0, 6.0, 36.6), (1.6, 6.6, 34.6)),
        ((-5.6, 6.4, 43.4), (-9.4, 6.4, 39.0), (-10.6, 6.6, 36.8), (-11.4, 6.8, 34.6)),
        lean=(-1.6, 0.8, -2.4),
        turn=-24.0,
    ),
    "digs_near": Pose(
        ((4.4, 5.6, 44.4), (8.0, 4.4, 40.6), (7.0, 4.6, 39.0), (4.6, 5.2, 38.0)),
        ((-5.6, 5.6, 44.4), (-8.8, 4.0, 41.4), (-10.0, 2.8, 41.6), (-11.6, 1.6, 42.6)),
        lean=(-0.8, 0.2, -1.4),
        turn=6.0,
        cone=(-11.6, 1.2, 40.6),
        scoop=(2.6, 5.8, 35.6),
    ),
    "digs_far": Pose(
        ((1.8, 5.4, 42.0), (0.6, 2.6, 38.6), (-3.4, 3.6, 38.6), (-6.4, 4.8, 38.4)),
        ((-7.6, 5.6, 42.8), (-10.4, 4.0, 41.2), (-11.4, 2.8, 41.6), (-12.8, 1.6, 42.6)),
        lean=(-3.8, 0.2, -3.6),
        turn=-20.0,
        cone=(-12.8, 1.2, 40.6),
        scoop=(-8.4, 5.4, 36.0),
    ),
    "lifts": Pose(
        ((5.0, 5.4, 45.8), (8.0, 3.6, 41.8), (7.6, 1.2, 42.0), (6.6, 0.0, 43.4)),
        ((-5.0, 5.4, 45.8), (-8.0, 4.0, 42.0), (-9.2, 2.6, 41.8), (-10.6, 1.4, 42.6)),
        turn=16.0,
        cone=(-10.6, 1.0, 40.6),
        scoop=(4.4, -0.8, 45.4),
        ball=True,
    ),
    "fills": Pose(
        ((4.4, 5.2, 45.2), (4.0, 2.4, 41.4), (0.6, 1.0, 43.6), (-2.6, 0.6, 46.0)),
        ((-5.4, 5.2, 45.2), (-8.0, 4.0, 41.6), (-8.4, 2.4, 41.0), (-9.0, 1.4, 41.6)),
        lean=(-1.0, 0.0, -0.8),
        turn=-20.0,
        cone=(-8.8, 1.0, 39.6),
        scoop=(-5.8, 0.8, 47.0),
        ball=True,
    ),
}


def turned(along, out, degrees):
    """A spot turned about the upright line through the middle of a head: more is toward the truck's front."""
    turn = math.radians(degrees)
    return along * math.cos(turn) + out * math.sin(turn), out * math.cos(turn) - along * math.sin(turn)


def head_only(root, side, seller, change):
    """The truck's own seller with the eyes shut or the head turned, and every other part as it is."""
    before = set(root.children)
    seller(root, side)
    for part in set(root.children) - before:
        name = part.name.split(".")[0]
        if name == "eye" and change == SHUT:
            bpy.data.objects.remove(part)
        elif name in ("eye", "head", "hair", "cap", "cap_band") and change != SHUT:
            for vertex in part.data.vertices:
                x, y, _ = vertex.co
                along, out = turned(x - MIDDLE, side * y - (truck.HALF - NAPE), change)
                vertex.co.x, vertex.co.y = MIDDLE + along, side * (truck.HALF - NAPE + out)


def posed(root, side, pose):
    """The seller of `ice_cream_truck.py`, part by part in the same measures, held as `pose` says."""
    skin, shirt, apron = (
        car.material(n, c) for n, c in (("skin", truck.SKIN), ("shirt", truck.WHITE), ("apron", truck.RED))
    )

    def at(along, deep, up, share=0.0):
        """A spot of the model, moved by `share` of the lean."""
        x, y, z = (spot + share * by for spot, by in zip((along, deep, up), pose.lean, strict=True))
        return MIDDLE + x, side * (truck.HALF - y), z

    for along in (-2.6, 2.6):
        spots = [(at(along, 9.0, truck.FLOOR), 2.2), (at(along, 9.0, 37.0), 2.8)]
        truck.tube("leg", spots, mail.flat(truck.TROUSERS), root)
    chest = (
        (34.0, 9.4, 4.8, 3.2, 0.0),
        (40.0, 7.6, 4.9, 3.3, 0.5),
        (45.0, 5.8, 5.6, 3.1, 0.9),
        (47.4, 5.0, 4.6, 2.5, 1.0),
        (48.2, 4.8, 2.0, 1.8, 1.0),
    )
    rings = [truck.round_ring(*at(0.0, deep, z, share), w, t) for z, deep, w, t, share in chest]
    van.unlined(car.loft("torso", rings, shirt, root))
    bib = [((-3.0, 2.3, 43.6), 0.85), ((3.0, 2.3, 43.6), 0.85), ((4.0, 6.0, 31.0), 0.0), ((-4.0, 6.0, 31.0), 0.0)]
    bib = [at(*spot, share) for spot, share in bib]
    car.add("apron", bib, [(0, 1, 2, 3)], mail.flat(truck.RED), root, lined=False)

    def head(along, deep, up):
        """A spot of the head, turned about the neck and moved with it."""
        along, out = turned(along, NAPE - deep, pose.turn)
        return at(along, NAPE - out, up, 1.0)

    truck.tube("neck", [(at(0.0, 4.6, 47.0, 1.0), 1.7), (at(0.0, 3.6, 50.0, 1.0), 1.7)], skin, root)
    truck.ball("hair", head(0.0, 4.0, 52.8), (4.0, 3.9, 4.0), mail.flat(truck.HAIR), root)
    truck.ball("head", head(0.0, 2.9, 52.2), (3.5, 3.6, 4.1), skin, root)
    for along in (-1.5, 1.5):
        truck.ball("eye", head(along, -0.45, 52.2), (0.55, 0.4, 0.8), mail.flat(truck.HAIR), root)
    for name, low, high, reach, stuff in (("cap", 54.8, 57.4, 4.0, shirt), ("cap_band", 54.8, 55.8, 4.1, apron)):
        rings = [truck.round_ring(*head(0.0, NAPE, z), reach, reach) for z in (low, high)]
        van.unlined(car.loft(name, rings, stuff, root))

    for shoulder, elbow, wrist, hand in (pose.resting, pose.holding):
        sleeve = [(at(*shoulder), 1.9), (at(*elbow), 1.8), (at(*wrist), 1.7)]
        truck.tube("sleeve", sleeve, shirt, root)
        inner = tuple(w + 0.2 * (e - w) for e, w in zip(elbow, wrist, strict=True))
        truck.tube("arm", [(at(*inner), 1.4), (at(*hand), 1.3)], skin, root)
        truck.ball("hand", at(*hand), (1.6, 1.5, 1.5), skin, root)
    ice = car.material("held", truck.PINK)
    if pose.cone:
        x, y, z = at(*pose.cone)
        truck.turned("held", x, y, [(0.5, z), (1.9, z + 5.4)], mail.flat(truck.AMBER), root)
        if pose.full:
            truck.ball("held_ice", (x, y, z + 7.0), (2.5, 2.1, 2.4), ice, root)
    if pose.scoop:
        x, y, z = at(*pose.scoop)
        steel = mail.flat(truck.STEEL)
        truck.tube("scoop_handle", [(at(*pose.resting[3]), 0.7), ((x, y, z), 0.7)], steel, root)
        truck.ball("scoop_bowl", (x, y, z), (2.0, 2.0, 1.3), steel, root)
        if pose.ball:
            truck.ball("scoop_ice", (x, y, z + 1.2), (2.4, 2.1, 2.1), ice, root)


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="seller.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the folder the whole pictures go to")
    parser.add_argument(
        "--view", action="append", choices=tuple(truck.CANVASES), help="one direction (repeatable; all)"
    )
    parser.add_argument("--step", action="append", choices=tuple(STEPS), help="one step (repeatable; all)")
    parser.add_argument("--scale", type=int, default=16, help="times the game's size it is rendered at (16)")
    options = parser.parse_args(given)
    options.blend = None
    canvases = {way: truck.CANVASES[way] for way in options.view or truck.CANVASES}
    press, as_it_is, out = mail.sized(), truck.seller, options.out
    car.set_up = mail.lined(car.set_up)

    def rendered(canvases, to):
        van.police.long_shadows = lambda folder: press.shadows(
            van.police, truck.build, {way: (way, False) for way in canvases}, folder
        )
        options.out = to
        van.render("ice_cream_truck", truck.build, canvases, options)

    for step in options.step or STEPS:
        pose = STEPS[step]
        if pose is None:
            truck.seller = as_it_is
        elif isinstance(pose, Pose):
            truck.seller = lambda root, side, pose=pose: posed(root, side, pose)
        else:
            truck.seller = lambda root, side, pose=pose: head_only(root, side, as_it_is, pose)
        there = {way: at for way, at in canvases.items() if way not in END_ON or step in ("still", "holds_out")}
        if there:
            rendered(there, out / step)
        ends = {way: (turn, wide + 2 * ASIDE, *rest) for way, (turn, wide, *rest) in there.items() if way in END_ON}
        if ends and step == "holds_out":
            rendered(ends, out / f"{step}_wider")
        print(f"{step}: done", flush=True)


main()
