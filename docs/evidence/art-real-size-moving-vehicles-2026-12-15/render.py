"""Renders a modelled vehicle that drives at a size of its own, with everything that moves on it, for the clips.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python render.py -- --vehicle car --size 1.9 --out DIR

Each vehicle is built by its own script, run from its own folder, and nothing of it is copied. Every point of the
finished model is moved `--size` times as far from the spot it stands on, and each canvas grows with it; the camera, the
light, the steps of color and the width of the line stay what they are, so this is the picture the game would hold at
that size and no enlarged one. It is the way of `sized.py` in `how-big-the-vehicles-are-2026-12-14`, here with all eight
directions, every step of the wheels and every state of a door that the model's own script renders.

Under DIR:

- the crowd's car and the taxi: `<name>_<view>_body.png` (white, for the paint `clips.py` lays on it), `_trim.png`, and
  `_wheels_<step>.png`, in the crowd car's five views; the west is the east mirrored, as the game draws a crowd car.
  The taxi's sign is in its trim.
- the police car: `police_car_<direction>_body.png` and `_wheels_<step>.png` in all eight directions.
- the vans and the trucks: a folder for each state the model's own script renders (`shut` or `still`, a door open, a
  step of the wheels, a step of the sliding door), each with `<name>_<direction>.png` as that script writes it.
- `shadow/<name>_<direction>.png`, the long shadow pressed from the model at this size, and `report.json`: the shadow's
  canvas and anchor, and for each direction how many rows over the foot of the picture the ground under the vehicle's
  middle is (`middle`), and the empty rows under it.
"""

import argparse
import json
import math
import shutil
import sys
import types
from pathlib import Path

import bpy
from mathutils import Matrix

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
WHEELS = EVIDENCE / "busy-koala-wheels-with-spokes-2026-12-14" / "wheels.py"
TAXI = EVIDENCE / "busy-koala-blender-taxi-2026-12-14" / "taxi.py"
# Each van's script, and the states of it that are rendered (all that its `main()` renders when none is named).
VANS = {
    "unmarked_van": (EVIDENCE / "brisk-toad-blender-unmarked-van-2026-12-14" / "unmarked_van.py", []),
    "riot_van": (EVIDENCE / "brisk-toad-blender-riot-van-2026-12-14" / "riot_van.py", ["shut", "right", "left"]),
    "army_truck": (EVIDENCE / "brisk-toad-blender-army-truck-2026-12-14" / "army_truck.py", []),
    "fire_truck": (EVIDENCE / "brisk-toad-fire-truck-real-2026-12-14" / "fire_truck.py", []),
}
WAYS = ("east", "south-east", "south", "south-west", "west", "north-west", "north", "north-east")
LINE_OUT = 0.4  # how far the line round a vehicle reaches outside it (`STYLES["street"]` of `parts.py`)


def script(path, name, closing="main()\n"):
    """A script as a module, without the closing lines that run it."""
    module = types.ModuleType(name)
    module.__file__ = str(path)
    sys.modules[name] = module
    text = path.read_text(encoding="utf-8")
    assert text.endswith(closing), path.name
    exec(compile(text.removesuffix(closing), str(path), "exec"), module.__dict__)
    return module


def grown(build, size):
    """What builds the vehicle, its every point moved `size` times as far from the spot it stands on."""

    def made(*given, **named):
        root = build(*given, **named)
        for mesh in {part.data for part in root.children if part.type == "MESH"}:
            mesh.transform(Matrix.Scale(size, 4))
        return root

    return made


def canvas(view, size):
    """A view's canvas for a vehicle of that size. Its width stays even, so that its middle is between two pixels."""
    heading, wide, high, empty = view
    return heading, 2 * math.ceil(wide * size / 2), math.ceil((high - empty) * size) + empty, empty


def shadows(police, build, directions, out, raised=0.0):
    """The long shadow in each direction, pressed from this model by the script of the crowd's shadows, and where the
    ground under the vehicle's middle is. `directions` maps a direction to a view and whether it is mirrored, or is
    None for the press's own eight; `raised` is how far `build` lifts the model back onto the ground."""
    car = police.car
    long = police.script(police.SHADOWS, "shadows")
    press = long.without_its_last_line(long.WALKER / "shadow.py", "shadow")
    if directions:
        press.DIRECTIONS = directions
    up = raised * math.cos(math.radians(car.PITCH))
    middle = {}

    def lowest(root, pitch):
        row = car.lowest_row(root, pitch) + up
        middle[round(math.degrees(root.rotation_euler.z))] = round(LINE_OUT - row, 2)
        return row

    model = types.SimpleNamespace(build=build, VIEWS=car.VIEWS, PITCH=car.PITCH, lowest_row=lowest)
    shapes = long.car_shadows(press, model, long.LENGTH)
    report = long.render_all(press, {f"police_{name}": shape for name, shape in shapes.items()}, out)
    report["middle"] = {way: middle[round(car.VIEWS[view][0])] for way, (view, _) in press.DIRECTIONS.items()}
    report["empty rows"] = {way: car.VIEWS[view][3] for way, (view, _) in press.DIRECTIONS.items()}
    return report


# ------------------------------------------------------------------ the crowd's car, the police car ---


def larger(plain, size):
    """What gives a car of `wheels.py`, its canvases and its every point `size` times as large."""

    def model(which):
        police, build, half = plain(which)
        police.car.VIEWS = {way: canvas(view, size) for way, view in police.car.VIEWS.items()}
        return police, grown(build, size), half * size

    return model


def with_spokes(name, options):
    """The crowd's car or the police car, with the crowd's wheels in their three steps and the arches closed, as
    `wheels.py` makes them."""
    wheels = script(WHEELS, "wheels", "options = arguments()\nmain()\n")
    wheels.options = types.SimpleNamespace(out=options.out)
    model = wheels.model = larger(wheels.model, options.size)
    police, root, rendered, _moved = wheels.stage(name, True, options.scale)
    muted = wheels.DESIGNS["muted"]
    for view in police.car.VIEWS:
        small = rendered(view, muted, 0.0)
        steps = 1 if wheels.from_an_end(root) else muted.steps
        turned = [small] + [rendered(view, muted, muted.repeat() * n / muted.steps) for n in range(1, steps)]
        if name == "car":
            police.cut.save(options.out / f"car_{view}_body.png", *small["body"])
            police.cut.save(options.out / f"car_{view}_trim.png", *small["trim"])
        else:
            police.cut.save(options.out / f"{name}_{view}_body.png", *police.one_body(small))
        for n, parts in enumerate(turned):
            police.cut.save(options.out / f"{name}_{view}_wheels_{n}.png", *parts["wheels"])
        print(f"{name} {view}: {steps} steps")
    eight = None if name == "car" else {way: (way, False) for way in WAYS}
    on_the_ground(police, wheels, model(name), name, eight, options)


def on_the_ground(police, wheels, made, name, directions, options):
    """The long shadow of a car whose arches are closed: closing them takes its tires lower in the model, so it is
    stood back on the ground first, as `sized.py` does."""
    _police, build, half = made
    raised = 0.0

    def stood():
        nonlocal raised
        root = build()
        before = wheels.spots(root)[0]
        wheels.close(police.car, root, half)
        after = wheels.spots(root)[0]
        raised = (before.up - before.radius) - (after.up - after.radius)
        root.location.z = raised
        return root

    bpy.ops.wm.read_factory_settings(use_empty=True)
    wheels.held(police.car, build())
    bpy.ops.wm.read_factory_settings(use_empty=True)
    stood()
    report = shadows(police, stood, directions, options.out / "shadow", raised)
    for way in report["middle"]:
        (options.out / "shadow" / f"police_car_{way}.png").replace(options.out / "shadow" / f"{name}_{way}.png")
    (options.out / "report.json").write_text(json.dumps({"shadow": report}, indent=1) + "\n", encoding="utf-8")


# ---------------------------------------------------------------------------------------- the taxi ---


def taxi(options):
    """The taxi as `taxi.py` dresses it, its sign the one that dims like the rest (`plain`)."""
    module = script(TAXI, "taxi")
    wheels, size, plain = module.wheels, options.size, module.Taxi.model

    def model(self, which):
        police, build, half = plain(self, which)
        police.car.VIEWS = {view: canvas(shown, size) for view, shown in police.car.VIEWS.items()}
        return police, grown(build, size), half * size

    module.Taxi.model = model
    made = module.Taxi(options.out, options.scale, module.KINDS["plain"])
    muted = module.MUTED
    for view in module.VIEWS:
        small = made.rendered(view, muted)
        steps = 1 if wheels.from_an_end(made.root) else muted.steps
        made.cut.save(options.out / f"taxi_{view}_body.png", *small["body"])
        made.cut.save(options.out / f"taxi_{view}_trim.png", *small["trim"])
        made.cut.save(options.out / f"taxi_{view}_wheels_0.png", *small["wheels"])
        for n in range(1, steps):
            turned = made.rendered(view, muted, muted.repeat() * n / muted.steps)
            made.cut.save(options.out / f"taxi_{view}_wheels_{n}.png", *turned["wheels"])
        print(f"taxi {view}: {steps} steps")
    car, police = made.car, made.police

    def build():
        root = car.build()
        module.Dress(car, root, **made.dress)
        return root

    police.car.VIEWS = {view: police.car.VIEWS[view] for view in module.VIEWS}
    on_the_ground(police, wheels, (police, grown(build, size), car.HALF_WIDTH * size), "taxi", None, options)


# ------------------------------------------------------------------------------ the vans and the trucks ---


def vans(name, options):
    """A van or a truck rendered by its own script's `main()`, every state it renders, each grown. The long shadow is
    pressed once, from the first state, since a door or a step of the wheels changes it by a few pixels at most."""
    path, states = VANS[name]
    module = script(path, name)
    van, size = sys.modules["van"], options.size
    plain, first = van.render, {}

    def render(label, made, canvases, kept):
        canvases = {way: canvas(view, size) for way, view in canvases.items()}
        build = grown(made, size)
        ways = {way: (way, False) for way in canvases}

        def long_shadows(out):
            if not first:
                first["report"] = shadows(van.police, build, ways, out)
                first["folder"] = out
                return first["report"]
            for way in canvases:
                shutil.copy(first["folder"] / f"{label}_{way}.png", out / f"police_car_{way}.png")
            return first["report"]

        van.police.long_shadows = long_shadows
        plain(label, build, canvases, kept)
        print(f"{name} {Path(kept.out).name}: done")

    van.render = render
    given = ["--out", str(options.out / ("shut" if name == "fire_truck" else "")), "--scale", str(options.scale)]
    for state in states:
        given += ["--only", state]
    sys.argv = [sys.argv[0], "--", *given]
    module.main()
    (options.out / "report.json").write_text(
        json.dumps({"shadow": first["report"]}, indent=1) + "\n", encoding="utf-8"
    )
    shutil.copytree(first["folder"], options.out / "shadow", dirs_exist_ok=True)


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="render.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--vehicle", required=True, choices=["car", "police_car", "taxi", *VANS], help="which")
    parser.add_argument("--size", type=float, default=1.9, help="times the size it has today (1.9)")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--scale", type=int, default=16, help="times the game's size it is rendered at (16)")
    options = parser.parse_args(given)
    options.out = options.out.resolve()
    for folder in ("passes", "shadow"):
        (options.out / folder).mkdir(parents=True, exist_ok=True)
    if options.vehicle in VANS:
        vans(options.vehicle, options)
    elif options.vehicle == "taxi":
        taxi(options)
    else:
        with_spokes(options.vehicle, options)


main()
