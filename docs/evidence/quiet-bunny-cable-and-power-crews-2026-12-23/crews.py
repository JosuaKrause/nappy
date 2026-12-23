"""Models the cable crew's and the power crew's repair vans with their work sites and renders them with their workers.

    blender --background --factory-startup --threads 4 --python crews.py -- --out DIR

Run by Blender, with nothing installed beside it. The van's body, the barrier, the cones, the open manhole, the
camera, the light and the lines are the sewer crew's (`repair_van.py` and `work_site.py`,
quiet-bunny-sewer-repair-van-real-size), and so is the way a step of the worker is rendered (`worker.py`,
silver-alpaca), all run from their own folders. What is here is what makes each crew: its paint, its things in the bay,
in the room and on the roof, its site and its worker.

The models are `MODELS`: each crew's van with the site behind it, heading right, left and up the screen, and, heading
down, with the site in front of its nose, as the game has the sewer crew's. The canvases are the sewer crew's. Every
step of a worker is a picture `DIR/<model>/<step>/<model>_<direction>.png`; `still` and `gone`, in which nobody
is there, are whole, and of the others only the part round the worker is rendered. `--shadow` writes the long shadows
instead, `DIR/<model>/shadow/`, and in `report.json` beside them where they are laid.
"""

import argparse
import functools
import json
import math
import sys
import types
from dataclasses import dataclass, replace
from pathlib import Path

import bpy

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent


def script(path):
    """A script of another record as a module, without its closing call of its own `main()`."""
    module = types.ModuleType(path.stem)
    module.__file__ = str(path)
    sys.modules[module.__name__] = module
    exec(compile(path.read_text(encoding="utf-8").removesuffix("main()\n"), str(path), "exec"), module.__dict__)
    return module


climber = script(EVIDENCE / "silver-alpaca-the-worker-goes-up-and-down-2026-12-21" / "worker.py")
repair, site, van, car, mail = climber.repair, climber.site, climber.van, climber.car, climber.mail
walker, Matrix, Vector, flat, shade, piece = site.walker, site.Matrix, site.Vector, site.flat, site.shade, mail.piece
BACK, HALF, WALL, BULKHEAD = repair.BACK, repair.HALF, repair.WALL, repair.BULKHEAD
FLOOR, HIGH = repair.FLOOR, repair.HIGH
LEFT, RIGHT = repair.LEFT, repair.RIGHT

STEEL, BLACK, RED, RUBBER_BLACK = "8a95a4", "221f28", "c4503c", "2b2930"
# From `art/events/repair_van_cable.svg` and `repair_van_power.svg`: the van, the edge of its roof, its stripe.
WHITE_VAN = repair.Paint("dcd8cc", "ece8dc", "d2cfc4", "4a7cc4", "a8a69e")
YELLOW_VAN = repair.Paint("d9a441", "e9c46a", "d3a146", "3a3430", "a87c34")
BLUE, NAVY = "4a7cc4", "2f4470"
WOOD, WOOD_DARK = "c8a878", "8f7350"

# ------------------------------------------------------------------------- how somebody works ---


@dataclass(frozen=True)
class Step:
    """How a worker is held, in pixels ahead of the spot he is at, to his left and over the ground. A foot is where its
    ankle is, ahead and over the ground, and the turn of its sole."""

    hips: tuple
    lean: float
    feet: tuple  # the right and the left one
    right: tuple
    left: tuple
    look: float = 0.0  # degrees his head is turned to his left
    nod: float = 0.0
    twist: float = 0.0  # degrees his chest is turned to his left
    turned: float = 0.0  # degrees the drum has turned
    wrench: tuple | None = None  # where its grip is and the way it points


ELBOWS = Vector((-0.5, 0.7, -0.6))  # an elbow points back, out and down


def pose(step, _frame, _frames):
    """The walker's bones as the step has them, both feet where they are planted and both hands where they hold."""
    w, moves = walker, {}

    def move(name, start, to, turned):
        moves[name] = Matrix.Translation(to) @ turned @ Matrix.Translation(-Vector(start))

    rest = Vector((0, 0, w.HIP_REST))
    move("pelvis", rest, Vector(step.hips), Matrix.Identity(4))
    waist, neck = rest + Vector((0, 0, 2.0)), Vector((0, 0, w.NECK))
    move("chest", waist, moves["pelvis"] @ waist, w.turn("Z", step.twist) @ w.turn("Y", step.lean))
    move("head", neck, moves["chest"] @ neck, w.turn("Z", step.look) @ w.turn("Y", step.nod))
    for name, side, foot, hand in (("R", -1.0, step.feet[0], step.right), ("L", 1.0, step.feet[1], step.left)):
        y = side * w.HIP_WIDE
        hip_rest, ankle_rest = Vector((0, y, w.HIP_REST)), Vector((0, y, w.ANKLE))
        hip, ankle = moves["pelvis"] @ hip_rest, Vector((foot[0], y, foot[1]))
        knee, _bend = w.solve_leg(hip, ankle)
        move(f"thigh.{name}", hip_rest, hip, w.bone_turn(hip, knee))
        move(f"shin.{name}", hip_rest - Vector((0, 0, w.THIGH)), knee, w.bone_turn(knee, ankle))
        move(f"foot.{name}", ankle_rest, ankle, w.turn("Y", foot[2]))
        moves[f"toes.{name}"] = moves[f"foot.{name}"]
        shoulder = Vector((w.SHOULDER.x, side * w.SHOULDER.y, w.SHOULDER.z))
        elbow, start = shoulder - Vector((0, 0, w.UPPER_ARM)), moves["chest"] @ shoulder
        reach = Vector(hand) - start
        far, upper, fore = reach.length, w.UPPER_ARM, w.FORE_ARM
        if far > upper + fore - 0.05:
            raise SystemExit(f"{step}: hand {name} is {far:.1f} from its shoulder, the arm {upper + fore:.1f} long")
        way = reach / far
        along = (upper**2 - fore**2 + far**2) / (2.0 * far)
        aside = Vector((ELBOWS.x, side * ELBOWS.y, ELBOWS.z))
        aside = (aside - way * aside.dot(way)).normalized()
        bend = way * along + aside * math.sqrt(max(0.0, upper**2 - along**2))
        move(f"arm.{name}", shoulder, start, climber.hanging(bend))
        move(f"forearm.{name}", elbow, start + bend, climber.hanging(reach - bend))
    return moves, {}, step.hips[2]


def person(place, step, sleeve, trousers):
    """The sewer crew's worker in this pose, his feet on the ground and his legs with him."""
    site.pose, site.between = functools.partial(pose, step), climber.AS_IT_IS["between"]
    kept, site.SLEEVE, site.GLOVE = (site.SLEEVE, site.GLOVE), sleeve, climber.GLOVE
    climber.AS_IT_IS["worker"](place, 0.0)
    site.SLEEVE, site.GLOVE = kept
    rig = walker.build()
    walker.key_walk(rig, 1)
    bpy.context.scene.frame_set(0)
    bpy.context.view_layer.update()
    graph = bpy.context.evaluated_depsgraph_get()
    colors = {"leg": trousers, "skirt": trousers, "shoe": "4a3a30"}
    for part in list(rig.children):
        name = part.name.split(".")[0]
        if name in colors:
            whole = bpy.data.meshes.new_from_object(part.evaluated_get(graph), depsgraph=graph)
            whole.transform(place.to)
            stuff = car.material(f"worker {name}", colors[name])
            whole.materials.clear()
            whole.materials.append(stuff)
            made = bpy.data.objects.new(f"worker_{name}", whole)
            made.parent = place.root
            bpy.context.collection.objects.link(made)
            van.unlined(made)
    for part in [rig, *rig.children]:
        bpy.data.objects.remove(part)
    if step.wrench:
        climber.wrench(place, *step.wrench)


# ----------------------------------------------------------------------------- things of both ---


def ladder(root, along, across, up, rail, rung):
    """A ladder lying flat on a roof: two rails and the rungs between them."""
    (x0, x1), (y0, y1) = along, across
    for y in (y0, y1 - 1.5):
        piece("ladder", (x0, y, up), (x1, y + 1.5, up + 2.2), rail, root)
    count = round((x1 - x0) / 7.0)
    for n in range(count):
        x = x0 + (x1 - x0) * (n + 0.5) / count
        piece("ladder_rung", (x - 0.6, y0 + 1.4, up + 0.5), (x + 0.6, y1 - 1.4, up + 1.7), rung, root)


def spool(here, middle, out, radius, wide, cable, face=WOOD, lit=1.0):
    """A small spool: the cable wound between two plates, the hole in the plate seen from outside."""
    way = Vector(out).normalized()
    here.on_axle("spool", middle, out, [(radius - 1.0, -wide), (radius - 1.0, wide)], flat(shade(cable, lit)), 28)
    for far in (-wide, wide):
        at = Vector(middle) + way * far
        here.on_axle("spool_plate", at, out, [(radius, -0.4), (radius, 0.4)], flat(shade(face, lit)), 28)
        side = 1.0 if far > 0 else -1.0
        spot = at + way * side * 0.45
        ring = [(radius - 1.4, 0.0), (radius - 2.6, 0.0)]
        here.on_axle("spool_ring", spot, out, ring, flat(shade(cable, lit)), 28, closed=False)
        here.on_axle("spool_hole", spot, out, [(1.2, -0.1), (1.2, 0.1)], flat(BLACK), 16)


# ------------------------------------------------------------------------------ the cable crew ---

DRUM, DRUM_OUT, DRUM_WIDE, WOUND = Vector((-13.6, -11.5, 13.6)), 11.2, 5.4, 8.5
CABLE_HOLE, KNEELS = (-33.0, -8.5), (-33.0, 8.0)  # the manhole, and the worker who looks across it
PULL = 30.0  # degrees the drum turns with one pull; its plates look the same every 60
FED = math.radians(PULL) * WOUND  # how much cable that is
LINE_COLOR = "2a4f8c"


def cable_path():
    """The cable in the ways of the worker: off the top of the drum, through his hands and down the hole."""
    top = (KNEELS[1] - DRUM.y, DRUM.x - KNEELS[0], DRUM.z + WOUND + 0.9)
    spots = [top, (18.0, 13.0, 21.6), (13.4, 5.6, 19.2), (9.6, 1.4, 15.6), (9.5, 0.0, 11.0), (10.0, -0.2, 4.0)]
    return site.smooth([*spots, (11.2, 0.0, -4.0), (11.8, 0.0, -16.0)], 12)


def on_cable(far):
    """The spot of the cable this much of it before (or after) where the upper hand takes hold."""
    path = cable_path()
    first = min(range(len(path)), key=lambda n: abs(path[n].z - 15.7) + (path[n].z < 0) * 99)
    left, step = abs(far), 1 if far >= 0 else -1
    at = first
    while True:
        long = (path[at + step] - path[at]).length
        if long >= left:
            return tuple(path[at].lerp(path[at + step], left / long))
        left, at = left - long, at + step


def feeding(share, right_pulls):
    """One hand brings the cable down while the other goes back up for the next pull, a little off the cable."""
    eased = share * share * (3.0 - 2.0 * share)
    pulls = on_cable(FED * eased)
    x, y, z = on_cable(FED * (1.0 - eased))
    side = 1.0 if right_pulls else -1.0
    off = 1.9 * math.sin(math.pi * share)
    back = (x - 0.4 * off, y + side * off, z)
    foot = (-6.9, 2.2, 165.0)
    return Step(
        hips=(-0.8, 0.0, 12.0),
        lean=43.0 + 2.0 * math.sin(math.pi * share),
        feet=(foot, foot),
        right=pulls if right_pulls else back,
        left=back if right_pulls else pulls,
        nod=-18.0,
        turned=PULL * eased + (0.0 if right_pulls else PULL),
    )


PICTURES = 8  # of one pull
AT_THE_HOLE = feeding(0.0, True)
CABLE_STEPS = {
    "still": AT_THE_HOLE,
    **{f"feeds_{n:02d}": feeding((n % PICTURES) / PICTURES, n < PICTURES) for n in range(1, 2 * PICTURES)},
    "turns_1": replace(AT_THE_HOLE, look=14.0, nod=-24.0, lean=41.5),
    "turns_2": replace(AT_THE_HOLE, look=30.0, nod=-30.0, lean=40.5),
    "looks_at_drum": replace(AT_THE_HOLE, look=44.0, nod=-34.0, lean=40.0),
    "bends": replace(AT_THE_HOLE, nod=-6.0, lean=45.5),
    "looks_down": replace(AT_THE_HOLE, nod=6.0, lean=47.5),
}


def drum(here, turned):
    """The wooden drum on its steel stand, its axle across the van. Its plates have six holes and six bolts."""
    axle, plate = (0, 1, 0), car.material("drum plate", WOOD)
    wound = [(WOUND, -DRUM_WIDE)]
    for n in range(5):
        start = -DRUM_WIDE + 2.0 * DRUM_WIDE * n / 5
        wound += [(WOUND - 0.5, start), (WOUND + 0.4, start + DRUM_WIDE / 5)]
    here.on_axle("drum_cable", DRUM, axle, [*wound, (WOUND, DRUM_WIDE)], car.material("drum cable", LINE_COLOR), 48)
    for side in (LEFT, RIGHT):
        at = DRUM + Vector((0, side * (DRUM_WIDE + 0.7), 0))
        here.on_axle("drum_plate", at, axle, [(DRUM_OUT, -0.8), (DRUM_OUT, 0.8)], plate, 48)
        face = at + Vector((0, side * 0.86, 0))
        here.on_axle("drum_line", face, axle, [(4.0, 0.0), (3.2, 0.0)], flat(WOOD_DARK), 36, closed=False)
        here.on_axle("drum_hub", face, axle, [(2.4, -0.2), (2.4, 0.2)], flat("58524d"), 24)
        for n in range(6):
            a = math.radians(60.0 * n - turned)  # a pull takes the top of it toward the hole
            spot = face + Vector((math.sin(a), 0.0, math.cos(a))) * 7.3
            here.on_axle("drum_hole", spot, axle, [(1.75, -0.1), (1.75, 0.1)], flat("5a4634"), 20)
        out = DRUM + Vector((0, side * (DRUM_WIDE + 2.6), 0))
        for foot in (-8.0, 8.0):
            here.pipe("drum_stand", [(DRUM.x + foot, out.y, 0.7), tuple(out)], 0.85, flat(STEEL), sides=10)
        here.pipe("drum_stand", [(DRUM.x - 8.8, out.y, 0.8), (DRUM.x + 8.8, out.y, 0.8)], 0.85, flat(STEEL), sides=10)
        here.pipe("drum_axle", [tuple(face), tuple(out + Vector((0, side * 0.9, 0)))], 1.3, flat("6a6570"), sides=14)


def cable_site(place, ahead, step):
    """The drum on its stand by the van, the open manhole in front of it, the cover, and the worker on his knees who
    feeds the cable down by hand."""
    turned = 180.0 if ahead else 0.0
    site.hole(site.Place(place.root, place.to @ Vector((*CABLE_HOLE, 0.0)), turned))
    site.barrier(place)
    drum(place, step.turned if step else 0.0)
    site.cover(place, (-14.0, 12.6))
    for at in site.CONES:
        site.cone(place, at)
    kneels = site.Place(place.root, place.to @ Vector((*KNEELS, 0.0)), turned - 90.0)
    kneels.pipe("cable", cable_path(), 0.95, car.material("cable", LINE_COLOR), sides=12)
    if step:
        person(kneels, step, "4f6b9c", "38486e")


def cable_van(root):
    """The cable crew's: blue panels aslant on the sides, a rack with a ladder on the roof, small spools in the bay, and
    in the room shelves of them over a workbench."""
    here = site.Place(root)
    for side in (LEFT, RIGHT):
        for outline, code in (
            ([(-26.8, 26.8), (-6.0, 26.8), (3.4, 43.4), (-26.8, 43.4)], BLUE),
            ([(-12.4, 47.8), (5.6, 47.8), (9.2, 54.0), (9.2, 68.6), (-1.0, 68.6)], NAVY),
        ):
            points = [(x, side * (HALF + 0.13), z) for x, z in outline]
            car.add("panel", points, [tuple(range(len(points)))], flat(code), root, lined=False)
    # The rack: three bars over the roof on their feet, a rail along either side, hooks, and the ladder.
    for x in (-34.0, -2.0, 30.0):
        piece("rack", (x - 0.8, -21.0, HIGH + 5.4), (x + 0.8, 1.0, HIGH + 6.6), STEEL, root)
        for y in (-20.0, 0.0):
            piece("rack", (x - 0.8, y - 0.8, HIGH), (x + 0.8, y + 0.8, HIGH + 5.6), STEEL, root)
    ladder(root, (-41.0, 36.0), (-18.4, -4.4), HIGH + 6.6, "e2e4e4", "9aa3ae")

    (x0, x1), (z0, z1) = repair.BAY, repair.BAY_UP
    for up in (z0, z0 + 14.2):
        piece("bay_shelf", (x0, 1.4 - HALF, up), (x1, HALF - 1.4, up + 1.0), "8d9298", root)
    piece("bay_wall", (x0, -1.0, z0), (x1, 1.0, z1), "6b7078", root)
    colors = ("e0843a", "2f3338", "3f78c0", "d8b84a")
    for n, (x, up) in enumerate(((x0 + 6.8, z0), (x1 - 6.8, z0), (x0 + 6.8, z0 + 14.2), (x1 - 6.8, z0 + 14.2))):
        for side in (LEFT, RIGHT):
            spool(here, (x, side * (HALF - 7.0), up + 7.0), (0, 1, 0), 5.8, 4.4, colors[n])

    # In the room a bench along the left wall, shelves with spools over it and on the right, a step ladder at the wall.
    a, b = BACK + 5.0, BULKHEAD - 2.0
    repair.stored("bench", (a, 10.0, FLOOR), (b, WALL, FLOOR + 15.0), "b9b4a6", root)
    for up in (30.0,):
        repair.stored("shelf", (a, 13.0, FLOOR + up), (b, WALL, FLOOR + up + 1.2), "a8b0ba", root)
    for up in (1.0, 16.0, 31.0):
        repair.stored("shelf", (a, -WALL, FLOOR + up), (b, -11.0, FLOOR + up + 1.2), "a8b0ba", root)
    for n, (y, up) in enumerate(((-17.4, 2.2), (-17.4, 17.2), (-17.4, 32.2), (18.6, 31.2), (16.6, 15.0))):
        code = ("2f3338", "e0843a", "3f78c0", "d8b84a", "c4503c")[n]
        spool(here, (a + 4.6, y, FLOOR + up + 6.4), (-1, 0, 0), 6.2, 3.6, code, lit=0.94)
        spool(here, (a + 19.0, y, FLOOR + up + 6.4), (-1, 0, 0), 6.2, 3.6, code, lit=0.6)
    for y in (-6.0, 5.0):
        here.pipe("steps", [(b - 9.0, y, FLOOR), (b - 2.0, y, FLOOR + 40.0)], 0.9, flat(repair.dim("d8dade", 0.0)), 8)
    for up in (6.0, 13.0, 20.0, 27.0, 34.0):
        x = b - 9.0 + 7.0 * up / 40.0
        piece("steps", (x - 0.8, -6.0, FLOOR + up), (x + 0.8, 5.0, FLOOR + up + 1.2), repair.dim("b8bec6", 0.0), root)


# ------------------------------------------------------------------------------ the power crew ---

# The cabinet: from and to along the van and across it, and up.
CABINET, CABINET_UP = ((-22.0, -12.0), (-15.0, 5.0)), (2.4, 35.0)
STANDS, POWER_HOLE, POWER_HOLE_WIDE = (-32.0, 0.6), (-36.0, 15.8), (7.0, 8.4)
GENERATOR = (-38.6, -16.0)
NUT = Vector((9.8, -4.0, 21.8))  # what he turns, in his own ways
WRENCH_ARM = 6.6


def turning(degrees, **more):
    """His left hand on the frame of the cabinet, his right one on the wrench, turned so far from level."""
    a = math.radians(degrees)
    grip = NUT + Vector((-0.6, -math.cos(a), math.sin(a))) * WRENCH_ARM
    grip.x = NUT.x - 0.6
    way = tuple(NUT - grip)
    base = Step(
        hips=(0.6, 0.0, 21.0),
        lean=10.0,
        feet=((-1.6, 1.9, 0.0), (2.2, 1.9, 0.0)),
        right=tuple(grip),
        left=(9.4, 4.8, 24.0),
        nod=-8.0,
        look=-20.0,
        twist=0.0,
        wrench=(tuple(grip), way),
    )
    return replace(base, **more)


WRENCH_FROM, WRENCH_TO, TURN_PICTURES = 42.0, -4.0, 8


def turn_step(n):
    share = n / (TURN_PICTURES - 1)
    eased = share * share * (3.0 - 2.0 * share)
    return turning(WRENCH_FROM + (WRENCH_TO - WRENCH_FROM) * eased, lean=10.0 + 4.0 * eased)


AT_THE_CABINET = turn_step(0)
POWER_STEPS = {
    "still": AT_THE_CABINET,
    **{f"turns_{n:02d}": turn_step(n) for n in range(1, TURN_PICTURES)},
    "leans_1": replace(AT_THE_CABINET, lean=12.0, nod=-4.0, look=-21.0),
    "leans_2": replace(AT_THE_CABINET, lean=14.0, nod=0.0, look=-22.0),
    "looks_right_1": replace(AT_THE_CABINET, look=-36.0, nod=-6.0),
    "looks_right_2": replace(AT_THE_CABINET, look=-54.0, nod=-4.0),
    "looks_left_1": replace(AT_THE_CABINET, look=6.0, nod=-6.0),
    "looks_left_2": replace(AT_THE_CABINET, look=36.0, nod=-4.0),
}


def cabinet(here):
    """A street cabinet on its foot with both doors open away from the van: the bars, the fuses and the cable ends in
    it, and the thin plate of a flash on the inside of a door."""
    ((x0, x1), (y0, y1)), (z0, z1) = CABINET, CABINET_UP
    shell, inside = car.material("cabinet", "9aa5a2"), flat("3a3f46")
    here.box("cabinet_foot", (x0 - 0.8, y0 - 0.8, 0.0), (x1 + 0.8, y1 + 0.8, z0), car.material("plinth", "8d8a84"))
    here.box("cabinet", (x1 - 1.0, y0, z0), (x1, y1, z1), shell)
    here.box("cabinet", (x0, y0, z0), (x1, y0 + 1.0, z1), shell)
    here.box("cabinet", (x0, y1 - 1.0, z0), (x1, y1, z1), shell)
    here.box("cabinet", (x0, y0, z0), (x1, y1, z0 + 1.0), shell)
    here.box("cabinet_top", (x0 - 1.2, y0 - 1.0, z1), (x1 + 1.0, y1 + 1.0, z1 + 1.8), car.material("lid", "b4bdba"))
    here.box("cabinet_in", (x1 - 2.4, y0 + 1.0, z0 + 1.0), (x1 - 1.0, y1 - 1.0, z1), inside)
    face = x1 - 2.6
    for n, code in enumerate(("c4503c", "e8b64a", "4a7cc4")):  # three phases: a bar, its fuse and the cable from below
        y = y0 + 4.2 + 5.8 * n
        here.box("busbar", (face - 0.8, y - 1.3, z1 - 9.0), (face, y + 1.3, z1 - 1.0), flat("c98a4e"))
        here.box("fuse", (face - 2.4, y - 1.9, z1 - 17.0), (face, y + 1.9, z1 - 10.0), flat("d9d8cc"))
        here.box("fuse", (face - 2.6, y - 0.8, z1 - 15.0), (face, y + 0.8, z1 - 12.0), flat(BLACK))
        here.pipe("lead", [(face - 1.2, y, z1 - 17.0), (face - 1.6, y, z0 + 1.0)], 1.1, flat(code), sides=10)
    wide = (y1 - y0) / 2.0
    for hinge, turned in ((y0, 140.0), (y1, 172.0)):
        a, out = math.radians(turned), (1.0 if hinge == y0 else -1.0)
        end = Vector((x0 - wide * math.sin(a), hinge + out * wide * math.cos(a), 0.0))
        start = Vector((x0, hinge, 0.0))
        thick = Vector((end.y - start.y, start.x - end.x, 0.0)).normalized() * 0.5
        ring = [start - thick, end - thick, end + thick, start + thick]
        points = [(p.x, p.y, z) for z in (z0 + 0.6, z1 - 0.2) for p in ring]
        faces = [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
        here.solid("cabinet_door", points, faces, shell)


def generator(here):
    """Today's red box at the site: a small generator."""
    x, y = GENERATOR
    red, dark_red, black = car.material("generator", RED), car.material("generator top", "a33b34"), flat(BLACK)
    here.box("generator", (x - 5.4, y - 5.4, 1.4), (x + 5.4, y + 5.4, 10.6), red)
    here.box("generator_top", (x - 5.4, y - 5.4, 10.6), (x + 5.4, y + 5.4, 11.4), dark_red)
    for side in (LEFT, RIGHT):
        here.box("generator_skid", (x - 6.2, y + side * 4.6 - 0.8, 0.0), (x + 6.2, y + side * 4.6 + 0.8, 1.5), black)
        for z in (3.6, 5.6, 7.6):
            out = y + side * 5.5
            here.box("generator_slot", (x - 3.6, out - 0.1, z), (x + 3.6, out + 0.1, z + 0.9), black)
    for z in (3.6, 5.6, 7.6):
        here.box("generator_slot", (x - 5.6, y - 3.6, z), (x - 5.4, y + 3.6, z + 0.9), black)


def lamp(here):
    """The lamp over the open cabinet, on a bent arm that is clamped to its lid, looking down at the work."""
    (x0, _x1), (y0, _y1) = CABINET
    y, up = y0 + 12.0, CABINET_UP[1] + 1.8
    here.box("lamp_clamp", (x0 + 3.0, y - 1.6, up), (x0 + 6.4, y + 1.6, up + 1.6), flat(BLACK))
    arm = [(x0 + 4.6, y, up + 1.0), (x0 + 7.6, y, up + 6.6), (x0 + 6.0, y, up + 11.0), (x0 + 2.0, y, up + 11.6)]
    here.pipe("lamp_arm", site.smooth(arm, 6), 0.75, flat(STEEL), sides=10)
    head = site.Place(here.root)
    head.to = here.to @ Matrix.Translation((x0 + 0.4, y, up + 8.6)) @ Matrix.Rotation(math.radians(-14.0), 4, "Y")
    head.box("lamp", (-3.0, -4.8, 1.0), (3.0, 4.8, 2.6), car.material("lamp", "4a4650"))
    head.box("lamp_glass", (-2.6, -4.2, -2.6), (2.6, 4.2, 1.0), flat("fff0b8"))


def power_site(place, ahead, step):
    """The opened cabinet behind the van, the thick cable down a manhole, the lamp over it, the generator, and the
    worker at the cabinet with a wrench."""
    turned = 180.0 if ahead else 0.0
    kept, (site.HOLE, site.RIM) = (site.HOLE, site.RIM), POWER_HOLE_WIDE
    site.hole(site.Place(place.root, place.to @ Vector((*POWER_HOLE, 0.0)), turned))
    site.HOLE, site.RIM = kept
    site.barrier(place)
    cabinet(place)
    generator(place)
    lamp(place)
    thick = car.material("power cable", RUBBER_BLACK)
    x, y = POWER_HOLE
    out_of_van = [(63.5, 24.6, 32.0), (59.5, 28.2, 26.0), (55.5, 29.9, 9.0), (45.5, 30.0, 2.2), (20.0, 29.8, 2.2)]
    out_of_van += [(-4.0, 24.0, 2.2), (-14.0, 18.4, 2.2)]  # out of the bay and along the van to a site before its nose
    if not ahead:
        out_of_van = [(5.0, 12.0, FLOOR + 6.0), (0.6, 12.6, FLOOR + 2.4), (-4.6, 13.0, 7.0), (-10.0, 13.6, 2.2)]
    out_of_van += [(-20.0, 15.4, 2.0), (x + 7.0, y + 1.0, 1.8), (x + 3.6, y + 1.0, -4.0), (x + 2.8, y + 1.0, -16.0)]
    place.pipe("power_cable", site.smooth(out_of_van, 9), 2.1, thick)
    into = [(x + 4.4, y - 3.0, -14.0), (x + 5.0, y - 3.0, -2.0), (x + 8.6, y - 3.2, 2.0), (-21.4, 9.4, 1.9)]
    place.pipe("power_cable", site.smooth([*into, (-18.0, 7.0, 3.4), (-16.0, 4.0, 7.0)], 9), 1.6, thick)
    for at in site.CONES:
        site.cone(place, at)
    if step:
        person(site.Place(place.root, place.to @ Vector((*STANDS, 0.0)), turned), step, "5a5148", "56607a")


def flash(root, corners, spot):
    """The black plate with the yellow flash of today's drawing. `spot` puts a point of the plate, across and up
    from its middle, and how far it stands out, into the model."""
    wide, high = corners
    plate = [(-wide, -high), (wide, -high), (wide, high), (-wide, high)]
    car.add("plate_edge", [spot(*at, 0.12) for at in plate], [(0, 1, 2, 3)], flat("f2d48a"), root, lined=False)
    inner = [(a * (1.0 - 0.7 / wide), b * (1.0 - 0.7 / high)) for a, b in plate]
    car.add("plate", [spot(*at, 0.2) for at in inner], [(0, 1, 2, 3)], flat(BLACK), root, lined=False)
    bolt = [(0.25, 0.8), (-0.55, -0.12), (0.0, -0.12), (-0.3, -0.82), (0.58, 0.2), (0.02, 0.2)]
    points = [spot(a * wide, b * high, 0.3) for a, b in bolt]
    car.add("flash", points, [(0, 1, 2, 5), (2, 3, 4, 5)], flat("f2b53a"), root, lined=False)


def power_van(root):
    """The power crew's: the flash on both sides and on the half lowered door at the rear, a long ladder and a roll of
    thick cable on the roof, a transformer in the bay, and the reel of the thick cable in the room."""
    here = site.Place(root)
    for side in (LEFT, RIGHT):
        flash(root, (7.6, 7.6), lambda a, b, out, side=side: (-2.4 + a, side * (HALF + out), 57.2 + b))
    wide, top = repair.REAR
    for n in range(6):
        z = top - 3.4 * (n + 1)
        piece("roller", (BACK + 0.1, -wide, z), (BACK + 1.4, wide, z + 3.2), ("d9a441", "cd993a")[n % 2], root)
    piece("roller", (BACK - 0.3, -wide, z - 1.4), (BACK + 1.6, wide, z), BLACK, root)
    flash(root, (8.0, 7.4), lambda a, b, out: (BACK - out, -a, 53.6 + b))

    for x in (-34.0, -2.0, 30.0):
        piece("rack", (x - 0.8, -22.0, HIGH), (x + 0.8, -3.0, HIGH + 3.0), BLACK, root)
    ladder(root, (-41.0, 37.0), (-20.4, -7.4), HIGH + 3.0, "b8543a", "d8dade")
    for n in range(3):  # a roll of the thick cable lying on the roof behind the air unit
        ring = [(9.4 - 0.7 * n, HIGH + 0.3 + 2.3 * n), (9.8 - 0.7 * n, HIGH + 1.4 + 2.3 * n)]
        ring += [(9.4 - 0.7 * n, HIGH + 2.5 + 2.3 * n), (5.6, HIGH + 2.5 + 2.3 * n), (5.6, HIGH + 0.3 + 2.3 * n)]
        here.upright("roll", (-29.0, 12.0), [*ring, ring[0]], car.material("roll", "3a3840"), sides=40, closed=False)

    (x0, x1), z0 = repair.BAY, repair.BAY_UP[0]
    gray = car.material("transformer", "8f9a9c")
    here.box("transformer", (x0 + 3.0, 5.0 - HALF, z0 + 0.4), (x1 - 3.0, HALF - 5.0, z0 + 18.0), gray)
    for side in (LEFT, RIGHT):
        for n in range(6):
            x = x0 + 5.0 + 3.0 * n
            low, high = (x, side * (HALF - 5.0), z0 + 2.0), (x + 1.2, side * (HALF - 3.0), z0 + 16.0)
            piece("fin", low, high, "6f797c", root)
        for n in range(3):
            at = (x0 + 7.0 + 6.0 * n, side * (HALF - 9.0))
            profile = [(1.6, z0 + 18.0), (1.0, z0 + 19.4), (1.6, z0 + 20.4), (1.0, z0 + 21.6), (1.4, z0 + 23.0)]
            here.upright("insulator", at, profile, flat("a8553c"), sides=16)

    repair.reel(root, (BACK + 9.0, 8.0, FLOOR + 13.0), (-1, 0, 0), 11.6, 5.0, RUBBER_BLACK)
    for side in (-1.0, 1.0):
        y = 8.0 + side * 12.4
        piece("reel_stand", (BACK + 7.0, y - 0.8, FLOOR), (BACK + 11.0, y + 0.8, FLOOR + 14.0), STEEL, root)
    a, b = BACK + 5.0, BULKHEAD - 2.0
    repair.stored("chest", (a, -23.0, FLOOR), (a + 16.0, -9.0, FLOOR + 9.0), "b04a3a", root)
    repair.stored("chest", (a, -23.0, FLOOR + 9.4), (a + 14.0, -11.0, FLOOR + 17.0), "6f8086", root)
    repair.stored("chest", (a + 24.0, -23.0, FLOOR), (b, -9.0, FLOOR + 24.0), "7a736c", root)


# --------------------------------------------------------------------------------- the models ---


@dataclass(frozen=True)
class Crew:
    paint: object
    of_van: object
    of_site: object
    steps: dict


CREWS = {
    "cable": Crew(WHITE_VAN, cable_van, cable_site, CABLE_STEPS),
    "power": Crew(YELLOW_VAN, power_van, power_site, POWER_STEPS),
}
GONE, STILL = "gone", "still"
STANDING = {"ladder", "ladder_rung", "rack", "bench", "steps", "wrench_grip", "wrench_head"}
STANDING |= {"drum_plate", "drum_stand", "drum_axle", "cable", "spool_plate"}
STANDING |= {"cabinet", "cabinet_top", "cabinet_door", "cabinet_foot", "generator", "generator_top", "lamp", "lamp_arm"}
STANDING |= {"power_cable", "roll", "transformer", "chest", "reel_plate", "worker_leg", "worker_skirt", "worker_shoe"}


@dataclass(frozen=True)
class Model(repair.Model):
    crew: str = ""


BEHIND = {way: repair.CANVASES[way] for way in ("east", "west", "north")}
AHEAD = {"south": repair.CANVASES["south"]}
MODELS = {}
for _crew in CREWS:
    MODELS[f"repair_van_{_crew}"] = Model(BEHIND, crew=_crew)
    MODELS[f"repair_van_{_crew}_ahead"] = Model(AHEAD, ahead=True, crew=_crew)

# The part of each picture a step is rendered in: the site and what stands at it.
PARTS = {"east": (0, 28, 64, 104), "west": (136, 28, 200, 104), "north": (0, 100, 72, 192), "south": (0, 100, 72, 192)}


def build(step, model):
    crew = CREWS[model.crew]
    root = repair.shell(crew.paint)
    crew.of_van(root)
    place = site.Place(root, (repair.NOSE if model.ahead else repair.TAIL, 0.0, 0.0), 180.0 if model.ahead else 0.0)
    crew.of_site(place, model.ahead, None if step == GONE else crew.steps[step])
    site.rimmed(root, site.STANDING | repair.STANDING | STANDING)
    for mesh in {part.data for part in root.children if part.type == "MESH"}:
        mesh.transform(Matrix.Translation((-sum(model.ends) / 2.0, 0.0, 0.0)))
    return root


def shadowed(press, name, ways, out):
    """The long shadow of a model with its worker standing still, pressed as the sewer crew's, and where it is laid."""
    model = MODELS[name]
    repair.build = functools.partial(build, STILL)
    style, folder = van.cut.STYLES["street"], out / name / "shadow"
    car.TONES, car.FOLD, car.OUTLINE, car.VIEWS = style.tones, style.fold, style.outside, ways
    folder.mkdir(parents=True, exist_ok=True)
    pressed = functools.partial(repair.pressed_build, model)
    report = {"shadow": press.shadows(van.police, pressed, {way: (way, False) for way in ways}, folder)}
    for way in ways:
        (folder / f"police_car_{way}.png").replace(folder / f"{name}_{way}.png")
    (out / name / "report.json").write_text(json.dumps(report, indent=1) + "\n", encoding="utf-8")


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="crews.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--model", action="append", choices=tuple(MODELS), help="one model (repeatable; all)")
    parser.add_argument("--view", action="append", choices=repair.PARKED, help="one direction (repeatable; all)")
    parser.add_argument("--step", action="append", help="one step of the crew's worker (repeatable; all)")
    parser.add_argument("--scale", type=int, default=16, help="times the game's size it is rendered at (16)")
    parser.add_argument("--shadow", action="store_true", help="write the long shadows instead of the pictures")
    options = parser.parse_args(given)
    press = mail.sized()
    car.set_up = mail.lined(car.set_up)
    car.lowest_row = site.lowest_row
    repair.MODELS = MODELS
    for crew in CREWS.values():
        for step in crew.steps.values():
            pose(step, 0, 1)  # stops before anything is rendered when a hand cannot reach
    for name in options.model or MODELS:
        model = MODELS[name]
        ways = {way: canvas for way, canvas in model.canvases.items() if way in (options.view or model.canvases)}
        if options.shadow:
            if ways:
                shadowed(press, name, ways, options.out.resolve())
            continue
        for step in options.step or (GONE, *CREWS[model.crew].steps):
            climber.held = lambda step: setattr(repair, "build", functools.partial(build, step))
            for way, (_heading, wide, high, _empty) in model.canvases.items():
                climber.WINDOWS[name, way] = (0, 0, wide, high) if step in (GONE, STILL) else PARTS[way]
            if ways:
                climber.rendered(name, step, ways, options.out.resolve(), options.scale)
            print(f"{name} {step}: done", flush=True)


main()
