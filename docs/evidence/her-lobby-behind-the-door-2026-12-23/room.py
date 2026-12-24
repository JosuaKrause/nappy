"""Renders the whole lobby as the escape looks into it: over the wall with the passages, by the game's camera.

Run by Blender, with no window and nothing installed beside it, from the root of the repository:

    blender --background --factory-startup --threads 4 --python-exit-code 1 --python room.py -- --out DIR [--samples N]

DIR gets `the-whole-lobby.png` at the game's size. The ceiling and the wall one looks over are there for the light and not
for the eye. It is the model's record and no picture of the game.
"""

import argparse
import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))

import lobby  # noqa: E402  (it adds the folders of the shapes)

import kit  # noqa: E402
from drawing import C, S, Scene, save, smaller  # noqa: E402

MARGIN = 6


class OverTheWall(kit.Rendered):
    """The room without what stands between it and the camera."""

    unseen = frozenset()

    def __init__(self, *how):
        super().__init__(*how)
        for made in self.objects:
            made.visible_camera = made.pass_index not in self.unseen


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder the picture goes to")
    parser.add_argument("--samples", type=int, default=24, help="rays of light to a fine pixel")
    options = parser.parse_args(argv)
    options.out.mkdir(parents=True, exist_ok=True)
    scene = Scene()
    room = lobby.Lobby(scene)
    OverTheWall.unseen = frozenset(room.south) | frozenset(room.over)
    high = round(lobby.DEEP * S + lobby.HIGH * C) + MARGIN
    size = (round(lobby.LONG) + 2 * MARGIN, high + MARGIN)
    renders = OverTheWall(scene, Scene(), -MARGIN, -MARGIN, size, options.out)
    save(smaller(kit.RoomPicture(renders, options.samples).fine), options.out / "the-whole-lobby.png")


if __name__ == "__main__":
    main()
