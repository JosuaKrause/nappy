"""Renders the stroller in all eight directions, so that the game mirrors none of its pictures.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python-exit-code 1 --python strollers.py -- --out DIR

It runs `her.py` of the folder of the parents' heads with her standing, and changes three things about the stroller.

**It is a little smaller, so that its near wheels and her shoes end on one height from the side.** The whole of it is
scaled about the middle of its bar, which stays in her hands; `SIZE` is the share at which the near wheels come down to
the shoes' lower edge. The lines round its parts keep their width.

**Going south it has no bar**: the bar stood over the hood there as a black edge. It is left out of that one view, and
her hands show where they come out over the hood.

**The three western directions are kept.** `her.py` renders them only to measure them against the mirrored eastern
picture, and writes the measure alone. Here they are written too, as `stroller_<view>_west_<n>@16x.png`.

From one picture to the next the wheels roll on by a third of the way from one of their four spokes to the next, so the
eye joins a spoke to the one it came from. After three a spoke stands where the next one stood. Two of the four
are a shade darker, which hardly shows at the game's size, so the game starts again there and needs no more pictures.
"""

import runpy
import sys
from pathlib import Path

from mathutils import Matrix, Vector

sys.dont_write_bytecode = True
HEADS = Path(__file__).resolve().parent.parent / "golden-magpie-front-diagonals-2026-12-14"
sys.path.insert(0, str(HEADS))
import heads  # noqa: E402, F401  isort: skip  (it puts the folder of the figure on the path)
import mother  # noqa: E402

SIZE = 0.93  # of the model in the mother's first folder
PICTURES, HALF_TURN = 3, 6  # the pictures the game has, and how many of them half a turn of the wheels would take
OUT = Path(sys.argv[sys.argv.index("--out") + 1]).resolve()
BUILT, MEASURED = mother.build_stroller, mother.mirrored
BAR = mother.bar_at(0.0)  # the middle of the bar, on the stroller
# Where the stroller's ground lies from hers when the pair walks east, for its bar to stay where it was.
STANDS = Vector((mother.AHEAD, 0.0, 0.0)) + BAR * (1.0 - SIZE)
BARS = []


def built():
    """The stroller as it is, and its measures at the size it is seen at for the checks that follow."""
    rig = BUILT()
    BARS.extend(part for part in mother.meshes_of(rig) if part.name.startswith("handle"))
    for name in ("WHEEL", "WHEELS_APART", "TRACK", "TIRE_WIDE"):
        setattr(mother, name, getattr(mother, name) * SIZE)
    mother.AHEAD = STANDS.x
    # Her hands stay as far apart, on a bar that is a little shorter.
    mother.bar_at = lambda aside: BAR + Vector((0.0, aside / SIZE, 0.0))
    return rig


def placed(direction):
    """Where the stroller stands, smaller about its bar; and its bar is there, but not going south."""
    for bar in BARS:
        bar.hide_render = direction == mother.VIEWS["front"]
    return mother.turn("Z", direction) @ Matrix.Translation(STANDS) @ Matrix.Scale(SIZE, 4)


def kept(stroller_in, view, parent, scale):
    """Writes the stroller going west in each place of its wheels, then measures it as before."""
    for frame in range(PICTURES):
        mother.save(OUT / f"stroller_{view}_{frame}@{scale}x.png", stroller_in(view, frame))
    return MEASURED(stroller_in, view, parent, scale)


if __name__ == "__main__":
    mother.build_stroller, mother.place, mother.mirrored = built, placed, kept
    sys.argv += ["--gait", "stand", "--wheel-frames", str(HALF_TURN)]
    runpy.run_path(str(HEADS / "her.py"), run_name="__main__")
