"""Models the mother and her stroller in Blender and renders them walking and running, as the game draws them.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python mother.py -- --out DIR

One unit in the scene is one pixel of the game's picture. She stands over the origin on z = 0 and
faces +x; she walks on the spot. The skeleton's legs, the standing foot, the camera and the way lines are
drawn are the modelled pedestrian's (speckled-magpie), and the camera and light are the modelled car's
before that (rosy-dolphin). The legs, the hips and the lean come from `walk.json` and `run.json` beside
this file. The arms come from no table: each is bent so that its hand stays on the stroller's handle, and
her head is turned to the baby's face.

Her shapes are in `figure.py`. She and the stroller are one scene before one camera. The stroller stands
ahead of her with its bar in her hands, and a view is the two of them turned together by a multiple of 45
degrees: nothing is placed, stretched or hidden by view. She has eight views, since her hair is cut to one
side. The stroller has five, since it is the same on both sides; every run renders it to the west too and
prints how far that is from the mirrored picture.

She and the stroller are written as separate pictures, as in the game, which draws the nearer of the two
over the other. Where her hand closes round the bar the hand is in front of it, so a stroller that is drawn
over her has a gap there. `compose.py` reduces them to the game's size. Every run prints how far a standing
foot moved over the ground, how far a hand was from the bar and how long the bar and the tubes are in each
of the eight directions, and stops when one is off.
"""

import argparse
import itertools
import json
import math
import sys
from pathlib import Path

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import figure

# ---------------------------------------------------------------- the pictures ---

# How far the camera looks down from level, on both of them.
PITCH = 25.0
DOWN, UPRIGHT = math.sin(math.radians(PITCH)), math.cos(math.radians(PITCH))

# View name: how far the pair is turned from walking east, in degrees against the clock. Her hair is cut to
# one side and the light on her comes from one side, so the three views to the west are pictures of their own.
VIEWS = {"side": 0.0, "front_diagonal": -45.0, "front": -90.0, "back_diagonal": 45.0, "back": 90.0}
VIEWS |= {"side_west": 180.0, "front_diagonal_west": -135.0, "back_diagonal_west": 135.0}
# Each view's canvas and the pixel of it the body stands over, the same for the walk and the run; the
# same for the stroller, whose pixel is the ground under the middle between its wheels.
HER_CANVAS = {
    "side": ((34, 46), (17, 44)),
    "front_diagonal": ((28, 49), (14, 44)),
    "front": ((14, 50), (7, 44)),
    "back_diagonal": ((28, 49), (14, 44)),
    "back": ((14, 50), (7, 44)),
}
HER_CANVAS |= {f"{view}_west": HER_CANVAS[view] for view in ("side", "front_diagonal", "back_diagonal")}
# The stroller is the same on both its sides, so it has five pictures and the game mirrors them to the west.
STROLLER_CANVAS = {
    "side": ((34, 36), (19, 32)),
    "front_diagonal": ((36, 40), (20, 33)),
    "front": ((24, 39), (12, 34)),
    "back_diagonal": ((36, 39), (20, 33)),
    "back": ((24, 38), (12, 32)),
}
# How far ahead of her the stroller's middle is on the ground, in every direction.
AHEAD = 28.0

LIGHT = Vector((0.0, -0.45, 0.89)).normalized()  # the stroller's; hers is in `figure.py`
OUTLINE, FOLD, SEAM = 0.55, 0.75, 0.5

LINE = "2a2125"
EYE = figure.EYE
HULL, APRON, COVER, TRIM = "3b4a5f", "46566c", "55677f", "4b5058"
CANOPY, CANOPY_LINE, CANOPY_SEAM, INSIDE = "efd4b0", "6d5647", "cb9f7d", "2b282d"
BLANKET, BABY_CAP = "e6c8a0", "b0604c"
TIRE, RIM, HUB, HANDLE = "2d2b31", "5a5c66", "a8604f", "3a3034"
RIM_LIT = "7c7f8a"
# The share of their color a part keeps where it turns from the light.
SHADE = {"canopy": 0.88, "hull": 0.9}

# ---------------------------------------------------------------- the skeleton ---

# How large she stands in the scene beside the lengths below and in `figure.py`, so that her picture is as
# high as today's, 45 pixels. It is one number for the whole of her: the stroller and its bar keep their size.
HER_SIZE = 0.922
# How far behind the middle of her ground she stands, in the scene's pixels: smaller beside the same bar, she
# holds it with her arms no more bent, and her feet keep clear of the stroller's wheels.
SET_BACK = 0.8

# The legs are in the scene's own lengths, before `HER_SIZE`. Her hip joint is a little over half her height
# up, under the coat.
HIP_HIGH = 24.0
HIP_WIDE, FEET_WIDE = 2.0, 1.55
ANKLE = 2.0  # the ankle's height over a flat sole
HEEL, BALL, TOE = -2.3, 2.8, 5.0  # along the sole, from the ankle
HIP_REST = HIP_HIGH / UPRIGHT
THIGH, SHIN = 0.515 * (HIP_REST - ANKLE), 0.485 * (HIP_REST - ANKLE)
STRAIGHT = 6.0  # the least a knee is bent, in degrees

# From the hips up she is in pixels of the picture, as `figure.py` is: a height there is `UPRIGHT` of the
# height in the scene, so that the camera sees her as she is drawn there.
WAIST, NAPE, SKULL = 23.0, 33.6, 36.6
SHOULDER = Vector((-0.4, 4.3, 32.2))
SLEEVE_ROOT = Vector((-0.4, 1.9, 33.4))
UPPER_ARM, FORE_ARM = 6.7, 7.9  # to the elbow, and from it to the middle of the closed hand

# The handle, in the game's pixels: the middle of the bar ahead of her, its height in the picture, the hands
# along it, half the bar's length between the side tubes, and how round its corners are.
GRIP_AHEAD, GRIP_HIGH, GRIP_APART = 10.4, 24.2, 4.0
BAR_HALF, BAR_THICK, CORNER = 8.0, 0.7, 2.2
# How far her neck turns down toward the baby over her lean, and how far her head is turned down in all, in
# degrees. The baby's face is about 34 under her eyes, and 28 is the steepest at which her eyes, her nose and
# the parting still read at the game's size (`head-angles.png`). It is the same in every picture, so that her
# face is.
NECK_DOWN, HEAD_DOWN = 4.0, 28.0


def turn(axis, degrees):
    return Matrix.Rotation(math.radians(degrees), 4, axis)


class Gait:
    """One cycle of two steps, read from its table, whose lengths are hers before `HER_SIZE`.

    Phases count eighths of the cycle from 0 to 8.
    """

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
        covers. Tipped up on the heel or on the ball, it keeps that end where it was, and the toe's tip where
        the toes are tipped too (the table's `toes`, which a table may leave out).
        """
        flat, tip = self.reach - self.cycle / 8.0 * phase, self.told("sole", phase)
        hinge = HEEL if tip > 0.0 else BALL
        angle, toes = math.radians(tip), math.radians(self.toes(phase))
        x = flat + hinge - hinge * math.cos(angle) - ANKLE * math.sin(angle) + (TOE - BALL) * (1.0 - math.cos(toes))
        return x, -hinge * math.sin(angle) + ANKLE * math.cos(angle) - (TOE - BALL) * math.sin(toes), tip

    def toes(self, phase):
        """How far the toes of a standing foot are tipped down, in degrees below nought, as it leaves over the toe's tip."""
        return self.told("toes", phase) if "toes" in self.table else 0.0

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


def turning(point, *turns):
    """A move that turns about a point that stays."""
    made = Matrix.Translation(point)
    for each in turns:
        made = made @ each
    return made @ Matrix.Translation(-Vector(point))


def pose(gait, frame, frames):
    """Where every joint is at a frame, as `figure.py` reads it, and what there is to say of each limb."""
    first = 8.0 * frame / frames
    hips = gait.hips(first)
    turned_hips, lean = turn("Z", gait.told("hip_turn", first)), gait.told("lean", first)
    twist = gait.told("shoulder_turn", first)
    pelvis = Matrix.Translation((0.0, 0.0, (hips - HIP_REST) * UPRIGHT)) @ turned_hips
    chest = pelvis @ turning((0.0, 0.0, WAIST), turned_hips.inverted(), turn("Z", twist), turn("Y", lean))
    skull = Vector((-0.2, 0.0, SKULL))
    head = Matrix.Translation(chest @ turning((-0.5, 0.0, NAPE), turn("Y", NECK_DOWN)) @ skull)
    head = head @ turn("Y", HEAD_DOWN) @ Matrix.Translation(-skull)
    stance = {"pelvis": pelvis, "chest": chest, "head": head, "upright": UPRIGHT}
    told = {}
    for name, side in (("R", -1.0), ("L", 1.0)):
        phase = first if name == "R" else (first + 4.0) % 8.0
        hip = Matrix.Translation((0.0, 0.0, hips)) @ turned_hips @ Vector((0.0, side * HIP_WIDE, 0.0))
        if gait.stands(phase):
            x, z, tip = gait.standing_foot(phase)
            toe_tip = max(tip, 0.0) + gait.toes(phase)
        else:
            thigh = math.radians(gait.told("thigh", phase))
            shin = thigh - math.radians(gait.told("knee", phase))
            x = hip.x + THIGH * math.sin(thigh) + SHIN * math.sin(shin)
            z = hip.z - THIGH * math.cos(thigh) - SHIN * math.cos(shin)
            tip = toe_tip = gait.told("sole", phase)
            # A swinging shoe clears the ground.
            slope = math.radians(tip)
            z += max(0.0, *(-(z + end * math.sin(slope) - ANKLE * math.cos(slope)) for end in (HEEL, TOE)))
        ankle = Vector((x, side * FEET_WIDE, z))
        knee, bend = bend_to(hip, ankle, THIGH, SHIN, Vector((1.0, 0.0, 0.0)))
        foot = Matrix.Translation(ankle) @ turn("Y", -tip) @ Matrix.Translation((0.0, 0.0, -ANKLE))
        toes = foot @ turning((BALL, 0.0, 0.0), turn("Y", tip - toe_tip))
        shoulder = chest @ Vector((SHOULDER.x, side * SHOULDER.y, SHOULDER.z))
        hand = Vector((GRIP_AHEAD, side * GRIP_APART, GRIP_HIGH))
        hand = (hand + Vector((SET_BACK, 0.0, 0.0))) / HER_SIZE
        elbow, arm_bend = bend_to(shoulder, hand, UPPER_ARM, FORE_ARM, Vector((-0.5, side * 0.2, -1.0)))
        seen = np.array((1.0, 1.0, UPRIGHT))
        stance[name] = {
            **{joint: np.array(at) * seen for joint, at in (("hip", hip), ("knee", knee), ("ankle", ankle))},
            "foot": foot,
            "toes": toes,
            "root": np.array(chest @ Vector((SLEEVE_ROOT.x, side * SLEEVE_ROOT.y, SLEEVE_ROOT.z))),
            "shoulder": np.array(shoulder),
            "elbow": np.array(elbow),
            "hand": np.array(hand),
            "grip": figure.unit(np.array((0.82, 0.0, -0.57))),
        }
        told[name] = {
            "does": gait.table["does"][round(phase) % len(gait.table["does"])],
            "stands": gait.stands(phase),
            "ankle": (round(x, 2), round(z, 2)),
            "knee": round(bend, 1),
            "elbow": round(arm_bend, 1),
        }
    return stance, {"hips": round(hips, 2), **told}


def into_scene(points):
    """Her points, as `figure.py` has them, in the scene when the pair walks east: at her size and place, and as high as the camera needs them."""
    return np.asarray(points, dtype=float) * HER_SIZE / (1.0, 1.0, UPRIGHT) - (SET_BACK, 0.0, 0.0)


def laid(points, view):
    """Her points, as `figure.py` has them, in the scene, turned with the pair."""
    return into_scene(points) @ np.array(turned(view).to_3x3()).T


class Sight:
    """How the camera sees her in a view: where a point of hers falls in the picture, and her own lengths for one pixel of it."""

    def __init__(self, view):
        back = np.array(turned(view).inverted().to_3x3())
        self.turned = np.array(turned(view).to_3x3())
        self.across = back @ (1.0, 0.0, 0.0) / HER_SIZE  # one pixel to the right
        self.up = np.array((0.0, 0.0, 1.0 / HER_SIZE))
        self.nearer = back @ (0.0, -UPRIGHT, DOWN) * (1.0, 1.0, UPRIGHT) / HER_SIZE  # one toward the camera
        self.near_side = 1.0 if view.endswith("_west") else -1.0  # her left or her right is nearer

    def seen(self, point):
        """In the game's pixels from the spot her body stands over, y down."""
        return tuple(on_canvas(Vector(self.turned @ into_scene(point))))

    def facing(self, way):
        """How far a way of hers points to the camera: 1 at it, below nought away from it."""
        return float(self.turned @ way @ (0.0, -UPRIGHT, DOWN))


def steadied(stance, view):
    """The stance with her head moved by up to half a pixel each way, so that it stands on the game's pixels.

    The eye nearer the camera comes to the middle of a pixel. The head is turned the same in every picture, so
    her face and hair are the same pixels in each and only move by whole ones; left where the body carries it,
    each feature would fall on one pixel in one picture and on two or four in the next.
    """
    sight = Sight(view)
    x, y = sight.seen(np.array(stance["head"] @ Vector(figure.HEAD + figure.EYE_AT * (1.0, sight.near_side, 1.0))))
    eye = (math.floor(x) + 0.5, math.floor(y) + 0.5)
    move = sight.across * (eye[0] - x) - sight.up * (eye[1] - y)
    return stance | {"head": Matrix.Translation(Vector(move)) @ stance["head"], "sight": sight, "eye": eye}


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

    def pipe(self, name, points, radius, *rest, sides=16, **more):
        """One bent tube through the points."""
        points = [Vector(p) for p in points]
        vertices, aside = [], None
        for n, point in enumerate(points):
            way = (points[min(n + 1, len(points) - 1)] - points[max(n - 1, 0)]).normalized()
            # Each ring goes on from the one before, so that the skin does not twist.
            aside = (aside or way.orthogonal()) - way * way.dot(aside or way.orthogonal())
            aside.normalize()
            over = way.cross(aside)
            vertices += [point + (aside * math.cos(math.tau * i / sides) + over * math.sin(math.tau * i / sides)) * radius for i in range(sides)]
        faces = [
            (r * sides + i, r * sides + (i + 1) % sides, (r + 1) * sides + (i + 1) % sides, (r + 1) * sides + i)
            for r in range(len(points) - 1)
            for i in range(sides)
        ]
        faces += [tuple(range(sides)), tuple((len(points) - 1) * sides + i for i in range(sides))]
        return self.skin(name, vertices, faces, *rest, **more)


# ---------------------------------------------------------------- the parent ---


def painted(surface):
    """A material of a surface's marks in two flat steps: their own colors, and a share of them away from the light."""
    made = bpy.data.materials.new(surface.name)
    if made.node_tree is None:
        made.use_nodes = True
    high, wide = surface.look.size
    picture = bpy.data.images.new(surface.name, wide, high, alpha=False)
    picture.pixels.foreach_set(np.dstack([surface.look.pixels / 255.0, np.ones((high, wide))]).astype(np.float32).ravel())
    picture.pack()
    nodes, links = made.node_tree.nodes, made.node_tree.links
    nodes.clear()
    out, glow = nodes.new("ShaderNodeOutputMaterial"), nodes.new("ShaderNodeEmission")
    marks, lit = nodes.new("ShaderNodeTexImage"), nodes.new("ShaderNodeAttribute")
    marks.image, marks.extension = picture, "EXTEND"
    lit.attribute_name = "lit"
    steps = nodes.new("ShaderNodeValToRGB")
    steps.color_ramp.interpolation = "CONSTANT"
    for element, at, share in zip(steps.color_ramp.elements, (0.0, (surface.turns_at + 1.0) / 2.0), (surface.shade, 1.0), strict=True):
        element.position, element.color = at, (*[share**2.2] * 3, 1.0)
    mixed = nodes.new("ShaderNodeVectorMath")
    mixed.operation = "MULTIPLY"
    links.new(lit.outputs["Fac"], steps.inputs["Fac"])
    links.new(marks.outputs["Color"], mixed.inputs[0])
    links.new(steps.outputs["Color"], mixed.inputs[1])
    links.new(mixed.outputs["Vector"], glow.inputs["Color"])
    links.new(glow.outputs[0], out.inputs["Surface"])
    return made


class Parent:
    """One parent in the scene: a mesh for every surface of the figure, laid again for every frame."""

    def __init__(self, dress, far="L"):
        self.rig = bpy.data.objects.new("parent", None)
        bpy.context.collection.objects.link(self.rig)
        self.surfaces = figure.surfaces(dress, far)
        self.grids = {}
        self.made = {}

    def mesh(self, surface, rows, columns):
        faces, places = [], []
        for r in range(rows - 1):
            for c in range(columns):
                n = (c + 1) % columns
                faces.append((r * columns + c, r * columns + n, (r + 1) * columns + n, (r + 1) * columns + c))
                places += [(c, r), (c + 1, r), (c + 1, r + 1), (c, r + 1)]
        for r in (0, rows - 1):
            faces.append(tuple(r * columns + c for c in range(columns)))
            places += [(c, r) for c in range(columns)]
        mesh = bpy.data.meshes.new(surface.name)
        mesh.from_pydata([(0.0, 0.0, 0.0)] * (rows * columns), [], faces)
        marks = np.array(places, dtype=np.float32) / (columns, rows - 1)
        mesh.uv_layers.new(name="marks").data.foreach_set("uv", marks.astype(np.float32).ravel())
        mesh.attributes.new("lit", "FLOAT", "POINT")
        mesh.materials.append(painted(surface))
        made = bpy.data.objects.new(surface.name, mesh)
        made.parent = self.rig
        made["group"], made["line"], made["seam"] = surface.group, surface.line, surface.line
        bpy.context.collection.objects.link(made)
        return made

    def stand(self, stance, view):
        """Lays every surface for a stance in a view, with how far each point is turned to the light.

        Returns the middle of the pixel the eye nearer the camera is on, from the spot her body stands over.
        """
        stance = steadied(stance, view)
        light = np.array(turn("Z", -VIEWS[view]).to_3x3() @ Vector(figure.LIGHT))
        for surface in self.surfaces:
            grid = surface.laid(stance)
            self.grids[surface.name] = grid
            rows, columns = grid.shape[:2]
            if surface.name not in self.made:
                self.made[surface.name] = self.mesh(surface, rows, columns)
            round_ = np.roll(grid, -1, axis=1) - np.roll(grid, 1, axis=1)
            outward = figure.unit(np.cross(round_, np.gradient(grid, axis=0)))
            if np.sum(outward * (grid - grid.mean(axis=1, keepdims=True))) < 0.0:
                outward = -outward
            mesh = self.made[surface.name].data
            mesh.vertices.foreach_set("co", laid(grid, view).astype(np.float32).ravel())
            mesh.attributes["lit"].data.foreach_set("value", ((outward @ light + 1.0) / 2.0).astype(np.float32).ravel())
            mesh.update()
        return stance["eye"]


# ---------------------------------------------------------------- the stroller ---

WHEEL, WHEELS_APART, TRACK, TIRE_WIDE = 4.2, 9.6, 6.4, 0.85
# The tub: its underside, its level rim, half its length and half its width at the rim.
FLOOR, RIM_HIGH, TUB_LONG, TUB_WIDE = 8.1, 20.4, 14.2, 10.4
COVER_HIGH = 19.9  # the highest the cover lies: under the rim
PIVOT, HOOD_LONG, HOOD_HIGH = 0.6, 13.6, 12.0  # where the hood turns on the rim, and how far it reaches from there
BLOCK_WIDE = 3.0  # half the width of the block between an axle and the tub
RIM_OUT = 1.0  # how far a wheel's rim stands out of its tire on the outer side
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
    outside = [(FLOOR, 1.0, 0.66, 0.54), (FLOOR + 0.5, 1.0, 0.76, 0.66), (FLOOR + 1.9, 0.8, 0.84, 0.82), (FLOOR + 5.5, 0.4, 0.92, 0.93), (top - 1.7, 0.0, 0.985, 0.98)]
    # It leans back a little less than it leans forward: the side tubes pass behind it.
    skin = [(ahead, 0.0, z, TUB_LONG * a, TUB_WIDE * b) for z, ahead, a, b in outside]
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
    parts.egg("pillow", (9.4, 0.0, COVER_HIGH - 0.6), (3.4, 6.0, 1.3), material("f3e6cf"), "baby.pillow", line)
    cap, skin = material(BABY_CAP, 0.8, 0.0), material("e8a878")
    parts.egg("cap", (6.4, 0.0, COVER_HIGH + 2.2), (3.8, 4.3, 4.1), cap, "cap", toned(BABY_CAP, 0.5))
    parts.egg("baby", (4.0, 0.0, COVER_HIGH + 2.0), (2.5, 3.2, 3.1), skin, "baby", toned(BABY_CAP, 0.5))
    for side in (-1.0, 1.0):
        parts.egg("eye", (1.9, side * 1.25, COVER_HIGH + 3.2), (0.28, 0.36, 0.42), material(EYE), "baby", line)
    parts.egg("mouth", (1.55, 0.0, COVER_HIGH + 1.5), (0.25, 0.45, 0.2), material("b5584a"), "baby", line)


def place(direction):
    """Where the stroller stands in the scene: ahead of her, the two turned about her together."""
    return turn("Z", direction) @ Matrix.Translation((AHEAD, 0.0, 0.0))


def bar_at(aside):
    """A place on the bar's middle line, on the stroller."""
    return Vector((GRIP_AHEAD - AHEAD, aside, GRIP_HIGH / UPRIGHT))


def rounded(before, corner, after):
    """A quarter bend round a corner, from `CORNER` before it to `CORNER` after it."""
    start, end = corner + (before - corner).normalized() * CORNER, corner + (after - corner).normalized() * CORNER
    return [start.lerp(corner, t).lerp(corner.lerp(end, t), t) for t in (i / 8 for i in range(9))]


def build_frame(parts):
    """The frame the tub hangs in: on each side a tube from the rear wheel to the handle and one to the front wheel.

    The handle is one bar across, bent down at each end into the side tube.
    """
    tube, bar, axle = material(TRIM), material(HANDLE), WHEEL
    for end in (-1.0, 1.0):
        at = end * WHEELS_APART
        parts.rod("axle", (at, -TRACK, axle), (at, TRACK, axle), 0.45, tube, "chassis", LINE)
    corners = {side: bar_at(side * BAR_HALF) for side in (-1.0, 1.0)}
    feet = {side: Vector((-WHEELS_APART, side * (TRACK - 1.3), axle)) for side in corners}
    grips = {side: feet[side].lerp(corners[side], 0.74) for side in corners}
    right, left = (rounded(grips[side], corners[side], corners[-side]) for side in (-1.0, 1.0))
    parts.pipe("handle", [grips[-1.0], *right, *reversed(left), grips[1.0]], BAR_THICK, bar, "handle", LINE)
    for side in corners:
        parts.rod(f"tube.{side:.0f}", feet[side], grips[side].lerp(corners[side], 0.1), 0.6, tube, "chassis", LINE)
    # The tub rests on a block over each axle, with air between it and the wheels.
    for end in (-1.0, 1.0):
        block = [(end * (WHEELS_APART - lean), 0.0, z, 1.1, BLOCK_WIDE) for z, lean in ((axle - 0.5, 0.0), (FLOOR + 1.0, 1.4))]
        parts.loft("block", block, material(toned(TRIM, 0.7)), "chassis", LINE, square=8.0)


def lengths(rig):
    """How long the bar and the two side tubes are as they stand in the scene, end to end."""
    found = {}
    for part in (part for part in meshes_of(rig) if part.name.startswith(("handle", "tube.-1", "tube.1"))):
        points = np.array([part.matrix_world @ v.co for v in part.data.vertices])
        far = np.linalg.norm(points[:, None] - points[None], axis=2)
        found[{"handle": "handle", "tube.-1": "right tube", "tube.1": "left tube"}[part.name]] = round(float(far.max()), 3)
    return found


def check_turning(rig):
    """The handle and the tubes are as long in each of the eight directions, and the bar is where her hands are."""
    table = {}
    for n in range(8):
        rig.matrix_world = place(45.0 * n)
        bpy.context.view_layer.update()
        table[45 * n] = lengths(rig)
    print(f"the handle and the tubes in the eight directions: {table}")
    if any(each != table[0] for each in table.values()):
        raise SystemExit("the stroller changes its shape as it turns")
    return table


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
        made.skin(title, points, faces, stuff, name, line, smooth=False)

    hoop("tire", WHEEL, WHEEL * 0.74, TIRE_WIDE, material(TIRE))
    hoop("rim", WHEEL * 0.76, WHEEL * 0.6, TIRE_WIDE * 0.9, material(RIM))
    disc = TIRE_WIDE * 0.3
    made.rod("disc", (0, -disc, 0), (0, disc, 0), WHEEL * 0.66, material(toned(RIM, 0.55)), name, line, sides=32, smooth=False)
    for n in range(SPOKES):
        angle = math.tau * n / SPOKES
        for out in (-disc, disc):
            tip = (WHEEL * 0.68 * math.cos(angle), out, WHEEL * 0.68 * math.sin(angle))
            made.rod("spoke", (0, out, 0), tip, 0.42, material(RIM if n % 2 == 0 else toned(RIM, 0.78)), name, line, sides=8)
    made.rod("hub", (0, -TIRE_WIDE, 0), (0, TIRE_WIDE, 0), 0.8, material(HUB), name, line, sides=16, smooth=False)
    # The rim and the hub stand out of the tire on the outer side. That is what tells a wheel from a post from
    # the front, where a tire is a dark upright bar: a lighter edge beside it.
    out = side * (TIRE_WIDE + RIM_OUT)
    turns = [math.tau * i / around for i in range(around)]
    for title, code, rings in (("edge", RIM_LIT, ((0.64, side * TIRE_WIDE * 0.5), (0.64, out))), ("rim.out", RIM, ((0.64, out), (0.5, out)))):
        points = [(WHEEL * r * math.cos(t), y, WHEEL * r * math.sin(t)) for r, y in rings for t in turns]
        faces = [(i, (i + 1) % around, around + (i + 1) % around, around + i) for i in range(around)]
        made.skin(title, points, faces, material(code), name, line, smooth=False)
    made.rod("cap", (0, 0, 0), (0, out + side * 0.2, 0), 0.8, material(HUB), name, line, sides=16, smooth=False)


def roll(rig, ground):
    """Turns the wheels as far as that much ground does."""
    for hub in rig.children:
        if hub.name.startswith("wheel."):
            hub.rotation_euler = (0.0, ground / WHEEL, 0.0)


# ---------------------------------------------------------------- the camera ---


def turned(view):
    return turn("Z", VIEWS[view])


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
            return np.array([[0.0] * 4, *rows, [0.0] * 4], dtype=np.float32)

        self.line, self.seam = table(0), table(1)
        families = [g.split(".")[0] for g in self.groups if g.split(".")[0] in SEAMED]
        self.family = np.array([0] + [1 + families.index(g.split(".")[0]) if g.split(".")[0] in SEAMED else -n for n, g in enumerate(self.groups, 2)] + [-999])
        self.gap = material("ff0000")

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

    def picture(self, folder, before=()):
        """The thing as it is posed. Where one of the parts `before` it is nearer, its picture has a gap."""
        others = [thing for thing in self.scene.objects if thing.type == "MESH" and thing not in self.own]
        for thing in others:
            thing.hide_render = True
        self.dress(self.own, 4, 1.5)
        drawn = rendered(self.scene, folder / "pass.png")
        # One ray a pixel, so that no pixel holds a mixture of two marks.
        kept = {part: part.data.materials[0] for part in before}
        for part in before:
            part.hide_render, part.data.materials[0] = False, self.gap
        self.dress(self.marks, 1, 0.01)
        marks = rendered(self.scene, folder / "pass.png")
        self.dress(self.own, 4, 1.5)
        for part, made in kept.items():
            part.data.materials[0] = made
        for thing in others:
            thing.hide_render = False
        group = np.where(marks[..., 3] > 0.5, np.rint(marks[..., 0] * 255.0), 0).astype(int)
        gap = group == 255
        group[gap] = len(self.groups) + 1
        solid = (group > 0) & ~gap
        folded, sewn = np.zeros_like(solid), np.zeros_like(solid)
        for width, found, same in ((FOLD, folded, False), (SEAM, sewn, True)):
            for dy, dx in self.round_about(width / 2.0):
                beside = moved(group, dy, dx)
                family = self.family[beside] == self.family[group]
                found |= solid & (beside != 0) & (beside != group) & (family == same)
        grown = group.copy()
        for dy, dx in self.round_about(OUTLINE):
            grown = np.where(grown == 0, np.where(moved(gap, dy, dx), 0, moved(group, dy, dx)), grown)
        grown[gap] = 0
        whole = np.where(solid[..., None], drawn, self.line[grown])
        whole = np.where(sewn[..., None], self.seam[group], whole)
        whole = np.where(folded[..., None], self.line[group], whole)
        whole[..., 3] = grown > 0
        return whole


# The families of groups whose pieces are parted by a seam and not by a line.
SEAMED = ("canopy", "hull")


# ---------------------------------------------------------------- the checks ---

AIR = 2.0  # the least ground that shows between a foot and a wheel from the side, in the game's pixels


def sole_points(stance):
    """The heel and the toe's tip of each shoe, on the sole, in the game's pixels."""
    ends = (("heel", "foot", HEEL), ("toe", "toes", TOE))
    return {name: {end: np.array(stance[name][part] @ Vector((x, 0.0, 0.0))) * (1.0, 1.0, UPRIGHT) * HER_SIZE for end, part, x in ends} for name in "RL"}


def air_to_wheels(parent):
    """How much ground shows between a shoe or a leg and the stroller's rear wheels in the picture from the side.

    In the game's pixels, the two outlines taken off; below nought they cover each other. She and the
    stroller are turned as one, so they are as far apart along the ground in every direction.
    """
    turns = np.linspace(0.0, math.tau, 180, endpoint=False)
    middle, nearest = np.array((AHEAD - WHEELS_APART, WHEEL * UPRIGHT)), math.inf
    round_ = WHEEL * np.stack([np.cos(turns), np.sin(turns) * UPRIGHT], axis=1)
    for aside in (end * (TRACK + out) for end in (-1.0, 1.0) for out in (-TIRE_WIDE, TIRE_WIDE)):
        hub = middle + np.array((0.0, aside * DOWN))
        for name in ("shoe.R", "shoe.L", "leg.R", "leg.L"):
            points = into_scene(parent.grids[name]).reshape(-1, 3)
            seen = np.stack([points[:, 0], points[:, 1] * DOWN + points[:, 2] * UPRIGHT], axis=1) - hub
            within = np.hypot(seen[:, 0], seen[:, 1] / UPRIGHT) < WHEEL
            far = np.linalg.norm(seen[:, None] - round_[None], axis=2).min(axis=1)
            nearest = min(nearest, float(np.where(within, -far, far).min()))
    return nearest - 2.0 * OUTLINE


def gaze(stance):
    """How far down the baby's face is from her eyes, and how far down her head is turned, in degrees."""
    eyes = stance["head"] @ Vector(figure.HEAD + np.array((3.4, 0.0, 0.2)))
    eyes = Vector(into_scene(eyes))
    baby = Vector((AHEAD + 2.0, 0.0, COVER_HIGH + 2.6))
    ahead = stance["head"].to_3x3() @ Vector((1.0, 0.0, 0.0))
    return tuple(math.degrees(math.atan2(-way.z, way.x)) for way in (baby - eyes, ahead))


def check(parent, gait, view, frames):
    """How far the standing feet slide and the hands are off the bar in a view, in the scene.

    A foot is followed over the ground she covers, at its heel until the heel lifts and at its toe's tip from
    there. A hand is the middle of its mesh, and the bar is the stroller's own, where it stands in the view.
    """
    stride = gait.cycle * HER_SIZE / frames
    spots, off, room, ahead, down, elbows = [], 0.0, math.inf, math.inf, [], []
    bar = {name: place(VIEWS[view]) @ bar_at(side * GRIP_APART) for name, side in (("R", -1.0), ("L", 1.0))}
    for frame in range(2 * frames):
        stance, told = pose(gait, frame % frames, frames)
        parent.stand(stance, view)
        spots.append(sole_points(stance))
        room = min(room, air_to_wheels(parent))
        ahead = min(ahead, sum(stance[name]["shoulder"][0] - stance[name]["hip"][0] for name in "RL") / 2.0 * HER_SIZE)
        down.append(gaze(stance))
        for name in "RL":
            middle = np.array([v.co for v in parent.made[f"hand.{name}"].data.vertices]).mean(axis=0)
            off = max(off, (Vector(middle) - bar[name]).length)
            elbows.append(told[name]["elbow"])
    slid = 0.0
    for name, start in (("R", 0), ("L", frames // 2)):
        standing = [n for n in range(frames) if gait.stands(8.0 * n / frames)]
        for end, sign in (("heel", 1.0), ("toe", -1.0)):
            counts = [n for n in standing if sign * gait.told("sole", 8.0 * n / frames) >= 0.0]
            stood = [spots[start + n][name][end] + np.array((stride * (start + n), 0.0, 0.0)) for n in counts]
            slid = max([slid, *(float(np.linalg.norm(spot - stood[0])) for spot in stood)])
    if slid >= 0.5 or off >= 0.5 or room < AIR or ahead < 0.0:
        raise SystemExit(
            f"{view}: a foot slides {slid:.2f} px, a hand is off by {off:.2f} px, {room:.2f} px of air to a wheel, "
            f"the shoulders are {ahead:.2f} px ahead of the hips"
        )
    found = {"slides": slid, "hand off": off, "shoulders ahead": ahead, "air to wheels": room}
    found |= {"elbow least": min(elbows), "elbow most": max(elbows)}
    found |= {"baby is down": sum(d[0] for d in down) / len(down), "head is down": sum(d[1] for d in down) / len(down)}
    covered = on_canvas(turned(view) @ Vector((gait.cycle * HER_SIZE, 0.0, 0.0)))
    return {name: round(float(value), 3) for name, value in found.items()} | {"cycle on screen": [round(v, 3) for v in covered]}


def true_offset(view):
    """Where the stroller's ground lies from hers in the picture, before it is put on whole pixels."""
    return on_canvas(place(VIEWS[view]).translation)


def whole_offset(view):
    return tuple(math.floor(v + 0.5) for v in true_offset(view))


def stroller_canvas(view):
    """The stroller's canvas in a view; to the west the mirrored one."""
    (width, height), (x, y) = STROLLER_CANVAS[view.removesuffix("_west")]
    return (width, height), (width - x if view.endswith("_west") else x, y)


def crop_of_stroller(view):
    """The stroller's canvas, and where on it the stroller's ground falls: what is over from whole pixels is in it."""
    size, anchor = stroller_canvas(view)
    return size, tuple(a + t - w for a, t, w in zip(anchor, true_offset(view), whole_offset(view), strict=True))


def reach_of(rig):
    """The box the thing's picture fits in, in pixels from the spot her body stands over, the outline included."""
    points = np.concatenate([[part.matrix_world @ v.co for v in part.data.vertices] for part in meshes_of(rig)])
    xs, ys = points[:, 0], -(points[:, 1] * DOWN + points[:, 2] * UPRIGHT)
    return tuple(float(v) for v in (xs.min() - OUTLINE, ys.min() - OUTLINE, xs.max() + OUTLINE, ys.max() + OUTLINE))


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
    global HEAD_DOWN
    here = Path(__file__).resolve().parent
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(prog="mother.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--view", action="append", choices=list(VIEWS), help="one view (repeatable; all eight)")
    parser.add_argument("--gait", action="append", choices=["stand", "walk", "run"], help="one gait (repeatable; all three)")
    parser.add_argument("--scale", type=int, default=16, help="times the game's size (16)")
    parser.add_argument("--frames", type=int, default=8, help="how many frames the cycle is drawn in, an even number (8)")
    parser.add_argument("--wheel-frames", type=int, default=4, help="pictures of the stroller for half a turn of its wheels (4)")
    parser.add_argument("--head-down", type=float, default=HEAD_DOWN, help=f"how far her head is turned down, in degrees ({HEAD_DOWN:g})")
    parser.add_argument("--blend", type=Path, help="also save the scene as this .blend file")
    options = parser.parse_args(given)
    HEAD_DOWN = options.head_down
    out = options.out.resolve()
    out.mkdir(parents=True, exist_ok=True)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    # The same figure twice: the far arm and leg are darker, and to the west those are the right ones.
    parents, stroller = {far: Parent(figure.MOTHER, far) for far in "LR"}, build_stroller()
    for parent in parents.values():
        parent.stand(pose(Gait(here / "stand.json"), 0, 1)[0], "side")
    scene = set_up()
    pens, its = {far: Pen(scene, parent.rig, options.scale) for far, parent in parents.items()}, Pen(scene, stroller, options.scale)
    report = {
        "pitch": PITCH,
        "head down": HEAD_DOWN,
        "offsets": {view: whole_offset(view) for view in VIEWS},
        "true offsets": {view: [round(v, 2) for v in true_offset(view)] for view in VIEWS},
        "her canvas": HER_CANVAS,
        "stroller canvas": STROLLER_CANVAS,
        "wheel repeats after": math.pi * WHEEL,
        "lengths": check_turning(stroller),
    }
    gaits = {name: Gait(here / f"{name}.json") for name in options.gait or ("stand", "walk", "run")}
    for view in options.view or VIEWS:
        far = "R" if view.endswith("_west") else "L"
        parent, her, boxes = parents[far], pens[far], []
        for name, gait in gaits.items():
            frames = options.frames if gait.cycle else 1
            rows = [pose(gait, frame, frames) for frame in range(frames)]
            found = check(parent, gait, view, frames)
            report.setdefault(name, {"frames": [told for _stance, told in rows], "stands": gait.table["stands_until"], "checks": {}})["checks"][view] = found
            print(f"{name}, {view}: {found}")
            for frame in range(frames):
                eye = parent.stand(rows[frame][0], view)
                report.setdefault("eye", {}).setdefault(name, {}).setdefault(view, []).append(eye)
                frame_up(scene, *HER_CANVAS[view], options.scale)
                save(out / f"mother_{name}_{view}_{frame}@{options.scale}x.png", her.picture(out))
                boxes.append(reach_of(parent.rig))
        # The stroller is drawn over her unless she walks away from the camera, and there her hands are before it.
        parent.stand(pose(gaits.get("stand") or next(iter(gaits.values())), 0, options.frames)[0], view)
        hands = [] if view.startswith("back") else [parent.made[f"hand.{name}"] for name in "RL"]

        def stroller_in(view, frame, hands=hands):
            stroller.matrix_world = place(VIEWS[view])
            roll(stroller, math.pi * WHEEL * frame / options.wheel_frames)
            bpy.context.view_layer.update()
            frame_up(scene, stroller_canvas(view)[0], [a - o for a, o in zip(stroller_canvas(view)[1], whole_offset(view), strict=True)], options.scale)
            return its.picture(out, hands)

        if view.endswith("_west"):
            report.setdefault("mirrored stroller", {})[view] = mirrored(stroller_in, view, parent, options.scale)
            print(f"{view}: the stroller beside the mirrored one: {report['mirrored stroller'][view]}")
        else:
            for frame in range(options.wheel_frames):
                save(out / f"stroller_{view}_{frame}@{options.scale}x.png", stroller_in(view, frame))
        canvas = crop_of_stroller(view)
        stroller_in(view, 0)
        box, off = reach_of(stroller), true_offset(view)
        box = tuple(v - off[i % 2] for i, v in enumerate(box))
        report.setdefault("reach", {})[view] = {"her": joined(boxes), "stroller": joined([box])}
        print(f"{view}: {report['reach'][view]}")
        held(f"{view}: she", report["reach"][view]["her"], HER_CANVAS[view])
        held(f"{view}: the stroller", report["reach"][view]["stroller"], canvas)
    (out / "report.json").write_text(json.dumps(report, indent=1) + "\n")
    if options.blend:
        keep(scene, parents["L"], stroller, gaits, options)


def mirrored(stroller_in, view, parent, scale):
    """How the stroller rendered to the west differs from the east picture mirrored.

    The share of the large picture's pixels that differ by more than a step of 8 of 255, and the greatest
    difference of a channel in the picture at the game's size.
    """
    west = stroller_in(view, 1)
    east_view = view.removesuffix("_west")
    parent.stand(pose(Gait(Path(__file__).resolve().parent / "stand.json"), 0, 1)[0], east_view)
    pair = [made[..., :3] * made[..., 3:] for made in (west, stroller_in(east_view, 1)[:, ::-1])]
    apart = np.abs(pair[0] - pair[1]).max(axis=2)
    small = [made.reshape(made.shape[0] // scale, scale, -1, scale, 3).mean(axis=(1, 3)) for made in pair]
    return {"large, share": round(float((apart > 8 / 255).mean()), 5), "small, most of 255": round(float(np.abs(small[0] - small[1]).max() * 255), 1)}


def keep(scene, parent, stroller, gaits, options):
    """Saves the scene on the side view, the first frame of the walk, the stroller ahead of her."""
    parent.stand(pose(gaits.get("walk") or next(iter(gaits.values())), 0, options.frames)[0], "side")
    stroller.matrix_world = place(0.0)
    for made in [made for made in bpy.data.materials if made.users == 0]:
        bpy.data.materials.remove(made)
    frame_up(scene, (84, 60), (24, 48), options.scale)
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
