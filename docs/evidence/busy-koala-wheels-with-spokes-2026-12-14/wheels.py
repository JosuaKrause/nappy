"""Puts wheels with spokes on the modelled cars, closes the gap over them, and renders both.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python wheels.py -- --out DIR

Under DIR there is a folder for each wheel in `DESIGNS`. In it, at the game's size, are `car_<view>_wheels_<step>.png`,
`car_<view>_body.png` and `car_<view>_trim.png` for the crowd's car, and `police_car_<direction>_wheels_<step>.png` and
`police_car_<direction>_body.png` for the police car. Step 0 is the wheel as it starts, and each step after it is the
wheel rolled on by an equal share of the angle after which its spokes look the same again.

The delivery van and the fire truck are tried as well, in two directions, each as one whole picture: `today` with the
wheels and arches they have, and `muted`.

The cars, the camera, the lines and the cut into parts are the scripts of the crowd's car (rosy-dolphin, tiny-badger),
the police car, the van and the fire truck (brisk-toad), run from their own folders and not copied. `report.json` says
how far a car whose arches are left alone is from the pictures in the game, and what was moved on the others.
"""

import argparse
import json
import math
import sys
import types
from collections import namedtuple
from dataclasses import dataclass
from pathlib import Path

import bpy
import numpy as np
from bpy_extras.object_utils import world_to_camera_view
from mathutils import Vector

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
POLICE = EVIDENCE / "brisk-toad-blender-police-car-2026-12-14" / "police_car.py"
VAN = EVIDENCE / "brisk-toad-blender-delivery-van-2026-12-14" / "delivery_van.py"
TRUCK = EVIDENCE / "brisk-toad-blender-fire-truck-2026-12-14" / "fire_truck.py"
INSTALLED = EVIDENCE.parent.parent / "art" / "illustrated" / "svg-transfer" / "crowd"
TRIED = ("east", "south-west")


@dataclass(frozen=True)
class Wheel:
    """What is inside the tire. Lengths are in the game's pixels on the crowd car's tire, whose radius is 4.8; a larger
    tire has them in proportion."""

    metal: str  # the spokes and the hub
    rim: str
    gap: str = "131117"
    inside: float = 3.6  # the radius of the hole in the tire
    cap: float = 0.9  # the radius of the hub in the middle
    ring: float = 0.5  # how broad the rim round the spokes is
    spokes: int = 5
    root: float = 1.0  # a spoke's width at the hub, and at the rim
    tip: float = 1.3
    steps: int = 1
    closed: bool = True  # whether the arch comes down to the tire

    def repeat(self):
        """The angle after which the wheel looks the same again."""
        return math.tau / self.spokes


DESIGNS = {
    # As the player saw it, on the car as it is in the game.
    "bright": Wheel("9da1a9", "6f6d77", closed=False),
    "muted": Wheel("73767e", "4f4d56", steps=3),
    "fainter": Wheel("53555d", "3e3c44"),
}
# Where the first spoke of the (front, rear) wheel points at step 0, in degrees from straight on along the car. From the
# side the picture with a spoke upright is the crispest of the three, so the two wheels of a side come to it in turn.
START = (78.0, 90.0)

# The closed arch. The tire's face stands this far out of the body's side, and the arch this far over the tire.
PROUD, CLEAR = 0.15, 0.1

Spot = namedtuple("Spot", "x side face up radius")


def script(path, name):
    """A Blender script as a module, without its closing call of its own `main()`."""
    module = types.ModuleType(name)
    module.__file__ = str(path)
    sys.modules[name] = module
    exec(compile(path.read_text(encoding="utf-8").removesuffix("main()\n"), str(path), "exec"), module.__dict__)
    return module


def model(name):
    """A car's scripts, with its measures set: the police car's module, what builds the car, half the body's width."""
    sys.modules.pop("van", None)
    if name in ("car", "police_car"):
        police = script(POLICE, "police_car")
        if name == "police_car":
            police.measures()
            return police, police.build, police.car.HALF_WIDTH
        police.car.PAINT = "ffffff"
        return police, police.car.build, police.car.HALF_WIDTH
    made = script(VAN if name == "delivery_van" else TRUCK, name)
    police = made.van.police
    police.car.VIEWS = made.CANVASES
    return police, made.build, made.DELIVERY.half if name == "delivery_van" else made.HALF


def pieces(root, *names):
    return [thing for thing in root.children if thing.name.split(".")[0] in names]


def spots(root):
    """Where the wheels are, read off their tires."""
    found = []
    for tire in pieces(root, "wheel"):
        (x0, x1), (y0, y1), (z0, z1) = (
            (min(axis), max(axis)) for axis in zip(*(v.co for v in tire.data.vertices), strict=True)
        )
        face = max(y0, y1, key=abs)
        found.append(Spot((x0 + x1) / 2, math.copysign(1.0, face), face, (z0 + z1) / 2, (x1 - x0) / 2))
    return found


def close(car, root, half):
    """Closes the gap over the wheels: from the camera the tire's own top, a strip as broad as the tire stood out of
    the body, showed over its face, and over that the clearance of the arch.

    The tires go in until they are all but flush with the body's side, and down by what keeps them where they were in
    the picture seen from the side; the arch comes down with them and closes to the tire. The body stays where it is,
    so it stands that much higher on its wheels.
    """
    before = spots(root)
    inset = abs(before[0].face) - (half + PROUD)
    drop = inset * math.tan(math.radians(car.PITCH))
    for thing in pieces(root, "wheel", "hub"):
        side = math.copysign(1.0, sum(v.co.y for v in thing.data.vertices))
        for vertex in thing.data.vertices:
            vertex.co.y -= side * inset
            vertex.co.z -= drop
    for thing in pieces(root, "arch", "well"):
        for vertex in thing.data.vertices:
            near = min(before, key=lambda spot, at=vertex.co.x: abs(spot.x - at))
            along, up = vertex.co.x - near.x, vertex.co.z - near.up
            share = (near.radius + CLEAR) / math.hypot(along, up) if math.hypot(along, up) > 1.0 else 1.0
            vertex.co.x, vertex.co.z = near.x + along * share, near.up + up * share - drop
    return {"the tires go in by": round(inset, 2), "and down by": round(drop, 2)}


def held(car, root):
    """Keeps the camera of every view where it stands for the car as it is now, whatever is moved on it afterwards."""
    rows, pitch = {}, math.radians(car.PITCH)
    for heading, *_canvas in car.VIEWS.values():
        root.rotation_euler = (0.0, 0.0, math.radians(heading))
        rows[round(heading)] = car.lowest_row(root, pitch)
    car.lowest_row = lambda thing, _pitch: rows[round(math.degrees(thing.rotation_euler.z))]


def from_an_end(root):
    return abs(math.cos(root.rotation_euler.z)) < 0.1


def on_a_pixel(scene, root, spot, scale):
    """From the side, how far along the car a wheel's inside moves so that an upright spoke fills one column of pixels.

    The crowd car's wheels need a tenth of a pixel. The police car's axles stand between two columns, so its need half
    a pixel, which goes toward the middle of the car.
    """
    if abs(math.sin(root.rotation_euler.z)) > 0.1:
        return 0.0
    bpy.context.view_layer.update()
    seen = world_to_camera_view(scene, scene.camera, root.matrix_world @ Vector((spot.x, spot.face, spot.up)))
    column = round(seen.x * scene.render.resolution_x / scale, 3)
    moves = [math.floor(column) + middle - column for middle in (-0.5, 0.5, 1.5)]
    ways = [move * math.copysign(1.0, math.cos(root.rotation_euler.z)) for move in moves]
    return min(ways, key=lambda move: (round(abs(move), 2), abs(spot.x + move)))


def fit(car, scene, root, wheel, turned, scale):
    """Puts the wheel's inside on every wheel of the car, in place of its hub, rolled `turned` radians forward."""
    for old in pieces(root, "hub"):
        bpy.data.objects.remove(old)
    metal, rim, gap = (car.material(f"wheel {n}", getattr(wheel, n), flat=True) for n in ("metal", "rim", "gap"))
    for spot in spots(root):
        size = spot.radius / 4.8
        middle = spot.x + on_a_pixel(scene, root, spot, scale)

        def flat(name, points, faces, stuff, out, middle=middle, spot=spot, size=size):
            """A flat piece in the plane of the wheel, `out` proud of the tire: no more than today's hub, so that a
            wheel seen from the front stays as broad as it is."""
            points = [(middle + a * size, spot.face + spot.side * out, spot.up + b * size) for a, b in points]
            car.add(f"hub.{name}", points, faces, stuff, root, lined=False)

        def circle(radius):
            around = [math.tau * n / 48 for n in range(48)]
            return [(radius * math.cos(a), radius * math.sin(a)) for a in around]

        flat("gap", circle(wheel.inside), [tuple(range(48))], gap, 0.03)
        faces = [(n, (n + 1) % 48, 48 + (n + 1) % 48, 48 + n) for n in range(48)]
        flat("rim", circle(wheel.inside) + circle(wheel.inside - wheel.ring), faces, rim, 0.05)
        reach = wheel.inside - wheel.ring * 0.5
        for n in range(wheel.spokes):
            # Seen with the car's nose to the right, a wheel that rolls forward turns clockwise.
            angle = math.radians(START[spot.x < 0.0]) + n * wheel.repeat() - turned
            c, s = math.cos(angle), math.sin(angle)
            arm = [(0.0, -wheel.root), (reach, -wheel.tip), (reach, wheel.tip), (0.0, wheel.root)]
            flat("spoke", [(a * c - w * s / 2, a * s + w * c / 2) for a, w in arm], [(0, 1, 2, 3)], metal, 0.07)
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


def stage(name, closed, scale):
    """The car built in an empty scene, its arches closed or left, with the materials the cut tells its parts by."""
    police, build, half = model(name)
    cut, car = police.cut, police.car
    style = cut.STYLES["street"]
    car.TONES, car.FOLD, car.OUTLINE = style.tones, style.fold, style.outside
    bpy.ops.wm.read_factory_settings(use_empty=True)
    root = build()
    scene = car.set_up(scale)
    cut.shown(root, {cut.BODY, cut.TRIM, cut.WHEELS})
    held(car, root)
    moved = close(car, root, half) if closed else {}
    marks = {}
    for part, colour in cut.IDENTITY.items():
        marks[part] = car.material(f"mark {part}", "000000", flat=True)
        glow = next(node for node in marks[part].node_tree.nodes if node.type == "EMISSION")
        glow.inputs["Color"].default_value = colour

    def rendered(view, wheel=None, turned=0.0):
        cut.shown(root, {cut.BODY, cut.TRIM, cut.WHEELS})
        car.aim(scene, root, view, scale)
        if wheel:
            fit(car, scene, root, wheel, turned, scale)
        return cut.parts(car, car.PAINT, style, scene, root, marks, options.out / "passes", scale)[0]

    return police, root, rendered, moved


def render(name, closed):
    """One car's body and its wheels, in the designs that have the arch closed or those that have it open."""
    police, root, rendered, moved = stage(name, closed, options.scale)
    cut, off = police.cut, {}
    drawn = cut.render
    for view in options.view or police.car.VIEWS:
        cut.render = once(drawn, {})
        for design, wheel in DESIGNS.items():
            if wheel.closed != closed:
                continue
            folder = options.out / design
            folder.mkdir(exist_ok=True)
            for step in range(wheel.steps):
                # From the front and from behind nothing of a wheel's inside is seen, nor of its turning.
                if step and from_an_end(root):
                    break
                small = rendered(view, wheel, wheel.repeat() * step / wheel.steps)
                cut.save(folder / f"{name}_{view}_wheels_{step}.png", *small["wheels"])
                if step:
                    continue
                if name == "police_car":
                    cut.save(folder / f"{name}_{view}_body.png", *police.one_body(small))
                    continue
                for part in ("body", "trim"):
                    cut.save(folder / f"{name}_{view}_{part}.png", *small[part])
                    if not closed:
                        off[f"{view} {part}"] = apart(cut, small[part], INSTALLED / f"car_{view}_{part}.png")
        print(f"{name}, {view}, {'closed' if closed else 'open'}: done")
    cut.render = drawn
    return moved | ({"furthest from the installed, of 255": off} if off else {})


def try_on(name):
    """The whole picture of a vehicle with the wheels it has and with the muted ones."""
    moved = {}
    (options.out / "tried").mkdir(exist_ok=True)
    for word, wheel in (("today", None), ("muted", DESIGNS["muted"])):
        police, _root, rendered, moved = stage(name, wheel is not None, options.scale)
        for view in TRIED:
            small = rendered(view, wheel)
            whole = police.one_body({"body": police.one_body(small), "trim": small["wheels"]})
            police.cut.save(options.out / "tried" / f"{name}_{view}_{word}.png", *whole)
        print(f"{name}, {word}: done")
    return moved


def arguments():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="wheels.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    cars = ("car", "police_car", "delivery_van", "fire_truck")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--car", action="append", choices=cars, help="one of the cars (repeatable; all four)")
    parser.add_argument("--view", action="append", help="one view or direction of --car (repeatable)")
    parser.add_argument("--scale", type=int, default=16, help="times the game's size it is rendered at (16)")
    made = parser.parse_args(given)
    made.car, made.out = made.car or cars, made.out.resolve()
    return made


def main():
    (options.out / "passes").mkdir(parents=True, exist_ok=True)
    report = {"steps": {name: wheel.steps for name, wheel in DESIGNS.items()}}
    for name in options.car:
        report[name] = render(name, False) | render(name, True) if name.endswith("car") else try_on(name)
    (options.out / "report.json").write_text(json.dumps(report, indent=1) + "\n", encoding="utf-8")


options = arguments()
main()
