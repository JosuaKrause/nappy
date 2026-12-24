"""The two who may work at the dug-up sidewalk: one digs in the trench, one leans on his shovel and looks on.

Each is the repair crews' worker, the crowd's modelled pedestrian in a hard hat and a vest (`work_site.py` of
`quiet-bunny-sewer-repair-van-real-size-2026-12-21`, `worker.py` of `silver-alpaca-the-worker-goes-up-and-down-2026-12-21`), run from there. How
the bones follow the hips, the feet and the hands is that of the cable crew's worker. Both feet stay where they are planted.

A worker's own ways: x ahead of him, y to his left, z over the ground he stands on. A `Step` says where his hips, feet and hands are.
"""

import functools
import math
import sys
import types
from dataclasses import dataclass, replace
from pathlib import Path

import bpy

EVIDENCE = Path(__file__).resolve().parent.parent


def script(path):
    """A script of another record as a module, without its closing call of its own `main()`."""
    module = types.ModuleType(path.stem)
    module.__file__ = str(path)
    sys.modules[module.__name__] = module
    exec(compile(path.read_text(encoding="utf-8").removesuffix("main()\n"), str(path), "exec"), module.__dict__)
    return module


climber = script(EVIDENCE / "silver-alpaca-the-worker-goes-up-and-down-2026-12-21" / "worker.py")
site, car = climber.site, climber.car
walker, Matrix, Vector = site.walker, site.Matrix, site.Vector
ELBOWS = Vector((-0.5, 0.7, -0.6))  # an elbow points back, out and down


@dataclass(frozen=True)
class Step:
    hips: tuple
    lean: float
    right: tuple
    left: tuple | None = None  # None: as far down the shovel's shaft as it reaches
    feet: tuple = ((-3.6, 1.9, 0.0), (3.4, 1.9, 0.0))  # the right and the left ankle: ahead, over the ground, the sole's turn
    look: float = 0.0  # degrees his head is turned to his left
    nod: float = 0.0
    twist: float = 0.0  # degrees his chest is turned to his left
    blade: tuple | None = None  # what the shovel points at from his right hand, on its grip; it is `SHOVEL` long
    load: float = 0.0  # how full the blade is


def mixed(a, b, t):
    """A step a share of the way from one to another."""

    def of(p, q):
        if p is None or q is None:
            return p if t < 0.5 else q
        return tuple(of(m, n) for m, n in zip(p, q, strict=True)) if isinstance(p, tuple) else p + (q - p) * t

    return Step(**{name: of(getattr(a, name), getattr(b, name)) for name in Step.__dataclass_fields__})


SHOVEL, LOWEST = 28.0, 12.0  # 1.1 m from the grip to the blade's end, and how far down the shaft the other hand goes at most


def tip_of(step):
    grip = Vector(step.right)
    return grip + (Vector(step.blade) - grip).normalized() * SHOVEL


def left_hand(step, shoulder):
    if step.left is not None:
        return Vector(step.left)
    grip = Vector(step.right)
    way, reach = (tip_of(step) - grip).normalized(), walker.UPPER_ARM + walker.FORE_ARM - 0.3
    along = LOWEST
    while along > 4.0 and (grip + way * along - shoulder).length > reach:
        along -= 0.05
    held = grip + way * along
    off = (held - shoulder).length - reach
    if off > 1.2:  # less is a glove's width
        raise SystemExit(f"{step}: the left hand is {off:.1f} short of the shaft")
    return shoulder + (held - shoulder).normalized() * reach if off > 0 else held


def pose(step, _frame, _frames):
    """The walker's bones as the step has them."""
    w, moves = walker, {}

    def move(name, start, to, turned):
        moves[name] = Matrix.Translation(to) @ turned @ Matrix.Translation(-Vector(start))

    rest = Vector((0, 0, w.HIP_REST))
    move("pelvis", rest, Vector(step.hips), Matrix.Identity(4))
    waist, neck = rest + Vector((0, 0, 2.0)), Vector((0, 0, w.NECK))
    move("chest", waist, moves["pelvis"] @ waist, w.turn("Z", step.twist) @ w.turn("Y", step.lean))
    move("head", neck, moves["chest"] @ neck, w.turn("Z", step.look) @ w.turn("Y", step.nod))
    for name, side, foot, hand in (("R", -1.0, step.feet[0], step.right), ("L", 1.0, step.feet[1], None)):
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
        reach = (Vector(hand) if hand else left_hand(step, start)) - start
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


SLEEVES = {"digs": ("4c5a4c", "4a5570"), "looks": ("7a4a42", "5b5448")}  # the shirt's and the trousers' color


def body(who, step, at, turned, down):
    """The parts of him as (name, color, points, faces), standing at (x, y) on ground `down` below the street."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    named = {}

    def material(_name, code, flat=False):
        key = f"#{code}"
        if key not in named:
            named[key] = bpy.data.materials.new(key)
        return named[key]

    kept = car.material
    car.material = material
    bpy.data.collections.new(car.UNLINED)
    root = bpy.data.objects.new("root", None)
    bpy.context.collection.objects.link(root)
    place = site.Place(root, (at[0], at[1], -down), turned)
    site.pose, site.between = functools.partial(pose, step), climber.AS_IT_IS["between"]
    sleeve, trousers = SLEEVES[who]
    site.SLEEVE, site.GLOVE, site.DEPTHS, site.DAYLIGHT = sleeve, climber.GLOVE, (200.0, -200.0), (1.0,)
    climber.AS_IT_IS["worker"](place, 0.0)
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
            whole.materials.clear()
            whole.materials.append(material("", colors[name]))
            made = bpy.data.objects.new(f"worker_{name}", whole)
            made.parent = root
    parts = []
    for part in [one for one in bpy.data.objects if one.parent == root and one.type == "MESH"]:
        mesh = part.data
        to = part.matrix_basis
        points = [tuple(to @ v.co) for v in mesh.vertices]
        by = {}
        for face in mesh.polygons:
            by.setdefault(mesh.materials[face.material_index].name.removeprefix("#")[:6], []).append(tuple(face.vertices))
        parts += [(part.name.split(".")[0], color, points, faces) for color, faces in by.items()]
    car.material = kept
    return parts, place.to


def shovel(scene, step, to):
    """The shovel from his right hand, at its grip, through his left to its blade."""
    grip, tip = Vector(step.right), tip_of(step)
    way = (tip - grip).normalized()
    neck = tip - way * 9.0
    over = Vector((0, 0, 1)) - way * way.z
    over = over.normalized() if over.length > 0.05 else Vector((1.0, 0, 0))
    side = way.cross(over)

    def at(p):
        return tuple(to @ p)

    scene.thing(2.5, 1)
    scene.tube([at(grip - way * 1.5), at(neck)], 0.75, "c39a58", 10)
    scene.thing(2, 1)
    scene.tube([at(grip - way * 1.5 - side * 2.0), at(grip - way * 1.5 + side * 2.0)], 0.75, "4b4a4c", 8)
    scene.thing(2.5, 1)
    ring = [(0.0, -1.2), (1.4, -3.4), (6.6, -3.3), (9.2, 0.0), (6.6, 3.3), (1.4, 3.4), (0.0, 1.2)]
    points = [at(neck + way * u + side * v + over * (h + 0.10 * abs(v))) for h in (-0.35, 0.35) for u, v in ring]
    faces = [tuple(range(7))[::-1], tuple(range(7, 14)), *((k, (k + 1) % 7, 7 + (k + 1) % 7, 7 + k) for k in range(7))]
    scene.add(points, faces, "8a95a4")
    if step.load > 0.05:
        scene.thing(2, 1)
        x, y, z = at(neck + way * 4.6 + over * 1.0)
        scene.ball((x, y, z), (3.6 * step.load, 3.2 * step.load, 2.4 * step.load), "80624a", flat=0.4, around=12, down=8)


def stand(scene, who, step, at, turned, down, parts):
    """Puts him, gathered by `body()`, into a scene."""
    made, to = parts
    order = {"worker_leg": 1, "worker_skirt": 1, "worker_shoe": 2, "worker_coat": 3, "worker_hem": 3, "vest_band": 3, "worker_sleeve": 4,
             "worker_hand": 5, "worker_face": 6, "worker_ear": 6, "eye": 6, "hat": 7, "hat_brim": 7, "hat_ridge": 7}  # fmt: skip
    numbers = {}
    for name, color, points, faces in made:
        group = order.get(name, 8)
        if group not in numbers:
            scene.thing(2.5, 1.2)
            numbers[group] = scene.now
        scene.now = numbers[group]
        scene.add(points, faces, color, True)
    if step.blade:
        shovel(scene, step, to)


# -------------------------------------------------------------------------------- the one who digs ---

READY = Step(hips=(0.0, 0.0, 19.4), lean=26.0, twist=-26.0, right=(3.4, -4.4, 21.6), blade=(20.0, 3.4, 3.4), look=14.0, nod=10.0)
PUSHED = replace(READY, hips=(1.8, 0.0, 17.6), lean=36.0, right=(5.4, -3.2, 20.4), blade=(22.6, 3.4, -1.4), nod=12.0)
PRIED = replace(PUSHED, hips=(-0.6, 0.0, 17.2), lean=30.0, right=(2.6, -3.6, 17.4), blade=(24.0, 3.0, 3.6), load=1.0)
LIFTED = replace(READY, hips=(-0.8, 0.0, 19.8), lean=14.0, twist=-20.0, right=(2.2, -4.6, 19.6), blade=(29.0, 1.0, 25.4), nod=2.0, load=1.0)
THROWN = replace(READY, hips=(1.8, 0.0, 19.6), lean=20.0, twist=-30.0, right=(6.4, -4.0, 22.6), blade=(32.0, 3.0, 34.4), nod=-4.0, load=1.0)
EMPTY = replace(THROWN, right=(6.2, -4.0, 21.8), blade=(32.0, 3.0, 29.0), load=0.0)
RESTS = Step(hips=(-0.6, 0.0, 20.3), lean=4.0, right=(7.4, -2.2, 27.4), left=(7.8, 1.6, 26.2), blade=(10.6, 0.6, 0.0), nod=-2.0)
BREATHES = replace(RESTS, lean=6.0, nod=0.0)
LOOKS_UP = replace(RESTS, look=34.0, nod=-8.0)
# (what he comes to, how many pictures of 50 ms it takes, how many he stays)
ROUND_OF_ONE = ((PUSHED, 9, 3), (PRIED, 8, 2), (LIFTED, 10, 2), (THROWN, 6, 0), (EMPTY, 3, 3), (READY, 12, 3))
DIGS = (READY, (*ROUND_OF_ONE, *ROUND_OF_ONE, (RESTS, 12, 8), (LOOKS_UP, 8, 16), (RESTS, 8, 4), (BREATHES, 10, 2), (RESTS, 10, 2), (READY, 12, 2)))

# -------------------------------------------------------------------------- the one who looks on ---

LEANS = Step(hips=(0.4, -0.5, 20.4), lean=9.0, right=(7.8, -1.8, 28.6), left=(8.2, 2.0, 28.2), blade=(12.0, 0.4, 0.0), nod=12.0,
             feet=((-2.0, 1.9, 0.0), (2.6, 1.9, 0.0)))  # fmt: skip
EASES = replace(LEANS, hips=(0.0, 0.6, 20.5), lean=11.0, nod=10.0)
TURNS = replace(LEANS, look=-38.0, nod=0.0)
NODS = replace(LEANS, nod=20.0)
WIPES_1 = replace(LEANS, lean=6.0, left=(7.4, 5.0, 32.0), nod=2.0)
WIPES_2 = replace(WIPES_1, left=(6.9, 2.6, 37.0), nod=-2.0)
WIPES_3 = replace(WIPES_1, left=(6.4, 5.4, 36.6), nod=-2.0)
LOOKS = (LEANS, ((LEANS, 0, 10), (NODS, 6, 2), (LEANS, 6, 34), (EASES, 14, 22), (TURNS, 12, 30), (LEANS, 12, 10), (WIPES_1, 9, 0),
                 (WIPES_2, 6, 2), (WIPES_3, 8, 2), (WIPES_1, 6, 0), (LEANS, 9, 16)))  # fmt: skip
WORKERS, PACE = {"digs": DIGS, "looks": LOOKS}, {"digs": 1, "looks": 2}


def eased(t):
    return t * t * (3.0 - 2.0 * t)


def steps(who):
    """His round: every different picture once, and for each 50 ms which of them shows."""
    at, moves = WORKERS[who]
    made, shown = [at], [0]
    for to, over, stays in moves:
        for n in range(1, over + 1):
            if n % PACE[who] and n != over:  # a slow move takes a picture every 100 ms
                shown.append(shown[-1])
                continue
            step = to if n == over else mixed(at, to, eased(n / over))
            pose(step, 0, 1)  # stops where an arm or a leg is too short for it
            if step not in made:
                made.append(step)
            shown.append(made.index(step))
        shown += [shown[-1]] * stays
        at = to
    return made, shown[1:]
