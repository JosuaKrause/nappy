"""Two tries at a walk up the screen that keeps the foot planted at the step rate of going east: M and N.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python-exit-code 1 --python north.py -- --walk M --out DIR [the model's own options]
    blender --background --factory-startup --python-exit-code 1 --python north.py -- --walk M --stroller --out DIR
    blender --background --factory-startup --python-exit-code 1 --python north.py -- --lengths

**M** is her and her stroller seen from the street's 40 degrees in place of 25: `PITCH` of `mother.py` and nothing else.
As the model has it, heights are divided by what that camera keeps of them, so she stays as high in the picture.
**N** is today's 25 degrees with a stride so long that a cycle covers 30.2 px up the screen, as M's does. No walk with a foot
always down is that long without her hips dropping, so both feet are off the ground for a moment in each step.

`--lengths` prints how far her hips go up and down in a walk with a foot always down, by the length of its cycle.
`--stroller` renders the stroller as `strollers.py` of the parents in the game does. The rest is `upright.py` (amber-tapir).
"""

import argparse
import math
import runpy
import sys
import types
from pathlib import Path

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
FIRST = EVIDENCE / "golden-magpie-blender-mother-2026-12-13"
MODEL = EVIDENCE / "amber-tapir-her-torso-upright-2026-12-15" / "upright.py"
STROLLERS = EVIDENCE / "golden-magpie-parents-in-game-2026-12-14" / "strollers.py"
sys.path[:0] = [str(MODEL.parent), str(FIRST)]
STREET = 40.0  # how far the camera of the crowd, the cars and the street looks down
# The canvas of her picture going north and the pixel she stands over, with room for steps that show longer.
CANVAS = ((16, 64), (8, 48))
STROLLER_CANVAS = ((24, 48), (12, 38))
PHASES = 32  # rows of the table below, evenly spaced over the cycle

# N: the cycle and the reach in the model's lengths, how long a foot stands, in eighths of the cycle, and how far she rises between.
LONG = {"cycle": 30.224 / math.sin(math.radians(25.0)) / 0.922, "reach": 12.9, "stands_until": 3.25, "flight_rise": 0.5}
# Phase: the angle, in degrees. A foot comes down on the heel, lies flat, and leaves over the toe's tip.
KEYS = {
    "sole": [(0, 18), (0.75, 0), (1.5, 0), (2.25, -18), (3.25, -58), (4.5, -58), (6.0, -26), (7.25, 10), (8, 18)],
    "toes": [(0, 0), (2.4, 0), (3.25, -45), (3.3, -45), (3.6, 0), (8, 0)],
    "knee": [(0, 8), (0.75, 20), (1.5, 22), (2.25, 13), (2.75, 15), (3.25, 9), (4.25, 52), (5.25, 64), (6.5, 40), (7.5, 12), (8, 8)],
    "thigh": [(0, 24), (0.75, 18), (1.5, 4), (3.25, -26), (4.25, -14), (5.25, 14), (6.5, 30), (7.5, 30), (8, 28)],
}


def modelled(walk):
    """The mother's module, set up for M or N, in the place where the scripts that follow import it from."""
    source = (FIRST / "mother.py").read_text()
    if walk == "M":
        if source.count("PITCH = 25.0\n") != 1:
            raise SystemExit("mother.py does not say PITCH = 25.0 once")
        source = source.replace("PITCH = 25.0\n", f"PITCH = {STREET}\n")
    made = types.ModuleType("mother")
    made.__file__ = str(FIRST / "mother.py")
    sys.modules["mother"] = made
    exec(compile(source, made.__file__, "exec"), made.__dict__)
    made.HER_CANVAS["back"], made.STROLLER_CANVAS["back"] = CANVAS, STROLLER_CANVAS
    # How near her shoe comes to the rear wheel from the side is not asked: these are pictures from behind.
    made.AIR = -math.inf
    if walk == "N":
        made.Gait = striding(made)
    return made


def striding(mother):
    import figure

    class LongStride(mother.Gait):
        def __init__(self, path):
            super().__init__(path)
            if path.stem == "walk":
                rows = [8.0 * n / PHASES for n in range(PHASES)]
                self.table |= LONG | {name: figure.curve(keys)(rows)[:, 0].tolist() for name, keys in KEYS.items()}
                self.cycle, self.reach = LONG["cycle"], LONG["reach"]

    return LongStride


def lengths(mother):
    """Today's walk with a longer cycle, a quarter of what is added going to the reach ahead."""
    for cycle in (51.0, 55.0, 60.0, 65.0, 70.0, LONG["cycle"]):
        gait = mother.Gait(FIRST / "walk.json")
        gait.cycle, gait.reach = cycle, gait.reach + (cycle - gait.cycle) / 4.0
        hips = [mother.pose(gait, n, 64)[1]["hips"] * mother.UPRIGHT * mother.HER_SIZE for n in range(64)]
        shown = cycle * mother.HER_SIZE * mother.DOWN
        print(f"a cycle of {shown:.1f} px up the screen: her hips go up and down by {max(hips) - min(hips):.1f} px")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(prog="north.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--walk", choices=["M", "N"], help="which of the two")
    parser.add_argument("--lengths", action="store_true", help="only print how her hips move by the length of a cycle")
    parser.add_argument("--stroller", action="store_true", help="render the stroller and not her")
    options, rest = parser.parse_known_args(sys.argv[sys.argv.index("--") + 1 :])
    if not options.walk and not options.lengths:
        parser.error("--walk or --lengths is needed")
    made = modelled(options.walk)
    if options.lengths:
        made.main = lambda: lengths(made)
    script = STROLLERS if options.stroller else MODEL
    sys.argv = [str(script), "--", *rest]
    sys.path.insert(0, str(script.parent))
    runpy.run_path(str(script), run_name="__main__")
