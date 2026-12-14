"""Models one car in Blender and renders it to the five views of the game's crowd car.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python car.py -- --out DIR

One unit in the scene is one pixel of the game's picture. The car stands on z = 0 with its nose
toward +x. Every view has the same camera pitch, the same light and the same line width; between
views only the car's heading turns and the picture's canvas changes, as the five SVG views'
canvases do. The pictures come out `--scale` times the game's size, on a transparent ground, with
no shadow; `sheet.py` beside this file reduces them.
"""

import argparse
import math
import sys
import time
from pathlib import Path

import bmesh
import bpy
import numpy as np
from mathutils import Euler, Matrix, Vector

# ---------------------------------------------------------------- the pictures ---

# View name: (heading in degrees, canvas width, canvas height, empty rows under the drawing). The
# canvases and the empty rows are the SVG views' own (`CarLook.CANVAS_BOTTOM_MARGIN`). The game's
# south is toward the camera, so a car heading south shows its front.
VIEWS = {
    "side": (0.0, 52, 30, 0),
    "front_diagonal": (-45.0, 52, 42, 2),
    "front": (-90.0, 30, 46, 2),
    "back_diagonal": (45.0, 52, 42, 2),
    "back": (90.0, 30, 46, 2),
}

# How far the camera looks down from level. At 0 the car is a pure side elevation, at 90 a plan. 40
# is where one car fills the rows today's side view does and the rows today's front view does.
PITCH = 40.0

# The light comes from above and from the viewer's side, with nothing from the left or the right:
# the game mirrors the three east views for the west, and a light from one side would mirror too.
LIGHT = Vector((0.0, -0.45, 0.89)).normalized()

# A surface's share of its paint, by how squarely it faces the light: (from this cosine up, share).
TONES = [(-1.0, 0.62), (0.10, 0.74), (0.40, 0.84), (0.72, 1.0)]

# Line widths in the game's pixels: outside the whole car's silhouette, and at the folds inside it.
OUTLINE = 0.8
FOLD = 0.55

# ---------------------------------------------------------------- the palette ---

# The paint is one of `Palette.CAR_PAINT`; the rest are the fills of the SVG car's trim and wheels.
PAINT = "8a6f60"
GLASS = "556779"
GLASS_DARK = "2f3742"
TYRE = "26232a"
HUB = "4a464f"
HEADLAMP = "f0d99a"
TAIL_LAMP = "c4503c"
CHROME = "59616c"
STRIP = "f6dba1"
# Close to the SVG outline (3b2d32) as the game shows it round the paint, which tints it too.
LINE = "20140f"
LINE_INSIDE = "3b2d32"

# The collection of the parts too small to carry lines of their own at the game's size.
UNLINED = "unlined"


def linear(code):
    """A `rrggbb` colour as the linear RGBA Blender shades in."""
    channels = [int(code[i : i + 2], 16) / 255.0 for i in (0, 2, 4)]
    return (*(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in channels), 1.0)


def toned(code, share):
    """The colour at `share` of its value, multiplied as the game's tint multiplies."""
    return "".join(f"{round(int(code[i : i + 2], 16) * share):02x}" for i in (0, 2, 4))


def material(name, code, flat=False):
    """A material of flat steps of one colour, or of the colour alone when `flat`.

    It gives off its colour instead of reflecting a lamp's light, so a flat area of the picture is
    the colour itself, or one of its three darker steps in `TONES`.
    """
    made = bpy.data.materials.new(name)
    if made.node_tree is None:
        made.use_nodes = True
    nodes, links = made.node_tree.nodes, made.node_tree.links
    nodes.clear()
    out = nodes.new("ShaderNodeOutputMaterial")
    glow = nodes.new("ShaderNodeEmission")
    links.new(glow.outputs[0], out.inputs["Surface"])
    if flat:
        glow.inputs["Color"].default_value = linear(code)
        return made
    geometry = nodes.new("ShaderNodeNewGeometry")
    facing = nodes.new("ShaderNodeVectorMath")
    facing.operation = "DOT_PRODUCT"
    facing.inputs[1].default_value = LIGHT
    links.new(geometry.outputs["Normal"], facing.inputs[0])
    remap = nodes.new("ShaderNodeMapRange")
    remap.inputs["From Min"].default_value = -1.0
    remap.inputs["From Max"].default_value = 1.0
    links.new(facing.outputs["Value"], remap.inputs["Value"])
    ramp = nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.interpolation = "CONSTANT"
    while len(ramp.color_ramp.elements) < len(TONES):
        ramp.color_ramp.elements.new(0.5)
    for element, (cosine, share) in zip(ramp.color_ramp.elements, TONES, strict=True):
        element.position = (cosine + 1.0) / 2.0
        element.color = linear(toned(code, share))
    links.new(remap.outputs["Result"], ramp.inputs["Fac"])
    links.new(ramp.outputs["Color"], glow.inputs["Color"])
    return made


# ---------------------------------------------------------------- the model ---


def add(name, vertices, faces, stuff, root, lined=True):
    """One mesh object hung under the car's root, with no lines drawn on it unless `lined`."""
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([tuple(v) for v in vertices], [], faces)
    work = bmesh.new()
    work.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(work, faces=work.faces)
    work.to_mesh(mesh)
    work.free()
    mesh.materials.append(stuff)
    made = bpy.data.objects.new(name, mesh)
    made.parent = root
    bpy.context.collection.objects.link(made)
    if not lined:
        bpy.data.collections[UNLINED].objects.link(made)
    return made


def plan(front, rear, half_width, corner, height):
    """A level outline with cut corners."""
    right = []
    for x, y in [
        (front, half_width - corner * 1.6),
        (front - corner * 0.35, half_width - corner * 0.5),
        (front - corner * 1.3, half_width),
        (rear + corner * 1.3, half_width),
        (rear + corner * 0.35, half_width - corner * 0.5),
        (rear, half_width - corner * 1.6),
    ]:
        right.append(Vector((x, y, height)))
    return right + [Vector((v.x, -v.y, v.z)) for v in reversed(right)]


def loft(name, rings, stuff, root):
    """A closed skin over level outlines of one point count, lowest first."""
    count = len(rings[0])
    vertices = [v for ring in rings for v in ring]
    faces = [
        (r * count + i, r * count + (i + 1) % count, (r + 1) * count + (i + 1) % count, (r + 1) * count + i)
        for r in range(len(rings) - 1)
        for i in range(count)
    ]
    faces.append(tuple(range(count)))
    faces.append(tuple((len(rings) - 1) * count + i for i in range(count)))
    return add(name, vertices, faces, stuff, root)


def box(name, low, high, stuff, root, lined=True):
    (x0, y0, z0), (x1, y1, z1) = low, high
    corners = [(x, y, z) for z in (z0, z1) for x, y in ((x0, y0), (x1, y0), (x1, y1), (x0, y1))]
    sides = [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
    return add(name, corners, sides, stuff, root, lined)


def disc(name, x, y0, y1, z, radius, stuff, root, lined=True, sides=32):
    """A cylinder lying across the car."""
    rim = [(radius * math.cos(math.tau * i / sides), radius * math.sin(math.tau * i / sides)) for i in range(sides)]
    vertices = [(x + dx, y, z + dz) for y in (y0, y1) for dx, dz in rim]
    faces = [(i, (i + 1) % sides, sides + (i + 1) % sides, sides + i) for i in range(sides)]
    faces += [tuple(range(sides)), tuple(range(sides, 2 * sides))]
    return add(name, vertices, faces, stuff, root, lined)


def pane(name, corners, stuff, root, lift=0.12):
    """A window lying on a face of the cabin, `lift` proud of it."""
    points = [Vector(c) for c in corners]
    normal = (points[1] - points[0]).cross(points[2] - points[0]).normalized()
    if normal.dot(points[0] - Vector((-2.0, 0.0, 10.0))) < 0.0:
        normal = -normal
    return add(name, [p + normal * lift for p in points], [tuple(range(len(points)))], stuff, root)


def lamp(x, out, side, stuff, root):
    """A lamp wrapped round one corner of the body, so that it shows from the end and from the side.

    It follows the body's cut corner (`plan()`), 0.25 proud of it and reaching 0.3 inside. `out` is 1
    at the nose and -1 at the tail, `side` 1 or -1 across the car.
    """
    inner, outer = ([(lift, 4.6), (lift, 7.5), (-0.8 + lift, 9.9 + lift), (-2.9, 11.0 + lift)] for lift in (-0.3, 0.25))
    ring = [(x + out * along, side * across) for along, across in inner + outer[::-1]]
    count = len(ring)
    vertices = [(*at, z) for z in (5.3, 8.3) for at in ring]
    faces = [(i, (i + 1) % count, count + (i + 1) % count, count + i) for i in range(count)]
    # The level faces as strips between the inner and the outer line, since the ring is not convex.
    for base in (0, count):
        faces += [(base + i, base + i + 1, base + count - 2 - i, base + count - 1 - i) for i in range(3)]
    add("lamp", vertices, faces, stuff, root, lined=False)


# The car's measures, in the game's pixels. The length, the cabin's place along it and the wheels'
# are the SVG side view's; the width is the front view's. The heights are what is left once the
# camera looks down on the car (see the README).
NOSE, TAIL = 22.5, -22.5
HALF_WIDTH = 11.0
SILL, BELT, ROOF = 2.8, 10.8, 18.2
AXLES = (12.6, -12.6)
WHEEL = 4.8
CABIN_FOOT = (12.5, -15.5, 9.8)  # front, rear, half width at the belt line
CABIN_TOP = (5.5, -10.5, 8.9)


def cabin_point(side_x, side_y, up):
    """A point on the cabin's skin: -1 to 1 along and across it, 0 to 1 from the belt to the roof."""
    front = CABIN_FOOT[0] + (CABIN_TOP[0] - CABIN_FOOT[0]) * up
    rear = CABIN_FOOT[1] + (CABIN_TOP[1] - CABIN_FOOT[1]) * up
    half = CABIN_FOOT[2] + (CABIN_TOP[2] - CABIN_FOOT[2]) * up
    middle, reach = (front + rear) / 2.0, (front - rear) / 2.0
    return Vector((middle + reach * side_x, half * side_y, BELT + (ROOF - BELT) * up))


def build():
    """Builds the car and hands back its root, which carries its heading."""
    bpy.data.collections.new(UNLINED)
    root = bpy.data.objects.new("car", None)
    bpy.context.collection.objects.link(root)
    paint = material("paint", PAINT)
    glass = material("glass", GLASS, flat=True)
    glass_dark = material("glass_dark", GLASS_DARK, flat=True)
    tyre = material("tyre", TYRE, flat=True)
    hub = material("hub", HUB, flat=True)
    headlamp = material("headlamp", HEADLAMP, flat=True)
    tail_lamp = material("tail_lamp", TAIL_LAMP, flat=True)
    chrome = material("chrome", CHROME)
    strip = material("strip", STRIP, flat=True)

    body = loft(
        "body",
        [
            plan(NOSE - 0.8, TAIL + 0.8, HALF_WIDTH - 0.7, 2.0, SILL),
            plan(NOSE, TAIL, HALF_WIDTH, 2.2, SILL + 1.6),
            plan(NOSE, TAIL, HALF_WIDTH, 2.2, 8.2),
            plan(NOSE - 1.2, TAIL + 1.0, HALF_WIDTH - 1.0, 2.2, BELT),
        ],
        paint,
        root,
    )
    for x in AXLES:
        for side in (-1.0, 1.0):
            arch = disc("arch", x, side * (HALF_WIDTH - 4.0), side * (HALF_WIDTH + 2.0), WHEEL, WHEEL + 0.5, tyre, root)
            cut = body.modifiers.new("arch", "BOOLEAN")
            cut.operation, cut.solver, cut.object = "DIFFERENCE", "EXACT", arch
            cut.material_mode = "TRANSFER"
            arch.hide_render = True
            outside = side * (HALF_WIDTH + 1.2)
            disc("wheel", x, side * (HALF_WIDTH - 3.2), outside, WHEEL, WHEEL, tyre, root, lined=False)
            disc("hub", x, outside, outside + side * 0.1, WHEEL, WHEEL * 0.5, hub, root, lined=False)

    foot, top = CABIN_FOOT, CABIN_TOP
    loft(
        "cabin",
        [
            plan(foot[0], foot[1], foot[2], 0.9, BELT - 0.3),
            plan(top[0], top[1], top[2], 0.9, ROOF - 0.6),
            plan(top[0] - 0.9, top[1] + 0.9, top[2] - 0.9, 0.9, ROOF),
        ],
        paint,
        root,
    )

    def window(name, spots, stuff):
        pane(name, [cabin_point(*spot) for spot in spots], stuff, root)

    window("windscreen", [(1, -0.82, 0.12), (1, 0.82, 0.12), (1, 0.82, 0.86), (1, -0.82, 0.86)], glass)
    window("rear_window", [(-1, -0.80, 0.16), (-1, 0.80, 0.16), (-1, 0.80, 0.84), (-1, -0.80, 0.84)], glass)
    for side in (-1, 1):
        window(
            "front_door", [(0.02, side, 0.14), (0.80, side, 0.14), (0.80, side, 0.84), (0.02, side, 0.84)], glass_dark
        )
        window(
            "rear_door",
            [(-0.82, side, 0.14), (-0.08, side, 0.14), (-0.08, side, 0.84), (-0.82, side, 0.84)],
            glass_dark,
        )
        y = side * HALF_WIDTH
        box("strip", (TAIL + 3.0, y - side * 0.1, 6.7), (NOSE - 3.0, y + side * 0.12, 8.1), strip, root, lined=False)
        for x, stuff, out in ((NOSE, headlamp, 1.0), (TAIL, tail_lamp, -1.0)):
            lamp(x, out, side, stuff, root)
    box("grille", (NOSE - 0.3, -4.6, 5.3), (NOSE + 0.2, 4.6, 8.3), glass_dark, root, lined=False)
    for x, out in ((NOSE, 1.0), (TAIL, -1.0)):
        box(
            "bumper",
            (x - out * 1.0, -HALF_WIDTH + 1.2, 3.4),
            (x + out * 0.8, HALF_WIDTH - 1.2, 4.9),
            chrome,
            root,
            lined=False,
        )
    return root


# ---------------------------------------------------------------- the camera ---


def lowest_row(root, pitch):
    """How low the car reaches in the picture at its present heading, in pixels from its centre."""
    bpy.context.view_layer.update()
    graph = bpy.context.evaluated_depsgraph_get()
    low = math.inf
    for part in root.children:
        if part.hide_render:
            continue
        shape = part.evaluated_get(graph)
        for vertex in shape.data.vertices:
            at = shape.matrix_world @ vertex.co
            low = min(low, at.y * math.sin(pitch) + at.z * math.cos(pitch))
    return low


def aim(scene, root, view, scale):
    """Turns the car to the view's heading and stands it on the canvas's ground row."""
    camera = scene.camera
    heading, width, height, empty = VIEWS[view]
    pitch = math.radians(PITCH)
    root.rotation_euler = Euler((0.0, 0.0, math.radians(heading)))
    bottom = lowest_row(root, pitch) - OUTLINE - empty
    up = Vector((0.0, math.sin(pitch), math.cos(pitch)))
    back = Vector((0.0, -math.cos(pitch), math.sin(pitch)))
    camera.location = up * (bottom + height / 2.0) + back * 200.0
    camera.rotation_euler = Matrix((Vector((1.0, 0.0, 0.0)), up, back)).transposed().to_euler()
    camera.data.ortho_scale = max(width, height)
    scene.render.resolution_x = width * scale
    scene.render.resolution_y = height * scale


def set_up(scale):
    """The renderer, the lines and the camera, the same for every view."""
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 4
    scene.cycles.use_denoising = False
    scene.cycles.max_bounces = 0
    scene.render.film_transparent = True
    # Blender's default dithering would shift a flat colour by a step or two.
    scene.render.dither_intensity = 0.0
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    scene.render.use_freestyle = True
    scene.render.line_thickness_mode = "ABSOLUTE"
    lines = bpy.context.view_layer.freestyle_settings
    lines.crease_angle = math.radians(140.0)
    for old in list(lines.linesets):
        lines.linesets.remove(old)
    folds = lines.linesets.new("folds")
    folds.select_silhouette = False
    folds.select_border = folds.select_crease = folds.select_contour = True
    # `outline()` draws the line round the whole car.
    folds.select_external_contour = folds.exclude_external_contour = True
    folds.select_by_collection = True
    folds.collection = bpy.data.collections[UNLINED]
    folds.collection_negation = "EXCLUSIVE"
    folds.linestyle = bpy.data.linestyles.new("folds")
    folds.linestyle.color = linear(LINE_INSIDE)[:3]
    folds.linestyle.thickness = FOLD * scale
    folds.linestyle.caps = "ROUND"
    camera = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    camera.data.type = "ORTHO"
    camera.data.clip_end = 1000.0
    scene.collection.objects.link(camera)
    scene.camera = camera
    return scene


def outline(path, scale):
    """Draws the line round the whole car into the finished picture, outside its silhouette.

    Blender's line tool lines each part on its own, which leaves stubs wherever a bumper or a wheel
    meets the body, so the silhouette's line is the picture's own alpha grown by the line's width.
    """
    picture = bpy.data.images.load(str(path))
    picture.alpha_mode = "STRAIGHT"
    picture.colorspace_settings.name = "Non-Color"
    width, height = picture.size
    pixels = np.empty(width * height * 4, dtype=np.float32)
    picture.pixels.foreach_get(pixels)
    pixels = pixels.reshape(height, width, 4)
    solid = pixels[..., 3] > 0.5
    reach = round(OUTLINE * scale)
    padded = np.pad(solid, reach)
    grown = np.zeros_like(solid)
    for dy in range(-reach, reach + 1):
        for dx in range(-reach, reach + 1):
            if dx * dx + dy * dy <= reach * reach:
                grown |= padded[reach + dy : reach + dy + height, reach + dx : reach + dx + width]
    line = [int(LINE[i : i + 2], 16) / 255.0 for i in (0, 2, 4)]
    pixels[~solid] = (0.0, 0.0, 0.0, 0.0)
    pixels[grown & ~solid] = (*line, 1.0)
    pixels[solid, 3] = 1.0
    bpy.data.images.remove(picture)
    # Saved from a new image, which carries none of the render's own notes (its date, its duration),
    # so a second run writes the same bytes.
    finished = bpy.data.images.new("finished", width, height, alpha=True)
    finished.pixels.foreach_set(pixels.ravel())
    finished.filepath_raw = str(path)
    finished.file_format = "PNG"
    finished.save()
    bpy.data.images.remove(finished)


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="car.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--view", action="append", choices=list(VIEWS), help="one view (repeatable)")
    parser.add_argument("--scale", type=int, default=16, help="times the game's size (16)")
    parser.add_argument("--blend", type=Path, help="also save the scene as this .blend file")
    options = parser.parse_args(given)
    options.out.mkdir(parents=True, exist_ok=True)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    root = build()
    scene = set_up(options.scale)
    if options.blend:
        # Saved before any picture is rendered, and with the file browsers emptied, so that the file
        # names no folder of the machine that saved it.
        aim(scene, root, "side", options.scale)
        for screen in bpy.data.screens:
            for space in (space for area in screen.areas for space in area.spaces):
                if space.type == "FILE_BROWSER" and space.params:
                    # A shorter name leaves the rest of the longer one behind it in the file.
                    space.params.directory = b"/" * 400
                    space.params.directory = b"//"
        bpy.ops.wm.save_as_mainfile(filepath=str(options.blend.resolve()), compress=True)
    for view in options.view or VIEWS:
        aim(scene, root, view, options.scale)
        path = options.out.resolve() / f"car_{view}@{options.scale}x.png"
        scene.render.filepath = str(path)
        started = time.monotonic()
        bpy.ops.render.render(write_still=True)
        outline(path, options.scale)
        print(f"{view}: {time.monotonic() - started:.1f} s")


main()
