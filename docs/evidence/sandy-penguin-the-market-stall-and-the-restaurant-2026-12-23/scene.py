"""The renderer for a place with people in it: one scene, one light, one line, in the game's pixels.

Things are gathered in `corner.Model`s (sandy-penguin, the corner at people's scale), whose camera, light and four tones
they keep; people are the crowd's modelled pedestrian in poses (`people.py`, jolly-penguin, the parks' people move). Both
are rendered together, so what stands before what is the renderer's work and not a layer's. A line runs round the whole
and wherever one `group` passes in front of another, as wide as the walker's.

x runs along the picture, y away from the viewer, z up; a unit is a pixel across and 4 cm. The ground point is the middle
of the front edge of what the place covers.
"""

import math
import sys
import types
from pathlib import Path

import bpy
import numpy as np
from mathutils import Matrix, Vector

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent


def script(folder, name):
    """Another record's script as a module, without its closing call of its own `main()`."""
    path = EVIDENCE / folder / f"{name}.py"
    module = types.ModuleType(name)
    module.__file__ = str(path)
    exec(compile(path.read_text(encoding="utf-8").removesuffix("\nmain()\n"), str(path), "exec"), module.__dict__)
    return module


people = script("jolly-penguin-the-parks-people-move-2026-12-19", "people")
corner, walker, seat = people.corner, people.walker, people.seat
SCALE = 8
OUTLINE, FOLD = 0.6, 0.6


def placed(model, turned, at):
    """A model turned by degrees about the line up through its origin and moved to `at`."""
    made = corner.Model()
    move = Matrix.Translation(Vector(at)) @ Matrix.Rotation(math.radians(turned), 4, "Z")
    for (color, flat, smooth), (points, faces) in model.parts.items():
        made.mesh([move @ Vector(p) for p in points], faces, color, flat, smooth)
    return made


class Body:
    """The pedestrian's rig, struck into a pose for one person after the other."""

    def __init__(self):
        self.grown = people.Grown()

    def person(self, one, how):
        """Meshes of `one` in the pose `how`, where they stand, as (object, material) pairs."""
        moves = people.moves_of(how, how.get("breath", 0.0))
        parts = self.grown.struck(moves, one.seated)
        far = "L" if abs(one.faces) < 90.0 else "R"
        made = []
        for part in parts:
            name = part["is"]
            shade = name[-2:] == f".{far}"
            if name.startswith("sleeve"):
                stuff = people.stuff(walker.toned(one.sleeves or one.coat, walker.FAR_SLEEVE if shade else 1.0))
            elif name.startswith("leg"):
                stuff = people.stuff(walker.toned(one.legs, walker.FAR if shade else 1.0))
            elif name.startswith("shoe"):
                stuff = people.stuff(walker.toned(one.shoes, walker.FAR if shade else 1.0), True)
            elif name.startswith("hand"):
                stuff = people.stuff(people.GROWN[one.who]["skin"])
            elif name == "coat":
                stuff = people.stuff(one.coat)
            else:
                stuff = people.stuff(one.apron or walker.toned(one.coat, walker.HEM), not one.apron)
            made.append((part, stuff, f"{one.name} {part['group']}"))
        middle = moves["head"] @ Vector((0.0, 0.0, walker.HEAD))
        look = how.get("look", 0.0)
        off = (one.faces + look + 90.0 + 180.0) % 360.0 - 180.0
        top = people.head(one.who, "shut" if how.get("shut") else "open", off)
        if one.hat:
            top += [
                people.drum("brim", (0.6, 0.0), [(6.6, 1.9), (6.4, 2.6)], one.hat, "head"),
                people.drum("crown", (0.0, 0.0), [(5.7, 2.6), (5.3, 6.4), (3.4, 7.2)], one.hat, "head"),
            ]
        for part in top:
            part.data.transform(Matrix.Translation(middle) @ Matrix.Rotation(math.radians(look), 4, "Z"))
            made.append((part, part.data.materials[0], f"{one.name} head"))
        for thing in one.holds(how) if one.holds else []:
            made.append((thing, thing.data.materials[0], f"{one.name} {thing['group']}"))
        stand = Matrix.Translation(Vector(one.at)) @ Matrix.Rotation(math.radians(one.faces), 4, "Z")
        for part, _stuff, _group in made:
            part.data.transform(stand)
        return made


class Person:
    """Who somebody is, what they wear, where they are and which way they face (0 is to the right, -90 to the viewer)."""

    def __init__(self, name, who, coat, at, faces, legs="3c4560", shoes="2f2a2c", seated=True, apron=None,
                 sleeves=None, hat=None, holds=None):  # fmt: skip
        self.name, self.who, self.coat, self.at, self.faces = name, who, coat, at, faces
        self.legs, self.shoes, self.seated, self.apron = legs, shoes, seated, apron
        self.sleeves, self.hat, self.holds = sleeves, hat, holds


class Stage:
    """A place on its canvas: its things once, and its people in whatever poses are asked for."""

    def __init__(self, things, canvas, anchor, scratch):
        self.body = Body()
        self.canvas, self.scratch, self.people = canvas, scratch, []
        self.standing = {}
        self.things = []
        for group, model in things:
            for (color, flat, smooth), (points, faces) in model.parts.items():
                mesh = bpy.data.meshes.new(color)
                mesh.from_pydata([tuple(p) for p in points], [], faces)
                if smooth:
                    mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
                made = bpy.data.objects.new(f"{group} {color}", mesh)
                bpy.context.scene.collection.objects.link(made)
                key = ("thing", color, flat)
                if key not in people.STUFF:
                    people.STUFF[key] = corner.material(color, corner.COLORS[color], flat)
                mesh.materials.append(people.STUFF[key])
                self.things.append((made, people.STUFF[key], group))
        walker.CANVAS, walker.ANCHOR = canvas, anchor
        self.scene = walker.set_up(SCALE, 1)

    def struck(self, poses):
        """Puts the people into their poses: (person, how) pairs."""
        asked = {one.name: repr(sorted(how.items())) for one, how in poses}
        for name in [name for name, (how, _parts) in self.standing.items() if asked.get(name) != how]:
            for part, *_rest in self.standing.pop(name)[1]:
                mesh = part.data
                bpy.data.objects.remove(part)
                bpy.data.meshes.remove(mesh)
        for one, how in poses:
            if one.name not in self.standing:
                self.standing[one.name] = (asked[one.name], self.body.person(one, how))
        self.people = [part for one, _how in poses for part in self.standing[one.name][1]]

    def picture(self, box=None):
        """The scene as it stands, in the game's pixels; `box` (left, top, right, bottom) is the part looked at."""
        width, height = self.canvas
        left, top, right, bottom = box or (0, 0, width, height)
        render = self.scene.render
        render.use_border, render.use_crop_to_border = box is not None, True
        render.border_min_x, render.border_max_x = left / width, right / width
        render.border_min_y, render.border_max_y = 1.0 - bottom / height, 1.0 - top / height
        parts = self.things + self.people
        groups = {group: n + 1 for n, group in enumerate(sorted({group for *_part, group in parts}))}
        marks = [(part, people.stuff(f"{n // 16 * 16 + 8:02x}{n % 16 * 16 + 8:02x}00", True))
                 for part, _stuff, group in parts for n in (groups[group],)]  # fmt: skip
        large = self.shot([(part, stuff) for part, stuff, _group in parts], 4, 1.0)
        flat = self.shot(marks, 1, 0.01)
        return smaller(lined(large, flat))

    def shot(self, stuffs, samples, filtered):
        for part, stuff in stuffs:
            part.data.materials.clear()
            part.data.materials.append(stuff)
        self.scene.cycles.samples, self.scene.cycles.filter_width = samples, filtered
        return walker.rendered(self.scene, self.scratch).astype(np.float32)


def round_about(width):
    reach = width * SCALE
    span = range(-math.ceil(reach), math.ceil(reach) + 1)
    return [(dy, dx) for dy in span for dx in span if 0 < dy * dy + dx * dx <= reach * reach]


def lined(picture, marks):
    """The line round the whole, outside it, and along every edge between two groups, half of it on each side."""
    solid = marks[..., 3] > 0.5
    group = np.where(solid, np.rint(marks[..., 0] * 255) // 16 * 16 + np.rint(marks[..., 1] * 255) // 16 + 1, 0)
    folded, grown = np.zeros_like(solid), solid.copy()
    for dy, dx in round_about(FOLD / 2.0):
        beside = walker.moved(group, dy, dx)
        folded |= solid & (beside != 0) & (beside != group)
    for dy, dx in round_about(OUTLINE):
        grown |= walker.moved(solid, dy, dx)
    line = np.array([int(walker.LINE[i : i + 2], 16) / 255.0 for i in (0, 2, 4)] + [1.0], dtype=np.float32)
    whole = np.where((solid & ~folded)[..., None], picture, line)
    whole[..., 3] = grown
    return whole


def smaller(fine):
    height, width = fine.shape[0] // SCALE, fine.shape[1] // SCALE
    blocks = fine.reshape(height, SCALE, width, SCALE, 4)
    total = blocks[..., 3:4].sum(axis=(1, 3))
    color = (blocks[..., :3] * blocks[..., 3:4]).sum(axis=(1, 3)) / np.maximum(total, 1e-9)
    return np.dstack([color, total[..., 0] / (SCALE * SCALE)])


def shadow(stage):
    """The long shadow of everything on the stage: pressed onto the ground half its height to the left and down the map."""
    white = people.stuff("ffffff", True)
    parts = stage.things + stage.people
    kept = [(part, [tuple(v.co) for v in part.data.vertices]) for part, *_rest in parts]
    for part, points in kept:
        for vertex, (x, y, z) in zip(part.data.vertices, points, strict=True):
            fall = corner.FALL * max(z, 0.0)
            vertex.co = (x - fall, y - fall / corner.S, 0.0)
    fine = stage.shot([(part, white) for part, *_rest in parts], 1, 0.01)
    for part, points in kept:
        for vertex, at in zip(part.data.vertices, points, strict=True):
            vertex.co = at
    made = smaller(fine)
    made[..., :3] = 0.0
    return made


def save(path, pixels):
    walker.save(path, pixels.astype(np.float32))
