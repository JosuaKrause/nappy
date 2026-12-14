"""The work site a repair crew stands at: the open manhole, the worker in it, and what guards it.

`build()` puts it under a vehicle's root, so that any crew's van can stand beside it; `sewer_van.py` beside this file is
the first to use it. The parts of the site, after `docs/reference/repair-van-at-manhole-01.jpg`: a barrier of posts and
striped bars round three sides of the hole, a round steel rail over the hole that is open where the worker stands, the
iron cover on the ground beside it, a coil of hose or cable, and cones. The colors are those of today's drawing
(`art/events/repair_site.svg`, `repair_van_sewer.svg`).

The worker is the crowd's pedestrian (`walker.py`, speckled-magpie): its skeleton, its body and its head, with other
clothes, down in the hole to the waist. The camera, the light, the steps of color and the lines are those of the
delivery van (`van.py`, brisk-toad). Both run from their own folders, and nothing of them is copied.

**The hole is a real one.** A plane lies on the ground with the hole cut out of it. It is never seen itself, but hides
whatever is under the ground and not behind the opening: the shaft's brick wall, its rungs and the worker's legs.
"""

import itertools
import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(EVIDENCE / "brisk-toad-blender-delivery-van-2026-12-14"))

import van  # noqa: E402

car = van.car
walker = van.cut.trial_model(EVIDENCE / "speckled-magpie-blender-walker-2026-12-13" / "walker.py")

# Today's colors of the site: the frame and its bars, the cones and the vest, the cream of every band, the iron of the
# cover, the dark of the hole, the hat, the skin, the sleeve and the glove.
YELLOW, STRIPE, ORANGE, CREAM = "e8b64a", "c4503c", "e0843a", "e8ddc8"
IRON, IRON_LIGHT, HOLLOW = "58524d", "7a736c", "141419"
HAT, SKIN, SLEEVE, GLOVE, RUBBER = "f2b53a", "d9a878", "4c5a4c", "3c463e", "2a2226"
# The round rail of the photo is bare steel.
STEEL = "bdbdb2"

HOLE, RIM = 7.5, 8.4  # the opening's radius and the outer one of the iron ring round it
HALF_LONG, HALF_WIDE = 9.4, 8.6  # how far the barrier's posts stand from the middle of the hole
POST, BAR_AT, BAR = 12.6, 10.9, 1.05  # the height of a post, where its bar hangs, and half the bar's thickness
RAIL, RAIL_TOP = 8.1, 14.4
WAIST = 23.6  # the height of the walker's body that is level with the ground
BELOW = ("ground", "shaft")  # what lies in the ground and is no part of the picture's lowest row


def flat(code):
    return car.material(code, code, flat=True)


def shade(code, share):
    """A color, darker by that share."""
    return "".join(f"{min(255, round(part * share)):02x}" for part in bytes.fromhex(code))


class Place:
    """A spot under the root that pieces are built round, turned by `turned` degrees."""

    def __init__(self, root, at=(0.0, 0.0, 0.0), turned=0.0):
        self.root, self.at, self.turned = root, at, turned
        self.to = Matrix.Translation(at) @ Matrix.Rotation(math.radians(turned), 4, "Z")

    def solid(self, name, points, faces, stuff, lined=False):
        return car.add(name, [self.to @ Vector(p) for p in points], faces, stuff, self.root, lined)

    def box(self, name, low, high, stuff, lined=False):
        (x0, y0, z0), (x1, y1, z1) = low, high
        points = [(x, y, z) for z in (z0, z1) for x, y in ((x0, y0), (x1, y0), (x1, y1), (x0, y1))]
        faces = [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
        return self.solid(name, points, faces, stuff, lined)

    def turned_up(self, name, middle, profile, stuff, lined=False, sides=40, closed=True):
        """A thing turned on an upright axle through `middle`: `profile` gives radius and height, from below."""
        points = [
            (middle[0] + r * math.cos(math.tau * n / sides), middle[1] + r * math.sin(math.tau * n / sides), z)
            for r, z in profile
            for n in range(sides)
        ]
        return self.solid(name, points, skin(len(profile), sides, closed), stuff, lined)

    def on_axle(self, name, middle, along, profile, stuff, lined=False, sides=40, closed=True):
        """The same on an axle that lies level, `along` being its way: `profile` gives radius and how far along it."""
        way = Vector(along).normalized()
        across = way.cross(Vector((0.0, 0.0, 1.0)))
        points = []
        for r, far in profile:
            for n in range(sides):
                turn = math.tau * n / sides
                points.append(
                    Vector(middle) + way * far + (across * math.cos(turn) + Vector((0, 0, math.sin(turn)))) * r
                )
        return self.solid(name, points, skin(len(profile), sides, closed), stuff, lined)

    def pipe(self, name, path, radius, stuff, lined=False, sides=14, ridge=0.0):
        """A round pipe or hose along a path. `ridge` is how much thinner every other point of it is."""
        points = [Vector(p) for p in path]
        rings, side = [], None
        for n, at in enumerate(points):
            way = (points[min(n + 1, len(points) - 1)] - points[max(n - 1, 0)]).normalized()
            if side is None:
                side = way.cross(Vector((0, 0, 1)) if abs(way.z) < 0.9 else Vector((1, 0, 0)))
            side = (side - way * side.dot(way)).normalized()
            up, wide = way.cross(side), radius - ridge * (n % 2)
            rings += [
                at + (side * math.cos(math.tau * k / sides) + up * math.sin(math.tau * k / sides)) * wide
                for k in range(sides)
            ]
        made = self.solid(name, rings, skin(len(points), sides), stuff, lined)
        if not ridge:
            made.data.shade_smooth()
        return made

    def cut(self, target, cutter):
        """Takes a piece out of another, which wears the piece's color where it was cut. What only cuts is called an
        arch: the scripts this one runs show every other piece."""
        cutter.name = f"arch_{cutter.name}"
        cutter.hide_render = True
        taken = target.modifiers.new(cutter.name, "BOOLEAN")
        taken.operation, taken.solver, taken.object = "DIFFERENCE", "EXACT", cutter
        taken.material_mode = "TRANSFER"


def skin(rings, sides, closed=True):
    """The faces of a skin over rings of points, with its two ends."""
    faces = [
        (r * sides + n, r * sides + (n + 1) % sides, (r + 1) * sides + (n + 1) % sides, (r + 1) * sides + n)
        for r in range(rings - 1)
        for n in range(sides)
    ]
    return [*faces, tuple(range(sides)), tuple((rings - 1) * sides + n for n in range(sides))] if closed else faces


def smooth(points, steps=8):
    """A rounded path through the points (Catmull and Rom's curve)."""
    given = [Vector(p) for p in points]
    ends = [2 * given[0] - given[1], *given, 2 * given[-1] - given[-2]]
    path = []
    for a, b, c, d in zip(ends, ends[1:], ends[2:], ends[3:], strict=False):
        for n in range(steps):
            t = n / steps
            path.append(
                0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t**2 + (3 * b - a - 3 * c + d) * t**3)
            )
    return [*path, given[-1]]


# ------------------------------------------------------------------ the hole ---


def hole(place):
    """The ground with the opening in it, the iron ring round that, and the shaft under it."""
    count, far = 64, 120.0
    rim = [(HOLE * math.cos(math.tau * n / count), HOLE * math.sin(math.tau * n / count), 0.0) for n in range(count)]
    edge = [(x * far / HOLE, y * far / HOLE, 0.0) for x, y, _z in rim]
    rings = [(n, (n + 1) % count, count + (n + 1) % count, count + n) for n in range(count)]
    ground = place.solid("ground", rim + edge, rings, flat(HOLLOW))
    # It hides what is behind it and is not there itself. The shadow's script passes over what is hidden here, and the
    # pictures' script shows every piece again.
    ground.is_holdout, ground.hide_render = True, True
    place.turned_up(
        "ring", (0, 0), [(HOLE, -0.2), (RIM, -0.2), (RIM, 0.25), (HOLE, 0.25), (HOLE, -0.2)], flat(IRON_LIGHT),
        closed=False, sides=64,
    )  # fmt: skip
    # The collar of the ring, then courses of brick, each darker than the one over it.
    courses = [(-0.2, -1.6, shade(IRON, 0.9)), (-1.6, -3.6, "4a3f3a"), (-3.6, -5.6, "382f2e"), (-5.6, -7.6, "292427")]
    for n, (top, low, code) in enumerate([*courses, (-7.6, -10.0, "1d1b20"), (-10.0, -16.0, HOLLOW)]):
        wide = HOLE + 0.4 + 0.05 * (n % 2)
        place.turned_up("shaft", (0, 0), [(wide, low), (wide, top)], flat(code), closed=False)
    place.turned_up("shaft_floor", (0, 0), [(HOLE + 0.5, -16.2), (HOLE + 0.5, -16.0)], flat(HOLLOW))


def rungs(place, turn):
    """The iron steps down the wall of the shaft, at this many degrees round it."""
    way = Vector((math.cos(math.radians(turn)), math.sin(math.radians(turn)), 0.0))
    side = Vector((-way.y, way.x, 0.0))
    for z in (-2.4, -5.0, -7.6):
        ends = [way * (HOLE + 0.3) + side * 2.0, way * (HOLE - 0.9) + side * 2.0]
        path = [*ends, way * (HOLE - 0.9) - side * 2.0, way * (HOLE + 0.3) - side * 2.0]
        place.pipe("shaft_rung", [p + Vector((0, 0, z)) for p in path], 0.35, flat(shade(IRON_LIGHT, 1.0 + z / 12.0)))


# ----------------------------------------------------------------- the guard ---


def round_rail(place, open_at, gap):
    """The steel rail over the hole: hoops on upright rods, open for `gap` degrees round the way `open_at`."""
    steel = car.material("rail", STEEL)
    start, sweep = open_at + gap / 2.0, 360.0 - gap

    def spot(share, z):
        turn = math.radians(start + sweep * share)
        return RAIL * math.cos(turn), RAIL * math.sin(turn), z

    for z in (7.6, RAIL_TOP):
        place.pipe("hoop", [spot(n / 40.0, z) for n in range(41)], 0.6, steel)
    for n in range(5):
        place.pipe("rail_rod", [spot(n / 4.0, 0.2), spot(n / 4.0, RAIL_TOP)], 0.6, steel)


def barrier(place):
    """Four posts on rubber feet, and a striped bar from post to post on the three sides that have no van."""
    yellow, stripe, rubber, cream = (car.material(code, code) for code in (YELLOW, STRIPE, RUBBER, CREAM))
    corners = [(HALF_LONG, -HALF_WIDE), (HALF_LONG, HALF_WIDE), (-HALF_LONG, HALF_WIDE), (-HALF_LONG, -HALF_WIDE)]
    for x, y in corners:
        place.turned_up("foot", (x, y), [(2.3, 0.0), (2.2, 0.6), (1.2, 1.1), (0.9, 1.1)], rubber)
        place.turned_up("post", (x, y), [(1.0, 1.0), (1.0, POST - 0.3), (0.7, POST)], yellow, sides=20)
        place.turned_up("post_band", (x, y), [(1.1, 6.6), (1.1, 8.0)], cream, sides=20)
    for start, end in itertools.pairwise(corners):
        striped_bar(place, (*start, BAR_AT), (*end, BAR_AT), yellow, stripe)


def striped_bar(place, start, end, yellow, stripe):
    """A round bar with its stripes wound round it aslant."""
    start, end = Vector(start), Vector(end)
    way, long = (end - start).normalized(), (end - start).length
    place.pipe("bar", [start, end], BAR, yellow, sides=24)
    side, up, sides = way.cross(Vector((0, 0, 1))), Vector((0, 0, 1)), 24
    count = round(long / 4.6)
    for n in range(count):
        middle = long * (n + 0.5) / count
        points = []
        for off in (-1.0, 1.0):
            for k in range(sides):
                turn = math.tau * k / sides
                lean = off + 0.9 * math.sin(turn)
                points.append(
                    start + way * (middle + lean) + (side * math.cos(turn) + up * math.sin(turn)) * (BAR + 0.07)
                )
        place.solid("stripe", points, skin(2, sides, closed=False), stripe)


def cone(place, at):
    """A cone on its square foot, with its band."""
    orange, cream = car.material("cone", ORANGE), car.material("cone_band", CREAM)
    x, y = at
    place.box("cone_foot", (x - 3.0, y - 3.0, 0.0), (x + 3.0, y + 3.0, 0.9), orange)

    def wide(z):
        return 2.4 - 1.7 * (z - 0.9) / 9.0

    place.turned_up("cone", at, [(wide(0.9), 0.9), (wide(9.9), 9.9), (0.4, 10.1)], orange, sides=28)
    place.turned_up("cone_band", at, [(wide(4.4) + 0.06, 4.4), (wide(7.2) + 0.06, 7.2)], cream, sides=28)


def cover(place, at):
    """The cover, lifted off and lying on the ground: iron, with a raised edge, ribs and the holes to lift it by."""
    iron, light, dark = car.material("cover", IRON), flat(IRON_LIGHT), flat(HOLLOW)
    place.turned_up("cover", at, [(6.0, 0.0), (6.2, 0.4), (6.2, 1.5), (5.9, 1.7)], iron)
    place.turned_up("cover_edge", at, [(5.9, 1.7), (5.9, 1.95), (5.1, 1.95), (5.1, 1.7)], light, closed=False)
    for n in range(-1, 2):
        long = math.sqrt(4.9**2 - (2.5 * n) ** 2)
        place.box(
            "cover_rib", (at[0] - long, at[1] + 2.5 * n - 0.4, 1.6), (at[0] + long, at[1] + 2.5 * n + 0.4, 1.9), light
        )
    for side in (-1.0, 1.0):
        place.turned_up("cover_hole", (at[0] + side * 3.4, at[1] + 1.25), [(0.6, 1.6), (0.6, 1.74)], dark, sides=12)


def coil(place, at, code, turns=3, wide=4.4, thick=0.75):
    """A hose or a cable coiled on the ground, each round lying on and inside the one before, its end running off."""
    path = []
    for n in range(turns * 28 + 1):
        turn = math.tau * n / 28
        out = wide - 0.35 * n / 28 + 0.25 * math.sin(turn * 0.5)
        path.append((at[0] + out * math.cos(turn), at[1] + out * math.sin(turn), thick + 1.25 * n / 28))
    place.pipe("coil", path, thick, car.material("coil", code), sides=12)


# ---------------------------------------------------------------- the worker ---


def pose(_frame, _frames):
    """The walker's bones for somebody at work below him: the arms forward and down, the hands out of sight."""
    w = walker
    moves = {}

    def move(name, start, to, turned):
        moves[name] = Matrix.Translation(to) @ turned @ Matrix.Translation(-Vector(start))

    moves["pelvis"] = Matrix.Identity(4)
    waist, neck = Vector((0, 0, w.HIP_REST + 2.0)), Vector((0, 0, w.NECK))
    move("chest", waist, waist, w.turn("Y", 3.0))
    move("head", neck, moves["chest"] @ neck, w.turn("Y", -11.0))
    for name, side in (("R", -1.0), ("L", 1.0)):
        for bone in ("thigh", "shin", "foot", "toes"):
            moves[f"{bone}.{name}"] = Matrix.Identity(4)
        shoulder = Vector((w.SHOULDER.x, side * w.SHOULDER.y, w.SHOULDER.z))
        elbow = shoulder - Vector((0, 0, w.UPPER_ARM))
        upper = w.turn("Z", side * 4.0) @ w.turn("Y", -24.0)
        move(f"arm.{name}", shoulder, moves["chest"] @ shoulder, upper)
        fore = w.turn("Z", side * -16.0) @ w.turn("Y", -44.0)
        move(f"forearm.{name}", elbow, moves[f"arm.{name}"] @ elbow, fore)
    return moves, {}, w.HIP_REST


# The worker's clothes keep less of their color the further down the hole they are: these shares between these heights.
DEPTHS, DAYLIGHT = (100.0, -0.1, -1.8, -100.0), (1.0, 0.5, 0.26)


def between(root, name, whole, top, low, stuff):
    """What of a mesh lies between two heights, as a thing of its own under the root."""
    work = bmesh.new()
    work.from_mesh(whole)
    for height, way in ((top, 1.0), (low, -1.0)):
        every = [*work.verts, *work.edges, *work.faces]
        bmesh.ops.bisect_plane(work, geom=every, plane_co=(0, 0, height), plane_no=(0, 0, way), clear_outer=True)
    if work.faces:
        mesh = bpy.data.meshes.new(name)
        work.to_mesh(mesh)
        mesh.materials.clear()
        mesh.materials.append(stuff)
        made = bpy.data.objects.new(name, mesh)
        made.parent = root
        bpy.context.collection.objects.link(made)
        van.unlined(made)
    work.free()


def worker(place):
    """The crowd's pedestrian in a hard hat and a vest, as still pieces under the root, looking along +x."""
    walker.pose = pose
    # The crowd's dark glasses sit where his brim is, and what is left of them under it reads as an eyepatch.
    walker.HEADS = []
    rig = walker.build()
    walker.key_walk(rig, 1)
    bpy.context.scene.frame_set(0)
    bpy.context.view_layer.update()
    graph = bpy.context.evaluated_depsgraph_get()
    colors = {"coat": ORANGE, "hem": ORANGE, "sleeve": SLEEVE, "hand": GLOVE, "face": SKIN, "ear": walker.EAR}
    wears, dark = {name: car.material(name, code) for name, code in colors.items()}, flat(walker.EYE)
    to = place.to @ Matrix.Translation((0.0, 0.0, -WAIST))
    for part in list(rig.children):
        name = part.name.split(".")[0]
        if name in wears:
            whole = bpy.data.meshes.new_from_object(part.evaluated_get(graph), depsgraph=graph)
            whole.transform(to)
            for (top, low), share in zip(itertools.pairwise(DEPTHS), DAYLIGHT, strict=True):
                stuff = wears[name] if share == 1.0 else flat(shade(colors[name], share))
                between(place.root, f"worker_{name}", whole, top, low, stuff)
    # The vest's band and its two straps, pulled tight over the body.
    chest = pose(0, 1)[0]["chest"]
    here = Place(place.root)
    here.to = to @ chest
    cream, hat = flat(CREAM), car.material("hat", HAT)
    around = [(math.cos(math.tau * n / 40), math.sin(math.tau * n / 40)) for n in range(40)]
    here.solid(
        "vest_band",
        [(a * x, b * y, z) for z, a, b in ((24.9, 5.12, 6.12), (26.9, 4.97, 6.22)) for x, y in around],
        skin(2, 40, closed=False),
        cream,
    )  # fmt: skip
    # Two eyes, as far round from the nose as both stay in sight from either side he is seen from.
    here.to = to @ pose(0, 1)[0]["head"]
    for side in (-1.0, 1.0):
        turn = math.radians(side * 19.0)
        eye = (0.2 + 4.75 * math.cos(turn), 4.75 * math.sin(turn), walker.HEAD + 1.2)
        here.turned_up(
            "eye",
            eye,
            [(0.3, eye[2] - 1.0), (0.75, eye[2] - 0.5), (0.75, eye[2] + 0.5), (0.3, eye[2] + 1.0)],
            dark,
            sides=16,
        )
    # The hard hat: a shell over the hair's line, its brim, longer in front, and the ridge along the top.
    here.to = to @ pose(0, 1)[0]["head"]
    top = walker.HEAD
    shell = [(5.4, 3.2), (5.3, 4.4), (4.7, 5.8), (3.6, 6.9), (1.9, 7.6), (0.0, 7.8)]
    crown = here.turned_up("hat", (-0.1, 0.0), [(r, top + 0.7 + z) for r, z in shell], hat, sides=48)
    crown.data.shade_smooth()
    brim = []
    for z in (3.1, 3.7):
        for n in range(48):
            turn = math.tau * n / 48
            out = 5.9 + 0.7 * max(0.0, math.cos(turn)) ** 2
            brim.append(
                (-0.1 + out * math.cos(turn), 5.9 * math.sin(turn), top + 0.7 + z - 0.25 * max(0.0, math.cos(turn)))
            )
    here.solid("hat_brim", brim, skin(2, 48), hat)
    over = [(r, top + 0.8 + z) for r, z in shell[1:]]
    here.pipe(
        "hat_ridge", [(r - 0.1, 0.0, z) for r, z in over] + [(-r - 0.1, 0.0, z) for r, z in over[-2::-1]], 0.5, hat
    )
    for part in [rig, *rig.children]:
        bpy.data.objects.remove(part)


# A thing of more points than this gets a coarser skin than itself: the line shows none of them, the file holds both.
FINE = 1200


def rimmed(root, names, wide=0.34):
    """The dark line round the things of these names where they stand before others: a skin this much outside each,
    seen only from within, so that it shows round the thing and never over it."""
    line = car.material("rim line", car.LINE_INSIDE, flat=True)
    nodes, links = line.node_tree.nodes, line.node_tree.links
    out = next(node for node in nodes if node.type == "OUTPUT_MATERIAL")
    glow = next(node for node in nodes if node.type == "EMISSION")
    facing, clear, either = (nodes.new(f"ShaderNode{kind}") for kind in ("NewGeometry", "BsdfTransparent", "MixShader"))
    links.new(facing.outputs["Backfacing"], either.inputs["Fac"])
    links.new(glow.outputs[0], either.inputs[1])
    links.new(clear.outputs[0], either.inputs[2])
    links.new(either.outputs[0], out.inputs["Surface"])
    for part in [part for part in root.children if part.name.split(".")[0] in names]:
        mesh = part.data.copy()
        if len(mesh.vertices) > FINE:
            work = bmesh.new()
            work.from_mesh(mesh)
            bmesh.ops.remove_doubles(work, verts=work.verts[:], dist=0.45)
            work.to_mesh(mesh)
            work.free()
        points = [vertex.co + vertex.normal * wide for vertex in mesh.vertices]
        for vertex, at in zip(mesh.vertices, points, strict=True):
            vertex.co = at
        mesh.flip_normals()
        mesh.materials.clear()
        mesh.materials.append(line)
        made = bpy.data.objects.new("rim_line", mesh)
        made.parent = root
        bpy.context.collection.objects.link(made)
        van.unlined(made)


# What of the site stands before something else.
STANDING = {"post", "bar", "foot", "cone", "cone_foot", "cover", "hoop", "rail_rod", "coil", "hat", "hat_brim"}
STANDING |= {"worker_coat", "worker_sleeve", "worker_hand", "worker_face", "worker_hem"}


def lowest_row(root, pitch):
    """How low the picture reaches, in pixels from its middle, leaving out what is in the ground."""
    bpy.context.view_layer.update()
    graph = bpy.context.evaluated_depsgraph_get()
    low = math.inf
    for part in root.children:
        if part.name.startswith(BELOW) or part.name.startswith("arch"):
            continue
        shape = part.evaluated_get(graph)
        for vertex in shape.data.vertices:
            at = shape.matrix_world @ vertex.co
            if at.z >= -0.01:
                low = min(low, at.y * math.sin(pitch) + at.z * math.cos(pitch))
    return low


def build(root, at, faces=135.0, coiled="3c3f46"):
    """The site round its hole at `at`, with the van on its -y side. The worker looks `faces` degrees round from +x,
    and the round rail is open there. On the ground toward the van's front are the cover, a coil of hose or cable of
    the color `coiled`, and two cones."""
    place = Place(root, at)
    hole(place)
    rungs(place, 285.0)
    round_rail(place, faces, 200.0)
    barrier(place)
    # He stands at the back of the hole, so that one looks down into it in front of him.
    way = math.radians(faces)
    worker(Place(root, (at[0] - 1.9 * math.cos(way), at[1] - 1.9 * math.sin(way), at[2]), faces))
    cover(place, (17.2, 1.2))
    coil(place, (26.6, -1.0), coiled, wide=3.8)
    for spot in ((31.6, 3.2), (23.6, 7.2)):
        cone(place, spot)
    return place
