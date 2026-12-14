"""Renders the stroller in all eight directions, so that the game mirrors none of its pictures.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python-exit-code 1 --python strollers.py -- --out DIR

It runs `her.py` of the folder of the parents' heads with her standing. That script renders the stroller to the
three western directions as well, but only to measure it against the mirrored eastern picture, and writes the
measure alone. This one keeps those pictures too, as `stroller_<view>_west_<n>@16x.png`.
"""

import runpy
import sys
from pathlib import Path

sys.dont_write_bytecode = True
HEADS = Path(__file__).resolve().parent.parent / "golden-magpie-front-diagonals-2026-12-14"
sys.path.insert(0, str(HEADS))
import heads  # noqa: E402, F401  isort: skip  (it puts the folder of the figure on the path)
import mother  # noqa: E402

PICTURES = 4  # of half a turn of the wheels, as `mother.py` has by default
OUT = Path(sys.argv[sys.argv.index("--out") + 1]).resolve()
MEASURED = mother.mirrored


def kept(stroller_in, view, parent, scale):
    """Writes the stroller going west in each place of its wheels, then measures it as before."""
    for frame in range(PICTURES):
        mother.save(OUT / f"stroller_{view}_{frame}@{scale}x.png", stroller_in(view, frame))
    return MEASURED(stroller_in, view, parent, scale)


if __name__ == "__main__":
    mother.mirrored = kept
    sys.argv += ["--gait", "stand"]
    runpy.run_path(str(HEADS / "her.py"), run_name="__main__")
