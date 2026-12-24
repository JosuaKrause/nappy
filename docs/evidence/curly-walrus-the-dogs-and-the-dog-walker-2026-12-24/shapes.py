"""Round shapes grown together into one skin, and the picture the game shows of them.

A `Shape` is a list of tapered limbs. Where two of them meet, the skin runs from the one into the other without a seam, as it
does on an animal, so a figure is built again for every picture from where its joints are, and no skin is stretched.
The camera, the light, the two steps of tone and the width of the lines are those of the crowd's pedestrian (`walker.py`,
speckled-magpie), which this file runs from its own folder. One unit is one pixel of the game's picture.
"""

import importlib.util
import math
import sys
from pathlib import Path

import bpy
import numpy as np
import openvdb
from mathutils import Vector

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
_spec = importlib.util.spec_from_file_location("walker", EVIDENCE / "speckled-magpie-blender-walker-2026-12-13" / "walker.py")
walker = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(walker)

SCALE = 16  # times the game's size a figure is rendered at
FINE = 0.24  # the grid a skin is laid on
FAR = walker.FAR  # what a leg on the far side keeps of its color

# The eight ways on the map, against the clock from east, and the view each is.
WAYS = {"east": "side", "south-east": "front_diagonal", "south": "front", "south-west": "front_diagonal"}
WAYS |= {"west": "side", "north-west": "back_diagonal", "north": "back", "north-east": "back_diagonal"}


def v(*numbers):
    return np.array(numbers, dtype=float)


def rgb(code):
    return np.array([int(code[i : i + 2], 16) / 255.0 for i in (0, 2, 4)])


def heading(way):
    """How far a figure is turned from east, in radians against the clock, so that it walks along the game's ground. `way`
    is one of the eight, or an angle on the map in degrees."""
    angle = math.radians(way) if isinstance(way, int | float) else math.radians(list(WAYS).index(way) * -45.0)
    return math.atan2(math.sin(angle) / walker.DOWN, math.cos(angle))


def ground_share(way):
    """The pixels of the map one unit of the model's ground covers along this way: 1 east and west, 0.64 up and down."""
    angle = math.radians(way) if isinstance(way, int | float) else math.radians(list(WAYS).index(way) * -45.0)
    return 1.0 / math.hypot(math.cos(angle), math.sin(angle) / walker.DOWN)


class Shape:
    """Tapered limbs grown together, in the colors each of them has."""

    def __init__(self, name, group, blend=0.9, flat=False):
        self.name, self.group, self.blend, self.flat, self.limbs = name, group, blend, flat, []

    def add(self, start, r0, end, r1, color, wide=1.0, under=None, tip=None, over=None, first=0.0, seams=None):
        """A limb. `wide` stretches it from side to side. `under` is a color and how far below the middle it begins, in
        shares of the radius, `over` the same above it, and `tip` a color and the share of the length it begins at. `first` is
        how much deeper than another limb this one may lie and still give the skin its color, as a patch does. `seams` is a color, how many
        lines of it run round the limb, and how wide one is, in shares of the space between two."""
        self.limbs.append((np.asarray(start, float), r0, np.asarray(end, float), r1, color, wide, under, tip, over, first, seams))
        return self

    def _far(self, at, limb):
        start, r0, end, r1, _color, wide, *_rest = limb
        squeeze = v(1.0, 1.0 / wide, 1.0)
        a, b, p = start * squeeze, end * squeeze, at * squeeze
        way = b - a
        long = max(float(way @ way), 1e-9)
        t = np.clip(((p - a) @ way) / long, 0.0, 1.0)
        off = p - (a + t[..., None] * way)
        radius = r0 + (r1 - r0) * t
        return np.linalg.norm(off, axis=-1) - radius, t, off[..., 2] / np.maximum(radius, 1e-6)

    def field(self, axes):
        """How far each point of the grid is from the skin, below 0 inside it. A limb is worked out in the box round it alone,
        since farther off it changes nothing."""
        whole, k = np.full([len(axis) for axis in axes], 9.0), self.blend
        for limb in self.limbs:
            start, r0, end, r1, _color, wide, *_rest = limb
            reach = max(r0, r1) * max(1.0, wide) + k + 1.2
            low, high = np.minimum(start, end) - reach, np.maximum(start, end) + reach
            box = tuple(slice(np.searchsorted(axes[i], low[i]), np.searchsorted(axes[i], high[i])) for i in range(3))
            far, _t, _up = self._far(np.stack(np.meshgrid(*(axes[i][box[i]] for i in range(3)), indexing="ij"), axis=-1), limb)
            near = whole[box]
            h = np.clip(0.5 + 0.5 * (near - far) / k, 0.0, 1.0)
            whole[box] = near + (far - near) * h - k * h * (1.0 - h)
        return whole

    def skin(self):
        """The points of the skin, its four-sided faces, and the color of every point."""
        ends = [(limb[0], limb[1] * max(1.0, limb[5])) for limb in self.limbs]
        ends += [(limb[2], limb[3] * max(1.0, limb[5])) for limb in self.limbs]
        low = np.min([p - r for p, r in ends], axis=0) - 1.0
        high = np.max([p + r for p, r in ends], axis=0) + 1.0
        fine = min(FINE, max(0.11 if np.max(high - low) < 8.0 else 0.18, 0.4 * min(min(limb[1], limb[3]) for limb in self.limbs)))
        count = np.ceil((high - low) / fine).astype(int) + 1
        axes = [low[i] + fine * np.arange(count[i]) for i in range(3)]
        field = np.clip(self.field(axes), -1.0, 1.0).astype(np.float32)
        grid = openvdb.FloatGrid(1.0)
        grid.copyFromArray(field)
        points, _triangles, quads = grid.convertToPolygons(0.0, 0.0)
        points = np.asarray(points, dtype=float) * fine + low
        return points, np.asarray(quads), self._colors(points)

    def _colors(self, points):
        nearest = np.full(len(points), np.inf)
        made = np.zeros((len(points), 3))
        for limb in self.limbs:
            far, t, up = self._far(points, limb)
            own = np.tile(rgb(limb[4]), (len(points), 1))
            for told, where in ((limb[6], lambda s: up < -s), (limb[8], lambda s: up > s), (limb[7], lambda s: t > s)):
                if told:
                    own[where(told[1])] = rgb(told[0])
            if limb[10]:
                code, lines, share = limb[10]
                own[(t * lines) % 1.0 < share] = rgb(code)
            far = far - limb[9]
            take = far < nearest
            nearest[take], made[take] = far[take], own[take]
        return made


class Studio:
    """The renderer, the camera and the materials. `canvas` is in the game's pixels, `anchor` the pixel over the ground
    the figure stands on."""

    def __init__(self, canvas, anchor, threads=4):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        walker.CANVAS, walker.ANCHOR = canvas, anchor
        self.canvas, self.anchor = canvas, anchor
        self.scene = walker.set_up(SCALE, 1)
        self.scene.render.threads_mode, self.scene.render.threads = "FIXED", threads
        self.scene.render.use_persistent_data = False
        self.coat = self._material("coat", False)
        self.bare = self._material("bare", True)
        self.marks = {}

    def _material(self, name, flat):
        """Two steps of tone over the color each point of the skin has, or that color alone when `flat`."""
        made = walker.material(name, "ffffff", flat)
        nodes, links = made.node_tree.nodes, made.node_tree.links
        glow = next(node for node in nodes if node.type == "EMISSION")
        own = nodes.new("ShaderNodeVertexColor")
        own.layer_name = "own"
        if flat:
            links.new(own.outputs["Color"], glow.inputs["Color"])
            return made
        steps = next(node for node in nodes if node.type == "VALTORGB")
        both = nodes.new("ShaderNodeVectorMath")
        both.operation = "MULTIPLY"
        links.new(steps.outputs["Color"], both.inputs[0])
        links.new(own.outputs["Color"], both.inputs[1])
        links.new(both.outputs["Vector"], glow.inputs["Color"])
        return made

    def _mark(self, number):
        if number not in self.marks:
            code = f"{20 * number:02x}0000"
            self.marks[number] = walker.material(f"mark {number}", code, flat=True)
        return self.marks[number]

    def lay(self, skins, turned):
        """Puts skins into the scene, turned about the upright: (name, group, flat, points, faces, colors)."""
        c, s = math.cos(turned), math.sin(turned)
        around = np.array(((c, -s, 0.0), (s, c, 0.0), (0.0, 0.0, 1.0)))
        made = []
        for name, group, flat, points, faces, colors in skins:
            mesh = bpy.data.meshes.new(name)
            mesh.from_pydata((points @ around.T).tolist(), [], [tuple(int(i) for i in f) for f in faces])
            mesh.shade_smooth()
            own = mesh.color_attributes.new("own", "FLOAT_COLOR", "POINT")
            linear = np.where(colors <= 0.04045, colors / 12.92, ((colors + 0.055) / 1.055) ** 2.4)
            own.data.foreach_set("color", np.hstack([linear, np.ones((len(linear), 1))]).astype(np.float32).ravel())
            mesh.materials.append(self.bare if flat else self.coat)
            thing = bpy.data.objects.new(name, mesh)
            thing["group"], thing["flat"] = group, flat
            self.scene.collection.objects.link(thing)
            made.append(thing)
        return made

    def clear(self, things):
        for thing in things:
            mesh = thing.data
            bpy.data.objects.remove(thing)
            bpy.data.meshes.remove(mesh)

    def _frame(self, things):
        """Has the camera take only the part of the canvas the things are on, in whole pixels of the game, and says which rows
        and columns of the whole picture, counted from below and from the left, that is."""
        wide, high = self.canvas
        ats = np.vstack([np.array([thing.matrix_world @ corner for corner in map(Vector, thing.bound_box)]) for thing in things])
        x, y = ats[:, 0], ats[:, 1] * walker.DOWN + ats[:, 2] * math.cos(math.radians(walker.PITCH))
        left, right = math.floor(self.anchor[0] + x.min()) - 2, math.ceil(self.anchor[0] + x.max()) + 2
        low, top = math.floor(high - self.anchor[1] + y.min()) - 2, math.ceil(high - self.anchor[1] + y.max()) + 2
        left, right, low, top = max(left, 0), min(right, wide), max(low, 0), min(top, high)
        render = self.scene.render
        render.use_border = render.use_crop_to_border = True
        # Blender cuts a border off to whole pixels of its own, so each edge is given a quarter of one past its place.
        past = 0.25 / SCALE
        render.border_min_x, render.border_max_x = (left + past) / wide, min(1.0, (right + past) / wide)
        render.border_min_y, render.border_max_y = (low + past) / high, min(1.0, (top + past) / high)
        return slice(low * SCALE, top * SCALE), slice(left * SCALE, right * SCALE)

    def _seen(self, part, scratch):
        """The picture of the part of the canvas in its place on the whole of it."""
        cut = walker.rendered(self.scene, scratch)
        whole = np.zeros((self.canvas[1] * SCALE, self.canvas[0] * SCALE, 4), dtype=np.float32)
        whole[part] = cut
        return whole

    def picture(self, skins, way, scratch, large=0):
        """The game's picture of the skins headed `way`, and with `large` the same at that many times the size."""
        things = self.lay(skins, heading(way))
        part = self._frame(things)
        self.scene.cycles.samples, self.scene.cycles.filter_width = 4, 1.5
        seen = self._seen(part, scratch)
        for thing in things:
            thing.data.materials[0] = self._mark(thing["group"])
        # One ray a pixel, so that no pixel holds a mixture of two marks.
        self.scene.cycles.samples, self.scene.cycles.filter_width = 1, 0.01
        marks = self._seen(part, scratch)
        self.clear(things)
        solid = np.argwhere(marks[..., 3] > 0.5)
        edge = SCALE
        (top, left), (low, right) = solid.min(axis=0) - edge, solid.max(axis=0) + edge + 1
        if top < 0 or left < 0 or low > seen.shape[0] or right > seen.shape[1]:
            raise SystemExit(f"a figure headed {way} runs over its canvas")
        _under, cut = walker.layers(seen[top:low, left:right], marks[top:low, left:right], SCALE)
        whole = np.zeros_like(seen)
        whole[top:low, left:right] = cut
        small = reduced(whole, SCALE)
        return (small, reduced(whole, SCALE // large)) if large else small

    def shadow(self, skins, way, scratch, length=0.5):
        """What the long light leaves dark on the ground, white with its share of each pixel as alpha (`shadow.py`)."""
        turned = heading(way)
        c, s = math.cos(turned), math.sin(turned)
        flat = []
        for name, group, _flat, points, faces, colors in skins:
            x, y = points[:, 0] * c - points[:, 1] * s, points[:, 0] * s + points[:, 1] * c
            fall = length * np.maximum(points[:, 2], 0.0)
            flat.append((name, group, True, np.stack([x - fall, y - fall / walker.DOWN, 0.0 * x], axis=1), faces, colors))
        things = self.lay(flat, 0.0)
        part = self._frame(things)
        self.scene.cycles.samples, self.scene.cycles.filter_width = 1, 0.01
        covered = (self._seen(part, scratch)[..., 3] > 0.5) * 1.0
        self.clear(things)
        high, wide = covered.shape[0] // SCALE, covered.shape[1] // SCALE
        blocks = np.rint(covered.reshape(high, SCALE, wide, SCALE).mean(axis=(1, 3)) * 255.0) / 255.0
        return np.dstack([np.ones((high, wide, 3)) * (blocks > 0)[..., None], blocks])


def reduced(pixels, scale):
    """The large picture at the game's size: each pixel the mean of its block, weighted by alpha."""
    high, wide = pixels.shape[0] // scale, pixels.shape[1] // scale
    blocks = pixels.astype(np.float64).reshape(high, scale, wide, scale, 4)
    alpha = blocks[..., 3].mean(axis=(1, 3))
    color = (blocks[..., :3] * blocks[..., 3:]).mean(axis=(1, 3))
    color = np.divide(color, alpha[..., None], out=np.zeros_like(color), where=alpha[..., None] > 1e-9)
    levels = np.rint(np.dstack([color, alpha]) * 255.0)
    levels[levels[..., 3] == 0] = 0
    return levels / 255.0


def seen_at(point, way):
    """Where a point of a figure headed `way` is in its picture, in the game's pixels from its ground point, y down."""
    turned = heading(way)
    c, s = math.cos(turned), math.sin(turned)
    x, y = point[0] * c - point[1] * s, point[0] * s + point[1] * c
    return x, -(y * walker.DOWN + point[2] * math.cos(math.radians(walker.PITCH)))


def nearer(point, way):
    """How much nearer to the viewer than the figure's own ground point a point is, along the ground."""
    turned = heading(way)
    return -(point[0] * math.sin(turned) + point[1] * math.cos(turned))
