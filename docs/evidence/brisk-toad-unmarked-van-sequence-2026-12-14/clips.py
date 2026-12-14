"""Cuts the clips and their strips from the frames of the recorded runs.

    uv run python clips.py --frames DIR [--only passer-by]

`--frames` holds one folder of frames per recipe, by the recipe's name (`passer-by/f00000000.png` and on), as the
README's command records them at 60 to the second. A clip keeps every third, so it runs at the game's speed at 20 to
the second, one screen pixel to a pixel; the lost day's gray picture, which changes as a whole, keeps every twelfth. It is
stored with no loss but for its colors, which are cut to the 256 nearest. The pictures are written beside this file.
"""

import argparse
import collections
from pathlib import Path
from typing import NamedTuple

from PIL import Image

HERE = Path(__file__).resolve().parent
LAST_MS = 400  # how long the last frame stays before the clip starts over
LINE = 4  # px between the moments of a strip
SAMPLES = 8  # frames a part's colors are taken from

Box = tuple[int, int, int, int]  # left, top, right and bottom on the screen


class Part(NamedTuple):
    """A run of frames of a clip: the first, the last, one kept out of how many, and in how many colors."""

    first: int
    last: int
    step: int = 3
    colors: int = 256


class Scene(NamedTuple):
    """What a clip shows of the screen and of the run, and what its strip does: its moments, `across` in a row."""

    shown: Box
    parts: tuple[Part, ...]
    close: Box
    moments: tuple[int, ...]
    across: int


SCENES = {
    "passer-by": Scene(
        (0, 130, 1120, 430),
        (Part(54, 738),),
        (180, 150, 540, 400),
        (126, 189, 204, 213, 264, 300, 318, 345, 366, 390, 417, 441),
        4,
    ),
    "her": Scene(
        (80, 112, 1116, 416),
        (Part(87, 402), Part(411, 471, 12, 112)),
        (270, 110, 1030, 440),
        (150, 189, 204, 213, 264, 306, 354, 402, 462),
        3,
    ),
    "shaken-off": Scene(
        (80, 130, 1140, 450),
        (Part(84, 531),),
        (300, 130, 1060, 420),
        (213, 264, 306, 327, 363, 384, 393, 420, 462),
        3,
    ),
    "far-side": Scene((0, 0, 0, 0), (), (300, 250, 560, 540), (168, 204, 210, 216, 228, 288), 6),
}


def frame(folder, number, box):
    with Image.open(folder / f"f{number:08d}.png") as picture:
        return picture.convert("RGB").crop(box)


def in_colors(pictures, colors):
    """`pictures` in the `colors` that stand for all of them, the same in each, so that what stands still is equal."""
    counts = collections.Counter()
    for index in range(SAMPLES):
        picture = pictures[index * len(pictures) // SAMPLES]
        for count, color in picture.getcolors(picture.width * picture.height):
            counts[color] += count
    # A color weighs by how many digits its count has, so that the road does not take the coats' place.
    weighed = [color for color, count in counts.items() for _ in range(count.bit_length())]
    sample = Image.new("RGB", (len(weighed), 1))
    sample.putdata(weighed)
    palette = sample.quantize(colors, method=Image.Quantize.MEDIANCUT)
    return [picture.quantize(palette=palette, dither=Image.Dither.NONE).convert("RGB") for picture in pictures]


def clip(folder, scene, to):
    pictures, times = [], []
    for part in scene.parts:
        numbers = range(part.first, part.last + 1, part.step)
        pictures += in_colors([frame(folder, number, scene.shown) for number in numbers], part.colors)
        times += [part.step * 1000 // 60] * len(numbers)
    times[-1] = LAST_MS
    pictures[0].save(
        to, save_all=True, append_images=pictures[1:], duration=times, loop=0, lossless=True, quality=80, method=4
    )


def strip(folder, scene, to):
    left, top, right, bottom = scene.close
    width, height = right - left + LINE, bottom - top + LINE
    rows = -(-len(scene.moments) // scene.across)
    page = Image.new("RGB", (scene.across * width - LINE, rows * height - LINE), "white")
    for index, number in enumerate(scene.moments):
        page.paste(frame(folder, number, scene.close), (index % scene.across * width, index // scene.across * height))
    page.save(to, optimize=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--frames", type=Path, required=True, help="the folder with a folder of frames per recipe")
    parser.add_argument("--only", choices=SCENES, action="append", help="one scene (repeatable; all)")
    options = parser.parse_args()
    for name in options.only or SCENES:
        scene = SCENES[name]
        if scene.parts:
            clip(options.frames / name, scene, HERE / f"{name}.webp")
        strip(options.frames / name, scene, HERE / f"{name}-moments.png")


if __name__ == "__main__":
    main()
