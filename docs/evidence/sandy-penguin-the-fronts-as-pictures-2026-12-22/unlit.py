"""Renders the fronts' doors and open shops with the power out: the same models with their lamps off.

Run by Blender, with no window and nothing installed beside it, from the root of the repository:

    blender --background --factory-startup --threads 8 --python-exit-code 1 \
        --python unlit.py -- --out DIR [--only NAME ...] [--samples N] [--card]

A house's four doors with glass and the ten open shops are those of `azure-lynx-all-the-fronts-2026-12-19`, her four doors
those of `sandy-penguin-the-ground-2026-12-19`, run from there and changed in nothing. What is behind the glass is left with
the day alone, as in a dark window; a globe of milk glass, a lampshade and the pharmacy's cross are seen unlit. DIR gets
NAME_dark.png at the game's size, on the canvas of NAME.png, so the ground point is the same.

`--lamps` renders nothing and lists every part of the fronts whose model has a lamp or a glowing glass in it.
"""

import argparse
import sys
from pathlib import Path

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent / "sandy-penguin-the-ground-2026-12-19")]

import missing  # noqa: E402  (it adds the folders of the models)

import front  # noqa: E402
import kit  # noqa: E402
import make  # noqa: E402
import make_front  # noqa: E402
import shops  # noqa: E402
from drawing import save  # noqa: E402

HOUSE_DOORS = tuple(f"door_{which}" for which in ("green", "black", "blue", "steel"))
OPEN_SHOPS = tuple(f"shop_{kind}{how}" for kind in shops.KINDS for how in ("", "_board"))
HERS = {f"her_door_{state}": how for state, how in make_front.DOORS.items()}
# Milk glass with no light in it, as the boarded up shop's lamps have it (`shut.BoardedShop`), and the cross's green one.
MILK, GREEN = "8d8a80", "4f6a56"
LIT_GREEN = "69c47f"


def lights(scene):
    """How many lamps a scene has, and how many colors of glowing glass."""
    return len(scene.lamps), len({key[1] for key in scene.parts if key[3] == "glow"})


def put_out(scene):
    """The scene with its lamps off, and nothing else in it changed."""
    if lights(scene) == (0, 0):
        raise SystemExit("a part with no light to put out")
    del scene.lamps[:]
    kit.recolored(scene, lambda color, _kind: (GREEN if color == LIT_GREEN else MILK, "solid"), kinds=("glow",))
    return scene


def listed():
    """The parts with a light in them, by building each scene."""
    parts = make.PARTS | missing.windows() | missing.burnt_under_the_ledge() | missing.portico()
    scenes = [(name, part[0]) for name, part in parts.items() if not name.startswith(("yard_", "her_door_"))]
    scenes += [(name, lambda how=how: front.built(*make_front.TAKEN.split("-"), *how)) for name, how in HERS.items()]
    for name, build in scenes:
        lamps, glass = lights(build())
        if lamps or glass:
            print("lit", name, lamps, glass, flush=True)


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, help="the folder the parts go to")
    parser.add_argument("--only", nargs="*", help="these parts alone, by the names of the lit ones")
    parser.add_argument("--samples", type=int, default=24, help="rays of light to a fine pixel")
    parser.add_argument("--card", action="store_true", help="render on the graphics card, through CUDA")
    parser.add_argument("--lamps", action="store_true", help="list the parts with a light in them and render nothing")
    options = parser.parse_args(argv)
    if options.lamps:
        listed()
        return
    if options.out is None:
        parser.error("--out is needed")
    names = (*HOUSE_DOORS, *OPEN_SHOPS, *HERS)
    unknown = set(options.only or ()) - set(names)
    if unknown:
        parser.error(f"no such part: {', '.join(sorted(unknown))}")
    kit.Rendered.CARD = options.card
    options.out.mkdir(parents=True, exist_ok=True)
    for name in names:
        if options.only is not None and name not in options.only:
            continue
        if name in HERS:
            scene = put_out(front.built(*make_front.TAKEN.split("-"), *HERS[name]))
            made = front.Cut(scene, options.out, options.samples, True).piece("door")[0]
        else:
            build, *where = make.PARTS[name]
            made = kit.Part(put_out(build()), *where, options.out, options.samples).small
        save(made, options.out / f"{name}_dark.png")
        print("made", f"{name}_dark", flush=True)


if __name__ == "__main__":
    main()
