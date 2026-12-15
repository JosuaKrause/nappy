"""The shapes a front is built of, and how a built front becomes a picture. `fronts.py` beside this file uses it.

One unit of the model is 4 cm, one pixel across the picture. x runs east, y into the house from the outside of its
wall, z up. The camera is the vehicles': it looks down 40 degrees with no vanishing point, so a height shows at 0.766
of its units and a depth at 0.643.

A picture is put together from renders of the one solid scene:

- the color of what is seen, with nothing lit;
- which thing is seen and how far away it is, for the dark lines round things;
- the daylight that reaches it, with the shadows things throw on each other;
- the light of the lamps in the rooms, the same way;
- what the panes of glass mirror: the street in front of the house.

The two lights are then cut into a few clear steps, as the game's pictures have them. It is day: the lamps count in full
for what is seen through a pane, and outside, where the day is so much brighter, for a tenth.
"""

import itertools
import math
from pathlib import Path

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector

PITCH = math.radians(40.0)
S, C = math.sin(PITCH), math.cos(PITCH)
LIGHT = Vector((0.0, -0.45, 0.89)).normalized()  # the vehicles' shading light
FINE = 8  # the render is so many times finer than the game's picture
EDGE = 8  # so many pixels more than the picture has are rendered on every side, so that a part meets the next unseen
INK = "3b2d32"
WARM = np.array([1.10, 0.94, 0.70])  # what a lamp does to a color it lights alone
COOL = np.array([0.90, 0.96, 1.06])  # what is left of a color in a room with no lamp
# How much of its color a thing shows, by the light on it: the light it has to reach, and the share. A level thing in
# the open has 1 of the light and a wall in the open two thirds; both show the share the vehicles have for them.
STEPS = [
    (0.0, 0.34),
    (0.05, 0.44),
    (0.12, 0.55),
    (0.23, 0.66),
    (0.36, 0.75),
    (0.50, 0.84),
    (0.80, 0.92),
    (0.92, 1.0),
    (1.7, 1.1),
]
SUN, SKY, GRAY = 3.0, 0.28, 0.7
OPEN = GRAY * (SUN * LIGHT.z / math.pi + SKY)  # what a level gray thing in the open gives back of the day


def linear(code):
    channels = [int(code[i : i + 2], 16) / 255.0 for i in (0, 2, 4)]
    return tuple(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in channels)


def seen(light):
    """Colors as light, turned into colors as numbers of a picture."""
    light = np.clip(light, 0.0, 1.0)
    return np.where(light <= 0.0031308, light * 12.92, 1.055 * np.maximum(light, 1e-9) ** (1 / 2.4) - 0.055)


def rgb(code):
    return np.array([int(code[i : i + 2], 16) / 255.0 for i in (0, 2, 4)])


def blend(a, b, t):
    return "".join(f"{round(int(a[i : i + 2], 16) * (1 - t) + int(b[i : i + 2], 16) * t):02x}" for i in (0, 2, 4))


def up(row):
    """The height that shows `row` pixels over the foot of the wall, on the wall's outside."""
    return row / C


# ---------------------------------------------------------------------------------- the shapes ---


def _beveled_faces():
    """The faces of a box whose edges and corners are cut off: three points to a corner, one on each side there."""
    points = []
    for corner in itertools.product((-1.0, 1.0), repeat=3):
        points += [[corner[a] * (1.0 if a == axis else 0.8) for a in range(3)] for axis in range(3)]
    work = bmesh.new()
    for p in points:
        work.verts.new(p)
    bmesh.ops.convex_hull(work, input=work.verts)
    bmesh.ops.dissolve_limit(work, angle_limit=0.01, verts=work.verts, edges=work.edges)
    spots = {tuple(round(v, 4) for v in p): n for n, p in enumerate(points)}
    faces = [tuple(spots[tuple(round(c, 4) for c in v.co)] for v in face.verts) for face in work.faces]
    work.free()
    return faces


_BEVELED = []


def _runs(columns):
    """Columns in a row as [first, one after the last]."""
    runs = []
    for c in columns:
        if runs and runs[-1][1] == c:
            runs[-1][1] = c + 1
        else:
            runs.append([c, c + 1])
    return runs


class Scene:
    """What is built, gathered by the thing it belongs to. `thing()` starts the next thing: round it runs a dark line,
    `line` fine pixels wide where it stands clear of what is behind it and `seam` wide where it touches another.

    A shape's `kind` is how it is drawn: "solid", "glass", "cloth" and "shade" that let light through, "glow" for a
    lamp's own bulb, "ground" for the sidewalk."""

    def __init__(self):
        self.parts, self.lines, self.lamps, self.dx = {}, {0: (5, 0)}, [], 0.0
        self.now = 0

    def thing(self, line=4.0, seam=2.0):
        self.now = len(self.lines)
        self.lines[self.now] = (line, seam)

    def add(self, points, faces, color, smooth=False, kind="solid"):
        vertices, sides = self.parts.setdefault((self.now, color, smooth, kind), ([], []))
        first = len(vertices)
        vertices.extend((p[0] + self.dx, p[1], p[2]) for p in points)
        sides.extend(tuple(first + i for i in face) for face in faces)

    def lamp(self, at, power, size=1.6):
        self.lamps.append(((at[0] + self.dx, at[1], at[2]), power, size))

    def things(self, kind):
        return sorted({key[0] for key in self.parts if key[3] == kind})

    # ------------------------------------------------ square things ---

    def box(self, low, high, color, cut=0.0, kind="solid"):
        """A box from one corner to the other, its edges cut off by `cut`."""
        low, high = [list(side) for side in zip(*(sorted(pair) for pair in zip(low, high, strict=True)), strict=True)]
        if cut <= 0.0:
            (x0, y0, z0), (x1, y1, z1) = low, high
            points = [(x, y, z) for z in (z0, z1) for x, y in ((x0, y0), (x1, y0), (x1, y1), (x0, y1))]
            faces = [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
            self.add(points, faces, color, kind=kind)
            return
        if not _BEVELED:
            _BEVELED.extend(_beveled_faces())
        cut = min(cut, *((b - a) * 0.45 for a, b in zip(low, high, strict=True)))
        points = []
        for corner in itertools.product((0, 1), repeat=3):
            for axis in range(3):
                off = [0.0 if a == axis else cut for a in range(3)]
                points.append([high[a] - off[a] if corner[a] else low[a] + off[a] for a in range(3)])
        self.add(points, _BEVELED, color, kind=kind)

    def frame(self, x0, x1, z0, z1, y0, y1, wide, color, cut=0.15):
        """Four bars round an opening: `wide` is one width, or those of the left, the right, the foot and the head."""
        left, right, foot, head = (wide,) * 4 if isinstance(wide, (int, float)) else wide
        self.box((x0, y0, z0), (x0 + left, y1, z1), color, cut)
        self.box((x1 - right, y0, z0), (x1, y1, z1), color, cut)
        if foot:
            self.box((x0 + left, y0, z0), (x1 - right, y1, z0 + foot), color, cut)
        if head:
            self.box((x0 + left, y0, z1 - head), (x1 - right, y1, z1), color, cut)

    def raised(self, x0, x1, z0, z1, y, proud, slope, color, kind="solid"):
        """A flat that stands `proud` out of the plane `y`, with sloped edges `slope` wide."""
        outer = [(x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1)]
        a, b, c, d = x0 + slope, x1 - slope, z0 + slope, z1 - slope
        inner = [(a, y - proud, c), (b, y - proud, c), (b, y - proud, d), (a, y - proud, d)]
        faces = [(4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
        self.add(outer + inner, faces, color, kind=kind)

    def panel(self, x0, x1, z0, z1, y, rim, color, field, proud=0.8):
        """A panel of a door or a riser: sunk behind its frame `rim` wide, with a raised field in it."""
        self.frame(x0, x1, z0, z1, y, y + 1.4, rim, color)
        self.box((x0 + rim * 0.5, y + 1.0, z0 + rim * 0.5), (x1 - rim * 0.5, y + 1.6, z1 - rim * 0.5), field)
        a = rim + 0.35
        self.raised(x0 + a, x1 - a, z0 + a, z1 - a, y + 1.0, proud, min(1.1, (z1 - z0 - 2 * a) * 0.3), field)

    def molding(self, x0, x1, profile, color):
        """A profile of points (y, z), drawn along x from one end to the other."""
        n = len(profile)
        points = [(x, y, z) for x in (x0, x1) for y, z in profile]
        faces = [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
        self.add(points, [*faces, tuple(range(n))[::-1], tuple(range(n, 2 * n))], color)

    def glass(self, x0, x1, z0, z1, y, thick=0.45, bevel=0.0, lean=0.0):
        """A pane with its thickness. With a `bevel` its rim is ground to a slope. `lean` tips it a hair, as old panes
        sit in their putty."""
        if bevel:
            self.box((x0, y + thick * 0.6, z0), (x1, y + thick, z1), "ffffff", kind="glass")
            self.raised(x0, x1, z0, z1, y + thick * 0.6, thick * 0.6, bevel, "ffffff", kind="glass")
            return
        t = lean * (z1 - z0)
        front = [(x0, y, z0), (x1, y + t * 0.4, z0), (x1, y + t * 1.4, z1), (x0, y + t, z1)]
        back = [(x, depth + thick, z) for x, depth, z in front]
        faces = [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)]
        self.add(front + back, faces, "ffffff", kind="glass")

    # ------------------------------------------------ round things ---

    def _skin(self, points, rings, sides, color, smooth, kind, closed):
        faces = [
            (k * sides + i, k * sides + (i + 1) % sides, (k + 1) * sides + (i + 1) % sides, (k + 1) * sides + i)
            for k in range(rings - 1)
            for i in range(sides)
        ]
        self.add(points, faces, color, smooth, kind)
        for k in closed:
            self.add(points[k * sides : (k + 1) * sides], [tuple(range(sides))], color, kind=kind)

    def turned(self, at, profile, color, sides=24, smooth=True, kind="solid", squash=1.0):
        """A thing turned on a lathe: `profile` are (radius, height) from its foot up, its axis standing at `at`."""
        x, y, z = at
        turns = [math.tau * i / sides for i in range(sides)]
        points = [(x + r * math.cos(a), y + r * math.sin(a) * squash, z + h) for r, h in profile for a in turns]
        closed = [k for k in (0, len(profile) - 1) if profile[k][0] > 0.02]
        self._skin(points, len(profile), sides, color, smooth, kind, closed)

    def turned_out(self, at, profile, color, sides=16):
        """A thing turned on a lathe whose axis points out of the wall: `profile` are (radius, how far out)."""
        x, y, z = at
        turns = [math.tau * i / sides for i in range(sides)]
        points = [(x + r * math.cos(a), y - h, z + r * math.sin(a)) for r, h in profile for a in turns]
        self._skin(points, len(profile), sides, color, True, "solid", [len(profile) - 1])

    def tube(self, path, radius, color, sides=10, kind="solid"):
        """A round bar along points. `radius` is one, or one for each point."""
        path = [Vector(p) for p in path]
        radii = [radius] * len(path) if isinstance(radius, (int, float)) else radius
        points, last = [], Vector((0.31, 0.17, 0.93))
        for k, p in enumerate(path):
            way = (path[min(k + 1, len(path) - 1)] - path[max(k - 1, 0)]).normalized()
            side = last - way * last.dot(way)
            if side.length < 1e-3:
                side = Vector((0.9, 0.4, 0.1)) - way * way.dot(Vector((0.9, 0.4, 0.1)))
            last = side.normalized()
            other = way.cross(last)
            for i in range(sides):
                a = math.tau * i / sides
                points.append(p + (last * math.cos(a) + other * math.sin(a)) * radii[k])
        self._skin(points, len(path), sides, color, True, kind, (0, len(path) - 1))

    def ball(self, at, radii, color, turn=0.0, flat=0.0, kind="solid", around=20, down=12):
        """An egg, turned about its upright by `turn`, the lowest `flat` of its height pressed level."""
        points, faces = [], []
        for i in range(down + 1):
            a = math.pi * i / down
            for j in range(around):
                b = math.tau * j / around
                x, y = math.sin(a) * math.cos(b) * radii[0], math.sin(a) * math.sin(b) * radii[1]
                z = max(math.cos(a), -1.0 + flat) * radii[2]
                across = x * math.cos(turn) - y * math.sin(turn)
                points.append((at[0] + across, at[1] + x * math.sin(turn) + y * math.cos(turn), at[2] + z))
        for i in range(down):
            for j in range(around):
                k = (j + 1) % around
                faces.append((i * around + j, (i + 1) * around + j, (i + 1) * around + k, i * around + k))
        self.add(points, faces, color, True, kind)

    def sheet(self, across, along, shape, color, kind="cloth", thick=0.2):
        """Cloth: `shape(u, v)` gives the point for shares of its width and its length. `color` may be a function of
        the share of its width."""
        rows = [[shape(i / across, j / along) for i in range(across + 1)] for j in range(along + 1)]
        groups = {}
        for i in range(across):
            groups.setdefault(color((i + 0.5) / across) if callable(color) else color, []).append(i)
        for code, columns in groups.items():
            for a, b in _runs(columns):
                wide = b - a + 1
                points = [p for row in rows for p in row[a : b + 1]]
                faces = [
                    (j * wide + i, j * wide + i + 1, (j + 1) * wide + i + 1, (j + 1) * wide + i)
                    for j in range(along)
                    for i in range(b - a)
                ]
                self.add(points, faces, code, True, kind)
                self.add([(x, y + thick, z - thick) for x, y, z in points], faces, code, True, kind)


# ---------------------------------------------------------------------------------- the renders ---


class Renders:
    """The renders of one built scene on one canvas. `west` and `foot` are what shows at its left and lower edges, in
    pixels from the model's origin, and `size` its width and height in the game's pixels; `EDGE` is added to it all
    round. `street` is what stands before the house, seen in the glass alone."""

    def __init__(self, scene, street, west, foot, size, scratch):
        self.scene, self.west, self.foot, self.scratch = scene, west - EDGE, foot - EDGE, Path(scratch)
        self.size = (size[0] + 2 * EDGE, size[1] + 2 * EDGE)
        bpy.ops.wm.read_factory_settings(use_empty=True)
        self.objects = []
        for source, far in ((scene, False), (street, True)):
            for (thing, code, smooth, kind), (points, faces) in source.parts.items():
                mesh = bpy.data.meshes.new("part")
                mesh.from_pydata([tuple(p) for p in points], [], faces)
                if smooth:
                    mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
                made = bpy.data.objects.new("part", mesh)
                made.color, made.pass_index = (*linear(code), 1.0), thing
                made["kind"] = "far" if far else kind
                mesh.materials.append(None)
                bpy.context.scene.collection.objects.link(made)
                self.objects.append(made)
        self._camera()

    def _camera(self):
        scene, (width, height) = bpy.context.scene, self.size
        scene.render.engine = "CYCLES"
        scene.cycles.device, scene.cycles.seed = "CPU", 0
        scene.cycles.use_adaptive_sampling = False
        scene.render.resolution_percentage = 100
        scene.render.resolution_x, scene.render.resolution_y = width * FINE, height * FINE
        scene.render.image_settings.file_format = "OPEN_EXR"
        scene.render.image_settings.color_depth = "32"
        scene.render.film_transparent = True
        scene.view_settings.view_transform = "Standard"
        camera = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
        camera.data.type, camera.data.clip_end = "ORTHO", 6000.0
        above, back = Vector((0.0, S, C)), Vector((0.0, -C, S))
        middle = Vector((self.west + width / 2.0, 0.0, 0.0)) + above * (self.foot + height / 2.0)
        camera.location = middle + back * 2000.0
        camera.rotation_euler = Matrix((Vector((1.0, 0.0, 0.0)), above, back)).transposed().to_euler()
        camera.data.ortho_scale = float(max(width, height))
        scene.collection.objects.link(camera)
        scene.camera = camera
        scene.world = bpy.data.worlds.new("world")
        scene.world.use_nodes = True

    def _sky(self, strength):
        sky = next(n for n in bpy.context.scene.world.node_tree.nodes if n.type == "BACKGROUND")
        sky.inputs["Color"].default_value = (1, 1, 1, 1)
        sky.inputs["Strength"].default_value = strength

    def _dress(self, choose):
        """Gives every part the material `choose(kind)` names, or hides it where that is none."""
        for made in self.objects:
            stuff = choose(made["kind"])
            made.hide_render = stuff is None
            if stuff is not None:
                made.data.materials[0] = stuff

    def _shot(self, name, samples, smooth=False):
        scene = bpy.context.scene
        scene.cycles.samples = samples
        scene.cycles.use_denoising = smooth
        scene.cycles.pixel_filter_type = "BOX"
        scene.cycles.filter_width = 1.0 if smooth else 0.01  # else each ray goes through the middle of its fine pixel
        path = self.scratch / f"{name}.exr"
        scene.render.filepath = str(path)
        bpy.ops.render.render(write_still=True)
        picture = bpy.data.images.load(str(path))
        wide, high = picture.size
        pixels = np.empty(wide * high * 4, dtype=np.float32)
        picture.pixels.foreach_get(pixels)
        bpy.data.images.remove(picture)
        path.unlink()
        return pixels.reshape(high, wide, 4)[::-1].astype(np.float64)

    def plain(self, name):
        """What is seen with the panes away, one ray to a fine pixel: its "color", as "where" its thing and how far
        away it is, or the way it is "facing"."""
        stuff = _material(name)
        self._dress(lambda kind: None if kind in ("glass", "far") else stuff)
        self._sky(0.0)
        return self._shot(name, 1)

    def panes(self):
        """Where a pane is what is seen first, and what it mirrors there."""
        white, black, mirror, color = (_material(name) for name in ("white", "black", "mirror", "color"))
        self._dress(lambda kind: white if kind == "glass" else None if kind == "far" else black)
        self._sky(0.0)
        where = self._shot("panes", 1)[..., 0] > 0.5
        self._dress(lambda kind: mirror if kind == "glass" else color)
        for made in self.objects:
            made.visible_camera = made["kind"] != "far"
            made.visible_glossy = made["kind"] != "ground"  # in the glass the sidewalk is the street's, with its sun
        bpy.context.scene.cycles.max_bounces = 4
        return where, self._shot("mirror", 1)[..., :3]

    def light(self, name, samples):
        """The "day"'s light on everything, or the "lamps'", with three bounces. A level thing in the open has 1 of the
        day's."""
        scene, matte, glow = bpy.context.scene, _material("matte"), _material("white")
        named = {"cloth": _material("cloth"), "shade": _material("shade"), "glow": glow, "glass": None, "far": None}
        self._dress(lambda kind: named.get(kind, matte))
        for made in self.objects:
            if made["kind"] == "glow":  # the bulb is seen, and the light in it is what shines
                made.visible_shadow = made.visible_diffuse = False
        scene.cycles.max_bounces = scene.cycles.diffuse_bounces = 3
        scene.cycles.transmission_bounces = 4
        scene.cycles.sample_clamp_indirect = 4.0
        sources = []
        if name == "day":
            self._sky(SKY)
            data = bpy.data.lights.new("sun", "SUN")
            data.energy, data.angle = SUN, math.radians(4.0)
            sources.append((data, (0, 0, 0), LIGHT.to_track_quat("Z", "Y").to_euler()))
        else:
            self._sky(0.0)
            for at, power, size in self.scene.lamps:
                data = bpy.data.lights.new("lamp", "POINT")
                data.energy, data.shadow_soft_size = power * 20000.0, size
                sources.append((data, at, (0, 0, 0)))
        for data, at, turn in sources:
            made = bpy.data.objects.new(name, data)
            made.location, made.rotation_euler = at, turn
            scene.collection.objects.link(made)
        light = self._shot(name, samples, smooth=True)[..., :3].mean(axis=2)
        for data, _at, _turn in sources:
            bpy.data.lights.remove(data)
        return light / OPEN


def _material(name):
    """One material that dresses every part in turn; what a part is comes from its own color and number."""
    made = bpy.data.materials.get(name)
    if made:
        return made
    made = bpy.data.materials.new(name)
    made.use_nodes = True
    nodes, links = made.node_tree.nodes, made.node_tree.links
    nodes.clear()
    part = nodes.new("ShaderNodeObjectInfo")
    if name in ("color", "white", "black", "where", "facing"):
        shader = nodes.new("ShaderNodeEmission")
        if name == "color":
            links.new(part.outputs["Color"], shader.inputs["Color"])
        elif name == "where":
            join, away = nodes.new("ShaderNodeCombineColor"), nodes.new("ShaderNodeCameraData")
            links.new(part.outputs["Object Index"], join.inputs[0])
            links.new(away.outputs["View Z Depth"], join.inputs[1])
            links.new(join.outputs[0], shader.inputs["Color"])
        elif name == "facing":
            face, half = nodes.new("ShaderNodeNewGeometry"), nodes.new("ShaderNodeVectorMath")
            half.operation = "MULTIPLY_ADD"
            half.inputs[1].default_value = half.inputs[2].default_value = (0.5, 0.5, 0.5)
            links.new(face.outputs["Normal"], half.inputs[0])
            links.new(half.outputs["Vector"], shader.inputs["Color"])
        else:
            shader.inputs["Color"].default_value = (1, 1, 1, 1) if name == "white" else (0, 0, 0, 1)
    elif name == "mirror":
        shader = nodes.new("ShaderNodeBsdfAnisotropic")
        shader.inputs["Color"].default_value = (1, 1, 1, 1)
        shader.inputs["Roughness"].default_value = 0.0
    else:
        shader = nodes.new("ShaderNodeBsdfDiffuse")
        shader.inputs["Color"].default_value = (GRAY, GRAY, GRAY, 1)
        if name in ("cloth", "shade"):  # what lets some of the light behind it through
            through, mixed = nodes.new("ShaderNodeBsdfTranslucent"), nodes.new("ShaderNodeMixShader")
            through.inputs["Color"].default_value = (GRAY, GRAY, GRAY, 1)
            mixed.inputs[0].default_value = 0.3 if name == "cloth" else 0.6
            links.new(shader.outputs[0], mixed.inputs[1])
            links.new(through.outputs[0], mixed.inputs[2])
            shader = mixed
    links.new(shader.outputs[0], nodes.new("ShaderNodeOutputMaterial").inputs["Surface"])
    return made


# ---------------------------------------------------------------------------------- the picture ---


def stepped(level):
    made = np.zeros_like(level)
    for reach, share in STEPS:
        made = np.where(level >= reach, share, made)
    return made


def shifted(pixels, dy, dx, empty):
    """The pixels moved down by `dy` and right by `dx`. What leaves at one edge is gone, and `empty` comes in."""
    made, (high, wide) = np.full_like(pixels, empty), pixels.shape[:2]
    kept = pixels[max(-dy, 0) : high - max(dy, 0), max(-dx, 0) : wide - max(dx, 0)]
    made[max(dy, 0) : high + min(dy, 0), max(dx, 0) : wide + min(dx, 0)] = kept
    return made


def softened(light, things, facing, reach=6, step=2):
    """The light with the last of its grain gone: the mean of the fine pixels around each that show the same thing and
    face the same way."""
    things = things.astype(int)
    total, count = light.copy(), np.ones_like(light)
    for dy, dx in itertools.product(range(-reach, reach + 1, step), repeat=2):
        if (dy or dx) and dy * dy + dx * dx <= reach * reach:
            same = shifted(things, dy, dx, -1) == things
            same &= (shifted(facing, dy, dx, 0.0) * facing).sum(axis=2) > 0.97
            total += np.where(same, shifted(light, dy, dx, 0.0), 0.0)
            count += same
    return total / count


def grown(where, wide):
    """A line `wide` fine pixels wide where `where` has one of one."""
    reach = wide / 2.0
    made = where.copy()
    for dy, dx in itertools.product(range(-math.ceil(reach), math.ceil(reach) + 1), repeat=2):
        if 0 < dx * dx + dy * dy <= reach * reach:
            made |= shifted(where, dy, dx, False)
    return made


def outlines(things, far, widths):
    """Where the lines round things run: a thing's `line` where it stands clear of what is behind it, the thinner
    `seam` of the two where they touch."""
    line, seam = (np.array([widths[n][k] for n in range(len(widths))], dtype=float) for k in (0, 1))
    need = np.zeros(things.shape)
    for axis in (0, 1):
        other, beyond = np.roll(things, -1, axis), np.roll(far, -1, axis)
        apart = np.abs(far - beyond)
        near = np.where(far <= beyond, things, other)
        edge = np.where(apart > 0.7, line[near], np.minimum(seam[things], seam[other]))
        edge = np.where((things != other) | (apart > 3.0), edge, 0.0)
        edge[(slice(-1, None), slice(None)) if axis == 0 else (slice(None), slice(-1, None))] = 0.0
        need = np.maximum(need, edge)
    made = np.zeros(things.shape, dtype=bool)
    for wide in np.unique(need[need > 0]):
        made |= grown(need == wide, wide)
    return made


class Picture:
    """The finished picture in fine pixels, and what of it the game would get."""

    HOUSE_SHADE = 0.78  # the game lays the house's own shadow over the sidewalk before it, black at 0.22
    LAMPS_OUTSIDE = 0.1  # what the lamps count outside the rooms by day

    def __init__(self, renders, samples=96):
        color, where = renders.plain("color"), renders.plain("where")
        solid = color[..., 3] > 0.5
        things = np.where(solid, np.rint(where[..., 0]), 0).astype(int)
        far = np.where(solid, where[..., 1], 9000.0)
        facing = renders.plain("facing")[..., :3] * 2.0 - 1.0
        self.day, self.lamps = (softened(renders.light(name, samples), things, facing) for name in ("day", "lamps"))
        panes, mirrored = renders.panes()
        self.ground = np.isin(things, renders.scene.things("ground")) & solid
        self.lamps = np.where(panes, self.lamps, self.lamps * self.LAMPS_OUTSIDE)
        own, light = seen(color[..., :3]), self.day + self.lamps
        warmth = np.round(np.clip(self.lamps / np.maximum(light, 1e-6) * 1.15, 0, 1) * 3) / 3
        cool = np.round(np.clip(1.0 - self.day / 0.45, 0, 1) * 2) / 2 * (1 - warmth)
        tint = 1.0 + (WARM - 1.0) * warmth[..., None] + (COOL - 1.0) * cool[..., None]
        made = own * stepped(light)[..., None] * tint
        # The sidewalk lies in the house's shade, darker yet where a thing on the house stands over it.
        under = np.where(self.day > 0.62, self.HOUSE_SHADE, self.HOUSE_SHADE * 0.86)
        made = np.where(self.ground[..., None], own * under[..., None], made)
        glow = np.isin(things, renders.scene.things("glow")) & solid
        made = np.where(glow[..., None], own, made)
        made = np.where(outlines(things, far, renders.scene.lines)[..., None], made * 0.30 + rgb(INK) * 0.42, made)
        # A pane dims what is behind it a little, and over it lies what it mirrors, stronger the brighter that is.
        mirrored = seen(mirrored)
        bright = mirrored.mean(axis=2)
        strength = np.select([bright > 0.58, bright > 0.40, bright > 0.2], [0.27, 0.14, 0.08], 0.03)[..., None]
        sheen = mirrored * 0.6 + rgb("b9cdd6") * 0.4
        behind = made * np.array([0.93, 0.98, 0.98])
        made = np.where(panes[..., None], behind * (1 - strength) + sheen * strength, made)
        inner = (slice(EDGE * FINE, -EDGE * FINE),) * 2
        self.fine = np.dstack([np.clip(made, 0, 1), solid.astype(float)])[inner]
        self.ground = self.ground[inner]

    def part(self):
        """The front alone, without the sidewalk before it."""
        made = self.fine.copy()
        made[..., 3] = np.where(self.ground, 0.0, made[..., 3])
        return made


def smaller(fine):
    """The picture at the game's size: the mean of each block of fine pixels, its colors weighted by alpha."""
    height, width = fine.shape[0] // FINE, fine.shape[1] // FINE
    blocks = fine.reshape(height, FINE, width, FINE, 4)
    alpha = blocks[..., 3:4]
    total = alpha.sum(axis=(1, 3))
    color = (blocks[..., :3] * alpha).sum(axis=(1, 3)) / np.maximum(total, 1e-9)
    return np.dstack([color, total[..., 0] / (FINE * FINE)])


def save(pixels, path):
    out = np.clip(np.rint(pixels * 255.0), 0, 255) / 255.0
    height, width = out.shape[:2]
    picture = bpy.data.images.new("out", width, height, alpha=True)
    picture.alpha_mode = "STRAIGHT"
    picture.colorspace_settings.name = "sRGB"
    picture.pixels.foreach_set(out[::-1].astype(np.float32).ravel())
    picture.filepath_raw, picture.file_format = str(path), "PNG"
    picture.save()
    bpy.data.images.remove(picture)
