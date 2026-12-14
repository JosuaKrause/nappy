"""Gives the modelled cars wheels with spokes and renders the wheels' pictures, still and turning.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python wheels.py -- --out DIR

Under DIR there is a folder for each wheel in `DESIGNS`, and in it `car_<view>_wheels_<step>.png` for the crowd's car
and `police_car_<direction>_wheels_<step>.png`, at the game's size. Step 0 is the wheel held still; the other steps
turn it on by equal shares of the angle after which its spokes look the same again. The bodies are not written: a
wheel's outline stays what it is, so they are the pictures the cars have already, which `--check-bodies` compares.

The cars, the camera, the lines and the cut into parts are the scripts of the crowd's car and of the police car,
run from their own folders.
"""

import argparse
import math
import sys
import types
from dataclasses import dataclass
from pathlib import Path

import bpy

EVIDENCE = Path(__file__).resolve().parent.parent
POLICE = EVIDENCE / "brisk-toad-blender-police-car-2026-12-14" / "police_car.py"


def police_script():
    """`police_car.py` as a module, which brings the crowd's car with it, each with nothing done to it yet."""
    module = types.ModuleType("police_car")
    module.__file__ = str(POLICE)
    sys.modules["police_car"] = module
    exec(compile(POLICE.read_text(encoding="utf-8").removesuffix("main()\n"), str(POLICE), "exec"), module.__dict__)
    return module


@dataclass(frozen=True)
class Wheel:
    """What is inside the tire. Lengths are in the game's pixels, the tire's own radius being 4.8."""

    inside: float  # the radius of the hole in the tire
    ring: float = 0.0  # how broad the rim's line round the spokes is
    spokes: int = 0
    root: float = 0.0  # a spoke's width at the hub and at the rim
    tip: float = 0.0
    cap: float = 0.0  # the radius of the hub in the middle
    metal: str = "a3a7af"
    gap: str = "1b191f"
    cap_metal: str = ""
    ring_metal: str = ""
    start: float = 90.0  # where the first spoke points while the wheel is held still, in degrees
    steps: int = 1


DESIGNS = {
    "plain": Wheel(inside=2.4, cap=2.4, metal="4a464f"),
    "five": Wheel(3.3, 0.55, 5, 1.5, 1.5, 1.0, steps=6),
    "b": Wheel(3.5, 0.0, 5, 1.2, 1.5, 1.0, steps=6),
    "d": Wheel(3.5, 0.5, 5, 1.2, 1.5, 1.0, steps=6, ring_metal="5c5a64"),
    "e": Wheel(3.7, 0.5, 5, 1.2, 1.5, 1.0, steps=6, ring_metal="6e6f79"),
    "f": Wheel(3.7, 0.5, 5, 1.5, 1.3, 1.2, steps=6, ring_metal="5c5a64", metal="969aa3"),
    "five_thick": Wheel(3.4, 0.4, 5, 1.7, 2.0, 1.2, steps=6),
    "five_noring": Wheel(3.4, 0.0, 5, 1.5, 2.0, 1.2, steps=6),
    "ten": Wheel(3.4, 0.5, 10, 0.7, 0.9, 1.0, steps=4),
    "six": Wheel(3.4, 0.4, 6, 1.4, 1.5, 1.0, steps=5),
    "four": Wheel(3.4, 0.4, 4, 1.4, 1.6, 1.0, steps=6),
    "steel": Wheel(3.4, 0.6, cap=1.5),
}


# From the front and from behind nothing of a wheel's inside is seen, so nothing of its turning either.
END_ON = ("front", "back", "south", "north")


def fit(car, root, wheel, turned=0.0):
    """Puts the wheel's inside on every wheel of the car, in place of its hub, rolled `turned` radians forward."""
    for old in [thing for thing in root.children if thing.name.startswith("hub")]:
        bpy.data.objects.remove(old)
    stuff = {}
    for name in ("metal", "gap", "cap_metal", "ring_metal"):
        code = getattr(wheel, name) or wheel.metal
        stuff[name] = car.material(f"wheel {name}", code, flat=True)

    def flat(name, points, faces, stuff):
        car.add(f"hub.{name}", points, faces, stuff, root, lined=False)

    for x in car.AXLES:
        for side in (-1.0, 1.0):
            face = side * (car.HALF_WIDTH + 1.2)

            def at(along, up, out, x=x, face=face, side=side):
                return (x + along, face + side * out, car.WHEEL + up)

            def disc(name, radius, out, stuff, hole=0.0, at=at):
                circle = [(math.cos(math.tau * n / 48), math.sin(math.tau * n / 48)) for n in range(48)]
                points = [at(radius * c, radius * s, out) for c, s in circle]
                if not hole:
                    return flat(name, points, [tuple(range(48))], stuff)
                points += [at(hole * c, hole * s, out) for c, s in circle]
                return flat(name, points, [(n, (n + 1) % 48, 48 + (n + 1) % 48, 48 + n) for n in range(48)], stuff)

            disc("gap", wheel.inside, 0.04, stuff["gap"])
            if wheel.ring:
                disc("ring", wheel.inside, 0.08, stuff["ring_metal"], wheel.inside - wheel.ring)
            for n in range(wheel.spokes):
                # Seen from its own side a wheel of a car headed east rolls clockwise.
                angle = math.radians(wheel.start) + math.tau * n / wheel.spokes - turned
                reach = wheel.inside - wheel.ring * 0.5
                corners = [(0.0, -wheel.root), (reach, -wheel.tip), (reach, wheel.tip), (0.0, wheel.root)]
                c, s = math.cos(angle), math.sin(angle)
                points = [at(far * c - w * s / 2, far * s + w * c / 2, 0.12) for far, w in corners]
                flat("spoke", points, [(0, 1, 2, 3)], stuff["metal"])
            disc("cap", wheel.cap, 0.2, stuff["cap_metal"])


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="wheels.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--only", action="append", choices=list(DESIGNS), help="one wheel (repeatable)")
    parser.add_argument("--view", action="append", help="one view or direction (repeatable)")
    parser.add_argument("--car", choices=["crowd", "police"], help="one of the two cars")
    parser.add_argument("--still", action="store_true", help="step 0 alone")
    parser.add_argument("--scale", type=int, default=16, help="times the game's size it is rendered at (16)")
    options = parser.parse_args(given)
    out = options.out.resolve()
    (out / "passes").mkdir(parents=True, exist_ok=True)
    for name in ("crowd", "police"):
        if options.car in (None, name):
            render(name, out, options)


def render(name, out, options):
    police = police_script()
    cut, car, scale = police.cut, police.car, options.scale
    drawn = cut.render
    style = cut.STYLES["street"]
    paint = car.PAINT
    car.TONES, car.FOLD, car.OUTLINE = style.tones, style.fold, style.outside
    if name == "police":
        police.measures()
        paint = car.PAINT
    else:
        car.PAINT = "ffffff"
    bpy.ops.wm.read_factory_settings(use_empty=True)
    root = police.build() if name == "police" else car.build()
    scene = car.set_up(scale)
    marks = {}
    for part, colour in cut.IDENTITY.items():
        marks[part] = car.material(f"mark {part}", "000000", flat=True)
        glow = next(node for node in marks[part].node_tree.nodes if node.type == "EMISSION")
        glow.inputs["Color"].default_value = colour
    stem = "police_car" if name == "police" else "car"
    for view in car.VIEWS:
        if options.view and view not in options.view:
            continue
        seen = {}
        cut.render = once(drawn, seen)
        for design in options.only or DESIGNS:
            wheel = DESIGNS[design]
            (out / design).mkdir(exist_ok=True)
            turns = 1 if options.still or view in END_ON else wheel.steps
            for step in range(turns):
                fit(car, root, wheel, math.tau / max(wheel.spokes, 1) * step / wheel.steps)
                cut.shown(root, {cut.BODY, cut.TRIM, cut.WHEELS})
                car.aim(scene, root, view, scale)
                small, _large = cut.parts(car, paint, style, scene, root, marks, out / "passes", scale)
                cut.save(out / design / f"{stem}_{view}_wheels_{step}.png", *small["wheels"])
        print(f"{name}, {view}: done")


def once(drawn, seen):
    """The cut's renderer for one view. What is inside a tire changes the picture of the whole car and none of the
    others the cut is made from, so those are rendered for the first wheel and kept."""

    def render(scene, path, *rest, **more):
        if path.stem == "whole":
            return drawn(scene, path, *rest, **more)
        if path.stem not in seen:
            seen[path.stem] = drawn(scene, path, *rest, **more)
        return seen[path.stem].copy()

    return render


main()
