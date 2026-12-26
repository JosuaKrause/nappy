"""Cuts the old and the new recording of each scene side by side, and the sheet of the raised hand.

    uv run python clips.py --frames DIR [--guards DIR --police DIR]

`--frames` holds `old/` and `new/`, each with one folder of frames per recipe, by the recipe's name
(`new/passer-by/f00000000.png` and on), as the README's command records them at 60 to the second. A clip keeps every
second frame at 30 to the second, so it runs at the game's speed, one screen pixel to a pixel, old on the left and
new on the right, with no loss. `--guards` is what `tools/svg-preview.sh --scale 4` wrote of
`art/checkpoints/guard_alert_*.svg` and `--police` is `art/illustrated/policeman`. The pictures are written beside
this file.
"""

import argparse
from pathlib import Path
from typing import NamedTuple

from PIL import Image

HERE = Path(__file__).resolve().parent
LINE = 4  # px between two pictures
STEP, FRAME_MS, LAST_MS = 2, 33, 600
SCALE = 4
# The ways he can face, and the guard's picture of each: the ones to the west are the east ones mirrored.
WAYS = {
    "south": ("front", False),
    "south-east": ("front_diagonal", False),
    "east": ("side", False),
    "north-east": ("back_diagonal", False),
    "north": ("back", False),
    "north-west": ("back_diagonal", True),
    "west": ("side", True),
    "south-west": ("front_diagonal", True),
}

Box = tuple[int, int, int, int]  # left, top, right and bottom on the screen


class Clip(NamedTuple):
    """A run of frames of a recipe, the first and the last, and what it shows of the screen."""

    recipe: str
    first: int
    last: int
    shown: Box
    moments: tuple[int, ...]


CLIPS = {
    "passer-by": Clip("passer-by", 166, 350, (330, 150, 780, 430), (200, 202, 203, 210, 250, 262, 270, 299, 301, 320)),
    "her": Clip("her", 166, 310, (300, 130, 860, 430), ()),
    "shaken-off-getting-in": Clip("shaken-off", 340, 452, (300, 130, 860, 430), (364, 378, 380, 392, 408, 409, 440)),
}


def pair(frames, clip, number, box):
    """The frame `number` of the old run and of the new one, beside each other."""
    width, height = box[2] - box[0], box[3] - box[1]
    page = Image.new("RGB", (2 * width + LINE, height), "white")
    for index, run in enumerate(("old", "new")):
        with Image.open(frames / run / clip.recipe / f"f{number:08d}.png") as picture:
            page.paste(picture.convert("RGB").crop(box), (index * (width + LINE), 0))
    return page


def moments(frames, clip, to):
    """The clip's moments in a row, the old run above the new one."""
    left, top = clip.shown[0] + 20, clip.shown[1] + 20
    width, height = 170, 240
    page = Image.new("RGB", (len(clip.moments) * (width + LINE) - LINE, 2 * height + LINE), "white")
    for column, number in enumerate(clip.moments):
        for row, run in enumerate(("old", "new")):
            with Image.open(frames / run / clip.recipe / f"f{number:08d}.png") as picture:
                cut = picture.convert("RGB").crop((left, top, left + width, top + height))
            page.paste(cut, (column * (width + LINE), row * (height + LINE)))
    page.save(to, optimize=True)


def hands(guards, police, to):
    """The raised hand in each of the eight ways, the policeman's above the guardsman's, four times their size."""
    rows = []
    for name, (view, mirrored) in WAYS.items():
        man = Image.open(police / f"alert_{name}.png").convert("RGBA")
        guard = Image.open(guards / f"guard_alert_{view}@4x.png").convert("RGBA")
        rows.append(
            (
                man.resize((man.width * SCALE, man.height * SCALE), Image.Resampling.NEAREST),
                guard.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if mirrored else guard,
            )
        )
    width = max(picture.width for row in rows for picture in row)
    height = max(picture.height for row in rows for picture in row)
    page = Image.new("RGB", (len(rows) * (width + LINE) - LINE, 2 * height + LINE), (136, 124, 122))
    for column, row in enumerate(rows):
        for line, picture in enumerate(row):
            at = (
                column * (width + LINE) + (width - picture.width) // 2,
                line * (height + LINE) + height - picture.height,
            )
            page.paste(picture, at, picture)
    page.save(to, optimize=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--frames", type=Path, required=True, help="the folder with old/ and new/")
    parser.add_argument("--guards", type=Path, help="the folder of the guard's rendered pictures")
    parser.add_argument("--police", type=Path, help="the folder of the policeman's pictures")
    options = parser.parse_args()
    for name, clip in CLIPS.items():
        pictures = [pair(options.frames, clip, at, clip.shown) for at in range(clip.first, clip.last + 1, STEP)]
        times = [FRAME_MS] * (len(pictures) - 1) + [LAST_MS]
        pictures[0].save(
            HERE / f"{name}.webp",
            save_all=True,
            append_images=pictures[1:],
            duration=times,
            loop=0,
            lossless=True,
            quality=80,
            method=4,
        )
        if clip.moments:
            moments(options.frames, clip, HERE / f"{name}-moments.png")
    if options.guards and options.police:
        hands(options.guards, options.police, HERE / "raised-hand.png")


if __name__ == "__main__":
    main()
