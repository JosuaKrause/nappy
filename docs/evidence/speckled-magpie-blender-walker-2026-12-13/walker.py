"""Models one pedestrian in Blender, walks it through one full cycle and renders the game's five views.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python walker.py -- --out DIR

One unit in the scene is one pixel of the game's picture. The body stands over the origin on z = 0
and faces +x; it walks on the spot, so a foot that stands moves back under it by exactly the ground
the body covers. The skeleton is posed by this script, frame by frame, from the table `LEG` and the
functions beside it, and each leg is solved from its hip to where its foot is (two bones, one knee,
which only bends forward of the line between them). The camera, the light, the steps of tone and the
line widths are the ones the Blender car was rendered with (rosy-dolphin).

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
CANVAS = (28, 48)
ANCHOR = (14, 38)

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
TONES = [(-1.0, 0.62), (0.10, 0.74), (0.40, 0.84), (0.72, 1.0)]
OUTLINE = 0.65
FOLD = 0.55

# ---------------------------------------------------------------- the palette ---

# The fills of today's walker (`art/crowd/walker_*_trim.svg`). The coat is white, for the game's tint.
COAT = "ffffff"
TROUSERS = "465070"
SHOE = "4a3a36"
SKIN = "d9a878"
HAIR = "3a2b26"
EYE = "221f28"
LINE = "3b2d32"
# The share of its color the left leg and the left arm keep, which is the far one in every view that
# has a near and a far side.
FAR = 0.72

UNLINED = "unlined"

# ---------------------------------------------------------------- the walk ---

# `WalkerLook.GAIT_RATE`, radians of stride a pixel. `gait_frame_at()` reads twice the phase, so its
# pictures repeat every half turn of it: that ground is one cycle here, two steps.
GAIT_RATE = 0.09
CYCLE = math.pi / GAIT_RATE
FRAMES = 8
STEP = CYCLE / FRAMES

# The skeleton's measures, in the game's pixels.
HIP_WIDE, THIGH, SHIN = 2.5, 9.4, 8.8
ANKLE = 1.9  # the ankle's height over a flat sole
HEEL, BALL, TOE = -2.3, 2.9, 5.0  # along the sole, from the ankle
SHOULDER = Vector((-0.2, 6.2, 29.6))
UPPER_ARM, FORE_ARM = 6.4, 5.4
NECK, HEAD = 31.0, 37.2
HIP_REST = ANKLE + THIGH + SHIN

# Where a foot is set down, ahead of the middle of the body, measured at its ankle.
REACH = CYCLE / 4.0 - 1.2

# A leg's eight frames from its own heel strike on; the other leg is four frames behind.
# While it stands: (how far the sole is tipped, heel down positive; the point it tips about).
# While it swings: (the ankle ahead of the body, its height, the sole's tip).
STANCE = [(20.0, "heel"), (0.0, "flat"), (0.0, "flat"), (-10.0, "ball"), (-42.0, "ball")]
SWING = [(-5.6, 5.4, -50.0), (1.2, 4.2, -18.0), (7.0, 2.9, 14.0)]
PHASES = [
    "heel down",
    "weight down",
    "passing",
    "push off",
    "toe last, other heel down",
    "lifted",
    "swings past",
    "reaches",
]
# The hips' height over the ground through a step: lowest as the weight comes down, highest as the
# legs pass.
HIPS = [19.3, 18.9, 20.0, 19.6]


def turn(axis, degrees):
    return Matrix.Rotation(math.radians(degrees), 4, axis)


def swing(frame):
    """1 when the right leg is furthest ahead, -1 when the left one is."""
    return math.cos(math.tau * frame / FRAMES)


def foot_pose(phase):
    """A foot at a leg's phase: where its ankle is ahead of the body, how high, the sole's tip, the toes'.

    While the foot stands, the sole lies on one spot of the ground, so it moves back by `STEP` a
    frame; tipping it up on the heel or the ball leaves that end of the sole where it was.
    """
    if phase >= len(STANCE):
        x, z, tip = SWING[phase - len(STANCE)]
        return x, z, tip, tip
    tip, about = STANCE[phase]
    flat = REACH - STEP * phase
    if about == "flat":
        return flat, ANKLE, 0.0, 0.0
    hinge = HEEL if about == "heel" else BALL
    angle = math.radians(tip)
    along, up = -hinge, ANKLE
    x = flat + hinge + along * math.cos(angle) - up * math.sin(angle)
    z = along * math.sin(angle) + up * math.cos(angle)
    # Up on the ball, the toes stay flat on the ground.
    return x, z, tip, tip if about == "heel" else 0.0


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


def pose(frame):
    """Every bone's move from the rest pose at a frame, and each knee's bend in degrees."""
    ahead = swing(frame)
    moves, knees = {}, {}

    def move(name, start, to, turned):
        moves[name] = Matrix.Translation(to) @ turned @ Matrix.Translation(-start)

    hips_rest = Vector((0.0, 0.0, HIP_REST))
    hips = Vector((0.0, 0.0, HIPS[frame % 4]))
    move("pelvis", hips_rest, hips, turn("Z", 7.0 * ahead))
    waist = moves["pelvis"] @ Vector((0.0, 0.0, HIP_REST + 2.0))
    move("chest", Vector((0.0, 0.0, HIP_REST + 2.0)), waist, turn("Z", -8.0 * ahead) @ turn("Y", 4.0))
    neck = Vector((0.0, 0.0, NECK))
    move("head", neck, moves["chest"] @ neck, Matrix.Identity(4))
    for side, name in ((-1.0, "R"), (1.0, "L")):
        phase = (frame + (0 if name == "R" else FRAMES // 2)) % FRAMES
        hip_rest = Vector((0.0, side * HIP_WIDE, HIP_REST))
        hip = moves["pelvis"] @ hip_rest
        x, z, tip, toe_tip = foot_pose(phase)
        ankle = Vector((x, hip.y, z))
        knee, knees[name] = solve_leg(hip, ankle)
        move(f"thigh.{name}", hip_rest, hip, bone_turn(hip, knee))
        move(f"shin.{name}", hip_rest - Vector((0.0, 0.0, THIGH)), knee, bone_turn(knee, ankle))
        ankle_rest = Vector((0.0, side * HIP_WIDE, ANKLE))
        move(f"foot.{name}", ankle_rest, ankle, turn("Y", -tip))
        ball = Vector((BALL, side * HIP_WIDE, 0.0))
        move(f"toes.{name}", ball, moves[f"foot.{name}"] @ ball, turn("Y", -toe_tip))
        # An arm swings with the other side's leg, and its elbow bends more in front than behind.
        lead = -ahead if name == "R" else ahead
        shoulder_rest = Vector((SHOULDER.x, side * SHOULDER.y, SHOULDER.z))
        upper = turn("X", side * 9.0) @ turn("Y", -(1.0 + 21.0 * lead))
        move(f"arm.{name}", shoulder_rest, moves["chest"] @ shoulder_rest, upper)
        elbow = shoulder_rest - Vector((0.0, 0.0, UPPER_ARM))
        bend = turn("Y", -(20.0 + 10.0 * lead))
        move(f"forearm.{name}", elbow, moves[f"arm.{name}"] @ elbow, upper @ bend)
    return moves, knees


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


def key_walk(rig):
    """Writes the walk into the skeleton as one key a frame."""
    for frame in range(FRAMES + 1):
        moves, _knees = pose(frame % FRAMES)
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


def skin(name, vertices, faces, stuff, rig, weigh, lined=True, coat=False):
    """One mesh that follows the skeleton. `weigh` says which bones a point of it follows, and how much."""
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
    made["coat"] = coat
    bpy.context.collection.objects.link(made)
    for vertex in mesh.vertices:
        for bone, share in weigh(vertex.co).items():
            if share > 0.0:
                group = made.vertex_groups.get(bone) or made.vertex_groups.new(name=bone)
                group.add([vertex.index], share, "REPLACE")
    follow = made.modifiers.new("skeleton", "ARMATURE")
    follow.object = rig
    if not lined:
        bpy.data.collections[UNLINED].objects.link(made)
    return made


def loft(name, rings, stuff, rig, weigh, sides=24, **more):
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
    return skin(name, vertices, faces, stuff, rig, weigh, **more)


def ball(name, middle, radii, stuff, rig, bone, keep=None, **more):
    """An egg of the three radii. `keep` takes a direction from its middle and says whether it is covered."""
    work = bmesh.new()
    bmesh.ops.create_uvsphere(work, u_segments=32, v_segments=20, radius=1.0)
    if keep:
        bmesh.ops.delete(work, geom=[v for v in work.verts if not keep(v.co)], context="VERTS")
    work.verts.index_update()
    vertices = [[m + r * c for m, r, c in zip(middle, radii, v.co, strict=True)] for v in work.verts]
    faces = [tuple(v.index for v in face.verts) for face in work.faces]
    work.free()
    return skin(name, vertices, faces, stuff, rig, lambda _at: {bone: 1.0}, **more)


def ramp(value, low, high):
    return min(1.0, max(0.0, (value - low) / (high - low)))


def build():
    bpy.data.collections.new(UNLINED)
    rig = skeleton()
    coat, coat_far = material("coat", COAT), material("coat_far", toned(COAT, FAR))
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

    loft(
        "coat",
        [
            (0.0, 0.0, 14.6, 5.4, 6.3),
            (0.0, 0.0, 17.5, 5.3, 6.2),
            (0.0, 0.0, 21.5, 4.9, 5.8),
            (0.0, 0.0, 25.5, 5.0, 6.0),
            (0.0, 0.0, 28.5, 4.7, 6.2),
            (0.0, 0.0, 30.3, 3.9, 5.4),
            (0.0, 0.0, 31.6, 2.7, 3.6),
        ],
        coat,
        rig,
        torso,
        coat=True,
    )
    for side, name in ((-1.0, "R"), (1.0, "L")):
        near = name == "R"
        y = side * HIP_WIDE
        knee = HIP_REST - THIGH

        def leg(at, name=name, knee=knee):
            down = ramp(-at.z, -(knee + 1.6), -(knee - 1.6))
            return {f"thigh.{name}": 1.0 - down, f"shin.{name}": down}

        heights = [HIP_REST + 1.0, HIP_REST - 3.0, knee + 3.0]
        heights += [knee + 1.6, knee + 0.8, knee, knee - 0.8, knee - 1.6, 5.0, ANKLE - 0.2]
        widths = [2.6, 2.8, 2.5, 2.4, 2.35, 2.3, 2.25, 2.2, 2.0, 1.9]
        loft(
            f"leg.{name}",
            [(0.0, y, z, r, r) for z, r in zip(heights, widths, strict=True)],
            cloth if near else cloth_far,
            rig,
            leg,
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
            coat=True,
        )
        ball(f"hand.{name}", (sx, sy, elbow - FORE_ARM), (1.6, 1.4, 1.8), skin_tone, rig, f"forearm.{name}")

    ball("face", (0.2, 0.0, HEAD), (5.0, 5.0, 5.3), skin_tone, rig, "head")

    def covered(way):
        """The hair: all of the head but the face, which reaches from ear to ear and up to the brow."""
        return not (way.x > -0.05 and way.z < 0.72 - 0.2 * abs(way.y))

    ball("hair", (0.0, 0.0, HEAD + 0.1), (5.5, 5.5, 5.8), hair, rig, "head", keep=covered)
    for side in (-1.0, 1.0):
        ball("eye", (4.85, side * 2.1, HEAD - 0.2), (0.5, 0.85, 1.1), eye, rig, "head", lined=False)
    return rig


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
    return skin(name, vertices, faces, stuff, rig, weigh)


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


def set_up(scale):
    """The renderer, the lines and the camera, the same for every view, as the car's were."""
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
    scene.render.line_thickness_mode = "ABSOLUTE"
    scene.frame_start, scene.frame_end = 0, FRAMES - 1
    lines = bpy.context.view_layer.freestyle_settings
    lines.crease_angle = math.radians(110.0)
    for old in list(lines.linesets):
        lines.linesets.remove(old)
    folds = lines.linesets.new("folds")
    folds.select_silhouette = False
    folds.select_border = folds.select_crease = folds.select_contour = True
    folds.select_external_contour = folds.exclude_external_contour = True
    folds.select_by_collection = True
    folds.collection = bpy.data.collections[UNLINED]
    folds.collection_negation = "EXCLUSIVE"
    folds.linestyle = bpy.data.linestyles.new("folds")
    folds.linestyle.color = linear(LINE)[:3]
    folds.linestyle.thickness = FOLD * scale
    folds.linestyle.caps = "ROUND"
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


def layers(picture, coat_picture, scale):
    """Splits the finished figure into the coat and the trim, each with its share of the outline.

    The trim is drawn over the coat, so the coat runs on for two pixels under it and no ground shows
    through the seam between them.
    """
    solid = picture[..., 3] > 0.5
    coat = solid & (coat_picture[..., 0] > 0.5)
    which = np.where(coat, 1, np.where(solid, 2, 0))
    reach = round(OUTLINE * scale)
    near = sorted(
        (dy * dy + dx * dx, dy, dx)
        for dy in range(-reach, reach + 1)
        for dx in range(-reach, reach + 1)
        if 0 < dy * dy + dx * dx <= reach * reach
    )
    grown = which.copy()
    for _far, dy, dx in near:
        grown = np.where(grown == 0, moved(which, dy, dx), grown)
    line = np.array([int(LINE[i : i + 2], 16) / 255.0 for i in (0, 2, 4)] + [1.0], dtype=np.float32)
    whole = np.where(solid[..., None], picture, line)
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


def check_feet(scene, rig, views):
    """How far each standing foot moves over the game's ground from frame to frame, in each view.

    The body is moved over the map as the game moves it, `cycle_of()` pixels a cycle, and the foot's
    place on the map is the body's plus the foot's place in the picture. A foot is followed at its
    heel until the heel lifts, and at its ball from there.
    """
    report = {}
    for view in views:
        rig.rotation_euler = Euler((0.0, 0.0, heading(view)))
        way, stride = Vector(VIEWS[view]), cycle_of(view) / FRAMES
        worst, rows = 0.0, []
        spots = []
        for frame in range(2 * FRAMES):
            scene.frame_set(frame % FRAMES)
            bpy.context.view_layer.update()
            spots.append(sole_points(rig))
        for name, start in (("R", 0), ("L", FRAMES // 2)):
            for end, phases in (("heel", (0, 1, 2)), ("ball", (2, 3, 4))):
                stood = [on_canvas(spots[start + p][name][end]) + way * stride * (start + p) for p in phases]
                lifts = [abs(spots[start + p][name][end].z) for p in phases]
                moved_by = [(spot - stood[0]).length for spot in stood]
                rows.append({"foot": name, "at": end, "frames": [(start + p) % FRAMES for p in phases]})
                rows[-1]["moved"] = [round(m, 3) for m in moved_by]
                rows[-1]["off the ground"] = round(max(lifts), 3)
                worst = max(worst, *moved_by)
        report[view] = {"cycle": round(cycle_of(view), 2), "worst": round(worst, 3), "rows": rows}
        print(f"foot check, {view}: a cycle covers {cycle_of(view):.1f} px, standing foot moves {worst:.3f} px at most")
        if worst >= 0.5:
            raise SystemExit(f"{view}: the standing foot slides {worst:.2f} px")
    return report


def reach_of(scene, rig, views):
    """The box every view and frame fits in, in pixels from the anchor, the outline included."""
    low, high = Vector((math.inf, math.inf)), Vector((-math.inf, -math.inf))
    for view in views:
        rig.rotation_euler = Euler((0.0, 0.0, heading(view)))
        for frame in range(FRAMES):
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
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="walker.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--view", action="append", choices=list(VIEWS), help="one view (repeatable)")
    parser.add_argument("--scale", type=int, default=16, help="times the game's size (16)")
    parser.add_argument("--blend", type=Path, help="also save the scene as this .blend file")
    options = parser.parse_args(given)
    options.out.mkdir(parents=True, exist_ok=True)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    rig = build()
    key_walk(rig)
    scene = set_up(options.scale)
    views = options.view or list(VIEWS)
    report = {"cycle": CYCLE, "canvas": CANVAS, "anchor": ANCHOR, "views": check_feet(scene, rig, list(VIEWS))}
    low, high = reach_of(scene, rig, list(VIEWS))
    print(f"the figure reaches from {low.x:.1f}, {low.y:.1f} to {high.x:.1f}, {high.y:.1f} round its anchor")
    table = []
    for frame in range(FRAMES):
        _moves, knees = pose(frame)
        table.append({"frame": frame, "hips": HIPS[frame % 4]})
        for name, lag in (("R", 0), ("L", FRAMES // 2)):
            phase = (frame + lag) % FRAMES
            table[-1][name] = {
                "does": PHASES[phase],
                "ankle": [round(v, 2) for v in foot_pose(phase)[:2]],
                "knee": round(knees[name], 1),
            }
        print(json.dumps(table[-1]))
    report["frames"] = table
    (options.out / "walk.json").write_text(json.dumps(report, indent=1) + "\n")

    white, black = material("mask_coat", "ffffff", flat=True), material("mask_trim", "000000", flat=True)
    parts = {part: part.data.materials[0] for part in rig.children}
    for view in views:
        rig.rotation_euler = Euler((0.0, 0.0, heading(view)))
        for frame in range(FRAMES):
            scene.frame_set(frame)
            scratch = options.out.resolve() / "pass.png"
            scene.render.use_freestyle = True
            picture = rendered(scene, scratch)
            scene.render.use_freestyle = False
            for part in parts:
                part.data.materials[0] = white if part["coat"] else black
            coat_picture = rendered(scene, scratch)
            for part, own in parts.items():
                part.data.materials[0] = own
            coat, trim = layers(picture, coat_picture, options.scale)
            for name, pixels in (("body", coat), ("trim", trim)):
                save(options.out.resolve() / f"walker_{view}_{name}_{frame}@{options.scale}x.png", pixels)
    if options.blend:
        rig.rotation_euler = Euler((0.0, 0.0, 0.0))
        scene.frame_set(0)
        scene.render.filepath = "//"
        bpy.data.materials.remove(white)
        bpy.data.materials.remove(black)
        for screen in bpy.data.screens:
            for space in (space for area in screen.areas for space in area.spaces):
                if space.type == "FILE_BROWSER" and space.params:
                    space.params.directory = b"/" * 400
                    space.params.directory = b"//"
        bpy.ops.wm.save_as_mainfile(filepath=str(options.blend.resolve()), compress=True)


main()
