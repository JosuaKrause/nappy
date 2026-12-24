"""Cuts a clip out of the pictures Godot's movie writer made of a run at 60 a second: every third picture, 50 ms each, looping.

    uv run python cut.py --frames DIR --out FILE --from N --to N --box LEFT TOP RIGHT BOTTOM [--times N] [--quality N]
"""

import argparse
from pathlib import Path

from PIL import Image


def main():
    parser = argparse.ArgumentParser(prog="cut.py", description=__doc__)
    parser.formatter_class = argparse.RawDescriptionHelpFormatter
    parser.add_argument("--frames", type=Path, required=True, help="the folder with f00000000.png and on")
    parser.add_argument("--out", type=Path, required=True, help="the .webp to write")
    parser.add_argument("--from", type=int, default=0, dest="first", help="the first picture (0)")
    parser.add_argument("--to", type=int, required=True, help="the picture to stop before")
    parser.add_argument("--box", type=int, nargs=4, required=True, help="the part of the screen that is kept")
    parser.add_argument("--times", type=int, default=1, help="how many times as large, its pixels kept square (1)")
    parser.add_argument("--quality", type=int, default=80, help="the lossy quality (80)")
    options = parser.parse_args()
    pictures = []
    for n in range(options.first, options.to, 3):
        picture = Image.open(options.frames / f"f{n:08d}.png").convert("RGB").crop(options.box)
        size = (picture.width * options.times, picture.height * options.times)
        pictures.append(picture.resize(size, Image.Resampling.NEAREST) if options.times > 1 else picture)
    pictures[0].save(options.out, save_all=True, append_images=pictures[1:], duration=50, loop=0,
                     quality=options.quality, method=4)
    print(f"{options.out.name}: {len(pictures)} pictures, {options.out.stat().st_size / 1024:.0f} KiB")


main()
