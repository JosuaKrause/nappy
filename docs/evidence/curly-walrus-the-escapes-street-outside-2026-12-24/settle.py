"""Puts the barricade's things onto the heap one wave after the other and lets each come to rest under its own weight, with Blender's rigid
bodies. What lies where then goes to `barricade_rest.json`, which `barricade.py` builds the heap from.

    blender --background --factory-startup --threads 4 --python-exit-code 1 --python settle.py -- --runs across [--seed N] [--to FILE]

Each thing has its own weight and is made of the boxes it is built of, so a chair's leg goes through the gap of a pallet. It is let go just
above what lies under it, turned as people throw it: the heavy ones flat, the chairs on their sides. While the heap grows two boards hold it
from the front and from behind; then they are taken away, a few more things go round its foot, and it settles until nothing moves. What has
rolled away or stands on its head by then is taken away and the rest settles again. The run prints what still moves, how high the crest of the
heap is every 15 units across the street, and what stands on its head.
"""

import argparse
import json
import math
import random
import sys
from pathlib import Path

import bpy
from mathutils import Euler, Matrix, Vector
from mathutils.bvhtree import BVHTree

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))

import beside  # noqa: E402, F401
import barricade  # noqa: E402
from street import ACROSS_WALL, UP_WALL  # noqa: E402

METER = 1 / 35.0  # a door is 68 units high, two meters
HERS = 60.0  # how high she is
DEEP = 36.0  # half of how far the heap reaches along the street while the boards hold it
LONG = {"mattress", "small mattress", "board", "short board", "carpet", "blue carpet"}
# What goes on the heap, wave by wave. A turn is (about u, about v) in degrees; the turn about the upright is by chance.
FLAT, FACE, BACK, SIDE, ONSIDE = (0, 0), (90, 0), (-90, 0), (0, 90), (0, -90)
HEAVY = [("wardrobe", FACE), ("fridge", BACK), ("dumpster", FLAT), ("sofa", FLAT), ("white wardrobe", FACE), ("dresser", BACK), ("washer", FLAT), ("stove", FLAT),
         ("fridge", SIDE), ("dark dresser", FLAT), ("armchair", BACK), ("washer", SIDE), ("wardrobe", SIDE)]  # fmt: skip
MIDDLE = [("table", (76, 0)), ("door 1", (68, 0)), ("mattress", (62, 0)), ("shelves", FACE), ("pallet", (64, 0)), ("small table", (90, 0)), ("headboard", (24, 0)), ("door 2", (64, 0)),
          ("small mattress", (58, 0)), ("armchair", (90, 0)), ("pallet", (20, 0)), ("dresser", (-70, 0)), ("bicycle", (62, 0)), ("door 3", (74, 0)), ("table", (104, 0)), ("carpet", (0, 14))]  # fmt: skip
SMALL = [("chair", ONSIDE), ("tire", FLAT), ("crate", FLAT), ("bin", SIDE), ("dark chair", SIDE), ("tire", (55, 0)), ("drawer", (30, 0)), ("board", (0, 12)), ("white chair", (90, 0)),
         ("suitcase", (80, 0)), ("tire", FLAT), ("short board", (0, 25)), ("crate", (0, 40)), ("chair", (100, 10)), ("blue carpet", (0, 20)), ("bin", (0, 70)), ("drawer", FLAT),
         ("dark chair", ONSIDE), ("tire", (70, 0)), ("board", (0, -14))]  # fmt: skip
# How many heavy things lie below, and how high what is put on may reach: a thing that finds no place lower than that stays away.
BELOW = {"across": 13, "up": 9}
HIGHEST = 86.0


def waves(runs, chance):
    """The things in the order they are brought: the heavy ones, then what lies on them, then what fills the gaps."""
    heavy = [HEAVY[n % len(HEAVY)] for n in range(BELOW[runs])]
    first, more = chance.sample(MIDDLE, len(MIDDLE)), chance.sample(MIDDLE, len(MIDDLE))
    small = [thing for _ in range(3) for thing in chance.sample(SMALL, len(SMALL))]
    order = [heavy[:6], heavy[6:], first[:8], small[:8], first[8:], small[8:20], more[:8], small[20:32], small[32:44], small[44:]]
    return [wave for wave in order if wave]


class Thing:
    def __init__(self, kind, pose):
        self.kind, self.pose = kind, pose
        self.hits = barricade.made(kind).hits
        self.fixed = kind in ("car", "blue car")


def hull(points):
    """The faces of the smallest solid round the points, and the points it needs."""
    import bmesh

    work = bmesh.new()
    for p in points:
        work.verts.new(p)
    found = bmesh.ops.convex_hull(work, input=work.verts)
    bmesh.ops.delete(work, geom=[v for v in {*found["geom_interior"], *found["geom_unused"]} if isinstance(v, bmesh.types.BMVert)], context="VERTS")
    mesh = bpy.data.meshes.new("hull")
    work.to_mesh(mesh)
    work.free()
    return mesh


def body(name, mesh, kind, shape, mass=1.0, at=None):
    made = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(made)
    if at is not None:
        made.matrix_world = at
    bpy.context.view_layer.objects.active = made
    with bpy.context.temp_override(object=made, active_object=made, selected_objects=[made]):
        bpy.ops.rigidbody.object_add(type=kind)
    rigid = made.rigid_body
    rigid.collision_shape, rigid.mass, rigid.friction, rigid.restitution = shape, mass, 0.85, 0.0
    rigid.use_margin, rigid.collision_margin = True, 0.004
    rigid.linear_damping, rigid.angular_damping = 0.25, 0.45
    return made


def fence(low, high, friction=0.85):
    """A block nothing moves, from one corner to the other."""
    middle = Vector([(a + b) / 2 for a, b in zip(low, high, strict=True)])
    half = Vector(high) - middle
    points = [Vector((i * half.x, j * half.y, k * half.z)) * METER for i in (-1, 1) for j in (-1, 1) for k in (-1, 1)]
    body("fence", hull(points), "PASSIVE", "BOX", 1.0, Matrix.Translation(middle * METER)).rigid_body.friction = friction


def settled(things, wall, held, frames):
    """Lets everything fall for so many frames. How far each moved in the last half second comes back."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.fps = 60
    bpy.ops.rigidbody.world_add()
    scene.rigidbody_world.substeps_per_frame, scene.rigidbody_world.solver_iterations = 12, 40
    scene.rigidbody_world.point_cache.frame_end = frames + 2
    scene.frame_end = frames + 2
    far = 400
    fence((-far, -far, -40), (far, far, 0))
    for side in (-1, 1):
        fence((min(side * wall, side * (wall + 40)), -far, -5), (max(side * wall, side * (wall + 40)), far, 400))
        if held:
            fence((-far, min(side * DEEP, side * (DEEP + 30)), -5), (far, max(side * DEEP, side * (DEEP + 30)), 400), 0.2)
    made = []
    for n, thing in enumerate(things):
        mass = barricade.KINDS[thing.kind][1]
        where = thing.pose.copy()
        where.translation = where.translation * METER
        middle = sum((Vector(p) for part in thing.hits for p in part), Vector()) / sum(len(part) for part in thing.hits)
        parts = [hull([(Vector(p) - middle) * METER for p in part]) for part in thing.hits]
        put = where @ Matrix.Translation(middle * METER)
        kind = "PASSIVE" if thing.fixed else "ACTIVE"
        if len(parts) == 1:
            whole = body(f"{n}", parts[0], kind, "CONVEX_HULL", mass, put)
        else:
            whole = body(f"{n}", parts[0].copy(), kind, "COMPOUND", mass, put)
            for part in parts:
                child = body(f"{n} part", part, kind, "CONVEX_HULL", mass / len(parts))
                child.parent = whole
        made.append((whole, middle))
    bpy.context.view_layer.update()
    before = {}
    for frame in range(1, frames + 1):
        scene.frame_set(frame)
        if frame == frames - 30:
            before = {n: whole.matrix_world.translation.copy() for n, (whole, _m) in enumerate(made)}
    moved = []
    for n, (whole, middle) in enumerate(made):
        now = whole.matrix_world.copy()
        if not things[n].fixed:
            things[n].pose = Matrix.Translation(now.translation / METER) @ now.to_quaternion().to_matrix().to_4x4() @ Matrix.Translation(-middle)
        moved.append((now.translation - before[n]).length / METER)
    return moved


def tree(things):
    """All that lies there, to be felt from above and looked through."""
    points, faces = [], []
    for thing in things:
        for part in thing.hits:
            mesh = hull(part)
            first = len(points)
            points += [thing.pose @ v.co for v in mesh.vertices]
            faces += [tuple(first + i for i in face.vertices) for face in mesh.polygons]
            bpy.data.meshes.remove(mesh)
    return BVHTree.FromPolygons(points, faces) if points else None


def top(found, u, v):
    hit = found.ray_cast(Vector((u, v, 300.0)), Vector((0, 0, -1)))[0] if found else None
    return hit.z if hit else 0.0


def feelers(thing, turned):
    """Points on the thing's boxes, close enough that nothing slips between them."""
    spots = []
    for part in thing.hits:
        low, high = [min(p[k] for p in part) for k in range(3)], [max(p[k] for p in part) for k in range(3)]
        counts = [max(2, math.ceil((high[k] - low[k]) / 9) + 1) for k in range(3)]
        for i in range(counts[0]):
            for j in range(counts[1]):
                for k in range(counts[2]):
                    if i in (0, counts[0] - 1) or j in (0, counts[1] - 1) or k in (0, counts[2] - 1):
                        spots.append(turned @ Vector([low[a] + (high[a] - low[a]) * m / (counts[a] - 1) for a, m in enumerate((i, j, k))]))
    return spots


def let_go(things, kind, lean, wall, chance, layer, near=None, foot=0):
    """Where the thing goes: of many places the one where the heap is lowest, just over what lies there; none if that
    would be too high. `near` is where across the street it has to be, `foot` the side of the heap, -1 or 1, it leans on from outside."""
    thing, found, best = Thing(kind, Matrix()), tree(things), None
    for _ in range(140 if layer < 5 else 70):
        yaw = chance.choice((0, 90, 180, 270)) + chance.uniform(-14, 14) if layer < 5 else chance.uniform(0, 360)
        if kind in LONG:
            yaw = chance.uniform(-35, 35)
        turned = Euler((math.radians(lean[0]), math.radians(lean[1]), 0)).to_matrix().to_4x4()
        turned = Matrix.Rotation(math.radians(yaw), 4, "Z") @ turned
        spots = feelers(thing, turned)
        us, vs = [p.x for p in spots], [p.y for p in spots]
        if max(us) - min(us) > 2 * wall - 4 or max(vs) - min(vs) > 2 * DEEP - 1:
            continue
        u, v = chance.uniform(-wall + 1 - min(us), wall - 1 - max(us)), chance.uniform(-DEEP + 0.5 - min(vs), DEEP - 0.5 - max(vs))
        if near is not None:
            u = min(max(near + chance.uniform(-14, 14), -wall + 1 - min(us)), wall - 1 - max(us))
        if foot:
            v = foot * chance.uniform(DEEP + 4, DEEP + 13)
        over = [(top(found, p.x + u, p.y + v), p) for p in spots]
        lift = max(max(t - p.z for t, p in over), -min(p.z for p in spots)) + 1.0
        crown = lift + max(p.z for p in spots)
        cost = crown + 0.5 * lift + 0.25 * abs(v + (min(vs) + max(vs)) / 2) + chance.uniform(0, 4)
        if crown > HIGHEST + (12 if kind in LONG else 0):
            continue
        if best is None or cost < best[0]:
            best = (cost, Matrix.Translation((u, v, lift)) @ turned)
    if best is None:
        return None
    thing.pose = best[1]
    return thing


def looked_through(things, wall, high):
    """The share of the lines of sight along the street, below `high`, that nothing stands in; and the heap's lowest crest."""
    found = tree(things)
    lines = [(u, z) for u in range(int(-wall) + 3, int(wall) - 2, 3) for z in range(3, int(high), 3)]
    free = [(u, z) for u, z in lines if found.ray_cast(Vector((u, -300.0, z)), Vector((0, 1, 0)))[0] is None]
    crest = [max(top(found, u + k, v) for v in range(-60, 61, 4) for k in (0, 5, 10)) for u in range(int(-wall) + 3, int(wall) - 12, 15)]
    return len(free) / len(lines), crest


def wrongly(thing):
    """Whether a thing has rolled away from the heap, or stands on its head or its back as nobody would believe."""
    middle = thing.pose @ (sum((Vector(p) for part in thing.hits for p in part), Vector()) / sum(len(part) for part in thing.hits))
    turned = thing.pose.to_3x3()
    head_down = turned.col[2].z < -0.75 and ("chair" in thing.kind or "table" in thing.kind or thing.kind in ("sofa", "bicycle", "stove", "washer", "dumpster"))
    return abs(middle.y) > 62 or middle.z < 0 or head_down


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(prog="settle.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--runs", choices=("across", "up"), required=True, help="which way the street runs")
    parser.add_argument("--seed", type=int, default=3)
    parser.add_argument("--to", type=Path, default=barricade.REST, help="the file it goes to, beside what is in it")
    options = parser.parse_args(argv)
    wall = (UP_WALL if options.runs == "up" else ACROSS_WALL) - 1.0
    chance = random.Random(options.seed)
    things = [Thing("car", Matrix.Rotation(math.radians(-3.0), 4, "Z"))]
    if options.runs == "across":
        things[0].pose = Matrix.Translation((46.0, 0, 0)) @ things[0].pose
        things.append(Thing("blue car", Matrix.Translation((-44.0, 2.0, 0)) @ Matrix.Rotation(math.radians(176.0), 4, "Z")))
    for layer, wave in enumerate(waves(options.runs, chance)):
        for kind, lean in wave:
            thing = let_go(things, kind, lean, wall, chance, layer)
            if thing:
                things.append(thing)
        settled(things, wall, True, 110)
        free, crest = looked_through(things, wall, HERS * 0.7)
        print(f"wave {layer}: {len(things)} things, looked through {free:.3f}, crest {min(crest):.0f} to {max(crest):.0f}", flush=True)
    for turn in range(14):  # where the heap is still lower than she is, more goes on
        _free, crest = looked_through(things, wall, HERS)
        low = min(range(len(crest)), key=crest.__getitem__)
        if crest[low] > HERS + 5:
            break
        kind, lean = chance.choice(MIDDLE if turn % 2 == 0 else SMALL)
        thing = let_go(things, kind, lean, wall, chance, 6, -wall + 8 + 15 * low)
        if thing:
            things.append(thing)
            settled(things, wall, True, 70)
    settled(things, wall, False, 240)
    for n, (kind, lean) in enumerate([*chance.sample(SMALL, 12), ("pallet", (48, 0)), ("pallet", (56, 0)), ("small table", (80, 0))]):  # and round its foot what found no place on it
        thing = let_go(things, kind, lean, wall, chance, 6, None, (-1, 1)[n % 2])
        if thing:
            things.append(thing)
    for _ in range(7):
        moved = settled(things, wall, False, 240)
        wrong = [n for n, thing in enumerate(things) if not thing.fixed and wrongly(thing)]
        print("moves", [(things[n].kind, round(m, 1)) for n, m in enumerate(moved) if m > 0.4], "taken away", [things[n].kind for n in wrong], flush=True)
        things = [thing for n, thing in enumerate(things) if n not in wrong]
        if not wrong and max(moved) < 0.4:
            break
    free, crest = looked_through(things, wall, HERS * 0.7)
    print(f"at rest: looked through {free:.4f}, crest", [round(c) for c in crest])
    reach = [(p @ Vector(q)).y for t in things for p in (t.pose,) for part in t.hits for q in part]
    print("reach", round(min(reach)), round(max(reach)))
    heads = [t.kind for t in things if ("chair" in t.kind and t.pose.to_3x3().col[2].z < -0.8)]
    print("on their heads:", heads)
    table = json.loads(options.to.read_text()) if options.to.exists() else {}
    table[options.runs] = [[t.kind, *[round(t.pose[i][k], 4) for i in range(3) for k in range(4)]] for t in things]
    options.to.write_text("{\n" + ",\n".join(f' "{runs}": [\n' + ",\n".join("  " + json.dumps(row) for row in rows) + "\n ]" for runs, rows in table.items()) + "\n}\n")


if __name__ == "__main__":
    main()
