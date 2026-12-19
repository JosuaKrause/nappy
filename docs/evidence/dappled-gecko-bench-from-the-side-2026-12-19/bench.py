"""Models a park bench and the people on it, and renders them from the front, from both sides and from behind.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python-exit-code 1 --python bench.py -- --out DIR

The bench is built here, 48 pixels long, 1.92 m at the planned city's 25 pixels a meter. The camera, the light and the
way a thing is drawn are those of `corner.py` (sandy-penguin), which draws that city. Who sits on it is the crowd's
modelled pedestrian (`walker.py`, speckled-magpie, with the heads of teal-osprey's `walkers.py`): the same body, clothes
and face, its skeleton put into a seated pose. The bench faces +x and its length runs along y; its middle on the ground
is the origin.

Every picture of one view has one canvas and one ground point, so they are laid over each other as they are:
`bench_<way>.png`, then `sitter_<way>_<pose>_body.png` (the coat, in greys for the game to tint) and `_trim.png`, where
`<way>` is the way the bench faces on the map. What an arm rest or a slat hides of the person is cut out of the person's
pictures, so the bench needs no second picture in front of them. `bench_<way>_shadow.png` and
`sitter_<way>_<pose>_shadow.png` are the shadows, the second the bench's and the person's together.

`path.png` is the ground of the scene: a piece of a park with a path. `report.json` has the canvases and the ground the
model covers, pressed straight down onto the map. Somebody seated is 34 units high and the mother 46, so a cut just
over the mother's head would take nothing off.
"""

import argparse
import importlib.util
import itertools
import json
import math
import random
import sys
import types
from pathlib import Path

import bpy
from mathutils import Euler, Matrix, Vector

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent


def script(folder, name):
    """Another folder's script as a module, without the closing call of its own `main()`."""
    path = EVIDENCE / folder / f"{name}.py"
    made = types.ModuleType(name)
    made.__file__ = str(path)
    exec(compile(path.read_text(encoding="utf-8").removesuffix("\nmain()\n"), str(path), "exec"), made.__dict__)
    return made


corner = script("sandy-penguin-the-corner-at-peoples-scale-2026-12-14", "corner")
spec = importlib.util.spec_from_file_location(
    "walkers", EVIDENCE / "teal-osprey-modelled-pedestrians-2026-12-13" / "walkers.py"
)
walkers = importlib.util.module_from_spec(spec)
spec.loader.exec_module(walkers)
walker = walkers.trial_model()

# The way the bench faces on the map: how far the model is turned, and the walker's view whose head it shows.
WAYS = {"south": (-90.0, "front"), "east": (0.0, "side"), "west": (180.0, "side"), "north": (90.0, "back")}
# Each view's canvas and the pixel of it over the middle of the bench on the ground.
CANVAS = {"south": ((60, 48), (30, 34)), "north": ((60, 48), (30, 34))}
CANVAS |= dict.fromkeys(("east", "west"), ((44, 56), (22, 36)))
SHADOW_CANVAS = {"south": ((84, 44), (52, 18)), "north": ((84, 44), (52, 18))}
SHADOW_CANVAS |= dict.fromkeys(("east", "west"), ((64, 60), (40, 24)))

PATH = (264, 264, 40)  # the piece of park the scene stands on and the width of its path

# ---------------------------------------------------------------- the bench ---

HALF = 24.0  # half its length, in units of 4 cm
ENDS = 22.2  # where the two end frames stand
THICK = 0.9
# The slats in the profile: the middle of each, how it is tilted, in degrees, and its width.
SEAT = [
    (6.4, 9.5, -24.0, 1.9),
    (3.9, 9.9, -2.0, 2.05),
    (1.4, 9.8, 5.0, 2.05),
    (-1.1, 9.6, 5.0, 2.05),
    (-3.6, 9.4, 5.0, 2.05),
]
BACK = [(-6.2, 13.4, 110.0, 2.2), (-7.2, 16.2, 110.0, 2.2), (-8.2, 18.9, 110.0, 2.2), (-9.2, 21.6, 112.0, 2.4)]
SEAT_TOP, SEAT_FRONT = 10.2, 6.6


def back_rest(z):
    """How far ahead of the bench's middle the front of the back rest is at a height: its slats lie in one plane."""
    (x0, z0, tilt, _wide), (x1, z1, *_rest) = BACK[0], BACK[-1]
    return x0 + (x1 - x0) * (z - z0) / (z1 - z0) + THICK / 2.0 / math.sin(math.radians(tilt))


def plank(model, x, z, tilt, wide, y0, y1, color):
    """A slat along the bench, its width tilted in the profile, with its long edges planed off."""
    a = math.radians(tilt)
    along, out = Vector((math.cos(a), math.sin(a))), Vector((-math.sin(a), math.cos(a)))
    w, t, bevel = wide / 2.0, THICK / 2.0, 0.25
    ring = [(-w, -t), (w, -t), (w, t - bevel), (w - bevel, t), (-w + bevel, t), (-w, t - bevel)]
    points = [Vector((x, z)) + along * u + out * v for u, v in ring]
    model.prism(*([(p.x, y, p.y) for p in points] for y in (y0, y1)), color)


def bar(model, y, points, half, color="hoop"):
    """A bar of cast iron through points of the profile."""
    for (x0, z0), (x1, z1) in itertools.pairwise(points):
        model.stick((x0, y, z0), (x1, y, z1), half, color)
    for x, z in points[1:-1]:
        model.ball((x, y, z), (half * 1.1,) * 3, color)


def bench():
    """Nine slats on three frames of iron, with arm rests at both ends."""
    model = corner.Model()
    for n, (x, z, tilt, wide) in enumerate(SEAT):
        plank(model, x, z, tilt, wide, -HALF, HALF, "wood light" if n % 2 else "wood")
    for n, (x, z, tilt, wide) in enumerate(BACK):
        plank(model, x, z, tilt, wide, -HALF, HALF, "wood" if n % 2 else "wood light")
    for y in (-ENDS, 0.0, ENDS):
        bar(model, y, [(6.6, 0.4), (5.6, 4.0), (5.6, 8.6)], 0.75)
        bar(model, y, [(-8.0, 0.4), (-6.2, 4.0), (-4.9, 8.4), (-6.8, 13.0), (-9.8, 21.4)], 0.75)
        bar(model, y, [(5.6, 8.6), (2.0, 8.7), (-4.6, 8.3)], 0.6)
        for x in (6.6, -8.0):
            model.box((x - 1.5, y - 1.2, 0.0), (x + 1.5, y + 1.2, 0.6), "hoop")
        for x, z, tilt, _wide in SEAT + BACK:  # a bolt through each slat
            a = math.radians(tilt)
            at = (x - math.sin(a) * THICK / 2, y, z + math.cos(a) * THICK / 2)
            model.ball(at, (0.35, 0.35, 0.35), "zinc dark")
    for y in (-ENDS, ENDS):
        # The arm rest: iron that comes forward from the back, curls over the front and down to the seat.
        bar(model, y, [(-8.0, 15.8), (4.6, 16.2), (6.4, 15.6), (7.2, 14.0), (6.8, 12.0), (5.6, 8.8)], 0.8)
        model.box((-7.6, y - 1.3, 16.3), (5.2, y + 1.3, 17.2), "hoop")
    model.stick((0.0, -ENDS, 4.6), (0.0, ENDS, 4.6), 0.4, "hoop")
    for y in (-ENDS, 0.0, ENDS):
        model.stick((6.0, y, 4.6), (-5.8, y, 4.6), 0.4, "hoop")
    return model


def path(wide, long, lane):
    """A piece of a park: grass, and a path `lane` wide running up and down its middle, as `corner.py`'s park has."""
    model, chance, half = corner.Model(), random.Random(19), wide / 2
    model.ground(0, wide, 0, long, "grass")
    for _ in range(wide * long // 68):
        x, y = chance.randrange(2, wide - 5), chance.randrange(2, long - 3)
        color = chance.choice(("grass light", "grass light", "hedge"))
        model.ground(x, x + chance.choice((1, 2, 3)), y, y + 1, color, 0.1)
    for grow, color, up in ((1, "path joint", 0.4), (0, "path", 0.5)):
        model.ground(half - lane / 2 - grow, half + lane / 2 + grow, 0, long, color, up)
    for _ in range(lane * long // 60):  # gravel, trodden lighter and darker
        x, y = chance.randrange(int(half - lane / 2) + 1, int(half + lane / 2) - 3), chance.randrange(2, long - 3)
        model.ground(x, x + 2, y, y + 1, chance.choice(("path light", "path light", "path joint")), 0.6)
    return model


def turned(model, degrees):
    """The model turned about the line straight up through its middle."""
    made, turn = corner.Model(), Matrix.Rotation(math.radians(degrees), 4, "Z")
    for (color, flat, smooth), (points, faces) in model.parts.items():
        made.mesh([turn @ Vector(p) for p in points], faces, color, flat, smooth)
    return made


# ---------------------------------------------------------------- who sits on it ---

HIP = 2.9  # the hip joint over the seat
# Each pose: how far ahead of the bench's middle the hips are; how far the trunk and the head lean forward, in degrees;
# per leg where the ankle is, the way the knee points and how the foot is tipped; per arm where the wrist is and the way
# the elbow points. x ahead, y to the left.
POSES = {
    "rests": {
        "hip": -0.6,
        "lean": -15.0,
        "head": 0.0,
        "legs": {"R": ((9.4, -4.0, 1.9), (0.3, -0.15, 1.0), 0.0), "L": ((10.2, 4.2, 1.9), (0.3, 0.15, 1.0), 0.0)},
        "arms": {"R": ((5.7, -1.6, 14.2), (-0.6, -0.4, -1.0)), "L": ((5.3, 1.3, 13.8), (-0.6, 0.4, -1.0))},
    },
    "leans": {
        "hip": -0.5,
        "lean": 40.0,
        "head": 10.0,
        "legs": {"R": ((8.8, -5.0, 1.9), (0.3, -0.2, 1.0), 0.0), "L": ((9.6, 5.0, 1.9), (0.3, 0.2, 1.0), 0.0)},
        "arms": {"R": ((11.2, -1.9, 11.9), (-0.1, -0.6, -0.2)), "L": ((10.8, 1.8, 11.6), (-0.1, 0.6, -0.2))},
    },
    "crosses": {
        "hip": -0.6,
        "lean": -15.0,
        "head": 2.0,
        "legs": {"R": ((14.2, 1.6, 8.2), (0.2, -0.1, 1.0), -18.0), "L": ((9.2, 2.8, 1.9), (0.3, 0.1, 1.0), 0.0)},
        "arms": {"R": ((5.4, -4.8, 14.2), (-0.6, -0.6, -1.0)), "L": ((5.3, 2.7, 14.8), (-0.6, 0.5, -1.0))},
    },
}


def middle_joint(start, end, first, second, pole):
    """Where a limb of two bones bends, on the side of the straight line the pole points to."""
    reach = end - start
    length = reach.length
    if length >= first + second:
        raise SystemExit(f"a limb is {first + second:.1f} long and reaches {length:.1f}")
    along = (first**2 - second**2 + length**2) / (2.0 * length)
    way = reach.normalized()
    out = Vector(pole) - way * way.dot(Vector(pole))
    return start + way * along + out.normalized() * math.sqrt(first**2 - along**2)


def seated(how):
    """Every bone's move from the pedestrian's rest, as `walker.pose()` gives them."""
    moves, turn = {}, walker.turn

    def move(name, start, to, turned):
        moves[name] = Matrix.Translation(to) @ turned.to_4x4() @ Matrix.Translation(-start)

    def hung(start, end):
        return Vector((0.0, 0.0, -1.0)).rotation_difference(end - start).to_matrix()

    rest = walker.HIP_REST
    move("pelvis", Vector((0.0, 0.0, rest)), Vector((how["hip"], 0.0, SEAT_TOP + HIP)), turn("Y", how["lean"] * 0.5))
    waist = Vector((0.0, 0.0, rest + 2.0))
    move("chest", waist, moves["pelvis"] @ waist, turn("Y", how["lean"]))
    neck = Vector((0.0, 0.0, walker.NECK))
    move("head", neck, moves["chest"] @ neck, turn("Y", how["head"]))
    for name, side in (("R", -1.0), ("L", 1.0)):
        ankle, pole, tip = how["legs"][name]
        start = Vector((0.0, side * walker.HIP_WIDE, rest))
        hip, ankle = moves["pelvis"] @ start, Vector(ankle)
        knee = middle_joint(hip, ankle, walker.THIGH, walker.SHIN, pole)
        move(f"thigh.{name}", start, hip, hung(hip, knee))
        move(f"shin.{name}", start - Vector((0.0, 0.0, walker.THIGH)), knee, hung(knee, ankle))
        move(f"foot.{name}", Vector((0.0, start.y, walker.ANKLE)), ankle, turn("Y", -tip))
        moves[f"toes.{name}"] = moves[f"foot.{name}"]
        wrist, pole = how["arms"][name]
        start = Vector((walker.SHOULDER.x, side * walker.SHOULDER.y, walker.SHOULDER.z))
        shoulder, wrist = moves["chest"] @ start, Vector(wrist)
        elbow = middle_joint(shoulder, wrist, walker.UPPER_ARM, walker.FORE_ARM, pole)
        move(f"arm.{name}", start, shoulder, hung(shoulder, elbow))
        move(f"forearm.{name}", start - Vector((0.0, 0.0, walker.UPPER_ARM)), elbow, hung(elbow, wrist))
    return moves


class Sitting:
    """The crowd's pedestrian on the bench in one pose, ready to be seen from every side."""

    def __init__(self, pose, scale=walkers.SCALE):
        walker.CANVAS, walker.ANCHOR, walkers.SCALE, self.scale = *CANVAS["south"], scale, scale
        self.studio = walkers.Studio(walker)
        moves = seated(POSES[pose])
        walker.pose = lambda _frame, _frames: (moves, {}, 0.0)
        walker.key_walk(self.studio.rig, 1)
        bpy.context.scene.frame_set(0)
        self.settle()
        self.bench = self.stand_bench()

    def settle(self):
        """Keeps the pose as it is, and presses flat what would sink into the seat or the back rest."""
        free = math.inf
        for part in self.studio.rig.children:  # a hidden part is not posed
            part.hide_viewport = False
        graph = bpy.context.evaluated_depsgraph_get()
        for part in self.studio.rig.children:
            mesh = bpy.data.meshes.new_from_object(part.evaluated_get(graph))
            part.modifiers.clear()
            part.data = mesh
            if not part.name.startswith(("coat", "hem", "skirt", "leg")):
                continue
            for vertex in mesh.vertices:
                at = vertex.co
                if at.x < SEAT_FRONT and at.z < SEAT_TOP + 0.05:
                    at.z = SEAT_TOP + 0.05
                if part.name == "coat":
                    free = min(free, at.x - back_rest(at.z))
                at.x = max(at.x, back_rest(at.z) + 0.05)
        print(f"the back is {free:.1f} from the back rest")
        self.lowest()

    def lowest(self):
        """Both soles on the ground, or the one that is when the other leg is over it."""
        lows = [min(v.co.z for v in part.data.vertices) for part in self.studio.rig.children if "shoe" in part.name]
        print("soles at", [round(low, 2) for low in lows])
        if abs(min(lows)) > 0.05:
            raise SystemExit("the feet are not on the ground")

    def stand_bench(self):
        made = []
        for (color, flat, smooth), (points, faces) in bench().parts.items():
            mesh = bpy.data.meshes.new(color)
            mesh.from_pydata([tuple(p) for p in points], [], faces)
            if smooth:
                mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
            mesh.materials.append(corner.material(f"bench {color}", corner.COLORS[color], flat))
            part = bpy.data.objects.new(f"bench {color}", mesh)
            bpy.context.scene.collection.objects.link(part)
            made.append(part)
        self.hides = walker.material("mark_bench", "0000ff", flat=True)
        return {part: part.data.materials[0] for part in made}

    def look(self, way):
        """Turns the two and the camera for a view."""
        degrees, view = WAYS[way]
        turn = Euler((0.0, 0.0, math.radians(degrees)))
        for thing in (self.studio.rig, *self.bench):
            thing.rotation_euler = turn
        self.studio.show_head(view)
        walker.CANVAS, walker.ANCHOR = CANVAS[way]
        old = self.studio.scene.camera
        bpy.data.objects.remove(old)
        walker.set_up(self.scale, 1)
        bpy.context.view_layer.update()

    def stuffs(self, way):
        """The pedestrian's own materials, the darker leg and sleeve always the far ones."""
        own = self.studio.own
        if way != "west":
            return own
        limbs = {part.name: part for part in own if part.name.endswith((".L", ".R"))}
        other = {part: own[limbs[name[:-1] + ("R" if name.endswith("L") else "L")]] for name, part in limbs.items()}
        return own | other

    def layers(self, way, out):
        """The coat and the trim, large, with what the bench hides of them cut out."""
        self.look(way)
        scratch = out / "pass.png"
        self.studio.dress(self.stuffs(way) | self.bench, 4, 1.5)
        seen = walker.rendered(self.studio.scene, scratch)
        self.studio.dress(self.studio.marks | dict.fromkeys(self.bench, self.hides), 1, 0.01)
        marks = walker.rendered(self.studio.scene, scratch)
        marks[marks[..., 2] > 0.5] = 0.0
        return dict(zip(("body", "trim"), walker.layers(seen, marks, self.scale), strict=True))

    def solid(self):
        """The person's faces where they are, as a model the shadows' press takes. The head is the front's."""
        made = corner.Model()
        self.studio.show_head("front")
        for part in self.studio.rig.children:
            if not part.hide_render:
                points = [tuple(v.co) for v in part.data.vertices]
                made.mesh(points, [tuple(f.vertices) for f in part.data.polygons], "white", True)
        return made


# ---------------------------------------------------------------- the ground ---


def covers(models, way):
    """The ground a model covers on the map, in the game's pixels from the middle of the bench: west, east, north and
    south of it. A pixel of the map's ground running up the screen is seen at the camera's 0.643."""
    points = [p for one in models for points, _faces in turned(one, WAYS[way][0]).parts.values() for p in points]
    xs, ys = [p[0] for p in points], [p[1] * corner.S for p in points]
    sides = {"west": -min(xs), "east": max(xs), "north": max(ys), "south": -min(ys)}
    return {name: round(v, 1) for name, v in sides.items()} | {"high": round(max(p[2] for p in points), 1)}


def joined(*models):
    made = corner.Model()
    for one in models:
        for (color, flat, smooth), (points, faces) in one.parts.items():
            made.mesh(points, faces, color, flat, smooth)
    return made


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="bench.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--bench-only", action="store_true", help="leave the people out")
    options = parser.parse_args(given)
    out = options.out.resolve()
    out.mkdir(parents=True, exist_ok=True)
    report = {"canvas": CANVAS, "shadow canvas": SHADOW_CANVAS, "covers": {}}

    corner.render(path(*PATH), PATH[:2], (0, PATH[1]), out / "path.png")
    empty = bench()
    for way in WAYS:
        corner.render(turned(empty, WAYS[way][0]), *CANVAS[way], out / f"bench_{way}.png", True)
        corner.render(turned(empty, WAYS[way][0]).pressed(), *SHADOW_CANVAS[way], out / f"bench_{way}_shadow.png")
        report["covers"][way] = {"bench": covers([empty], way)}
    for pose in () if options.bench_only else POSES:
        sitting = Sitting(pose)
        for way in WAYS:
            for layer, large in sitting.layers(way, out).items():
                walker.save(out / f"sitter_{way}_{pose}_{layer}.png", walkers.reduced(large, sitting.scale))
        person = sitting.solid()
        for way in WAYS:
            both = turned(joined(empty, person), WAYS[way][0])
            corner.render(both.pressed(), *SHADOW_CANVAS[way], out / f"sitter_{way}_{pose}_shadow.png")
            report["covers"][way][pose] = covers([empty, person], way)
    (out / "report.json").write_text(json.dumps(report, indent=1) + "\n", encoding="utf-8")
    print(json.dumps(report["covers"], indent=1))


if __name__ == "__main__":
    main()
