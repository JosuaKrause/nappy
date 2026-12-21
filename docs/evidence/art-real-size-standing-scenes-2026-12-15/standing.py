"""Renders the standing scenes that `sized.py` of `how-big-the-vehicles-are-2026-12-14` has no vehicle for, at a size.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python standing.py -- --vehicle moving_van --size 1.90 --out DIR

`--vehicle` is one of:

- `moving_van`, `backing_truck`: rendered as `sized.py` renders a van, by their own scripts run from their own folders, every
  point of the finished model moved `--size` times as far from the spot it stands on. `--roll N` turns the backing truck's
  wheels back by N thirds of the way from one hole of a wheel to the next, as the game rolls a modelled vehicle's wheels
  on (`RollingWheels`): N of 1 and 2 are the two pictures after the one it starts with.
- `crashed_cars`, `burnt_out_cars`: the two scenes of `wrecks.py`, grown the same way, their canvases and the rows up to
  the ground under the middle of the scene grown with them.
- `measures`: how far the moving van and the backing truck reach from their middle near the ground, at today's size, as
  `sized.py` measures, into `DIR/measures.json`.

Nothing of the models is copied or changed; this file only grows them, turns the truck's wheels and measures them.
"""

import argparse
import json
import math
import sys
import types
from pathlib import Path

from mathutils import Matrix

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
SIZED = EVIDENCE / "how-big-the-vehicles-are-2026-12-14" / "sized.py"
WRECKS = EVIDENCE / "brisk-toad-blender-crashed-cars-2026-12-14"
MORE = {
    "moving_van": EVIDENCE / "brisk-toad-blender-moving-vans-2026-12-14" / "moving_van.py",
    "backing_truck": EVIDENCE / "brisk-toad-blender-backing-truck-2026-12-14" / "backing_truck.py",
}
SCENES = {"crashed_cars": WRECKS / "crashed_cars.py", "burnt_out_cars": WRECKS / "burnt_out_cars.py"}
HOLES = 5  # round holes in a disc of the backing truck's wheels
PICTURES = 3  # `RollingWheels.PICTURES`: a wheel's pictures before it looks as it started


def loaded(path, name, closing="main()\n"):
    """A script as a module, without the closing lines that run it."""
    module = types.ModuleType(name)
    module.__file__ = str(path)
    sys.modules[name] = module
    text = path.read_text(encoding="utf-8")
    assert text.endswith(closing), path.name
    exec(compile(text.removesuffix(closing), str(path), "exec"), module.__dict__)
    return module


sized = loaded(SIZED, "sized")
sized.OTHERS |= MORE
sized.ROOFS |= {"moving_van": "ROOF", "backing_truck": "TOP"}


def rolled_back(build, module, thirds):
    """The backing truck with the holes and the nuts of its wheels turned back round their axles, as a wheel turns when
    the truck reverses: its top toward the tail. A tire and a disc are round and need no turning."""
    turn = -thirds * 360.0 / HOLES / PICTURES

    def made():
        root = build()
        axles = (module.FRONT_AXLE, *module.REAR_AXLES)
        for part in root.children:
            if part.type != "MESH" or not part.name.startswith(("hub.hole", "hub.nut")):
                continue
            points = [part.matrix_world @ v.co for v in part.data.vertices]
            x = sum(at.x for at in points) / len(points)
            axle = min(axles, key=lambda a, x=x: abs(a - x))
            # Positive about +y takes the top of a wheel toward +x, the nose; reversing turns it the other way.
            around = (
                Matrix.Translation((axle, 0.0, module.WHEEL))
                @ Matrix.Rotation(math.radians(turn), 4, "Y")
                @ Matrix.Translation((-axle, 0.0, -module.WHEEL))
            )
            part.data.transform(part.matrix_world.inverted() @ around @ part.matrix_world)
        return root

    return made


def vans(options):
    """The moving van or the backing truck, as `sized.py` renders a van."""
    building = sized.building

    def built(name, module):
        made = building(name, module)
        return rolled_back(made, module, options.roll) if options.roll else made

    sized.building = built
    sized.vehicle(options.vehicle, options)


def grown_studio(size):
    """`wrecks.Studio` with every canvas and the rows up to the ground under the middle `size` times as large, and every
    mesh of the scene grown about the ground under its middle once it all stands, before the camera is set up."""
    sys.path.insert(0, str(WRECKS))
    wrecks = loaded(WRECKS / "wrecks.py", "wrecks", "")
    first, ready = wrecks.Studio.__init__, wrecks.Studio.ready

    def __init__(self, views, out, scale):
        larger = {}
        for name, (heading, wide, high, rows) in views.items():
            larger[name] = (heading, 2 * math.ceil(wide * size / 2), math.ceil(high * size), rows * size)
        first(self, larger, out, scale)

    def grown_ready(self, blend=None):
        for mesh in {part.data for part in self.root.children if part.type == "MESH"}:
            mesh.transform(Matrix.Scale(size, 4))
        ready(self, blend)

    wrecks.Studio.__init__, wrecks.Studio.ready = __init__, grown_ready
    return wrecks


def scene(options):
    """The crashed cars or the burnt-out cars, grown."""
    grown_studio(options.size)
    given = ["--out", str(options.out), "--scale", str(options.scale)]
    sys.argv = [*sys.argv[: sys.argv.index("--") + 1], *given]
    path = SCENES[options.vehicle]
    exec(compile(path.read_text(encoding="utf-8"), str(path), "exec"), {"__file__": str(path), "__name__": "__main__"})


def measures(out):
    """`sized.py`'s measures of the moving van and the backing truck alone."""
    sized.OTHERS = dict(MORE)
    sized.measured(out)
    found = json.loads((out / "measures.json").read_text())
    found = {name: found[name] for name in MORE}
    (out / "measures.json").write_text(json.dumps(found, indent=1) + "\n", encoding="utf-8")


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="standing.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--vehicle", required=True, choices=[*MORE, *SCENES, "measures"], help="which")
    parser.add_argument("--size", type=float, default=1.0, help="times the size it has today (1)")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--view", action="append", choices=sized.WAYS, help="one direction of a van (repeatable; all four)")
    parser.add_argument("--roll", type=int, default=0, choices=range(PICTURES), help="the backing truck's wheels (0)")
    parser.add_argument("--scale", type=int, default=16, help="times the game's size it is rendered at (16)")
    options = parser.parse_args(given)
    options.out = options.out.resolve()
    options.blend, options.worker, options.depth = None, 1.0, 26.0
    options.out.mkdir(parents=True, exist_ok=True)
    if options.vehicle == "measures":
        return measures(options.out)
    if options.roll and options.vehicle != "backing_truck":
        parser.error("--roll is for the backing truck")
    if options.vehicle in SCENES:
        return scene(options)
    for folder in ("passes", "shadow"):
        (options.out / folder).mkdir(parents=True, exist_ok=True)
    return vans(options)


main()
