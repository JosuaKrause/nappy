"""Opens the doors of the vehicles that let somebody out, and renders each door on its way.

    blender --background --factory-startup --python doors.py -- --vehicle fire_truck --out DIR

Run by Blender, with nothing installed beside it. The fire truck, the riot van, the unmarked van and the police car are
built by their own scripts, run from their own folders, and nothing of them is copied. The two vans can slide a door
already; here it goes a part of its way, and heading up the picture the two doors at their back turn on their outer edges
instead. The fire truck and the police car have doors that are painted on, so here the front ones are cut out of the
finished model with all that lies on them and turned about their front edges, with the room one sees behind.

A vehicle that lets somebody out stands along its street, so it is rendered heading east, west, south and north and not
aslant; `--view` also takes the four headings between, where the fire truck shows who sits in it, shut. DIR gets
`<vehicle>_<heading>.png`, the vehicle shut, and `<vehicle>_<heading>_<side>_<door>_<n>.png`, the same with that
door on its way: one picture, open, of a door on hinges and three of one that slides, the last of them open. `whole.json`
says how each canvas lies on the shut vehicle's own. `patches.py` cuts out of them what the game would draw.
"""

import argparse
import json
import math
import sys
import types
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
LEFT, RIGHT = 1.0, -1.0
SIDES = {"left": LEFT, "right": RIGHT}
NEAR = {"east": "right", "west": "left"}  # the side toward the viewer
OPEN = 70.0  # how far a door on hinges opens, in degrees
SLIDING = 3  # the pictures of a sliding door, as `VehicleDoor.SLIDE_PICTURES`
SIZE = 1.9  # the police car's, of the size its own script gives it: the size it is planned at beside the people
ROOM = {"side": (0, 14), "end": (24, 12), "aslant": (0, 0)}  # what a canvas grows by: both sides, and below
LINING, DARK, EDGE = "565b66", "2a2725", "3b2d32"


def script(folder, name, called=None, closing="main()\n"):
    """Another script as a module, without the lines that run it."""
    path = EVIDENCE / folder / f"{name}.py"
    module = types.ModuleType(called or name)
    module.__file__ = str(path)
    sys.modules[module.__name__] = module
    text = path.read_text(encoding="utf-8")
    assert text.endswith(closing), path.name
    exec(compile(text.removesuffix(closing), str(path), "exec"), module.__dict__)
    return module


# --------------------------------------------------------------------------- a door on hinges ---


def bounds(thing):
    return [(min(axis), max(axis)) for axis in zip(*(vertex.co for vertex in thing.data.vertices), strict=True)]


def within(thing, along, up, out):
    """Whether a piece lies wholly on a door: along the side, up it, and no further in than `out` from the middle."""
    (x0, x1), (y0, y1), (z0, z1) = bounds(thing)
    inner = min(abs(y0), abs(y1))
    return along[0] - 0.4 < x0 and x1 < along[1] + 0.4 and up[0] - 0.4 < z0 and z1 < up[1] + 0.4 and inner > out


class Hinged:
    """A door cut out of a finished vehicle's side: the pieces of its leaf, and the edge it hangs on."""

    def __init__(self, car, root, side, along, up, half, thick):
        self.car, self.root, self.side, self.along, self.up = car, root, side, along, up
        self.half, self.thick, self.leaf = half, thick, []

    def flat(self, code):
        return self.car.material(code, code, flat=True)

    def box(self, name, along, out, up, code, lined=False):
        """A box on this side, `out` from the vehicle's middle."""
        near, far = sorted(self.side * at for at in out)
        return self.car.box(
            name, (along[0], near, up[0]), (along[1], far, up[1]), self.flat(code), self.root, lined=lined
        )

    def cut(self, skin, cutter, keep=False):
        """Takes the cutter out of a skin, or with `keep` all but the cutter."""
        cutter.hide_render = True
        made = skin.modifiers.new(cutter.name, "BOOLEAN")
        made.operation, made.solver, made.object = "INTERSECT" if keep else "DIFFERENCE", "EXACT", cutter
        made.material_mode = "TRANSFER"

    def cutter(self, along, out, up, code):
        return self.box("arch_doorway", along, out, up, code)

    def settle(self, thing):
        """Makes the cuts part of a piece."""
        bpy.context.view_layer.update()
        graph = bpy.context.evaluated_depsgraph_get()
        mesh = bpy.data.meshes.new_from_object(thing.evaluated_get(graph))
        thing.modifiers.clear()
        thing.data = mesh

    def take(self, skins):
        """Lifts the door's own piece out of each skin. The skins are cut by whoever calls."""
        out = self.half - self.thick, self.half + 6.0
        for skin in skins:
            piece = skin.copy()
            piece.data = skin.data.copy()
            piece.name = "leaf"
            bpy.context.collection.objects.link(piece)
            self.cut(piece, self.cutter(self.along, out, self.up, LINING), keep=True)
            self.settle(piece)
            if piece.data.vertices:
                self.leaf.append(piece)
            else:
                bpy.data.objects.remove(piece)

    def gather(self, bands, out):
        """Moves the small pieces on the door over to its leaf, and cuts in two what runs on past it."""
        (x0, x1), (z0, z1) = self.along, self.up
        for thing in list(self.root.children):
            stem = thing.name.split(".")[0]
            if thing in self.leaf or stem.startswith("arch") or thing.type != "MESH":
                continue
            (a0, a1), (y0, y1), (b0, b1) = bounds(thing)
            if (y0 + y1) * self.side <= 0.0:
                continue
            if within(thing, self.along, self.up, out):
                self.leaf.append(thing)
            elif stem in bands and a0 < x1 and a1 > x0 and b0 < z1 and b1 > z0:
                stuff = thing.data.materials[0]
                for p0, p1, on in (
                    (a0, min(a1, x0), False),
                    (max(a0, x0), min(a1, x1), True),
                    (max(a0, x1), a1, False),
                ):
                    if p1 - p0 > 0.05:
                        made = self.car.box(stem, (p0, y0, b0), (p1, y1, b1), stuff, self.root, lined=False)
                        if on:
                            self.leaf.append(made)
                bpy.data.objects.remove(thing)

    def turn(self, degrees):
        """Opens it: the leaf turns about its front edge, its rear edge outward."""
        hinge = Vector((self.along[1], self.side * self.half, 0.0))
        way = Matrix.Rotation(math.radians(degrees) * -self.side, 4, "Z")
        for piece in self.leaf:
            piece.name = f"leaf_{piece.name}"
            piece.data.transform(Matrix.Translation(hinge) @ way @ Matrix.Translation(-hinge))


# -------------------------------------------------------------------------------- the vehicles ---


class FireTruck:
    """The front door on either side, on hinges. With `seated` two men sit in front, in the coat and the helmet of those who
    stand outside. The crew's doors behind stay as they are painted: whoever sits there gets out behind the truck."""

    name = "fire_truck"
    # The colors of `firefighter.py` (burning-building-firefighters), a little darker, as the cab is.
    COAT, SLEEVE, TROUSERS, BAND = "3f3e46", "36353d", "34333c", "afc72b"
    HELMET, SHIELD, SKIN, GLOVE = "2c2b31", "8c342a", "c79a6e", "957a53"

    def __init__(self, seated):
        self.its = script("brisk-toad-a-larger-fire-truck-2026-12-21", "fire_truck", "larger_truck")
        self.its.crew = self.crew
        self.car, self.van, self.seated = self.its.car, self.its.van, seated
        self.views = {way: self.its.CANVASES[way] for way in WAYS + ASLANT}
        self.car.set_up = self.its.mail.lined(self.car.set_up)
        self.cut_arches = self.its.arches

    def crew(self, root):
        """The driver and the man beside him, on the seats of the truck's own script and so low that one sees the helmet."""
        its = self.its
        floor = its.ROOM[3] - 5.5

        def piece(low, high, code):
            its.piece("seated", (low[0], low[1], floor + low[2]), (high[0], high[1], floor + high[2]), code, root)

        def round_piece(code, heights, y):
            rings = [[Vector((67.0 + a, y + b, floor + z)) for a, b in its.mail.round_field(r, 16)] for z, r in heights]
            self.van.unlined(self.car.loft("seated", rings, its.flat(code), root))

        for y in (17.0, -17.0):
            piece((63.5, y - 6.0, 10.0), (70.0, y + 6.0, 22.0), self.COAT)
            piece((63.3, y - 6.2, 15.8), (70.2, y + 6.2, 17.6), self.BAND)
            for out in (-1.0, 1.0):
                near, far = sorted((y + out * 1.0, y + out * 5.0))
                piece((68.0, near, 10.0), (79.0, far, 13.6), self.TROUSERS)
                piece((76.0, near, 5.6), (79.6, far, 10.0), self.TROUSERS)
                piece((75.8, near - 0.1, 7.4), (79.8, far + 0.1, 9.0), self.BAND)
                arm = y + out * 5.4
                piece((66.0, arm - 1.6, 14.0), (75.0, arm + 1.6, 17.4), self.SLEEVE)
                piece((71.6, arm - 1.8, 13.8), (73.4, arm + 1.8, 17.6), self.BAND)
                piece((75.0, arm - 1.4, 14.2), (77.2, arm + 1.4, 17.2), self.GLOVE)
            round_piece(self.SKIN, ((21.6, 2.6), (24.0, 3.7), (28.6, 3.9)), y)
            round_piece(self.HELMET, ((27.6, 6.2), (28.6, 6.2), (28.8, 4.7), (31.6, 4.4), (33.4, 2.6)), y)
            piece((71.2, y - 1.4, 28.9), (72.2, y + 1.4, 32.0), self.SHIELD)
            for x in (64.4, 68.0):
                piece((x, y - 4.9, 29.2), (x + 2.2, y + 4.9, 31.0), self.BAND)
            piece((62.0, y - 2.4, 29.2), (62.7, y + 2.4, 31.0), self.BAND)

    def build(self, opened, share):
        its, made = self.its, []

        def arches(root, skins):
            self.cut_arches(root, skins)
            for side, _door in opened:
                leaf = Hinged(self.car, root, SIDES[side], its.FRONT_DOOR, its.DOOR_UP, its.HALF, 1.6)
                leaf.take(skins[:2])
                made.append(leaf)
            for leaf in made:
                inner, floor = its.HALF - 1.7, its.ROOM[3]
                doorway = leaf.cutter(leaf.along, (inner, its.HALF + 6.0), leaf.up, DARK)
                well = leaf.cutter(leaf.along, (its.HALF - 9.0, its.HALF + 6.0), (leaf.up[0], floor + 0.1), DARK)
                for skin in skins[:2]:
                    leaf.cut(skin, doorway)
                    leaf.cut(skin, well)

        its.arches = arches
        root = its.build(self.seated)
        for leaf in made:
            (x0, x1), z0 = leaf.along, leaf.up[0]
            leaf.gather(("stripe",), its.HALF - 1.6)
            # The step half way up to the floor, the floor's worn edge, and on the leaf its lining and its dark edges.
            leaf.box("tread", (x0 + 0.6, x1 - 0.6), (its.HALF - 8.6, its.HALF - 0.6), (15.0, 16.0), its.STEEL)
            leaf.box("threshold", (x0 + 0.6, x1 - 0.6), (its.HALF - 9.4, its.HALF - 8.6), (27.4, 28.6), its.STEEL)
            for along in ((x0 - 0.1, x0 + 0.4), (x1 - 0.4, x1 + 0.1)):
                leaf.leaf.append(leaf.box("edge", along, (its.HALF - 1.7, its.HALF + 0.2), leaf.up, EDGE))
            inner = its.HALF - 2.1, its.HALF - 1.5
            leaf.leaf.append(leaf.box("lining", (x0 + 1.2, x1 - 1.2), inner, (z0 + 1.6, 41.6), LINING))
            leaf.leaf.append(
                leaf.box("pull", (x0 + 3.0, x1 - 6.0), (inner[0] - 0.8, inner[0]), (36.0, 37.6), its.BLACK)
            )
            leaf.turn(OPEN * share)
        return root


class Van:
    """A van whose own script slides the door on either side: it comes out of its opening first and then goes back. Heading up
    or down the picture that side is seen edge on and no opening shows, so there its two doors at the back open, on hinges:
    heading up one looks in at them, and heading down the van hides them."""

    BACK = 112.0  # how far each of the two at the back opens, in degrees

    def __init__(self, name, folder):
        self.name, self.its = name, script(folder, name)
        self.car, self.van = self.its.car, self.its.van
        self.views = {way: self.its.CANVASES[way] for way in WAYS}
        self.car.set_up = self.its.mail.lined(self.car.set_up)
        self.slide, self.out = self.its.SLIDE, self.its.OUT

    def build(self, opened, share):
        if opened and opened[0][1] == "back":
            return self.build_behind()
        self.its.SLIDE, self.its.OUT = self.slide * share, self.out * min(1.0, share / 0.2)
        assert len(opened) < 2
        return self.its.build(SIDES[opened[0][0]] if opened else None)

    def build_behind(self):
        """The van with both doors at the back open on the room its own script gives it, the daylight falling in there."""
        its, car = self.its, self.car
        # Neither side's door is open, and still it builds the room.
        root = its.build(1e-9)
        rear, (wide, low, top) = its.REAR, its.REAR_DOOR
        for stuff in bpy.data.materials:
            by = {node.type: node for node in stuff.node_tree.nodes} if stuff.node_tree else {}
            if {"MAP_RANGE", "SEPXYZ"} <= set(by):  # one that darkens with the way in from a side door
                far = by["MAP_RANGE"].inputs
                stuff.node_tree.links.new(by["SEPXYZ"].outputs["X"], far["Value"])
                far["From Min"].default_value, far["From Max"].default_value = rear, rear + 2 * its.HALF
        leaves = {}
        for side in (LEFT, RIGHT):
            leaf = leaves[side] = Hinged(car, root, side, (rear, rear), (low, top), wide, 1.4)
            for thing in list(root.children):
                stem = thing.name.split(".")[0]
                (_x0, x1), (y0, y1), (z0, z1) = bounds(thing)
                if stem in ("step", "sill_plate") and x1 > 0.0:
                    bpy.data.objects.remove(thing)  # of a side door
                elif (
                    not stem.startswith(("arch", "body", "exhaust", "bumper"))
                    and x1 < rear + 1.5
                    and side * (y0 + y1) > 0.0
                    and max(abs(y0), abs(y1)) < wide + 2.0
                    and z0 > low - 0.1
                    and z1 < top + 0.1
                ):
                    leaf.settle(thing)
                    leaf.leaf.append(thing)
        body = next(thing for thing in root.children if thing.name == "body")
        any_leaf = leaves[LEFT]
        way = car.box(
            "arch_way", (rear - 3.0, -wide, low), (its.ROOM_END + 0.5, wide, top), any_leaf.flat(DARK), root, False
        )
        any_leaf.cut(body, way)
        car.box(
            "threshold", (rear, -wide, low), (its.ROOM_END + 0.6, wide, low + 0.8), any_leaf.flat("8d8f94"), root, False
        )
        for side, leaf in leaves.items():
            near, far = sorted((side * 1.6, side * (wide - 2.0)))
            inner = rear + 1.4, rear + 2.0
            for y0, y1 in ((side * 0.4, side * 1.0), (side * (wide - 1.4), side * (wide - 0.8))):
                y0, y1 = sorted((y0, y1))
                leaf.leaf.append(
                    car.box(
                        "edge", (rear - 0.2, y0, low + 0.8), (rear + 1.5, y1, top - 0.8), leaf.flat(EDGE), root, False
                    )
                )
            leaf.leaf.append(
                car.box(
                    "lining", (inner[0], near, low + 2.4), (inner[1], far, top - 2.4), leaf.flat(LINING), root, False
                )
            )
            hinge = Vector((rear, side * wide, 0.0))
            turned = Matrix.Rotation(math.radians(self.BACK) * -side, 4, "Z")
            for piece in leaf.leaf:
                piece.name = f"leaf_{piece.name}"
                piece.data.transform(Matrix.Translation(hinge) @ turned @ Matrix.Translation(-hinge))
        return root


class PoliceCar:
    """One door a side on hinges, the front one, at the size the car is planned at."""

    name = "police_car"
    ALONG, UP = (-1.7, 5.6), (4.0, 10.8)  # the door below its window, in the units of the car's own script

    def __init__(self):
        self.wheels = script(
            "busy-koala-wheels-with-spokes-2026-12-14", "wheels", closing="options = arguments()\nmain()\n"
        )
        sized = script("how-big-the-vehicles-are-2026-12-14", "sized")
        self.police, build, half = self.wheels.model("police_car")
        self.car, self.sized = self.police.car, sized
        self.its_build, self.half = sized.grown(build, SIZE), half * SIZE
        self.views = {way: sized.canvas(self.car.VIEWS[way], SIZE) for way in WAYS}
        self.van = types.SimpleNamespace(cut=self.police.cut)

    def build(self, opened, share):
        root = self.its_build()
        self.closed = self.wheels.close(self.car, root, self.half)
        for side, _door in opened:
            self.open(root, SIDES[side], share)
        return root

    def open(self, root, side, share):
        car, s = self.car, SIZE
        (x0, x1), (z0, z1) = self.ALONG, self.UP
        along, up = (x0 * s, x1 * s), (z0 * s, z1 * s)
        leaf = Hinged(car, root, side, along, up, self.half, 1.1 * s)
        body = next(thing for thing in root.children if thing.name == "body")
        cabin = next(thing for thing in root.children if thing.name == "cabin")

        def half_at(z):
            """Half the cabin's width at a height."""
            foot, top = car.CABIN_FOOT[2], car.CABIN_TOP[2]
            return foot + (top - foot) * (z - car.BELT) / (car.ROOF - car.BELT)

        def slab(name, outline, out, code, shaded=False):
            """A plate along the cabin's leaning side, from `out[0]` to `out[1]` off it."""
            count = len(outline)
            points = [(x * s, side * (half_at(z) + lift) * s, z * s) for lift in out for x, z in outline]
            faces = [(i, (i + 1) % count, count + (i + 1) % count, count + i) for i in range(count)]
            faces += [tuple(range(count)), tuple(range(count, 2 * count))]
            stuff = car.material("leaf_paint", code) if shaded else leaf.flat(code)
            return car.add(name, points, faces, stuff, root, lined=shaded)

        leaf.take([body])
        frame = [(x0, 10.6), (x1, 10.6), (4.4, 17.0), (x0, 17.0)]
        way = slab("arch_way", frame, (-1.6, 3.0), DARK)
        doorway = leaf.cutter(along, (7.6 * s, self.half + 6.0), up, DARK)
        room = car.box(
            "arch_room", (-8.4 * s, -8.0 * s, 5.2 * s), (4.8 * s, 8.0 * s, 17.2 * s), leaf.flat(DARK), root, False
        )
        front = car.box(
            "arch_room", (4.0 * s, -8.0 * s, 5.2 * s), (8.0 * s, 8.0 * s, 10.2 * s), leaf.flat(DARK), root, False
        )
        for skin in (body, cabin):
            for cutter in (room, front, doorway, way):
                leaf.cut(skin, cutter)
        # The window goes with the door; what of it lies ahead of the hinges stays as a small pane.
        for thing in [t for t in root.children if t.name.split(".")[0] == "front_door"]:
            if bounds(thing)[1][0] * side > 0.0 or bounds(thing)[1][1] * side > 0.0:
                bpy.data.objects.remove(thing)
        slab("quarter", [(6.1, 11.84), (8.9, 11.84), (6.1, 15.1)], (0.0, 0.12), car.GLASS_DARK)
        leaf.gather(("strip", "door_panel", "sill"), 7.0 * s)
        leaf.leaf.append(slab("leaf", frame, (-0.7, 0.0), self.police.PAINT, shaded=True))
        glass = [(x0 + 0.9, 11.84), (5.0, 11.84), (3.9, 16.1), (x0 + 0.9, 16.1)]
        leaf.leaf.append(slab("pane", glass, (-0.8, 0.12), car.GLASS_DARK))
        for at in ((x0 * s - 0.1, x0 * s + 0.6), (x1 * s - 0.6, x1 * s + 0.1)):
            leaf.leaf.append(
                leaf.box("edge", at, (self.half - 1.1 * s - 0.1, self.half + 0.2), (up[0], up[1] - 1.8), EDGE)
            )
        inner = self.half - 1.1 * s - 0.5, self.half - 1.1 * s
        leaf.leaf.append(
            leaf.box("lining", (along[0] + 1.0, along[1] - 1.0), inner, (up[0] + 1.0, up[1] - 2.0), LINING)
        )
        # What one sees through it: the sill, the floor, the seat, the dash and the steering wheel.
        leaf.box("threshold", along, (7.7 * s, self.half - 1.0), (4.4 * s, 4.8 * s), "8d8f94")
        leaf.box("floor", (-8.0 * s, 8.0 * s), (0.0, 7.9 * s), (5.2 * s, 5.4 * s), "1c1f25")
        leaf.box("seat", (-3.4 * s, 1.4 * s), (1.4 * s, 7.2 * s), (5.4 * s, 8.0 * s), "3c4658")
        leaf.box("seat", (-4.6 * s, -2.8 * s), (1.4 * s, 7.2 * s), (8.0 * s, 14.0 * s), "465268")
        leaf.box("dash", (5.6 * s, 8.0 * s), (0.0, 7.9 * s), (8.0 * s, 10.2 * s), "343b45")
        if side == LEFT:
            leaf.box("steering", (4.2 * s, 4.8 * s), (2.4 * s, 6.4 * s), (9.0 * s, 11.6 * s), "59626e")
        leaf.turn(OPEN * share)


WAYS, ASLANT = ("east", "west", "south", "north"), ("south-east", "south-west", "north-west", "north-east")
VEHICLES = {
    "fire_truck": lambda options: FireTruck(options.seated),
    "riot_van": lambda _options: Van("riot_van", "brisk-toad-riot-van-real-size-2026-12-21"),
    "unmarked_van": lambda _options: Van("unmarked_van", "brisk-toad-unmarked-van-real-size-2026-12-21"),
    "police_car": lambda _options: PoliceCar(),
}


# --------------------------------------------------------------------------------- the pictures ---


def whole(cut, car, scene, root, folder, scale):
    """The vehicle in one picture, as `parts()` of `parts.py` puts one together out of its parts."""
    style = cut.STYLES["street"]
    for thing in root.children:
        thing.hide_render = thing.name.startswith("arch")
    solid = cut.render(scene, folder / "solid.png", lines=False)[..., 3] > 0.5
    color = cut.render(scene, folder / "whole.png", True, cut.rgb(cut.LINE))[..., :3]
    line = cut.grown(solid, round(style.outside * scale)) & ~solid
    covered = solid | line
    line |= solid & cut.grown(~solid, round(style.inside * scale))
    color[line] = cut.rgb(cut.LINE)
    return cut.averaged(color, covered, scale)[::-1]


def states(vehicle):
    """What is open in one build, the headings it is rendered in, and how many pictures that has, the last of them open. In
    the views from the side the door on the far side stays shut: opened, a leaf would stand over the roof."""
    if isinstance(vehicle, Van):
        return [([(side, "side")], (way,), SLIDING) for way, side in NEAR.items()] + [
            ([("both", "back")], ("north",), 1)
        ]
    across = [([(side, "front")], (way,), 1) for way, side in NEAR.items()]
    return [*across, ([(side, "front") for side in SIDES], ("south", "north"), 1)]


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="doors.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--vehicle", required=True, choices=tuple(VEHICLES), help="which vehicle")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument(
        "--view", action="append", choices=WAYS + ASLANT, help="one heading (repeatable; the four along a street)"
    )
    parser.add_argument("--step", type=int, action="append", help="only this picture (repeatable; 0 is shut)")
    parser.add_argument("--seated", action="store_true", help="two men sit in front of the fire truck")
    parser.add_argument("--scale", type=int, default=16, help="times the game's size it is rendered at (16)")
    options = parser.parse_args(given)
    out, ways = options.out.resolve(), options.view or WAYS
    (out / "passes").mkdir(parents=True, exist_ok=True)

    vehicle = VEHICLES[options.vehicle](options)
    car, cut = vehicle.car, vehicle.van.cut
    style = cut.STYLES["street"]
    car.TONES, car.FOLD, car.OUTLINE = style.tones, style.fold, style.outside
    if not set(ways) <= set(vehicle.views):
        parser.error(f"{options.vehicle} is not rendered aslant")

    def room(way):
        return ROOM["side" if way in NEAR else "end" if way in WAYS else "aslant"]

    canvases = {}
    for way, (heading, wide, high, empty) in vehicle.views.items():
        beside, below = room(way)
        canvases[way] = (heading, wide + 2 * beside, high + below, empty + below)
    car.VIEWS = canvases

    def fresh(opened, share):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        return vehicle.build(opened, share)

    # The camera stands where it stands for the shut vehicle, whatever its open door reaches.
    rows = {}
    if options.vehicle == "police_car":
        bpy.ops.wm.read_factory_settings(use_empty=True)
        root = vehicle.its_build()
    else:
        root = fresh([], 0.0)
    for way in canvases:
        root.rotation_euler = (0.0, 0.0, math.radians(canvases[way][0]))
        rows[round(canvases[way][0])] = car.lowest_row(root, math.radians(car.PITCH))
    car.lowest_row = lambda thing, _pitch: rows[round(math.degrees(thing.rotation_euler.z))]

    def draw(opened, share, headings, called):
        headings = [way for way in headings if way in ways]
        if not headings:
            return
        root = fresh(opened, share)
        scene = car.set_up(options.scale)
        for way in headings:
            car.aim(scene, root, way, options.scale)
            picture = whole(cut, car, scene, root, out / "passes", options.scale)
            colour, alpha = picture
            cut.save(out / f"{called(way)}.png", colour, alpha)
            print("made", called(way), flush=True)

    def wanted(step):
        return not options.step or step in options.step

    if wanted(0):
        draw([], 0.0, tuple(canvases), lambda way: f"{vehicle.name}_{way}")
    for opened, headings, steps in states(vehicle):
        sides, doors = ("-".join(dict.fromkeys(names)) for names in zip(*opened, strict=True))
        for step in filter(wanted, range(1, steps + 1)):
            draw(
                opened,
                step / steps,
                headings,
                lambda way, s=sides, d=doors, n=step: f"{vehicle.name}_{way}_{s}_{d}_{n}",
            )
    report = {
        way: {
            "shut": list(vehicle.views[way][1:3]),
            "canvas": list(canvases[way][1:3]),
            "off": [room(way)[0], 0],
        }
        for way in canvases
    }
    (out / "whole.json").write_text(json.dumps(report, indent=1) + "\n", encoding="utf-8")


main()
