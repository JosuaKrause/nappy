"""Poses four of the crowd's modelled walkers round a crash and renders them: two drivers who argue, two who look on.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python people.py -- --out DIR [--blend FILE]

The figure is the crowd's (`walker.py`, speckled-magpie): its measures, its skeleton, its skin, its camera, its light,
its line and its head, with the hair `walkers.py` (teal-osprey) gives it from behind. Both run from their own folders
and are not copied. What is here is what each of the four wears, how they stand, their hands, and a phone. Where
everybody stands and when they do what is `scene.py` beside this file; who points at a car points at where that car is.

It writes `<who>_<street>_<n>.png`, one picture for each pose at the game's size, the same at sixteen times that under
`large/`, the long shadow of each under `shadow/`, and `report.json`, which names the poses.
"""

import argparse
import ast
import json
import math
import sys
import types
from pathlib import Path

import bpy
from mathutils import Euler, Matrix, Vector

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE)]

import scene as plan  # noqa: E402

EVIDENCE = HERE.parent
SCALE = 16


def script(path, name):
    """A script as a module, without a closing call that runs it."""
    tree = ast.parse(path.read_text(encoding="utf-8"), path.name)
    if isinstance(tree.body[-1], ast.Expr):
        tree.body = tree.body[:-1]
    made = types.ModuleType(name)
    made.__file__ = str(path)
    sys.modules[name] = made
    exec(compile(tree, path.name, "exec"), made.__dict__)
    return made


press = script(EVIDENCE / "speckled-magpie-blender-walker-2026-12-13" / "shadow.py", "shadow")
walker = press.walker
walkers = script(EVIDENCE / "teal-osprey-modelled-pedestrians-2026-12-13" / "walkers.py", "walkers")
long = script(EVIDENCE / "coral-hedgehog-long-shadows-2026-12-14" / "shadows.py", "shadows")

# ---------------------------------------------------------------- who they are ---

# Coat, trousers, hair. Three coats are the crowd's (`Palette.COATS`), the gray-blue the one today's two wear; the blue
# car's driver has a lighter green than theirs, which sank into the road at dusk.
CLOTHES = {
    "red driver": ("94806a", "4a4038", "57493f"),
    "blue driver": ("6f8568", "3c4560", "2a2224"),
    "phone": ("6b7a8c", "3c4560", "3a2b26"),
    "mouth": ("6e5f6b", "3b3a44", "6a4a30"),
}
PHONE, GLASS = "1d1b22", "bfe0ea"

# ---------------------------------------------------------------- how they stand ---

# An arm: which way its upper half and its lower half point, ahead, away from the body and up; how far the shoulder is
# lifted with it; and what its hand does. A pose is of a body that faces ahead, and turns are in degrees, to its left.
DOWN_ = {"upper": (0.0, 0.16, -1.0), "fore": (0.22, 0.05, -1.0)}
HIP = {"upper": (-0.2, 0.95, -0.75), "fore": (0.35, -0.95, -0.5)}
FOLDED = {"upper": (0.3, 0.22, -1.0), "fore": (0.75, -1.0, 0.22)}


def aimed(car, hand="points"):
    """An arm stretched toward a car, at the place in the scene where it is."""
    return {"at": car, "hand": hand}


def held(x, y, z, hand="", of="chest", lift=1.0):
    """An arm whose hand is at a place of the body standing straight, carried along with its chest or its head."""
    return {"hand at": (x, y, z), "of": of, "hand": hand, "lift": lift}


def pose(near=DOWN_, far=None, **more):
    """`near` is the right arm, the one toward the viewer from the side; `far` the left, the same when not given."""
    return {"R": near, "L": far if far is not None else near} | more


OPEN_WIDE = {"upper": (0.2, 0.95, -0.45), "fore": (0.35, 0.8, 0.65), "lift": 1.4, "hand": "open"}
HALF_OUT = {"upper": (0.2, 0.55, -0.9), "fore": (0.45, 0.5, 0.7), "hand": "open"}
RED_DRIVER = {
    "folds his arms": pose(FOLDED, lean=-3.0, feet=(1.0, -1.6)),
    "shakes his head": pose(FOLDED, lean=-3.0, feet=(1.0, -1.6), head=-34.0),
    "points at the other car": pose(aimed("blue"), HIP, lean=9.0, body=2.4, feet=(5.4, -2.4), head=-6.0),
    "pulls the hand back": pose(
        {"upper": (0.25, 0.5, -0.9), "fore": (0.9, 0.05, 0.75), "hand": "points"},
        HIP,
        lean=3.0,
        body=1.0,
        feet=(5.4, -2.4),
    ),
    "points at his own car": pose(aimed("red"), HIP, lean=4.0, turn=-14.0, feet=(2.2, -2.4), head=-16.0),
    "throws his arms up": pose(
        {"upper": (0.1, 0.95, 0.5), "fore": (0.1, 0.3, 1.0), "lift": 2.0, "hand": "open"},
        turn=-58.0,
        lean=-4.0,
        feet=(1.6, -2.2),
        head=-14.0,
        nod=-8.0,
    ),
    "drops his arms": pose(HALF_OUT, turn=-40.0, feet=(1.6, -2.2), head=-8.0),
}
BLUE_DRIVER = {
    "listens": pose(HIP, turn=-34.0, lean=-2.0, feet=(1.4, -1.8)),
    "shakes his head, one way": pose(HIP, turn=-34.0, lean=-2.0, feet=(1.4, -1.8), head=-38.0),
    "shakes his head, the other way": pose(HIP, turn=-34.0, lean=-2.0, feet=(1.4, -1.8), head=26.0),
    "his hands half out": pose(HALF_OUT, turn=-40.0, feet=(1.6, -2.0)),
    "spreads his hands": pose(OPEN_WIDE, turn=-58.0, lean=-4.0, feet=(1.6, -2.0), head=-12.0),
    "a hand on his chest": pose(held(6.4, 0.2, 26.4), DOWN_, turn=-30.0, lean=-5.0, feet=(1.4, -1.8)),
    "points at the red car": pose(aimed("red"), HIP, lean=2.0, turn=-38.0, feet=(1.6, -2.0)),
    "points at the other man": pose(
        {"upper": (0.95, 0.12, -0.2), "fore": (1.0, 0.0, 0.12), "hand": "points"},
        HIP,
        lean=9.0,
        body=2.4,
        feet=(5.2, -2.4),
    ),
}
# An arm held before the body keeps its whole width in front of the coat: with the hand nearer the middle of the belly the
# sleeve lies half inside the coat and shows as a thin strip.


def before_the_belly(side):
    """The arm on a side, -1 the right and 1 the left, bent with its hand before the body."""
    return held(7.0, side * 4.4, 22.8, lift=0.0)


# The phone is in the left hand, which from the front is the one that leaves the face to be seen, and out beside the head,
# so that the arm that holds it is seen too.
UP_FRONT = held(7.4, 9.0, walker.HEAD - 0.6, "phone", lift=2.4)
PHONE_HOLDER = {
    "holds the phone up": pose(before_the_belly(-1.0), UP_FRONT, feet=(0.9, -0.9)),
    "follows to the left": pose(before_the_belly(-1.0), UP_FRONT, turn=17.0, head=12.0, feet=(0.9, -0.9)),
    "follows to the right": pose(before_the_belly(-1.0), UP_FRONT, turn=-17.0, head=-12.0, feet=(0.9, -0.9)),
    "looks at the picture": pose(
        held(7.8, -1.6, 24.8, lift=0.0), held(8.4, 3.6, 27.2, "phone", lift=0.0), nod=20.0, feet=(0.9, -0.9)
    ),
}
TO_MOUTH = held(6.4, -0.6, walker.HEAD - 1.2, of="head", lift=1.8)
AGHAST = {
    "a hand to the mouth": pose(TO_MOUTH, before_the_belly(1.0), feet=(0.5, -0.5), lean=-2.0),
    "shakes the head, one way": pose(TO_MOUTH, before_the_belly(1.0), feet=(0.5, -0.5), lean=-2.0, head=26.0),
    "shakes the head, the other way": pose(TO_MOUTH, before_the_belly(1.0), feet=(0.5, -0.5), lean=-2.0, head=-26.0),
    "a hand to the cheek": pose(
        held(3.2, -5.6, walker.HEAD - 0.6, of="head", lift=1.8), before_the_belly(1.0), feet=(0.5, -0.5), head=-8.0, nod=8.0
    ),
}
POSES = {"red driver": RED_DRIVER, "blue driver": BLUE_DRIVER, "phone": PHONE_HOLDER, "mouth": AGHAST}

# ---------------------------------------------------------------- their joints ---


def turned(direction):
    """The turn that takes an arm hanging down onto a direction."""
    return Vector((0.0, 0.0, -1.0)).rotation_difference(Vector(direction).normalized()).to_matrix().to_4x4()


def bent(shoulder, hand, side):
    """The two directions of an arm whose hand is at a place, its elbow hanging down and away from the body."""
    way = hand - shoulder
    length = min(way.length, walker.UPPER_ARM + walker.FORE_ARM - 0.05)
    way.normalize()
    along = (walker.UPPER_ARM**2 - walker.FORE_ARM**2 + length**2) / (2.0 * length)
    out = Vector((-0.3, 0.8 * side, -1.0))
    out = (out - way * out.dot(way)).normalized()
    elbow = way * along + out * math.sqrt(max(0.0, walker.UPPER_ARM**2 - along**2))
    return elbow, way * length - elbow


def target(who, street, car):
    """Where a car is from somebody's feet, in the model's units: to the right, away from the viewer, up."""
    (x, y), (wx, wy) = plan.PLACES[street][who], plan.WRECK[street]
    along, aside, up = (v * plan.CARS for v in plan.POINTED_AT[car])
    # A street that runs north to south has the wreck turned a quarter.
    across, away = (along, aside) if street == "east-west" else (-aside, along)
    return Vector((wx + across - x, (y - wy) / walker.DOWN + away, up))


def joints(who, street, its):
    """Every bone's move from the rest pose, as `walker.pose()` hands them to the skeleton."""
    view, mirrored = plan.SEEN[street][who]
    moves = {}

    def move(name, start, to, turn):
        moves[name] = Matrix.Translation(to) @ turn @ Matrix.Translation(-start)

    feet, body = dict(zip("RL", its.get("feet", (0.6, -0.6)), strict=True)), its.get("body", 0.0)
    reach = walker.THIGH + walker.SHIN - 0.12
    hips = Vector((body, 0.0, walker.ANKLE + min(math.sqrt(reach**2 - (at - body) ** 2) for at in feet.values())))
    none = Matrix.Identity(4)
    move("pelvis", Vector((0.0, 0.0, walker.HIP_REST)), hips, none)
    waist = Vector((0.0, 0.0, walker.HIP_REST + 2.0))
    chest = walker.turn("Z", its.get("turn", 0.0)) @ walker.turn("Y", its.get("lean", 0.0))
    move("chest", waist, moves["pelvis"] @ waist, chest)
    neck = Vector((0.0, 0.0, walker.NECK))
    # The head turns on its own and not with the chest.
    move(
        "head",
        neck,
        moves["chest"] @ neck,
        walker.turn("Z", its.get("head", 0.0)) @ walker.turn("Y", its.get("nod", 0.0)),
    )
    for name, side in (("R", -1.0), ("L", 1.0)):
        rest = Vector((0.0, side * walker.HIP_WIDE, walker.HIP_REST))
        hip, ankle = moves["pelvis"] @ rest, Vector((feet[name], side * walker.HIP_WIDE, walker.ANKLE))
        knee, _bend = walker.solve_leg(hip, ankle)
        move(f"thigh.{name}", rest, hip, walker.bone_turn(hip, knee))
        move(f"shin.{name}", rest - Vector((0.0, 0.0, walker.THIGH)), knee, walker.bone_turn(knee, ankle))
        move(f"foot.{name}", Vector((0.0, ankle.y, walker.ANKLE)), ankle, none)
        ball = Vector((walker.BALL, ankle.y, 0.0))
        move(f"toes.{name}", ball, moves[f"foot.{name}"] @ ball, none)
        arm = its[name]
        rest = Vector((walker.SHOULDER.x, side * walker.SHOULDER.y, walker.SHOULDER.z))
        shoulder = moves["chest"] @ (rest + Vector((0.0, 0.0, arm.get("lift", 0.0))))
        if "at" in arm:
            way = target(who, street, arm["at"])
            # A mirrored picture is of a body that faces the other way.
            way = Vector((-way.x if mirrored else way.x, way.y, way.z))
            way = (Matrix.Rotation(-walker.heading(view), 3, "Z") @ way - shoulder).normalized()
            upper, fore = way + Vector((0.0, 0.0, -0.12)), way + Vector((0.0, 0.0, 0.06))
        elif "hand at" in arm:
            upper, fore = bent(shoulder, moves[arm["of"]] @ Vector(arm["hand at"]), side)
        else:
            upper, fore = (chest.to_3x3() @ Vector((a, side * out, up)) for a, out, up in (arm["upper"], arm["fore"]))
        move(f"arm.{name}", rest, shoulder, turned(upper))
        elbow = rest - Vector((0.0, 0.0, walker.UPPER_ARM))
        move(f"forearm.{name}", elbow, moves[f"arm.{name}"] @ elbow, turned(fore))
    return moves


# ---------------------------------------------------------------- their hands ---


def hands(rig, skin, dark, glass):
    """What a hand can be beside the crowd's closed one: open with its fingers spread, pointing, and round a phone. Each
    part says whose hand it is of and what that hand does."""
    for name, side in (("R", -1.0), ("L", 1.0)):
        wrist = Vector(
            (walker.SHOULDER.x, side * walker.SHOULDER.y, walker.SHOULDER.z - walker.UPPER_ARM - walker.FORE_ARM)
        )
        bone, group = f"forearm.{name}", f"arm.{name}"

        def at(x, y, z, wrist=wrist):
            return tuple(wrist + Vector((x, y, z)))

        made = [("open", walker.ball("palm", at(0.0, 0.0, -0.5), (1.75, 1.0, 1.7), skin, rig, bone, group))]
        for n, spread in enumerate((-26.0, -9.0, 9.0, 26.0)):
            way = Vector((math.sin(math.radians(spread)), 0.0, -math.cos(math.radians(spread))))
            start = Vector((-0.9 + 0.6 * n, 0.0, -1.5))
            made.append(
                ("open", walker.tube("finger", [at(*start), at(*(start + 2.2 * way))], 0.48, skin, rig, bone, group))
            )
        made.append(
            ("open", walker.tube("thumb", [at(1.2, 0.0, 0.0), at(2.6, 0.0, -1.0)], 0.5, skin, rig, bone, group))
        )
        made.append(("points", walker.ball("fist", at(0.0, 0.0, -0.2), (1.6, 1.4, 1.7), skin, rig, bone, group)))
        made.append(
            ("points", walker.tube("finger", [at(0.0, 0.0, -1.2), at(0.0, 0.0, -4.4)], 0.62, skin, rig, bone, group))
        )
        if name == "L":
            made.append(("phone", walker.ball("grip", at(0.0, 0.0, -0.2), (1.6, 1.4, 1.7), skin, rig, bone, group)))
        for does, part in made:
            part["hand"], part["of"] = does, name
        for part in rig.children:
            if part.name.split(".")[0] == "hand" and "hand" not in part:
                part["hand"], part["of"] = "", "R" if part.vertex_groups[0].name.endswith("R") else "L"


def phone(rig, dark, glass):
    """A phone in the left hand's place and not at the wrist's angle: upright and turned with the chest, its glass to
    the face. `Person.take()` moves it to where the hand is."""
    corners = [(a, b, c) for c in (-1.6, 4.0) for a, b in ((-0.45, -1.7), (0.45, -1.7), (0.45, 1.7), (-0.45, 1.7))]
    faces = [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
    pane = [(-0.5, b, c) for b, c in ((-1.3, -1.2), (1.3, -1.2), (1.3, 3.6), (-1.3, 3.6))]
    for name, points, sides, stuff in (("case", corners, faces, dark), ("glass", pane, [(0, 1, 2, 3)], glass)):
        part = walker.skin(name, points, sides, stuff, rig, lambda _at: {}, "phone")
        part.modifiers.clear()
        part["hand"], part["of"], part["carried"] = "phone", "L", True


# ---------------------------------------------------------------- rendering them ---


class Person:
    """One of the four: the crowd's figure in their own clothes, with every pose of theirs keyed on its skeleton."""

    def __init__(self, who):
        self.who, (walker.COAT, walker.TROUSERS, walker.HAIR) = who, CLOTHES[who]
        self.rig = walker.build()
        self.rig.name = who
        # A chest turned far on its hips is drawn in at the waist, so what the coat covers of the thighs is made slimmer
        # above its hem, or it would come through.
        for part in self.rig.children:
            if part.name.startswith("skirt"):
                for vertex in part.data.vertices:
                    slim = 1.0 - 0.45 * walker.ramp(vertex.co.z, walker.COAT_HEM + 1.0, walker.HIP_REST - 2.0)
                    vertex.co.x *= slim
                    vertex.co.y *= slim
        self.poses = [(street, name) for street in plan.STREETS for name in POSES[who]]
        named = {part.name.split(".")[0]: part.data.materials[0] for part in self.rig.children}
        self.front = [part for part in self.rig.children if part.name.split(".")[0] in ("ear", "face", "hair")]
        more = {"rig": self.rig, "bone": "head", "group": "head", "around": 128}
        self.behind = [
            walker.ball(
                "head behind", (0.2, 0.0, walker.HEAD), (5.0, 5.0, 5.3), named["face"], reach=walkers.nape, **more
            ),
            walker.ball(
                "hair behind",
                (0.0, 0.0, walker.HEAD + 0.1),
                (5.4, 5.4, 5.7),
                named["hair"],
                reach=walkers.hair_behind,
                **more,
            ),
        ]
        dark, glass = walker.material("phone", PHONE, flat=True), walker.material("glass", GLASS, flat=True)
        hands(self.rig, named["face"], dark, glass)
        if who == "phone":
            phone(self.rig, dark, glass)
        moves = [joints(who, street, POSES[who][name]) for street, name in self.poses]
        walker.pose = lambda frame, _frames: (moves[frame], None, None)
        walker.key_walk(self.rig, len(moves))
        self.moves = moves
        self.own = {part: part.data.materials[0] for part in self.rig.children}
        groups = sorted({part["group"] for part in self.rig.children})
        self.marks = {}
        for part in self.rig.children:
            code = f"{20 * (groups.index(part['group']) + 1):02x}0000"
            self.marks[part] = bpy.data.materials.get(f"mark_{code}") or walker.material(
                f"mark_{code}", code, flat=True
            )

    def take(self, frame):
        """Stands them in one of their poses, with the head and the hands it is drawn with."""
        street, name = self.poses[frame]
        view, _mirrored = plan.SEEN[street][self.who]
        bpy.context.scene.frame_set(frame)
        self.rig.rotation_euler = Euler((0.0, 0.0, walker.heading(view)))
        for part in self.rig.children:
            part.hide_render = False
        walker.show_head(self.rig, view)
        from_behind = view in walkers.BEHIND
        for part in self.front:
            part.hide_render = part.hide_render or from_behind
        for part in self.behind:
            part.hide_render = not from_behind
        for part in self.rig.children:
            if "hand" in part:
                part.hide_render = POSES[self.who][name][part["of"]].get("hand", "") != part["hand"]
            if "carried" in part:
                wrist = Vector(
                    (walker.SHOULDER.x, walker.SHOULDER.y, walker.SHOULDER.z - walker.UPPER_ARM - walker.FORE_ARM)
                )
                at = self.moves[frame]["forearm.L"] @ wrist + Vector((0.9, 0.0, 0.6))
                part.matrix_basis = Matrix.Translation(at) @ walker.turn("Z", POSES[self.who][name].get("turn", 0.0))
        return view

    def box(self):
        """What the pose reaches, in pixels from the spot they stand on, the line round it included."""
        bpy.context.view_layer.update()
        ats = [walker.on_canvas(Vector(p)) for points, _faces in press.solid_parts(self.rig) for p in points]
        edge = walker.OUTLINE
        return (
            min(a.x for a in ats) - edge,
            min(a.y for a in ats) - edge,
            max(a.x for a in ats) + edge,
            max(a.y for a in ats) + edge,
        )

    def soles(self):
        """The lowest point of the two shoes, over the ground."""
        graph = bpy.context.evaluated_depsgraph_get()
        shoes = [part.evaluated_get(graph) for part in self.rig.children if part.name.startswith("shoe")]
        return [min((shoe.matrix_world @ v.co).z for v in shoe.data.vertices) for shoe in shoes]

    def dress(self, stuff, samples, filtered):
        for part, made in stuff.items():
            part.data.materials[0] = made
        bpy.context.scene.cycles.samples = samples
        bpy.context.scene.cycles.filter_width = filtered

    def picture(self, frame, out):
        self.take(frame)
        scratch = out / "pass.png"
        self.dress(self.own, 4, 1.5)
        seen = walker.rendered(bpy.context.scene, scratch)
        # One ray a pixel, so that no pixel holds a mixture of two marks.
        self.dress(self.marks, 1, 0.01)
        _coat, whole = walker.layers(seen, walker.rendered(bpy.context.scene, scratch), SCALE)
        self.dress(self.own, 4, 1.5)
        return whole


def saved(path, people):
    """Saves the first of them alone, his poses keyed frame after frame, with no folder of the machine in it, as
    `walker.py` does. The others are the same figure in other clothes, and four would be too large a file; so would the
    heads he is not drawn with."""
    scene, kept = bpy.context.scene, people[0]
    kept.take(0)
    unseen = [part for part in kept.rig.children if part.hide_render and "hand" not in part]
    for thing in [*unseen, *(thing for person in people[1:] for thing in (*person.rig.children, person.rig))]:
        bpy.data.objects.remove(thing)
    kept.rig.location = (0.0, 0.0, 0.0)
    for made in [stuff for stuff in bpy.data.materials if stuff.name.startswith("mark_")]:
        bpy.data.materials.remove(made)
    bpy.data.orphans_purge(do_recursive=True)
    scene.render.filepath = "/" * 1000
    scene.render.filepath = "//"
    for screen in bpy.data.screens:
        for space in (space for area in screen.areas for space in area.spaces):
            if space.type == "FILE_BROWSER" and space.params:
                space.params.directory = b"/" * 400
                space.params.directory = b"//"
    bpy.ops.wm.save_as_mainfile(filepath=str(path.resolve()), compress=True)


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="people.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--who", action="append", choices=list(POSES), help="one of them alone (repeatable; all four)")
    parser.add_argument("--blend", type=Path, help="also save the red car's driver as this .blend file")
    parser.add_argument("--at", choices=list(plan.LAYOUTS), default="today", help="the layout of `scene.py` (today)")
    options = parser.parse_args(given)
    plan.at(options.at)
    out = options.out.resolve()
    for folder in (out / "large", out / "shadow"):
        folder.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    people = [Person(who) for who in options.who or POSES]
    report, shadows = {}, {}
    boxes = {}
    for person in people:
        for frame in range(len(person.poses)):
            person.take(frame)
            boxes.setdefault(person.who, []).append(person.box())
            if max(abs(z) for z in person.soles()) > 0.02:
                raise SystemExit(f"{person.who}, {person.poses[frame]}: a foot is off the ground")
    # One canvas for everybody, the spot they stand on in the same pixel of it, and in its middle, so that a mirrored one has it there too.
    every = [box for each in boxes.values() for box in each]
    left, top = (math.ceil(-min(box[n] for box in every)) for n in (0, 1))
    right, down = (math.ceil(max(box[n] for box in every)) for n in (2, 3))
    left = right = max(left, right)
    walker.CANVAS, walker.ANCHOR = (left + right, top + down), (left, top)
    walker.set_up(SCALE, max(len(person.poses) for person in people))
    for person in people:
        for other in people:
            other.rig.location = (0.0 if other is person else 1000.0, 0.0, 0.0)
        entry = report.setdefault(person.who, {})
        for frame, (street, name) in enumerate(person.poses):
            whole = person.picture(frame, out)
            mirrored = plan.SEEN[street][person.who][1]
            if mirrored:
                whole = whole[:, ::-1]
            stem = f"{person.who.replace(' ', '_')}_{street}_{frame % len(POSES[person.who])}"
            walker.save(out / "large" / f"{stem}.png", whole)
            walker.save(out / f"{stem}.png", walkers.reduced(whole, SCALE))
            entry.setdefault(street, {})[name] = stem
            shadows[stem] = press.pressed(person.rig, mirrored, long.LENGTH)
        print(f"{person.who}: {len(person.poses)} pictures")
    if options.blend:
        saved(options.blend, people)
    width = walker.CANVAS[0]
    spots = {str(mirrored): (width - left if mirrored else left, top) for mirrored in (False, True)}
    pressed = long.render_all(press, shadows, out / "shadow")
    made = {"canvas": walker.CANVAS, "anchor": spots, "poses": report, "shadow": pressed, "boxes": boxes}
    (out / "report.json").write_text(json.dumps(made, indent=1) + "\n", encoding="utf-8")
    print(f"canvas {walker.CANVAS}, anchor {spots}")


main()
