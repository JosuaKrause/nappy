"""Renders the caged windows in other colors, to see how their level bars tell at the game's size. No shape and no
distance of a model changes, and nothing is installed.

Run by Blender, with no window, from the root of the repository:

    blender --background --factory-startup --threads 4 --python-exit-code 1 --python ways.py -- --out DIR [--card]

DIR gets a folder for each way: `b`, the caged machine weathered and darker than the gray bars; `c`, the cages in black
iron and their machines white as installed; `d`, black iron for the cages and for the plain barred windows too, of which
two are rendered, one dark and one lit. `a`, the gray that was installed, is rendered nowhere: its pictures are those of
`art/illustrated/house-fronts/`. `ways_sheet.py` puts them together. The comparison was made with `cages.py` at
f03bb2af7b3ba71bd81448901eb02b056da979cc, where the mesh takes the iron of the way; run at that commit to make it again.
"""

import argparse
import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))

import cages  # noqa: E402
import houses  # noqa: E402
import kit  # noqa: E402
import make  # noqa: E402
from drawing import save  # noqa: E402

# The weathered machine of `b`: a warm gray, its grille darker, and darker still the gap between the grille's slats.
CASE, GRILLE, GAP = "857966", "685e4d", "2f2b26"
CAGED = tuple(f"window_dark_cooler_{kind}" for kind in cages.CAGES)
PLAIN = ("window_dark_cat_bars", "window_lit_lamp_bars")
# Each way: what of `cages.py` it changes, the color of the iron, and the pictures it renders.
WAYS = {
    "b": ({"BRIGHT": (CASE, GRILLE), "GRILLE": GRILLE, "GAP": GAP}, houses.BARS, CAGED),
    "c": ({}, cages.BLACK, CAGED),
    "d": ({}, cages.BLACK, CAGED + PLAIN),
}
AS_BUILT = {name: getattr(cages, name) for name in ("BRIGHT", "GRILLE", "GAP")}
GRAY, GRILLED = houses.BARS, houses.Window.grille


def painted(changed, iron):
    """Puts one way's colors into the modules the models are built from."""
    for name, value in (AS_BUILT | changed).items():
        setattr(cages, name, value)
    houses.BARS = iron
    # The plain windows' grille has its color as a default, which was bound when the class was made.
    houses.Window.grille = lambda window, profile, rails, color=iron, bent=(): GRILLED(
        window, profile, rails, color, bent
    )


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--card", action="store_true", help="render on the graphics card, through CUDA")
    options = parser.parse_args(argv)
    kit.Rendered.CARD = options.card
    made = make.PARTS | cages.parts()
    for way, (changed, iron, names) in WAYS.items():
        painted(changed, iron)
        folder = options.out / way
        folder.mkdir(parents=True, exist_ok=True)
        for name in names:
            build, *where = made[name]
            save(kit.Part(build(), *where, folder, 24).small, folder / f"{name}.png")
            print("made", way, name, flush=True)
    painted({}, GRAY)


if __name__ == "__main__":
    main()
