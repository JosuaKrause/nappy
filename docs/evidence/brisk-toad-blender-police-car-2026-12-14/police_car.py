"""Models the police car in Blender and renders it in the game's eight directions, body and wheels apart.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python police_car.py -- --out DIR

It is the crowd's car with a police car's measures, paint, stripe and light bar. The body, the cabin,
the wheels, the camera, the light and the lines are `car.py` of the trial (rosy-dolphin), run from its own
folder, and the cutting into parts is `parts.py` of the crowd's car (tiny-badger); nothing of them is copied here.

For each direction it writes `police_car_<direction>.png`, the body with everything on it, and
`police_car_<direction>_wheels.png`, at the game's size, and the same at `--scale` times it into `large/`. The
wheels of the two directions in `TURNING` are also written with a spoke across the hub, at `PHASES` steps of half a
turn, into `turning/`. The long shadow of each direction goes into `shadow/`, pressed from this model by
`shadows.py` of the crowd's shadows (coral-hedgehog). `report.json` says each canvas.
"""

import argparse
import json
import math
import sys
import types
from pathlib import Path

import bpy
import numpy as np

EVIDENCE = Path(__file__).resolve().parent.parent
PARTS = EVIDENCE / "tiny-badger-blender-car-parts-2026-12-13" / "parts.py"
SHADOWS = EVIDENCE / "coral-hedgehog-long-shadows-2026-12-14" / "shadows.py"


def script(path, name):
    """A Blender script as a module, without its closing call of its own `main()`."""
    module = types.ModuleType(name)
    module.__file__ = str(path)
    sys.modules[name] = module
    exec(compile(path.read_text(encoding="utf-8").removesuffix("main()\n"), str(path), "exec"), module.__dict__)
    return module


cut = script(PARTS, "parts")
car = cut.trial_model(cut.TRIAL)
# The views the shadows' script turns a car to.
VIEWS = car.VIEWS

# Direction: (heading in degrees, canvas width, canvas height, empty rows under the drawing). The empty rows are the
# game's own for this car (`EventPictures.POLICE_CAR_CANVAS_BOTTOM_MARGIN`), and so are the canvases, but for the side's:
# today's is 46 by 26, and a car seen from above needs four rows more.
SIDE, ASLANT, END = (46, 30, 0), (52, 42, 2), (30, 46, 2)
DIRECTIONS = {
    "east": (0.0, *SIDE),
    "south-east": (-45.0, *ASLANT),
    "south": (-90.0, *END),
    "south-west": (-135.0, *ASLANT),
    "west": (180.0, *SIDE),
    "north-west": (135.0, *ASLANT),
    "north": (90.0, *END),
    "north-east": (45.0, *ASLANT),
}
TURNING, PHASES = ("east", "south-west"), 8

# Today's car is 42 long and stands on axles 11 either side of its middle; the crowd's is 45 long. Between the two
# wheel arches of a side there are `DOOR` either way of the middle.
LENGTH, AXLE, DOOR = 42.0, 11.0, 5.6

# Today's colors, from `art/events/police_car*.svg`.
PAINT, NAVY, BAR, BLUE, RED, SILL = "d8dde4", "3a4a66", "3a3f4a", "4a7fc4", "c4503c", "221f28"


def measures():
    """Gives the crowd car's script this car's measures and paint."""
    share = LENGTH / (car.NOSE - car.TAIL)
    car.NOSE, car.TAIL = LENGTH / 2.0, -LENGTH / 2.0
    car.AXLES = (AXLE, -AXLE)
    for name in ("CABIN_FOOT", "CABIN_TOP"):
        front, rear, half = getattr(car, name)
        setattr(car, name, (front * share, rear * share, half))
    # The stripe from lamp to lamp is the crowd car's own, in blue; the bumpers are black.
    car.PAINT, car.STRIP, car.CHROME = PAINT, BLUE, SILL
    car.VIEWS = DIRECTIONS


def build():
    """The crowd's car, and on it what makes it a police car. The car's right side is at negative y."""
    root = car.build()
    navy, sill = car.material("navy", NAVY, flat=True), car.material("sill", SILL, flat=True)
    base, blue, red = car.material("bar", BAR), car.material("blue", BLUE), car.material("red", RED)
    side = car.HALF_WIDTH
    for out in (-1.0, 1.0):
        near, far = sorted((out * (side - 0.4), out * (side + 0.14)))
        car.box("door_panel", (-DOOR, near, 4.3), (DOOR, far, 6.8), navy, root, lined=False)
        near, far = sorted((out * (side - 1.5), out * (side - 0.1)))
        car.box("sill", (-DOOR, near, car.SILL - 0.1), (DOOR, far, 4.2), sill, root, lined=False)
    # The bar lies across the roof, over the front seats: blue on the right, red on the left.
    roof, front, rear, half = car.ROOF, 3.4, -3.2, 7.6
    car.box("bar", (rear, -half, roof), (front, half, roof + 0.9), base, root)
    car.box("blue", (rear + 0.2, 0.2 - half, roof + 0.9), (front - 0.2, -0.6, roof + 2.8), blue, root)
    car.box("red", (rear + 0.2, 0.6, roof + 0.9), (front - 0.2, half - 0.2, roof + 2.8), red, root)
    return root


def spokes(root, turned):
    """A light spoke across every hub, the wheel having rolled `turned` radians forward."""
    for old in [thing for thing in root.children if thing.name.startswith("hub.spoke")]:
        bpy.data.objects.remove(old)
    steel = bpy.data.materials.get("steel") or car.material("steel", "a9adb5", flat=True)
    long, wide = car.WHEEL * 0.62, 0.62
    for x in car.AXLES:
        for side in (-1.0, 1.0):
            y = side * (car.HALF_WIDTH + 1.45)
            rim = []
            for along, across in ((-long, -wide), (long, -wide), (long, wide), (-long, wide)):
                dx = along * math.cos(turned) + across * math.sin(turned)
                dz = across * math.cos(turned) - along * math.sin(turned)
                rim.append((x + dx, y, car.WHEEL + dz))
            car.add("hub.spoke", rim, [(0, 1, 2, 3)], steel, root, lined=False)


def one_body(made):
    """The paint and what is fixed on it as one picture, since this car has one paint."""
    (under, under_alpha), (over, over_alpha) = made["body"], made["trim"]
    alpha = over_alpha + under_alpha * (1.0 - over_alpha)
    colour = over * over_alpha[..., None] + under * (under_alpha * (1.0 - over_alpha))[..., None]
    return np.divide(colour, alpha[..., None], out=np.zeros_like(colour), where=alpha[..., None] > 1e-9), alpha


def long_shadows(out):
    """This car's long shadow in the eight directions, made by the script that made the crowd car's."""
    sys.dont_write_bytecode = True
    long = script(SHADOWS, "shadows")
    press = long.without_its_last_line(long.WALKER / "shadow.py", "shadow")
    model = types.SimpleNamespace(build=build, VIEWS=VIEWS, PITCH=car.PITCH, lowest_row=car.lowest_row)
    shapes = {f"police_{name}": shape for name, shape in long.car_shadows(press, model, long.LENGTH).items()}
    long.falls_south_west(press, shapes)
    return long.render_all(press, shapes, out)


def save_scene(path, scene, root, scale):
    """Saves the scene with no folder of the machine in it, as `car.py` does."""
    car.aim(scene, root, "south-east", scale)
    for screen in bpy.data.screens:
        for space in (space for area in screen.areas for space in area.spaces):
            if space.type == "FILE_BROWSER" and space.params:
                space.params.directory = b"/" * 400
                space.params.directory = b"//"
    bpy.ops.wm.save_as_mainfile(filepath=str(path.resolve()), compress=True)


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="police_car.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--scale", type=int, default=16, help="times the game's size (16)")
    parser.add_argument("--blend", type=Path, help="also save the scene as this .blend file")
    parser.add_argument("--still", action="store_true", help="leave out the turning wheels")
    options = parser.parse_args(given)
    out, scale = options.out.resolve(), options.scale
    scratch = out / "passes"
    for folder in (out / "large", out / "turning", scratch):
        folder.mkdir(parents=True, exist_ok=True)

    style = cut.STYLES["street"]
    car.TONES, car.FOLD, car.OUTLINE = style.tones, style.fold, style.outside
    measures()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    root = build()
    scene = car.set_up(scale)
    if options.blend:
        save_scene(options.blend, scene, root, scale)
    marks = {}
    for part, colour in cut.IDENTITY.items():
        marks[part] = car.material(f"mark {part}", "000000", flat=True)
        glow = next(node for node in marks[part].node_tree.nodes if node.type == "EMISSION")
        glow.inputs["Color"].default_value = colour

    def rendered(direction):
        cut.shown(root, {cut.BODY, cut.TRIM, cut.WHEELS})
        car.aim(scene, root, direction, scale)
        return cut.parts(car, PAINT, style, scene, root, marks, scratch, scale)

    for direction in DIRECTIONS:
        small, large = rendered(direction)
        for made, name in (
            (small, f"{out}/police_car_{direction}#.png"),
            (large, f"{out}/large/police_car_{direction}#@{scale}x.png"),
        ):
            cut.save(name.replace("#", ""), *one_body(made))
            cut.save(name.replace("#", "_wheels"), *made["wheels"])
        print(f"{direction}: done")
    if not options.still:
        for phase in range(PHASES):
            spokes(root, math.pi * phase / PHASES)
            for direction in TURNING:
                small, _large = rendered(direction)
                cut.save(out / "turning" / f"police_car_{direction}_wheels_{phase}.png", *small["wheels"])
    report = {
        "canvas": {name: view[1:3] for name, view in DIRECTIONS.items()},
        "empty rows": {name: view[3] for name, view in DIRECTIONS.items()},
    }
    report |= {"wheel": car.WHEEL, "phases": PHASES, "turning": TURNING}
    (out / "shadow").mkdir(exist_ok=True)
    report["shadow"] = long_shadows(out / "shadow")
    (out / "report.json").write_text(json.dumps(report, indent=1) + "\n", encoding="utf-8")


main()
