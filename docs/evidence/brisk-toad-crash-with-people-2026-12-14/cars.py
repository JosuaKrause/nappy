"""Stands the two crashed cars the player said yes to in the crash that people stand round, and renders them.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python cars.py -- --out DIR [--at LAYOUT] [--cars SHARE] [--blend FILE]

The cars, their damage and what lies on the road are `crashed_cars.py` and `wrecks.py` (brisk-toad, pull request #2319),
which run from their own folder and are not copied; only where each car lies is this folder's, in `scene.py`. `--cars`
is how large the two cars are beside the people, 1 being the size they have on the street today; `--at real` lays them as
`scene.py`'s layout of that name has it, cars and all, and a `--cars` beside it still sets their size.

For each of the two streets it writes, on one canvas a street, `<street>_road.png` (what lies on the road),
`<street>_blue.png` and `<street>_red.png` (the two cars), `<street>_steam_<0, 1>.png`, the four put together as
`<street>.png`, the same at sixteen times the size under `large/`, the long shadow of the cars under `shadow/`, and
`report.json`.
"""

import ast
import math
import sys
import types
from pathlib import Path

import bpy
from mathutils import Matrix

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
CRASHED = HERE.parent / "brisk-toad-blender-crashed-cars-2026-12-14"
sys.path[:0] = [str(HERE), str(CRASHED)]

import scene as plan  # noqa: E402


def crashed_cars():
    """The script that models the two cars, without its closing call of its own `main()`."""
    path = CRASHED / "crashed_cars.py"
    tree = ast.parse(path.read_text(encoding="utf-8"), path.name)
    tree.body = tree.body[:-1]
    made = types.ModuleType("crashed_cars")
    made.__file__ = str(path)
    exec(compile(tree, path.name, "exec"), made.__dict__)
    return made


crash = crashed_cars()
wrecks = crash.wrecks

# Canvas width and height, and the rows from its bottom up to the ground under the middle of the wreck, at the cars'
# own size.
CANVAS = {"north-south": (90.0, 72, 78, 34), "east-west": (0.0, 88, 60, 24)}
# Two pictures of the steam for each street, each a heap of balls: across, up and radius, from the middle of the wreck.
HEAPS = {
    "north-south": (
        [(5.0, 21.0, 2.3), (2.4, 22.6, 2.9), (5.2, 24.4, 2.8), (1.8, 26.2, 3.0), (4.0, 28.6, 2.6), (1.0, 31.0, 2.0)],
        [(4.2, 21.8, 2.6), (1.8, 23.6, 2.7), (4.6, 25.4, 3.0), (1.6, 27.8, 2.8), (3.0, 30.4, 2.3), (0.2, 33.4, 1.4)],
    ),
    "east-west": (
        [(3.4, 14.0, 2.4), (0.4, 15.4, 2.9), (3.2, 17.2, 2.8), (-0.4, 19.2, 3.0), (1.8, 21.6, 2.6), (-1.4, 24.0, 2.0)],
        [(2.4, 14.8, 2.7), (0.0, 16.6, 2.7), (2.6, 18.4, 3.0), (-0.6, 20.8, 2.8), (0.8, 23.4, 2.3), (-2.0, 26.4, 1.4)],
    ),
}


def on_the_road(root):
    """What came off, laid round these two as it lay round the other pair: the same pieces, moved."""
    crash.on_the_road(root)
    moved = {"wet": (2.0, 1.0, 12.0), "loose": (-28.0, 37.0, -8.0), "glass": (0.0, 1.0, 14.0)}
    for thing in root.children:
        if thing["layer"] in moved:
            x, y, turn = moved[thing["layer"]]
            thing.data.transform(Matrix.Translation((x, y, 0.0)) @ Matrix.Rotation(math.radians(turn), 4, "Z"))


def footprint(root, layer, turn):
    """The ground a car stands on: the box, square to the car, round what of it is less than 3 pixels of today's car above
    the road, the tires and the sills; its four corners in the model's units from the middle of the wreck."""
    low = 3.0 * plan.CARS
    points = [v.co for thing in root.children if thing["layer"] == layer for v in thing.data.vertices if v.co.z < low]
    ahead, aside = (
        (math.cos(math.radians(turn)), math.sin(math.radians(turn))),
        (-math.sin(math.radians(turn)), math.cos(math.radians(turn))),
    )
    on = [[p.x * a[0] + p.y * a[1] for p in points] for a in (ahead, aside)]
    corners = [(min(on[0]), min(on[1])), (max(on[0]), min(on[1])), (max(on[0]), max(on[1])), (min(on[0]), max(on[1]))]
    return [[round(u * ahead[0] + v * aside[0], 2), round(u * ahead[1] + v * aside[1], 2)] for u, v in corners]


def sized(root, share):
    """The two cars and what lies on the road round them, larger or smaller about the middle of the wreck."""
    for thing in root.children:
        if "steam" not in thing["layer"]:
            thing.data.transform(Matrix.Scale(share, 4))


def main():
    if "--at" in sys.argv:
        at = sys.argv.index("--at")
        plan.at(sys.argv[at + 1])
        del sys.argv[at : at + 2]
    share = plan.CARS
    if "--cars" in sys.argv:
        at = sys.argv.index("--cars")
        share = float(sys.argv[at + 1])
        del sys.argv[at : at + 2]
    given = wrecks.options("cars.py", __doc__)
    room = max(1.0, share)
    views = {name: (turn, *(2 * math.ceil(v * room / 2) for v in size)) for name, (turn, *size) in CANVAS.items()}
    crash.VIEWS, crash.HEAPS = (
        views,
        {
            name: [
                [((x + plan.STEAM[name][0]) * share, (up + plan.STEAM[name][1]) * share, r) for x, up, r in heap]
                for heap in heaps
            ]
            for name, heaps in HEAPS.items()
        },
    )
    studio = wrecks.Studio(views, given.out, given.scale)
    crash.red_car().place(studio.root, "red", (-plan.ALONG, -plan.ASIDE), plan.TURNED)
    crash.blue_car().place(studio.root, "blue", (plan.ALONG, plan.ASIDE), 180.0 + plan.TURNED)
    on_the_road(studio.root)
    sized(studio.root, share)
    crash.steam(studio.root)
    reach = {name: wrecks.extent(studio.root, name) for name in ("red", "blue", "wet", "loose", "glass")}
    ground = {name: footprint(studio.root, name, turn) for name, turn in (("red", plan.TURNED), ("blue", plan.TURNED))}
    # Blender's own default names a folder for renders, which the saved file would keep.
    bpy.context.scene.render.filepath = "//"
    studio.ready(given.blend)
    for view in views:
        road = [
            studio.layer(view, ("wet",), outside=0.0, inside=0.0, solid=0.55),
            studio.layer(view, ("loose",), outside=0.25, inside=0.2),
            studio.layer(view, ("glass",), "5f7f8c", outside=0.2, inside=0.0),
        ]
        far, near = studio.layer(view, ("blue",)), studio.layer(view, ("red",))
        studio.save(f"{view}_road", road)
        studio.save(f"{view}_blue", [far])
        studio.save(f"{view}_red", [near])
        studio.save(view, [*road, far, near])
        for n in range(2):
            color, alpha = studio.layer(view, (f"{view} steam {n}",), crash.STEAM_LINE, solid=0.94)
            # It rises behind the red car's hood.
            studio.save(f"{view}_steam_{n}", [(color, alpha * (1.0 - near[1]))])
    report = {
        "cars": share,
        "reach": reach,
        "ground": ground,
        "middle": {name: [w // 2, h - up] for name, (_turn, w, h, up) in views.items()},
    }
    studio.press([{view: (view, ("red", "blue")) for view in views}], report)


main()
