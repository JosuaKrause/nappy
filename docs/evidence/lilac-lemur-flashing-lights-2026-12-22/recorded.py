"""Cuts a clip out of the pictures Godot's movie writer made of a run at 60 a second, as large as on the screen.

    uv run python recorded.py --frames DIR --out FILE --from N --to N --box LEFT TOP RIGHT BOTTOM

It takes every third picture, 20 a second, which is one for each step of the lamps.
"""

import argparse
from pathlib import Path

from PIL import Image


def main():
    parser = argparse.ArgumentParser(prog="recorded.py", description=__doc__)
    parser.formatter_class = argparse.RawDescriptionHelpFormatter
    parser.add_argument("--frames", type=Path, required=True, help="the folder with f00000000.png and on")
    parser.add_argument("--out", type=Path, required=True, help="the .webp to write")
    parser.add_argument("--from", type=int, default=0, dest="first", help="the first picture (0)")
    parser.add_argument("--to", type=int, required=True, help="the picture to stop before")
    parser.add_argument("--box", type=int, nargs=4, required=True, help="the part of the screen that is kept")
    options = parser.parse_args()
    paths = [options.frames / f"f{n:08d}.png" for n in range(options.first, options.to, 3)]
    pictures = [Image.open(path).convert("RGB").crop(options.box) for path in paths]
    pictures[0].save(options.out, save_all=True, append_images=pictures[1:], duration=50, loop=0, quality=82, method=4)
    print(f"{options.out.name}: {len(pictures)} pictures, {options.out.stat().st_size / 1024:.0f} KiB")


main()
