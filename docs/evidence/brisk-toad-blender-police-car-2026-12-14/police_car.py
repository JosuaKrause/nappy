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
import os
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
PAINT, NAVY, BAR, BLUE, RED, SILL = "d8dde4", "3a4a66", "2b2d36", "4a7fc4", "c4503c", "221f28"

# The lenses of the lamps, dark and shining: the glass and the light in its middle, which a dark lens has as the glint of
# the sky.
LENSES = {
    "red": (("b5202c", "e58a86"), ("ff4a34", "fff0dc")),
    "white": (("b4b1a6", "dcdad0"), ("fff3c0", "ffffff")),
    "blue": (("b4b1a6", "dcdad0"), ("5aa6ff", "f0f8ff")),
}
# The glass of the bar's five lamps, from the car's left end of the caret to its right, the third at the tip: one color,
# or two, of which the first is the half that lies toward the end of the arm. By turns red and clear, as the seven of the
# photographed bar are.
BAR_LAMPS = (("white",), ("red", "white"), ("red",), ("red", "white"), ("white",))
# The lamps that are on, from the environment, so that every script that builds the car from this one can render it so:
# `1:blue` is the first of the bar shining blue, and there are `grille_left` and `grille_right`. The car's own pictures
# have none on, and the ones that shine are laid over them (`lilac-lemur-flashing-lights-2026-12-22`).
SHINING = frozenset(os.environ.get("SHINING", "").split())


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


def unlined(made):
    """Takes the lines off a piece."""
    bpy.data.collections[car.UNLINED].objects.link(made)
    return made


def lens(name, colour, spot, half, up, root, corner=0.35, on=False):
    """A lens on its stand, a block whose sides slope, wider at its foot: the middle of its foot, half its length and
    half its width, and how high it is. Dark its glass is in the steps of light of everything else; while it shines it
    is of one brightness all over."""
    glass, light = LENSES[colour][on]
    (x, y, z), (long, wide) = spot, half

    def ring(share, inset):
        x_in, y_in = long * inset, wide * inset
        around = min(corner, wide - y_in - 0.01, long - x_in - 0.01)
        flat_ring = car.plan(long - x_in, x_in - long, wide - y_in, around, z + up * share)
        return [(px + x, py + y, pz) for px, py, pz in flat_ring]

    unlined(car.loft(name, [ring(0.0, 0.0), ring(0.88, 0.26), ring(1.0, 0.36)], car.material(name, glass, flat=on), root))
    middle = 0.44 if on else 0.62
    rings = [ring(1.0, middle), ring(1.03, middle)]
    unlined(car.loft(f"{name}_light", rings, car.material(f"{name}_light", light, flat=True), root))


def light_bar(root):
    """The bar over the front seats, after the photographs: a black flat rack on four feet, a caret whose tip points
    ahead, and five lamps along it (`BAR_LAMPS`); behind them a low dark box across the
    roof. Since the arms run back, the lenses are seen one behind the other from the side."""
    base, dark = car.material("bar", BAR), car.material("bar_foot", SILL, flat=True)
    roof, half, tip, back = car.ROOF, 7.8, 3.9, -3.5
    foot, top = roof + 0.8, roof + 1.4
    for x in (-2.6, 0.2):
        for side in (-1.0, 1.0):
            near, far = sorted((side * 5.2, side * 6.4))
            car.box("bar_foot", (x - 0.5, near, roof - 0.3), (x + 0.5, far, foot), dark, root, lined=False)
    arm = len(BAR_LAMPS) // 2
    across = half / (arm + 0.5)  # from the middle of one lens to the middle of the next
    long = 5.8 / (arm + 1)  # a lens along the car: the arms run back over the bar's length less its box
    edge = [(back, -half), (tip - arm * long - 0.2, -half), (tip, -across * 0.55), (tip, across * 0.55),
            (tip - arm * long - 0.2, half), (back, half)]  # fmt: skip
    unlined(car.loft("bar", [[(x, y, z) for x, y in edge] for z in (foot, top)], base, root))
    car.box("bar_box", (back, 0.6 - half, top), (back + 1.1, half - 0.6, top + 0.8), base, root, lined=False)
    shining = dict(lamp.split(":") for lamp in SHINING if ":" in lamp)
    for number, glass in enumerate(BAR_LAMPS, 1):
        n, on = arm + 1 - number, str(number) in shining
        colours = (shining[str(number)],) if on else glass
        half_wide = across * 0.41 / len(colours)
        for place, colour in enumerate(colours):
            y = across * n + (len(colours) - 1 - 2 * place) * half_wide * (1.0 if n > 0 else -1.0)
            spot = (tip - 0.2 - long * (abs(n) + 0.5), y, top)
            lens(f"lens_{number}_{place}", colour, spot, (long * 0.5, half_wide), 2.1, root, on=on)


def grille_lamps(root):
    """Two small red lamps in the grille, one on either side of its middle."""
    for name, side in (("grille_left", 1.0), ("grille_right", -1.0)):
        on = name in SHINING
        glass, light = LENSES["red"][on]
        near, far = sorted((side * 1.5, side * 3.7))
        lamp = car.material(name, glass, flat=True)
        car.box(name, (car.NOSE - 0.4, near, 5.8), (car.NOSE + 0.5, far, 7.8), lamp, root, lined=False)
        if on:
            low, high = sorted((side * 2.0, side * 3.2))
            shine = car.material(f"{name}_light", light, flat=True)
            car.box(f"{name}_light", (car.NOSE, low, 6.3), (car.NOSE + 0.6, high, 7.3), shine, root, lined=False)


def build():
    """The crowd's car, and on it what makes it a police car. The car's right side is at negative y."""
    root = car.build()
    navy, sill = car.material("navy", NAVY, flat=True), car.material("sill", SILL, flat=True)
    side = car.HALF_WIDTH
    for out in (-1.0, 1.0):
        near, far = sorted((out * (side - 0.4), out * (side + 0.14)))
        car.box("door_panel", (-DOOR, near, 4.3), (DOOR, far, 6.8), navy, root, lined=False)
        near, far = sorted((out * (side - 1.5), out * (side - 0.1)))
        car.box("sill", (-DOOR, near, car.SILL - 0.1), (DOOR, far, 4.2), sill, root, lined=False)
    light_bar(root)
    grille_lamps(root)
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
