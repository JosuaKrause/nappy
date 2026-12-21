"""Probe 9 (round 2, the Fable side's critique of plan-opus.md): how deep a roof a water tower needs.

Run headless, nothing installed:
    blender --background --factory-startup --python-exit-code 1 --python p9_tower_on_a_roof.py -- \
        --lots <p6 output at a block of 12> --out p9_tower_on_a_roof.out.txt

plan-opus.md 5.5: "What stands on a roof stands where its picture's top stays inside its own lot
... a tower of 172 px stands within 20 px of the front of a roof 6 rows deep".  The 172 px are the
tower's height alone (9 m at 19.15 px a metre).  A tower also stands on ground of its own: plan-
opus.md gives the tank as 4 m across, 100 px wide and 64 px deep on the screen.  This probe builds
the tower's outline points (a tank 4 m across whose top is 9 m up, on a stand as wide as the tank
or 3 m square), puts them through the vehicles' camera (orthographic, 40 degrees down, one unit one
pixel, as `probes-opus/scale_projection.py` sets it) and reads the picture's box: how high the
picture is from the front of its foot to the far rim of its top.  A roof holds the tower with its
foot on the roof and its top inside the lot only if it is at least that deep.

design-fable.md's tower (84 units from foot to tip, a tank 38 across on legs 24 apart, as
`p4_kit_corner.py` builds it) is measured the same way.

Then, from the lots probe 6 printed at a block of 12 (depth x width : count), how many lots have
such a roof under plan-opus.md's height rule (a storey two rows; at least two rows of roof) for a
front of two storeys and of three, the range homes and shops roll.
"""
import argparse
import math
import re
import sys

import bpy
from bpy_extras.object_utils import world_to_camera_view
from mathutils import Matrix, Vector

PITCH = 40.0
CANVAS = 1024
K = 25.0


def camera():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.resolution_x = CANVAS
    scene.render.resolution_y = CANVAS
    data = bpy.data.cameras.new("cam")
    data.type = "ORTHO"
    data.ortho_scale = CANVAS
    cam = bpy.data.objects.new("cam", data)
    scene.collection.objects.link(cam)
    scene.camera = cam
    pitch = math.radians(PITCH)
    up = Vector((0.0, math.sin(pitch), math.cos(pitch)))
    back = Vector((0.0, -math.cos(pitch), math.sin(pitch)))
    cam.rotation_euler = Matrix((Vector((1.0, 0.0, 0.0)), up, back)).transposed().to_euler()
    cam.location = back * 2000.0
    bpy.context.view_layer.update()
    return scene, cam


def box_of(scene, cam, points):
    xs, ys = [], []
    for point in points:
        v = world_to_camera_view(scene, cam, Vector(point))
        xs.append(v.x * CANVAS)
        ys.append((1.0 - v.y) * CANVAS)
    return max(xs) - min(xs), max(ys) - min(ys)


def tower(radius, top, stand_half, tank_from):
    """Outline points in units: a round tank from `tank_from` up to `top`, on four legs."""
    points = []
    for step in range(64):
        a = math.tau * step / 64.0
        for z in (tank_from, top):
            points.append((radius * math.cos(a), radius * math.sin(a), z))
    for dx in (-stand_half, stand_half):
        for dy in (-stand_half, stand_half):
            points.append((dx, dy, 0.0))
    return points


def main():
    args = sys.argv[sys.argv.index("--") + 1:]
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--lots", required=True)
    ap.add_argument("--out", required=True)
    opts = ap.parse_args(args)
    scene, cam = camera()
    lines = ["== the picture a water tower makes through the vehicles' camera (px) =="]
    towers = (
        ("plan-opus.md: 9 m to the top, tank 4 m across, stand as wide as the tank",
         tower(2.0 * K, 9.0 * K, 2.0 * K, 5.0 * K)),
        ("plan-opus.md: 9 m to the top on a stand 3 m square, tank 4 m across",
         tower(2.0 * K, 9.0 * K, 1.5 * K, 5.0 * K)),
        ("design-fable.md: 84 units to the tip, tank 38 across, legs 24 apart",
         tower(19.0, 84.0, 12.0, 31.0)),
    )
    needs = []
    for name, points in towers:
        wide, high = box_of(scene, cam, points)
        rows = math.ceil(high / 32.0 - 1e-6)
        cols = math.ceil(wide / 32.0 - 1e-6)
        needs.append((name, wide, high, rows, cols))
        lines.append(f"{name}: {wide:.1f} wide, {high:.1f} high from the front of its foot to the far rim of its top; "
                     f"a roof at least {rows} rows deep and {cols} columns of roof holds it whole")

    text = open(opts.lots).read()
    found = re.search(r"P6 lots (\d+), depth x width : count\s+(.*)", text)
    total = int(found.group(1))
    lots = [(int(d), int(w), int(n)) for d, w, n in re.findall(r"(\d+)x(\d+):(\d+)", found.group(2))]
    lines.append("")
    lines.append(f"== which lots have such a roof (probe 6 at a block of 12: {total} lots over 40 cities) ==")
    lines.append("plan-opus.md's height rule: a storey is two rows; a lot four rows deep or more keeps two rows of roof")
    for name, wide, high, rows, cols in needs:
        for storeys in (2, 3):
            for edge, label in ((0, "anywhere on the roof"), (2, "off the roof's outermost columns, as today")):
                fits = 0
                for depth, width, count in lots:
                    if depth < 4:
                        continue
                    got = min(storeys, (depth - 2) // 2)
                    roof = depth - 2 * got
                    if got == storeys and roof >= rows and width >= cols + edge:
                        fits += count
                lines.append(f"  {name.split(',')[0]}; a front of {storeys} storeys, {label}: "
                             f"{fits} of {total} lots ({100.0 * fits / total:.1f}%)")
    deep = sum(n for d, w, n in lots if d == 12)
    lines.append(f"lots as deep as the block (12 rows): {deep} of {total} ({100.0 * deep / total:.1f}%); "
                 "on those a front of 2 storeys leaves a roof of 8 rows, of 3 storeys 6 rows")
    open(opts.out, "w").write("\n".join(lines) + "\n")
    print("\n".join(lines))


main()
