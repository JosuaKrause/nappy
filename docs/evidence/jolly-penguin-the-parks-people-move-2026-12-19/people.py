"""Models the people of a park in the poses a small motion needs, and renders them at the game's size.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python-exit-code 1 --python people.py -- --out DIR [--only PART ...]

Three kinds of people: who sits on a bench, who stands on the grass, and a child on the sand. The grown-ups are the
crowd's modelled pedestrian (`walker.py`, speckled-magpie) in the seat of `bench.py` (dappled-gecko), whose camera,
light, lines and colors this script takes over. The child is built here, with a child's measures.

A person is put together from three pictures, so that a small motion changes one of them and nobody needs a picture of
every motion in every pose:

- `<kind>_<way>_<pose>_coat.png`, the coat, in greys for the game to tint, the same for everybody;
- `<kind>_<way>_<pose>_trim_<who>.png`, the hands, legs and shoes of one person;
- `head_<way>_<who>_<look>.png`, the head of that person: `open`, `shut`, or turned a little to either side.

`<way>` is the way the person faces on the map. `people.json` has the canvases, their ground points and, for every coat,
where its head goes. `_shadow.png` are the shadows, and `bench_<way>_before.png` is what of the bench stands before who
sits on it, seen from that side. `child_<way>_stands` and `child_<way>_steps_<n>` are the child on foot, and
`child_<way>_<play>_left.png` is what it leaves on the sand. `park_bench.png` is the bench as short as the game's.

`--game ART` then installs what the game shows of them, cut to what is on them, into `ART/park-people/` and
`ART/long-shadows/`, with the canvases, the ground points and the heads' places in `ART/park-people/places.json`.
"""

import argparse
import importlib.util
import itertools
import json
import math
import sys
from pathlib import Path

import bpy
import numpy as np
from mathutils import Matrix, Vector

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
spec = importlib.util.spec_from_file_location(
    "bench", EVIDENCE / "dappled-gecko-bench-from-the-side-2026-12-19" / "bench.py"
)
seat = importlib.util.module_from_spec(spec)
spec.loader.exec_module(seat)
corner, walkers, walker = seat.corner, seat.walkers, seat.walker

SCALE = 16  # times the game's size everything is rendered at
WAYS = {"south": -90.0, "east": 0.0, "west": 180.0, "north": 90.0}
BREATH = 1.0 / corner.C  # how far the chest rises: a pixel of the picture

# Each kind's canvas and the pixel of it over the person's own point on the ground.
CANVAS = {"sitter": ((48, 46), (24, 33)), "stander": ((26, 42), (13, 35)), "child": ((32, 32), (16, 20))}
CANVAS |= {"foot": ((30, 38), (15, 28))}  # the child on foot
HEAD_CANVAS = ((18, 24), (9, 10))
SHADOW_CANVAS = {"sitter": ((58, 48), (40, 18)), "stander": ((38, 31), (26, 7)), "child": ((36, 34), (24, 14))}
SHADOW_CANVAS |= {"foot": ((38, 31), (26, 10))}
# The game's bench is 30 pixels long with its legs 12 from the middle, and so is this one; its canvases as above.
SHORT = {"half": 15.0, "ends": 12.6, "canvas": ((34, 34), (17, 25)), "shadow": ((64, 48), (44, 18))}

# ---------------------------------------------------------------- who they are ---

# The skin, the hair and how it is cut, the trousers and the shoes. The coats are the game's to tint.
GROWN = {
    "brown": {"skin": "d9a878", "hair": "3a2b26", "cut": "short", "legs": "3c4560", "shoes": "2f2a2c"},
    "gray": {"skin": "e0b48a", "hair": "b3aca6", "cut": "thin", "legs": "5c5248", "shoes": "3b3029"},
    "long": {"skin": "dfae82", "hair": "8f6a3c", "cut": "long", "legs": "6b4a52", "shoes": "2f2a2c"},
    "curls": {"skin": "8c5c3d", "hair": "2a2226", "cut": "curls", "legs": "55605a", "shoes": "8a7d6b"},
}
SMALL = {
    "fair": {"skin": "e3b48c", "hair": "a87c44", "cut": "short", "legs": "5b6b8a", "shoes": "7c4238"},
    "tails": {"skin": "c48f63", "hair": "3d2a22", "cut": "tails", "legs": "7a5a6e", "shoes": "3b4a5c"},
}
EVERYBODY = GROWN | SMALL
# How a grown-up holds the arms while standing.
ARMS = {"brown": "loose", "gray": "cup", "long": "cup", "curls": "loose"}
LOOKS = {"open": 0.0, "shut": 0.0, "left": 32.0, "right": -32.0}
EYE_SHOWS = 62.0  # an eye further round the head than this from the viewer is a speck on its edge, and left out

# ---------------------------------------------------------------- meshes ---


def put(name, vertices, faces, color, group, coat=False, flat=False, smooth=True):
    """A still piece of a person. A line is drawn where one `group` passes in front of another."""
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([tuple(v) for v in vertices], [], faces)
    mesh.validate()
    outward(mesh)
    if smooth:
        mesh.shade_smooth()
    mesh.materials.append(stuff(color, flat))
    made = bpy.data.objects.new(name, mesh)
    made["coat"], made["group"] = coat, group
    bpy.context.collection.objects.link(made)
    return made


def outward(mesh):
    """Turns every face outward."""
    work = walker.bmesh.new()
    work.from_mesh(mesh)
    walker.bmesh.ops.recalc_face_normals(work, faces=work.faces)
    work.to_mesh(mesh)
    work.free()


STUFF = {}


def stuff(color, flat=False):
    """One material a color."""
    if (color, flat) not in STUFF:
        STUFF[color, flat] = walker.material(f"{color}{' flat' if flat else ''}", color, flat)
    return STUFF[color, flat]


def egg(name, middle, radii, color, group, reach=None, around=96, **more):
    """An egg. `reach` takes a direction from its middle and says how much of the radii it has there."""
    down = around * 5 // 8
    points = [(0.0, 0.0, 1.0)]
    for i in range(1, down):
        a = math.pi * i / down
        points += [
            (math.sin(a) * math.cos(math.tau * j / around), math.sin(a) * math.sin(math.tau * j / around), math.cos(a))
            for j in range(around)
        ]
    points.append((0.0, 0.0, -1.0))
    last = len(points) - 1
    faces = [(0, 1 + j, 1 + (j + 1) % around) for j in range(around)]
    for i in range(down - 2):
        r, s = 1 + i * around, 1 + (i + 1) * around
        faces += [(r + j, s + j, s + (j + 1) % around, r + (j + 1) % around) for j in range(around)]
    r = 1 + (down - 2) * around
    faces += [(r + j, last, r + (j + 1) % around) for j in range(around)]
    made = []
    for p in points:
        way = Vector(p)
        share = reach(way) if reach else 1.0
        made.append([m + q * c * share for m, q, c in zip(middle, radii, way, strict=True)])
    return put(name, made, faces, color, group, **more)


def limb(name, path, radii, color, group, sides=20, **more):
    """A round limb through points, its ends closed and rounded, as thick at each as `radii` says. A radius may be a
    pair: up and down, then side to side."""
    path = [Vector(p) for p in path]
    radii = [r if isinstance(r, tuple) else (r, r) for r in radii]
    first, last = (path[0] - path[1]).normalized(), (path[-1] - path[-2]).normalized()
    tips = [(path[0] + first * min(radii[0]) * s, [r * c for r in radii[0]]) for s, c in ((0.95, 0.3), (0.6, 0.8))]
    ends = [(path[-1] + last * min(radii[-1]) * s, [r * c for r in radii[-1]]) for s, c in ((0.6, 0.8), (0.95, 0.3))]
    rings = [*tips, *zip(path, radii, strict=True), *ends]
    vertices, side = [], Vector((0.0, 1.0, 0.0))
    for i, (at, (up, wide)) in enumerate(rings):
        along = (rings[min(i + 1, len(rings) - 1)][0] - rings[max(i - 1, 0)][0]).normalized()
        across = (side - along * side.dot(along)).normalized()
        over = along.cross(across)
        for k in range(sides):
            turn = math.tau * k / sides
            vertices.append(at + across * math.cos(turn) * wide + over * math.sin(turn) * up)
    n = len(rings)
    faces = [
        (r * sides + i, r * sides + (i + 1) % sides, (r + 1) * sides + (i + 1) % sides, (r + 1) * sides + i)
        for r in range(n - 1)
        for i in range(sides)
    ]
    faces += [tuple(range(sides)), tuple((n - 1) * sides + i for i in range(sides))]
    return put(name, vertices, faces, color, group, **more)


def drum(name, middle, rings, color, group, sides=24, **more):
    """Something round that stands: `rings` are its radius and its height, from below."""
    x, y = middle
    path = [(x + r * math.cos(math.tau * i / sides), y + r * math.sin(math.tau * i / sides), z)
            for r, z in rings for i in range(sides)]  # fmt: skip
    n = len(rings)
    faces = [
        (r * sides + i, r * sides + (i + 1) % sides, (r + 1) * sides + (i + 1) % sides, (r + 1) * sides + i)
        for r in range(n - 1)
        for i in range(sides)
    ]
    faces += [tuple(range(sides)), tuple((n - 1) * sides + i for i in range(sides))]
    return put(name, path, faces, color, group, **{"smooth": False} | more)


# ---------------------------------------------------------------- the head ---

ramp = walker.ramp


def hair_line(cut, seen):
    """How much of the hair's egg there is in a direction from its middle. It sinks under the skin below a line that runs
    along the brow, over the ear and down to the nape. `seen` is the side of the head the viewer sees: the camera looks
    down, so from the side the hair at the temple is cut back, or it would cover the eye."""
    brow = {"thin": 0.90, "curls": 0.95}.get(cut, 0.72)
    slope = 0.15 if seen == "side" else -0.2
    temple = (0.0, 0.2) if seen == "side" else (0.15, 0.3)

    def reach(way):
        if seen == "behind":
            return walkers.hair_behind(way)
        edge = brow + slope * abs(way.y)
        line = -0.15 + 0.68 * ramp(way.x, -0.6, -0.3) + (edge - 0.53) * ramp(way.x, *temple)
        if cut == "long":  # over the ears
            line = -1.4 + (edge + 1.4) * ramp(way.x, *temple)
        return 1.0 - 0.2 * ramp((line - way.z) / 0.2, -0.2, 0.6)

    return reach


def head(who, look, off, size=1.0):
    """A head with its middle at the origin, facing +x. Nobody here wears the dark glasses the crowd has, whose lenses
    hide the eyes."""
    its = EVERYBODY[who]
    skin, cut = its["skin"], its["cut"]
    seen = seen_from(off)
    behind = seen == "behind"
    made = [egg("face", (0.2, 0.0, 0.0), (5.0, 5.0, 5.3), skin, "head", reach=walkers.nape if behind else None)]
    radii = (5.4, 5.4, 5.7)
    if cut == "curls":
        radii = (6.1, 6.1, 6.2)
    if cut == "thin":
        radii = (5.25, 5.25, 5.45)
    made.append(egg("hair", (0.0, 0.0, 0.1), radii, its["hair"], "head", reach=hair_line(cut, seen), around=128))

    def on_face(turn, height, out=0.15):
        round_it = 5.0 * math.sqrt(1.0 - (height / 5.3) ** 2) + out
        return (0.2 + round_it * math.cos(math.radians(turn)), round_it * math.sin(math.radians(turn)), height)

    large = 1.08 / size  # a child's eyes are as large as a grown-up's
    apart, sight = (45.0, 2.6) if seen == "side" else (24.0, 2.4)
    for side in (-1.0, 1.0):
        if cut != "long" and not behind:
            ear = walker.toned(skin, 0.88)
            made.append(egg("ear", (-0.5, side * 4.9, 1.4), (1.0, 0.6, 1.4), ear, "head", flat=True, around=24))
        if behind or abs(off + side * apart) > EYE_SHOWS:
            continue
        at = on_face(side * apart, sight, -0.1)
        if look == "shut":
            lid = walker.toned(skin, 0.62)
            at = on_face(side * apart, sight - 0.5, 0.0)
            made.append(egg("lid", at, (0.5, 1.1 * large, 0.4 * large), lid, "head", flat=True, around=24))
        else:
            made.append(egg("eye", at, (0.7, 0.95 * large, 1.2 * large), walker.EYE, "head", flat=True, around=24))
    if cut == "long" and seen == "front":  # what falls behind the neck is behind the coat too
        for side in (-1.0, 1.0):
            lock = [(-0.4, side * 4.7, 1.5), (0.0, side * 5.0, -2.5), (0.6, side * 4.7, -6.6)]
            made.append(limb("lock", lock, [(1.6, 1.0), (1.6, 1.2), (0.9, 0.8)], its["hair"], "head"))
    elif cut == "long":
        fall = [(-1.0, 0.0, 2.0), (-1.5, 0.0, -2.0), (-1.9, 0.0, -5.0), (-2.1, 0.0, -7.4)]
        made.append(limb("fall", fall, [(4.0, 5.3), (3.6, 5.5), (3.0, 5.4), (2.2, 4.7)], its["hair"], "head"))
    if cut == "tails":
        for side in (-1.0, 1.0):
            tail = [(-0.8, side * 5.0, -1.2), (0.0, side * 6.4, -3.4), (0.6, side * 6.2, -7.4)]
            made.append(limb("tail", tail, [0.9, 1.5, 0.8], its["hair"], "head"))
            made.append(egg("tie", (-0.7, side * 5.4, -1.8), (1.3, 1.1, 1.0), "b04a3a", "head", around=24))
    for part in made:
        part.data.transform(Matrix.Scale(size, 4))
    return made


def off_the_viewer(way, turned=0.0):
    """How far round a face is from the viewer, in degrees, to the left of the person above 0."""
    return (WAYS[way] + turned + 90.0 + 180.0) % 360.0 - 180.0


def seen_from(off):
    """The side of a head the viewer sees."""
    return "front" if abs(off) < 62.0 else "side" if abs(off) < 115.0 else "behind"


# ---------------------------------------------------------------- the grown-ups ---


def moves_of(how, breath=0.0):
    """Every bone's move from the pedestrian's rest for a pose, the chest raised by `breath`. As `bench.seated()`, which
    is for a seat alone, with the hips anywhere and a weight on one leg."""
    moves, turn = {}, walker.turn

    def move(name, start, to, turned):
        moves[name] = Matrix.Translation(to) @ turned.to_4x4() @ Matrix.Translation(-start)

    def hung(start, end):
        return Vector((0.0, 0.0, -1.0)).rotation_difference(end - start).to_matrix()

    rest = walker.HIP_REST
    lean, roll, tilt = how["lean"], how.get("roll", 0.0), how.get("tilt", 0.0)
    move("pelvis", Vector((0.0, 0.0, rest)), Vector(how["hips"]), turn("Y", how.get("sits", 0.0)) @ turn("X", roll))
    waist = Vector((0.0, 0.0, rest + 2.0))
    move("chest", waist, moves["pelvis"] @ waist, turn("Y", lean) @ turn("X", tilt))
    moves["chest"] = Matrix.Translation((0.0, 0.0, breath)) @ moves["chest"]
    neck = Vector((0.0, 0.0, walker.NECK))
    move("head", neck, moves["chest"] @ neck, Matrix.Identity(4))
    for name, side in (("R", -1.0), ("L", 1.0)):
        ankle, pole, tip = how["legs"][name]
        start = Vector((0.0, side * walker.HIP_WIDE, rest))
        hip, ankle = moves["pelvis"] @ start, Vector(ankle)
        knee = seat.middle_joint(hip, ankle, walker.THIGH, walker.SHIN, pole)
        move(f"thigh.{name}", start, hip, hung(hip, knee))
        move(f"shin.{name}", start - Vector((0.0, 0.0, walker.THIGH)), knee, hung(knee, ankle))
        move(f"foot.{name}", Vector((0.0, start.y, walker.ANKLE)), ankle, turn("Y", -tip))
        moves[f"toes.{name}"] = moves[f"foot.{name}"]
        wrist, pole = how["arms"][name]
        start = Vector((walker.SHOULDER.x, side * walker.SHOULDER.y, walker.SHOULDER.z))
        shoulder, wrist = moves["chest"] @ start, Vector(wrist)
        most = walker.UPPER_ARM + walker.FORE_ARM - 0.02
        if (wrist - shoulder).length > most:  # a chest that rises takes a nearly straight arm along
            wrist = shoulder + (wrist - shoulder).normalized() * most
        elbow = seat.middle_joint(shoulder, wrist, walker.UPPER_ARM, walker.FORE_ARM, pole)
        move(f"arm.{name}", start, shoulder, hung(shoulder, elbow))
        move(f"forearm.{name}", start - Vector((0.0, 0.0, walker.UPPER_ARM)), elbow, hung(elbow, wrist))
    return moves


def blended(one, other, share):
    """A pose on the way from one to another."""
    if isinstance(one, dict):
        return {key: blended(one[key], other[key], share) for key in one}
    if isinstance(one, tuple):
        return tuple(blended(a, b, share) for a, b in zip(one, other, strict=True))
    return one * (1.0 - share) + other * share


def seats():
    """The three ways of sitting of `bench.py`, and three pictures on the way from the first to each of the others."""
    made = {}
    for name, how in seat.POSES.items():
        made[name] = {
            "hips": (how["hip"], 0.0, seat.SEAT_TOP + seat.HIP),
            "lean": how["lean"],
            "sits": how["lean"] * 0.5,
            "legs": how["legs"],
            "arms": how["arms"],
        }
    for share in (1, 2, 3):
        made[f"to_lean_{share}"] = blended(made["rests"], made["leans"], share / 4.0)
        made[f"to_cross_{share}"] = blended(made["rests"], made["crosses"], share / 4.0)
    # The leg that crosses goes round the other knee and not through it.
    for share, ankle, tip in (
        (1, (12.6, -4.6, 3.6), -6.0),
        (2, (15.2, -3.4, 7.2), -14.0),
        (3, (15.4, -0.2, 8.9), -18.0),
    ):
        pose = made[f"to_cross_{share}"]
        _ankle, pole, _tip = pose["legs"]["R"]
        pose["legs"] = pose["legs"] | {"R": (ankle, pole, tip)}
    return made


def stances():
    """Standing with both feet where they are and the weight on one leg, on both or on the other."""
    made = {}
    feet = {"R": (0.6, -2.7, walker.ANKLE), "L": (-0.6, 2.7, walker.ANKLE)}
    for name, sway in (("weight_right", -1.0), ("stands", 0.0), ("weight_left", 1.0)):
        legs = {}
        for side, bare in feet.items():
            free = (sway > 0.0) == (side == "R") and sway != 0.0
            legs[side] = (bare, (1.0, 0.25 * (1 if side == "L" else -1) * free, 0.0), 0.0)
        hips = (0.0, 1.3 * sway, walker.HIP_REST - 0.35 - 0.15 * abs(sway))
        for arms in ("loose", "cup"):
            shoulder = walker.SHOULDER.z - 0.5
            held = {
                side: ((0.7, one * 7.5 + 0.8 * sway, shoulder - 11.2), (-1.0, one * 0.15, 0.0))
                for side, one in (("R", -1.0), ("L", 1.0))
            }
            if arms == "cup":
                held["R"] = ((6.6, -1.8 + 0.8 * sway, 22.3), (-0.5, -1.0, -0.6))
            made[f"{name}_{arms}"] = {
                "hips": hips,
                "lean": 1.0,
                "roll": 5.0 * sway,
                "tilt": -3.0 * sway,
                "legs": legs,
                "arms": held,
            }
    return made


class Grown:
    """The crowd's pedestrian without the head, dressed for one person after the other and struck into poses."""

    def __init__(self):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        STUFF.clear()
        self.rig = walker.build()
        for part in list(self.rig.children):
            if part["group"] == "head":
                bpy.data.objects.remove(part)
        bpy.context.view_layer.update()

    def struck(self, moves, seated):
        """Still copies of every part in a pose, what would sink into the bench pressed flat on it."""
        for bone in self.rig.pose.bones:
            bone.rotation_mode = "QUATERNION"
            rest = bone.bone.matrix_local
            held = moves[bone.parent.name] @ rest if bone.parent else rest
            bone.matrix_basis = held.inverted() @ moves[bone.name] @ rest
        bpy.context.view_layer.update()
        graph = bpy.context.evaluated_depsgraph_get()
        made = []
        for part in self.rig.children:
            mesh = bpy.data.meshes.new_from_object(part.evaluated_get(graph))
            copy = bpy.data.objects.new(f"still {part.name}", mesh)
            copy["coat"], copy["group"], copy["is"] = part["coat"], part["group"], part.name
            bpy.context.collection.objects.link(copy)
            if seated and part.name.startswith(("coat", "hem", "skirt", "leg")):
                for vertex in mesh.vertices:
                    at = vertex.co
                    if at.x < seat.SEAT_FRONT and at.z < seat.SEAT_TOP + 0.05:
                        at.z = seat.SEAT_TOP + 0.05
                    at.x = max(at.x, seat.back_rest(at.z) + 0.05)
            made.append(copy)
            part.hide_render = True
        return made


def dressed(parts, who, way):
    """What each part is rendered in: the coat in white, the rest in the person's colors, the far leg and sleeve darker."""
    its, made = GROWN[who], {}
    far = "R" if way == "west" else "L"
    for part in parts:
        name = part.get("is", "")
        limb_of = name[-1] == far
        if name.startswith("sleeve"):
            made[part] = stuff(walker.toned(walker.COAT, walker.FAR_SLEEVE if limb_of else 1.0))
        elif name.startswith("leg"):
            made[part] = stuff(walker.toned(its["legs"], walker.FAR if limb_of else 1.0))
        elif name.startswith("shoe"):
            made[part] = stuff(walker.toned(its["shoes"], walker.FAR if limb_of else 1.0), True)
        elif name.startswith("hand"):
            made[part] = stuff(its["skin"])
        else:
            made[part] = stuff(walker.COAT) if name == "coat" else stuff(walker.toned(walker.COAT, walker.HEM), True)
    return made


def cup(at):
    """A paper cup in the hand: cream, a brown lid, upright."""
    x, y, z = at
    return [
        drum("cup", (x + 1.2, y + 0.4), [(1.25, z - 1.2), (1.7, z + 2.8)], "f1ebe0", "cup"),
        drum("lid", (x + 1.2, y + 0.4), [(1.8, z + 2.8), (1.6, z + 3.3)], "8b5a3c", "cup"),
    ]


# ---------------------------------------------------------------- the child ---

# A child of about five, 1.06 m: the head nearly as large as a grown-up's, the trunk and the limbs short.
CHILD = {"head": 0.84, "shoulder": 3.5, "hip": 1.8, "trunk": 6.4, "neck": 0.7}
CHILD |= {"thigh": 4.9, "shin": 4.6, "upper": 3.9, "fore": 3.7}
HOLE, PAIL = (9.6, -0.4), (6.0, -7.0)


def plays():
    """The child's poses: kneeling on the sand and digging, the pail beside the knees, or smoothing a heap with both
    hands. Nothing lifts a hand over the elbow."""
    made = {}
    kneels = {
        "hips": (-1.0, 0.0, 4.4),
        "legs": {"R": ((-2.6, -2.4, 1.2), (1.0, -0.3, -0.3)), "L": ((-2.6, 2.4, 1.2), (1.0, 0.3, -0.3))},
    }
    # How far the trunk leans, where the hand is and where the end of the shovel is.
    for name, lean, hand, tip in (
        ("digs_1", 31.0, (7.2, -1.8, 4.3), (9.8, -0.4, 0.3)),
        ("digs_2", 27.0, (5.4, -2.2, 3.9), (8.6, -0.8, 1.0)),
        ("digs_3", 23.0, (5.4, -3.0, 4.8), (8.8, -3.4, 4.2)),
        ("digs_4", 23.0, (4.6, -4.4, 5.2), (6.4, -7.2, 4.6)),
    ):
        arms = {"R": (hand, (-0.4, -1.0, 0.1)), "L": ((4.4, 3.4, 3.6), (-0.4, 1.0, 0.1))}
        made[name] = kneels | {"lean": lean, "arms": arms, "shovel": tip}
    for name, right, other in (
        ("smooths_1", (6.8, -3.0, 2.4), (6.8, 3.0, 2.4)),
        ("smooths_2", (8.4, -3.0, 2.0), (5.6, 1.6, 3.4)),
        ("smooths_3", (5.6, -1.6, 3.4), (8.4, 3.0, 2.0)),
    ):
        arms = {"R": (right, (-0.3, -1.0, 0.1)), "L": (other, (-0.3, 1.0, 0.1))}
        made[name] = kneels | {"lean": 27.0, "arms": arms}
    return made


def walks():
    """The child on foot: standing, and the two steps of its walk, an arm ahead with the other side's leg."""
    made = {"stands": {"hips": (0.0, 0.0, 10.5), "lean": 2.0,
                       "legs": {"R": ((0.2, -1.8, 1.2), (1.0, -0.1, 0.0)), "L": ((-0.2, 1.8, 1.2), (1.0, 0.1, 0.0))},
                       "arms": {"R": ((0.9, -4.5, 9.4), (-1.0, -0.2, 0.0)), "L": ((0.5, 4.5, 9.4), (-1.0, 0.2, 0.0))},
                       "toes": {"R": (2.2, 0.0, -0.2), "L": (2.2, 0.0, -0.2)}}}  # fmt: skip
    ahead, behind = (3.6, 1.7, 1.5), (-3.4, 1.7, 2.6)
    hand, back = (3.4, 4.0, 10.6), (-2.4, 4.4, 10.0)
    for name, first, other in (("steps_1", "R", "L"), ("steps_2", "L", "R")):
        side = {"R": -1.0, "L": 1.0}

        def on(point, limb_of, side=side):
            return (point[0], point[1] * side[limb_of], point[2])

        made[name] = {
            "hips": (0.0, 0.0, 10.0),
            "lean": 5.0,
            "legs": {first: (on(ahead, first), (1.0, 0.0, 0.2)), other: (on(behind, other), (1.0, 0.0, 0.2))},
            "arms": {first: (on(back, first), (-1.0, 0.0, -0.2)), other: (on(hand, other), (-1.0, 0.0, -0.4))},
            "toes": {first: (2.1, 0.0, 0.4), other: (1.8, 0.0, -1.2)},
        }
    return made


def reached(start, end, first, second, pole):
    """The bend of a limb of two bones, whose end comes as near as it can to where it should be."""
    far = end - start
    if far.length > first + second - 0.05:
        end = start + far.normalized() * (first + second - 0.05)
    return seat.middle_joint(start, end, first, second, pole), end


def left_handed(how):
    """The same play with the two sides exchanged."""

    def over(point):
        return (point[0], -point[1], point[2])

    made = dict(how)
    for limbs in ("legs", "arms"):
        made[limbs] = {a: tuple(over(p) for p in how[limbs][b]) for a, b in (("R", "L"), ("L", "R"))}
    if "shovel" in how:
        made["shovel"] = over(how["shovel"])
    return made


def child(how, who, way):
    """The child's still parts in a pose, and where the middle of the head is. Who faces west is left-handed, so that
    the pail stands before the knees and is not hidden behind the face."""
    hand_of, aside = ("L", -1.0) if way == "west" else ("R", 1.0)
    plays_here = "toes" not in how
    if way == "west" and plays_here:
        how = left_handed(how)
    its, made, size = SMALL[who], [], CHILD
    far = "R" if way == "west" else "L"
    hips = Vector(how["hips"])
    up = Matrix.Rotation(math.radians(how["lean"]), 3, "Y") @ Vector((0.0, 0.0, 1.0))
    chest = hips + up * size["trunk"]
    white = walker.COAT
    trunk = [hips - up * 0.4, hips + up * 2.0, hips + up * 4.4, chest, chest + up * 0.9]
    made.append(
        limb("coat", trunk, [(2.6, 3.1), (2.7, 3.1), (2.5, 3.2), (2.0, 2.9), (1.3, 1.8)], white, "coat", coat=True)
    )
    hem = walker.toned(white, walker.HEM)
    made.append(
        limb("hem", [hips - up * 0.6, hips + up * 0.9], [(2.85, 3.35), (2.85, 3.3)], hem, "hem", coat=True, flat=True)
    )
    for name, side in (("R", -1.0), ("L", 1.0)):
        shade = name == far
        ankle, pole = how["legs"][name]
        hip, ankle = hips + Vector((0.4, side * size["hip"], -0.3)), Vector(ankle)
        knee, ankle = reached(hip, ankle, size["thigh"], size["shin"], pole)
        legs = walker.toned(its["legs"], walker.FAR if shade else 1.0)
        made.append(limb(f"leg.{name}", [hip, knee, ankle], [1.7, 1.45, 1.15], legs, f"leg.{name}"))
        shoes = walker.toned(its["shoes"], walker.FAR if shade else 1.0)
        toe = Vector((-2.2, 0.0, -0.2) if plays_here else how["toes"][name])
        made.append(limb(f"shoe.{name}", [ankle - toe * 0.2, ankle + toe], [(1.2, 1.15), (0.95, 1.05)], shoes,
                         f"leg.{name}", flat=True))  # fmt: skip
        wrist, pole = how["arms"][name]
        shoulder, wrist = chest + Vector((0.0, side * size["shoulder"], -0.4)), Vector(wrist)
        elbow, wrist = reached(shoulder, wrist, size["upper"], size["fore"], pole)
        sleeve = walker.toned(white, walker.FAR_SLEEVE if shade else 1.0)
        made.append(limb(f"sleeve.{name}", [shoulder, elbow, elbow.lerp(wrist, 0.8)], [1.5, 1.35, 1.2], sleeve,
                         f"arm.{name}", coat=True))  # fmt: skip
        made.append(egg(f"hand.{name}", wrist, (1.1, 1.0, 1.1), its["skin"], f"arm.{name}", around=24))
    if "shovel" in how:
        hand, tip = Vector(how["arms"][hand_of][0]), Vector(how["shovel"])
        way_down, yellow = (tip - hand).normalized(), "d8b048"
        made.append(limb("handle", [hand - way_down, tip - way_down * 1.4], [0.5, 0.5], yellow, "shovel", flat=True))
        made.append(limb("blade", [tip - way_down * 1.9, tip], [(0.4, 1.35), (0.35, 1.1)], yellow, "shovel"))
        if tip.z > 2.0:
            made.append(egg("load", tip + Vector((-0.4, 0.0, 0.8)), (1.2, 1.1, 0.8), SAND_DARK, "shovel", around=24))
        pail, hole = ((x, y * aside) for x, y in (PAIL, HOLE))
        made.append(drum("pail", pail, [(1.8, 0.0), (2.4, 4.2)], "b04a3a", "pail", smooth=True))
        made.append(drum("in the pail", pail, [(2.0, 3.9), (1.9, 4.3)], SAND_DARK, "pail"))
        made.append(drum("hole", hole, [(2.9, 0.0), (2.8, 0.1)], SAND_DARK, "ground", flat=True))
        heap = [(2.8, 0.0), (2.2, 0.9), (1.0, 1.6)]
        made.append(drum("dug up", (hole[0] + 1.6, hole[1] + 4.2 * aside), heap, SAND_HEAP, "ground", smooth=True))
    elif plays_here:
        heap = [(4.4, 0.0), (3.9, 1.2), (2.6, 2.5), (1.0, 3.2)]
        made.append(drum("heap", (9.4, 0.0), heap, SAND_HEAP, "ground", smooth=True))
    neck = chest + up * size["neck"]
    return made, neck + Vector((0.5, 0.0, 5.0 * size["head"]))


SAND_HEAP, SAND_DARK = "a98b5f", "86704c"  # damp sand, darker than the dry sand round it

# ---------------------------------------------------------------- the pictures ---


class Stage:
    """The camera on one canvas, and what is seen on it as a coat and as what is drawn over it."""

    def __init__(self, canvas, out):
        walker.CANVAS, walker.ANCHOR = canvas
        for camera in [thing for thing in bpy.data.objects if thing.type == "CAMERA"]:
            bpy.data.objects.remove(camera)
        self.scene, self.scratch = walker.set_up(SCALE, 1), out / f"_{id(self)}.png"

    def seen(self, parts, stuffs, way, lift=(0.0, 0.0, 0.0)):
        """The coat and the trim at the game's size, the parts turned to face `way`."""
        facing = Matrix.Translation(lift) @ Matrix.Rotation(math.radians(WAYS[way]), 4, "Z")
        groups = sorted({part["group"] for part in parts})
        marks = {}
        for part in parts:
            part.matrix_world = facing
            code = f"{20 * (groups.index(part['group']) + 1):02x}{'ff' if part['coat'] else '00'}00"
            marks[part] = stuff(code, True)
        large = self.shot(stuffs, 4, 1.5)
        flat = self.shot(marks, 1, 0.01)
        made = walker.layers(large, flat, SCALE)
        small = [walkers.reduced(one, SCALE) for one in made]
        for one in small:
            edge = np.concatenate([one[0, :, 3], one[-1, :, 3], one[:, 0, 3], one[:, -1, 3]])
            if edge.any():
                raise SystemExit(f"{parts[0].name} facing {way} runs over its canvas")
        return small

    def shot(self, stuffs, samples, filtered):
        for part, made in stuffs.items():
            part.data.materials.clear()
            part.data.materials.append(made)
        self.scene.cycles.samples, self.scene.cycles.filter_width = samples, filtered
        return walker.rendered(self.scene, self.scratch)


def owned(parts):
    return {part: part.data.materials[0] for part in parts}


def gone(parts):
    for part in parts:
        mesh = part.data
        bpy.data.objects.remove(part)
        bpy.data.meshes.remove(mesh)


def solid(parts):
    """The parts as a model the shadows' press takes."""
    made = corner.Model()
    for part in parts:
        made.mesh(
            [tuple(v.co) for v in part.data.vertices], [tuple(f.vertices) for f in part.data.polygons], "white", True
        )
    return made


def facing_point(point, way):
    """Where a point of somebody facing `way` falls in the picture, in whole pixels from the ground point."""
    at = walker.on_canvas(Matrix.Rotation(math.radians(WAYS[way]), 3, "Z") @ Vector(point))
    return [math.floor(at.x + 0.5), math.floor(at.y + 0.5)]


class Work:
    """Everything that is written, and the notes on it."""

    def __init__(self, out):
        self.out, self.heads, self.solids = out, {}, {}

    def save(self, name, pixels):
        walker.save(self.out / f"{name}.png", pixels)

    def all_heads(self):
        """Every head, from four sides, with the eyes open and shut and turned to either side."""
        bpy.ops.wm.read_factory_settings(use_empty=True)
        STUFF.clear()
        stage = Stage(HEAD_CANVAS, self.out)
        for who, way in itertools.product(EVERYBODY, WAYS):
            size = CHILD["head"] if who in SMALL else 1.0
            for look, turned in LOOKS.items():
                if way == "north" and look == "shut":
                    continue
                parts = head(who, look, off_the_viewer(way, turned), size)
                for part in parts:
                    part.data.transform(Matrix.Rotation(math.radians(turned), 4, "Z"))
                self.save(f"head_{way}_{who}_{look}", stage.seen(parts, owned(parts), way)[1])
                gone(parts)

    def grown(self, kind, poses, wears):
        """Who sits or stands: each pose breathing out and in, for everybody who `wears` it."""
        body = Grown()
        stage = Stage(CANVAS[kind], self.out)
        for pose, how in poses.items():
            moving = pose.startswith("to_") or pose.startswith("stands")
            for breath in (0.0,) if moving and kind == "sitter" else (0.0, BREATH):
                moves = moves_of(how, breath)
                parts = body.struck(moves, kind == "sitter")
                name = f"{pose}_in" if breath else pose
                middle = moves["head"] @ Vector((0.0, 0.0, walker.HEAD))
                extra = cup(how["arms"]["R"][0]) if pose.endswith("cup") else []
                for way in WAYS:
                    at = facing_point(middle - Vector((0.0, 0.0, breath)), way)
                    self.heads[f"{kind}_{way}_{name}"] = [at[0], at[1] - bool(breath)]
                    for number, who in enumerate(wears(pose)):
                        coat, trim = stage.seen(parts + extra, dressed(parts, who, way) | owned_once(extra), way)
                        if not number:
                            self.save(f"{kind}_{way}_{name}_coat", coat)
                        if breath:
                            self.gaps(f"{kind}_{way}_{pose}", who, coat, trim)
                            break
                        self.save(f"{kind}_{way}_{name}_trim_{who}", trim)
                if not breath and not pose.startswith("to_"):
                    top = head("brown", "open", 0.0)
                    for part in top:
                        part.data.transform(Matrix.Translation(middle))
                    self.solids[f"{kind}_{pose}"] = (kind, solid(parts + extra + top))
                    gone(top)
                gone(parts + extra)

    def gaps(self, name, who, coat, trim):
        """How far the raised chest over the unmoved hands and legs is from a picture rendered whole."""
        kept = bpy.data.images.load(str(self.out / f"{name}_trim_{who}.png"))
        kept.alpha_mode = "STRAIGHT"
        still = np.empty(len(kept.pixels), dtype=np.float32)
        kept.pixels.foreach_get(still)
        bpy.data.images.remove(kept)
        still = still.reshape(trim.shape)
        under = coat[..., 3]
        one, other = (a[..., 3] + under * (1.0 - a[..., 3]) for a in (still, trim))
        print(f"{name}, breathing in: {int((np.abs(one - other) > 0.25).sum())} pixels open that should not be")

    def children(self):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        STUFF.clear()
        stage = Stage(CANVAS["child"], self.out)
        for pose, how in plays().items():
            for way, (number, who) in itertools.product(WAYS, enumerate(SMALL)):
                parts, middle = child(how, who, way)
                self.heads[f"child_{way}_{pose}"] = facing_point(middle, way)
                own = owned(parts)
                coat, trim = stage.seen(parts, own, way)
                if not number:
                    self.save(f"child_{way}_{pose}_coat", coat)
                self.save(f"child_{way}_{pose}_trim_{who}", trim)
                if way in ("south", "west") and not number and pose.endswith("_1"):
                    top = head(who, "open", 0.0, CHILD["head"])
                    for part in top:
                        part.data.transform(Matrix.Translation(middle))
                    left = " left-handed" if way == "west" else ""
                    self.solids[f"child_{pose[:-2]}{left}"] = ("child", solid(parts + top))
                    gone(top)
                    self.solids[f"child_{pose[:-2]}_left{left}"] = ("child", solid(left_behind(parts)))
                if not number and pose.endswith("_1"):
                    stays = left_behind(parts)
                    for part in parts:
                        part.hide_render = part not in stays
                    self.save(
                        f"child_{way}_{pose[:-2]}_left", stage.seen(stays, {part: own[part] for part in stays}, way)[1]
                    )
                gone(parts)

    def children_on_foot(self):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        STUFF.clear()
        stage = Stage(CANVAS["foot"], self.out)
        for pose, how in walks().items():
            for way, (number, who) in itertools.product(WAYS, enumerate(SMALL)):
                parts, middle = child(how, who, way)
                self.heads[f"child_{way}_{pose}"] = facing_point(middle, way)
                coat, trim = stage.seen(parts, owned(parts), way)
                if not number:
                    self.save(f"child_{way}_{pose}_coat", coat)
                self.save(f"child_{way}_{pose}_trim_{who}", trim)
                if way == "south" and not number:
                    top = head(who, "open", 0.0, CHILD["head"])
                    for part in top:
                        part.data.transform(Matrix.Translation(middle))
                    self.solids[f"child_{pose}"] = ("foot", solid(parts + top))
                    gone(top)
                gone(parts)

    def shadows(self):
        for (name, (kind, model)), way in itertools.product(self.solids.items(), WAYS):
            if kind == "child" and (way == "west") != name.endswith(" left-handed"):
                continue
            kind_of, pose = name.removesuffix(" left-handed").split("_", 1)
            turned = seat.turned(model, WAYS[way])
            corner.render(turned.pressed(), *SHADOW_CANVAS[kind], self.out / f"{kind_of}_{way}_{pose}_shadow.png")

    def before(self):
        """What of the bench stands before who sits on it: the near arm rest from either side, the back from behind."""
        whole = seat.bench()
        for way, near in (
            ("east", lambda at: at.y < -20.5 and at.z > 8.0),
            ("west", lambda at: at.y > 20.5 and at.z > 8.0),
            ("north", lambda at: at.x < -4.2),
        ):
            made = corner.Model()
            for (color, flat, smooth), (points, faces) in whole.parts.items():
                kept = [f for f in faces if near(sum((Vector(points[i]) for i in f), Vector()) / len(f))]
                made.mesh(points, kept, color, flat, smooth)
            corner.render(seat.turned(made, WAYS[way]), *seat.CANVAS[way], self.out / f"bench_{way}_before.png")

    def short_bench(self):
        """The bench as long as the game's, whose legs stand where its legs stand, and the shadow of it alone and of it
        with somebody on it, in one picture: two laid over each other would be darker where they meet."""
        seat.HALF, seat.ENDS = SHORT["half"], SHORT["ends"]
        body, made = Grown(), {"park_bench": seat.bench()}
        for pose, how in seats().items():
            if pose in seat.POSES:
                moves = moves_of(how)
                top = head("brown", "open", 0.0)
                for part in top:
                    part.data.transform(Matrix.Translation(moves["head"] @ Vector((0.0, 0.0, walker.HEAD))))
                parts = body.struck(moves, True) + top
                made[f"park_bench_{pose}"] = seat.joined(made["park_bench"], solid(parts))
                gone(parts)
        corner.render(
            seat.turned(made["park_bench"], WAYS["south"]), *SHORT["canvas"], self.out / "park_bench.png", True
        )
        for name, model in made.items():
            turned = seat.turned(model, WAYS["south"])
            corner.render(turned.pressed(), *SHORT["shadow"], self.out / f"{name}_shadow.png")


def left_behind(parts):
    """What a child at play has beside it: the pail, the hole and the heaps of sand."""
    return [part for part in parts if part["group"] in ("pail", "ground")]


def owned_once(parts):
    """The materials a thing in the hand was made with, kept on it since it is dressed again for every view."""
    for part in parts:
        if "own" not in part:
            part["own"] = part.data.materials[0].name
    return {part: bpy.data.materials[part["own"]] for part in parts}


# ---------------------------------------------------------------- the game's own ---


def opened(path):
    """A written picture, its rows from the top."""
    kept = bpy.data.images.load(str(path))
    kept.alpha_mode = "STRAIGHT"
    pixels = np.empty(len(kept.pixels), dtype=np.float32)
    kept.pixels.foreach_get(pixels)
    made = pixels.reshape(kept.size[1], kept.size[0], 4)[::-1]
    bpy.data.images.remove(kept)
    return made


def shown():
    """What the game shows, by the group whose pictures share a canvas: each picture's name. Who sits is seen from the
    front, as the game's benches are, and only a child on foot goes away from the viewer, so only its views from behind
    are kept."""
    groups = {"sitter": [], "stander": [], "child": [], "foot": [], "head": [], "bench": ["park_bench"]}
    for pose in seats():
        here = f"sitter_south_{pose}"
        groups["sitter"] += [f"{here}_coat", *([] if pose.startswith("to_") else [f"{here}_in_coat"])]
        groups["sitter"] += [f"{here}_trim_{who}" for who in GROWN]
    for way, (pose, arms) in itertools.product(WAYS, (p.rsplit("_", 1) for p in stances())):
        here = f"stander_{way}_{pose}_{arms}"
        if way != "north":
            groups["stander"] += [f"{here}_coat", f"{here}_in_coat"]
            groups["stander"] += [f"{here}_trim_{who}" for who in GROWN if ARMS[who] == arms]
    for way, (kind, poses) in itertools.product(WAYS, (("child", plays()), ("foot", walks()))):
        if way == "north" and kind == "child":
            continue
        for pose in poses:
            groups[kind] += [f"child_{way}_{pose}_coat", *(f"child_{way}_{pose}_trim_{who}" for who in SMALL)]
        if kind == "child":
            groups[kind] += [f"child_{way}_{play}_left" for play in ("digs", "smooths")]
    for who, way, look in itertools.product(EVERYBODY, WAYS, LOOKS):
        if way != "north" or (who in SMALL and look == "open"):
            groups["head"].append(f"head_{way}_{who}_{look}")
    shadows = {"bench": ["park_bench", *(f"park_bench_{pose}" for pose in seat.POSES)]}
    shadows |= {"stander": [], "child": [], "foot": []}
    for way in WAYS:
        if way != "north":
            shadows["stander"] += [f"stander_{way}_{pose}" for pose in stances()]
            shadows["child"] += [f"child_{way}_{play}{left}" for play in ("digs", "smooths") for left in ("", "_left")]
        shadows["foot"] += [f"child_{way}_{pose}" for pose in walks()]
    return groups, shadows


def install(out, art, heads):
    """Cuts every group to the smallest canvas that holds all of its pictures and writes them where the game reads them."""
    groups, shadows = shown()
    anchors = {"head": HEAD_CANVAS[1], "bench": SHORT["canvas"][1]}
    anchors |= {kind: at for kind, (_size, at) in CANVAS.items()}
    fallen = {"bench": SHORT["shadow"][1]} | {kind: at for kind, (_size, at) in SHADOW_CANVAS.items()}
    places = {"pictures": {}, "shadows": {}}
    for part, folder, named, ground in (
        ("pictures", "park-people", groups, anchors),
        ("shadows", "long-shadows", {k: [f"{n}_shadow" for n in names] for k, names in shadows.items()}, fallen),
    ):
        (art / folder).mkdir(parents=True, exist_ok=True)
        for group, names in named.items():
            kept = {name: opened(out / f"{name}.png") for name in names}
            used = np.max([one[..., 3] for one in kept.values()], axis=0) > 0.0
            rows, columns = np.flatnonzero(used.any(axis=1)), np.flatnonzero(used.any(axis=0))
            top, left = int(rows[0]), int(columns[0])
            high, wide = int(rows[-1]) + 1 - top, int(columns[-1]) + 1 - left
            for name, one in kept.items():
                called = name if part == "pictures" else f"park_{name.removeprefix('park_').removesuffix('_shadow')}"
                walker.save(art / folder / f"{called}.png", one[top : top + high, left : left + wide][::-1])
            at = ground[group]
            places[part][group] = {"canvas": [wide, high], "ground": [at[0] - left, at[1] - top], "pictures": len(kept)}
    coats = {name.removesuffix("_coat") for names in groups.values() for name in names if name.endswith("_coat")}
    places["heads"] = {name: heads[name] for name in sorted(coats) if not name.endswith("_in")}
    for name in coats:  # who breathes in holds the head a pixel higher, and nothing else moves it
        if name.endswith("_in") and heads[name] != [heads[name[:-3]][0], heads[name[:-3]][1] - 1]:
            raise SystemExit(f"the head of {name} is not a pixel over {name[:-3]}")
    (art / "park-people" / "places.json").write_text(json.dumps(places, indent=1) + "\n", encoding="utf-8")


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="people.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parts = ("heads", "sitter", "stander", "child", "foot", "bench")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--only", nargs="*", choices=parts, default=parts, help="some of the parts (all)")
    parser.add_argument("--game", type=Path, metavar="ART", help="the game's `art/illustrated`, to install into")
    options = parser.parse_args(given)
    out = options.out.resolve()
    out.mkdir(parents=True, exist_ok=True)
    work = Work(out)
    if "heads" in options.only:
        work.all_heads()
    if "sitter" in options.only:
        work.grown("sitter", seats(), lambda _pose: list(GROWN))
    if "stander" in options.only:
        work.grown("stander", stances(), lambda pose: [w for w in GROWN if pose.endswith(ARMS[w])])
    if "child" in options.only:
        work.children()
    if "foot" in options.only:
        work.children_on_foot()
    work.shadows()
    if "sitter" in options.only:
        work.before()
    if "bench" in options.only:
        work.short_bench()
    notes = {"canvas": CANVAS, "head canvas": HEAD_CANVAS, "shadow canvas": SHADOW_CANVAS, "heads": work.heads}
    kept = out / "people.json"
    if kept.exists():  # what another run of some of the parts noted
        notes["heads"] = json.loads(kept.read_text(encoding="utf-8"))["heads"] | notes["heads"]
    notes["heads"] = dict(sorted(notes["heads"].items()))
    kept.write_text(json.dumps(notes, indent=1) + "\n", encoding="utf-8")
    if options.game:
        install(out, options.game.resolve(), notes["heads"])


if __name__ == "__main__":
    main()
