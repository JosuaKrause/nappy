"""Opus round-2 probe: what the city's parts measure on the screen at one scale, through Blender's own
camera, set as the vehicles' and the walker's renders set it (orthographic, 40 degrees down, one
Blender unit one pixel of the game).

Run headless, nothing installed:
    blender --background --factory-startup --python-exit-code 1 --python scale_projection.py -- OUT.json

Every part is built in metres times K (px per metre), stood on the ground, and its corners are put
through the camera (`world_to_camera_view`), so the screen sizes come from Blender's projection and
not from the arithmetic they are compared with. A shadow is the line from a part's top along the
sun to the ground; the sun is the long shadows' (coral-hedgehog): half the height to the west and
half to the south.
"""

import json
import math
import sys

import bpy
from bpy_extras.object_utils import world_to_camera_view
from mathutils import Euler, Matrix, Vector

OUT = sys.argv[sys.argv.index("--") + 1]
PITCH = 40.0
CANVAS = 1024
K = 25.0  # px per metre: the walker (42 BU for 1.75 m) and the car at 1.9 (roof 34.6 BU for 1.45 m)

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.resolution_x = CANVAS
scene.render.resolution_y = CANVAS
cam_data = bpy.data.cameras.new("cam")
cam_data.type = "ORTHO"
cam_data.ortho_scale = CANVAS
cam = bpy.data.objects.new("cam", cam_data)
scene.collection.objects.link(cam)
scene.camera = cam
pitch = math.radians(PITCH)
up = Vector((0.0, math.sin(pitch), math.cos(pitch)))
back = Vector((0.0, -math.cos(pitch), math.sin(pitch)))
cam.rotation_euler = Matrix((Vector((1.0, 0.0, 0.0)), up, back)).transposed().to_euler()
cam.location = back * 2000.0
bpy.context.view_layer.update()


def screen(point):
    """A world point (Blender units) as screen pixels: x to the right, y down."""
    v = world_to_camera_view(scene, cam, Vector(point))
    return (v.x * CANVAS, (1.0 - v.y) * CANVAS)


def height_on_screen(h_m):
    a, b = screen((0, 0, 0)), screen((0, 0, h_m * K))
    return a[1] - b[1]


def depth_on_screen(d_m):
    a, b = screen((0, 0, 0)), screen((0, d_m * K, 0))
    return a[1] - b[1]


def width_on_screen(w_m):
    a, b = screen((0, 0, 0)), screen((w_m * K, 0, 0))
    return b[0] - a[0]


def shadow_on_screen(h_m, on_height_m=0.0):
    """Where the shadow of a point h_m up falls on a level surface on_height_m up, as a screen offset
    from the point's foot (x to the west negative, y down the screen positive)."""
    drop = (h_m - on_height_m) * K
    tip = Vector((-0.5 * drop, -0.5 * drop, on_height_m * K))
    foot = screen((0, 0, on_height_m * K))
    s = screen(tip)
    return (s[0] - foot[0], s[1] - foot[1])


parts_m = {
    "walker, 1.75 m": ("h", 1.75),
    "mother, 1.68 m (the model's 46 BU; drawn at 25 degrees, 42 px)": ("h", 1.68),
    "door with frame, 2.2 m": ("h", 2.2),
    "door leaf, 1.0 m wide": ("w", 1.0),
    "window, 1.5 m tall": ("h", 1.5),
    "window, 1.0 m wide": ("w", 1.0),
    "storey, 3.34 m": ("h", 3.34),
    "storey, 3.0 m": ("h", 3.0),
    "shop front, 5.12 m wide": ("w", 5.12),
    "parapet and cornice, 0.8 m": ("h", 0.8),
    "water tower on its stand, 9 m": ("h", 9.0),
    "water tank, 4 m across": ("w", 4.0),
    "water tank, 4 m deep": ("d", 4.0),
    "street tree, young, 5 m": ("h", 5.0),
    "street tree, grown, 9 m": ("h", 9.0),
    "street lamp, 4.5 m": ("h", 4.5),
    "signal pole, 3.5 m": ("h", 3.5),
    "bollard, 0.9 m": ("h", 0.9),
    "hydrant, 0.75 m": ("h", 0.75),
    "paving slab, 0.64 m east-west": ("w", 0.64),
    "paving slab, 0.664 m north-south": ("d", 0.664),
    "a tile east-west, 1.28 m": ("w", 1.28),
    "a tile north-south, 1.99 m": ("d", 1.99),
    "curb top, 0.15 m": ("d", 0.15),
    "crosswalk stripe, 0.5 m": ("d", 0.5),
    "building 12 m deep (roof as seen)": ("d", 12.0),
}
out = {"K px per metre": K, "pitch": PITCH, "parts": {}}
for name, (kind, metres) in parts_m.items():
    f = {"h": height_on_screen, "w": width_on_screen, "d": depth_on_screen}[kind]
    out["parts"][name] = round(f(metres), 2)
out["factors"] = {
    "height on screen per metre": round(height_on_screen(1.0), 3),
    "east-west on screen per metre": round(width_on_screen(1.0), 3),
    "north-south on screen per metre": round(depth_on_screen(1.0), 3),
}
out["shadows"] = {
    "a 3-storey front (10.8 m) on the street, its foot": [round(v, 1) for v in shadow_on_screen(10.8)],
    "a 9 m water tower's top on its roof": [round(v, 1) for v in shadow_on_screen(9.0 + 10.8, 10.8)],
    "a 5 m tree on the sidewalk": [round(v, 1) for v in shadow_on_screen(5.0)],
    "a 1.75 m walker": [round(v, 1) for v in shadow_on_screen(1.75)],
}
# Lots: a building's screen silhouette (front wall and roof) in rows of 32 px.
lots = {}
for storeys in (1, 2, 3, 4, 5):
    wall = height_on_screen(storeys * 3.34 + 0.8)
    lots[f"{storeys} storeys, front wall px"] = round(wall, 1)
    for depth_m in (4.0, 8.0, 12.0):
        rows = (wall + depth_on_screen(depth_m)) / 32.0
        lots[f"{storeys} storeys, {depth_m:.0f} m deep: rows of 32"] = round(rows, 2)
out["lots"] = lots
with open(OUT, "w") as handle:
    json.dump(out, handle, indent=1)
print(json.dumps(out, indent=1))
