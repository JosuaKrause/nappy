"""Models the mother and her stroller in Blender and renders the game's five views of them, walking and running.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python mother.py -- --out DIR

One unit in the scene is one pixel of the game's picture. She stands over the origin on z = 0 and
faces +x; she walks on the spot, so a foot that stands moves back under her by exactly the ground she
covers. The skeleton, the standing foot, the camera, the light and the way lines are drawn are the
modelled pedestrian's (speckled-magpie), and the camera and light are the modelled car's before that
(rosy-dolphin). The legs, the hips and the lean come from `walk.json` and `run.json` beside this file.
The arms come from no table: each is bent so that its hand stays on the stroller's handle.

She and the stroller are separate pictures, as in the game, which draws the nearer of the two over the
other. `compose.py` reduces them to the game's size. Every run prints how far a standing foot moved
over the game's ground and how far a hand was from its grip, and stops at half a pixel.
"""

import argparse
import itertools
import json
import math
import sys
from dataclasses import dataclass
from pathlib import Path

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector

# ---------------------------------------------------------------- the pictures ---

# How far the camera looks down from level, as for the car and the pedestrian.
PITCH = 40.0
DOWN, UPRIGHT = math.sin(math.radians(PITCH)), math.cos(math.radians(PITCH))

# View name: the way the game moves her on the map, x to the right and y down the screen. The game's
# ground is drawn flat, a pixel south as long as a pixel east, while the camera sees ground that runs
# away from it at `DOWN` (0.64) of its length. `heading()` turns the model so that its steps run along
# the game's ground and not across it.
HALF = math.sqrt(0.5)
VIEWS = {
    "side": (1.0, 0.0),
    "front_diagonal": (HALF, HALF),
    "front": (0.0, 1.0),
    "back_diagonal": (HALF, -HALF),
    "back": (0.0, -1.0),
}
# Each view's canvas and the pixel of it the body stands over, the same for the walk and the run; the
# same for the stroller, whose pixel is the ground under the middle between its wheels.
HER_CANVAS = {
    "side": ((33, 48), (17, 44)),
    "front_diagonal": ((26, 53), (13, 44)),
    "front": ((18, 53), (9, 44)),
    "back_diagonal": ((26, 53), (13, 44)),
    "back": ((18, 54), (9, 45)),
}
STROLLER_CANVAS = {
    "side": ((37, 38), (22, 30)),
    "front_diagonal": ((36, 46), (19, 36)),
    "front": ((24, 36), (12, 28)),
    "back_diagonal": ((36, 41), (19, 31)),
    "back": ((24, 39), (12, 31)),
}
# How far ahead of her the stroller's middle is. Walking south it is drawn nearer, so that the hood hides
# the handle.
AHEAD = dict.fromkeys(VIEWS, 30.0) | {"front": 15.0}
# Where the stroller's pixel lies from hers in each view, in whole pixels. In the side view the stroller
# is drawn four rows higher than the camera has it, so that the near wheels stand on the row her near
# foot stands on; her hands are four rows higher there.
OFFSETS = {"side": (30, -4), "front_diagonal": (16, 16), "front": (0, 10), "back_diagonal": (16, -16), "back": (0, -19)}

LIGHT = Vector((0.0, -0.45, 0.89)).normalized()
OUTLINE, FOLD, SEAM = 0.55, 0.75, 0.5

# ---------------------------------------------------------------- the dress ---


@dataclass(frozen=True)
class Dress:
    """What one parent wears and how the hair falls: the colors are the ones of today's pictures."""

    coat: str
    coat_line: str
    trousers: str
    shoe: str
    skin: str
    hair: str
    hair_style: str
    hood: bool
    hem: float


MOTHER = Dress(
    coat="b34d3e",
    coat_line="5f2d2a",
    trousers="415471",
    shoe="36333a",
    skin="e3a172",
    hair="5e392e",
    hair_style="bob",
    hood=True,
    hem=23.6,
)
LINE = "2a2125"
SKIN_LINE = "7d4a36"
EYE = "2a2125"
HULL, APRON, COVER, TRIM = "3b4a5f", "46566c", "55677f", "4b5058"
CANOPY, CANOPY_LINE, CANOPY_SEAM, INSIDE = "efd4b0", "6d5647", "cb9f7d", "2b282d"
BLANKET, BABY_CAP = "e6c8a0", "b0604c"
TIRE, RIM, HUB, HANDLE = "2d2b31", "5a5c66", "a8604f", "3a3034"
# The share of their color a part keeps where it turns from the light, and the left leg and sleeve,
# the far ones in every view that has a near and a far side.
SHADE = {"coat": 0.8, "hair": 0.5, "skin": 0.93, "canopy": 0.88, "hull": 0.9, "trousers": 0.84}
FAR, FAR_SLEEVE = 0.7, 0.84

# ---------------------------------------------------------------- the skeleton ---

HIP_WIDE, THIGH, SHIN = 2.2, 13.4, 12.6
ANKLE = 2.0  # the ankle's height over a flat sole
HEEL, BALL, TOE = -2.4, 2.8, 5.0  # along the sole, from the ankle
SHOULDER = Vector((0.0, 5.3, 40.2))
UPPER_ARM, FORE_ARM = 9.6, 9.2  # to the elbow, and from it to the middle of the closed hand
NECK, HEAD = 42.0, 48.8
CHIN_UP = 3.0  # she holds her head level, or a little up, so the face shows under the hair from above
HEAD_AHEAD = 0.9  # the head is carried a little ahead of the shoulders
HIP_REST = ANKLE + THIGH + SHIN
STRAIGHT = 6.0  # the least a knee is bent, in degrees

# The handle: the middle of the bar ahead of her, its height on the stroller, and the hands along it.
GRIP_AHEAD, GRIP_HIGH, GRIP_APART = 10.2, 27.5, 5.5
BAR_WIDE = 8.4  # half the length of the crossbar


def grip(view, side):
    """The middle of the bar where a hand closes round it, over her own ground in a view."""
    raised = -OFFSETS[view][1] / UPRIGHT if view == "side" else 0.0
    return Vector((GRIP_AHEAD, side * GRIP_APART, GRIP_HIGH + raised))


def turn(axis, degrees):
    return Matrix.Rotation(math.radians(degrees), 4, axis)


class Gait:
    """One cycle of two steps, read from its table. Phases count eighths of the cycle from 0 to 8."""

    def __init__(self, path):
        self.table = json.loads(path.read_text())
        self.cycle, self.reach = self.table["cycle"], self.table["reach"]

    def told(self, column, phase):
        """A column of the table at a phase, on the straight line between the two rows round it."""
        rows = self.table[column]
        at = (phase % 8.0) * len(rows) / 8.0
        before = math.floor(at)
        part = at - before
        return rows[before % len(rows)] * (1.0 - part) + rows[(before + 1) % len(rows)] * part

    def stands(self, phase):
        return phase <= self.table["stands_until"]

    def standing_foot(self, phase):
        """A standing foot: where its ankle is ahead of her, how high, and the sole's tip.

        The sole lies on one spot of the ground, so it moves back under her by exactly the ground she
        covers. Tipped up on the heel or on the ball, it keeps that end where it was.
        """
        flat, tip = self.reach - self.cycle / 8.0 * phase, self.told("sole", phase)
        hinge = HEEL if tip > 0.0 else BALL
        angle = math.radians(tip)
        x = flat + hinge - hinge * math.cos(angle) - ANKLE * math.sin(angle)
        return x, -hinge * math.sin(angle) + ANKLE * math.cos(angle), tip

    def hips_over(self, phase, hip_x, knee):
        """How high the hips are over a standing foot when its knee has that bend."""
        x, z, _tip = self.standing_foot(phase)
        reach = math.sqrt(THIGH**2 + SHIN**2 + 2.0 * THIGH * SHIN * math.cos(math.radians(knee)))
        return z + math.sqrt(reach**2 - (x - hip_x) ** 2)

    def hips(self, first):
        """The hips' height at a phase of the right leg.

        The leg whose foot came down last bears her, and the hips stand over it as its knee's bend
        says. With both feet down they come low enough for the one behind to reach the ground too.
        With neither down they rise over the line from the last push to the next touch.
        """
        phases = {-1.0: first % 8.0, 1.0: (first + 4.0) % 8.0}
        standing = {side: phase for side, phase in phases.items() if self.stands(phase)}
        if not standing:
            off = self.table["stands_until"]
            into = (first % 4.0 - off) / (4.0 - off)
            start = first - first % 4.0
            lift = 4.0 * into * (1.0 - into) * self.table["flight_rise"]
            return self.hips(start + off) * (1.0 - into) + self.hips(start + 4.0) * into + lift
        bearer = min(standing.values())
        heights = []
        for side, phase in standing.items():
            hip_x = (turn("Z", self.told("hip_turn", first)) @ Vector((0.0, side * HIP_WIDE, 0.0))).x
            knee = self.told("knee", phase) if phase == bearer else STRAIGHT
            heights.append(self.hips_over(phase, hip_x, knee))
        return min(heights)


def bend_to(start, end, upper, lower, pole):
    """The middle joint of a limb of two bones, on the side of the straight line that `pole` points to."""
    way = end - start
    length = way.length
    if length >= upper + lower:
        raise ValueError(f"the limb reaches {upper + lower:.2f} and is asked for {length:.2f}")
    along = (upper**2 - lower**2 + length**2) / (2.0 * length)
    way /= length
    out = (pole - way * pole.dot(way)).normalized()
    middle = start + way * along + out * math.sqrt(upper**2 - along**2)
    return middle, 180.0 - math.degrees((start - middle).angle(end - middle))


def hung(start, end):
    """The turn that takes a bone hanging straight down onto the way from `start` to `end`."""
    return Vector((0.0, 0.0, -1.0)).rotation_difference(end - start).to_matrix().to_4x4()


def pose(gait, view, frame, frames):
    """Every bone's move from the rest pose at a frame, and what there is to say of each limb."""
    moves, told = {}, {}

    def move(name, start, to, turned):
        moves[name] = Matrix.Translation(to) @ turned @ Matrix.Translation(-start)

    first = 8.0 * frame / frames
    hips = gait.hips(first)
    move("pelvis", Vector((0.0, 0.0, HIP_REST)), Vector((0.0, 0.0, hips)), turn("Z", gait.told("hip_turn", first)))
    waist = Vector((0.0, 0.0, HIP_REST + 2.0))
    lean = gait.told("lean", first)
    move("chest", waist, moves["pelvis"] @ waist, turn("Z", gait.told("shoulder_turn", first)) @ turn("Y", lean))
    neck = Vector((0.0, 0.0, NECK))
    move("head", neck, moves["chest"] @ neck, turn("Y", -CHIN_UP))
    for name, side in (("R", -1.0), ("L", 1.0)):
        phase = first if name == "R" else (first + 4.0) % 8.0
        hip_rest = Vector((0.0, side * HIP_WIDE, HIP_REST))
        hip = moves["pelvis"] @ hip_rest
        if gait.stands(phase):
            x, z, tip = gait.standing_foot(phase)
            toe_tip = max(tip, 0.0)
        else:
            thigh = math.radians(gait.told("thigh", phase))
            shin = thigh - math.radians(gait.told("knee", phase))
            x = hip.x + THIGH * math.sin(thigh) + SHIN * math.sin(shin)
            z = hip.z - THIGH * math.cos(thigh) - SHIN * math.cos(shin)
            tip = toe_tip = gait.told("sole", phase)
            # A swinging shoe clears the ground.
            slope = math.radians(tip)
            z += max(0.0, *(-(z + end * math.sin(slope) - ANKLE * math.cos(slope)) for end in (HEEL, TOE)))
        ankle = Vector((x, hip.y, z))
        knee, bend = bend_to(hip, ankle, THIGH, SHIN, Vector((1.0, 0.0, 0.0)))
        move(f"thigh.{name}", hip_rest, hip, hung(hip, knee))
        move(f"shin.{name}", hip_rest - Vector((0.0, 0.0, THIGH)), knee, hung(knee, ankle))
        move(f"foot.{name}", Vector((0.0, side * HIP_WIDE, ANKLE)), ankle, turn("Y", -tip))
        ball = Vector((BALL, side * HIP_WIDE, 0.0))
        move(f"toes.{name}", ball, moves[f"foot.{name}"] @ ball, turn("Y", -toe_tip))

        shoulder_rest = Vector((SHOULDER.x, side * SHOULDER.y, SHOULDER.z))
        shoulder, hand = moves["chest"] @ shoulder_rest, grip(view, side)
        elbow, arm_bend = bend_to(shoulder, hand, UPPER_ARM, FORE_ARM, Vector((-0.35, side * 0.12, -1.0)))
        move(f"arm.{name}", shoulder_rest, shoulder, hung(shoulder, elbow))
        move(f"forearm.{name}", shoulder_rest - Vector((0.0, 0.0, UPPER_ARM)), elbow, hung(elbow, hand))
        told[name] = {
            "does": gait.table["does"][round(phase) % len(gait.table["does"])],
            "stands": gait.stands(phase),
            "ankle": (round(x, 2), round(z, 2)),
            "knee": round(bend, 1),
            "elbow": round(arm_bend, 1),
        }
    return moves, {"hips": round(hips, 2), **told}


# ---------------------------------------------------------------- the materials ---


def linear(code):
    channels = [int(code[i : i + 2], 16) / 255.0 for i in (0, 2, 4)]
    return (*(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in channels), 1.0)


def toned(code, share):
    return "".join(f"{round(int(code[i : i + 2], 16) * share):02x}" for i in (0, 2, 4))


def material(code, shade=None, turns_at=0.15):
    """A material of one flat color, or of two flat steps of it: its own, and `shade` of it away from the light."""
    made = bpy.data.materials.new(f"{code}_{shade}")
    if made.node_tree is None:
        made.use_nodes = True
    nodes, links = made.node_tree.nodes, made.node_tree.links
    nodes.clear()
    out = nodes.new("ShaderNodeOutputMaterial")
    glow = nodes.new("ShaderNodeEmission")
    links.new(glow.outputs[0], out.inputs["Surface"])
    if shade is None:
        glow.inputs["Color"].default_value = linear(code)
        return made
    geometry = nodes.new("ShaderNodeNewGeometry")
    facing = nodes.new("ShaderNodeVectorMath")
    facing.operation = "DOT_PRODUCT"
    facing.inputs[1].default_value = LIGHT
    links.new(geometry.outputs["Normal"], facing.inputs[0])
    steps = nodes.new("ShaderNodeValToRGB")
    steps.color_ramp.interpolation = "CONSTANT"
    for element, at, share in zip(steps.color_ramp.elements, (0.0, turns_at), (shade, 1.0), strict=True):
        element.position = at
        element.color = linear(toned(code, share))
    links.new(facing.outputs["Value"], steps.inputs["Fac"])
    links.new(steps.outputs["Color"], glow.inputs["Color"])
    return made


# ---------------------------------------------------------------- the meshes ---


class Parts:
    """Makes the meshes of one thing. Each has a `group`, and a line is drawn where two groups meet.

    Two groups whose names agree up to the dot are one thing in two pieces, and the line between them
    is a thinner seam in the group's own seam color.
    """

    def __init__(self, rig):
        self.rig = rig

    def skin(self, name, vertices, faces, stuff, group, line, seam=None, weigh=None, smooth=True):
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata([tuple(v) for v in vertices], [], faces)
        work = bmesh.new()
        work.from_mesh(mesh)
        bmesh.ops.recalc_face_normals(work, faces=work.faces)
        work.to_mesh(mesh)
        work.free()
        mesh.materials.append(stuff)
        if smooth:
            mesh.shade_smooth()
        made = bpy.data.objects.new(name, mesh)
        made.parent = self.rig
        made["group"], made["line"], made["seam"] = group, line, seam or line
        bpy.context.collection.objects.link(made)
        if weigh:
            for vertex in mesh.vertices:
                for bone, share in weigh(vertex.co).items():
                    if share > 0.0:
                        held = made.vertex_groups.get(bone) or made.vertex_groups.new(name=bone)
                        held.add([vertex.index], share, "REPLACE")
            made.modifiers.new("skeleton", "ARMATURE").object = self.rig
        return made

    def loft(self, name, rings, *rest, sides=32, square=2.0, narrows=None, sinks=None, **more):
        """A closed skin over level rings: (middle x, middle y, height, half depth, half width).

        `square` is 2 for ellipses; more makes them boxier. `narrows` says what share of the width is
        kept at a place along the length, and `sinks` where a point of it goes from its height there.
        """

        def out(value):
            return math.copysign(abs(value) ** (2.0 / square), value)

        around = [(out(math.cos(math.tau * i / sides)), out(math.sin(math.tau * i / sides))) for i in range(sides)]
        kept, sunk = narrows or (lambda _x: 1.0), sinks or (lambda _x, z: z)
        vertices = [(x + a * c, y + b * s * kept(x + a * c), sunk(x + a * c, z)) for x, y, z, a, b in rings for c, s in around]
        faces = [
            (r * sides + i, r * sides + (i + 1) % sides, (r + 1) * sides + (i + 1) % sides, (r + 1) * sides + i)
            for r in range(len(rings) - 1)
            for i in range(sides)
        ]
        faces += [tuple(range(sides)), tuple((len(rings) - 1) * sides + i for i in range(sides))]
        return self.skin(name, vertices, faces, *rest, **more)

    def egg(self, name, middle, radii, *rest, reach=None, **more):
        """An egg of the three radii. `reach` takes a direction from its middle and says how much of them it has."""
        work, fine = bmesh.new(), 2 if reach else 1
        bmesh.ops.create_uvsphere(work, u_segments=48 * fine, v_segments=32 * fine, radius=1.0)
        if reach:
            for vertex in work.verts:
                vertex.co *= reach(vertex.co.copy())
        work.verts.index_update()
        vertices = [[m + r * c for m, r, c in zip(middle, radii, v.co, strict=True)] for v in work.verts]
        faces = [tuple(v.index for v in face.verts) for face in work.faces]
        work.free()
        return self.skin(name, vertices, faces, *rest, **more)

    def rod(self, name, start, end, radius, *rest, sides=12, **more):
        start, end = Vector(start), Vector(end)
        stand = hung(start, end)
        ring = [Vector((radius * math.cos(math.tau * i / sides), radius * math.sin(math.tau * i / sides), 0.0)) for i in range(sides)]
        vertices = [end_ + stand @ v for end_ in (start, end) for v in ring]
        faces = [(i, (i + 1) % sides, sides + (i + 1) % sides, sides + i) for i in range(sides)]
        faces += [tuple(range(sides)), tuple(range(sides, 2 * sides))]
        return self.skin(name, vertices, faces, *rest, **more)


def ramp(value, low, high):
    return min(1.0, max(0.0, (value - low) / (high - low)))


# ---------------------------------------------------------------- the parent ---


def skeleton():
    """The armature at rest: standing straight, arms down."""
    made = bpy.data.objects.new("parent", bpy.data.armatures.new("skeleton"))
    bpy.context.collection.objects.link(made)
    bpy.context.view_layer.objects.active = made
    bpy.ops.object.mode_set(mode="EDIT")
    bones = made.data.edit_bones

    def bone(name, start, end, parent=None):
        new = bones.new(name)
        new.head, new.tail = start, end
        new.parent = bones[parent] if parent else None

    bone("pelvis", (0, 0, HIP_REST), (0, 0, HIP_REST + 2.0))
    bone("chest", (0, 0, HIP_REST + 2.0), (0, 0, NECK), "pelvis")
    bone("head", (0, 0, NECK), (0, 0, HEAD + 5.0), "chest")
    for side, name in ((-1.0, "R"), (1.0, "L")):
        y = side * HIP_WIDE
        bone(f"thigh.{name}", (0, y, HIP_REST), (0, y, HIP_REST - THIGH), "pelvis")
        bone(f"shin.{name}", (0, y, HIP_REST - THIGH), (0, y, ANKLE), f"thigh.{name}")
        bone(f"foot.{name}", (0, y, ANKLE), (BALL, y, 0), f"shin.{name}")
        bone(f"toes.{name}", (BALL, y, 0), (TOE, y, 0), f"foot.{name}")
        x, y, z = SHOULDER.x, side * SHOULDER.y, SHOULDER.z
        bone(f"arm.{name}", (x, y, z), (x, y, z - UPPER_ARM), "chest")
        bone(f"forearm.{name}", (x, y, z - UPPER_ARM), (x, y, z - UPPER_ARM - FORE_ARM), f"arm.{name}")
    bpy.ops.object.mode_set(mode="OBJECT")
    return made


def key(rig, gait, view, frames):
    """Writes the gait into the skeleton as one key a frame, the hands where the view has the handle."""
    rows = []
    for frame in range(frames + 1):
        moves, row = pose(gait, view, frame % frames, frames)
        rows.append({"frame": frame + 1, **row})
        for bone in rig.pose.bones:
            rest = bone.bone.matrix_local
            posed = moves[bone.name] @ rest
            held = rest
            if bone.parent:
                parent_rest = bone.parent.bone.matrix_local
                held = moves[bone.parent.name] @ parent_rest @ (parent_rest.inverted() @ rest)
            bone.rotation_mode = "QUATERNION"
            bone.matrix_basis = held.inverted() @ posed
            bone.keyframe_insert("location", frame=frame)
            bone.keyframe_insert("rotation_quaternion", frame=frame)
    return rows[:-1]


def build_parent(dress):
    rig = skeleton()
    parts = Parts(rig)
    coat = material(dress.coat, SHADE["coat"])
    coat_far = material(toned(dress.coat, FAR_SLEEVE), SHADE["coat"])
    cloth = material(dress.trousers, SHADE["trousers"])
    cloth_far = material(toned(dress.trousers, FAR), SHADE["trousers"])
    skin = material(dress.skin, SHADE["skin"], -0.1)
    coat_line = dress.coat_line

    def torso(at):
        """The coat follows the chest above the waist, the hips below it, and the thighs at its hem."""
        up = ramp(at.z, HIP_REST - 1.0, HIP_REST + 8.0)
        hem = 0.6 * ramp(-at.z, -(HIP_REST - 1.0), -(HIP_REST - 6.0))
        left = ramp(at.y, -3.0, 3.0)
        low = 1.0 - up
        return {
            "chest": up,
            "pelvis": low * (1.0 - hem),
            "thigh.L": low * hem * left,
            "thigh.R": low * hem * (1.0 - left),
        }

    # Middle, height, half depth, half width: the front hangs straight from the chest to the hem.
    rings = [(-0.1, dress.hem, 3.7, 5.6), (-0.1, 27.5, 3.7, 5.2), (0.1, 32.0, 3.5, 4.6), (0.1, 37.0, 3.7, 5.1)]
    rings += [(0.0, 39.8, 3.5, 5.3), (0.1, 41.6, 3.0, 4.4), (0.3, 42.9, 2.3, 3.0)]
    parts.loft("coat", [(x, 0.0, z, a, b) for x, z, a, b in rings], coat, "coat", coat_line, weigh=torso)
    # The front's closing, a strip of the line's color from the collar to the hem.
    strip = [(x + a + 0.12, y, z) for x, z, a, _b in rings for y in (-0.32, 0.32)]
    faces = [(2 * r, 2 * r + 1, 2 * r + 3, 2 * r + 2) for r in range(len(rings) - 1)]
    parts.skin("closing", strip, faces, material(toned(dress.coat, 0.58)), "coat", coat_line, weigh=torso)

    def chest(_at):
        return {"chest": 1.0}

    if dress.hood:
        parts.egg("hood", (-1.9, 0.0, 41.5), (2.5, 4.4, 2.7), coat, "hood", coat_line, weigh=chest)
    parts.loft("neck", [(0.3 + x, 0.0, z, 1.8, 1.8) for x, z in ((0.0, 41.5), (HEAD_AHEAD * 0.8, 46.0))], skin, "face", SKIN_LINE, weigh=chest)
    for side, name in ((-1.0, "R"), (1.0, "L")):
        build_limbs(parts, dress, side, name, *((coat, cloth) if name == "R" else (coat_far, cloth_far)), skin, coat)
    build_head(parts, dress, skin)
    return rig


def build_limbs(parts, dress, side, name, sleeve, cloth, skin, coat):
    y, knee = side * HIP_WIDE, HIP_REST - THIGH

    def leg(at):
        down = ramp(-at.z, -(knee + 1.8), -(knee - 1.8))
        return {f"thigh.{name}": 1.0 - down, f"shin.{name}": down}

    # What the coat covers of the leg is coat too, so a lifted thigh raises the hem and does not come
    # through it.
    tops = [(0.0, y, z, r, r) for z, r in ((HIP_REST + 0.5, 2.6), (HIP_REST - 2.5, 2.9), (dress.hem, 2.9))]
    parts.loft(f"skirt.{name}", tops, coat, "coat", dress.coat_line, weigh=leg)
    heights = [dress.hem + 1.0, knee + 4.0, knee + 1.8, knee + 0.9, knee, knee - 0.9, knee - 1.8, 6.5, ANKLE]
    widths = [2.4, 2.35, 2.25, 2.2, 2.2, 2.15, 2.1, 1.9, 1.8]
    rings = [(0.0, y, z, r, r) for z, r in zip(heights, widths, strict=True)]
    parts.loft(f"leg.{name}", rings, cloth, f"leg.{name}", LINE, weigh=leg)

    def sole(at):
        toes = ramp(at.x, BALL - 0.6, BALL + 0.6)
        return {f"foot.{name}": 1.0 - toes, f"toes.{name}": toes}

    along = [(HEEL, 1.2, 2.7), (HEEL + 0.6, 1.6, 3.0), (0.8, 1.7, 3.1), (BALL - 0.6, 1.8, 2.6), (BALL, 1.8, 2.4)]
    along += [(BALL + 0.6, 1.7, 2.2), (TOE - 0.5, 1.4, 1.8), (TOE, 0.8, 1.2)]
    points = []
    for x, half, high in along:
        points += [(x, y - half, 0), (x, y + half, 0), (x, y + half * 0.8, high), (x, y - half * 0.8, high)]
    faces = [
        (4 * r + i, 4 * r + (i + 1) % 4, 4 * r + 4 + (i + 1) % 4, 4 * r + 4 + i)
        for r in range(len(along) - 1)
        for i in range(4)
    ]
    faces += [(0, 1, 2, 3), tuple(4 * len(along) - 4 + i for i in range(4))]
    stuff = material(dress.shoe if name == "R" else toned(dress.shoe, FAR))
    parts.skin(f"shoe.{name}", points, faces, stuff, f"leg.{name}", LINE, weigh=sole)

    sx, sy, sz = SHOULDER.x, side * SHOULDER.y, SHOULDER.z
    elbow = sz - UPPER_ARM

    def arm(at):
        down = ramp(-at.z, -(elbow + 1.4), -(elbow - 1.4))
        return {f"arm.{name}": 1.0 - down, f"forearm.{name}": down}

    rings = [(sx, sy - side * 0.7, sz + 1.3, 0.9, 0.9), (sx, sy - side * 0.3, sz + 0.7, 1.7, 1.6)]
    rings += [(sx, sy, sz - 1.0, 2.0, 1.9), (sx, sy, elbow + 1.4, 1.85, 1.75), (sx, sy, elbow, 1.85, 1.75)]
    rings += [(sx, sy, elbow - 1.4, 1.8, 1.7), (sx, sy, elbow - FORE_ARM + 2.0, 1.7, 1.6)]
    parts.loft(f"sleeve.{name}", rings, sleeve, f"arm.{name}", dress.coat_line, weigh=arm)
    hand = (sx, sy, elbow - FORE_ARM)
    parts.egg(f"hand.{name}", hand, (1.7, 1.6, 2.1), skin, f"hand.{name}", SKIN_LINE, weigh=lambda _at: {f"forearm.{name}": 1.0})


def build_head(parts, dress, skin):
    def head(_at):
        return {"head": 1.0}

    crown = material(dress.hair, SHADE["hair"], 0.1)
    back = material(toned(dress.hair, SHADE["hair"]))
    parts.egg("face", (HEAD_AHEAD + 0.4, 0.0, HEAD - 0.2), (3.9, 3.7, 4.4), skin, "face", SKIN_LINE, weigh=head)

    def open_to(low, brow, lumps):
        """The hair sinks under the skin over the face, ahead of the ears and under the brow.

        `lumps` is how uneven it is, so that its edge is one of locks and not of a cap.
        """

        def reach(way):
            brow_here = brow + 0.12 * way.y  # it falls from a parting on one side
            inside = min((way.x - low) / 0.15, (brow_here - way.z) / 0.12)
            around = math.atan2(way.y, way.x)
            uneven = math.sin(7.0 * around + 5.0 * way.z) + 0.7 * math.sin(11.0 * around - 8.0 * way.z)
            return (1.0 + lumps * uneven) * (1.0 - 0.25 * ramp(inside, -0.5, 0.5))

        return reach

    low = -0.02
    top = (HEAD_AHEAD + 0.1, 0.0, HEAD + 0.7), (4.1, 4.2, 4.0)
    parts.egg("crown", *top, crown, "hair", LINE, reach=open_to(low, 0.3, 0.035), weigh=head)
    if dress.hair_style == "bob":
        nape = (HEAD_AHEAD - 0.7, 0.0, HEAD - 1.2), (3.6, 4.4, 4.3)
        parts.egg("nape", *nape, back, "hair", LINE, reach=open_to(low + 0.16, 2.0, 0.07), weigh=head)
    parts.egg("nose", (HEAD_AHEAD + 4.1, 0.0, HEAD - 0.7), (0.6, 0.5, 0.65), skin, "face", SKIN_LINE, weigh=head)
    eye = material(EYE)
    for side in (-1.0, 1.0):
        parts.egg("eye", (HEAD_AHEAD + 3.75, side * 1.6, HEAD + 0.2), (0.45, 0.45, 0.65), eye, "face", SKIN_LINE, weigh=head)


# ---------------------------------------------------------------- the stroller ---

WHEEL, WHEELS_APART, TRACK, TIRE_WIDE = 4.2, 9.2, 9.2, 0.8
# The tub: its underside, its level rim, half its length and half its width at the rim.
FLOOR, RIM_HIGH, TUB_LONG, TUB_WIDE = 12.6, 21.6, 14.2, 10.4
COVER_HIGH = 21.1  # the highest the cover lies: under the rim
PIVOT, HOOD_LONG, HOOD_HIGH = 0.6, 13.6, 12.0  # where the hood turns on the rim, and how far it reaches from there
SPOKES = 4  # two light and two dark, so that a wheel looks the same after half a turn


def build_stroller():
    """The stroller, its ground under the middle between the wheels at the origin, its front toward +x."""
    rig = bpy.data.objects.new("stroller", None)
    bpy.context.collection.objects.link(rig)
    parts = Parts(rig)
    build_tub(parts)
    build_bed(parts)
    build_hood(parts)
    build_frame(parts)
    for end in (-1.0, 1.0):
        for side in (-1.0, 1.0):
            build_wheel(parts, end * WHEELS_APART, side, f"wheel.{end:.0f}{side:.0f}")
    covered = max(v.co.z for part in meshes_of(rig) if part.name.startswith("cover") for v in part.data.vertices)
    print(f"the cover lies {RIM_HIGH - covered:.2f} px under the rim")
    if covered > RIM_HIGH:
        raise SystemExit("the cover stands above the rim")
    return rig


def build_tub(parts):
    """An open basin with a level rim all round, its sides narrower below."""
    line, top = toned(HULL, 0.6), RIM_HIGH
    outside = [(FLOOR, 0.80, 0.76), (FLOOR + 0.8, 0.87, 0.84), (FLOOR + 4.0, 0.94, 0.93), (top - 1.7, 0.985, 0.98)]
    skin = [(0.0, 0.0, z, TUB_LONG * a, TUB_WIDE * b) for z, a, b in outside]
    parts.loft("hull", skin, material(HULL, SHADE["hull"]), "hull", line, square=4.0)
    # The rim: a band that stands a little out from the sides and turns over into the tub.
    turns = [(top - 1.6, 0.15), (top, 0.15), (top, -0.7), (top - 1.4, -0.75)]
    band = [(0.0, 0.0, z, TUB_LONG + out, TUB_WIDE + out) for z, out in turns]
    parts.loft("rim", band, material(APRON), "hull.rim", line, seam=line, square=4.0)


def build_bed(parts):
    """The cover flat inside the tub up to the baby's chest, its edge folded back, and the head on a pillow."""
    long, wide = TUB_LONG - 1.0, TUB_WIDE - 1.0
    line, fold = toned(BLANKET, 0.5), material(BLANKET)

    def sheet(name, start, end, high, stuff, group, edge):
        """A flat slab over the tub's width between two places along it, following the tub's round corners."""
        steps = [start + (end - start) * i / 12 for i in range(13)]
        half = [wide * (1.0 - min(1.0, abs(x) / long) ** 4.0) ** 0.25 for x in steps]
        points = [(x, side * h, z) for x, h in zip(steps, half, strict=True) for z in (high - 1.0, high) for side in (-1, 1)]
        faces = []
        for n in range(12):
            a, b = 4 * n, 4 * n + 4
            faces += [(a + 2, a + 3, b + 3, b + 2), (a, b, b + 1, a + 1), (a, a + 2, b + 2, b), (a + 1, b + 1, b + 3, a + 3)]
        faces += [(0, 1, 3, 2), (48, 50, 51, 49)]
        parts.skin(name, points, faces, stuff, group, edge, smooth=False)

    sheet("mattress", -long, long, COVER_HIGH - 0.5, material(toned(BLANKET, 0.94)), "baby.bed", line)
    sheet("cover", -long, 0.0, COVER_HIGH - 0.2, material(COVER), "cover", toned(HULL, 0.6))
    sheet("cover.fold", -1.8, 1.2, COVER_HIGH, fold, "baby.fold", line)
    parts.egg("pillow", (8.6, 0.0, COVER_HIGH - 0.6), (3.6, 5.6, 1.5), material("f3e6cf"), "baby.pillow", line)
    skin = material(MOTHER.skin)
    parts.egg("baby", (6.4, 0.0, COVER_HIGH + 1.4), (2.8, 2.9, 2.8), skin, "baby", line)
    parts.egg("cap", (7.6, 0.0, COVER_HIGH + 1.7), (2.8, 3.5, 3.3), material(BABY_CAP), "cap", toned(BABY_CAP, 0.5))
    for side in (-1.0, 1.0):
        parts.egg("eye", (4.2, side * 1.05, COVER_HIGH + 2.9), (0.4, 0.42, 0.45), material(EYE), "baby", line)


def build_frame(parts):
    """The frame the tub hangs in: on each side a tube from the rear wheel to the handle and one to the front wheel.

    The handle is one crossbar between the two sides. It is not drawn walking south, where the hood hides it.
    """
    tube, bar, axle = material(TRIM), material(HANDLE), WHEEL
    for end in (-1.0, 1.0):
        at = end * WHEELS_APART
        parts.rod("axle", (at, -TRACK, axle), (at, TRACK, axle), 0.45, tube, "chassis", LINE)
    # The bar stops where a hand closes round it, since her picture, with the hand, lies under this one.
    x, shut = GRIP_AHEAD - AHEAD["side"], 1.2
    for low, high in ((-BAR_WIDE, -GRIP_APART - shut), (shut - GRIP_APART, GRIP_APART - shut), (GRIP_APART + shut, BAR_WIDE)):
        parts.rod("handle.grip", (x, low, GRIP_HIGH), (x, high, GRIP_HIGH), 0.75, bar, "handle", LINE)
    for side in (-1.0, 1.0):
        low, top = Vector((-WHEELS_APART, side * (TRACK - 1.3), axle)), Vector((x, side * BAR_WIDE, GRIP_HIGH))
        parts.rod("handle.tube", low, top, 0.6, tube, "chassis", LINE)
    for side in (-1.0, 1.0):
        front, joint = Vector((WHEELS_APART, side * (TRACK - 1.3), axle)), Vector((-WHEELS_APART - 2.4, side * 7.4, FLOOR - 1.0))
        parts.rod("tube.front", front, joint, 0.6, tube, "chassis", LINE)
        parts.rod("tube.post", front, (WHEELS_APART - 2.6, side * 7.0, FLOOR + 0.6), 0.6, tube, "chassis", LINE)


def build_hood(parts):
    """The hood: a quarter of a ball on three bows over the head end, open toward her, its edge on the rim.

    The bows turn about one pivot on each side of the rim, from upright at the open edge down to the
    rim at the front, and the cloth between two of them has a seam at each.
    """
    inner, across, opened = 0.93, 28, 97.0
    bows = (0.0, 33.0, 65.0, opened)

    def arch(angle, size):
        rows = []
        for i in range(across + 1):
            at = math.pi * i / across
            wide = math.copysign(abs(math.cos(at)) ** 0.66, math.cos(at)) * (TUB_WIDE - 0.2) * size
            high = abs(math.sin(at)) ** 0.66 * size
            lean = math.radians(angle)
            rows.append((PIVOT + high * HOOD_LONG * math.cos(lean), wide, RIM_HIGH + high * HOOD_HIGH * math.sin(lean)))
        return rows

    def sheet(name, arches, stuff, group):
        vertices = [point for row in arches for point in row]
        step = across + 1
        faces = [
            (r * step + i, r * step + i + 1, (r + 1) * step + i + 1, (r + 1) * step + i)
            for r in range(len(arches) - 1)
            for i in range(across)
        ]
        made = parts.skin(name, vertices, faces, stuff, group, CANOPY_LINE, seam=CANOPY_SEAM)
        # An open sheet has no inside for the normals to be turned from, so they are turned outward here.
        middle = Vector((PIVOT, 0.0, RIM_HIGH))
        for face in made.data.polygons:
            if face.normal.dot(face.center - middle) < 0.0:
                face.flip()

    cloth = material(CANOPY, SHADE["canopy"], 0.35)
    for n, (low, high) in enumerate(itertools.pairwise(bows)):
        arches = [arch(low + (high - low) * i / 8, 1.0) for i in range(9)]
        sheet(f"canopy.{n}", arches, cloth, f"canopy.{n}")
    sheet("lining", [arch(opened * i / 16, inner) for i in range(17)], material(INSIDE), "lining")
    sheet("edge", [arch(opened, 1.0), arch(opened, inner)], material(toned(CANOPY, 0.84)), "canopy.2")
    for side in (-1.0, 1.0):
        at = side * (TUB_WIDE + 0.1)
        parts.rod("pivot", (PIVOT, at, RIM_HIGH + 0.2), (PIVOT, at + side * 0.5, RIM_HIGH + 0.2), 1.0, material(TRIM), "pivot", LINE, sides=20)


def build_wheel(parts, at, side, name):
    """A wheel that turns about its own axle, as an object of its own under the stroller.

    It is a tire, a lighter rim inside it, four spokes before a dark disc, and a hub. Open spokes are two
    pixels apart in the game's picture and fill with the line round them.
    """
    hub = bpy.data.objects.new(name, None)
    hub.parent, hub.location = parts.rig, (at, side * TRACK, WHEEL)
    bpy.context.collection.objects.link(hub)
    made = Parts(hub)
    line, around = toned(TIRE, 0.7), 40

    def hoop(title, outer, inner, half, stuff):
        rings = [(outer, -half), (outer, half), (inner, half), (inner, -half)]
        turns = [math.tau * i / around for i in range(around)]
        points = [(r * math.cos(t), y, r * math.sin(t)) for r, y in rings for t in turns]
        faces = [
            (r * around + i, r * around + (i + 1) % around, (r + 1) % 4 * around + (i + 1) % around, (r + 1) % 4 * around + i)
            for r in range(4)
            for i in range(around)
        ]
        made.skin(title, points, faces, stuff, "wheel", line, smooth=False)

    hoop("tire", WHEEL, WHEEL * 0.74, TIRE_WIDE, material(TIRE))
    hoop("rim", WHEEL * 0.76, WHEEL * 0.6, TIRE_WIDE * 0.9, material(RIM))
    disc = TIRE_WIDE * 0.3
    made.rod("disc", (0, -disc, 0), (0, disc, 0), WHEEL * 0.66, material(toned(RIM, 0.55)), "wheel", line, sides=32, smooth=False)
    for n in range(SPOKES):
        angle = math.tau * n / SPOKES
        for out in (-disc, disc):
            tip = (WHEEL * 0.68 * math.cos(angle), out, WHEEL * 0.68 * math.sin(angle))
            made.rod("spoke", (0, out, 0), tip, 0.42, material(RIM if n % 2 == 0 else toned(RIM, 0.78)), "wheel", line, sides=8)
    made.rod("hub", (0, -TIRE_WIDE, 0), (0, TIRE_WIDE, 0), 0.8, material(HUB), "wheel", line, sides=16, smooth=False)


def roll(rig, ground):
    """Turns the wheels as far as that much ground does."""
    for hub in rig.children:
        if hub.name.startswith("wheel."):
            hub.rotation_euler = (0.0, ground / WHEEL, 0.0)


# ---------------------------------------------------------------- the camera ---


def ground_seen(view):
    """The model's ground under one pixel of the game's, along the way the view walks."""
    across, down = VIEWS[view]
    return Vector((across, -down / DOWN))


def heading(view):
    way = ground_seen(view)
    return math.atan2(way.y, way.x)


def on_canvas(point):
    """Where a point of the scene falls in the picture, in the game's pixels from the origin's, y down."""
    return Vector((point.x, -(point.y * DOWN + point.z * UPRIGHT)))


def set_up():
    """The renderer, the same for every view, as the car's was."""
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.use_denoising = False
    scene.cycles.max_bounces = 0
    scene.render.film_transparent = True
    scene.render.dither_intensity = 0.0
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    camera = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    camera.data.type = "ORTHO"
    camera.data.clip_end = 1000.0
    scene.collection.objects.link(camera)
    scene.camera = camera
    return scene


def frame_up(scene, canvas, anchor, scale):
    """Points the camera so that the origin falls on the anchor pixel of the canvas."""
    pitch = math.radians(PITCH)
    up = Vector((0.0, math.sin(pitch), math.cos(pitch)))
    back = Vector((0.0, -math.cos(pitch), math.sin(pitch)))
    middle = Vector((canvas[0] / 2.0 - anchor[0], 0.0, 0.0)) + up * (anchor[1] - canvas[1] / 2.0)
    camera = scene.camera
    camera.data.ortho_scale = max(canvas)
    camera.location = middle + back * 200.0
    camera.rotation_euler = Matrix((Vector((1.0, 0.0, 0.0)), up, back)).transposed().to_euler()
    scene.render.resolution_x, scene.render.resolution_y = canvas[0] * scale, canvas[1] * scale


# ---------------------------------------------------------------- the picture and its lines ---


def rendered(scene, path):
    """The scene's picture as an array of rows from the bottom up, and the file it went through gone."""
    scene.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)
    picture = bpy.data.images.load(str(path))
    picture.alpha_mode = "STRAIGHT"
    picture.colorspace_settings.name = "Non-Color"
    width, height = picture.size
    pixels = np.empty(width * height * 4, dtype=np.float32)
    picture.pixels.foreach_get(pixels)
    bpy.data.images.remove(picture)
    path.unlink()
    return pixels.reshape(height, width, 4)


def save(path, pixels):
    height, width = pixels.shape[:2]
    made = bpy.data.images.new("finished", width, height, alpha=True)
    made.pixels.foreach_set(pixels.astype(np.float32).ravel())
    made.filepath_raw = str(path)
    made.file_format = "PNG"
    made.save()
    bpy.data.images.remove(made)


def moved(grid, dy, dx):
    """The grid shifted by whole pixels, empty where nothing moved in."""
    made = np.zeros_like(grid)
    height, width = grid.shape[:2]
    made[max(dy, 0) : height + min(dy, 0), max(dx, 0) : width + min(dx, 0)] = grid[
        max(-dy, 0) : height + min(-dy, 0), max(-dx, 0) : width + min(-dx, 0)
    ]
    return made


def meshes_of(rig):
    return [thing for thing in rig.children_recursive if thing.type == "MESH"]


class Pen:
    """Renders one thing (the parent or the stroller) with its lines, in one picture.

    The lines come from a second render that says of every pixel which group of parts it belongs to.
    The outline runs round the whole thing, outside it, and a fold's line along the edge between two
    groups, half on each side. Each is in the color of the line of the group beside it, as today's
    pictures outline the coat in a dark red and the canopy in a brown.
    """

    def __init__(self, scene, rig, scale):
        self.scene, self.rig, self.scale = scene, rig, scale
        self.meshes = meshes_of(rig)
        self.groups = sorted({part["group"] for part in self.meshes})
        self.own = {part: part.data.materials[0] for part in self.meshes}
        marks = [material(f"{n + 1:02x}0000") for n in range(len(self.groups))]
        self.marks = {part: marks[self.groups.index(part["group"])] for part in self.meshes}
        colors = {part["group"]: (part["line"], part["seam"]) for part in self.meshes}

        def table(which):
            rows = [[int(colors[g][which][i : i + 2], 16) / 255.0 for i in (0, 2, 4)] + [1.0] for g in self.groups]
            return np.array([[0.0] * 4, *rows], dtype=np.float32)

        self.line, self.seam = table(0), table(1)
        families = [g.split(".")[0] for g in self.groups if g.split(".")[0] in SEAMED]
        self.family = np.array([0] + [1 + families.index(g.split(".")[0]) if g.split(".")[0] in SEAMED else -n for n, g in enumerate(self.groups, 2)])

    def dress(self, stuff, samples, filtered):
        for part, made in stuff.items():
            part.data.materials[0] = made
        self.scene.cycles.samples = samples
        self.scene.cycles.filter_width = filtered

    def round_about(self, width):
        reach = round(width * self.scale)
        span = range(-reach, reach + 1)
        steps = sorted((dy * dy + dx * dx, dy, dx) for dy in span for dx in span)
        return [(dy, dx) for far, dy, dx in steps if 0 < far <= reach * reach]

    def picture(self, folder, handle=True):
        """The thing as it is posed, the stroller with its handle or without."""
        others = [thing for thing in self.scene.objects if thing.type == "MESH" and thing not in self.own]
        for thing in others:
            thing.hide_render = True
        for thing in self.meshes:
            thing.hide_render = thing.name.startswith("handle.") and not handle
        self.dress(self.own, 4, 1.5)
        drawn = rendered(self.scene, folder / "pass.png")
        # One ray a pixel, so that no pixel holds a mixture of two marks.
        self.dress(self.marks, 1, 0.01)
        marks = rendered(self.scene, folder / "pass.png")
        self.dress(self.own, 4, 1.5)
        group = np.where(marks[..., 3] > 0.5, np.rint(marks[..., 0] * 255.0), 0).astype(int)
        solid = group > 0
        folded, sewn = np.zeros_like(solid), np.zeros_like(solid)
        for width, found, same in ((FOLD, folded, False), (SEAM, sewn, True)):
            for dy, dx in self.round_about(width / 2.0):
                beside = moved(group, dy, dx)
                family = self.family[beside] == self.family[group]
                found |= solid & (beside != 0) & (beside != group) & (family == same)
        grown = group.copy()
        for dy, dx in self.round_about(OUTLINE):
            grown = np.where(grown == 0, moved(group, dy, dx), grown)
        whole = np.where(solid[..., None], drawn, self.line[grown])
        whole = np.where(sewn[..., None], self.seam[group], whole)
        whole = np.where(folded[..., None], self.line[group], whole)
        whole[..., 3] = grown > 0
        return whole


# The families of groups whose pieces are parted by a seam and not by a line.
SEAMED = ("canopy", "hull")


# ---------------------------------------------------------------- the checks ---


def middle_of(name):
    graph = bpy.context.evaluated_depsgraph_get()
    shape = bpy.data.objects[name].evaluated_get(graph)
    points = [shape.matrix_world @ v.co for v in shape.data.vertices]
    return sum(points, Vector()) / len(points)


def sole_points():
    """The middle of each shoe's heel and of its ball, on the sole, as the posed mesh has them."""
    graph = bpy.context.evaluated_depsgraph_get()
    made = {}
    for name in "RL":
        shape = bpy.data.objects[f"shoe.{name}"].evaluated_get(graph)
        at = [shape.matrix_world @ v.co for v in shape.data.vertices]
        made[name] = {"heel": (at[0] + at[1]) / 2.0, "ball": (at[16] + at[17]) / 2.0}
    return made


def room_to_wheels(view):
    """How far the nearest point of a shoe or a leg is from the stroller's rear wheels, in the scene."""
    graph = bpy.context.evaluated_depsgraph_get()
    back = turned(view).inverted()
    middle = AHEAD[view] - WHEELS_APART
    nearest = math.inf
    for name in ("shoe.R", "shoe.L", "leg.R", "leg.L"):
        shape = bpy.data.objects[name].evaluated_get(graph)
        for vertex in shape.data.vertices:
            at = back @ shape.matrix_world @ vertex.co
            rim = max(0.0, math.hypot(at.x - middle, at.z - WHEEL) - WHEEL)
            nearest = min(nearest, math.hypot(rim, max(0.0, abs(abs(at.y) - TRACK) - TIRE_WIDE)))
    return nearest


def shoulders_ahead(rig, view):
    """How far the middle between her shoulders is ahead of the middle between her hips, along her way."""
    level = turned(view).inverted() @ rig.matrix_world
    middles = []
    for bone in ("arm", "thigh"):
        ends = [level @ rig.pose.bones[f"{bone}.{name}"].head for name in "RL"]
        middles.append((ends[0].x + ends[1].x) / 2.0)
    return middles[0] - middles[1]


def check(scene, rig, gait, view, frames):
    """How far the standing feet slide and the hands are off the handle in a view, in the game's pixels.

    She is moved over the map as the game moves her, and a foot's place on the map is hers plus the
    foot's place in the picture. A foot is followed at its heel until the heel lifts, and at its ball
    from there. A hand is the middle of its posed mesh; its grip is the bar's middle line on the
    stroller, seen at the stroller's place in the view.
    """
    way, stride = Vector(VIEWS[view]), gait.cycle / ground_seen(view).length / frames
    spots, off, room, ahead = [], 0.0, math.inf, math.inf
    bar = {
        name: on_canvas(turned(view) @ Vector((GRIP_AHEAD - AHEAD[view], side * GRIP_APART, GRIP_HIGH)))
        + Vector(true_offset(view))
        for name, side in (("R", -1.0), ("L", 1.0))
    }
    for frame in range(2 * frames):
        scene.frame_set(frame % frames)
        bpy.context.view_layer.update()
        spots.append(sole_points())
        room = min(room, room_to_wheels(view))
        ahead = min(ahead, shoulders_ahead(rig, view))
        for name in "RL":
            off = max(off, (on_canvas(middle_of(f"hand.{name}")) - bar[name]).length)
    slid = 0.0
    for name, start in (("R", 0), ("L", frames // 2)):
        standing = [n for n in range(frames) if gait.stands(8.0 * n / frames)]
        for end, sign in (("heel", 1.0), ("ball", -1.0)):
            counts = [n for n in standing if sign * gait.told("sole", 8.0 * n / frames) >= 0.0]
            stood = [on_canvas(spots[start + n][name][end]) + way * stride * (start + n) for n in counts]
            slid = max([slid, *((spot - stood[0]).length for spot in stood)])
    if slid >= 0.5 or off >= 0.5 or room < 0.5 or ahead < 0.0:
        raise SystemExit(
            f"{view}: a foot slides {slid:.2f} px, a hand is off by {off:.2f} px, a wheel is {room:.2f} px away, "
            f"the shoulders are {ahead:.2f} px ahead of the hips"
        )
    found = {"slides": slid, "hand off": off, "shoulders ahead": ahead, "room to wheels": room, "cycle on screen": gait.cycle / ground_seen(view).length}
    return {name: round(value, 3) for name, value in found.items()}


def turned(view):
    return Matrix.Rotation(heading(view), 4, "Z")


def true_offset(view):
    """Where the stroller's ground lies from hers in the picture, before the pictures are put on whole pixels."""
    across, down = VIEWS[view]
    far = AHEAD[view] / ground_seen(view).length
    return across * far, down * far + (OFFSETS[view][1] if view == "side" else 0.0)


def reach_of(rig):
    """The box the thing's picture fits in as it was last drawn, in pixels from its origin, the outline included."""
    graph = bpy.context.evaluated_depsgraph_get()
    points = []
    for part in (part for part in meshes_of(rig) if not part.hide_render):
        shape = part.evaluated_get(graph)
        points += [on_canvas(shape.matrix_world @ v.co) for v in shape.data.vertices]
    xs, ys = [p.x for p in points], [p.y for p in points]
    return min(xs) - OUTLINE, min(ys) - OUTLINE, max(xs) + OUTLINE, max(ys) + OUTLINE


def held(name, box, canvas):
    """Stops when a picture runs over its canvas."""
    (width, height), (x, y) = canvas
    if box[0] < -x or box[1] < -y or box[2] > width - x or box[3] > height - y:
        raise SystemExit(f"{name} reaches {box} and its canvas is {canvas}")


def joined(boxes):
    lows, highs = [b[:2] for b in boxes], [b[2:] for b in boxes]
    return [round(min(b[i] for b in lows), 1) for i in (0, 1)] + [round(max(b[i] for b in highs), 1) for i in (0, 1)]


# ---------------------------------------------------------------- all of it ---


def main():
    here = Path(__file__).resolve().parent
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(prog="mother.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--view", action="append", choices=list(VIEWS), help="one view (repeatable; all five)")
    parser.add_argument("--gait", action="append", choices=["stand", "walk", "run"], help="one gait (repeatable; all three)")
    parser.add_argument("--scale", type=int, default=16, help="times the game's size (16)")
    parser.add_argument("--frames", type=int, default=8, help="how many frames the cycle is drawn in, an even number (8)")
    parser.add_argument("--wheel-frames", type=int, default=4, help="pictures of the stroller for half a turn of its wheels (4)")
    parser.add_argument("--blend", type=Path, help="also save the scene as this .blend file")
    options = parser.parse_args(given)
    out = options.out.resolve()
    out.mkdir(parents=True, exist_ok=True)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    parent, stroller = build_parent(MOTHER), build_stroller()
    scene = set_up()
    scene.frame_start, scene.frame_end = 0, options.frames - 1
    her, its = Pen(scene, parent, options.scale), Pen(scene, stroller, options.scale)
    report = {"offsets": OFFSETS, "her canvas": HER_CANVAS, "stroller canvas": STROLLER_CANVAS, "wheel repeats after": math.pi * WHEEL}
    gaits = {name: Gait(here / f"{name}.json") for name in options.gait or ("stand", "walk", "run")}
    for view in options.view or VIEWS:
        parent.matrix_world = turned(view)
        boxes = []
        for name, gait in gaits.items():
            frames = options.frames if gait.cycle else 1
            rows = key(parent, gait, view, frames)
            found = check(scene, parent, gait, view, frames)
            report.setdefault(name, {"frames": rows, "stands": gait.table["stands_until"], "checks": {}})["checks"][view] = found
            print(f"{name}, {view}: {found}")
            for frame in range(frames):
                scene.frame_set(frame)
                frame_up(scene, *HER_CANVAS[view], options.scale)
                save(out / f"mother_{name}_{view}_{frame}@{options.scale}x.png", her.picture(out))
                boxes.append(reach_of(parent))
        # The pictures lie on whole pixels from each other; what is left over is in the stroller's own.
        rest = [true - whole for true, whole in zip(true_offset(view), OFFSETS[view], strict=True)]
        stroller.matrix_world = Matrix.Translation((rest[0], -rest[1] / DOWN, 0.0)) @ turned(view)
        bpy.context.view_layer.update()
        frame_up(scene, *STROLLER_CANVAS[view], options.scale)
        for frame in range(options.wheel_frames):
            roll(stroller, math.pi * WHEEL * frame / options.wheel_frames)
            bpy.context.view_layer.update()
            save(out / f"stroller_{view}_{frame}@{options.scale}x.png", its.picture(out, handle=view != "front"))
        report.setdefault("reach", {})[view] = {"her": joined(boxes), "stroller": joined([reach_of(stroller)])}
        held(f"{view}: she", report["reach"][view]["her"], HER_CANVAS[view])
        held(f"{view}: the stroller", report["reach"][view]["stroller"], STROLLER_CANVAS[view])
        print(f"{view}: {report['reach'][view]}")
    (out / "report.json").write_text(json.dumps(report, indent=1) + "\n")
    if options.blend:
        keep(scene, parent, stroller, gaits, options)


def keep(scene, parent, stroller, gaits, options):
    """Saves the scene on the side view, walking, the stroller ahead of her."""
    key(parent, gaits.get("walk") or next(iter(gaits.values())), "side", options.frames)
    parent.matrix_world = Matrix.Identity(4)
    stroller.matrix_world = Matrix.Translation((AHEAD["side"], -OFFSETS["side"][1] / DOWN, 0.0))
    for part in scene.objects:
        part.hide_render = False
    for made in [made for made in bpy.data.materials if made.users == 0]:
        bpy.data.materials.remove(made)
    frame_up(scene, (84, 60), (24, 48), options.scale)
    scene.frame_set(0)
    # Blender keeps what stood in a path behind a shorter one; the long one overwrites this machine's folders.
    scene.render.filepath = "/" * 1000
    scene.render.filepath = "//"
    for screen in bpy.data.screens:
        for space in (space for area in screen.areas for space in area.spaces):
            if space.type == "FILE_BROWSER" and space.params:
                space.params.directory = b"/" * 400
                space.params.directory = b"//"
    bpy.ops.wm.save_as_mainfile(filepath=str(options.blend.resolve()), compress=True)


if __name__ == "__main__":
    main()
