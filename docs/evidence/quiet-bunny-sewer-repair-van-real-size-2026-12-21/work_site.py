"""The work site at an end of a repair crew's van: the open manhole, the worker in it, and what guards it.

`build()` puts it under a vehicle's root, behind the van or in front of its nose, so that any crew's van can have
it; `repair_van.py` beside this file is the first to use it. Its parts are those of the photo
`docs/reference/repair-van-at-manhole-01.jpg`: a barrier of posts and striped bars with room round the hole, a round
steel rail over the hole, the iron cover and a coil of cable on the ground, and cones. The colors are those of today's
drawing (`art/events/repair_site.svg`, `repair_van_sewer.svg`). A unit is a pixel of the game, 25 to a metre.

The worker is the crowd's pedestrian (`walker.py`, speckled-magpie): its skeleton, body and head, in other clothes, as
large as the people walking by. `depth` is how much of him is below the ground. The camera, the light and the steps of
color are the other vehicles' (`van.py`, brisk-toad). Both scripts run from their own folders.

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
HAT, SKIN, SLEEVE, GLOVE, RUBBER, CABLE = "f2b53a", "d9a878", "4c5a4c", "3c463e", "2a2226", "33323a"
# The round rail of the photo is bare steel.
STEEL = "c9cac2"

# The hole is 0.84 m across, and a person fits through it.
HOLE, RIM = 10.5, 12.5  # the opening's radius and the outer one of the iron ring round it
RAIL, HOOPS = 12.0, (13.0, 27.0)  # the round rail's radius and how high its two hoops are: 1.08 m
POST, BAR_AT, BAR = 25.0, 18.0, 1.25  # how high a post is, how high its bar, and half the bar's thickness
# From the end of the van: where the posts, the hole, the cover, the coil and the cones are, x along it and y across.
POSTS, POSTS_OUT = (-13.0, -46.0), 25.0
MANHOLE, COVER, COIL = (-28.0, 8.6), (-24.5, -15.4), (-41.5, -15.0)
CONES = ((-53.7, 23.6), (-53.7, -23.6), (-4.6, -26.6))
END = -58.0  # how far from the van the last cone reaches
DEPTH = 25.0
BELOW = ("ground", "shaft")  # what lies in the ground and is no part of the picture's lowest row


def flat(code):
    return car.material(code, code, flat=True)


def shade(code, share):
    return "".join(f"{min(255, round(part * share)):02x}" for part in bytes.fromhex(code))


def skin(rings, sides, closed=True):
    """The faces of a skin over rings of points, with its two ends."""
    faces = [
        (r * sides + n, r * sides + (n + 1) % sides, (r + 1) * sides + (n + 1) % sides, (r + 1) * sides + n)
        for r in range(rings - 1)
        for n in range(sides)
    ]
    return [*faces, tuple(range(sides)), tuple((rings - 1) * sides + n for n in range(sides))] if closed else faces


class Place:
    """A spot under the root that pieces are built round, turned by `turned` degrees."""

    def __init__(self, root, at=(0.0, 0.0, 0.0), turned=0.0):
        self.root = root
        self.to = Matrix.Translation(at) @ Matrix.Rotation(math.radians(turned), 4, "Z")

    def solid(self, name, points, faces, stuff):
        return car.add(name, [self.to @ Vector(p) for p in points], faces, stuff, self.root, lined=False)

    def box(self, name, low, high, stuff):
        (x0, y0, z0), (x1, y1, z1) = low, high
        points = [(x, y, z) for z in (z0, z1) for x, y in ((x0, y0), (x1, y0), (x1, y1), (x0, y1))]
        faces = [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
        return self.solid(name, points, faces, stuff)

    def upright(self, name, middle, profile, stuff, sides=40, closed=True):
        """A thing turned on an upright axle through `middle`: `profile` gives radius and height, from below."""
        around = [math.tau * n / sides for n in range(sides)]
        points = [(middle[0] + r * math.cos(a), middle[1] + r * math.sin(a), z) for r, z in profile for a in around]
        return self.solid(name, points, skin(len(profile), sides, closed), stuff)

    def on_axle(self, name, middle, along, profile, stuff, sides=40, closed=True):
        """The same on an axle that lies level, `along` being its way: `profile` gives radius and how far along it."""
        way = Vector(along).normalized()
        across, points = way.cross(Vector((0.0, 0.0, 1.0))), []
        for r, far in profile:
            for n in range(sides):
                a = math.tau * n / sides
                points.append(Vector(middle) + way * far + (across * math.cos(a) + Vector((0, 0, math.sin(a)))) * r)
        return self.solid(name, points, skin(len(profile), sides, closed), stuff)

    def pipe(self, name, path, radius, stuff, sides=14, ridge=0.0):
        """A round pipe or hose along a path. `ridge` is how much thinner every other point of it is."""
        points = [Vector(p) for p in path]
        rings, side = [], None
        for n, at in enumerate(points):
            way = (points[min(n + 1, len(points) - 1)] - points[max(n - 1, 0)]).normalized()
            if side is None:
                side = way.cross(Vector((0, 0, 1)) if abs(way.z) < 0.9 else Vector((1, 0, 0)))
            side = (side - way * side.dot(way)).normalized()
            up, wide = way.cross(side), radius - ridge * (n % 2)
            around = [math.tau * k / sides for k in range(sides)]
            rings += [at + (side * math.cos(a) + up * math.sin(a)) * wide for a in around]
        made = self.solid(name, rings, skin(len(points), sides), stuff)
        if not ridge:
            made.data.shade_smooth()
        return made


def smooth(points, steps=8):
    """A rounded path through the points (Catmull and Rom's curve)."""
    given = [Vector(p) for p in points]
    ends = [2 * given[0] - given[1], *given, 2 * given[-1] - given[-2]]
    path = []
    for a, b, c, d in zip(ends, ends[1:], ends[2:], ends[3:], strict=False):
        for t in (n / steps for n in range(steps)):
            path.append(
                0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t**2 + (3 * b - a - 3 * c + d) * t**3)
            )
    return [*path, given[-1]]


# -------------------------------------------------------------------------------- the hole ---


def hole(place):
    """The ground with the opening in it, the iron ring round that, the shaft under it and the rungs in its wall."""
    count, far = 64, 400.0
    rim = [(HOLE * math.cos(math.tau * n / count), HOLE * math.sin(math.tau * n / count), 0.0) for n in range(count)]
    edge = [(x * far / HOLE, y * far / HOLE, 0.0) for x, y, _z in rim]
    rings = [(n, (n + 1) % count, count + (n + 1) % count, count + n) for n in range(count)]
    ground = place.solid("ground", rim + edge, rings, flat(HOLLOW))
    # It hides what is behind it and is not there itself. The shadow's script passes over what is hidden here, and the
    # pictures' script shows every piece again.
    ground.is_holdout, ground.hide_render = True, True
    collar = [(HOLE, -0.2), (RIM, -0.2), (RIM, 0.5), (HOLE, 0.5), (HOLE, -0.2)]
    place.upright("ring", (0, 0), collar, flat(IRON_LIGHT), closed=False, sides=64)
    # The collar of the ring, then courses of brick, each darker than the one over it.
    courses = [(-0.2, -2.0, shade(IRON, 0.9)), (-2.0, -4.6, "4a3f3a"), (-4.6, -7.2, "382f2e"), (-7.2, -9.8, "292427")]
    for n, (top, low, code) in enumerate([*courses, (-9.8, -13.0, "1d1b20"), (-13.0, -24.0, HOLLOW)]):
        wide = HOLE + 0.4 + 0.06 * (n % 2)
        place.upright("shaft", (0, 0), [(wide, low), (wide, top)], flat(code), closed=False)
    place.upright("shaft_floor", (0, 0), [(HOLE + 0.5, -24.2), (HOLE + 0.5, -24.0)], flat(HOLLOW))
    for z in (-3.0, -7.0, -11.0):
        ends = [(-3.6, HOLE + 0.3), (-3.6, HOLE - 1.4), (3.6, HOLE - 1.4), (3.6, HOLE + 0.3)]
        place.pipe("shaft_rung", [(x, y, z) for x, y in ends], 0.45, flat(shade(IRON_LIGHT, 1.0 + z / 16.0)))


# ------------------------------------------------------------------------------- the guard ---


def round_rail(place, gap=70.0):
    """The steel rail over the hole: two hoops on four rods, all the way round but for the way in, which is `gap`
    degrees wide and toward the van. The rods stand between the four ways the game shows, so none crosses his face."""
    steel = car.material("rail", STEEL)

    def spot(degrees, z):
        return RAIL * math.cos(math.radians(degrees)), RAIL * math.sin(math.radians(degrees)), z

    for z in HOOPS:
        turn = [gap / 2.0 + (360.0 - gap) * n / 48.0 for n in range(49)]
        place.pipe("hoop", [spot(at, z) for at in turn], 0.8, steel)
    for at in (45.0, 135.0, 225.0, 315.0):
        place.pipe("rail_rod", [spot(at, 0.4), spot(at, HOOPS[1])], 0.75, steel)


def barrier(place):
    """Four posts on rubber feet, and a striped bar from post to post on the three sides that have no van."""
    yellow, stripe, rubber, cream = (car.material(code, code) for code in (YELLOW, STRIPE, RUBBER, CREAM))
    near, far = POSTS
    corners = [(near, -POSTS_OUT), (far, -POSTS_OUT), (far, POSTS_OUT), (near, POSTS_OUT)]
    for at in corners:
        place.upright("foot", at, [(3.6, 0.0), (3.5, 0.9), (1.8, 1.8), (1.4, 1.8)], rubber)
        place.upright("post", at, [(1.35, 1.6), (1.35, POST - 0.4), (0.9, POST)], yellow, sides=20)
        place.upright("post_band", at, [(1.45, 7.0), (1.45, 10.4)], cream, sides=20)
        place.upright("post_band", at, [(1.45, 21.2), (1.45, 23.2)], stripe, sides=20)
    for start, end in itertools.pairwise(corners):
        striped_bar(place, (*start, BAR_AT), (*end, BAR_AT), yellow, stripe)


def striped_bar(place, start, end, yellow, stripe):
    """A round bar with its stripes wound round it aslant."""
    start, end = Vector(start), Vector(end)
    way, long = (end - start).normalized(), (end - start).length
    place.pipe("bar", [start, end], BAR, yellow, sides=24)
    side, up, sides = way.cross(Vector((0, 0, 1))), Vector((0, 0, 1)), 24
    count = round(long / 7.0)
    for middle in (long * (n + 0.5) / count for n in range(count)):
        points = []
        for off in (-1.6, 1.6):
            for a in (math.tau * k / sides for k in range(sides)):
                along = middle + off + 1.1 * math.sin(a)
                points.append(start + way * along + (side * math.cos(a) + up * math.sin(a)) * (BAR + 0.07))
        place.solid("stripe", points, skin(2, sides, closed=False), stripe)


def cone(place, at):
    """A cone 0.72 m high on its square foot, with its two bands."""
    orange, cream = car.material("cone", ORANGE), car.material("cone_band", CREAM)
    x, y = at
    place.box("cone_foot", (x - 4.3, y - 4.3, 0.0), (x + 4.3, y + 4.3, 1.2), orange)

    def wide(z):
        return 3.4 - 2.5 * (z - 1.2) / 16.8

    place.upright("cone", at, [(wide(1.2), 1.2), (wide(18.0), 18.0), (0.5, 18.2)], orange, sides=28)
    for low, high in ((6.2, 9.6), (12.4, 14.4)):
        place.upright("cone_band", at, [(wide(low) + 0.08, low), (wide(high) + 0.08, high)], cream, sides=28)


def cover(place, at):
    """The cover, lifted off and lying on the ground: iron, with a raised edge, ribs and the holes to lift it by."""
    iron, light, dark = car.material("cover", IRON), flat(IRON_LIGHT), flat(HOLLOW)
    place.upright("cover", at, [(10.9, 0.0), (11.2, 0.5), (11.2, 2.0), (10.8, 2.3)], iron)
    place.upright("cover_edge", at, [(10.8, 2.3), (10.8, 2.6), (9.6, 2.6), (9.6, 2.3)], light, closed=False)
    for off in (-5.2, 0.0, 5.2):
        long = math.sqrt(9.2**2 - off**2)
        place.box("cover_rib", (at[0] - long, at[1] + off - 0.6, 2.2), (at[0] + long, at[1] + off + 0.6, 2.6), light)
    for side in (-1.0, 1.0):
        place.upright("cover_hole", (at[0] + side * 6.2, at[1] + 2.6), [(0.9, 2.2), (0.9, 2.4)], dark, sides=12)


def coil(place, at, code, turns=3, wide=5.6, thick=0.95):
    """A cable coiled on the ground, each round lying on and inside the one before, its end running off."""
    path = []
    for n in range(turns * 28 + 1):
        a = math.tau * n / 28
        out = wide - 0.45 * n / 28 + 0.3 * math.sin(a * 0.5)
        path.append((at[0] + out * math.cos(a), at[1] + out * math.sin(a), thick + 1.5 * n / 28))
    place.pipe("coil", path, thick, car.material("coil", code), sides=12)


# ------------------------------------------------------------------------------ the worker ---


def pose(_frame, _frames):
    """The walker's bones for somebody at work below him: the arms forward and down, the hands out of sight."""
    w, moves = walker, {}

    def move(name, start, to, turned):
        moves[name] = Matrix.Translation(to) @ turned @ Matrix.Translation(-Vector(start))

    moves["pelvis"] = Matrix.Identity(4)
    waist, neck = Vector((0, 0, w.HIP_REST + 2.0)), Vector((0, 0, w.NECK))
    move("chest", waist, waist, w.turn("Y", 3.0))
    move("head", neck, moves["chest"] @ neck, w.turn("Y", -4.0))
    for name, side in (("R", -1.0), ("L", 1.0)):
        for bone in ("thigh", "shin", "foot", "toes"):
            moves[f"{bone}.{name}"] = Matrix.Identity(4)
        shoulder = Vector((w.SHOULDER.x, side * w.SHOULDER.y, w.SHOULDER.z))
        elbow = shoulder - Vector((0, 0, w.UPPER_ARM))
        move(f"arm.{name}", shoulder, moves["chest"] @ shoulder, w.turn("Z", side * 4.0) @ w.turn("Y", -24.0))
        fore = w.turn("Z", side * -16.0) @ w.turn("Y", -44.0)
        move(f"forearm.{name}", elbow, moves[f"arm.{name}"] @ elbow, fore)
    return moves, {}, w.HIP_REST


# The worker's clothes keep less of their color the further down the hole they are: these shares between these heights.
DEPTHS, DAYLIGHT = (100.0, -0.1, -2.4, -100.0), (1.0, 0.5, 0.26)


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


def worker(place, depth):
    """The crowd's pedestrian in a hard hat and a vest, as still pieces under the root, looking along +x."""
    walker.pose = pose
    walker.HEADS = []  # the crowd's dark glasses, of which one lens under the brim reads as an eyepatch
    rig = walker.build()
    walker.key_walk(rig, 1)
    bpy.context.scene.frame_set(0)
    bpy.context.view_layer.update()
    graph = bpy.context.evaluated_depsgraph_get()
    colors = {"coat": ORANGE, "hem": ORANGE, "sleeve": SLEEVE, "hand": GLOVE, "face": SKIN, "ear": walker.EAR}
    wears, dark = {name: car.material(name, code) for name, code in colors.items()}, flat(walker.EYE)
    to = place.to @ Matrix.Translation((0.0, 0.0, -depth))
    for part in list(rig.children):
        name = part.name.split(".")[0]
        if name in wears:
            whole = bpy.data.meshes.new_from_object(part.evaluated_get(graph), depsgraph=graph)
            whole.transform(to)
            for (top, low), share in zip(itertools.pairwise(DEPTHS), DAYLIGHT, strict=True):
                stuff = wears[name] if share == 1.0 else flat(shade(colors[name], share))
                between(place.root, f"worker_{name}", whole, top, low, stuff)
    # The vest's band round the chest, pulled tight over the body.
    moves, here = pose(0, 1)[0], Place(place.root)
    here.to = to @ moves["chest"]
    around = [(math.cos(math.tau * n / 40), math.sin(math.tau * n / 40)) for n in range(40)]
    band = [(a * x, b * y, z) for z, a, b in ((26.4, 5.05, 6.3), (28.2, 4.8, 6.32)) for x, y in around]
    here.solid("vest_band", band, skin(2, 40, closed=False), flat(CREAM))
    here.to, top = to @ moves["head"], walker.HEAD
    for side in (-1.0, 1.0):
        turn = math.radians(side * 19.0)
        eye = 0.2 + 4.75 * math.cos(turn), 4.75 * math.sin(turn)
        profile = [(0.3, top - 0.4), (0.75, top + 0.1), (0.75, top + 1.1), (0.3, top + 1.6)]
        here.upright("eye", eye, profile, dark, sides=16)
    # The hard hat: a shell no wider than a head with a hat is, its brim, longer in front, and the ridge along the top.
    hat = car.material("hat", HAT)
    shell = [(5.15, 3.0), (5.0, 4.0), (4.4, 5.2), (3.4, 6.1), (1.8, 6.6), (0.0, 6.8)]
    crown = here.upright("hat", (-0.1, 0.0), [(r, top + 0.6 + z) for r, z in shell], hat, sides=48)
    crown.data.shade_smooth()
    brim = []
    for z in (2.9, 3.5):
        for a in (math.tau * n / 48 for n in range(48)):
            ahead = max(0.0, math.cos(a))
            out = 5.5 + 0.8 * ahead**2
            brim.append((-0.1 + out * math.cos(a), 5.5 * math.sin(a), top + 0.6 + z - 0.25 * ahead))
    here.solid("hat_brim", brim, skin(2, 48), hat)
    over = [(r, top + 0.7 + z) for r, z in shell[1:]]
    ridge = [(r - 0.1, 0.0, z) for r, z in over] + [(-r - 0.1, 0.0, z) for r, z in over[-2::-1]]
    here.pipe("hat_ridge", ridge, 0.5, hat)
    for part in [rig, *rig.children]:
        bpy.data.objects.remove(part)


# --------------------------------------------------------------------------- lines and all ---

FINE = 1200  # a thing of more points gets a coarser dark skin than itself


def rimmed(root, names, wide=0.45):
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
        if part.name.startswith((*BELOW, "arch")):
            continue
        shape = part.evaluated_get(graph)
        for at in (shape.matrix_world @ vertex.co for vertex in shape.data.vertices):
            if at.z >= -0.01:
                low = min(low, at.y * math.sin(pitch) + at.z * math.cos(pitch))
    return low


def build(root, end, ahead=False, coiled=CABLE, depth=DEPTH):
    """The site behind a van whose rear is at `end` along it, or the same turned half round, `ahead` of a van whose nose
    is there. The worker looks away from the van."""
    turned = 180.0 if ahead else 0.0
    site = Place(root, (end, 0.0, 0.0), turned)
    middle = Place(root, site.to @ Vector((*MANHOLE, 0.0)), turned)
    hole(middle)
    round_rail(middle)
    barrier(site)
    worker(Place(root, site.to @ Vector((MANHOLE[0] + 1.0, MANHOLE[1], 0.0)), turned + 180.0), depth)
    cover(site, COVER)
    coil(site, COIL, coiled)
    for at in CONES:
        cone(site, at)
