"""Cut this folder's clips from a movie's pictures (Godot's --write-movie, 60 pictures a second): every third picture, shown 50 ms,
so a clip runs at the game's own pace.

usage: uv run --with pillow python cut.py FRAMES_DIR FIRST LAST LEFT,TOP,RIGHT,BOTTOM OUT.clip.webp
"""

import sys
from pathlib import Path

from PIL import Image


def main(argv):
    if len(argv) != 5 or "-h" in argv or "--help" in argv:
        print(__doc__)
        return 0 if "-h" in argv or "--help" in argv else 2
    folder, first, last, box, out = Path(argv[0]), int(argv[1]), int(argv[2]), tuple(int(n) for n in argv[3].split(",")), argv[4]
    frames = [Image.open(folder / f"frame{n:08d}.png").convert("RGB").crop(box) for n in range(first, last + 1, 3)]
    for quality in (70, 55, 40, 30):
        frames[0].save(out, save_all=True, append_images=frames[1:], duration=50, loop=0, quality=quality, method=6)
        if Path(out).stat().st_size <= 1_000_000:
            break
    print(out, len(frames), "pictures, quality", quality, Path(out).stat().st_size, "bytes")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
