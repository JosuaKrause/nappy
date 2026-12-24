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

import digging
import earth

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
    low: float = 12.0  # how far down the shaft his left hand goes at most
    swing: float = 0.0  # degrees he, his hands and the shovel are turned to his left over planted feet


def aimed(step):
    """The step with its swing worked in."""
    if not step.swing:
        return step
    turn = Matrix.Rotation(math.radians(step.swing), 3, "Z")
    spots = {name: tuple(turn @ Vector(at)) for name in ("right", "left", "blade") if (at := getattr(step, name)) is not None}
    return replace(step, twist=step.twist + 0.8 * step.swing, look=step.look + step.swing, swing=0.0, **spots)


def mixed(a, b, t):
    """A step a share of the way from one to another."""

    def of(p, q):
        if p is None or q is None:
            return p if t < 0.5 else q
        return tuple(of(m, n) for m, n in zip(p, q, strict=True)) if isinstance(p, tuple) else p + (q - p) * t

    return Step(**{name: of(getattr(a, name), getattr(b, name)) for name in Step.__dataclass_fields__})


SHOVEL, BLADE = 28.0, 9.0  # 1.1 m from the grip to the blade's end, 0.37 m of it the blade


def tip_of(step):
    grip = Vector(step.right)
    return grip + (Vector(step.blade) - grip).normalized() * SHOVEL


def blade_of(step):
    """The blade's place in his own ways: from the middle of its upper edge x runs to its end, y across it and z over it."""
    grip, tip = Vector(step.right), tip_of(step)
    way = (tip - grip).normalized()
    over = Vector((0, 0, 1)) - way * way.z
    over = over.normalized() if over.length > 0.05 else Vector((1.0, 0, 0))
    return Matrix.Translation(tip - way * BLADE) @ Matrix((way, over.cross(way), over)).transposed().to_4x4()


def left_hand(step, shoulder):
    if step.left is not None:
        return Vector(step.left)
    grip = Vector(step.right)
    way, reach = (tip_of(step) - grip).normalized(), walker.UPPER_ARM + walker.FORE_ARM - 0.3
    along = step.low
    while along > min(3.0, step.low) and (grip + way * along - shoulder).length > reach:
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
    grip, blade = Vector(step.right), blade_of(step)
    neck, side = blade.to_translation(), blade.to_3x3() @ Vector((0, 1, 0))
    way = (neck - grip).normalized()

    def at(p):
        return tuple(to @ p)

    scene.thing(2.5, 1)
    scene.tube([at(grip - way * 1.5), at(neck)], 0.75, "c39a58", 10)
    scene.thing(2, 1)
    scene.tube([at(grip - way * 1.5 - side * 2.0), at(grip - way * 1.5 + side * 2.0)], 0.75, "4b4a4c", 8)
    scene.thing(2.5, 1)
    ring = [(0.0, -1.2), (1.4, -3.4), (6.6, -3.3), (9.2, 0.0), (6.6, 3.3), (1.4, 3.4), (0.0, 1.2)]
    points = [at(blade @ Vector((u, v, h + 0.10 * abs(v)))) for h in (-0.35, 0.35) for u, v in ring]
    faces = [tuple(range(7))[::-1], tuple(range(7, 14)), *((k, (k + 1) % 7, 7 + (k + 1) % 7, 7 + k) for k in range(7))]
    scene.add(points, faces, "8a95a4")


def stand(scene, who, step, parts):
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

# In his own ways, the shovel straight ahead of him; `swing` turns it to where he digs and to the heap.
READY = Step(hips=(0.2, 0.0, 20.2), lean=16.0, twist=-20.0, right=(4.6, -3.6, 26.6), blade=(20.6, 2.0, 6.4), nod=12.0)
SET = replace(READY, hips=(1.4, 0.0, 19.6), lean=20.0, right=(6.4, -3.4, 26.4), blade=(21.0, 2.0, 2.8), nod=14.0)
IN = replace(SET, hips=(4.0, 0.0, 17.2), lean=36.0, right=(10.0, -3.0, 20.0), blade=(24.2, 2.0, -3.8), nod=20.0)
PRIED = replace(IN, hips=(0.4, 0.0, 16.0), lean=44.0, twist=-32.0, right=(4.6, -4.4, 14.4), blade=(27.0, 2.0, 0.2), nod=20.0)
SCOOPED = replace(PRIED, hips=(-0.6, 0.0, 17.2), lean=38.0, twist=-38.0, right=(1.6, -5.6, 14.8), blade=(27.0, 2.0, 9.0), nod=14.0)
LIFTED = replace(READY, hips=(-1.0, 0.0, 19.6), lean=22.0, twist=-40.0, right=(1.2, -5.8, 18.6), blade=(27.6, 2.0, 19.8), nod=8.0)
WOUND = replace(LIFTED, hips=(-1.6, 0.0, 18.8), lean=24.0, twist=-42.0, right=(0.4, -6.2, 17.6), blade=(27.0, 2.0, 17.6), nod=6.0)
THROWN = replace(READY, hips=(2.6, 0.0, 20.0), lean=18.0, twist=-26.0, right=(7.2, -4.6, 22.6), blade=(31.0, 2.0, 36.0), nod=-2.0)
FOLLOWED = replace(THROWN, hips=(2.2, 0.0, 19.8), right=(6.8, -4.6, 21.8), blade=(31.6, 2.0, 30.0), nod=0.0)
RESTS = Step(hips=(-0.6, 0.0, 20.3), lean=4.0, right=(7.4, -2.2, 27.8), blade=(10.6, 0.6, 0.0), nod=-2.0, low=2.6)
BREATHES = replace(RESTS, lean=6.0, nod=0.0)
LOOKS_UP = replace(RESTS, look=34.0, nod=-8.0)
FLIES = {"dug_up_across": 9, "dug_up_up": 10}  # how many pictures a clump is in the air


def dug(name):
    """The digger's round on one site, as (step, earth) for each 50 ms, his place on it and the heading he has there."""
    site_, moments = digging.SITES[name], []
    x, y, heading = site_.digs
    place = Matrix.Translation((x, y, -digging.DEEP)) @ Matrix.Rotation(math.radians(heading), 4, "Z")
    keys, thrown, at = [], [], 0  # (when, what he does there, whether he stops there)

    def comes(step, over, stays=0, through=False):
        nonlocal at
        at += over
        keys.append((at, step, not through))
        if stays:
            at += stays
            keys.append((at, step, True))
        return at

    def swung(step, degrees):
        return replace(step, swing=step.swing + degrees)

    starts = swung(READY, site_.shovelfuls[0][0])
    keys.append((0, starts, True))
    for n, (side, to) in enumerate(site_.shovelfuls):
        there = math.degrees(math.atan2(to[1] - y, to[0] - x)) - heading
        there = (there + 180.0) % 360.0 - 180.0
        comes(swung(SET, side), 5)
        breaks = comes(swung(IN, side), 7, 3)
        comes(swung(PRIED, side), 9, through=True)
        out = comes(swung(SCOOPED, side), 5, through=True)
        comes(swung(LIFTED, side), 6, through=True)
        far = abs(there - side) > 20.0  # then he turns to the heap first, and else he draws the shovel back
        winds = comes(swung(WOUND, side + (there - side) * (0.5 if far else -0.12)), 6, 1)
        comes(swung(THROWN, there), 8)
        comes(swung(FOLLOWED, there), 4, 3)
        comes(swung(READY, site_.shovelfuls[1][0]) if n == 0 else swung(READY, side), 12, 1)
        spot = place @ Matrix.Rotation(math.radians(side), 4, "Z") @ Vector((23.0, 0.0, 0.0))
        leaves = winds + 5
        thrown.append((breaks, out, leaves, leaves + FLIES[name], (spot.x, spot.y), to))
    for step, over, stays in ((RESTS, 12, 8), (LOOKS_UP, 8, 14), (RESTS, 8, 4), (BREATHES, 8, 2), (starts, 12, 0)):
        comes(step, over, stays)
    first, second = (120, 172), (156, 210)  # while he rests
    shovelfuls = [earth.Shovelful(*one[:4], settles=when, fills=when, dug=one[4], to=one[5])
                  for one, when in zip(thrown, (first, second), strict=True)]  # fmt: skip

    def step_at(n):
        return aimed(moved(keys, n))

    def blade(n):
        return place @ blade_of(step_at(n))

    for n in range(at):
        held = n - n % 2 if n > first[0] else n  # what settles moves every 100 ms
        moments.append((step_at(n), earth.state(site_, shovelfuls, held, blade, math.radians(heading) + 0.5)))
    return moments, shovelfuls


def moved(keys, n):
    """What he does at picture `n`: smoothly from key to key, at rest where he stops and going on where he does not."""
    k = max(i for i, key in enumerate(keys[:-1]) if key[0] <= n)
    (t0, a, stops_a), (t1, b, stops_b) = keys[k], keys[k + 1]
    long = t1 - t0
    t = (n - t0) / long

    def pace(i):  # how much a value changes in one picture there
        (before, p, _), (after, q, _) = keys[i - 1], keys[i + 1]
        return lambda of: (of(q) - of(p)) / (after - before)

    def value(of):
        p, q = of(a), of(b)
        va = 0.0 if stops_a else pace(k)(of) * long
        vb = 0.0 if stops_b else pace(k + 1)(of) * long
        return (2 * t**3 - 3 * t**2 + 1) * p + (t**3 - 2 * t**2 + t) * va + (3 * t**2 - 2 * t**3) * q + (t**3 - t**2) * vb

    made = {}
    for name in ("hips", "right", "blade"):
        made[name] = tuple(round(value(lambda s, name=name, i=i: getattr(s, name)[i]), 3) for i in range(3))
    for name in ("lean", "look", "nod", "twist", "low", "swing"):
        made[name] = round(value(lambda s, name=name: getattr(s, name)), 3)
    return replace(a, **made)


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
WORKERS = ("digs", "looks")
PACE = 2  # a slow move of his takes a picture every 100 ms


def eased(t):
    return t * t * (3.0 - 2.0 * t)


def steps(who, name):
    """His round on a site: every different picture once, as what he does and the earth he moves, and for each 50 ms which of them shows."""
    if who == "digs":
        moments, _shovelfuls = dug(name)
        made = list(dict.fromkeys(moments))
        for step, _earth in made:
            pose(step, 0, 1)  # stops where an arm or a leg is too short for it
        return made, [made.index(moment) for moment in moments]
    at, moves = LOOKS
    made, shown = [at], [0]
    for to, over, stays in moves:
        for n in range(1, over + 1):
            if n % PACE and n != over:
                shown.append(shown[-1])
                continue
            step = to if n == over else mixed(at, to, eased(n / over))
            pose(step, 0, 1)
            if step not in made:
                made.append(step)
            shown.append(made.index(step))
        shown += [shown[-1]] * stays
        at = to
    return [(step, None) for step in made], shown[1:]
