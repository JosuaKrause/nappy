"""Measures what each level bar of a cage puts into its window at the game's size, where a bar is about as thick as a
pixel and may fall between two rows.

Run by Blender, with no window, from the root of the repository:

    blender --background --factory-startup --threads 4 --python-exit-code 1 --python bars.py -- --out DIR [--card]

Each caged window is rendered by day as `cages.py` has it and once more with one level bar left out, for every bar that is
no edge of a frame. Printed for each: how many pixels the bar changes by more than 16 of 255 and by more than 40, and in
which rows of the picture. DIR takes the renderer's working files.
"""

import argparse
import sys
from collections import Counter
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))

import cages  # noqa: E402
import numpy as np  # noqa: E402

# The level bars of each cage that are no frame, as their places in `CooledWindow.places()`.
MEASURED = {"box": range(6), "mesh": (1,), "belly": range(4)}
WHOLE = cages.CooledWindow.places


def rendered(cage, left_out, scratch):
    """The window by day, with the level bar `left_out` not there."""

    def places(window):
        made = WHOLE(window)
        if left_out is None:
            return made
        if window.cage_kind == "mesh":  # it draws its one level bar, the second place, from a slice
            return [made[0], made[0], *made[2:]]
        return made[:left_out] + made[left_out + 1 :]

    cages.CooledWindow.places = places
    build, *where = cages.parts()[f"window_dark_cooler_{cage}"]
    return np.rint(cages.kit.Part(build(), *where, scratch, 24).small * 255.0)


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="a folder for the renderer's working files")
    parser.add_argument("--card", action="store_true", help="render on the graphics card, through CUDA")
    options = parser.parse_args(argv)
    cages.kit.Rendered.CARD = options.card
    options.out.mkdir(parents=True, exist_ok=True)
    for cage, measured in MEASURED.items():
        whole = rendered(cage, None, options.out)
        for k in measured:
            changed = np.abs(whole - rendered(cage, k, options.out)).max(axis=2)
            rows = Counter(np.nonzero(changed > 16)[0].tolist())
            print(
                f"BAR {cage} {k}: {(changed > 16).sum()} px by over 16, {(changed > 40).sum()} by over 40;"
                f" rows {dict(sorted(rows.items()))}",
                flush=True,
            )


if __name__ == "__main__":
    main()
