"""Renders the long shadows of the police car with its wheel arches closed.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python police_shadows.py -- --out DIR

It writes `police_car_<direction>.png` for the eight directions, and `shadows.json` with their canvas and the point on
it the car stands on. It is `car_shadows.py` of the crowd's car (busy-koala-wheels-in-the-game), run from its own folder
and handed the police car in the crowd's car's place; nothing of it is copied. Every option is that script's: `--open`
renders the car as it was before its arches were closed.
"""

import sys
import types
from pathlib import Path

sys.dont_write_bytecode = True
CLOSED = Path(__file__).resolve().parent.parent / "busy-koala-wheels-in-the-game-2026-12-14" / "car_shadows.py"


def the_police_car(module):
    """`car_shadows.py`'s way to load a script, with the wheels' script building the police car whatever it is asked."""

    def load(path, name, closing):
        made = module(path, name, closing)
        if name != "wheels":
            return made
        model = made.model

        def police(_name):
            script, build, half = model("police_car")
            # The shadows turn a car to the crowd's five views, and mirror it for the west.
            script.car.VIEWS = script.VIEWS
            return script, build, half

        made.model = police
        return made

    return load


def main():
    shadows = types.ModuleType("car_shadows")
    shadows.__file__ = str(CLOSED)
    exec(compile(CLOSED.read_text(encoding="utf-8").removesuffix("main()\n"), str(CLOSED), "exec"), shadows.__dict__)
    shadows.module = the_police_car(shadows.module)
    shadows.main()
    out = Path(sys.argv[sys.argv.index("--out") + 1]).resolve()
    for picture in sorted(out.glob("car_*.png")):
        picture.replace(picture.with_name(f"police_{picture.name}"))


main()
