"""Renders the police car's body with its lamps dark, and once more for each lamp that shines.

Run by Blender, with no window:

    blender -t 4 --background --factory-startup --python police_lamps.py -- --out DIR [--size 1.9] [--view east]

The car, its arches and its camera are those of its installed pictures (`wheels.py` of the crowd's cars) and, larger,
of the sizes to come (`render.py` of the real sizes). It writes `<state>/police_car_<direction>_body.png` for the state
`dark` and for each of `STATES`; `cut_lamps.py` cuts the pictures that are laid over the car out of them.
"""

import argparse
import os
import sys
import types
from pathlib import Path

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
SIZED = EVIDENCE / "art-real-size-moving-vehicles-2026-12-15" / "render.py"
COLOURS = {1: ("blue", "white"), 2: ("white", "red"), 3: ("red",), 4: ("white", "red"), 5: ("blue", "white")}
BAR = {f"bar_{lamp}_{colour}": f"{lamp}:{colour}" for lamp, colours in COLOURS.items() for colour in colours}
STATES = {"dark": ""} | BAR | {"grille_left": "grille_left", "grille_right": "grille_right"}


def script(path, name, closing):
    """A script as a module, without the closing lines that run it."""
    module = types.ModuleType(name)
    module.__file__ = str(path)
    sys.modules[name] = module
    text = path.read_text(encoding="utf-8")
    assert text.endswith(closing), path.name
    exec(compile(text.removesuffix(closing), str(path), "exec"), module.__dict__)
    return module


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(prog="police_lamps.py", description=__doc__)
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--size", type=float, default=1.0, help="times the size the car has in the game (1)")
    parser.add_argument("--state", action="append", choices=STATES, help="one state (repeatable; all)")
    parser.add_argument("--view", action="append", help="one direction (repeatable; all)")
    options = parser.parse_args(given)
    out = options.out.resolve()
    sized = script(SIZED, "sized", "main()\n")
    for state in options.state or STATES:
        os.environ["SHINING"] = STATES[state]
        wheels = script(sized.WHEELS, "wheels", "options = arguments()\nmain()\n")
        wheels.options = types.SimpleNamespace(out=out)
        wheels.model = sized.larger(wheels.model, options.size)
        police, _root, rendered, _moved = wheels.stage("police_car", True, 16)
        (out / state).mkdir(parents=True, exist_ok=True)
        for view in options.view or police.car.VIEWS:
            small = rendered(view, wheels.DESIGNS["muted"], 0.0)
            police.cut.save(out / state / f"police_car_{view}_body.png", *police.one_body(small))
        print(f"{state}: done")


main()
