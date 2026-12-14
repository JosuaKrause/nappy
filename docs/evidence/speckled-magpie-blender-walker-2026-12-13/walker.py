"""Models one pedestrian in Blender, walks it through one full cycle and renders the game's five views.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python walker.py -- --out DIR

One unit in the scene is one pixel of the game's picture. The body stands over the origin on z = 0
and faces +x; it walks on the spot, so a foot that stands moves back under it by exactly the ground
the body covers. The skeleton is posed by this script, frame by frame, from the table of joint angles
that `--walk` names, and each leg is solved from its hip to where its foot is (two bones, one knee,
which only bends forward of the line between them). The camera is the Blender car's (rosy-dolphin);
the tones, the line widths and the colors are those of today's drawn pedestrian.

The skeleton, the walk and the skin are functions another figure's script can import.

It writes two pictures a frame, `--scale` times the game's size: the coat, in greys for the game to
tint, and the trim, which is everything else. `compose.py` beside this file reduces them. With every
run it prints how far each standing foot moved over the game's ground.
"""

import argparse
import json
import math
import sys
from pathlib import Path

import bmesh
import bpy
import numpy as np
from mathutils import Euler, Matrix, Vector

# ---------------------------------------------------------------- the pictures ---

# One canvas for every view and frame, and the pixel of it the body stands over.
CANVAS = (26, 42)
ANCHOR = (13, 35)

# How far the camera looks down from level, as for the car.
PITCH = 40.0
DOWN = math.sin(math.radians(PITCH))

# View name: the way the game moves the walker on the map, x to the right and y down the screen. The
# game's ground is drawn flat, a pixel south as long as a pixel east, while the camera sees ground
# that runs away from it at `DOWN` (0.64) of its length. `heading()` turns the model so that its
# steps run along the game's ground and not across it.
VIEWS = {
    "side": (1.0, 0.0),
    "front_diagonal": (math.sqrt(0.5), math.sqrt(0.5)),
    "front": (0.0, 1.0),
    "back_diagonal": (math.sqrt(0.5), -math.sqrt(0.5)),
    "back": (0.0, -1.0),
}

LIGHT = Vector((0.0, -0.45, 0.89)).normalized()
# Two steps, as today's pedestrian is drawn: its own color, and the shade its coat's hem has.
TONES = [(-1.0, 0.88), (0.22, 1.0)]
OUTLINE = 0.55
FOLD = 0.7

# ---------------------------------------------------------------- the palette ---

# The fills of today's walker (`art/crowd/walker_*_trim.svg`). The coat is white, for the game's tint.
COAT = "ffffff"
TROUSERS = "3c4560"
SHOE = "2f2a2c"
SKIN = "d9a878"
# The skin in the shade of the second tone, so that an ear shows against the cheek.
EAR = "bf946a"
HAIR = "3a2b26"
EYE = "221f28"
LINE = "3b2d32"
# The share of their color the left leg and the left sleeve keep, the far ones in every view that has
# a near and a far side, and the share the coat's lower edge has.
FAR, FAR_SLEEVE, HEM = 0.72, 0.86, 0.88

# ---------------------------------------------------------------- the walk ---

# `WalkerLook.GAIT_RATE`, radians of stride a pixel. `gait_frame_at()` reads twice the phase, so its
# pictures repeat every half turn of it: that ground is one cycle here, two steps.
GAIT_RATE = 0.09
CYCLE = math.pi / GAIT_RATE
# The walk's angles, read from the file `--walk` names. Phases count eighths of the cycle from 0 to 8,
# whatever the number of rows in the file or of frames drawn.
TABLE = {}
EIGHTH = CYCLE / 8.0

# The skeleton's measures, in the game's pixels.
HIP_WIDE, THIGH, SHIN = 2.5, 10.0, 9.4
ANKLE = 1.9  # the ankle's height over a flat sole
HEEL, BALL, TOE = -2.3, 2.9, 5.0  # along the sole, from the ankle
SHOULDER = Vector((-0.2, 6.2, 29.2))
UPPER_ARM, FORE_ARM = 6.4, 5.4
NECK, HEAD = 30.5, 36.3
COAT_HEM = 15.2
HIP_REST = ANKLE + THIGH + SHIN
STRAIGHT = 6.0  # the least a knee is bent, in degrees

# Where a foot is set down, ahead of the middle of the body, measured at its ankle.
REACH = CYCLE / 4.0 - 1.2


def turn(axis, degrees):
    return Matrix.Rotation(math.radians(degrees), 4, axis)


def told(column, phase):
    """A column of the table at a phase, on the straight line between the two rows round it."""
    rows = TABLE[column]
    at = (phase % 8.0) * len(rows) / 8.0
    before = math.floor(at)
    part = at - before
    return rows[before % len(rows)] * (1.0 - part) + rows[(before + 1) % len(rows)] * part


def stands(phase):
    return phase <= TABLE["stands_until"]


def standing_foot(phase):
    """A standing foot: where its ankle is ahead of the body, how high, the sole's tip and the toes'.

    The sole lies on one spot of the ground, so it moves back under the body by exactly the ground
    the body covers. Tipped up on the heel or on the ball, it keeps that end where it was, and up on
    the ball the toes stay flat.
    """
    flat, tip = REACH - EIGHTH * phase, told("sole", phase)
    hinge = HEEL if tip > 0.0 else BALL
    angle = math.radians(tip)
    x = flat + hinge - hinge * math.cos(angle) - ANKLE * math.sin(angle)
    z = -hinge * math.sin(angle) + ANKLE * math.cos(angle)
    return x, z, tip, max(tip, 0.0)


def hips_over(ankle_x, ankle_z, hip_x, knee):
    """How high the hips are when the standing knee has the bend the table gives it."""
    reach = math.sqrt(THIGH**2 + SHIN**2 + 2.0 * THIGH * SHIN * math.cos(math.radians(knee)))
    return ankle_z + math.sqrt(reach**2 - (ankle_x - hip_x) ** 2)


def solve_leg(hip, ankle):
    """The knee of a two-bone leg in its own fore-and-aft plane, always forward of the straight line."""
    reach = Vector((ankle.x - hip.x, ankle.z - hip.z))
    length = reach.length
    if length >= THIGH + SHIN:
        raise ValueError(f"the leg is {length:.2f} long and reaches {THIGH + SHIN:.2f}")
    along = (THIGH**2 - SHIN**2 + length**2) / (2.0 * length)
    out = math.sqrt(THIGH**2 - along**2)
    ahead = Vector((-reach.y, reach.x)) / length
    knee = Vector((hip.x, hip.z)) + reach / length * along + ahead * out
    return Vector((knee.x, hip.y, knee.y)), math.degrees(
        math.pi - math.acos((THIGH**2 + SHIN**2 - length**2) / (2.0 * THIGH * SHIN))
    )


def bone_turn(start, end):
    """The turn about the body's side-to-side axis that takes a bone hanging down onto `start` to `end`."""
    way = end - start
    return Matrix.Rotation(math.atan2(-way.x, -way.z), 4, "Y")


def pose(frame, frames):
    """Every bone's move from the rest pose at a frame, what each leg does, and the hips' height."""
    moves, legs = {}, {}

    def move(name, start, to, turned):
        moves[name] = Matrix.Translation(to) @ turned @ Matrix.Translation(-start)

    first = 8.0 * frame / frames
    phases = {"R": first, "L": (first + 4.0) % 8.0}
    sides = {"R": -1.0, "L": 1.0}
    hip_turn = turn("Z", told("hip_turn", first))
    # The leg whose heel came down last bears the body, and the hips stand over it as its knee's bend
    # says. With both feet down they come low enough for the one behind to reach the ground too.
    bearer = "R" if first < 4.0 else "L"
    heights = []
    for name, side in sides.items():
        if stands(phases[name]):
            x, z, _tip, _toes = standing_foot(phases[name])
            hip_x = (hip_turn @ Vector((0.0, side * HIP_WIDE, 0.0))).x
            heights.append(hips_over(x, z, hip_x, told("knee", phases[name]) if name == bearer else STRAIGHT))
    hips = Vector((0.0, 0.0, min(heights)))
    move("pelvis", Vector((0.0, 0.0, HIP_REST)), hips, hip_turn)
    waist_rest = Vector((0.0, 0.0, HIP_REST + 2.0))
    chest_turn = turn("Z", told("shoulder_turn", first)) @ turn("Y", told("lean", first))
    move("chest", waist_rest, moves["pelvis"] @ waist_rest, chest_turn)
    neck = Vector((0.0, 0.0, NECK))
    move("head", neck, moves["chest"] @ neck, Matrix.Identity(4))
    for name, side in sides.items():
        phase = phases[name]
        hip_rest = Vector((0.0, side * HIP_WIDE, HIP_REST))
        hip = moves["pelvis"] @ hip_rest
        if stands(phase):
            x, z, tip, toe_tip = standing_foot(phase)
        else:
            thigh = math.radians(told("thigh", phase))
            shin = thigh - math.radians(told("knee", phase))
            x = hip.x + THIGH * math.sin(thigh) + SHIN * math.sin(shin)
            z = hip.z - THIGH * math.cos(thigh) - SHIN * math.cos(shin)
            tip = toe_tip = told("sole", phase)
            # A swinging shoe clears the ground.
            slope = math.radians(tip)
            z += max(0.0, *(-(z + end * math.sin(slope) - ANKLE * math.cos(slope)) for end in (HEEL, TOE)))
        ankle = Vector((x, hip.y, z))
        knee, bend = solve_leg(hip, ankle)
        legs[name] = {"phase": phase, "ankle": (x, z), "knee": bend}
        move(f"thigh.{name}", hip_rest, hip, bone_turn(hip, knee))
        move(f"shin.{name}", hip_rest - Vector((0.0, 0.0, THIGH)), knee, bone_turn(knee, ankle))
        ankle_rest = Vector((0.0, side * HIP_WIDE, ANKLE))
        move(f"foot.{name}", ankle_rest, ankle, turn("Y", -tip))
        ball = Vector((BALL, side * HIP_WIDE, 0.0))
        move(f"toes.{name}", ball, moves[f"foot.{name}"] @ ball, turn("Y", -toe_tip))
        shoulder_rest = Vector((SHOULDER.x, side * SHOULDER.y, SHOULDER.z))
        upper = turn("X", side * 7.0) @ turn("Y", -told("shoulder", phase))
        move(f"arm.{name}", shoulder_rest, moves["chest"] @ shoulder_rest, upper)
        elbow = shoulder_rest - Vector((0.0, 0.0, UPPER_ARM))
        move(f"forearm.{name}", elbow, moves[f"arm.{name}"] @ elbow, upper @ turn("Y", -told("elbow", phase)))
    return moves, legs, hips.z


# ---------------------------------------------------------------- the materials ---


def linear(code):
    channels = [int(code[i : i + 2], 16) / 255.0 for i in (0, 2, 4)]
    return (*(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in channels), 1.0)


def toned(code, share):
    return "".join(f"{round(int(code[i : i + 2], 16) * share):02x}" for i in (0, 2, 4))


def material(name, code, flat=False):
    """A material of flat steps of one color, or of the color alone when `flat`, as the car's are."""
    made = bpy.data.materials.new(name)
    if made.node_tree is None:
        made.use_nodes = True
    nodes, links = made.node_tree.nodes, made.node_tree.links
    nodes.clear()
    out = nodes.new("ShaderNodeOutputMaterial")
    glow = nodes.new("ShaderNodeEmission")
    links.new(glow.outputs[0], out.inputs["Surface"])
    if flat:
        glow.inputs["Color"].default_value = linear(code)
        return made
    geometry = nodes.new("ShaderNodeNewGeometry")
    facing = nodes.new("ShaderNodeVectorMath")
    facing.operation = "DOT_PRODUCT"
    facing.inputs[1].default_value = LIGHT
    links.new(geometry.outputs["Normal"], facing.inputs[0])
    remap = nodes.new("ShaderNodeMapRange")
    remap.inputs["From Min"].default_value = -1.0
    remap.inputs["From Max"].default_value = 1.0
    links.new(facing.outputs["Value"], remap.inputs["Value"])
    ramp = nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.interpolation = "CONSTANT"
    while len(ramp.color_ramp.elements) < len(TONES):
        ramp.color_ramp.elements.new(0.5)
    for element, (cosine, share) in zip(ramp.color_ramp.elements, TONES, strict=True):
        element.position = (cosine + 1.0) / 2.0
        element.color = linear(toned(code, share))
    links.new(remap.outputs["Result"], ramp.inputs["Fac"])
    links.new(ramp.outputs["Color"], glow.inputs["Color"])
    return made


# ---------------------------------------------------------------- the model ---


def skeleton():
    """The armature at rest: standing straight, arms down."""
    made = bpy.data.objects.new("walker", bpy.data.armatures.new("skeleton"))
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


def key_walk(rig, frames):
    """Writes the walk into the skeleton as one key a frame."""
    for frame in range(frames + 1):
        moves, _legs, _hips = pose(frame % frames, frames)
        for bone in rig.pose.bones:
            rest = bone.bone.matrix_local
            posed = moves[bone.name] @ rest
            if bone.parent:
                parent_rest = bone.parent.bone.matrix_local
                held = moves[bone.parent.name] @ parent_rest @ (parent_rest.inverted() @ rest)
            else:
                held = rest
            bone.rotation_mode = "QUATERNION"
            bone.matrix_basis = held.inverted() @ posed
            bone.keyframe_insert("location", frame=frame)
            bone.keyframe_insert("rotation_quaternion", frame=frame)


def skin(name, vertices, faces, stuff, rig, weigh, group, coat=False):
    """One mesh that follows the skeleton. `weigh` says which bones a point of it follows, and how much.

    A line is drawn where one `group` passes in front of another, and none inside a group.
    """
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([tuple(v) for v in vertices], [], faces)
    work = bmesh.new()
    work.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(work, faces=work.faces)
    work.to_mesh(mesh)
    work.free()
    mesh.materials.append(stuff)
    mesh.shade_smooth()
    made = bpy.data.objects.new(name, mesh)
    made.parent = rig
    made["coat"], made["group"] = coat, group
    bpy.context.collection.objects.link(made)
    for vertex in mesh.vertices:
        for bone, share in weigh(vertex.co).items():
            if share > 0.0:
                group = made.vertex_groups.get(bone) or made.vertex_groups.new(name=bone)
                group.add([vertex.index], share, "REPLACE")
    follow = made.modifiers.new("skeleton", "ARMATURE")
    follow.object = rig
    return made


def loft(name, rings, stuff, rig, weigh, group, sides=24, **more):
    """A closed skin over level ellipses: (middle x, middle y, height, half depth, half width)."""
    vertices = [
        (x + a * math.cos(math.tau * i / sides), y + b * math.sin(math.tau * i / sides), z)
        for x, y, z, a, b in rings
        for i in range(sides)
    ]
    faces = [
        (r * sides + i, r * sides + (i + 1) % sides, (r + 1) * sides + (i + 1) % sides, (r + 1) * sides + i)
        for r in range(len(rings) - 1)
        for i in range(sides)
    ]
    faces += [tuple(range(sides)), tuple((len(rings) - 1) * sides + i for i in range(sides))]
    return skin(name, vertices, faces, stuff, rig, weigh, group, **more)


def ball(name, middle, radii, stuff, rig, bone, group, reach=None, around=48):
    """An egg of the three radii. `reach` takes a direction from its middle and says how much of them it has."""
    work = bmesh.new()
    bmesh.ops.create_uvsphere(work, u_segments=around, v_segments=around * 5 // 8, radius=1.0)
    if reach:
        for vertex in work.verts:
            vertex.co *= reach(vertex.co.copy())
    work.verts.index_update()
    vertices = [[m + r * c for m, r, c in zip(middle, radii, v.co, strict=True)] for v in work.verts]
    faces = [tuple(v.index for v in face.verts) for face in work.faces]
    work.free()
    return skin(name, vertices, faces, stuff, rig, lambda _at: {bone: 1.0}, group)


def tube(name, path, radius, stuff, rig, bone, group, sides=8):
    """A round wire along the points of the path."""
    vertices = []
    for i, at in enumerate(path):
        along = (Vector(path[min(i + 1, len(path) - 1)]) - Vector(path[max(i - 1, 0)])).normalized()
        across = along.cross(Vector((0, 0, 1)) if abs(along.z) < 0.9 else Vector((1, 0, 0))).normalized()
        up = along.cross(across)
        for k in range(sides):
            turn = math.tau * k / sides
            vertices.append(Vector(at) + radius * (math.cos(turn) * across + math.sin(turn) * up))
    faces = [
        (r * sides + i, r * sides + (i + 1) % sides, (r + 1) * sides + (i + 1) % sides, (r + 1) * sides + i)
        for r in range(len(path) - 1)
        for i in range(sides)
    ]
    faces += [tuple(range(sides)), tuple((len(path) - 1) * sides + i for i in range(sides))]
    return skin(name, vertices, faces, stuff, rig, lambda _at: {bone: 1.0}, group)


def ramp(value, low, high):
    return min(1.0, max(0.0, (value - low) / (high - low)))


def build():
    rig = skeleton()
    coat, coat_far = material("coat", COAT), material("coat_far", toned(COAT, FAR_SLEEVE))
    cloth, cloth_far = material("trousers", TROUSERS), material("trousers_far", toned(TROUSERS, FAR))
    shoe, shoe_far = material("shoe", SHOE, flat=True), material("shoe_far", toned(SHOE, FAR), flat=True)
    skin_tone, hair, eye = material("skin", SKIN), material("hair", HAIR), material("eye", EYE, flat=True)

    def torso(at):
        """The coat follows the chest above the waist, the hips below it, and the thighs at its hem."""
        up = ramp(at.z, HIP_REST - 1.0, HIP_REST + 6.0)
        hem = 0.6 * ramp(-at.z, -(HIP_REST - 1.0), -(HIP_REST - 6.0))
        left = ramp(at.y, -3.0, 3.0)
        return {
            "chest": up,
            "pelvis": (1.0 - up) * (1.0 - hem),
            "thigh.L": (1.0 - up) * hem * left,
            "thigh.R": (1.0 - up) * hem * (1.0 - left),
        }

    # The coat's lower edge is a band of its own in the coat's shade, as today's is.
    body = [(18.0, 5.3, 6.2), (21.8, 4.9, 5.8), (25.2, 5.0, 6.0), (28.0, 4.7, 6.2), (29.8, 3.9, 5.4), (31.1, 2.7, 3.6)]
    band = [(COAT_HEM, 5.5, 6.4), (18.0, 5.4, 6.3)]
    hem = material("hem", toned(COAT, HEM), flat=True)
    loft("coat", [(0.0, 0.0, z, a, b) for z, a, b in body], coat, rig, torso, "coat", coat=True)
    loft("hem", [(0.0, 0.0, z, a, b) for z, a, b in band], hem, rig, torso, "hem", coat=True)
    for side, name in ((-1.0, "R"), (1.0, "L")):
        near = name == "R"
        y = side * HIP_WIDE
        knee = HIP_REST - THIGH

        def leg(at, name=name, knee=knee):
            down = ramp(-at.z, -(knee + 1.6), -(knee - 1.6))
            return {f"thigh.{name}": 1.0 - down, f"shin.{name}": down}

        # What the coat covers of the leg is coat too, so a lifted thigh raises the hem and does not
        # come through it.
        tops = [(0.0, y, z, r, r) for z, r in ((HIP_REST + 1.0, 2.7), (HIP_REST - 3.0, 3.0), (COAT_HEM, 2.9))]
        loft(f"skirt.{name}", tops, hem, rig, leg, "hem", coat=True)
        heights = [COAT_HEM + 1.0, knee + 3.0]
        heights += [knee + 1.6, knee + 0.8, knee, knee - 0.8, knee - 1.6, 5.0, ANKLE - 0.2]
        widths = [2.6, 2.5, 2.4, 2.35, 2.3, 2.25, 2.2, 2.0, 1.9]
        loft(
            f"leg.{name}",
            [(0.0, y, z, r, r) for z, r in zip(heights, widths, strict=True)],
            cloth if near else cloth_far,
            rig,
            leg,
            f"leg.{name}",
        )

        def sole(at, name=name):
            toes = ramp(at.x, BALL - 0.6, BALL + 0.6)
            return {f"foot.{name}": 1.0 - toes, f"toes.{name}": toes}

        shoe_of(f"shoe.{name}", y, shoe if near else shoe_far, rig, sole)

        sx, sy, sz = SHOULDER.x, side * SHOULDER.y, SHOULDER.z
        elbow = sz - UPPER_ARM

        def arm(at, name=name, elbow=elbow):
            down = ramp(-at.z, -(elbow + 1.2), -(elbow - 1.2))
            return {f"arm.{name}": 1.0 - down, f"forearm.{name}": down}

        loft(
            f"sleeve.{name}",
            [
                (sx, sy - side * 0.6, sz + 1.3, 0.9, 0.9),
                (sx, sy - side * 0.2, sz + 0.7, 1.8, 1.7),
                (sx, sy, sz - 1.0, 2.1, 1.9),
                (sx, sy, elbow + 1.2, 1.9, 1.8),
                (sx, sy, elbow, 1.9, 1.8),
                (sx, sy, elbow - 1.2, 1.9, 1.8),
                (sx, sy, elbow - FORE_ARM + 0.8, 1.8, 1.7),
            ],
            coat if near else coat_far,
            rig,
            arm,
            f"arm.{name}",
            coat=True,
        )
        ball(
            f"hand.{name}",
            (sx, sy, elbow - FORE_ARM),
            (1.6, 1.4, 1.8),
            skin_tone,
            rig,
            f"forearm.{name}",
            f"arm.{name}",
        )

    ball("face", (0.2, 0.0, HEAD), (5.0, 5.0, 5.3), skin_tone, rig, "head", "head", around=128)

    frame, ear = material("glasses", LINE, flat=True), material("ear", EAR, flat=True)
    for side in (-1.0, 1.0):
        ball("ear", (-0.5, side * 4.9, HEAD + 1.4), (1.0, 0.6, 1.4), ear, rig, "head", "head")
    for kind, *shape in HEADS:
        before = set(rig.children)
        hair_and_glasses(rig, (hair, frame, eye), *shape)
        for part in set(rig.children) - before:
            part["seen"] = kind
    show_head(rig, "front")
    return rig


# The hair and the glasses are there twice. The camera looks down, so what lies toward the viewer lands low in
# the picture: from the side the hair at the near temple would cover the lens, and a lens that is clear of it
# lands where a mouth would be on the front diagonals. Each row: the views it is for, how the line of the brow
# runs from its middle to the temple, where on the head it turns down to the ear, how far round from the nose
# a lens sits, in degrees, how far above the middle of the head, and how finely the hair is cut, round the head.
HEADS = [("the other views", -0.2, (0.15, 0.3), 25.0, 2.7, 128), ("side", 0.15, (0.0, 0.2), 45.0, 3.0, 80)]


def show_head(rig, view):
    """Shows the hair and the glasses made for this view and hides the others."""
    for part in rig.children:
        if "seen" in part:
            part.hide_render = part.hide_viewport = (part["seen"] == "side") != (view == "side")


def hair_and_glasses(rig, stuffs, brow_slope, temple, apart, sight, around):
    """The short hair and the dark glasses, by one row of `HEADS`."""
    hair, frame, eye = stuffs

    def hair_reach(way):
        """Short hair: it sinks under the skin below a line that runs along the brow, over the ear and down to
        the nape, which is free."""
        brow = 0.72 + brow_slope * abs(way.y)
        line = -0.15 + 0.68 * ramp(way.x, -0.6, -0.3) + (brow - 0.53) * ramp(way.x, *temple)
        return 1.0 - 0.2 * ramp((line - way.z) / 0.2, -0.2, 0.6)

    ball("hair", (0.0, 0.0, HEAD + 0.1), (5.4, 5.4, 5.7), hair, rig, "head", "head", reach=hair_reach, around=around)

    def on_face(turn, height, out=0.15):
        """The point of the face this far round from the nose, in degrees, and this far over its middle."""
        round_it = 5.0 * math.sqrt(1.0 - (height / 5.3) ** 2) + out
        return (0.2 + round_it * math.cos(math.radians(turn)), round_it * math.sin(math.radians(turn)), HEAD + height)

    for side in (-1.0, 1.0):
        # The glasses, dark and round as today's pedestrian wears: a rim, half the bridge, the arm to the ear.
        rim = [(math.cos(math.tau * i / 24), math.sin(math.tau * i / 24)) for i in range(25)]
        rim = [on_face(side * (apart + 13.0 * across), sight + 0.95 * up) for across, up in rim]
        tube("rim", rim, 0.3, frame, rig, "head", "head")
        lens = [on_face(side * apart, sight), *rim[:-1]]
        panes = [(0, i, i % 24 + 1) for i in range(1, 25)]
        skin("lens", lens, panes, eye, rig, lambda _at: {"head": 1.0}, "head")
        bridge = [on_face(side * turn, sight + 0.3) for turn in (apart - 13.0, 0.0)]
        tube("bridge", bridge, 0.2, frame, rig, "head", "head")
        arm = [on_face(side * (apart + 13.0 + 7.0 * i), sight) for i in range(8)]
        tube("arm of the glasses", arm, 0.2, frame, rig, "head", "head")


def shoe_of(name, y, stuff, rig, weigh):
    """A shoe with a flat sole: across it a few points, along it heel, instep and toe."""
    along = [(HEEL, 1.3, 2.6), (HEEL + 0.6, 1.7, 3.3), (0.6, 1.8, 3.5), (BALL - 0.6, 2.0, 2.6), (BALL, 2.0, 2.4)]
    along += [(BALL + 0.6, 1.9, 2.2), (TOE - 0.5, 1.5, 1.8), (TOE, 0.9, 1.2)]
    vertices, faces = [], []
    for x, half, high in along:
        vertices += [(x, y - half, 0), (x, y + half, 0), (x, y + half * 0.8, high), (x, y - half * 0.8, high)]
    for r in range(len(along) - 1):
        faces += [(4 * r + i, 4 * r + (i + 1) % 4, 4 * r + 4 + (i + 1) % 4, 4 * r + 4 + i) for i in range(4)]
    faces += [(0, 1, 2, 3), tuple(4 * len(along) - 4 + i for i in range(4))]
    return skin(name, vertices, faces, stuff, rig, weigh, f"leg.{name[-1]}")


# ---------------------------------------------------------------- the camera ---


def ground_seen(view):
    """The model's ground under one pixel of the game's, along the way the view walks."""
    across, down = VIEWS[view]
    return Vector((across, -down / DOWN))


def heading(view):
    way = ground_seen(view)
    return math.atan2(way.y, way.x)


def cycle_of(view):
    """The game's pixels one cycle covers in a view."""
    return CYCLE / ground_seen(view).length


def on_canvas(point):
    """Where a point of the scene falls in the picture, in the game's pixels from the anchor."""
    return Vector((point.x, -(point.y * DOWN + point.z * math.cos(math.radians(PITCH)))))


def set_up(scale, frames):
    """The renderer and the camera, the same for every view, as the car's were."""
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 4
    scene.cycles.use_denoising = False
    scene.cycles.max_bounces = 0
    scene.render.film_transparent = True
    scene.render.dither_intensity = 0.0
    scene.render.resolution_percentage = 100
    scene.render.resolution_x, scene.render.resolution_y = CANVAS[0] * scale, CANVAS[1] * scale
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    scene.frame_start, scene.frame_end = 0, frames - 1
    camera = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    camera.data.type = "ORTHO"
    camera.data.clip_end = 1000.0
    camera.data.ortho_scale = max(CANVAS)
    pitch = math.radians(PITCH)
    up = Vector((0.0, math.sin(pitch), math.cos(pitch)))
    back = Vector((0.0, -math.cos(pitch), math.sin(pitch)))
    middle = Vector((CANVAS[0] / 2.0 - ANCHOR[0], 0.0, 0.0)) + up * (ANCHOR[1] - CANVAS[1] / 2.0)
    camera.location = middle + back * 200.0
    camera.rotation_euler = Matrix((Vector((1.0, 0.0, 0.0)), up, back)).transposed().to_euler()
    scene.collection.objects.link(camera)
    scene.camera = camera
    return scene


# ---------------------------------------------------------------- the two layers ---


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


def layers(picture, marks, scale):
    """Draws the lines, and splits the figure into the coat and the trim, each with its share of them.

    `marks` says of every pixel which group of parts it belongs to, in red, and whether it is coat, in
    green. The outline runs round the whole figure, outside it. A fold's line runs along the edge
    between two groups, half of it on each side. The trim is drawn over the coat, so the coat runs on
    for two pixels under it and no ground shows through the seam between them.
    """
    solid = marks[..., 3] > 0.5
    group = np.where(solid, np.rint(marks[..., 0] * 255.0), 0)
    which = np.where(solid, np.where(marks[..., 1] > 0.5, 1, 2), 0)

    def round_about(width):
        reach = round(width * scale)
        span = range(-reach, reach + 1)
        steps = sorted((dy * dy + dx * dx, dy, dx) for dy in span for dx in span)
        return [(dy, dx) for far, dy, dx in steps if 0 < far <= reach * reach]

    folded = np.zeros_like(solid)
    for dy, dx in round_about(FOLD / 2.0):
        beside = moved(group, dy, dx)
        folded |= solid & (beside != 0) & (beside != group)
    grown = which.copy()
    for dy, dx in round_about(OUTLINE):
        grown = np.where(grown == 0, moved(which, dy, dx), grown)
    line = np.array([int(LINE[i : i + 2], 16) / 255.0 for i in (0, 2, 4)] + [1.0], dtype=np.float32)
    whole = np.where((solid & ~folded)[..., None], picture, line)
    whole[..., 3] = 1.0
    trim = np.where((grown == 2)[..., None], whole, 0.0)
    under = np.where((grown == 1)[..., None], whole, 0.0)
    for _ in range(2 * scale):
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            spread = moved(under, dy, dx)
            take = (under[..., 3] == 0.0) & (grown == 2) & (spread[..., 3] > 0.0)
            under = np.where(take[..., None], spread, under)
    return under, trim


# ---------------------------------------------------------------- the check ---


def sole_points(rig):
    """The middle of each shoe's heel and of its ball, on the sole, as the posed mesh has them."""
    graph = bpy.context.evaluated_depsgraph_get()
    made = {}
    for name in "RL":
        shape = bpy.data.objects[f"shoe.{name}"].evaluated_get(graph)
        at = [shape.matrix_world @ v.co for v in shape.data.vertices]
        made[name] = {"heel": (at[0] + at[1]) / 2.0, "ball": (at[16] + at[17]) / 2.0}
    return made


def told_at_least(tip):
    return lambda phase: told("sole", phase) >= tip


def told_at_most(tip):
    return lambda phase: told("sole", phase) <= tip


def check_feet(scene, rig, views, frames):
    """How far each standing foot moves over the game's ground from frame to frame, in each view.

    The body is moved over the map as the game moves it, `cycle_of()` pixels a cycle, and the foot's
    place on the map is the body's plus the foot's place in the picture. A foot is followed at its
    heel until the heel lifts, and at its ball from there.
    """
    report = {}
    for view in views:
        rig.rotation_euler = Euler((0.0, 0.0, heading(view)))
        way, stride = Vector(VIEWS[view]), cycle_of(view) / frames
        worst, rows = 0.0, []
        spots = []
        for frame in range(2 * frames):
            scene.frame_set(frame % frames)
            bpy.context.view_layer.update()
            spots.append(sole_points(rig))
        for name, start in (("R", 0), ("L", frames // 2)):
            eighths = [8.0 * count / frames for count in range(frames) if stands(8.0 * count / frames)]
            for end, held in (("heel", told_at_least(0.0)), ("ball", told_at_most(0.0))):
                counts = [count for count, phase in enumerate(eighths) if held(phase)]
                stood = [on_canvas(spots[start + c][name][end]) + way * stride * (start + c) for c in counts]
                moved_by = [(spot - stood[0]).length for spot in stood]
                row = {"foot": name, "at": end, "frames": [(start + c) % frames for c in counts]}
                row["moved"] = [round(m, 3) for m in moved_by]
                row["off the ground"] = round(max(abs(spots[start + c][name][end].z) for c in counts), 3)
                rows.append(row)
                worst = max(worst, *moved_by)
        report[view] = {"cycle": round(cycle_of(view), 2), "worst": round(worst, 3), "rows": rows}
        print(f"foot check, {view}: a cycle covers {cycle_of(view):.1f} px, standing foot moves {worst:.3f} px at most")
        if worst >= 0.5:
            raise SystemExit(f"{view}: the standing foot slides {worst:.2f} px")
    return report


def reach_of(scene, rig, views, frames):
    """The box every view and frame fits in, in pixels from the anchor, the outline included."""
    low, high = Vector((math.inf, math.inf)), Vector((-math.inf, -math.inf))
    for view in views:
        rig.rotation_euler = Euler((0.0, 0.0, heading(view)))
        for frame in range(frames):
            scene.frame_set(frame)
            graph = bpy.context.evaluated_depsgraph_get()
            for part in rig.children:
                shape = part.evaluated_get(graph)
                for vertex in shape.data.vertices:
                    at = on_canvas(shape.matrix_world @ vertex.co)
                    low = Vector((min(low.x, at.x), min(low.y, at.y)))
                    high = Vector((max(high.x, at.x), max(high.y, at.y)))
    edge = Vector((OUTLINE, OUTLINE))
    return low - edge, high + edge


def main():
    here = Path(__file__).resolve().parent
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="walker.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--view", action="append", choices=list(VIEWS), help="one view (repeatable)")
    parser.add_argument("--scale", type=int, default=16, help="times the game's size (16)")
    parser.add_argument(
        "--walk", type=Path, default=here / "walk_library.json", help="the walk's table (walk_library.json)"
    )
    parser.add_argument(
        "--frames", type=int, default=8, help="how many frames the cycle is drawn in, an even number (8)"
    )
    parser.add_argument("--blend", type=Path, help="also save the scene as this .blend file")
    options = parser.parse_args(given)
    TABLE.update(json.loads(options.walk.read_text()))
    options.out.mkdir(parents=True, exist_ok=True)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    rig, frames = build(), options.frames
    key_walk(rig, frames)
    scene = set_up(options.scale, frames)
    views = options.view or list(VIEWS)
    feet = check_feet(scene, rig, list(VIEWS), frames)
    low, high = reach_of(scene, rig, list(VIEWS), frames)
    print(f"the figure reaches from {low.x:.1f}, {low.y:.1f} to {high.x:.1f}, {high.y:.1f} round its anchor")
    table = []
    for frame in range(frames):
        _moves, legs, hips = pose(frame, frames)
        row = {"frame": frame, "hips": round(hips, 2)}
        for name, leg in legs.items():
            row[name] = {"phase": round(leg["phase"], 2), "does": TABLE["does"][round(leg["phase"]) % 8]}
            row[name]["stands"] = stands(leg["phase"])
            row[name]["ankle"] = [round(v, 2) for v in leg["ankle"]]
            row[name]["knee"] = round(leg["knee"], 1)
        table.append(row)
        print(json.dumps(row))
    report = {"cycle": round(CYCLE, 3), "canvas": CANVAS, "anchor": ANCHOR, "frames": table, "feet": feet}
    (options.out / "walk.json").write_text(json.dumps(report, indent=1) + "\n")

    groups = sorted({part["group"] for part in rig.children})
    own, marks = {}, {}
    for part in rig.children:
        own[part] = part.data.materials[0]
        code = f"{20 * (groups.index(part['group']) + 1):02x}{'ff' if part['coat'] else '00'}00"
        marks[part] = bpy.data.materials.get(f"mark_{code}") or material(f"mark_{code}", code, flat=True)

    def dress(stuff, samples, filtered):
        for part, made in stuff.items():
            part.data.materials[0] = made
        scene.cycles.samples = samples
        scene.cycles.filter_width = filtered

    for view in views:
        rig.rotation_euler = Euler((0.0, 0.0, heading(view)))
        show_head(rig, view)
        for frame in range(frames):
            scene.frame_set(frame)
            scratch = options.out.resolve() / "pass.png"
            dress(own, 4, 1.5)
            picture = rendered(scene, scratch)
            # One ray a pixel, so that no pixel holds a mixture of two marks.
            dress(marks, 1, 0.01)
            coat, trim = layers(picture, rendered(scene, scratch), options.scale)
            for name, pixels in (("body", coat), ("trim", trim)):
                save(options.out.resolve() / f"walker_{view}_{name}_{frame}@{options.scale}x.png", pixels)
    if options.blend:
        show_head(rig, "front")
        rig.rotation_euler = Euler((0.0, 0.0, 0.0))
        scene.frame_set(0)
        # A path is kept in a buffer of fixed length, so it is filled before it is cleared: the folder of
        # the last picture would stay readable in the file behind the new one's end.
        scene.render.filepath = "/" * 1000
        scene.render.filepath = "//"
        dress(own, 4, 1.5)
        for made in set(marks.values()):
            bpy.data.materials.remove(made)
        for screen in bpy.data.screens:
            for space in (space for area in screen.areas for space in area.spaces):
                if space.type == "FILE_BROWSER" and space.params:
                    space.params.directory = b"/" * 400
                    space.params.directory = b"//"
        bpy.ops.wm.save_as_mainfile(filepath=str(options.blend.resolve()), compress=True)


if __name__ == "__main__":
    main()
