"""Makes the game's pictures of `art/illustrated/escape-basement/` from what `shoot.py` and `moving.py` wrote, under the names the
game knows them by:

    uv run --with numpy --with pillow python install.py --room ROOM --moving MOVING --out DIR

- The room is taken as it is before the building's color is laid over it, with the shadow of the rat that sits in it: that rat never
  leaves its place, so its shadow needs no picture of its own.
- The rats are taken as they are, the one that waits and runs named by the way it goes.
- The steam is written at half its size, its forms being soft, and the game draws it twice as large. Its first picture coming up and
  its last one thinning out show nothing and are left out.
"""

import argparse
import shutil
import sys
from pathlib import Path

from PIL import Image

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))

from show import RAT, RAT_FRAMES, RUN_FRAMES, STEAM_LOOP, WAIT_FRAMES, WAY_OF, shade  # noqa: E402

STEAM = {
    "steam_rise": range(1, STEAM_LOOP),
    "steam": range(STEAM_LOOP),
    "steam_end": range(STEAM_LOOP - 1),
}


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--room", type=Path, required=True, help="what shoot.py wrote")
    parser.add_argument("--moving", type=Path, required=True, help="what moving.py wrote")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    room = Image.open(options.room / "held" / "basement.png").convert("RGBA")
    shade(room, RAT[0], RAT[1] - 2, 4.5, 3.5)
    room.save(options.out / "basement.png", optimize=True)
    for n in range(RAT_FRAMES):
        shutil.copyfile(options.moving / f"rat_{n}.png", options.out / f"rat_{n}.png")
    for view, way in WAY_OF.items():
        for n in range(RUN_FRAMES):
            shutil.copyfile(options.moving / f"run_{view}_{n}.png", options.out / f"rat_run_{way}_{n}.png")
        for n in range(WAIT_FRAMES):
            shutil.copyfile(options.moving / f"wait_{view}_{n}.png", options.out / f"rat_wait_{way}_{n}.png")
    for name, numbers in STEAM.items():
        for k, n in enumerate(numbers):
            whole = Image.open(options.moving / f"{name}_{n}.png").convert("RGBa")
            half = whole.resize((whole.width // 2, whole.height // 2), Image.Resampling.BOX).convert("RGBA")
            half.save(options.out / f"{name}_{k}.png", optimize=True)


if __name__ == "__main__":
    main()
