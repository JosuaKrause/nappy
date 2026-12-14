"""Puts wheels with spokes on the modelled cars and renders the pictures of the wheels, still and turning.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python wheels.py -- --out DIR

Under DIR there is a folder for each wheel in `DESIGNS`, and in it, at the game's size, `car_<view>_wheels_<step>.png`
for the crowd's car and `police_car_<direction>_wheels_<step>.png` for the police car. Step 0 is the wheel held still.
The other steps turn it on, each by an equal share of the angle after which its spokes look the same again. The body and
the trim come out of the same cut, and are compared with the pictures the cars have: `report.json` says how
far they are off, which is nothing, since a wheel's outline stays what it is.

The cars, the camera, the lines and the cut into parts are the scripts of the crowd's car (rosy-dolphin,
tiny-badger) and of the police car (brisk-toad), run from their own folders and not copied.
"""

import argparse
import json
import math
import sys
import types
from dataclasses import dataclass
from pathlib import Path

import bpy
import numpy as np
from bpy_extras.object_utils import world_to_camera_view
from mathutils import Vector

EVIDENCE = Path(__file__).resolve().parent.parent
POLICE = EVIDENCE / "brisk-toad-blender-police-car-2026-12-14" / "police_car.py"
INSTALLED = EVIDENCE.parent.parent / "art" / "illustrated" / "svg-transfer" / "crowd"


@dataclass(frozen=True)
class Wheel:
    """What is inside the tire. Lengths are in the game's pixels, the tire's own radius being 4.8."""

    inside: float  # the radius of the hole in the tire
    cap: float  # the radius of the hub in the middle
    ring: float = 0.0  # how broad the rim round the spokes is
    spokes: int = 0
    root: float = 0.0  # a spoke's width at the hub, and at the rim
    tip: float = 0.0
    split: float = 0.0  # for a spoke that is two arms, how far each stands off its middle, in degrees
    metal: str = "9da1a9"
    rim: str = "6f6d77"
    gap: str = "131117"
    steps: int = 1

    def repeat(self):
        """The angle after which the wheel looks the same again."""
        return math.tau / self.spokes if self.spokes else math.tau


DESIGNS = {
    # Today's, which is the hub of `car.py`: a flat disc of half the tire's radius.
    "plain": Wheel(inside=0.0, cap=2.4),
    "five": Wheel(3.6, 0.9, 0.5, 5, 1.0, 1.3, steps=6),
    "double": Wheel(3.6, 0.9, 0.5, 5, 0.7, 0.6, split=13.0),
    "ten": Wheel(3.6, 0.9, 0.5, 10, 0.5, 0.7, steps=3),
    "steel": Wheel(3.6, 1.4, 0.6, rim="8d9299"),
}

# Where the first spoke points while a wheel is held still, in degrees from straight on along the car, for the (rear,
# front) wheel: upright from the side. In the diagonals they are the angles, of twelve tried on the crowd's car, at
# which the five spokes stand out most from the gaps between them; the two wheels of a car differ, as a real car's do.
HELD = {"side": (90.0, 90.0), "toward": (54.0, 36.0), "away": (72.0, 54.0)}


def police_script():
    """`police_car.py` as a module, which brings the crowd car's scripts with it, with nothing done to them yet."""
    module = types.ModuleType("police_car")
    module.__file__ = str(POLICE)
    sys.modules["police_car"] = module
    exec(compile(POLICE.read_text(encoding="utf-8").removesuffix("main()\n"), str(POLICE), "exec"), module.__dict__)
    return module


def facing(root):
    """Which way the car is seen: from the side, an end alone, or a corner coming toward one or going away."""
    along, up = math.cos(root.rotation_euler.z), math.sin(root.rotation_euler.z)
    if abs(along) < 0.1:
        return "end"
    return "side" if abs(up) < 0.1 else "away" if up > 0.0 else "toward"


def on_a_pixel(car, scene, root, x, face, scale):
    """From the side, how far along the car a wheel's inside moves so that an upright spoke fills one column of pixels.

    The crowd car's wheels need a tenth of a pixel. The police car's axles stand between two columns, so its need half
    a pixel, which goes toward the middle of the car.
    """
    if facing(root) != "side":
        return 0.0
    bpy.context.view_layer.update()
    seen = world_to_camera_view(scene, scene.camera, root.matrix_world @ Vector((x, face, car.WHEEL)))
    column = round(seen.x * scene.render.resolution_x / scale, 3)
    moves = [math.floor(column) + half - column for half in (-0.5, 0.5, 1.5)]
    ways = [move * math.copysign(1.0, math.cos(root.rotation_euler.z)) for move in moves]
    return min(ways, key=lambda move: (round(abs(move), 2), abs(x + move)))


def fit(car, scene, root, wheel, turned, scale):
    """Puts the wheel's inside on every wheel of the car, in place of its hub, rolled `turned` radians forward."""
    for old in [thing for thing in root.children if thing.name.startswith("hub")]:
        bpy.data.objects.remove(old)
    metal, rim, gap = (car.material(f"wheel {n}", getattr(wheel, n), flat=True) for n in ("metal", "rim", "gap"))
    hub = car.material("hub", car.HUB, flat=True)
    held = HELD.get(facing(root), HELD["side"])

    for x, start in zip(car.AXLES, (held[1], held[0]), strict=True):
        for side in (-1.0, 1.0):
            face = side * (car.HALF_WIDTH + 1.2)
            if not wheel.inside:
                car.disc("hub", x, face, face + side * 0.1, car.WHEEL, wheel.cap, hub, root, lined=False)
                continue
            middle = x + on_a_pixel(car, scene, root, x, face, scale)

            def flat(name, points, faces, stuff, out, middle=middle, face=face, side=side):
                """A flat piece in the plane of the wheel, `out` proud of the tire: no more than today's hub, so that
                a wheel seen from the front stays as broad as it is."""
                points = [(middle + along, face + side * out, car.WHEEL + up) for along, up in points]
                car.add(f"hub.{name}", points, faces, stuff, root, lined=False)

            def circle(radius, count=48):
                return [
                    (radius * math.cos(math.tau * n / count), radius * math.sin(math.tau * n / count))
                    for n in range(count)
                ]

            flat("gap", circle(wheel.inside), [tuple(range(48))], gap, 0.03)
            if wheel.ring:
                faces = [(n, (n + 1) % 48, 48 + (n + 1) % 48, 48 + n) for n in range(48)]
                flat("rim", circle(wheel.inside) + circle(wheel.inside - wheel.ring), faces, rim, 0.05)
            reach = wheel.inside - wheel.ring * 0.5
            for n in range(wheel.spokes):
                for off in (-wheel.split, wheel.split) if wheel.split else (0.0,):
                    # Seen with the car's nose to the right, a wheel that rolls forward turns clockwise.
                    angle = math.radians(start + off) + n * wheel.repeat() - turned
                    c, s = math.cos(angle), math.sin(angle)
                    arm = [(0.0, -wheel.root), (reach, -wheel.tip), (reach, wheel.tip), (0.0, wheel.root)]
                    points = [(far * c - w * s / 2, far * s + w * c / 2) for far, w in arm]
                    flat("spoke", points, [(0, 1, 2, 3)], metal, 0.07)
            flat("cap", circle(wheel.cap), [tuple(range(48))], metal, 0.1)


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


def apart(cut, part, path):
    """How far a part as cut here is from a picture on disk, in 255ths, each color weighted by its alpha."""
    colour, alpha = part
    theirs = cut.load(path)
    ours = np.dstack([np.where(alpha[..., None] > 0.0, colour, 0.0), alpha])
    for picture in (ours, theirs):
        picture[..., :3] *= picture[..., 3:]
    return round(float(np.abs(ours - theirs).max()) * 255.0, 1)


def render(name, out, options):
    """One car's wheels in every design, view and step."""
    police = police_script()
    cut, car, scale = police.cut, police.car, options.scale
    drawn, style, paint = cut.render, cut.STYLES["street"], car.PAINT
    car.TONES, car.FOLD, car.OUTLINE = style.tones, style.fold, style.outside
    if name == "police_car":
        police.measures()
        paint = car.PAINT
    else:
        car.PAINT = "ffffff"
    bpy.ops.wm.read_factory_settings(use_empty=True)
    root = police.build() if name == "police_car" else car.build()
    scene = car.set_up(scale)
    marks = {}
    for part, colour in cut.IDENTITY.items():
        marks[part] = car.material(f"mark {part}", "000000", flat=True)
        glow = next(node for node in marks[part].node_tree.nodes if node.type == "EMISSION")
        glow.inputs["Color"].default_value = colour
    off = {}
    for view in options.view or car.VIEWS:
        cut.render = once(drawn, {})
        for design in options.only or DESIGNS:
            wheel = DESIGNS[design]
            (out / design).mkdir(exist_ok=True)
            for step in range(wheel.steps):
                cut.shown(root, {cut.BODY, cut.TRIM, cut.WHEELS})
                car.aim(scene, root, view, scale)
                # From the front and from behind nothing of a wheel's inside is seen, nor of its turning.
                if step and facing(root) == "end":
                    break
                fit(car, scene, root, wheel, wheel.repeat() * step / wheel.steps, scale)
                small, _large = cut.parts(car, paint, style, scene, root, marks, out / "passes", scale)
                cut.save(out / design / f"{name}_{view}_wheels_{step}.png", *small["wheels"])
                if name == "car":
                    parts = [("body", small["body"]), ("trim", small["trim"])]
                    parts += [("wheels", small["wheels"])] if design == "plain" else []
                    for part, made in parts:
                        far = apart(cut, made, INSTALLED / f"car_{view}_{part}.png")
                        off[f"{view} {part}"] = max(off.get(f"{view} {part}", 0.0), far)
        print(f"{name}, {view}: done")
    cut.render = drawn
    return {"axle": car.AXLES[0], "tire": car.WHEEL} | ({"furthest from the installed, of 255": off} if off else {})


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="wheels.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--car", choices=["car", "police_car"], help="one of the two cars (both)")
    parser.add_argument("--only", action="append", choices=list(DESIGNS), help="one wheel (repeatable)")
    parser.add_argument("--view", action="append", help="one view or direction of --car (repeatable)")
    parser.add_argument("--scale", type=int, default=16, help="times the game's size it is rendered at (16)")
    options = parser.parse_args(given)
    out = options.out.resolve()
    (out / "passes").mkdir(parents=True, exist_ok=True)
    report = {"steps": {name: wheel.steps for name, wheel in DESIGNS.items()}}
    report["spokes"] = {name: wheel.spokes for name, wheel in DESIGNS.items()}
    for name in (options.car,) if options.car else ("car", "police_car"):
        report[name] = render(name, out, options)
    (out / "report.json").write_text(json.dumps(report, indent=1) + "\n", encoding="utf-8")


main()
