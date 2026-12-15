"""Renders a modelled vehicle of the game at a size of its own, as big in the game's pixels as it would be on the street.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python sized.py -- --vehicle car --size 1.25 --out DIR

Each vehicle is built by its own script, run from its own folder, and nothing of them is copied. Here every point of the
finished model is moved `--size` times as far from the spot it stands on, and the canvas grows with it. The camera, the
light, the steps of color and the width of the line stay what they are, so this is the picture the game would hold at that
size and no enlarged one.

Under DIR it writes `<vehicle>_<direction>.png`, its long shadow in `shadow/`, and `report.json` with the shadow's canvas
and, for each direction, how many rows over the foot of the picture the ground under the vehicle's middle is. The crowd's
car comes in the game's five views and in its three parts, the body white for the game's paint.

`--worker` is for the repair van: how big the worker is, as a share of somebody of the crowd. `--depth` is how much of him
is below the ground, in the pixels of somebody as big as the crowd (he is 41.5 high).
"""

import argparse
import functools
import json
import math
import operator
import sys
import types
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
WHEELS = EVIDENCE / "busy-koala-wheels-with-spokes-2026-12-14" / "wheels.py"
OTHERS = {
    "delivery_van": EVIDENCE / "brisk-toad-blender-delivery-van-2026-12-14" / "delivery_van.py",
    "delivery_truck": EVIDENCE / "brisk-toad-boxy-delivery-truck-2026-12-14" / "boxy_truck.py",
    "fire_truck": EVIDENCE / "brisk-toad-fire-truck-real-2026-12-14" / "fire_truck.py",
    "ice_cream_van": EVIDENCE / "rosy-kestrel-ice-cream-van-2026-12-14" / "ice_cream_van.py",
    "repair_van": EVIDENCE / "quiet-bunny-sewer-repair-van-2026-12-14" / "sewer_van.py",
}
WAYS = ("east", "west", "south", "north")
LINE_OUT = 0.4  # how far the line round a vehicle reaches outside it (`STYLES["street"]` of `parts.py`)


def script(path, name, closing="main()\n"):
    """A script as a module, without the closing lines that run it."""
    module = types.ModuleType(name)
    module.__file__ = str(path)
    sys.modules[name] = module
    text = path.read_text(encoding="utf-8")
    assert text.endswith(closing), path.name
    exec(compile(text.removesuffix(closing), str(path), "exec"), module.__dict__)
    return module


def grown(build, size):
    """What builds the vehicle, its every point moved `size` times as far from the spot it stands on."""

    def made():
        root = build()
        for mesh in {part.data for part in root.children if part.type == "MESH"}:
            mesh.transform(Matrix.Scale(size, 4))
        return root

    return made


def canvas(view, size):
    """A view's canvas for a vehicle of that size. Its width stays even, so that its middle is between two pixels."""
    heading, wide, high, empty = view
    return heading, 2 * math.ceil(wide * size / 2), math.ceil((high - empty) * size) + empty, empty


def shadows(police, build, directions, out, raised=0.0):
    """The long shadow in each direction, pressed from this model by the script of the crowd's shadows, and where the
    ground under the vehicle's middle is. `raised` is how far `build` lifts the model back onto the ground."""
    car = police.car
    long = police.script(police.SHADOWS, "shadows")
    press = long.without_its_last_line(long.WALKER / "shadow.py", "shadow")
    press.DIRECTIONS = directions
    up = raised * math.cos(math.radians(car.PITCH))
    middle = {}

    def lowest(root, pitch):
        row = car.lowest_row(root, pitch) + up
        middle[round(math.degrees(root.rotation_euler.z))] = round(LINE_OUT - row, 2)
        return row

    model = types.SimpleNamespace(build=build, VIEWS=car.VIEWS, PITCH=car.PITCH, lowest_row=lowest)
    shapes = long.car_shadows(press, model, long.LENGTH)
    report = long.render_all(press, {f"police_{name}": shape for name, shape in shapes.items()}, out)
    report["middle"] = {way: middle[round(car.VIEWS[view][0])] for way, (view, _) in directions.items()}
    return report


# ------------------------------------------------------------ the crowd's car and the police car ---


def with_spokes(name, options):
    """The crowd's car or the police car, with the crowd's wheels and its arches closed, as `wheels.py` makes them."""
    wheels = script(WHEELS, "wheels", "options = arguments()\nmain()\n")
    wheels.options = types.SimpleNamespace(out=options.out)
    plain = wheels.model

    def model(which):
        police, build, half = plain(which)
        police.car.VIEWS = {way: canvas(view, options.size) for way, view in police.car.VIEWS.items()}
        return police, grown(build, options.size), half * options.size

    wheels.model = model
    police, _root, rendered, _moved = wheels.stage(name, True, options.scale)
    views = ("side", "front", "back") if name == "car" else WAYS
    for view in views:
        small = rendered(view, wheels.DESIGNS["muted"], 0.0)
        if name == "car":
            for part in small:
                police.cut.save(options.out / f"car_{view}_{part}.png", *small[part])
        else:
            whole = police.one_body({"body": police.one_body(small), "trim": small["wheels"]})
            police.cut.save(options.out / f"{name}_{view}.png", *whole)

    police, build, half = model(name)
    raised = 0.0

    def on_the_ground():
        """With its arches closed the car's tires reach lower in the model, so it is stood back on the ground."""
        nonlocal raised
        root = build()
        before = wheels.spots(root)[0]
        wheels.close(police.car, root, half)
        after = wheels.spots(root)[0]
        raised = (before.up - before.radius) - (after.up - after.radius)
        root.location.z = raised
        return root

    bpy.ops.wm.read_factory_settings(use_empty=True)
    root = build()
    wheels.held(police.car, root)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    on_the_ground()
    if name == "car":
        views = {"east": ("side", False), "west": ("side", True), "south": ("front", False), "north": ("back", False)}
    else:
        views = {way: (way, False) for way in WAYS}
    report = shadows(police, on_the_ground, views, options.out / "shadow", raised)
    for way in views:
        (options.out / "shadow" / f"police_car_{way}.png").replace(options.out / "shadow" / f"{name}_{way}.png")
    (options.out / "report.json").write_text(json.dumps({"shadow": report}, indent=1) + "\n", encoding="utf-8")


# ------------------------------------------------------------------------ the vans and the truck ---


def building(name, module):
    """What builds it, as the player was last shown it."""
    if name == "fire_truck":
        return functools.partial(module.build, set(module.ADDED))
    if name == "delivery_truck":
        return functools.partial(module.build, module.INSIDE_LIGHT)
    if name == "ice_cream_van":
        return functools.partial(module.build, module.VERSIONS["without"], module.RIGHT)
    return module.build


def vehicle(name, options):
    """The others, each rendered by `van.py` as its own script has it done."""
    module = script(OTHERS[name], name)
    van = module.van
    build = building(name, module)
    if name == "repair_van":
        van.car.lowest_row = module.site.lowest_row
        site_for(module, options)
    build = grown(build, options.size)
    canvases = {way: canvas(module.CANVASES[way], options.size) for way in options.view or WAYS}
    ways = {way: (way, False) for way in canvases}
    van.police.long_shadows = lambda out: shadows(van.police, build, ways, out)
    van.render(name, build, canvases, types.SimpleNamespace(out=options.out, scale=options.scale, blend=options.blend))


# ---------------------------------------------------------------------------------- the measures ---


def measured(out):
    """Every vehicle's measures at today's size, off its model, into one file: how far it reaches from its middle to the
    front, the rear, the left and the right near the ground, where its mirrors and a counter are not; how wide it is with
    those; how high the edge of its roof is at the side; and how high the whole is."""
    found = {}
    for name in ("car", "police_car", *OTHERS):
        for old in ("van", "work_site", "boxy_truck", "wheels", "police_car"):
            sys.modules.pop(old, None)
        if name in OTHERS:
            module = script(OTHERS[name], name)
            build = building(name, module)
            roof = operator.attrgetter(ROOFS[name])(module)
        else:
            police = script(police_script(), "police_car")
            if name == "police_car":
                police.measures()
            build, roof = police.build if name == "police_car" else police.car.build, police.car.ROOF
        bpy.ops.wm.read_factory_settings(use_empty=True)
        root = build()
        bpy.context.view_layer.update()
        graph = bpy.context.evaluated_depsgraph_get()
        spots = []
        for part in root.children:
            if part.type == "MESH" and not part.name.startswith(("arch", "ground", "shaft")):
                shape = part.evaluated_get(graph)
                spots += [at for at in (shape.matrix_world @ v.co for v in shape.data.vertices) if at.z >= -0.01]
        low = [at for at in spots if at.z < NEAR_THE_GROUND]
        found[name] = {
            "front": max(at.x for at in low),
            "rear": -min(at.x for at in low),
            "left": max(at.y for at in low),
            "right": -min(at.y for at in low),
            "width with all that stands out": max(at.y for at in spots) - min(at.y for at in spots),
            "roof": roof,
            "height": max(at.z for at in spots),
        }
        found[name] = {what: round(value, 1) for what, value in found[name].items()}
    (out / "measures.json").write_text(json.dumps(found, indent=1) + "\n", encoding="utf-8")


NEAR_THE_GROUND = 9.0
ROOFS = {
    "delivery_van": "DELIVERY.height",
    "delivery_truck": "TRUCK.height",
    "fire_truck": "ROOF",
    "ice_cream_van": "EAVES",
    "repair_van": "HIGH",
}


def police_script():
    return EVIDENCE / "brisk-toad-blender-police-car-2026-12-14" / "police_car.py"


# -------------------------------------------------------------------------- the repair van's site ---


def site_for(sewer, options):
    """Sets the sizes of what belongs to people at the repair van's site, whatever the size of the van.

    The whole model grows afterwards, so a thing that shall not is made that much smaller here. The hole, its ring, its
    rail and its cover stay as wide as they are, since somebody has to fit through it and nobody grows. The worker is as
    big as he is asked to be, and stands deeper in the hole, under a hat that is no wider than a head with a hat is.
    """
    site, back = sewer.site, 1.0 / options.size
    for name in ("HOLE", "RIM", "RAIL"):
        setattr(site, name, getattr(site, name) * back)
    site.WAIST = options.depth
    middle = Vector((*sewer.SITE[:2], 0.0))

    worker, cover, rimmed, smooth = site.worker, site.cover, site.rimmed, site.smooth

    def smaller(place, share):
        made = site.Place(place.root, place.at, place.turned)
        made.to = place.to @ Matrix.Scale(share, 4)
        return made

    def the_worker(place):
        there = set(place.root.children)
        here = site.Place(place.root, middle + (Vector(place.at) - middle) * back, place.turned)
        worker(smaller(here, options.worker * back))
        hat = [part for part in place.root.children if part not in there and part.name.startswith("hat")]
        points = [vertex.co for part in hat for vertex in part.data.vertices]
        low = min(at.z for at in points)
        across = [(min(at[n] for at in points) + max(at[n] for at in points)) / 2 for n in (0, 1)]
        for at in points:
            at.x, at.y = (c + (v - c) * HAT[0] for v, c in zip(at.xy, across, strict=True))
            at.z = low + (at.z - low) * HAT[1]

    def the_cover(place, at):
        here = site.Place(place.root, place.to @ Vector((*at, 0.0)))
        cover(smaller(here, back), (0.0, 0.0))

    def path(points, *rest):
        """The hoses' way, its end pulled in with the hole."""
        near = [Vector(at) for at in points]
        for at in near:
            if math.hypot(at.x - middle.x, at.y - middle.y) < 5.6:
                at.xy = middle.xy + (at.xy - middle.xy) * back
        return smooth(near, *rest)

    site.worker, site.cover, site.smooth = the_worker, the_cover, path
    # The dark line round what stands before something else is as broad as at today's size.
    site.rimmed = lambda root, names: rimmed(root, names, 0.34 * back)


# How wide and how high the hat is, as a share of the one the worker had.
HAT = (0.94, 0.8)


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="sized.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument(
        "--vehicle", required=True, choices=["car", "police_car", *OTHERS, "measures"], help="which, or all measured"
    )
    parser.add_argument("--size", type=float, default=1.0, help="times the size it has today (1)")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--view", action="append", choices=WAYS, help="one direction of a van (repeatable; all four)")
    parser.add_argument("--worker", type=float, default=1.0, help="the repair van's worker, of a passer-by's size (1)")
    parser.add_argument("--depth", type=float, default=26.0, help="how much of him is below the ground (26)")
    parser.add_argument("--scale", type=int, default=16, help="times the game's size it is rendered at (16)")
    parser.add_argument("--blend", type=Path, help="also save the scene of a van as this .blend file")
    options = parser.parse_args(given)
    options.out = options.out.resolve()
    if options.vehicle == "measures":
        return measured(options.out)
    for folder in ("passes", "shadow"):
        (options.out / folder).mkdir(parents=True, exist_ok=True)
    (vehicle if options.vehicle in OTHERS else with_spokes)(options.vehicle, options)


main()
