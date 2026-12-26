"""Models the worker in the manhole at every height of his climb and renders van and site with him in each.

    blender --background --factory-startup --threads 4 --python worker.py -- --out DIR

Run by Blender, with nothing installed beside it. The van, the site, the hole, the worker's body and clothes, the
camera and the light are those of `repair_van.py` and `work_site.py` (quiet-bunny-sewer-repair-van-real-size), run
from their own folder; only his bones are posed anew and a wrench is put in his hand. `STEPS` is the whole climb, from
out of sight to the waist and a look to either side. Every step is a whole picture,
`DIR/<model>/<step>/<model>_<direction>.png`; `steps.py` beside this file cuts the small pictures out. With `--shadow`
it writes the long shadow of van and site instead, into `DIR/<model>/<step>/shadow/`.
"""

import argparse
import functools
import math
import sys
import types
from dataclasses import dataclass, replace
from pathlib import Path

import bpy

sys.dont_write_bytecode = True
VAN = Path(__file__).resolve().parent.parent / "quiet-bunny-sewer-repair-van-real-size-2026-12-21"


def script(path):
    """The van's script as a module, without its closing call of its own `main()`."""
    module = types.ModuleType(path.stem)
    module.__file__ = str(path)
    sys.modules[module.__name__] = module
    exec(compile(path.read_text(encoding="utf-8").removesuffix("main()\n"), str(path), "exec"), module.__dict__)
    return module


repair = script(VAN / "repair_van.py")
site, van, car, mail = repair.site, repair.van, repair.car, repair.mail
walker, Matrix, Vector = site.walker, site.Matrix, site.Vector
AS_IT_IS = {"worker": site.worker, "pose": site.pose, "between": site.between}
GLOVE = "c9a468"  # leather, so that a hand on the iron ring is seen

# A spot is ahead of him, to his left and over the ground, in pixels of the game. The middle of the hole is 1 ahead.
ON_RIM = 1.9  # how high the middle of a hand is that lies on the iron ring
SIDE_OF_RIM = (6.4, 9.7, ON_RIM)  # where a hand pushes; the other one the same on his right
WRENCH = 10.0  # how long the wrench is, 0.4 m
LAID = ((10.4, -5.6, 1.3), (0.38, 1.0, 0.0))  # the wrench on the ring in front of him: its grip, and the way it points


@dataclass(frozen=True)
class Step:
    """How he is held. `right` and `left` are where his hands are, or nothing for the van's own pose, in which both are
    at work out of sight. `wrench` is where its grip is and the way it points, or nothing while it is below."""

    depth: float
    lean: float = 3.0  # degrees he bends forward
    tilt: float = 0.0  # degrees he leans to his right, as one who pulls himself up a ladder
    look: float = 0.0  # degrees his head is turned to his left
    nod: float = -4.0
    right: tuple | None = None
    left: tuple | None = None
    wrench: tuple | None = None


def climb():
    """From where the first of his hat is seen to where the van's picture has him, rung by rung: two pictures for each,
    in which he leans to the side of the foot he stands on."""
    return {f"up_{n:02d}": Step(52.0 - 2.0 * n, tilt=3.0 * (-1) ** ((n + 1) // 2), nod=-8.0) for n in range(13)}


def mirrored(spot):
    return spot[0], -spot[1], spot[2]


TOP = Step(20.0, lean=4.0, right=mirrored(SIDE_OF_RIM), left=SIDE_OF_RIM, wrench=LAID)
STEPS = {
    "gone": Step(60.0),
    **climb(),
    "still": None,  # the van's own picture
    "brings": Step(24.8, 6.0, right=(8.0, -5.6, 0.6), wrench=((8.0, -5.6, 0.6), (0.7, 0.5, 0.5))),
    "over": Step(24.6, 7.0, right=(9.6, -5.6, 4.0), wrench=((9.6, -5.6, 4.0), (0.5, 0.85, 0.12))),
    "lays": Step(24.4, 9.0, right=(10.2, -5.6, 2.2), wrench=LAID, left=(6.6, 6.2, -2.0)),
    "lets_go": Step(24.2, 8.0, right=(8.6, -8.0, 4.0), wrench=LAID, left=(6.6, 8.6, 3.4)),
    "grips": Step(23.8, 9.0, right=mirrored(SIDE_OF_RIM), left=SIDE_OF_RIM, wrench=LAID),
    "pushes": Step(22.5, 10.0, right=mirrored(SIDE_OF_RIM), left=SIDE_OF_RIM, wrench=LAID),
    "rises": Step(21.2, 7.0, right=mirrored(SIDE_OF_RIM), left=SIDE_OF_RIM, wrench=LAID),
    "top": TOP,
    "looks_left": replace(TOP, look=34.0),
    "looks_right": replace(TOP, look=-34.0),
}

# What goes down with his head loses its light bit by bit; his clothes have the van's own, steeper steps.
DIM = ((100.0, 0.0, 1.0), (0.0, -2.5, 0.8), (-2.5, -5.0, 0.6), (-5.0, -7.5, 0.44), (-7.5, -100.0, 0.3))
HEADGEAR = {"hat": site.HAT, "hat_brim": site.HAT, "hat_ridge": site.HAT, "vest_band": site.CREAM}
HEADGEAR |= {"eye": walker.EYE, "wrench_grip": "b04a3a", "wrench_head": site.STEEL}


def hanging(way):
    """The turn that takes a bone hanging down to the given way."""
    return Vector((0.0, 0.0, -1.0)).rotation_difference(way).to_matrix().to_4x4()


def pose(step, _frame, _frames):
    """The van's own pose, bent and turned as the step says, with the arms solved from the shoulder to the hand."""
    w, (moves, legs, hips) = walker, AS_IT_IS["pose"](0, 1)

    def move(name, start, to, turned):
        moves[name] = Matrix.Translation(to) @ turned @ Matrix.Translation(-Vector(start))

    waist, neck = Vector((0, 0, w.HIP_REST + 2.0)), Vector((0, 0, w.NECK))
    move("chest", waist, waist, w.turn("X", step.tilt) @ w.turn("Y", step.lean))
    move("head", neck, moves["chest"] @ neck, w.turn("Z", step.look) @ w.turn("Y", step.nod))
    before = AS_IT_IS["pose"](0, 1)[0]
    for name, side, hand in (("R", -1.0, step.right), ("L", 1.0, step.left)):
        rest = Vector((w.SHOULDER.x, side * w.SHOULDER.y, w.SHOULDER.z))
        elbow = rest - Vector((0, 0, w.UPPER_ARM))
        if hand is None:  # as the van's picture has it, moved along with the shoulder
            along = moves["chest"] @ before["chest"].inverted()
            for bone in (f"arm.{name}", f"forearm.{name}"):
                moves[bone] = along @ before[bone]
            continue
        start = moves["chest"] @ rest
        reach = Vector(hand) + Vector((0.0, 0.0, step.depth)) - start
        far, upper, fore = reach.length, w.UPPER_ARM, w.FORE_ARM
        if far > upper + fore - 0.05:
            raise SystemExit(f"{step}: a hand is {far:.1f} from its shoulder and the arm is {upper + fore:.1f} long")
        way = reach / far
        along = (upper**2 - fore**2 + far**2) / (2.0 * far)
        aside = Vector((-0.8, side * 0.7, 0.25))  # an elbow points back and out
        aside = (aside - way * aside.dot(way)).normalized()
        bend = way * along + aside * math.sqrt(max(0.0, upper**2 - along**2))
        move(f"arm.{name}", rest, start, hanging(bend))
        move(f"forearm.{name}", elbow, start + bend, hanging(reach - bend))
    return moves, legs, hips


def wrench(place, grip, way):
    """A pipe wrench 0.4 m long: a red grip that gets wider toward the steel head, and the two jaws of that."""
    way = Vector(way).normalized()
    here = site.Place(place.root)
    across = way.cross(Vector((0, 0, 1))).normalized()
    here.to = place.to @ Matrix.Translation(grip) @ Matrix((way, across, way.cross(across))).transposed().to_4x4()
    red, steel = car.material("wrench_grip", HEADGEAR["wrench_grip"]), car.material("wrench_head", site.STEEL)
    here.box("wrench_grip", (-2.0, -0.8, -0.7), (WRENCH - 5.0, 0.8, 0.7), red)
    here.box("wrench_head", (WRENCH - 5.0, -1.0, -0.8), (WRENCH - 2.0, 1.0, 0.8), steel)
    for low, high in ((WRENCH - 4.6, WRENCH - 3.4), (WRENCH - 2.6, WRENCH - 1.4)):
        here.box("wrench_head", (low, -1.0, -0.8), (high, 3.0, 0.8), steel)


def worker(step, place, _depth):
    """The van's worker in this step, his head and his hat dimmed as they go down the hole."""

    def between(root, name, whole, top, low, stuff):
        """His face gets the steps of `DIM`, in place of those of his clothes."""
        if name != "worker_face":
            AS_IT_IS["between"](root, name, whole, top, low, stuff)
        elif top == site.DEPTHS[0]:
            for high, deep, share in DIM:
                lit = stuff if share == 1.0 else site.flat(site.shade(site.SKIN, share))
                AS_IT_IS["between"](root, name, whole, high, deep, lit)

    before = set(place.root.children)
    site.pose, site.between = functools.partial(pose, step), between
    as_it_was, site.GLOVE = site.GLOVE, GLOVE
    AS_IT_IS["worker"](place, step.depth)
    site.GLOVE = as_it_was
    if step.wrench:
        wrench(place, *step.wrench)
    for part in set(place.root.children) - before:
        name = part.name.split(".")[0]
        if name in HEADGEAR and min(vertex.co.z for vertex in part.data.vertices) < 0.0:
            for high, deep, share in DIM:
                lit = part.data.materials[0] if share == 1.0 else site.flat(site.shade(HEADGEAR[name], share))
                AS_IT_IS["between"](place.root, name, part.data, high, deep, lit)
            bpy.data.objects.remove(part)


def near_the_hole(scene, root, window, canvas):
    """Renders this part of the canvas and leaves the rest empty, without the pieces that are nowhere near it. Every
    pixel in it is the one of the whole picture, as `steps.py` proves."""
    (left, top, right, low), (_heading, wide, high, _empty) = window, canvas
    draw = scene.render
    draw.use_border, draw.use_crop_to_border = True, False
    draw.border_min_x, draw.border_max_x = left / wide, right / wide
    draw.border_min_y, draw.border_max_y = 1.0 - low / high, 1.0 - top / high
    bpy.context.view_layer.update()
    seen, far = scene.camera.matrix_world.inverted(), set()
    for part in root.children:
        spots = [seen @ part.matrix_world @ Vector(corner) for corner in part.bound_box]
        across, down = [wide / 2.0 + spot.x for spot in spots], [high / 2.0 - spot.y for spot in spots]
        if max(across) < left - 4 or min(across) > right + 4 or max(down) < top - 4 or min(down) > low + 4:
            far.add(part)
    return far


SHOWN = van.cut.shown


def shown(far, root, parts):
    SHOWN(root, parts)
    for part in far:
        part.hide_render = True


def held(step):
    """Has the van's own scripts put the worker into the hole as this step has him."""
    site.pose, site.between = AS_IT_IS["pose"], AS_IT_IS["between"]
    site.worker = AS_IT_IS["worker"] if STEPS[step] is None else functools.partial(worker, STEPS[step])


def shadowed(press, model, step, ways, out):
    """The long shadow of a step, pressed as `repair_van.py` has it."""
    held(step)
    style, folder = van.cut.STYLES["street"], out / model / step / "shadow"
    car.TONES, car.FOLD, car.OUTLINE, car.VIEWS = style.tones, style.fold, style.outside, ways
    folder.mkdir(parents=True, exist_ok=True)
    build = functools.partial(repair.pressed_build, repair.MODELS[model])
    press.shadows(van.police, build, {way: (way, False) for way in ways}, folder)
    for way in ways:
        (folder / f"police_car_{way}.png").replace(folder / f"{model}_{way}.png")


def rendered(model, step, ways, out, scale):
    """The whole picture of a step in each of these directions, as `van.render()` makes it, without the rest of what
    that writes."""
    held(step)
    scratch = out / "passes"
    scratch.mkdir(parents=True, exist_ok=True)
    (out / model / step).mkdir(parents=True, exist_ok=True)
    style = van.cut.STYLES["street"]
    car.TONES, car.FOLD, car.OUTLINE, car.VIEWS = style.tones, style.fold, style.outside, ways
    bpy.ops.wm.read_factory_settings(use_empty=True)
    root = repair.build(repair.MODELS[model])
    scene = car.set_up(scale)
    marks = {}
    for part, color in van.cut.IDENTITY.items():
        marks[part] = car.material(f"mark {part}", "000000", flat=True)
        glow = next(node for node in marks[part].node_tree.nodes if node.type == "EMISSION")
        glow.inputs["Color"].default_value = color
    for way in ways:
        SHOWN(root, {van.cut.BODY, van.cut.TRIM, van.cut.WHEELS})
        car.aim(scene, root, way, scale)
        far = near_the_hole(scene, root, WINDOWS[model, way], ways[way])
        van.cut.shown = functools.partial(shown, far)
        parts, _large = van.cut.parts(car, car.PAINT, style, scene, root, marks, scratch, scale)
        body = van.police.one_body(parts)
        whole = van.police.one_body({"body": body, "trim": parts["wheels"]})
        van.cut.save(str(out / model / step / f"{model}_{way}.png"), *whole)


# The part of each picture that is rendered: the hole, what he reaches and some room round both.
WINDOWS = {
    ("repair_van", "east"): (6, 44, 50, 96),
    ("repair_van", "west"): (150, 56, 194, 104),
    ("repair_van", "north"): (6, 138, 50, 192),
    ("repair_van_ahead", "south"): (6, 138, 50, 192),
    ("work_site", "south"): (24, 16, 66, 64),
}

# Each view of the hole, and the model it is seen in: heading down the screen the van hides a site behind it, so there
# the site is seen by itself, as it would be with another van, and in front of the nose.
VIEWS = {
    "repair_van": ("east", "west", "north"),
    "repair_van_ahead": ("south",),
    "work_site": ("south",),
}


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="worker.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the folder the whole pictures go to")
    parser.add_argument("--model", action="append", choices=tuple(VIEWS), help="one model (repeatable; all)")
    parser.add_argument("--view", action="append", choices=repair.PARKED, help="one direction (repeatable; all)")
    parser.add_argument("--step", action="append", choices=tuple(STEPS), help="one step (repeatable; all)")
    parser.add_argument("--scale", type=int, default=16, help="times the game's size it is rendered at (16)")
    parser.add_argument("--shadow", action="store_true", help="write the long shadows instead of the pictures")
    options = parser.parse_args(given)
    press = mail.sized()
    car.set_up = mail.lined(car.set_up)
    car.lowest_row = site.lowest_row
    for step in filter(None, STEPS.values()):
        pose(step, 0, 1)  # stops before anything is rendered when a hand cannot reach
    for model in options.model or VIEWS:
        canvases = repair.MODELS[model].canvases
        ways = {way: canvases[way] for way in VIEWS[model] if way in (options.view or VIEWS[model])}
        for step in options.step or STEPS:
            if ways and options.shadow:
                shadowed(press, model, step, ways, options.out.resolve())
            elif ways:
                rendered(model, step, ways, options.out.resolve(), options.scale)
            print(f"{model} {step}: done", flush=True)


main()
