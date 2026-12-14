"""Burns a window, or a roof, with Blender's own smoke and fire simulation and writes what the game's camera sees of it.

    blender --background --factory-startup --python-exit-code 1 --python simulate.py -- --scene big --out FOLDER

One Blender unit is one tile of the game, 32 pixels. The wall is the closed back of the box the fire burns in, so the
fire comes out of the window, meets the wall over it and climbs it; the other sides are open, and a wind blows from the
west. Nothing is rendered by Blender: for each frame the fire and the smoke are looked at straight from the south, as
the game shows a front wall, and three pictures are written to `<scene>.npz` at the simulation's own fineness: how much
flame is seen through the smoke before it (`flame`), how much the smoke covers (`cover`) and how lit it is by the sun,
which stands in the north-east as the long shadows say (`light`).
"""

import argparse
import json
import math
import sys
import tempfile
import time
from pathlib import Path

import bpy
import numpy as np

# The box (west, south, foot; east, the wall, top), the burning boxes, and how it burns. Lengths in tiles.
SCENES = {
    "big": {
        "box": ((-0.75, -0.6, 0.0), (1.0, 0.0, 2.3)),
        "fires": [((-0.2, -0.14, 0.15), (-0.02, 0.0, 0.34)), ((-0.04, -0.12, 0.15), (0.2, 0.0, 0.27))],
        "fuel": 1.6, "rate": 0.7, "soot": 6.0, "rise": 1.0, "out": 0.35, "wind": 0.15, "fine": 120, "frames": 130,
    },
    "small": {
        "box": ((-0.6, -0.5, 0.0), (0.75, 0.0, 1.6)),
        "fires": [((-0.2, -0.1, 0.12), (0.06, 0.0, 0.22)), ((0.0, -0.12, 0.12), (0.2, 0.0, 0.27))],
        "fuel": 1.2, "rate": 1.0, "soot": 6.0, "rise": 0.8, "out": 0.25, "wind": 0.15, "fine": 96, "frames": 130,
    },
    "roof": {
        "box": ((-0.8, -0.7, 0.0), (1.0, 0.7, 2.2)),
        "fires": [((-0.3, -0.2, 0.0), (0.1, 0.15, 0.14)), ((0.05, -0.1, 0.0), (0.32, 0.2, 0.1))],
        "fuel": 1.1, "rate": 0.75, "soot": 6.0, "rise": 0.9, "out": 0.0, "wind": 0.15, "fine": 110, "frames": 130,
    },
    "smoke": {
        "box": ((-1.7, -1.1, 0.0), (2.9, 1.1, 4.8)),
        "fires": [((-0.95, -0.4, 0.05), (-0.25, 0.3, 0.3)), ((-0.3, -0.5, 0.05), (0.4, 0.2, 0.3)), ((0.3, -0.3, 0.05), (0.95, 0.4, 0.3))],
        "fuel": 0.0, "rate": 0.75, "soot": 1.0, "rise": 1.1, "out": 0.0, "wind": 0.0, "fine": 112, "frames": 166,
        "beat": 32,
    },
}  # fmt: skip


def box(name, low, high):
    bpy.ops.mesh.primitive_cube_add(size=1)
    made = bpy.context.object
    made.name = name
    made.scale = [b - a for a, b in zip(low, high, strict=True)]
    made.location = [(a + b) / 2 for a, b in zip(low, high, strict=True)]
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return made


def build(scene, cache):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    room = box("air", *scene["box"])
    fluid = room.modifiers.new("fluid", "FLUID")
    fluid.fluid_type = "DOMAIN"
    air = fluid.domain_settings
    air.domain_type, air.cache_type, air.cache_directory = "GAS", "REPLAY", str(cache)
    air.resolution_max = scene["fine"]
    fire, walled = scene["fuel"] > 0.0, scene["out"] > 0.0
    air.use_collision_border_back = walled
    air.use_collision_border_front = air.use_collision_border_left = air.use_collision_border_right = False
    air.use_collision_border_top = False
    air.use_collision_border_bottom = not walled
    air.use_adaptive_timesteps, air.cfl_condition, air.timesteps_max = True, 4.0, 4
    air.alpha, air.beta = scene["rise"], scene["rise"] * 1.6
    air.vorticity = 0.25 if fire else 0.12
    air.burning_rate, air.flame_smoke, air.flame_vorticity = scene["rate"], scene["soot"], 0.8
    air.flame_max_temp, air.flame_ignition = 2.6, 1.4
    if not fire:
        air.use_dissolve_smoke, air.dissolve_speed, air.use_dissolve_smoke_log = True, 90, True
    for n, (low, high) in enumerate(scene["fires"]):
        lit = box(f"fire {n}", low, high)
        fluid = lit.modifiers.new("fluid", "FLUID")
        fluid.fluid_type = "FLOW"
        flow = fluid.flow_settings
        flow.flow_type, flow.flow_behavior = ("BOTH" if fire else "SMOKE"), "INFLOW"
        flow.fuel_amount, flow.temperature, flow.density = scene["fuel"], 1.5, 1.0
        flow.use_initial_velocity = True
        flow.velocity_coord = (0.0, -scene["out"], 0.6 if fire else 0.9)
        # Uneven, and never the same twice: what burns is a cloud that drifts through the opening.
        flow.use_texture, flow.texture_map_type, flow.texture_size = True, "AUTO", 0.6 if fire else 0.45
        flow.noise_texture = bpy.data.textures.new(f"uneven {n}", "CLOUDS")
        flow.noise_texture.noise_scale = 0.35
        flow.noise_texture.contrast = 2.2
        for frame, at in ((1, n * 3.7), (scene["frames"], n * 3.7 + scene["frames"] * (0.05 if fire else 0.022))):
            flow.texture_offset = at
            flow.keyframe_insert("texture_offset", frame=frame)
        if "beat" in scene:  # it comes in gusts, the fires in turn, and each gust rolls up into a lump
            for frame in range(1, scene["frames"] + 1, 2):
                gust = 0.5 + 0.5 * math.sin(math.tau * (frame / scene["beat"] + n / len(scene["fires"])))
                flow.velocity_coord[2] = 0.3 + 0.9 * gust
                flow.density = 0.1 + 0.9 * gust**2
                flow.keyframe_insert("velocity_coord", index=2, frame=frame)
                flow.keyframe_insert("density", frame=frame)
    bpy.ops.object.effector_add(type="WIND", location=(scene["box"][0][0], 0, 1), rotation=(0, np.pi / 2, 0))
    bpy.context.object.field.strength = scene["wind"]
    bpy.context.object.field.flow = 0.0
    bpy.context.scene.frame_start, bpy.context.scene.frame_end = 1, scene["frames"]
    return room


def seen(smoke, flame, size):
    """What is seen from the south: the arrays run up, from south to north, and from west to east."""
    thick = smoke * size * 14.0
    # The sun's share at each point: what is left after the smoke to its north-east and above it.
    shade = np.zeros_like(smoke)
    for z in range(smoke.shape[0] - 2, -1, -1):
        above = np.roll(shade[z + 1] + thick[z + 1], -1, axis=1)
        above[:, -1] = 0.0
        shade[z] = above
    lit = np.exp(-shade * 0.9)
    through = np.ones((smoke.shape[0], smoke.shape[2]), np.float32)
    fire, light = np.zeros_like(through), np.zeros_like(through)
    for y in range(smoke.shape[1]):
        hidden = 1.0 - np.exp(-thick[:, y])
        fire += through * flame[:, y] * size * 10.0
        light += through * hidden * lit[:, y]
        through *= 1.0 - hidden
    cover = 1.0 - through
    return fire, cover, light / np.maximum(cover, 1e-4)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--scene", choices=SCENES, required=True)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--set", action="append", default=[], help="another number for the scene, name=value")
    options = parser.parse_args(sys.argv[sys.argv.index("--") + 1 :])
    scene = dict(SCENES[options.scene])
    for one in options.set:
        name, value = one.split("=")
        scene[name] = type(scene[name])(float(value))
    options.out.mkdir(parents=True, exist_ok=True)
    pictures, started = {"flame": [], "cover": [], "light": []}, time.time()
    with tempfile.TemporaryDirectory() as cache:
        room = build(scene, cache)
        for n in range(1, scene["frames"] + 1):
            bpy.context.scene.frame_set(n)
            made = room.evaluated_get(bpy.context.evaluated_depsgraph_get()).modifiers["fluid"].domain_settings
            across, deep, high = made.domain_resolution
            grids = []
            for grid in (made.density_grid, made.flame_grid):
                flat = np.zeros(across * deep * high, np.float32)
                if len(grid) == len(flat):
                    grid.foreach_get(flat)
                grids.append(flat.reshape(high, deep, across))
            size = (scene["box"][1][0] - scene["box"][0][0]) / across
            for name, picture in zip(pictures, seen(*grids, size), strict=True):
                pictures[name].append(picture[::-1].astype(np.float16))
            if n % 25 == 0:
                print(options.scene, n, (across, deep, high), round(time.time() - started), "s", flush=True)
    np.savez_compressed(options.out / f"{options.scene}.npz", **{k: np.stack(v) for k, v in pictures.items()})
    (options.out / f"{options.scene}.json").write_text(
        json.dumps({**scene, "voxels": [across, deep, high]}, indent=1) + "\n"
    )


if __name__ == "__main__":
    main()
