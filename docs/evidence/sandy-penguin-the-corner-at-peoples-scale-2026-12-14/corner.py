"""Models the parts of one street corner at people's scale and renders each to the game's size.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python-exit-code 1 --python corner.py -- --out DIR [--only NAME ...]

One unit of the model is one pixel across the picture and 4 cm. The camera looks down 40 degrees with no vanishing
point, as it does on the vehicles, so a height shows at 0.766 of its units and the ground's depth at 0.643. The colors
are flat steps of one color by how a face meets the light, as the vehicles' are, and a round thing that stands alone has
the vehicles' dark line round it.

Of a front, these are solid, with a depth of their own: the bricks, the sills and the stones round doors and windows,
the frames, a shop's wooden front with its posts, its awning, and the shallow room behind its window with the goods on
their steps. That window has no pane. These are flat: the glass of every door, the shops' and the houses', and of every
other window is one color with nothing behind it, its shine is a stripe laid on it, a lit window or a light over a door
is a lighter color, and a shop's sign is a plain board with a strip of color on each side of one ball.

Each part is a picture of its own on a transparent ground, and `sheet.py` beside this file puts them together.
`parts.json` has, for each, its canvas and where on it the ground point of the part is. A shadow is a picture of its
own: how much of each pixel is shaded, in black.
"""

import argparse
import itertools
import json
import math
import random
import sys
from pathlib import Path

import bpy
import numpy as np
from mathutils import Matrix, Vector

PITCH = math.radians(40.0)
S, C = math.sin(PITCH), math.cos(PITCH)
LIGHT = Vector((0.0, -0.45, 0.89)).normalized()  # the vehicles' shading light
TONES = [(-1.0, 0.62), (0.10, 0.74), (0.40, 0.84), (0.72, 1.0)]
FALL = 0.5  # a shadow falls half the height to the west, and as far south on the map
FINE = 8  # the render is so many times finer than the picture
OUTLINE = 0.8  # the vehicles' line round the whole, in pixels of the picture
LINE, LINE_INSIDE = "20140f", "3b2d32"

# Sizes in pixels of the picture.
FLOOR, BAY = 64, 64
DOOR_WIDE, DOOR_HIGH, LEAF = 32, 54, 48
WINDOW_WIDE, WINDOW_HIGH, SILL = 26, 33, 20
PARAPET, PARAPET_DEEP = 4, 3
YARD_WALL = 32
# The tower, in units: the top of its tank is 4.9 m up and the tank 54 across. Four hoops hold it, with three sections
# between them.
TOWER_TOP, TOWER_ROUND = 122.5, 27.0
TOWER_HOOPS = tuple(46 + 74.5 * up for up in (0.06, 0.30, 0.56, 0.82))
# The same tower with one of those sections taken out, and what stood over it let down by its height.
SHORT_TOP, SHORT_HOOPS = 103.1, (50.5, 68.3, 87.7)

COLORS = {
    "brick": "a27a62",
    "brick light": "ab846c",
    "brick dark": "966f58",
    "mortar": "8f6a55",
    "ocher": "b09a7c",
    "ocher light": "b8a386",
    "ocher dark": "a58f71",
    "ocher mortar": "9c876b",
    "stone": "b9ac96",
    "stone dark": "a09380",
    "step": "b3a48d",
    "plinth": "87796b",
    "rust": "8c5646",
    "rust light": "965f4e",
    "rust dark": "7f4c3e",
    "rust mortar": "77493d",
    "pale": "b3a791",
    "pale light": "bbb09b",
    "pale dark": "a89c86",
    "pale mortar": "9d917c",
    "ash": "8d8680",
    "ash light": "96908a",
    "ash dark": "827b75",
    "ash mortar": "77716c",
    "path": "a59680",
    "path light": "ab9d87",
    "path joint": "8e806c",
    "path shade": "817564",
    "grass shade": "59643e",
    "flower": "b86a5c",
    "flower light": "cfb252",
    "metal": "8b9094",
    "metal dark": "74797d",
    "pot": "a5624a",
    "roof": "9f8069",
    "roof seam": "8f725d",
    "roof2": "837a75",
    "roof2 seam": "776f6a",
    "roof3": "8d7d6c",
    "roof3 seam": "7f7061",
    "line": LINE_INSIDE,
    "dark": "2a2630",
    "glass": "39434f",
    "glass shine": "556372",
    "lit": "dcb269",
    "lit low": "c49652",
    "sash": "8f867a",
    "her door": "7d4a3a",
    "her door panel": "693b2e",
    "door": "45604f",
    "door panel": "38503f",
    "brass": "d0a44c",
    "shop green": "4f6b4c",
    "shop green dark": "3e563c",
    "shop red": "7c4238",
    "shop red dark": "643329",
    "awning green": "57795a",
    "awning red": "9c4a3e",
    "awning cream": "cfc3a7",
    "inside": "4e4136",
    "inside warm": "8a6a42",
    "shelf": "8b6c4b",
    "apple": "b24a3c",
    "orange": "c98440",
    "lemon": "cfb252",
    "pear": "7f9a51",
    "loaf": "b9803f",
    "loaf light": "cc9a58",
    "slab": "968774",
    "slab light": "9a8b78",
    "slab dark": "918270",
    "slab joint": "817361",
    "curb": "b9a98f",
    "curb joint": "95866f",
    "curb face": "8d7f6a",
    "road": "4a474c",
    "road fleck": "504d52",
    "yellow": "cfac5c",
    "paint": "cdbf9f",
    "paint worn": "bcae90",
    "stoop": "a58a6c",
    "stoop light": "ac9173",
    "stoop joint": "8b7258",
    "earth": "6f6550",
    "grass": "72804f",
    "grass light": "7b8956",
    "hedge": "62794a",
    "hedge dark": "536a40",
    "soil": "6b513c",
    "soil dark": "5d4633",
    "leaf": "7c9450",
    "leaf light": "8aa05a",
    "leaf dark": "667e45",
    "bark": "7e5c42",
    "wood": "94663f",
    "wood light": "9f7149",
    "wood dark": "865b38",
    "hoop": "4b4348",
    "zinc": "8f9498",
    "zinc dark": "7d8286",
    "leg": "6f5038",
    "footing": "a89c8a",
}


# ---------------------------------------------------------------- colors and the model ---


def linear(code):
    channels = [int(code[i : i + 2], 16) / 255.0 for i in (0, 2, 4)]
    return (*(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in channels), 1.0)


def toned(code, share):
    return "".join(f"{round(int(code[i : i + 2], 16) * share):02x}" for i in (0, 2, 4))


def material(name, code, flat):
    """A color that gives off itself: alone when `flat`, else in four steps by how squarely a face meets the light."""
    made = bpy.data.materials.new(name)
    if made.node_tree is None:
        made.use_nodes = True
    nodes, links = made.node_tree.nodes, made.node_tree.links
    nodes.clear()
    out, glow = nodes.new("ShaderNodeOutputMaterial"), nodes.new("ShaderNodeEmission")
    links.new(glow.outputs[0], out.inputs["Surface"])
    if flat:
        glow.inputs["Color"].default_value = linear(code)
        return made
    geometry, facing = nodes.new("ShaderNodeNewGeometry"), nodes.new("ShaderNodeVectorMath")
    facing.operation = "DOT_PRODUCT"
    facing.inputs[1].default_value = LIGHT
    links.new(geometry.outputs["Normal"], facing.inputs[0])
    remap = nodes.new("ShaderNodeMapRange")
    remap.inputs["From Min"].default_value, remap.inputs["From Max"].default_value = -1.0, 1.0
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


class Model:
    """What stands in one part, gathered by color. `face` is the depth of the front wall's outside, in units.

    `box()` and the round things take units. `front()`, `inside()` and `pane()` take pixels of the picture, counted from
    the foot of the wall up, and work out the heights and depths that show there.
    """

    def __init__(self):
        self.parts, self.face = {}, 0.0

    def mesh(self, points, faces, color, flat=False, smooth=False):
        vertices, sides = self.parts.setdefault((color, flat, smooth), ([], []))
        first = len(vertices)
        vertices.extend(tuple(p) for p in points)
        sides.extend(tuple(first + i for i in face) for face in faces)

    def box(self, low, high, color, flat=False):
        (x0, y0, z0), (x1, y1, z1) = low, high
        points = [(x, y, z) for z in (z0, z1) for x, y in ((x0, y0), (x1, y0), (x1, y1), (x0, y1))]
        self.mesh(
            points, [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], color, flat
        )

    def ground(self, x0, x1, low, high, color, up=0.0, flat=True):
        """A level piece: `low` and `high` are rows of the picture over the ground's origin."""
        self.box((x0, low / S, -1.0), (x1, high / S, up), color, flat)

    def front(self, x0, x1, low, high, out, color, flat=False):
        """A piece on the wall that stands `out` pixels out of it and shows from the row `low` to the row `high`: its
        top face takes `out` rows of that. A piece on the ground has a `low` of minus `out`."""
        self.box((x0, self.face - out / S, max(0.0, (low + out) / C)), (x1, self.face, high / C), color, flat)

    def inside(self, x0, x1, low, high, deep, color, flat=False):
        """A piece behind the wall's outside, its face `deep` pixels in, that shows from `low` to `high`."""
        y = self.face + deep / S
        self.box((x0, y, (low - deep) / C), (x1, y + 1.0, (high - deep) / C), color, flat)

    def pane(self, corners, deep, color):
        """A flat many-cornered piece `deep` pixels in (or out, below 0): corners as x and the row they show at."""
        y = self.face + deep / S
        points = [(x, y, (row - deep) / C) for x, row in corners]
        self.mesh(points, [tuple(range(len(points)))], color, True)

    def prism(self, low_ring, high_ring, color, flat=False, smooth=False):
        """A closed skin between two rings of as many points."""
        n = len(low_ring)
        faces = [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
        self.mesh([*low_ring, *high_ring], [*faces, tuple(range(n))[::-1], tuple(range(n, 2 * n))], color, flat, smooth)

    def drum(self, middle, r0, r1, z0, z1, color, flat=False, sides=48):
        x, y = middle
        rings = [
            [(x + r * math.cos(math.tau * i / sides), y + r * math.sin(math.tau * i / sides), z) for i in range(sides)]
            for r, z in ((r0, z0), (max(r1, 0.01), z1))
        ]
        self.prism(*rings, color, flat)

    def ball(self, middle, radii, color, flat=False):
        around, down = 14, 8
        points, faces = [], []
        for i in range(down + 1):
            a = math.pi * i / down
            for j in range(around):
                b = math.tau * j / around
                way = (math.sin(a) * math.cos(b), math.sin(a) * math.sin(b), math.cos(a))
                points.append(tuple(m + r * w for m, r, w in zip(middle, radii, way, strict=True)))
        for i in range(down):
            for j in range(around):
                k = (j + 1) % around
                faces.append((i * around + j, (i + 1) * around + j, (i + 1) * around + k, i * around + k))
        self.mesh(points, faces, color, flat, True)

    def stick(self, a, b, half, color, flat=False):
        """A square bar from one point to another."""
        a, b = Vector(a), Vector(b)
        way = (b - a).normalized()
        side = way.cross(Vector((0.0, 0.0, 1.0)))
        side = side.normalized() if side.length > 1e-6 else Vector((1.0, 0.0, 0.0))
        other = side.cross(way).normalized()
        rings = [
            [p + side * i * half + other * j * half for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for p in (a, b)
        ]
        self.prism(*rings, color, flat)

    def pressed(self, floor=0.0):
        """Everything here pressed flat along the shadows' light onto the level `floor`, in white."""
        made = Model()
        for (_color, _flat, smooth), (points, faces) in self.parts.items():
            lower = []
            for x, y, z in points:
                fall = FALL * max(z - floor, 0.0)
                lower.append((x - fall, y - fall / S, floor))
            made.mesh(lower, faces, "white", True, smooth)
        return made

    def built(self):
        """Puts the model into the scene."""
        bpy.ops.wm.read_factory_settings(use_empty=True)
        for (color, flat, smooth), (points, faces) in self.parts.items():
            mesh = bpy.data.meshes.new(color)
            mesh.from_pydata(points, [], faces)
            if smooth:
                mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
            # A box's faces may look inward; the light is asked from the side the camera sees.
            mesh.materials.append(material(color, COLORS.get(color, "ffffff"), flat))
            made = bpy.data.objects.new(color, mesh)
            bpy.context.scene.collection.objects.link(made)


# ---------------------------------------------------------------- the camera ---


def render(model, canvas, anchor, path, outlined=False):
    """Renders the model so that its origin is at `anchor` on a canvas in the game's pixels, the rows from the top."""
    model.built()
    (width, height), scene = canvas, bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device, scene.cycles.samples, scene.cycles.seed = "CPU", 1, 0
    scene.cycles.use_denoising, scene.cycles.max_bounces = False, 0
    scene.cycles.pixel_filter_type = "BOX"
    scene.cycles.filter_width = 0.01  # each ray in the middle of its fine pixel
    scene.render.film_transparent = True
    scene.render.dither_intensity = 0.0
    scene.render.resolution_percentage = 100
    scene.render.resolution_x, scene.render.resolution_y = width * FINE, height * FINE
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.view_settings.view_transform, scene.view_settings.look = "Standard", "None"
    camera = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    camera.data.type, camera.data.clip_end = "ORTHO", 6000.0
    up, back = Vector((0.0, S, C)), Vector((0.0, -C, S))
    middle = Vector((width / 2.0 - anchor[0], 0.0, 0.0)) + up * (anchor[1] - height / 2.0)
    camera.location = middle + back * 3000.0
    camera.rotation_euler = Matrix((Vector((1.0, 0.0, 0.0)), up, back)).transposed().to_euler()
    camera.data.ortho_scale = float(max(width, height))
    scene.collection.objects.link(camera)
    scene.camera = camera
    raw = path.with_name("_fine.png")
    scene.render.filepath = str(raw)
    bpy.ops.render.render(write_still=True)
    picture = bpy.data.images.load(str(raw))
    picture.alpha_mode = "STRAIGHT"
    pixels = np.empty(width * height * FINE * FINE * 4, dtype=np.float32)
    picture.pixels.foreach_get(pixels)
    bpy.data.images.remove(picture)
    raw.unlink()
    fine = pixels.reshape(height * FINE, width * FINE, 4)[::-1].astype(np.float64)
    if outlined:
        fine = lined(fine)
    save(smaller(fine), path)


def lined(fine):
    """The vehicles' line round the whole: the picture's own silhouette grown by the line's width."""
    solid = fine[..., 3] > 0.5
    reach = OUTLINE * FINE
    grown = solid.copy()
    for dy in range(-math.ceil(reach), math.ceil(reach) + 1):
        for dx in range(-math.ceil(reach), math.ceil(reach) + 1):
            if dx * dx + dy * dy <= reach * reach:
                grown |= np.roll(solid, (dy, dx), (0, 1))
    made = fine.copy()
    made[grown & ~solid] = (*(int(LINE[i : i + 2], 16) / 255.0 for i in (0, 2, 4)), 1.0)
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


# ---------------------------------------------------------------- a front ---


class Front:
    """A house's front and roof on a lot `wide` by `deep` pixels, its wall `floors` floors high."""

    def __init__(self, wide, floors, deep, brick, roof, seed):
        self.wide, self.floors, self.high, self.deep = wide, floors, floors * FLOOR, deep
        self.brick, self.roof = brick, roof
        self.model, self.holes, self.chance = Model(), [], random.Random(seed)

    def hole(self, x0, x1, low, high):
        self.holes.append((x0, x1, low, high))

    def line(self, x0, x1, low, high, deep=None):
        """A dark line of the drawing, one pixel of gap or shade between two pieces."""
        if deep is None:
            self.model.front(x0, x1, low, high, 0.02, "line", True)
        else:
            self.model.inside(x0, x1, low, high, deep, "line", True)

    def wall(self):
        """The wall of bricks with its holes cut, the dark house behind it and the roof with its parapet."""
        model, thick = self.model, 5.0
        xs = sorted({0, self.wide, *(v for hole in self.holes for v in hole[:2])})
        rows = sorted({0, self.high, *(v for hole in self.holes for v in hole[2:])})
        for x0, x1 in itertools.pairwise(xs):
            for low, high in itertools.pairwise(rows):
                if not self.open(x0, x1, low, high):
                    model.box((x0, 0.15, low / C), (x1, thick, high / C), self.brick["mortar"])
        step = 3
        for low in range(0, self.high, step):
            x = -(self.chance.randrange(6)) if low % 2 else -3 - self.chance.randrange(3)
            while x < self.wide:
                long = 7
                a, b = max(x, 0), min(x + long - 0.75, self.wide)
                roll = self.chance.random()
                tone = "light" if roll < 0.10 else "dark" if roll < 0.24 else "wall"
                if b > a and not self.open(a, b, low, low + step):
                    model.box((a, 0.0, low / C), (b, 0.2, (low + step - 0.6) / C), self.brick[tone])
                x += long
        if self.roof and self.high:  # the line at either end of the front
            for x in (0, self.wide - 1):
                model.front(x, x + 1, 0, self.high, 0.4, "line", True)
        depth = (self.deep - self.high - PARAPET) / S
        model.box((0, thick + 14.0, 0), (self.wide, thick + 14.2, self.high / C), "dark", True)
        if self.deep > self.high:
            self.top(depth)

    def open(self, x0, x1, low, high):
        return any(a < x1 and b > x0 and c < high and d > low for a, b, c, d in self.holes)

    def top(self, depth):
        model, up, cap = self.model, self.high / C, (self.high + PARAPET) / C
        deep = PARAPET_DEEP / S
        fill, seam = self.roof
        model.box((0, 0, up - 1), (self.wide, depth, up), fill, True)
        for x in range(48, self.wide, 48):
            model.box((x - 0.5, 0, up), (x + 0.5, depth, up + 0.05), seam, True)
        rows = round(depth * S)
        for _ in range(rows * self.wide // 2400):
            x, y = self.chance.randrange(6, self.wide - 10), self.chance.randrange(5, max(6, rows - 8))
            model.box((x, y / S, up), (x + self.chance.choice((1, 2, 3)), (y + 1) / S, up + 0.1), seam, True)
        rim = (
            (0, 0, self.wide, deep),
            (0, depth - deep, self.wide, depth),
            (0, 0, 3, depth),
            (self.wide - 3, 0, self.wide, depth),
        )
        for x0, y0, x1, y1 in rim:
            model.box((x0, y0, up - 1), (x1, y1, cap), "stone")
        # The line round the whole roof, and the one at the inner side of the parapet.
        for x0, x1 in ((0, 1), (self.wide - 1, self.wide)):
            model.box((x0, 0, up), (x1, depth, cap + 0.02), "line", True)
        model.box((0, depth - 1.0 / S, up), (self.wide, depth, cap + 0.02), "line", True)
        model.box((3, deep, up), (4, depth - deep, cap + 0.02), "line", True)
        model.box((self.wide - 4, deep, up), (self.wide - 3, depth - deep, cap + 0.02), "line", True)
        model.box((3, deep, cap - 0.5), (self.wide - 3, deep + 1.0 / S, cap + 0.02), "line", True)

    # ------------------------------------------------ the pieces of it ---

    def window(self, middle, floor, lit=False, blind=0, tall=False):
        """A sash window, its sill 20 over the floor."""
        low = floor * FLOOR + SILL
        high, x0, x1 = low + WINDOW_HIGH, middle - WINDOW_WIDE // 2, middle + WINDOW_WIDE // 2
        self.hole(x0, x1, low, high)
        model, deep = self.model, 2
        model.box((x0, 0.2, low / C - 1), (x1, 6, low / C + 0.2), "stone dark")  # the ledge, over the brick
        model.inside(x0, x1, low, high, deep, "line", True)
        glass, shine = ("lit", "lit low") if lit else ("glass", "glass shine")
        half = low + 3 + (WINDOW_HIGH - 4) // 2
        for a, b in ((x0 + 2, middle - 0.5), (middle + 0.5, x1 - 2)):
            model.inside(a, b, low + 3, half - 1, deep - 0.2, glass, True)
            model.inside(a, b, half + 1, high - 1, deep - 0.2, glass, True)
            if lit:
                model.inside(a, b, low + 3, low + 8, deep - 0.3, shine, True)
            else:
                model.pane(
                    [(a + 2, low + 3), (a + 5, low + 3), (b - 1, half - 2), (b - 4, half - 2)], deep - 0.3, shine
                )
                model.pane(
                    [(a + 1, half + 2), (a + 4, half + 2), (b - 1, high - 2), (b - 4, high - 2)], deep - 0.3, shine
                )
        if blind:
            model.inside(x0 + 2, x1 - 2, high - blind, high - 1, deep - 0.4, "awning cream", True)
            self.model.inside(x0 + 2, x1 - 2, high - blind - 1, high - blind, deep - 0.4, "line", True)
        for a, b, c, d in (
            (x0 + 1, x0 + 2, low + 2, high),
            (x1 - 2, x1 - 1, low + 2, high),
            (x0 + 1, x1 - 1, high - 1, high),
            (x0 + 1, x1 - 1, low + 2, low + 3),
            (x0 + 1, x1 - 1, half - 1, half + 1),
        ):
            model.inside(a, b, c, d, deep - 0.5, "sash")
        # The stone round it: a lintel over it and a sill under it, each with its shade.
        model.front(x0 - 3, x1 + 3, high, high + 5, 1, "stone")
        self.line(x0 - 3, x1 + 3, high + 5, high + 6)
        model.front(x0 - 3, x1 + 3, low - 4, low, 2, "stone")
        self.line(x0 - 3, x1 + 3, low - 5, low - 4)
        if tall:
            model.front(middle - 3, middle + 3, high - 1, high + 6, 2, "stone")

    def leaf_door(self, middle, color, panel, stone=True):
        """The house's door: an opening 32 by 54, two leaves whose head is at 48, a bar and a light over them."""
        x0, x1, deep = middle - DOOR_WIDE // 2, middle + DOOR_WIDE // 2, 3
        self.hole(x0, x1, 0, DOOR_HIGH)
        model = self.model
        model.box((x0, -0.1, 0), (x1, 8, 0.3), "step")
        model.inside(x0, x1, deep, DOOR_HIGH, deep, "line", True)
        for a, b, hand in ((x0 + 1, middle - 0.5, middle - 3), (middle + 0.5, x1 - 1, middle + 2)):
            model.inside(a, b, deep, LEAF - 1, deep - 0.3, color)
            model.inside(a + 2.5, b - 2.5, 22, LEAF - 4, deep - 0.4, "line", True)
            model.inside(a + 3.5, b - 3.5, 23, LEAF - 5, deep - 0.5, "glass", True)
            model.pane([(a + 4, 27), (a + 6, 27), (b - 4, 38), (b - 4, 42), (b - 5, 42)], deep - 0.6, "glass shine")
            model.inside(a + 2.5, b - 2.5, 7, 19, deep - 0.4, panel)
            model.inside(hand, hand + 1, 19, 26, deep - 0.8, "brass", True)
        model.inside(x0 + 1, x1 - 1, LEAF, LEAF + 1, deep - 1.2, "stone")
        model.inside(x0 + 2, x1 - 2, LEAF + 2, DOOR_HIGH - 1, deep - 0.5, "lit", True)
        for x in (middle - 5, middle + 4):
            model.inside(x, x + 1, LEAF + 1, DOOR_HIGH, deep - 0.7, "line", True)
        if stone:
            for a, b in ((x0 - 5, x0), (x1, x1 + 5)):
                model.front(a, b, -1, DOOR_HIGH, 1, "stone")
                model.front(a - 0.5, b + 0.5, -2, 6, 2, "stone")
            for a, b in ((x0 - 6, x0 - 5), (x1 + 5, x1 + 6)):
                self.line(a, b, 0, DOOR_HIGH)
            model.front(x0 - 6, x1 + 6, DOOR_HIGH, DOOR_HIGH + 5, 2, "stone")
            model.front(x0 - 8, x1 + 8, DOOR_HIGH + 4, DOOR_HIGH + 8, 3, "stone")
            self.line(x0 - 8, x1 + 8, DOOR_HIGH + 8, DOOR_HIGH + 9)

    def shop(self, x0, paint, panel, stripe, goods, doors_first=True):
        """A shop 128 wide: its door, its window with goods behind the glass, the band for its sign and an awning."""
        model, x1, deep = self.model, x0 + 2 * BAY, 3
        door = x0 + 8 if doors_first else x1 - 8 - DOOR_WIDE
        a, b = (door + DOOR_WIDE + 8, x1 - 8) if doors_first else (x0 + 8, door - 8)
        low, high = 13, DOOR_HIGH
        # The wooden front, cut for the door and the window.
        self.hole(x0 + 2, x1 - 2, 0, 63)
        pieces = [(x0 + 2, x1 - 2, DOOR_HIGH, 63), (a, b, 0, low)]
        edges = sorted((x0 + 2, x1 - 2, door, door + DOOR_WIDE, a, b))
        pieces += [(edges[i], edges[i + 1], 0, DOOR_HIGH) for i in (0, 2, 4)]
        for c, d, e, f in pieces:
            model.box((c, -0.5 / S, e / C), (d, 6, f / C), paint)
        # The door: a leaf of glass in a frame, a narrow light beside it and one over both.
        model.box((door, -0.1, 0), (door + DOOR_WIDE, 9, 0.3), "step")
        model.inside(door, door + DOOR_WIDE, deep, DOOR_HIGH, deep, "line", True)
        model.inside(door + 1, door + 22, deep, LEAF - 1, deep - 0.3, panel)
        model.inside(door + 4, door + 19, 16, LEAF - 4, deep - 0.5, "glass", True)
        model.pane(
            [(door + 5, 19), (door + 9, 19), (door + 18, 38), (door + 18, 42), (door + 16, 42)],
            deep - 0.6,
            "glass shine",
        )
        model.inside(door + 20, door + 21, 20, 29, deep - 0.9, "brass", True)
        model.inside(door + 23, door + 31, deep, LEAF - 1, deep - 0.3, panel)
        model.inside(door + 25, door + 29, 16, LEAF - 4, deep - 0.5, "glass", True)
        model.inside(door + 1, door + 31, LEAF, LEAF + 1, deep - 1.2, "stone")
        model.inside(door + 2, door + 30, LEAF + 2, DOOR_HIGH - 1, deep - 0.5, "glass shine", True)
        # The window: a room 12 deep, its goods on steps, and the frame that holds the glass.
        room = 14.0 / S
        model.box((a, 0, 0), (b, room, low / C), "shelf")
        model.box((a, room, 0), (b, room + 1, high / C), "inside", True)
        self.goods(a, b, low, goods)
        for x in (a, (a + b) // 2 - 1, b - 2):
            model.front(x, x + 2, low, high, 1, panel)
        model.front(a, b, low - 1, low + 2, 2, "stone")
        self.line(a, b, low - 2, low - 1)
        for c in range(a + 2, b - 12, 22):
            model.front(c, c + 20, 3, 9, 0.8, "line", True)
            model.front(c + 1, c + 19, 4, 8, 1, paint)
        for x in (x0 + 2, x1 - 6):  # a post at either end
            model.front(x, x + 4, -1, 63, 1, panel)
            model.front(x - 0.5, x + 4.5, -2, 4, 2, "stone")
        model.front(x0, x1, 61, 64, 2, "stone")
        # The band for a sign: a plain board with the picture of what it sells, and no word.
        model.front(x0 + 8, x1 - 8, DOOR_HIGH + 1, 61, 1, panel)
        self.sign((a + b) // 2, goods)
        self.awning(a - 3, b + 3, stripe)

    def sign(self, middle, goods):
        y = self.model.face - 2.0 / S
        for side in (-1, 1):
            self.model.box(
                (middle + side * 22 - 12, y, 58 / C), (middle + side * 22 + 12, y + 1, 59.4 / C), "awning cream", True
            )
        color = {"fruit": "apple", "bread": "loaf"}[goods]
        self.model.ball((middle, y - 0.5, 59.2 / C), (3.4, 1.6, 4.0), color)

    def goods(self, a, b, low, kind):
        model = self.model
        if kind == "fruit":
            for row, (deep, up) in enumerate(((3, 1), (8, 5), (13, 10))):
                y, z = deep / S, (low + up) / C
                model.box((a, y - 3.0, low / C), (b, y + 5, z), "shelf")
                colors = ("apple", "pear", "orange", "lemon", "pear", "apple")
                for n, x in enumerate(range(a + 5, b - 2, 5)):
                    color = colors[(n // 3 + row * 2) % len(colors)]
                    model.ball((x, y, z + 2.2), (2.6, 2.6, 2.6), color)
        else:
            for row, (deep, up) in enumerate(((3, 1), (9, 8))):
                y, z = deep / S, (low + up) / C
                model.box((a, y - 4.0, low / C), (b, y + 6, z), "shelf")
                for n, x in enumerate(range(a + 7, b - 4, 9)):
                    model.ball((x, y, z + 2.4), (4.0, 3.0, 2.9), ("loaf", "loaf light", "loaf")[(n + row) % 3])

    def awning(self, a, b, color):
        """Striped cloth on a frame over the window: from the wall under the sign out and down, with a hem."""
        model = self.model
        z0, z1, out = 54 / C, 47.5 / C, 9.5 / S
        n = round((b - a) / 6)
        for i in range(n):
            x0, x1 = a + (b - a) * i / n, a + (b - a) * (i + 1) / n
            shade = color if i % 2 == 0 else "awning cream"
            top = [(x0, 0, z0), (x1, 0, z0), (x1, -out, z1), (x0, -out, z1)]
            model.prism([(x, y, z - 0.8) for x, y, z in top], top, shade)
            model.box((x0, -out, z1 - 4.2), (x1, -out + 0.6, z1), shade)
            model.box((x0 + 0.8, -out, z1 - 5.4), (x1 - 0.8, -out + 0.6, z1 - 4.2), shade)
        model.box((a, -out - 0.05, z1 - 0.7), (b, -out, z1 + 0.3), "line", True)
        self.line(a, b, 54, 55)

    def band(self, row, high=3, out=1):
        """A course of stone along the whole front."""
        self.model.front(0, self.wide, row, row + high, out, "stone")
        self.line(0, self.wide, row - 1, row)

    def cornice(self):
        model, top = self.model, self.high
        model.front(0, self.wide, top - 3, top + PARAPET, 2, "stone")
        self.line(0, self.wide, top - 4, top - 3)

    def base(self, spans):
        for x0, x1 in spans:
            self.model.front(x0, x1, 0, 9, 0.3, "plinth")
            self.line(x0, x1, 9, 10)

    def pipe(self, x):
        """A rain pipe down the wall."""
        for x0, x1, color in ((x - 1, x + 2, "hoop"),):
            self.model.front(x0, x1, -2, self.high - 4, 2, color)
        for row in range(20, self.high - 10, FLOOR):
            self.model.front(x - 2, x + 3, row, row + 3, 2.5, "hoop")


BRICK = {"wall": "brick", "light": "brick light", "dark": "brick dark", "mortar": "mortar"}
RUST, PALE, ASH = (
    {"wall": name, "light": f"{name} light", "dark": f"{name} dark", "mortar": f"{name} mortar"}
    for name in ("rust", "pale", "ash")
)
OCHER = {"wall": "ocher", "light": "ocher light", "dark": "ocher dark", "mortar": "ocher mortar"}


# ---------------------------------------------------------------- the parts ---


def her_house(wide=384, floors=4, deep=320):
    """12 tiles by 10: four floors and two rows of roof, five bays from the door in its middle out."""
    house, middle = Front(wide, floors, deep, BRICK, ("roof", "roof seam"), 11), wide // 2
    bays = [middle + n * BAY for n in (-2, -1, 0, 1, 2)]
    lights = {(1, 1), (2, 3), (3, 0), (0, 4), (3, 3)}
    for floor in range(floors):
        for n, x in enumerate(bays):
            if floor or n != 2:
                house.window(x, floor, (floor, n) in lights, 9 if (floor * 2 + n) % 5 == 1 else 0, floor in (1, 2))
    house.leaf_door(middle, "her door", "her door panel")
    house.base([(0, middle - 21), (middle + 21, wide)])
    for floor in range(1, floors):
        house.band(floor * FLOOR - 1)
    house.cornice()
    house.pipe(12)
    house.pipe(wide - 13)
    house.wall()
    return house.model


def shops(wide=384, floors=3, deep=384, before=64, seed=5):
    """Two shops with the house's door between them: `before` is where the western one begins."""
    house = Front(wide, floors, deep, OCHER, ("roof2", "roof2 seam"), seed)
    door = before + 2 * BAY + BAY // 2
    house.shop(before, "shop red", "shop red dark", "awning red", "bread")
    house.shop(door + BAY // 2, "shop green", "shop green dark", "awning green", "fruit")
    house.leaf_door(door, "door", "door panel")
    blank = [(0, before), (door - 32, door - 21), (door + 21, door + 32), (before + 5 * BAY, wide)]
    middles = [x for x in range(door % BAY, wide, BAY) if BAY // 2 <= x <= wide - BAY // 2]
    for x in middles:
        if x < before or x > before + 5 * BAY:
            house.window(x, 0)
    house.base([(a, b) for a, b in blank if b > a])
    for floor in range(1, floors):
        for x in middles:
            n = round((x - door) / BAY)
            house.window(x, floor, (n * 3 + floor * 5) % 7 in (1, 4), 9 if (n + floor) % 4 == 0 else 0)
    for floor in range(1, floors):
        house.band(floor * FLOOR - 1 if floor > 1 else FLOOR, 3 if floor > 1 else 2)
    house.cornice()
    house.wall()
    return house.model


def corner_shop(wide, floors, deep, brick, roof, seed, door=0):
    """A narrow house with one shop and windows over it, and with a `door` its own entrance beside the shop."""
    house = Front(wide, floors, deep, brick, roof, seed)
    paint = ("shop green", "shop green dark", "awning green", "fruit") if door else (
        "shop red", "shop red dark", "awning red", "bread")  # fmt: skip
    house.shop(0, *paint)
    if door:
        house.leaf_door(door, "door", "door panel")
        house.base([(130, door - 21), (door + 21, wide)])
    storeys(house, range(1, floors), range(BAY // 2, wide, BAY))
    return house.model


def dwelling(wide, floors, deep, brick, roof, seed, door, color="door"):
    """A plain house: its door in one bay and a window in every other."""
    house = Front(wide, floors, deep, brick, roof, seed)
    bays = range(BAY // 2, wide, BAY)
    for n, x in enumerate(bays):
        if x != door:
            house.window(x, 0, n % 2 == 1)
    house.leaf_door(door, color, f"{color} panel")
    house.base([(0, door - 21), (door + 21, wide)])
    storeys(house, range(1, floors), bays)
    return house.model


def storeys(house, floors, bays):
    """The windows of the upper floors, the courses of stone between them, the cornice and the wall."""
    for floor in floors:
        for n, x in enumerate(bays):
            house.window(x, floor, (n * 2 + floor * 3 + house.deep // 64) % 5 == 0, 9 if (n + floor) % 3 == 0 else 0)
        house.band(floor * FLOOR - 1 if floor > 1 else FLOOR, 3 if floor > 1 else 2)
    house.cornice()
    house.wall()


def far_roof(wide, deep=64):
    """The first rows of the roof on the other side of the street."""
    house = Front(wide, 0, deep, BRICK, ("roof3", "roof3 seam"), 17)
    house.wall()
    return house.model


def yard_ground(wide=160):
    """The ground of a front yard, 160 by 64: grass with a path of earth along the house."""
    model = Model()
    model.ground(0, wide, 0, 64, "grass")
    chance = random.Random(3)
    for _ in range(90):
        x, y = chance.randrange(wide - 2), chance.randrange(30, 63)
        model.ground(x, x + chance.choice((1, 2)), y, y + 1, chance.choice(("grass light", "hedge")), 0.1)
    model.ground(0, wide, 58, 64, "earth", 0.15)
    return model


def yard_wall(wide=160):
    """The wall round a front yard: 32 high along the sidewalk, back to the house at both ends, and its hedge."""
    model, deep = Model(), 64 / S
    thick, cap, chance = 7.0, YARD_WALL / C, random.Random(8)
    for n, x in enumerate(range(13, wide - 10, 9)):
        lift = chance.uniform(-1.0, 1.0)
        model.ball((x, 30.0 / S, 12 + lift), (6.4, 6.0, 9.0 + lift), "hedge")
        model.ball((x + 4, 33.0 / S, 13 - lift), (5.0, 5.0, 8.0), "hedge dark" if n % 3 else "hedge")
    front = Front(wide, 1, 0, BRICK, None, 21)
    front.high = YARD_WALL - 5
    front.model = model
    front.wall()
    model.parts.pop(("dark", True, False))
    model.box((0, 0.2, 0), (wide, thick, (YARD_WALL - 4) / C), "mortar")
    for x0, x1 in ((0, thick), (wide - thick, wide)):
        model.box((x0, 0.2, 0), (x1, deep, (YARD_WALL - 4) / C), "brick")
    # The coping, and a post of stone at either end.
    model.box((0, -1.0 / S, (YARD_WALL - 5) / C), (wide, thick + 1, cap), "stone")
    for x0, x1 in ((0, thick + 1), (wide - thick - 1, wide)):
        model.box((x0, 0, (YARD_WALL - 5) / C), (x1, deep, cap), "stone")
    model.front(0, wide, YARD_WALL - 8, YARD_WALL - 7, 0.05, "line", True)
    model.front(0, wide, 0, 5, 0.04, "plinth")
    model.front(0, wide, 5, 6, 0.05, "line", True)
    model.box((thick + 1, thick + 1, cap - 0.4), (wide - thick - 1, thick + 1 + 1 / S, cap - 0.3), "line", True)
    for x in (thick + 1, wide - thick - 2):
        model.box((x, thick + 1, cap - 0.4), (x + 1, deep, cap - 0.3), "line", True)
    return model


def doorstep():
    """The two tiles by two before her door: warm flags and a flat stone at it."""
    model = Model()
    flags(model, 64, 64, 8, "stoop", 16, 0.0)
    # A flat stone before the door: a step would stand over the foot of the door and hide some of it.
    model.ground(9, 55, 51, 64, "stoop joint", 0.3)
    model.ground(10, 54, 52, 64, "stone", 0.5)
    model.ground(10, 54, 52, 53, "stone dark", 0.6)
    return model


def flags(model, wide, deep, seed, color="slab", size=16, up=0.0, shift=0):
    """Slabs 16 by 16 in a bond, every second row half a slab on, so that a tile of 32 repeats."""
    chance = random.Random(seed)
    tones = [
        [chance.choice(("", "", " light", " dark" if color == "slab" else " light")) for _ in range(2)]
        for _ in range(2)
    ]
    model.ground(0, wide, 0, deep, f"{color} joint", up)
    for row in range(deep // size):
        for n in range(-1, wide // size + 1):
            x = n * size + shift + (size // 2 if row % 2 else 0)
            a, b = max(0, x), min(wide, x + size - 1)
            if b > a:
                tone = tones[row % 2][n % 2]
                model.ground(a, b, row * size + 1, (row + 1) * size, color + tone, up + 0.2)


def paving():
    model = Model()
    flags(model, 32, 32, 4)
    return model


def curb(side):
    """A tile of the sidewalk with the curb on one side of it, the road just past that side 10 cm lower."""
    model = Model()
    flags(model, 32, 32, 4)
    if side == "s":
        model.ground(0, 32, 0, 5, "curb", 0.3)
        model.ground(0, 32, 0, 2, "curb face", 0.4)
        model.ground(0, 32, 5, 6, "slab joint", 0.4)
        model.ground(15, 16, 0, 5, "curb joint", 0.5)
    elif side == "n":
        model.ground(0, 32, 29, 32, "curb", 0.3)
        model.ground(0, 32, 28, 29, "slab joint", 0.4)
        model.ground(15, 16, 29, 32, "curb joint", 0.5)
    else:
        a, b, c = (29, 32, 28) if side == "e" else (0, 3, 3)
        model.ground(a, b, 0, 32, "curb", 0.3)
        model.ground(c, c + 1, 0, 32, "slab joint", 0.4)
        model.ground(a, b, 15, 16, "curb joint", 0.5)
    return model


def road(mark=""):
    model, chance = Model(), random.Random(2)
    model.ground(0, 32, 0, 32, "road")
    for _ in range(7):
        x, y = chance.randrange(1, 29), chance.randrange(1, 30)
        model.ground(x, x + 2, y, y + 1, "road fleck", 0.1)
    if mark in ("n", "s"):
        low = 30 if mark == "n" else 0
        model.ground(8, 24, low, low + 2, "yellow", 0.2)
    elif mark in ("e", "w"):
        x = 30 if mark == "e" else 0
        model.ground(x, x + 2, 8, 24, "yellow", 0.2)
    elif mark == "middle":  # a road three tiles wide has its line in the middle of one
        model.ground(14, 18, 8, 24, "yellow", 0.2)
    elif mark in ("across", "up"):
        for at in (4, 20):
            if mark == "across":  # over a street that runs across: its bars lie along the cars' way
                model.ground(0, 32, at, at + 8, "paint", 0.2)
            else:
                model.ground(at, at + 8, 0, 32, "paint", 0.2)
        for _ in range(9):
            x, y = chance.randrange(1, 29), chance.randrange(1, 30)
            on = (y if mark == "across" else x) % 16 in range(5, 11)
            if on:
                model.ground(x, x + 2, y, y + 1, "paint worn", 0.3)
    return model


def pit():
    """A square of earth with a rim of stone for a street tree, 28 by 22."""
    model = Model()
    model.ground(-14, 14, -11, 11, "slab joint", 0.3)
    model.ground(-13, 13, -10, 10, "curb", 0.5)
    model.ground(-11, 11, -8, 8, "line", 0.6)
    model.ground(-10, 10, -7.5, 7, "soil", 0.7)
    chance = random.Random(6)
    for _ in range(16):
        x, y = chance.randrange(-9, 8), chance.randrange(-7, 6)
        model.ground(x, x + 2, y, y + 1, "soil dark", 0.8)
    return model


def tree(seed=14):
    """A street tree newly planted: 72 pixels to its top, the trunk clear to 46, the crown 44 wide and 26 high."""
    model, chance = Model(), random.Random(seed)
    # The crown's outside, less the line round it, in units.
    wide, middle = 21.2, 57.7 / C
    high_px, deep = 12.2, 13.0
    high = math.sqrt(high_px**2 - (deep * S) ** 2) / C
    model.drum((0, 0), 2.1, 1.5, 0, middle - 4, "bark", sides=12)
    model.drum((0, 0), 3.2, 2.0, 0, 4, "bark", sides=12)
    for side, up in ((-1, 10), (1, 7), (-0.4, 4)):
        model.stick((0, 0, middle - high - 5), (side * 11, 0, middle - 8 + up), 0.9, "bark")
    clumps = [(0.0, 0.0, 0.0, 0.62)]
    for ring, count, at, size in ((0, 8, 0.70, 0.31), (1, 6, 0.46, 0.40)):
        for n in range(count):
            a = math.tau * (n + 0.37 * ring) / count + chance.uniform(-0.2, 0.2)
            up = -0.22 if ring == 0 else 0.42
            clumps.append(
                (at * math.cos(a), at * math.sin(a), up + chance.uniform(-0.12, 0.12), size * chance.uniform(0.9, 1.12))
            )
    for _ in range(70):  # small tufts over the clumps
        a, b = chance.uniform(0, math.tau), chance.uniform(-0.35, 1.0)
        out = math.sqrt(1 - b * b) * 0.86
        clumps.append((out * math.cos(a), out * math.sin(a), b * 0.8, 0.13))
    for n, (x, y, z, size) in enumerate(clumps):
        color = "leaf dark" if z < 0 else ("leaf light" if n % 3 == 0 else "leaf")
        model.ball(
            (x * wide, y * deep, middle + z * high), (size * wide, size * deep * 1.15, size * high * 1.25), color
        )
    return model


def tower(top=TOWER_TOP, hoops=TOWER_HOOPS):
    """The water tower, its foot's front 16 pixels south of its middle: a tank of staves with hoops on four legs."""
    model, half, legs = Model(), 24.9, 44.0
    r = TOWER_ROUND
    # The middle of the foot is the origin; the foot is 54 wide and one row of tiles deep.
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * (half - 2.5), sy * (half - 2.5)
            model.box((x - 3, y - 2.5, 0), (x + 3, y + 2.5, 3.5), "footing")
            model.box((x - 2, y - 2, 3), (x + 2, y + 2, legs), "leg")
    for sy in (1, -1):
        y = sy * (half - 2.5)
        model.stick((-half + 3, y, 8), (half - 3, y, legs - 6), 1.0, "leg")
        model.stick((half - 3, y, 8), (-half + 3, y, legs - 6), 1.0, "leg")
    for sx in (-1, 1):
        x = sx * (half - 2.5)
        model.stick((x, -half + 3, 8), (x, half - 3, legs - 6), 0.8, "leg")
    model.box((-half, -half, legs - 4), (half, half, legs), "leg")
    for x in range(-22, 23, 11):
        model.box((x - 1.5, -half - 1, legs - 1), (x + 1.5, half + 1, legs + 2), "leg")
    model.drum((0, 0), r - 0.6, r - 0.6, legs + 2, top - 2, "wood dark")
    staves = 44
    for n in range(staves):  # each stave a board of its own
        a0, a1 = (math.tau * (n + e) / staves for e in (0.06, 0.94))
        ring = [(q * math.cos(a), q * math.sin(a)) for q, a in ((r - 0.8, a0), (r, a0), (r, a1), (r - 0.8, a1))]
        color = ("wood", "wood light", "wood", "wood dark")[n * 7 % 4]
        model.prism([(*p, legs + 2) for p in ring], [(*p, top - 2) for p in ring], color)
    for z in hoops:
        model.drum((0, 0), r + 0.5, r + 0.5, z, z + 2.2, "hoop")
    # The roof: a low cone of sheets whose rim is the tank's.
    rim, peak = top, top + 13
    n = 16
    for i in range(n):
        a0, a1 = math.tau * i / n, math.tau * (i + 1) / n
        base = [((r + 0.5) * math.cos(a), (r + 0.5) * math.sin(a)) for a in (a0, (a0 + a1) / 2, a1)]
        points = [(*p, rim - 2) for p in base] + [(*p, rim) for p in base] + [(0, 0, peak)]
        model.mesh(points, [(0, 1, 4, 3), (1, 2, 5, 4), (3, 4, 6), (4, 5, 6)], "zinc" if i % 2 else "zinc dark")
    model.drum((0, 0), 2.6, 2.0, peak - 2, peak + 1.5, "zinc dark", sides=12)
    return model


def bulkhead():
    """The little house over the stairs to a roof: brick, a door of sheet metal, a flat top with an edge of stone."""
    model = Model()
    model.box((-24, 0, 0), (24, 44, 50), "ash")
    for row in range(1, 10):  # courses of brick on its front
        model.box((-24, -0.1, row * 5), (24, 0, row * 5 + 0.7), "ash mortar")
    model.box((-26, -2, 50), (26, 46, 54), "stone")
    model.box((-22, 2, 54), (22, 42, 54.1), "roof3")
    model.box((-12, -0.6, 0), (12, 0, 42), "line", True)
    model.box((-10.5, -1.2, 2), (10.5, 0, 40.5), "metal")
    model.box((-8, -1.5, 22), (8, -1, 36), "metal dark")
    model.box((6, -2.2, 18), (8.5, -1, 20.5), "brass", True)
    model.box((-13, -7, 0), (13, 0, 2), "step")
    return model


def skylight():
    """A lantern of glass over a stairwell: a curb of stone and two slopes of panes in a frame."""
    model, wide, deep, low, high = Model(), 25, 18, 7, 18
    model.box((-wide, -deep, 0), (wide, deep, low), "stone")
    ridge = [(-wide + 3, 0, high), (wide - 3, 0, high)]
    for side, color in ((-1, "glass shine"), (1, "glass")):
        foot = [(-wide + 3, side * (deep - 3), low), (wide - 3, side * (deep - 3), low)]
        model.mesh([*foot, *ridge[::-1]], [(0, 1, 2, 3)], color, True)
        for n in range(6):
            x = -wide + 3 + (2 * wide - 6) * n / 5
            model.stick((x, side * (deep - 3), low + 0.5), (x, 0, high + 0.5), 0.8, "sash")
    for x in (-wide + 3, wide - 3):
        model.mesh([(x, -deep + 3, low), (x, deep - 3, low), (x, 0, high)], [(0, 1, 2)], "sash")
    model.stick((-wide + 2, 0, high + 0.5), (wide - 2, 0, high + 0.5), 1.1, "sash")
    return model


def chimney():
    """A stack of brick with three pots."""
    model = Model()
    model.box((-17, -7, 0), (17, 7, 30), "rust")
    for row in range(1, 6):
        model.box((-17, -7.1, row * 5), (17, -7, row * 5 + 0.8), "rust mortar")
    model.box((-19, -9, 30), (19, 9, 34), "stone")
    for x in (-11, 0, 11):
        model.drum((x, 0), 3.6, 3.0, 34, 44, "pot", sides=16)
        model.drum((x, 0), 2.0, 2.0, 44, 44.2, "line", True, sides=16)
    return model


def bench():
    """A bench of two meters: slats on two feet of iron, its back to the north."""
    model = Model()
    for x in (-19, 19):
        for y in (-5, 5):
            model.box((x - 1.2, y - 1.2, 0), (x + 1.2, y + 1.2, 11), "hoop")
        model.stick((x, 5, 10), (x, 8.5, 23), 1.2, "hoop")
        model.box((x - 1.2, -6, 10), (x + 1.2, 6, 11.5), "hoop")
        model.stick((x, -5, 11), (x, -5, 17), 1.0, "hoop")
        model.box((x - 1.4, -6.5, 16.5), (x + 1.4, 6, 18), "wood dark")
    for n in range(4):
        model.box((-24, -6.5 + n * 3.4, 11.5), (24, -3.9 + n * 3.4, 13), "wood light" if n % 2 else "wood")
    for n, (y, z) in enumerate(((6.3, 15.5), (7.5, 19.5))):
        model.box((-24, y, z), (24, y + 1.2, z + 3), "wood" if n else "wood light")
    return model


def shaded(model, thing, color, floor):
    """Stands a thing in a ground part with its shadow: a darker piece of the ground itself."""
    for (_color, _flat, smooth), (points, faces) in thing.pressed(floor).parts.items():
        model.mesh(points, faces, color, True, smooth)
    for (own, flat, smooth), (points, faces) in thing.parts.items():
        model.mesh(points, faces, own, flat, smooth)


def park():
    """A small park on a whole block of 10 tiles: lawns and low hedges, a path in from each side, a place in the middle
    with a round bed. The middle of the bed is the middle of the block."""
    model, chance, wide, half = Model(), random.Random(12), 320, 160
    model.ground(0, wide, 0, wide, "grass")
    for _ in range(1500):
        x, y = chance.randrange(2, wide - 5), chance.randrange(2, wide - 3)
        model.ground(
            x, x + chance.choice((1, 2, 3)), y, y + 1, chance.choice(("grass light", "grass light", "hedge")), 0.1
        )
    # The kerb of stone round it, and the paths over it.
    for a, b, c, d in ((0, wide, 0, 4), (0, wide, wide - 4, wide), (0, 4, 0, wide), (wide - 4, wide, 0, wide)):
        model.ground(a, b, c, d, "curb", 0.2)
    for a, b, c, d in ((4, wide - 4, 4, 5), (4, wide - 4, wide - 5, wide - 4), (4, 5, 4, wide - 4),
                       (wide - 5, wide - 4, 4, wide - 4)):  # fmt: skip
        model.ground(a, b, c, d, "slab joint", 0.3)
    lane = 20
    for grow, color, up in ((1, "path joint", 0.4), (0, "path", 0.5)):
        model.ground(half - lane - grow, half + lane + grow, 0, wide, color, up)
        model.ground(0, wide, half - lane - grow, half + lane + grow, color, up)
        turns = [math.tau * i / 96 for i in range(96)]
        ring = [(half + (78 + grow) * math.cos(a), (half + (52 + grow) * math.sin(a)) / S, up) for a in turns]
        model.mesh(ring, [tuple(range(96))], color, True)
    for _ in range(420):  # gravel, trodden lighter and darker
        x, y = chance.randrange(2, wide - 4), chance.randrange(2, wide - 3)
        there = math.hypot((x - half) / 76, (y - half) / 50) < 0.97
        if there or abs(x - half) < lane - 3 or abs(y - half) < lane - 2:
            model.ground(x, x + 2, y, y + 1, chance.choice(("path light", "path light", "path joint")), 0.6)
    hedge = Model()
    for n, at in enumerate(range(17, wide - 12, 8)):
        if abs(at - half) > lane + 12:
            lift = chance.uniform(-1.0, 1.0)
            color = "hedge dark" if n % 3 == 0 else "hedge"
            for row in (12, wide - 14):
                hedge.ball((at, row / S, 5 + lift), (6.5, 6.5, 8.5 + lift), color)
            for x in (13, wide - 13):
                hedge.ball((x, at / S, 5 - lift), (6.5, 8.0, 8.5 - lift), color)
    shaded(model, hedge, "grass shade", 0.35)
    bed, middle = Model(), (half, half / S)
    bed.drum(middle, 30, 30, 0.6, 9, "stone")
    bed.drum(middle, 26, 26, 9, 9.2, "soil", True)
    for n in range(60):
        a, out = math.tau * n * 0.382, 24 * math.sqrt((n + 0.5) / 60)
        size = chance.uniform(4.2, 5.6)
        at = (middle[0] + out * math.cos(a), middle[1] + out * math.sin(a), 10 + (26 - out) * 0.35)
        bed.ball(at, (size, size, size), ("hedge", "leaf", "hedge dark")[n % 3])
        if n % 2:
            bed.ball(
                (at[0], at[1] - size * 0.7, at[2] + size * 0.8), (1.5, 1.5, 1.5), ("flower", "flower light")[n // 2 % 2]
            )
    shaded(model, bed, "path shade", 0.62)
    return model


# The canvas of each part and where on it, from the top left, its ground point is.
HOUSE = {"canvas": (384, 328), "anchor": (0, 320)}
PARTS = {
    "her_house": (her_house, HOUSE),
    "shops": (shops, {"canvas": (384, 392), "anchor": (0, 384)}),
    "yard_ground": (yard_ground, {"canvas": (160, 64), "anchor": (0, 64)}),
    "yard_wall": (yard_wall, {"canvas": (160, 98), "anchor": (0, 96)}),
    "doorstep": (doorstep, {"canvas": (64, 64), "anchor": (0, 64)}),
    "tower": (tower, {"canvas": (64, 134), "anchor": (32, 115), "outlined": True}),
    "tree": (tree, {"canvas": (48, 82), "anchor": (24, 78), "outlined": True}),
    "tree_pit": (pit, {"canvas": (32, 24), "anchor": (16, 12)}),
    "paving": (paving, {"canvas": (32, 32), "anchor": (0, 32)}),
    **{f"curb_{s}": (lambda s=s: curb(s), {"canvas": (32, 32), "anchor": (0, 32)}) for s in "nsew"},
    "road": (road, {"canvas": (32, 32), "anchor": (0, 32)}),
    **{f"road_line_{s}": (lambda s=s: road(s), {"canvas": (32, 32), "anchor": (0, 32)}) for s in "nsew"},
    "road_line_middle": (lambda: road("middle"), {"canvas": (32, 32), "anchor": (0, 32)}),
    "crosswalk_across": (lambda: road("across"), {"canvas": (32, 32), "anchor": (0, 32)}),
    "crosswalk_up": (lambda: road("up"), {"canvas": (32, 32), "anchor": (0, 32)}),
    # The fronts of the whole screens, for a block of 10, 12 and 16 tiles, with the door in the middle of each.
    "front_10": (lambda: shops(320, 3, 192, 0), {"canvas": (320, 200), "anchor": (0, 192)}),
    "front_12": (lambda: shops(384, 3, 192, 32), {"canvas": (384, 200), "anchor": (0, 192)}),
    "front_16": (lambda: shops(512, 3, 192, 96), {"canvas": (512, 200), "anchor": (0, 192)}),
}
PARTS |= {
    f"roof_{tiles}": (lambda tiles=tiles: far_roof(tiles * 32), {"canvas": (tiles * 32, 64), "anchor": (0, 64)})
    for tiles in (10, 12, 16)
}
PARTS["roof_deep"] = (lambda: far_roof(320, 160), {"canvas": (320, 160), "anchor": (0, 160)})
# The four blocks, each of 10 tiles.
PARTS |= {
    "tower_short": (
        lambda: tower(SHORT_TOP, SHORT_HOOPS),
        {"canvas": (64, 134), "anchor": (32, 115), "outlined": True},
    ),
    "bread_shop": (
        lambda: corner_shop(128, 2, 320, OCHER, ("roof2", "roof2 seam"), 31),
        {"canvas": (128, 328), "anchor": (0, 320)},
    ),
    "tall_house": (
        lambda: dwelling(128, 3, 320, ASH, ("roof3", "roof3 seam"), 32, 96, "her door"),
        {"canvas": (128, 328), "anchor": (0, 320)},
    ),
    "her_house_10": (lambda: her_house(320, 3, 256), {"canvas": (320, 264), "anchor": (0, 256)}),
    "yard_ground_4": (lambda: yard_ground(128), {"canvas": (128, 64), "anchor": (0, 64)}),
    "yard_wall_4": (lambda: yard_wall(128), {"canvas": (128, 98), "anchor": (0, 96)}),
    "rust_house": (
        lambda: dwelling(128, 2, 320, RUST, ("roof2", "roof2 seam"), 33, 32),
        {"canvas": (128, 328), "anchor": (0, 320)},
    ),
    "low_shop": (
        lambda: corner_shop(192, 1, 128, PALE, ("roof", "roof seam"), 34, 160),
        {"canvas": (192, 136), "anchor": (0, 128)},
    ),
    "court_house": (
        lambda: dwelling(192, 1, 128, ASH, ("roof3", "roof3 seam"), 35, 96),
        {"canvas": (192, 136), "anchor": (0, 128)},
    ),
    "park": (park, {"canvas": (320, 320), "anchor": (0, 320)}),
    "tree_b": (lambda: tree(27), {"canvas": (48, 82), "anchor": (24, 78), "outlined": True}),
    "bench": (bench, {"canvas": (56, 36), "anchor": (28, 28), "outlined": True}),
    "bulkhead": (bulkhead, {"canvas": (60, 84), "anchor": (30, 76), "outlined": True}),
    "skylight": (skylight, {"canvas": (60, 40), "anchor": (30, 25), "outlined": True}),
    "chimney": (chimney, {"canvas": (46, 50), "anchor": (23, 42), "outlined": True}),
}
SHADOWS = {
    "tower_shadow": (tower, {"canvas": (136, 128), "anchor": (100, 34)}),
    "tree_shadow": (tree, {"canvas": (88, 72), "anchor": (72, 12)}),
    "tower_short_shadow": (
        lambda: tower(SHORT_TOP, SHORT_HOOPS),
        {"canvas": (136, 128), "anchor": (100, 34)},
    ),
    "tree_b_shadow": (lambda: tree(27), {"canvas": (88, 72), "anchor": (72, 12)}),
    "bench_shadow": (bench, {"canvas": (72, 36), "anchor": (42, 14)}),
    "bulkhead_shadow": (bulkhead, {"canvas": (96, 80), "anchor": (62, 40)}),
    "skylight_shadow": (skylight, {"canvas": (72, 44), "anchor": (40, 18)}),
    "chimney_shadow": (chimney, {"canvas": (72, 48), "anchor": (46, 14)}),
}


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder the parts go to")
    parser.add_argument("--only", nargs="*", choices=[*PARTS, *SHADOWS], help="these parts alone")
    options = parser.parse_args(argv)
    options.out.mkdir(parents=True, exist_ok=True)
    table = {}
    for name, (make, how) in (PARTS | SHADOWS).items():
        table[name] = {key: how[key] for key in ("canvas", "anchor")}
        if options.only and name not in options.only:
            continue
        model = make()
        if name in SHADOWS:
            model = model.pressed()
        render(model, how["canvas"], how["anchor"], options.out / f"{name}.png", how.get("outlined", False))
        print("made", name)
    (options.out / "parts.json").write_text(json.dumps(table, indent=1) + "\n", encoding="utf-8")


main()
