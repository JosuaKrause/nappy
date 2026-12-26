"""What moves in the basement, as models: the rat, the mouse and the steam. Run by Blender as `shoot.py` is:

    blender --background --factory-startup --threads 4 --python-exit-code 1 --python moving.py -- --out DIR [--card] [--only rat]

DIR gets, at the game's size and in plain light, as the game holds its animals:

- `rat_N.png`: it sits at the foot of the wall and gnaws, one loop;
- `run_VIEW_N.png`: the rat at a run, in eight directions;
- `wait_VIEW_N.png`: the same rat as it waits, in the first picture's stance: its nose up, and its nose at the floor;
- `mouse_VIEW_N.png`: a mouse at a run in eight directions;
- `steam_rise_N.png`, `steam_N.png`, `steam_end_N.png`: the blow as it comes up, its loop, and its last puffs.

The ground point of each picture is in `POINTS`.
"""

import argparse
import math
import random
import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))

from shoot import House  # noqa: E402  isort: skip  (it adds the folders of the shapes)
import bpy  # noqa: E402
import inside  # noqa: E402
import kit  # noqa: E402
import numpy as np  # noqa: E402
from drawing import EDGE, FINE, LIGHT, STEPS, Scene, rgb, save, seen, smaller  # noqa: E402
from mathutils import Vector  # noqa: E402

POINTS = {
    "rat": (12, 14),
    "run": (15, 15),
    "mouse": (10, 11),
    "steam": (24, 74),
}  # the ground point, from the upper left corner
SIZES = {"rat": (24, 22), "run": (30, 25), "mouse": (20, 17), "steam": (48, 84)}
VIEWS = {
    "side": 0, "back_diagonal": 45, "back": 90, "back_diagonal_west": 135,
    "side_west": 180, "front_diagonal_west": 225, "front": 270, "front_diagonal": 315,
}  # fmt: skip
RAT_FRAMES, RUN_FRAMES = 12, 6  # one cycle of a run is `show.RUN_CYCLE` pixels of ground
SNIFFS = ((1.0, 1.3), (-0.75, -1.3))  # a rat that waits: how far its nose is up and its tail's tip aside, in each picture
STEAM_LOOP, PUFFS = 16, 8
PLAIN = inside.Mood({"day": 1.0}, STEPS, {"day": np.ones(3)})
DAY = {"day": inside.Light(sun=(tuple(LIGHT), 3.0, 4.0), sky=0.28)}


class Animal:
    """A small thing with fur and a bare tail, its nose toward `heading` degrees (0 east, 90 away from the eye)."""

    def __init__(self, scene, heading, size):
        self.scene, self.size = scene, size
        self.c, self.s = math.cos(math.radians(heading)), math.sin(math.radians(heading))

    def there(self, p):
        a, b, z = (v * self.size for v in p)
        return (a * self.c - b * self.s, a * self.s + b * self.c, z)

    def tube(self, path, radii, color, line=0, sides=14):
        self.scene.thing(line, 0)
        self.scene.tube([self.there(p) for p in path], [r * self.size for r in radii], color, sides)

    def ball(self, p, radii, color, line=0):
        self.scene.thing(line, 0)
        self.scene.ball(
            self.there(p), tuple(r * self.size for r in radii), color, math.atan2(self.s, self.c), around=14, down=10
        )


def rat(scene, frame):
    """A sewer rat on its haunches at the wall: its head goes to its paws and up again, the tip of its tail turns."""
    t = math.tau * frame / RAT_FRAMES
    nod, shiver, tail = math.sin(t), math.sin(3 * t), math.sin(t + 0.8)
    it = Animal(scene, 118.0, 1.0)
    fur, belly, skin = "8c7867", "a08e7f", "d6a296"
    it.tube(
        [(-3.2, 0, 1.4), (-1.6, 0, 2.5), (0.6, 0, 2.7), (2.4, 0, 2.5), (3.5, 0, 2.3)],
        [0.8, 2.3, 2.3, 1.6, 1.0],
        fur,
        4.5,
    )
    it.ball((-1.4, 1.3, 1.5), (1.7, 0.9, 1.5), "7d6b5c")
    it.ball((-1.4, -1.3, 1.5), (1.7, 0.9, 1.5), "7d6b5c")
    h = 2.5 - 0.8 * nod
    it.tube(
        [(2.9, 0, h + 0.4), (4.2, 0, h + 0.2), (5.4, 0, h - 0.5), (6.0, 0, h - 0.8)], [1.35, 1.25, 0.65, 0.3], fur, 3.5
    )
    it.ball((6.0, 0, h - 0.75), (0.32, 0.32, 0.3), skin)
    for side in (-1, 1):
        it.ball((3.5, side * 1.15, h + 1.45), (0.45, 0.75, 0.8), skin, 1.0)
        it.ball((4.7, side * 0.85, h + 0.35), (0.3, 0.25, 0.3), "15100f")
        it.tube(
            [(3.0, side * 0.8, 1.5), (4.3, side * 0.5, 0.9 + 0.2 * shiver), (5.2, side * 0.25, h - 1.35)],
            [0.5, 0.35, 0.3],
            belly,
        )
        it.tube([(-1.0, side * 1.7, 0.3), (0.9, side * 1.8, 0.25)], [0.5, 0.35], skin)
    it.tube(
        [
            (-3.4, 0, 0.9),
            (-5.2, 0.5, 0.45),
            (-7.2, 1.7, 0.4),
            (-8.8, 1.7 + 0.5 * tail, 0.4),
            (-10.2, 0.8 + 1.5 * tail, 0.4),
        ],
        [0.6, 0.48, 0.38, 0.28, 0.16],
        skin,
        2.0,
        8,
    )


def running(scene, heading, frame, size, colors, ears, long_tail, nose=0.0, tail=0.0):
    """An animal that runs in bounds: both hind feet land before the forefeet, its back bends and stretches. `nose` lifts its
    head or sinks it, `tail` lays the end of its tail aside."""
    t = math.tau * frame / RUN_FRAMES
    bend, lift = math.cos(t), max(0.0, math.sin(t))
    it, (fur, skin, ear) = Animal(scene, heading, size), colors
    up = 1.5 + 0.7 * lift
    it.tube(
        [
            (-2.6 + 0.4 * bend, 0, up),
            (-1.2, 0, up + 0.8 + 0.4 * bend),
            (0.9, 0, up + 0.6 + 0.2 * bend),
            (2.2 - 0.3 * bend, 0, up + 0.5),
        ],
        [0.7, 1.75, 1.55, 1.05],
        fur,
        4.5,
    )
    x = 2.4 - 0.3 * bend
    brow, tip = up + 0.5 + 0.9 * nose, up - 0.1 + 1.9 * nose
    it.tube([(x - 0.4, 0, up + 0.7), (x + 0.9, 0, brow), (x + 2.2, 0, tip)], [1.1, 0.95, 0.3], fur, 3.5)
    it.ball((x + 2.2, 0, tip), (0.3, 0.3, 0.28), skin)
    for side in (-1, 1):
        it.ball((x - 0.1, side * 1.0, up + 0.9 + 0.9 * ears + 0.4 * nose), (0.4 * ears, 0.9 * ears, 0.95 * ears), ear, 0.8)
        it.ball((x + 1.2, side * 0.7, brow + 0.25), (0.28, 0.25, 0.28), "15100f")
        for hip, phase, reach in ((-1.9, 0.0, 1.7), (1.5, 2.4, 1.5)):  # hind feet, then forefeet
            foot = hip + reach * math.cos(t + phase)
            high = 0.25 + 0.9 * max(0.0, -math.sin(t + phase))
            it.tube(
                [(hip, side * 0.8, up), (foot, side * 0.9, high), (foot + 0.8, side * 0.9, high - 0.05)],
                [0.55, 0.35, 0.28],
                skin,
                sides=8,
            )
    sway = 0.5 * math.sin(t)
    path = [(0.0, 0.0, 0.0), (1.6, sway * 0.5, 0.4), (3.2, sway + 0.5 * tail, 0.2), (4.6, sway * 0.4 + tail, -0.2)]
    it.tube([(-3.0 - a * long_tail, b, up + z) for a, b, z in path], [0.4, 0.32, 0.25, 0.14], skin, 2.0, 8)


def mouse(scene, heading, frame):
    """A house mouse, not quite twice as large as one is beside her: at its true size it is five pixels and no animal."""
    running(scene, heading, frame, 0.85, ("a3958a", "dcb0a4", "b8958a"), 1.0, 1.0)


def rat_run(scene, heading, frame):
    """The rat at a run, as large as it is beside her."""
    running(scene, heading, frame, 1.3, ("8c7867", "d6a296", "c08d80"), 0.62, 1.25)


def rat_wait(scene, heading, frame):
    """The same rat before it runs: it stands as in the first picture of its run and sniffs."""
    nose, tail = SNIFFS[frame]
    running(scene, heading, 0, 1.3, ("8c7867", "d6a296", "c08d80"), 0.62, 1.25, nose, tail)


def puffs(now, begun=-1e9, ended=1e9):
    """The puffs of steam in the air at `now`, in loops: (place, how large, how thick, turn). One leaves the grate every
    `1 / PUFFS` of a loop and lives two loops; the same ones come again in every loop. None leaves before `begun` or after
    `ended`."""
    found, life = [], 2.0
    for n in range(math.floor((now - life) * PUFFS), math.floor(now * PUFFS) + 1):
        born = n / PUFFS
        age = (now - born) / life
        if not 0.0 < age < 1.0 or born < begun or born >= ended:
            continue
        chance = random.Random(n % PUFFS)
        x0, y0 = chance.uniform(-9.5, 9.5), chance.uniform(-8.0, 8.0)
        sway, off = chance.uniform(1.5, 4.0), chance.uniform(0.0, 6.28)
        z = 74.0 * age**0.8
        r = chance.uniform(15.0, 18.5) * min(1.0, 0.55 + 1.1 * age)
        thick = min(1.0, age / 0.05) * min(1.0, (1.0 - age) / 0.55) ** 1.3
        found.append(
            ((x0 * (1.0 + 0.2 * age) + sway * math.sin(off + 3.0 * age) * age, y0, z + r * 0.25), r, thick, off)
        )
    return found


def vapor():
    """What a puff is made of: white, thick in its middle, frayed at its edge. How thick is the red of the object's color."""
    made = bpy.data.materials.new("vapor")
    made.use_nodes = True
    nodes, links = made.node_tree.nodes, made.node_tree.links
    nodes.clear()

    def math_(how, a, b=0.0):
        node = nodes.new("ShaderNodeMath")
        node.operation = how
        for k, v in enumerate((a, b)):
            if isinstance(v, (int, float)):
                node.inputs[k].default_value = v
            else:
                links.new(v, node.inputs[k])
        return node.outputs[0]

    where, part, long = (
        nodes.new("ShaderNodeTexCoord"),
        nodes.new("ShaderNodeObjectInfo"),
        nodes.new("ShaderNodeVectorMath"),
    )
    long.operation = "LENGTH"
    links.new(where.outputs["Object"], long.inputs[0])
    noise, moved = nodes.new("ShaderNodeTexNoise"), nodes.new("ShaderNodeVectorMath")
    moved.operation = "ADD"
    links.new(where.outputs["Object"], moved.inputs[0])
    split = nodes.new("ShaderNodeSeparateColor")
    links.new(part.outputs["Color"], split.inputs[0])
    shift = nodes.new("ShaderNodeCombineXYZ")
    links.new(math_("MULTIPLY", split.outputs[1], 40.0), shift.inputs[0])
    links.new(shift.outputs[0], moved.inputs[1])
    links.new(moved.outputs[0], noise.inputs["Vector"])
    noise.inputs["Scale"].default_value, noise.inputs["Detail"].default_value = 1.7, 1.5
    body = math_("SUBTRACT", 0.86, long.outputs["Value"])
    frayed = math_("ADD", body, math_("MULTIPLY", math_("SUBTRACT", noise.outputs[0], 0.5), 2.6))
    dense = math_("MINIMUM", math_("MAXIMUM", math_("MULTIPLY", frayed, 2.2), 0.0), 1.0)
    volume = nodes.new("ShaderNodeVolumeScatter")
    volume.inputs["Color"].default_value = (0.97, 0.98, 1.0, 1.0)
    links.new(math_("MULTIPLY", math_("MULTIPLY", dense, split.outputs[0]), 0.30), volume.inputs["Density"])
    links.new(volume.outputs[0], nodes.new("ShaderNodeOutputMaterial").inputs["Volume"])
    return made


SHARES = (0.0, 0.12, 0.26, 0.42, 0.58, 0.74, 0.88)  # the steps of how much a cloud hides, and of its light
TONES = ("7f8a92", "98a2a9", "b3bbc0", "ccd2d5", "e2e6e8", "f2f4f4")


def steam(options, now, begun=-1e9, ended=1e9):
    """A blow of steam as it is in the air, in the few clear steps the game's smoke has."""
    (x, y), (wide, high) = POINTS["steam"], SIZES["steam"]
    there = puffs(now, begun, ended)
    if not there:
        return np.zeros((high, wide, 4))
    house, scene, stuff = (
        House(Scene(), frozenset(), -x, y - high, (wide, high), options.out),
        bpy.context.scene,
        vapor(),
    )
    for at, r, thick, off in there:
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=3, radius=1.0, location=at, rotation=(0, 0, off))
        made = bpy.context.object
        made.scale, made.color = (r, r, r), (thick, off / 6.29, 0.0, 1.0)
        made.data.materials.append(stuff)
    house._sky(0.16)
    data = bpy.data.lights.new("sun", "SUN")
    data.energy, data.angle = 2.9, math.radians(8.0)
    sun = bpy.data.objects.new("sun", data)
    sun.rotation_euler = Vector((-0.55, -0.35, 0.75)).to_track_quat("Z", "Y").to_euler()
    scene.collection.objects.link(sun)
    scene.cycles.volume_bounces, scene.cycles.max_bounces = 6, 8
    fine = house._shot("steam", options.samples, smooth=True)[EDGE * FINE : -EDGE * FINE, EDGE * FINE : -EDGE * FINE]
    hides = np.clip(fine[..., 3], 0, 1)
    light = seen(fine[..., :3].mean(axis=2) / np.maximum(hides, 1e-3))
    share, tone = np.zeros_like(hides), np.zeros((*hides.shape, 3))
    for k in range(1, len(SHARES)):
        share = np.where(hides >= (SHARES[k - 1] + SHARES[k]) / 2, SHARES[k], share)
    for k, color in enumerate(TONES):
        tone = np.where((light >= 0.33 + 0.08 * k)[..., None] | (k == 0), rgb(color), tone)
    return smaller(np.dstack([tone, share]))


def shot(kind, build, options):
    (x, y), (wide, high) = POINTS[kind], SIZES[kind]
    scene = Scene()
    build(scene)
    if not scene.parts:
        return np.zeros((high, wide, 4))
    house = House(scene, frozenset(), -x, y - high, (wide, high), options.out)
    fine = inside.Look(house, DAY, options.samples).picture(PLAIN)
    return smaller(fine)


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--only", choices=("rat", "run", "wait", "mouse", "steam"), help="render these alone")
    parser.add_argument("--samples", type=int, default=32, help="rays of light to a fine pixel")
    parser.add_argument("--every", type=int, help="of the steam's loop only every so many pictures, to try")
    parser.add_argument("--card", action="store_true", help="render on the graphics card (CUDA)")
    options = parser.parse_args(argv)
    options.out.mkdir(parents=True, exist_ok=True)
    kit.Rendered.CARD = options.card
    np.seterr(all="ignore")
    if options.only in (None, "rat"):
        for n in range(RAT_FRAMES):
            save(shot("rat", lambda scene, n=n: rat(scene, n), options), options.out / f"rat_{n}.png")
    if options.only in (None, "run"):
        for view, heading in VIEWS.items():
            for n in range(RUN_FRAMES):
                save(
                    shot("run", lambda scene, n=n, h=heading: rat_run(scene, h, n), options),
                    options.out / f"run_{view}_{n}.png",
                )
    if options.only in (None, "wait"):
        for view, heading in VIEWS.items():
            for n in range(len(SNIFFS)):
                save(
                    shot("run", lambda scene, n=n, h=heading: rat_wait(scene, h, n), options),
                    options.out / f"wait_{view}_{n}.png",
                )
    if options.only in (None, "mouse"):
        for view, heading in VIEWS.items():
            for n in range(RUN_FRAMES):
                save(
                    shot("mouse", lambda scene, n=n, h=heading: mouse(scene, h, n), options),
                    options.out / f"mouse_{view}_{n}.png",
                )
    if options.only in (None, "steam"):
        for name, count, how in (
            ("steam_rise", 2 * STEAM_LOOP, {"begun": 0.0}),
            ("steam", STEAM_LOOP, {}),
            ("steam_end", 2 * STEAM_LOOP, {"ended": 0.0}),
        ):
            for n in range(0, count, (options.every or 1) if name == "steam" else 2):
                save(
                    steam(options, n / STEAM_LOOP, **how),
                    options.out / f"{name}_{n if name == 'steam' else n // 2}.png",
                )


if __name__ == "__main__":
    main()
