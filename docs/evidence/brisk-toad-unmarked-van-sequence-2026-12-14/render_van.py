"""Renders the modelled unmarked van for the sequence: shut, its wheels rolling, and either door sliding.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python-exit-code 1 --python render_van.py -- --out DIR

The van is `unmarked_van.py` (the folder beside this one), run from its own folder; nothing of it is copied or changed.
That script slides the right door alone and heading east alone. This one slides the door of either side in every
direction that shows it. Under DIR go `shut/`, `wheel_1/`, `wheel_2/`, `right/`, `left/`, and `right_1/` to `right_4/`
and `left_1/` to `left_4/` for a door on its way.
"""

import argparse
import functools
import sys
import types
from pathlib import Path

sys.dont_write_bytecode = True
MODEL = Path(__file__).resolve().parent.parent / "brisk-toad-blender-unmarked-van-2026-12-14" / "unmarked_van.py"


def model():
    """The van's script as a module, without the call at its end that renders its own pictures."""
    source = MODEL.read_text(encoding="utf-8")
    body, call = source.rstrip().rsplit("\n", 1)
    if call != "main()":
        raise SystemExit(f"{MODEL}: does not end in its call of main()")
    made = types.ModuleType("unmarked_van")
    made.__file__ = str(MODEL)
    exec(compile(body, str(MODEL), "exec"), made.__dict__)
    return made


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="render_van.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--door", choices=("right", "left"), help="that door's pictures alone (both)")
    parser.add_argument("--way", action="append", help="one direction of an open door (repeatable; all that show it)")
    options = parser.parse_args(given)
    van = model()
    turning = [way for way in van.CANVASES if way not in ("south", "north")]
    states = {"shut": (van.CANVASES, {})}
    states |= {f"wheel_{step}": (turning, {"rolled": step}) for step in range(1, van.STEPS)}
    for name, side in (("right", van.RIGHT), ("left", van.LEFT)):
        if options.door not in (None, name):
            continue
        states[name] = (van.SHOWS[name], {"opened": side})
        for n, slid in enumerate(van.SLIDES, 1):
            states[f"{name}_{n}"] = (van.SHOWS[name], {"opened": side, "slid": slid})
    for folder, (ways, state) in states.items():
        kept = types.SimpleNamespace(out=options.out / folder, scale=16, blend=None)
        given_ways = options.way if options.way and folder not in ("shut", "wheel_1", "wheel_2") else ways
        canvases = {way: van.CANVASES[way] for way in ways if way in given_ways}
        van.van.render("unmarked_van", functools.partial(van.build, **state), canvases, kept)


main()
