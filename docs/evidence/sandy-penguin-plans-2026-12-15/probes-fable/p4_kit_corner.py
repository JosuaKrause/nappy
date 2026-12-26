"""Probe 4 (round 2, Fable): a piece of street at the proposed scale, modelled and rendered the way
the vehicles and the parents are, to check four claims of the design with numbers:

1. a building modelled with a storey of 83.55 units and a footprint shorter than its lot by the
   wall's drawn height fills exactly its lot in the picture (wall 64 px a storey, roof to the lot's
   north edge), under the vehicles' camera (40 degrees down);
2. a ground tile modelled with a pattern whose period is a whole number of pixels repeats without a
   seam (the same picture one tile to the east and one tile to the north);
3. a shadow pressed flat along the long shadows' light (half the height west, half south) lies on
   the roof under a water tower and falls past the roof's edge onto the street;
4. what a door 32 by 54 px looks like beside the mother's own picture.

Run (Blender 5.2, no window, nothing installed):

    blender --background --factory-startup --python-exit-code 1 --python p4_kit_corner.py -- \
        --out <folder> [--mother <art/illustrated/mother/stand_south.png>]

Writes corner.png (the game's pixels), corner-x4.png (hard pixels, four times), and prints the
measurements.  A probe, not a pipeline: the kit's parts are boxes with real depth, the style is the
car's (flat steps of one colour by how a face meets the light, no lamp).
"""
import argparse
import math
import sys
from pathlib import Path

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector

PITCH = math.radians(40.0)
S, C = math.sin(PITCH), math.cos(PITCH)
LIGHT = Vector((0.0, -0.45, 0.89)).normalized()  # the car's shading light
TONES = [(-1.0, 0.62), (0.10, 0.74), (0.40, 0.84), (0.72, 1.0)]
FALL = 0.5  # the long shadows': half the height to the west and half to the south
SHADOW_ALPHA = 0.22  # BuildingShadows.BUILDING_SHADOW_ALPHA
SCALE = 4

TILE = 32.0
CANVAS = (256, 352)
ROAD_PX, SIDEWALK_PX, LOT_PX = 64.0, 64.0, 192.0
STOREY_PX, STOREYS = 64.0, 2
STOREY = STOREY_PX / C  # 83.55 units of height show as 64 px
WALL = STOREY * STOREYS
Y_SIDEWALK = ROAD_PX / S
Y_LOT = (ROAD_PX + SIDEWALK_PX) / S
LOT_DEPTH = LOT_PX / S
PARAPET = 5.0  # units high; it shows as 3.8 px over the roof's far edge
MODEL_DEPTH = (LOT_PX - STOREY_PX * STOREYS - PARAPET * C) / S  # the lot less what the wall and the parapet take of its picture
X0, X1 = 32.0, 224.0  # the lot, six tiles wide: three bays of 64


def linear(code):
    ch = [int(code[i : i + 2], 16) / 255.0 for i in (0, 2, 4)]
    return (*(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in ch), 1.0)


def toned(code, share):
    return "".join(f"{round(int(code[i : i + 2], 16) * share):02x}" for i in (0, 2, 4))


def material(name, code, flat=False):
    made = bpy.data.materials.new(name)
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


GROUPS = {"ground": [], "built": [], "shadow": []}


def box(name, lo, hi, stuff, group):
    mesh = bpy.data.meshes.new(name)
    work = bmesh.new()
    bmesh.ops.create_cube(work, size=1.0)
    size = Vector(hi) - Vector(lo)
    centre = (Vector(hi) + Vector(lo)) / 2.0
    bmesh.ops.scale(work, vec=size, verts=work.verts)
    bmesh.ops.translate(work, vec=centre, verts=work.verts)
    work.to_mesh(mesh)
    work.free()
    mesh.materials.append(stuff)
    made = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(made)
    GROUPS[group].append(made)
    return made


def cone(name, centre, r1, r2, depth, stuff, group):
    mesh = bpy.data.meshes.new(name)
    work = bmesh.new()
    bmesh.ops.create_cone(work, cap_ends=True, segments=20, radius1=r1, radius2=r2, depth=depth)
    bmesh.ops.translate(work, vec=Vector(centre), verts=work.verts)
    work.to_mesh(mesh)
    work.free()
    mesh.materials.append(stuff)
    made = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(made)
    GROUPS[group].append(made)
    return made


def pressed(source, floor, stuff, clip=None):
    """A copy of `source` pressed flat onto the plane z = floor along the shadows' light, and cut to
    the rectangle `clip` (x0, y0, x1, y1) where one is given."""
    mesh = source.data.copy()
    work = bmesh.new()
    work.from_mesh(mesh)
    for vertex in work.verts:
        rise = max(vertex.co.z - floor, 0.0)
        vertex.co = Vector((vertex.co.x - FALL * rise, vertex.co.y - FALL * rise, floor + 0.05))
    if clip:
        x0, y0, x1, y1 = clip
        for point, normal in (((x0, 0, 0), (-1, 0, 0)), ((x1, 0, 0), (1, 0, 0)),
                              ((0, y0, 0), (0, -1, 0)), ((0, y1, 0), (0, 1, 0))):
            geometry = work.verts[:] + work.edges[:] + work.faces[:]
            bmesh.ops.bisect_plane(work, geom=geometry, plane_co=Vector(point),
                                   plane_no=Vector(normal), clear_outer=True)
    work.to_mesh(mesh)
    work.free()
    mesh.materials.clear()
    mesh.materials.append(stuff)
    made = bpy.data.objects.new(source.name + ".shadow", mesh)
    bpy.context.scene.collection.objects.link(made)
    GROUPS["shadow"].append(made)
    return made


def build():
    asphalt = material("asphalt", "46464f", flat=True)
    line = material("line", "c9a93f", flat=True)
    slab = material("slab", "8b8478", flat=True)
    seam = material("seam", "7a7469", flat=True)
    kerb = material("kerb", "a49b8c")
    wall = material("wall", "b98f73")
    plinth = material("plinth", "8d7a6c")
    stone = material("stone", "c8c0b0")
    dark = material("dark", "2a2630", flat=True)
    leaf = material("leaf", "3f5c4e")
    glass = material("glass", "556779", flat=True)
    lit = material("lit", "e9c27a", flat=True)
    shop = material("shop", "4d6a4b")
    awning = material("awning", "b5483c")
    roof = material("roof", "6c6a72")
    tank = material("tank", "8a6a4e")
    steel = material("steel", "4a464f")
    white = material("white", "ffffff", flat=True)

    width = float(CANVAS[0])
    # The ground: road, its yellow line along the middle, the sidewalk and the lot's ground.
    box("road", (0, 0, -1), (width, Y_SIDEWALK, 0), asphalt, "ground")
    box("line", (0, (ROAD_PX / 2 - 2) / S, 0), (width, (ROAD_PX / 2 + 2) / S, 0.02), line, "ground")
    box("sidewalk", (0, Y_SIDEWALK, -1), (width, Y_LOT + LOT_DEPTH, 0), slab, "ground")
    # Slabs 16 px wide and 16 px deep in the picture, laid in a bond: the pattern repeats every 16 px
    # east and every 32 px north, so every tile of 32 shows the same picture.
    row = 16.0 / S
    rows = round((Y_LOT + LOT_DEPTH - Y_SIDEWALK) / row)
    for r in range(rows):
        y = Y_SIDEWALK + r * row
        box("seam", (0, y - 0.5 / S, 0), (width, y + 0.5 / S, 0.02), seam, "ground")
        x = 8.0 if r % 2 else 0.0
        while x < width:
            box("seam", (x - 0.5, y, 0), (x + 0.5, y + row, 0.02), seam, "ground")
            x += 16.0
    # The curb: a stone 5 wide and 4 high along the sidewalk's edge, with real depth.
    box("kerb", (0, Y_SIDEWALK, 0), (width, Y_SIDEWALK + 5.0 / S * 0.6, 4.0), kerb, "ground")

    # The building: its south wall on the lot's south edge, shorter than the lot by the wall's
    # drawn height, so the roof's far edge lands on the lot's far edge in the picture.
    y0, y1 = Y_LOT, Y_LOT + MODEL_DEPTH
    body = box("body", (X0, y0, 0), (X1, y1, WALL), wall, "built")
    box("roof", (X0 + 4, y0 + 4, WALL), (X1 - 4, y1 - 4, WALL + 0.1), roof, "built")
    for lo, hi in (((X0, y0, WALL), (X1, y0 + 4, WALL + PARAPET)), ((X0, y1 - 4, WALL), (X1, y1, WALL + PARAPET)),
                   ((X0, y0, WALL), (X0 + 4, y1, WALL + PARAPET)), ((X1 - 4, y0, WALL), (X1, y1, WALL + PARAPET))):
        box("parapet", lo, hi, stone, "built")
    box("plinth", (X0, y0 - 1, 0), (X1, y0, 9), plinth, "built")
    box("floor band", (X0, y0 - 1, STOREY - 3), (X1, y0, STOREY + 2), stone, "built")

    def opening(x, w, z, h, fill, frame=True, proud=0.0):
        """An opening in the south wall: a dark reveal, its fill, a stone frame round it; `proud` is
        how far in front of the wall the panel it is cut in stands."""
        box("reveal", (x, y0 - proud - 0.2, z), (x + w, y0 + 0.1, z + h), dark, "built")
        box("fill", (x + 1.5, y0 - proud - 0.4, z), (x + w - 1.5, y0 - proud - 0.2, z + h - 1.5), fill, "built")
        if frame:
            box("lintel", (x - 3, y0 - 2, z + h), (x + w + 3, y0, z + h + 5), stone, "built")
            box("jamb", (x - 3, y0 - 1.5, z), (x, y0, z + h), stone, "built")
            box("jamb", (x + w, y0 - 1.5, z), (x + w + 3, y0, z + h), stone, "built")

    door_h = 54.0 / C  # 54 px in the picture
    # Bay 1: the entrance door, 32 wide and 54 px high, a step under it.
    opening(X0 + 16, 32, 0, door_h, leaf)
    box("door split", (X0 + 31.6, y0 - 0.6, 0), (X0 + 32.4, y0 - 0.4, door_h - 1.5), dark, "built")
    box("step", (X0 + 12, y0 - 6, 0), (X0 + 52, y0, 2.5), stone, "built")
    # Bays 2 and 3: a shop front 128 wide: its door, its display window, the sign band, an awning.
    sx = X0 + 64
    box("shop", (sx + 2, y0 - 1.5, 0), (sx + 126, y0, STOREY - 4), shop, "built")
    opening(sx + 8, 32, 0, door_h, glass, frame=False, proud=1.5)
    opening(sx + 50, 68, 14, 46, lit, frame=False, proud=1.5)
    box("sign", (sx + 6, y0 - 2.5, door_h + 3), (sx + 122, y0 - 1.5, STOREY - 6), stone, "built")
    box("awning", (sx + 46, y0 - 16, 62), (sx + 122, y0 - 1.5, 66), awning, "built")
    # The floor above: three windows 26 wide and 33 px high, the sill 20 px above the floor.
    for bay in range(3):
        x = X0 + bay * 64 + 19
        opening(x, 26, STOREY + 20 / C, 33 / C, lit if bay == 1 else glass)
        box("sill", (x - 3, y0 - 3, STOREY + 20 / C - 3), (x + 29, y0, STOREY + 20 / C), stone, "built")

    # The water tower on the roof: four legs, a tank and its cap; 84 units from foot to tip.
    tx, ty = X0 + 118, y0 + 52
    parts = []
    for dx in (-12, 12):
        for dy in (-12, 12):
            parts.append(box("leg", (tx + dx - 1.5, ty + dy - 1.5, WALL), (tx + dx + 1.5, ty + dy + 1.5, WALL + 30), steel, "built"))
    parts.append(box("deck", (tx - 16, ty - 16, WALL + 28), (tx + 16, ty + 16, WALL + 31), steel, "built"))
    parts.append(cone("tank", (tx, ty, WALL + 31 + 20), 19, 19, 40, tank, "built"))
    parts.append(cone("cap", (tx, ty, WALL + 71 + 6.5), 21, 1, 13, steel, "built"))

    # The shadows, pressed flat along the light: the tower's on the roof, cut at the roof's edge,
    # and the tower's and the building's on the street.
    for part in parts:
        pressed(part, WALL + 0.1, white, clip=(X0 + 4, y0 + 4, X1 - 4, y1 - 4))
        pressed(part, 0.0, white)
    pressed(body, 0.0, white)
    return {"tower_foot": (tx, ty), "tower_top": WALL + 84.0, "y0": y0, "y1": y1}


def set_up():
    scene = bpy.context.scene
    for thing in list(scene.objects):
        bpy.data.objects.remove(thing)
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 4
    scene.cycles.use_denoising = False
    scene.cycles.max_bounces = 0
    scene.render.film_transparent = True
    scene.render.dither_intensity = 0.0
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    scene.render.resolution_x = CANVAS[0] * SCALE
    scene.render.resolution_y = CANVAS[1] * SCALE
    camera = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    camera.data.type = "ORTHO"
    camera.data.clip_end = 4000.0
    up = Vector((0.0, S, C))
    back = Vector((0.0, -C, S))
    # The canvas's lower left corner is the ground point (0, 0, 0).
    camera.location = Vector((CANVAS[0] / 2.0, 0.0, 0.0)) + up * (CANVAS[1] / 2.0) + back * 1500.0
    camera.rotation_euler = Matrix((Vector((1.0, 0.0, 0.0)), up, back)).transposed().to_euler()
    camera.data.ortho_scale = float(max(CANVAS))
    scene.collection.objects.link(camera)
    scene.camera = camera
    return scene


def render(scene, path, show, holdout=()):
    for group, things in GROUPS.items():
        for thing in things:
            thing.hide_render = group not in show and group not in holdout
            thing.is_holdout = group in holdout
    scene.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)
    picture = bpy.data.images.load(str(path))
    picture.alpha_mode = "STRAIGHT"
    width, height = picture.size
    pixels = np.empty(width * height * 4, dtype=np.float32)
    picture.pixels.foreach_get(pixels)
    bpy.data.images.remove(picture)
    return pixels.reshape(height, width, 4)[::-1].astype(np.float64)


def small(big):
    """The picture at the game's size: the mean of each block of SCALE by SCALE, alpha weighted."""
    h, w = big.shape[0] // SCALE, big.shape[1] // SCALE
    blocks = big.reshape(h, SCALE, w, SCALE, 4)
    alpha = blocks[..., 3:4]
    total = alpha.sum(axis=(1, 3))
    colour = (blocks[..., :3] * alpha).sum(axis=(1, 3)) / np.maximum(total, 1e-9)
    return np.dstack([colour, total[..., 0] / (SCALE * SCALE)])


def save(pixels, path, times=1):
    out = np.clip(np.rint(pixels * 255.0), 0, 255) / 255.0
    if times > 1:
        out = np.repeat(np.repeat(out, times, axis=0), times, axis=1)
    h, w = out.shape[:2]
    picture = bpy.data.images.new("out", w, h, alpha=True)
    picture.alpha_mode = "STRAIGHT"
    picture.colorspace_settings.name = "sRGB"
    picture.pixels.foreach_set(out[::-1].astype(np.float32).ravel())
    picture.filepath_raw = str(path)
    picture.file_format = "PNG"
    picture.save()
    bpy.data.images.remove(picture)


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--out", required=True)
    ap.add_argument("--mother", default="")
    args = ap.parse_args(argv)
    out = Path(args.out)
    out.mkdir(parents=True, exist_ok=True)
    scene = set_up()
    facts = build()
    colour = small(render(scene, out / "_colour.png", show=("ground", "built")))
    shade = small(render(scene, out / "_shade.png", show=("shadow",), holdout=("built",)))
    built = small(render(scene, out / "_built.png", show=("built",)))
    for scrap in ("_colour.png", "_shade.png", "_built.png"):
        (out / scrap).unlink()
    picture = colour.copy()
    picture[..., :3] *= 1.0 - SHADOW_ALPHA * shade[..., 3:4]

    H = CANVAS[1]
    row_of = lambda up: H - up  # picture row of a height `up` px above the canvas's foot
    print("== 1. the building fills its lot ==")
    col = int(X0 + 100)
    solid = np.nonzero(built[:, col, 3] > 0.5)[0]
    print(f"column {col}: built from row {solid.min()} to {solid.max()} "
          f"(the lot is rows {row_of(ROAD_PX + SIDEWALK_PX + LOT_PX):.0f} to {row_of(ROAD_PX + SIDEWALK_PX) - 1:.0f}); "
          f"the tower stands higher in its own columns")
    edge = int(X0 + 10)
    solid = np.nonzero(built[:, edge, 3] > 0.5)[0]
    print(f"column {edge} (no tower over it): built rows {solid.min()}..{solid.max()}, "
          f"{solid.max() - solid.min() + 1} rows for a lot of {LOT_PX:.0f} "
          f"(the plinth and the step stand up to {6 * S:.1f} px on the sidewalk's picture)")
    print(f"storey {STOREY:.2f} units = {STOREY * C:.1f} px; wall {WALL:.1f} units = {WALL * C:.0f} px; "
          f"the model is {MODEL_DEPTH:.1f} units deep on a lot of {LOT_DEPTH:.1f}")

    print("== 2. the paving repeats ==")
    a = colour[int(row_of(ROAD_PX + 56)) : int(row_of(ROAD_PX + 24)), 64:96, :3]  # one tile, clear of the curb
    east = colour[int(row_of(ROAD_PX + 56)) : int(row_of(ROAD_PX + 24)), 96:128, :3]
    print(f"one sidewalk tile against the tile east of it: largest difference "
          f"{np.abs(a - east).max() * 255:.2f} of 255")
    r0 = int(row_of(ROAD_PX + SIDEWALK_PX + 160))
    lot = colour[r0 : r0 + 32, 228:256, :3]  # east of the building, out of every shadow
    lot_south = colour[r0 + 32 : r0 + 64, 228:256, :3]
    print(f"one paved tile east of the building against the tile south of it (32 px): largest difference "
          f"{np.abs(lot - lot_south).max() * 255:.2f} of 255")

    print("== 3. the shadows ==")
    rows, cols = np.nonzero(shade[..., 3] > 0.5)
    print(f"shade covers {len(rows)} px; west end at column {cols.min()}, south end at row {rows.max()}")
    by = facts["y0"] * S
    west = X0 - FALL * WALL
    south = by - FALL * WALL * S
    print(f"expected of the building alone: west end {west:.1f}, south end row {row_of(south):.1f} "
          f"({FALL * WALL:.1f} px west, {FALL * WALL * S:.1f} px south of a wall {WALL * C:.0f} px high)")
    tx, ty = facts["tower_foot"]
    roof_rows = shade[int(row_of(by + WALL * C + (facts['y1'] - facts['y0']) * S)) : int(row_of(by + WALL * C)), :, 3]
    print(f"shade on the roof: {int((roof_rows > 0.5).sum())} px")

    if args.mother:
        figure = bpy.data.images.load(args.mother)
        figure.alpha_mode = "STRAIGHT"
        fw, fh = figure.size
        raw = np.empty(fw * fh * 4, dtype=np.float32)
        figure.pixels.foreach_get(raw)
        raw = raw.reshape(fh, fw, 4)[::-1].astype(np.float64)
        for foot_x in (int(X0 + 32), int(X0 + 64 + 24)):
            foot_row = int(row_of((facts["y0"] - 14.0) * S))
            top, left = foot_row - fh, foot_x - fw // 2
            alpha = raw[..., 3:4]
            area = picture[top : top + fh, left : left + fw]
            area[..., :3] = raw[..., :3] * alpha + area[..., :3] * (1 - alpha)
        print(f"== 4. the mother ({fw} x {fh} canvas) stands at the entrance door and at the shop's ==")
    save(picture, out / "corner.png")
    save(picture, out / "corner-x4.png", times=4)
    print("wrote", out / "corner.png")


main()
