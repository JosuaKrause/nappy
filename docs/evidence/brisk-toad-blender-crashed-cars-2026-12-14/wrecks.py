"""Takes the crowd's modelled car and wrecks it: what the two scripts beside this file have in common.

`Wreck` builds the crowd's car as the game has it, on the wheels with muted spokes, and then damages that car: it cuts
its body open over the engine, over the trunk and through its windows, furnishes what can be looked into, refines the
sheet and bends it. `Studio` renders a scene of such cars layer by layer and presses its long shadow.

The car, the camera, the light, the steps of color and the lines are `car.py` (rosy-dolphin), the cut and the line round
a thing `parts.py` (tiny-badger), the wheels and their closed arches `wheels.py` (busy-koala), and the shadow the police
car's way to `shadows.py` (brisk-toad, coral-hedgehog). All run from their own folders; nothing of them is copied.

A car is built with its nose toward +x and its left side at +y, and stands where `Wreck.place()` puts it.
"""

import argparse
import json
import math
import sys
import types
from itertools import pairwise
from pathlib import Path

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector, noise

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
WHEELS = EVIDENCE / "busy-koala-wheels-with-spokes-2026-12-14" / "wheels.py"


def wheel_script():
    """The wheels' script as a module, without its closing call of its own `main()`; it reads its options when run."""
    given, sys.argv = sys.argv, [str(WHEELS), "--", "--out", "."]
    module = types.ModuleType("wheels")
    module.__file__ = str(WHEELS)
    sys.modules["wheels"] = module
    exec(compile(WHEELS.read_text(encoding="utf-8").removesuffix("main()\n"), str(WHEELS), "exec"), module.__dict__)
    sys.argv = given
    return module


wheels = wheel_script()
# From the side a wheel is moved up to a tenth of a pixel to sit on the picture's columns; a wreck's stands where it is.
wheels.on_a_pixel = lambda *_: 0.0
police, _build, HALF = wheels.model("car")
car, cut = police.car, police.cut

# The crowd car's three steps of its paint, and one more below them for sheet that is bent to face the ground, which no
# whole car shows.
STEPS = [(-1.0, 0.70), (-0.14, 0.863), (0.40, 0.957), (0.72, 1.0)]
BAY = ((12.9, 20.9), 7.6, 3.4)  # the hole over the engine: from and to along the car, half its width, its floor
TRUNK = ((-20.9, -16.2), 7.8, 4.6)
CABIN = ((-13.6, 11.2), 8.9, 4.4)
BELT, ROOF, SILL = car.BELT, car.ROOF, car.SILL

# Each window's corners on the cabin (`car.cabin_point`), and whether there is one on either side.
WINDOWS = {
    "windscreen": (False, ((1, -0.82, 0.12), (1, 0.82, 0.12), (1, 0.82, 0.86), (1, -0.82, 0.86))),
    "rear_window": (False, ((-1, -0.80, 0.16), (-1, 0.80, 0.16), (-1, 0.80, 0.84), (-1, -0.80, 0.84))),
    "front_door": (True, ((0.02, 1, 0.14), (0.80, 1, 0.14), (0.80, 1, 0.84), (0.02, 1, 0.84))),
    "rear_door": (True, ((-0.82, 1, 0.14), (-0.08, 1, 0.14), (-0.08, 1, 0.84), (-0.82, 1, 0.84))),
}
LEFT, RIGHT = 1.0, -1.0
# The faces of anything with a bottom of four corners and a top of four.
BLOCK = [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]


def flat(code):
    return car.material(code, code, flat=True)


def blended(name, base, other, way, seed, size=9.0, heart=None):
    """A material of flat steps of two colors with one ragged edge between them. `other` takes over from `base` toward
    one end of the car, and `way` is how fast it does along each axis, and from where: (x, y, z, start). With a `heart`,
    a spot in the car, `other` lies round that spot, and `way` is how fast it ends along each axis, and how far out."""
    made = car.material(name, base)
    nodes, links = made.node_tree.nodes, made.node_tree.links
    glow = next(node for node in nodes if node.type == "EMISSION")
    ramp = next(node for node in nodes if node.type == "VALTORGB")
    place, shift, cloud = (nodes.new(f"ShaderNode{kind}") for kind in ("TexCoord", "VectorMath", "TexNoise"))
    shift.operation, shift.inputs[1].default_value = "ADD", (seed * 31.7, seed * 11.9, seed * 7.1)
    cloud.inputs["Scale"].default_value, cloud.inputs["Detail"].default_value = 1.0 / size, 3.0
    links.new(place.outputs["Object"], shift.inputs[0])
    links.new(shift.outputs["Vector"], cloud.inputs["Vector"])
    along, both, over = (nodes.new(f"ShaderNode{kind}") for kind in ("VectorMath", "Math", "Math"))
    if heart:
        off, wide, less = (nodes.new(f"ShaderNode{kind}") for kind in ("VectorMath", "VectorMath", "Math"))
        off.operation, off.inputs[1].default_value = "SUBTRACT", heart
        wide.operation, wide.inputs[1].default_value = "MULTIPLY", way[:3]
        along.operation = "LENGTH"
        links.new(place.outputs["Object"], off.inputs[0])
        links.new(off.outputs["Vector"], wide.inputs[0])
        links.new(wide.outputs["Vector"], along.inputs[0])
        less.operation, less.inputs[0].default_value = "SUBTRACT", 0.0
        links.new(along.outputs["Value"], less.inputs[1])
        links.new(less.outputs[0], both.inputs[0])
    else:
        along.operation, along.inputs[1].default_value = "DOT_PRODUCT", way[:3]
        links.new(place.outputs["Object"], along.inputs[0])
        links.new(along.outputs["Value"], both.inputs[0])
    links.new(cloud.outputs[0], both.inputs[1])
    over.operation, over.inputs[1].default_value = "GREATER_THAN", way[3]
    links.new(both.outputs[0], over.inputs[0])
    steps = nodes.new("ShaderNodeValToRGB")
    steps.color_ramp.interpolation = "CONSTANT"
    while len(steps.color_ramp.elements) < len(car.TONES):
        steps.color_ramp.elements.new(0.5)
    for element, (cosine, share) in zip(steps.color_ramp.elements, car.TONES, strict=True):
        element.position, element.color = (cosine + 1.0) / 2.0, car.linear(car.toned(other, share))
    links.new(ramp.inputs["Fac"].links[0].from_socket, steps.inputs["Fac"])
    mix = nodes.new("ShaderNodeMix")
    mix.data_type = "RGBA"
    links.new(over.outputs[0], mix.inputs[0])
    under, above = [socket for socket in mix.inputs if socket.type == "RGBA"]
    links.new(ramp.outputs["Color"], under)
    links.new(steps.outputs["Color"], above)
    links.new(next(socket for socket in mix.outputs if socket.type == "RGBA"), glow.inputs["Color"])
    return made


def rough(at, size, seed):
    """Smooth noise at a point, -1 to 1 on each axis. (`noise.noise_vector()` gives other numbers on every run.)"""
    spot = Vector(at) / size + Vector((seed * 13.7, seed * 5.3, seed * 9.1))
    return Vector([noise.noise(spot + Vector((n * 31.3, n * 17.9, n * 7.7))) for n in range(3)])


def eased(low, high, at):
    share = min(1.0, max(0.0, (at - low) / (high - low)))
    return share * share * (3.0 - 2.0 * share)


def middle(thing):
    points = [vertex.co for vertex in thing.data.vertices]
    return sum(points, Vector()) / len(points)


def extent(root, *layers):
    """From where to where some layers reach along each axis of the scene."""
    points = [v.co for thing in root.children if thing["layer"] in layers for v in thing.data.vertices]
    return [(round(min(p[n] for p in points), 1), round(max(p[n] for p in points), 1)) for n in range(3)]


class Pieces:
    """What the cars and what lies beside them are put together from, hung under one root."""

    def __init__(self, root, layer=""):
        self.root, self.layer = root, layer

    def tagged(self, made):
        made["layer"] = self.layer
        return made

    def add(self, name, points, faces, stuff, lined=False):
        return self.tagged(car.add(name, points, faces, stuff, self.root, lined))

    def box(self, name, low, high, stuff, lined=False):
        low, high = zip(*(sorted(pair) for pair in zip(low, high, strict=True)), strict=True)
        return self.tagged(car.box(name, low, high, stuff, self.root, lined))

    def disc_up(self, name, at, low, high, radius, stuff, sides=16):
        """An upright cylinder."""
        around = [math.tau * n / sides for n in range(sides)]
        points = [(at[0] + radius * math.cos(a), at[1] + radius * math.sin(a), z) for z in (low, high) for a in around]
        faces = [(n, (n + 1) % sides, sides + (n + 1) % sides, sides + n) for n in range(sides)]
        return self.add(name, points, [*faces, tuple(range(sides)), tuple(range(sides, 2 * sides))], stuff)

    def tube(self, name, path, radius, stuff, sides=6, closed=False):
        """A round bar along a path."""
        points, faces, count = [], [], len(path)
        path = [Vector(p) for p in path]
        for n, at in enumerate(path):
            before = path[n - 1] if n or closed else at
            after = path[(n + 1) % count] if closed or n + 1 < count else at
            way = (after - before).normalized()
            side = way.cross(Vector((0.0, 0.0, 1.0)) if abs(way.z) < 0.9 else Vector((1.0, 0.0, 0.0))).normalized()
            up = side.cross(way)
            for k in range(sides):
                turn = math.tau * k / sides
                points.append(at + (side * math.cos(turn) + up * math.sin(turn)) * radius)
        for n in range(count if closed else count - 1):
            a, b = n * sides, (n + 1) % count * sides
            faces += [(a + k, a + (k + 1) % sides, b + (k + 1) % sides, b + k) for k in range(sides)]
        if not closed:
            faces += [tuple(range(sides)), tuple(range((count - 1) * sides, count * sides))]
        return self.add(name, points, faces, stuff)

    def sheet(self, name, across, along, place, stuff, thick=0.5, lined=True, back=None):
        """A piece of bent sheet of `across` by `along` fields; `place(u, v)` gives its points, u and v from 0 to 1.
        `back` is what its underside wears, where that differs."""
        row = along + 1
        top = [Vector(place(u / across, v / along)) for u in range(across + 1) for v in range(row)]
        under, faces = len(top), []
        for below in (0, under):
            for u in range(across):
                for v in range(along):
                    a = u * row + v + below
                    faces += [(a, a + row, a + row + 1), (a, a + row + 1, a + 1)]
        under_first = len(faces) // 2
        rim = [*range(row), *(u * row + along for u in range(1, across + 1))]
        rim += [*(across * row + v for v in range(along - 1, -1, -1)), *(u * row for u in range(across - 1, 0, -1))]
        faces += [(a, b, b + under, a + under) for a, b in zip(rim, rim[1:] + rim[:1], strict=True)]

        def out(u, v):
            """The way out of the sheet's upper side at one of its points."""
            over = top[min(u + 1, across) * row + v] - top[max(u - 1, 0) * row + v]
            on = top[u * row + min(v + 1, along)] - top[u * row + max(v - 1, 0)]
            return on.cross(over).normalized()

        side = math.copysign(thick, out(across // 2, 0).z)
        beneath = [top[u * row + v] - out(u, v) * side for u in range(across + 1) for v in range(row)]
        made = self.add(name, top + beneath, faces, stuff, lined)
        if back:
            made.data.materials.append(back)
            for face in made.data.polygons[under_first : 2 * under_first]:
                face.material_index = 1
        return made

    def lean(self, name, y, half, foot, top, deep, stuff):
        """An upholstered back, from its foot to its top, each along the car and up."""
        points = []
        for x, z in (foot, top):
            points += [(x, y - half, z), (x - deep, y - half, z), (x - deep, y + half, z), (x, y + half, z)]
        return self.add(name, points, BLOCK, stuff)

    # --------------------------------------------------------- on the road ---

    def blot(self, at, reach, stuff, seed, high=0.05, ragged=0.35, sides=48):
        """A flat stain with a ragged edge."""
        rim = []
        for n in range(sides):
            turn = math.tau * n / sides
            way = Vector((math.cos(turn), math.sin(turn), 0.0))
            far = 1.0 + ragged * rough(way, 0.45, seed).x
            rim.append((at[0] + way.x * reach[0] * far, at[1] + way.y * reach[1] * far, high))
        return self.add("blot", rim, [tuple(range(sides))], stuff)

    def shards(self, spots, size, stuff, seed):
        """Splinters of glass lying flat, each a triangle."""
        for n, (x, y) in enumerate(spots):
            turn = rough((n * 3.1, 0.0, 0.0), 1.0, seed).x * 9.0
            big = size * (0.75 + 0.5 * abs(rough((0.0, n * 2.7, 0.0), 1.0, seed).y))
            corners = [(turn + a, big * r) for a, r in ((0.0, 1.0), (1.9, 0.75), (3.9, 0.85))]
            # Longer up the picture than across it, since the ground is seen aslant.
            rim = [(x + r * math.cos(a), y + 1.4 * r * math.sin(a), 0.25) for a, r in corners]
            self.add("shard", rim, [(0, 1, 2)], stuff)


class Wreck(Pieces):
    """One car of the crowd in the making of a wreck."""

    def __init__(self, paint):
        car.PAINT = paint
        super().__init__(car.build())
        self.sunk = wheels.close(car, self.root, HALF)["and down by"]
        self.settle(self.the("body"))
        self.drop("arch")

    # ------------------------------------------------------------ pieces ---

    def named(self, *names):
        return [thing for thing in self.root.children if thing.name.split(".")[0] in names]

    def the(self, name):
        return self.named(name)[0]

    def drop(self, *names, where=lambda _middle: True):
        for thing in self.named(*names):
            if where(middle(thing)):
                bpy.data.objects.remove(thing)

    def wear(self, stuff, *names):
        """Gives the sheet of some parts another material, and leaves what was cut into them as it is."""
        for thing in self.named(*names):
            thing.data.materials[0] = stuff

    def settle(self, thing):
        """Makes what a thing's modifiers leave of it its own mesh."""
        bpy.context.view_layer.update()
        made = bpy.data.meshes.new_from_object(thing.evaluated_get(bpy.context.evaluated_depsgraph_get()))
        thing.modifiers.clear()
        thing.data = made

    def cut(self, name, cutter):
        """Takes a piece out of a part, which wears the piece's material where it was cut."""
        for target in self.named(name):
            hole = target.modifiers.new("hole", "BOOLEAN")
            hole.operation, hole.solver, hole.object = "DIFFERENCE", "EXACT", cutter
            hole.material_mode = "TRANSFER"
            self.settle(target)
        bpy.data.objects.remove(cutter)

    # ---------------------------------------------------------- openings ---

    def open_up(self, hole, lining):
        """Cuts the body open from above: `BAY`, `TRUNK` or `CABIN`."""
        (rear, front), half, floor = hole
        self.cut("body", self.box("cutter", (rear, -half, floor), (front, half, BELT + 3.0), flat(lining)))

    def hollow(self, lining):
        """Makes the cabin a room, from the floor to under the roof."""
        self.open_up(CABIN, lining)
        rings = []
        for (front, rear, half), inset, z in ((car.CABIN_FOOT, 1.0, BELT - 1.0), (car.CABIN_TOP, 0.8, ROOF - 0.9)):
            low, high, side = rear + inset, front - inset, half - 0.9
            rings.append([Vector((x, y, z)) for x, y in ((low, -side), (high, -side), (high, side), (low, side))])
        self.cut("cabin", car.loft("cutter", rings, flat(lining), self.root))

    def spots(self, window, side):
        """The corners of a window and the way out of it."""
        sided, corners = WINDOWS[window]
        a, b, c, d = (car.cabin_point(x, y * side if sided else y, up) for x, y, up in corners)
        out = (b - a).cross(c - a).normalized()
        return (a, b, c, d), out if out.dot(a - Vector((-2.0, 0.0, 10.0))) > 0.0 else -out

    def unglaze(self, window, side=LEFT, edge="2a2730"):
        """Takes one window out of its frame, so that the room is seen through it."""
        self.drop(window, where=lambda at: not WINDOWS[window][0] or at.y * side > 0.0)
        corners, out = self.spots(window, side)
        points = [p + out * lift for lift in (-1.8, 1.0) for p in corners]
        self.cut("cabin", self.add("cutter", points, BLOCK, flat(edge)))

    def on_pane(self, window, side, lift):
        """A way onto the glass of a window: 0 to 1 along it and up it."""
        (a, b, c, d), out = self.spots(window, side)
        return lambda u, v: a.lerp(b, u).lerp(d.lerp(c, u), v) + out * lift

    def crack(self, window, side, at, rays, stuff, wide=0.34):
        """Cracks that run from a spot on a window toward its edges, each a broken line, and a ring of them between."""
        on, at = self.on_pane(window, side, 0.22), Vector(at)
        ring = []
        for n, (turn, long) in enumerate(rays):
            way = Vector((math.cos(math.radians(turn)), math.sin(math.radians(turn))))
            bend = Vector((-way.y, way.x)) * (0.07 if n % 2 else -0.07)
            stops = [at, at + way * long * 0.5 + bend, at + way * long]
            stops = [Vector([min(0.98, max(0.02, share)) for share in stop]) for stop in stops]
            ring.append(stops[1])
            for a, b in pairwise(stops):
                self.strip(on, a, b, wide, stuff)
        for a, b in pairwise(ring):
            self.strip(on, a, b, wide * 0.8, stuff)

    def strip(self, on, a, b, wide, stuff):
        """A thin line from one spot on a pane to another."""
        start, end = on(*a), on(*b)
        normal = (on(1.0, 0.0) - on(0.0, 0.0)).cross(on(0.0, 1.0) - on(0.0, 0.0)).normalized()
        aside = (end - start).cross(normal).normalized() * wide / 2.0
        self.add("crack", [start - aside, end - aside * 0.6, end + aside * 0.6, start + aside], [(0, 1, 2, 3)], stuff)

    # ------------------------------------------------------------ insides ---

    def engine(self, block, cover, steel, black, cap):
        """What lies under the hood: the engine with its ribbed cover and its air filter, the battery, the radiator,
        the tops of the struts, and the hoses between them."""
        block, cover, steel = car.material("block", block), car.material("cover", cover), car.material("steel", steel)
        black = car.material("black", black)
        self.box("engine", (13.8, -3.6, 4.0), (18.6, 3.4, 7.4), block)
        self.box("engine", (14.2, -3.0, 7.4), (18.2, 1.0, 8.9), cover)
        for x in (14.9, 16.2, 17.5):
            self.box("engine", (x - 0.25, -2.8, 8.9), (x + 0.25, 0.8, 9.25), steel)
        self.disc_up("engine", (16.2, 2.6), 7.4, 9.3, 1.7, steel)
        self.disc_up("engine", (16.2, 2.6), 9.3, 9.7, 0.9, black)
        self.box("battery", (13.6, 4.8, 5.0), (16.4, 7.2, 8.6), black)
        for x, post in ((14.2, flat(cap)), (15.8, steel)):
            self.box("battery", (x - 0.4, 5.6, 8.6), (x + 0.4, 6.4, 9.2), post)
        self.box("radiator", (19.5, -6.2, 3.8), (20.4, 6.2, 8.8), steel)
        for y in range(-5, 6, 2):
            self.box("radiator", (19.3, y - 0.3, 4.2), (19.5, y + 0.3, 8.4), black)
        self.disc_up("strut", (13.9, -6.3), 4.0, 8.2, 1.2, steel)
        self.tube("hose", [(18.4, -2.2, 7.8), (19.0, -3.8, 8.9), (19.5, -5.0, 8.4)], 0.5, black)
        self.tube("hose", [(16.6, 3.4, 8.6), (17.8, 4.8, 9.1), (19.5, 4.9, 8.2)], 0.45, black)
        self.tube("hose", [(13.7, -4.8, 6.4), (14.8, -5.4, 8.2), (17.2, -4.6, 7.4)], 0.4, black)

    def steering(self, stuff):
        """The steering wheel on its column, before the left front seat."""
        at, up, aside = Vector((7.0, 4.2, 12.6)), Vector((-0.45, 0.0, 0.89)), Vector((0.0, 1.0, 0.0))
        around = [math.tau * n / 14 for n in range(14)]
        rim = [at + (up * math.sin(a) + aside * math.cos(a)) * 2.1 for a in around]
        self.tube("steering", rim, 0.34, stuff, closed=True)
        self.tube("steering", [at, (9.8, 4.2, 10.4)], 0.45, stuff)
        self.tube("steering", [rim[0], rim[7]], 0.3, stuff)

    def seats(self, cloth, dash):
        """Two seats with their headrests, the bench behind them, the dashboard and the steering wheel."""
        cloth, dash = car.material("cloth", cloth), car.material("dash", dash)
        for y in (-4.3, 4.3):
            self.box("seat", (-0.6, y - 2.9, 5.0), (5.2, y + 2.9, 8.2), cloth)
            self.lean("seat", y, 2.8, (-0.2, 8.0), (-2.6, 14.0), 1.5, cloth)
            self.lean("seat", y, 1.5, (-2.7, 14.2), (-3.3, 16.0), 1.2, cloth)
        self.box("seat", (-11.0, -8.0, 5.0), (-5.6, 8.0, 8.0), cloth)
        self.lean("seat", 0.0, 8.0, (-10.4, 8.0), (-12.2, 12.6), 1.4, cloth)
        self.box("dash", (8.4, -8.4, 7.2), (11.0, 8.4, 11.3), dash)
        self.box("dash", (7.6, 2.4, 9.4), (9.4, 6.2, 12.2), dash)
        self.steering(flat("17161a"))

    # ------------------------------------------------------------- damage ---

    def refine(self, names, xs=(), ys=(), zs=()):
        """Lines of points across a part's sheet for it to bend along, and no face with more than three corners."""
        for thing in self.named(*names):
            work = bmesh.new()
            work.from_mesh(thing.data)
            for axis, stops in enumerate((xs, ys, zs)):
                for stop in stops:
                    at, normal = Vector((0.0, 0.0, 0.0)), Vector((0.0, 0.0, 0.0))
                    at[axis], normal[axis] = stop, 1.0
                    everything = [*work.verts, *work.edges, *work.faces]
                    bmesh.ops.bisect_plane(work, geom=everything, plane_co=at, plane_no=normal, dist=1e-4)
            bmesh.ops.triangulate(work, faces=work.faces)
            # Slivers of no area face any way at all, and each would be drawn round with lines of its own.
            bmesh.ops.remove_doubles(work, verts=work.verts, dist=0.02)
            bmesh.ops.dissolve_degenerate(work, edges=work.edges, dist=0.02)
            bmesh.ops.triangulate(work, faces=work.faces)
            bmesh.ops.recalc_face_normals(work, faces=work.faces)
            work.to_mesh(thing.data)
            work.free()

    def bend(self, field, names=None, but=()):
        """Moves every point of the car, or of the parts named, to where `field` puts it."""
        for thing in self.root.children:
            name = thing.name.split(".")[0]
            if (names is None or name in names) and name not in but:
                for vertex in thing.data.vertices:
                    vertex.co = field(vertex.co.copy())
                thing.data.update()

    def at_wheel(self, front, side):
        """The tire at one corner with what is in it, and its middle."""
        found = [t for t in self.named("wheel", "hub") if (middle(t).x > 0.0) == front and middle(t).y * side > 0.0]
        return found, middle(next(t for t in found if t.name.startswith("wheel")))

    def turn_wheel(self, front, side, out=0.0, lean=0.0, move=(0.0, 0.0, 0.0)):
        """Turns a wheel about the upright through its middle, leans it, and moves it, in degrees and pixels."""
        found, at = self.at_wheel(front, side)
        turn = Matrix.Rotation(math.radians(out), 3, "Z") @ Matrix.Rotation(math.radians(lean), 3, "X")
        for thing in found:
            for vertex in thing.data.vertices:
                vertex.co = at + turn @ (vertex.co - at) + Vector(move)

    def place(self, scene_root, layer, at, turned):
        """Stands the finished car in the scene, turned that many degrees, as one layer of its picture."""
        # `wheels.close()` lowers the wheels in the car, and the crowd car is set down on its picture's lowest row; here
        # the ground is the ground, so the car stands that much higher.
        turn = Matrix.Translation((at[0], at[1], self.sunk)) @ Matrix.Rotation(math.radians(turned), 4, "Z")
        for thing in list(self.root.children):
            thing.data.transform(turn)
            thing.parent = scene_root
            thing["layer"] = layer
        bpy.data.objects.remove(self.root)


# --------------------------------------------------------------- the studio ---


# How far a sheet folds before a line is drawn along the fold: what Blender's line tool is set to for the crowd's car.
FOLDED = 40.0


def told(name, node, output):
    """A material that gives off a measure of the spot it is on as three plain numbers."""
    made = bpy.data.materials.new(name)
    made.use_nodes = True
    nodes = made.node_tree.nodes
    nodes.clear()
    out, glow, asked = nodes.new("ShaderNodeOutputMaterial"), nodes.new("ShaderNodeEmission"), nodes.new(node)
    made.node_tree.links.new(glow.outputs[0], out.inputs["Surface"])
    if output:
        made.node_tree.links.new(asked.outputs[output], glow.inputs["Color"])
    return made


def told_depth():
    """How far a spot is from the camera, and the number of the thing it is on, which is odd on a lined one."""
    made = told("away", "ShaderNodeCameraData", None)
    nodes, links = made.node_tree.nodes, made.node_tree.links
    both, thing = nodes.new("ShaderNodeCombineXYZ"), nodes.new("ShaderNodeObjectInfo")
    distance = next(node for node in nodes if node.type == "CAMERA")
    links.new(distance.outputs["View Z Depth"], both.inputs[0])
    links.new(thing.outputs["Object Index"], both.inputs[1])
    links.new(both.outputs[0], next(node for node in nodes if node.type == "EMISSION").inputs["Color"])
    return made


def crowd_round(mask, reach):
    """How many points of a mask are in the square of `reach` points each way round every point."""
    total = np.pad(np.pad(mask, reach).astype(np.int64).cumsum(axis=0).cumsum(axis=1), ((1, 0), (1, 0)))
    side = 2 * reach + 1
    return total[side:, side:] - total[:-side, side:] - total[side:, :-side] + total[:-side, :-side]


class Studio:
    """Renders the views of one scene, a layer at a time, from the far one to the near one."""

    def __init__(self, views, out, scale):
        """`views`: name to (heading, canvas width, canvas height, rows from the canvas's bottom up to the ground under
        the middle of the scene)."""
        self.out, self.scale, self.views = out, scale, views
        self.scratch = out / "passes"
        for folder in (out / "large", self.scratch):
            folder.mkdir(parents=True, exist_ok=True)
        self.style = cut.STYLES["street"]
        car.TONES, car.FOLD, car.OUTLINE = STEPS, self.style.fold, self.style.outside
        car.VIEWS = {name: (*view[:3], 0) for name, view in views.items()}
        # The crowd car's camera stands a car by its lowest row; a scene stands by the ground under its middle.
        self.rows = 0.0
        car.lowest_row = lambda _root, _pitch: car.OUTLINE - self.rows
        bpy.ops.wm.read_factory_settings(use_empty=True)
        self.root = bpy.data.objects.new("scene", None)
        bpy.context.collection.objects.link(self.root)

    def show(self, layers):
        for thing in self.root.children:
            thing.hide_render = thing["layer"] not in layers

    def ready(self, blend=None):
        """Sets up the camera once everything stands, and what tells the lines where the folds are."""
        self.scene = car.set_up(self.scale)
        unlined = set(bpy.data.collections[car.UNLINED].objects)
        for n, thing in enumerate(self.root.children):
            thing.pass_index = 2 * n + (thing not in unlined)
        self.facing, self.away = told("facing", "ShaderNodeNewGeometry", "Normal"), told_depth()
        if blend:
            first = next(iter(self.views))
            car.VIEWS["south-east"], self.rows = car.VIEWS[first], self.views[first][3]
            police.save_scene(blend, self.scene, self.root, self.scale)

    def told(self, stuff):
        """What a material that gives off a measure instead of a color says at every point of the picture."""
        scene, seen = self.scene, self.scene.render.image_settings
        bpy.context.view_layer.material_override, kept = stuff, (scene.cycles.samples, scene.cycles.filter_width)
        scene.cycles.samples, scene.cycles.filter_width = 1, 0.01
        seen.file_format, seen.color_depth = "OPEN_EXR", "32"
        made = cut.render(scene, self.scratch / "told.exr", False)
        seen.file_format = "PNG"
        scene.cycles.samples, scene.cycles.filter_width = kept
        bpy.context.view_layer.material_override = None
        return made

    def folds(self):
        """Where the lines inside the picture run: where one lined part ends before another, where a part stands before
        itself, and where its sheet folds by more than `FOLDED` degrees. Blender's own line tool, which draws these for
        the crowd's car, draws stray lines over a body that has been cut open and bent."""
        facing, away = self.told(self.facing), self.told(self.away)
        depth, name, there = away[..., 0], np.rint(away[..., 1]), away[..., 3] > 0.5
        found = np.zeros_like(there)
        for axis in (0, 1):
            here = (slice(None, -1), slice(None)) if axis == 0 else (slice(None), slice(None, -1))
            next_ = (slice(1, None), slice(None)) if axis == 0 else (slice(None), slice(1, None))
            turned = (facing[here][..., :3] * facing[next_][..., :3]).sum(axis=2) < math.cos(math.radians(FOLDED))
            other = name[here] != name[next_]
            stands = np.abs(depth[here] - depth[next_]) > 0.6
            front = np.where(depth[here] <= depth[next_], name[here], name[next_])
            # A lamp or a stripe that lies on the sheet has no lines, and neither has the sheet along it.
            both = (name[here] % 2 == 1) & (name[next_] % 2 == 1)
            fold = np.where(other, both | stands, turned | stands)
            found[here] |= fold & (front % 2 == 1) & there[here] & there[next_]
        # A fold shorter than half a pixel of the game's is a dot, not a line.
        reach = self.scale // 2
        found &= crowd_round(found, reach) >= reach
        return cut.grown(found, round(self.style.fold * self.scale / 2.0))

    def layer(self, view, names, line=cut.LINE, outside=None, inside=None, solid=1.0, fold=cut.LINE):
        """Some layers of a view as they are rendered, many times the game's size: their colors and their alpha. The
        line round them is centered on their edge, as the crowd car's is, and drawn the same way."""
        self.rows = self.views[view][3]
        self.show(names)
        car.aim(self.scene, self.root, view, self.scale)
        color = cut.render(self.scene, self.scratch / "color.png", False)
        edge, color = color[..., 3] > 0.5, color[..., :3]
        color[self.folds() & edge] = cut.rgb(fold)
        out = self.style.outside if outside is None else outside
        into = self.style.inside if inside is None else inside
        covered = cut.grown(edge, round(out * self.scale)) if out else edge
        outlined = covered & ~edge
        if into:
            outlined |= edge & cut.grown(~edge, round(into * self.scale))
        color[outlined] = cut.rgb(line)
        return color, covered * solid

    def save(self, name, layers):
        """Lays layers over each other, the first the lowest, and writes them large and at the game's size."""
        color, alpha = np.zeros_like(layers[0][0]), np.zeros_like(layers[0][1])
        for over, its in layers:
            color = over * its[..., None] + color * (1.0 - its[..., None])
            alpha = its + alpha * (1.0 - its)

        def written(path, color, alpha):
            whole = np.repeat(alpha[..., None], 3, axis=2)
            cut.save(path, np.divide(color, whole, out=np.zeros_like(color), where=whole > 1e-9), alpha)

        written(self.out / "large" / f"{name}.png", color, alpha)
        written(self.out / f"{name}.png", cut.mean(color, self.scale), cut.mean(alpha, self.scale))
        print(f"{name}: done")

    def press(self, groups, report):
        """Writes the long shadow of some layers in some views, each `name: (view, layers)`, every group on a canvas of
        its own, and the report. The anchor is the middle of the picture's bottom row. Afterwards the scene is gone."""
        folder = self.out / "shadow"
        folder.mkdir(exist_ok=True)
        long = police.script(police.SHADOWS, "shadows")
        press = long.without_its_last_line(long.WALKER / "shadow.py", "shadow")
        pressed = []
        for named in groups:
            shapes = {}
            for name, (view, layers) in named.items():
                self.show(layers)
                self.root.rotation_euler = (0.0, 0.0, math.radians(self.views[view][0]))
                points, faces = press.pressed(self.root, False, long.LENGTH)
                up = self.views[view][3] / press.walker.DOWN
                shapes[name] = [(x, y + up, z) for x, y, z in points], faces
            pressed.append(shapes)
        for shapes in pressed:
            made = long.render_all(press, shapes, folder)
            for name in shapes:
                report.setdefault("shadow", {})[name] = {"canvas": made["canvas"], "anchor": made["anchor"]}
        (self.out / "report.json").write_text(json.dumps(report, indent=1) + "\n", encoding="utf-8")


def options(name, about):
    """The options the two scripts share."""
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(prog=name, description=about, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--scale", type=int, default=16, help="times the game's size it is rendered at (16)")
    parser.add_argument("--blend", type=Path, help="also save the scene as this .blend file")
    made = parser.parse_args(given)
    made.out = made.out.resolve()
    return made
