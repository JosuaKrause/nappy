"""Renders the long shadows of the street's fixtures, the way the game's long shadows are made.

Run by Blender, with no window and nothing installed beside it, from the root of the repository:

    blender --background --factory-startup --python-exit-code 1 --python \
        docs/evidence/spotted-moose-the-fixtures-as-pictures-2026-12-19/shadows.py -- --out DIR

It runs `shadows.py` of `coral-hedgehog-long-shadows-2026-12-14`, which makes the crowd's walkers' and cars' shadows, on
the fixtures. The sun is the same (`LENGTH`: half a pixel to the west and as far south for each pixel of height, on a camera
whose pitch is the walkers'). The shadow is the model pressed flat by the same function (`pressed()` of `shadow.py` in
`speckled-magpie-blender-walker-2026-12-13`) and rendered by the same function (`render_all()` of coral-hedgehog's
script): sixteen times the game's size, one ray through the middle of each pixel, the share of the pixel the shadow
covers as the alpha of a white picture, and one canvas for all of a kind with the ground point, the middle of the
fixture's foot, at `anchor`. Nothing of those scripts is copied.

The models are the ones the pictures were rendered from: `lights.py`, `curbside.py` and, for the bin, `bins.py`, whose
`RUNS` has the bin shut, with its heap where it overflows, since the sun through an open can draws bars on the ground.
Pictures that share a shape share a shadow: the colors of a lamp, a traffic light and a light for people on foot change
nothing but their glass, and the bin's three fillings share the can.

It writes `<name>.png` for each of the 39 shadows and `shadows_fixtures.json`, the canvas and the ground point of each
kind, into `--out`; with `--into PATH`, a `shadows.json`, it puts those entries into it and keeps every entry already there,
so it is run after the scripts that write the walkers', the cars' and the others' and a rerun of it costs them nothing. It stops when one of three checks fails:

- the fixtures' own pressing (`shadow()` of `bench.py`, which the outlines of `parts.json` come from) and `pressed()` give
  the same points, so the shadows are the outlines' from the same sun;
- a shadow falls to the west and to the south, as `falls_south_west()` has it;
- the walkers' shadows made here, by the scripts this one runs, are the installed pictures of
  `art/illustrated/long-shadows/`: most byte for byte, the others in one pixel by one level of 255, which is what the
  renderer's threads leave between two runs (`--no-walkers` leaves it out).
"""

import argparse
import ast
import json
import sys
import types
from pathlib import Path

import bpy
import numpy as np

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
EVIDENCE = HERE.parent
ROOT = EVIDENCE.parent.parent
FURNITURE = EVIDENCE / "sandy-penguin-the-streets-furniture-2026-12-19"
CURBSIDE = EVIDENCE / "sandy-penguin-mailbox-and-hydrants-2026-12-19"
BINS = EVIDENCE / "spotted-stork-the-bin-filling-2026-12-20"
LONG = EVIDENCE / "coral-hedgehog-long-shadows-2026-12-14" / "shadows.py"
PRESS = EVIDENCE / "speckled-magpie-blender-walker-2026-12-13" / "shadow.py"
WALKERS = EVIDENCE / "teal-osprey-modelled-pedestrians-2026-12-13"
INSTALLED = ROOT / "art/illustrated/long-shadows"
WAYS = ["south", "east", "north", "west"]


def without_its_last_line(path, name):
    """A script as a module, without the closing call that runs it."""
    tree = ast.parse(path.read_text(encoding="utf-8"), path.name)
    tree.body = tree.body[:-1]
    made = types.ModuleType(name)
    made.__file__ = str(path)
    exec(compile(tree, path.name, "exec"), made.__dict__)
    return made


def things():
    """What each shadow is of: its kind, its name and the builder of the model it is pressed from."""
    sys.path[:0] = [str(FURNITURE), str(CURBSIDE), str(BINS)]
    import bins
    import curbside
    import lights

    kinds = {}

    def add(kind, name, builder):
        kinds.setdefault(kind, {})[name] = builder

    for way in WAYS:
        add("street_lamp", f"street_lamp_{way}", lights.THINGS[f"street_lamp_{way}"])
        add("signal", f"signal_{way}", lights.THINGS[f"signal_{way}_dark"])
        add("walk_light", f"walk_{way}", lights.THINGS[f"walk_{way}_dark"])
        add("hydrant", f"hydrant_{way}", curbside.THINGS[f"hydrant_{way}"])
        add("mailbox", f"mailbox_{way}", curbside.THINGS[f"mailbox_{way}"])
        add("relay_box", f"relay_box_{way}", curbside.THINGS[f"relay_box_{way}"])
        add("news_boxes", f"news_boxes_{way}", curbside.THINGS[f"news_boxes_{way}"])
        add("bicycle", f"bicycle_{way}", curbside.THINGS[f"bicycle_{way}"])
    add("post", "post", curbside.THINGS["post"])
    for name in ("bike_stand_across", "bike_stand_up"):
        add("bike_stand", name, curbside.THINGS[name])
    add("bin", "bin", bins.RUNS["bin_full"])
    for heap in "abc":
        add("bin", f"bin_over_{heap}", bins.RUNS[f"bin_over_{heap}"])
    return kinds


def solid(scene):
    """The parts that cast a shadow, as `shadow()` of `bench.py` takes them."""
    return [
        (points, faces)
        for (_thing, _color, _smooth, kind), (points, faces) in scene.parts.items()
        if kind != "ground" and max(z for _x, _y, z in points) > 0.0
    ]


def pressed(press, stand, parts, length):
    """`pressed()` of the walkers' script over a model's parts, after checking `bench.py`'s own formula gives its points."""
    root = bpy.data.objects.new("root", None)
    bpy.context.scene.collection.objects.link(root)
    made = []
    for number, (points, faces) in enumerate(parts):
        mesh = bpy.data.meshes.new(f"part{number}")
        mesh.from_pydata(points, [], faces)
        part = bpy.data.objects.new(f"part{number}", mesh)
        bpy.context.scene.collection.objects.link(part)
        part.parent = root
        made.append(part)
    shape = press.pressed(root, False, length)
    for part in made:
        bpy.data.meshes.remove(part.data)
    bpy.data.objects.remove(root)
    own = [
        (x - length * max(z, 0.0), y - length * max(z, 0.0) / stand.S)
        for points, _faces in parts
        for x, y, z in points
    ]
    # `pressed()` takes the parts in the order the engine lists a root's children and the engine stores a point in single
    # precision, so each of its points is looked for among ours within a thousandth of a pixel.
    cells = {}
    for a, b in own:
        cells.setdefault((round(a), round(b)), []).append((a, b))
    for a, b, _z in shape[0]:
        near = (c for i in (-1, 0, 1) for j in (-1, 0, 1) for c in cells.get((round(a) + i, round(b) + j), ()))
        if not any(abs(a - c[0]) < 1e-3 and abs(b - c[1]) < 1e-3 for c in near):
            raise SystemExit(f"the fixtures' pressing and the walkers' differ at {a}, {b}")
    if len(shape[0]) != len(own):
        raise SystemExit("the fixtures' pressing and the walkers' have different points")
    return shape


def read(path):
    """A picture's levels, 0 to 255, as the engine reads it, so that two pictures are compared by what they hold."""
    picture = bpy.data.images.load(str(path))
    levels = np.rint(np.array(picture.pixels[:]) * 255.0).astype(int)
    bpy.data.images.remove(picture)
    return levels


def compare_states(long, press, stand, out):
    """What one shadow stands for: a lamp lit and dark, a light in each of its colors, the bin at each filling."""
    import lights

    sys.path.insert(0, str(BINS))
    import bins

    pairs = {}
    for way in WAYS:
        pairs[f"street_lamp_{way}"] = [lights.THINGS[f"street_lamp_{way}"], lights.THINGS[f"street_lamp_{way}_lit"]]
        for lamp in ["red", "amber", "green"] if way != "north" else []:
            pairs[f"signal_{way}"] = [*pairs.get(f"signal_{way}", [lights.THINGS[f"signal_{way}_dark"]]),
                                      lights.THINGS[f"signal_{way}_{lamp}"]]
        for state in ["stop", "walk"] if way != "north" else []:
            pairs[f"walk_{way}"] = [*pairs.get(f"walk_{way}", [lights.THINGS[f"walk_{way}_dark"]]),
                                    lights.THINGS[f"walk_{way}_{state}"]]
    pairs["bin"] = [bins.RUNS["bin_empty"], bins.RUNS["bin_half"], bins.RUNS["bin_full"]]
    scratch = out / "states"
    scratch.mkdir(exist_ok=True)
    worst = {}
    for name, builders in pairs.items():
        shapes = {}
        for number, builder in enumerate(builders):
            scene = stand.Scene()
            builder(scene)
            shapes[f"{name}_{number}"] = pressed(press, stand, solid(scene), long.LENGTH)
        long.render_all(press, shapes, scratch)
        first = read(scratch / f"{name}_0.png")
        worst[name] = max(int(abs(read(scratch / f"{name}_{n}.png") - first).max()) for n in range(1, len(builders)))
    print("states: the most one shadow differs from the first of its states, in levels of 255:", worst)
    return max(worst.values())


def compare_walkers(long, press, out):
    """The walkers' shadows by the scripts this one runs, against the installed pictures, byte for byte."""
    sys.path.insert(0, str(WALKERS))
    import walkers

    shapes = long.walker_shadows(press, walkers, long.LENGTH)
    long.falls_south_west(press, shapes)
    scratch = out / "walkers"
    scratch.mkdir(exist_ok=True)
    long.render_all(press, shapes, scratch)
    same, worst = [], 0
    for name in shapes:
        made, installed = (read(path / f"{name}.png") for path in (scratch, INSTALLED))
        if made.tobytes() == installed.tobytes():
            same.append(name)
        worst = max(worst, int(abs(made - installed).max()))
    print(f"walkers: {len(same)} of {len(shapes)} shadows equal the installed ones; the rest differ by {worst} of 255")
    if worst > 1:
        raise SystemExit("the walkers' shadows made here differ from the installed ones")
    return [len(same), len(shapes), worst]


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="shadows.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument(
        "--into",
        type=Path,
        help="a `shadows.json` to put the 11 entries of the fixtures into, keeping every other entry in it",
    )
    parser.add_argument("--no-walkers", action="store_true", help="leave out the check against the walkers' shadows")
    options = parser.parse_args(given)
    out = options.out.resolve()
    out.mkdir(parents=True, exist_ok=True)

    press = without_its_last_line(PRESS, "shadow")
    long = without_its_last_line(LONG, "long_shadows")
    sys.path.insert(0, str(FURNITURE))
    import stand

    shapes = {}
    for kind, named in things().items():
        shapes[kind] = {}
        for name, builder in named.items():
            scene = stand.Scene()
            builder(scene)
            shapes[kind][name] = pressed(press, stand, solid(scene), long.LENGTH)
    report = {"length": long.LENGTH}
    for kind, named in shapes.items():
        long.falls_south_west(press, named)
        report[kind] = long.render_all(press, named, out)
    (out / "shadows_fixtures.json").write_text(json.dumps(report, indent=1) + "\n")
    if options.into:
        kept = json.loads(options.into.read_text())
        kept |= {kind: entry for kind, entry in report.items() if isinstance(entry, dict)}
        options.into.write_text(json.dumps(kept, indent=1) + "\n")
    report["states_differ_by"] = compare_states(long, press, stand, out)
    if not options.no_walkers:
        report["walkers_equal"] = compare_walkers(long, press, out)
    print(json.dumps(report))


main()
