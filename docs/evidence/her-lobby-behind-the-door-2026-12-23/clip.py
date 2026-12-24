"""Makes the clip of her coming out of her door from the numbered pictures of `tests/probes/day_start_frames.gd`.

    uv run python clip.py --frames FOLDER --out FILE.webp

One picture in three of a run at 60 a second, so 50 ms each and the game's own pace, cut out of the screen round her door.
"""

import argparse
from pathlib import Path

from PIL import Image

FIRST, LAST, HERE = 34, 180, (460, 150, 820, 530)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    for name in ("frames", "out"):
        parser.add_argument(f"--{name}", type=Path, required=True)
    options = parser.parse_args()
    names = [options.frames / f"frame-{number:05d}.jpg" for number in range(FIRST, LAST, 3)]
    first, *rest = (Image.open(name).convert("RGB").crop(HERE) for name in names)
    first.save(options.out, save_all=True, append_images=rest, duration=50, loop=0, quality=82, method=4)


if __name__ == "__main__":
    main()
