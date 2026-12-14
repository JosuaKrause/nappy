"""Lays out the two pictures the player is asked about: the wheels under the shoes, and the bar above the hood.

    uv run python questions.py --out DIR

Run from the repository root. It writes `wheels-under-the-shoes.png` and `bar-above-the-hood.png`, each with three
columns: the drawing from before the models, the new pictures, and the new ones changed so that they keep what the
player asked for earlier. Every column is the mother standing, eight times as large in hard pixels, and below it
standing and in two steps of the walk at the size on screen, where the camera shows every pixel as two by two.

The old pictures are read from the commit before this change (`OLD`), so the script needs the repository's history.
The third column is laid out here and is in no build.
"""

import argparse
import io
import subprocess
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

OLD = "1a42354d1931e942585a3f12267331239387a73b"
OLD_RIG = "art/illustrated/svg-transfer/rig"
NEW = Path("art/illustrated")
# The camera's zoom, and how often the large picture enlarges what is on screen once more.
ZOOM, TIMES = 2, 4
GROUND = (139, 132, 120, 255)
# `Palette.SHADOW`, `GroundShape.SHADOW_SQUASH`, and the radii of her shadow and the stroller's.
SHADOW, SQUASH, HERS, ITS = (0, 0, 0, 56), 0.4, 9, 12
# `Stroller.PRAM_VISUAL_SCALE` of the old stroller.
OLD_SCALE = 7 / 6
HEAD = 60


def old(name):
    shown = subprocess.run(["git", "show", f"{OLD}:{OLD_RIG}/{name}.png"], check=True, capture_output=True).stdout
    return Image.open(io.BytesIO(shown)).convert("RGBA")


def new(name):
    return Image.open(NEW / f"{name}.png").convert("RGBA")


def on_screen(size, parts):
    """`parts` in their order, each a picture, the place of the middle of its lower edge and its scale."""
    screen = Image.new("RGBA", (size[0] * ZOOM, size[1] * ZOOM), GROUND)
    for picture, (x, y), scale in parts:
        if picture is None:
            width, height = 2 * scale * ZOOM, 2 * scale * SQUASH * ZOOM
            oval = Image.new("RGBA", screen.size)
            box = (x * ZOOM - width / 2, y * ZOOM - height / 2, x * ZOOM + width / 2, y * ZOOM + height / 2)
            ImageDraw.Draw(oval).ellipse(box, fill=SHADOW)
            screen.alpha_composite(oval)
            continue
        wide, high = round(picture.width * scale * ZOOM), round(picture.height * scale * ZOOM)
        shown = picture.resize((wide, high), Image.Resampling.NEAREST)
        screen.alpha_composite(shown, (round(x * ZOOM - wide / 2), round(y * ZOOM - high)))
    return screen


def rig(size, her, stroller, place, *, scale=1.0, below=(6, 7), up=0):
    """Her and the stroller before her, as the game draws them with the stroller the nearer of the two."""
    at = (size[0] / 2 - place[0] / 2, size[1] - 14 - place[1])
    there = (at[0] + place[0], at[1] + place[1] - up)
    return on_screen(
        size,
        [
            (None, at, HERS),
            (None, there, ITS),
            (her, (at[0], at[1] + below[0]), 1.0),
            (stroller, (there[0], there[1] + below[1]), scale),
        ],
    )


def hood_over_the_bar(stroller):
    """The stroller going south with its hood drawn three pixels higher, over the bar, which is gone."""
    made = stroller.copy()
    for y in range(7):
        for x in range(stroller.width):
            bar = y < 4 or (y < 6 and min(x, stroller.width - 1 - x) < 5)
            if bar:
                made.putpixel((x, y), (0, 0, 0, 0))
    bare = made.copy()
    for y in range(1, 11):
        for x in range(stroller.width):
            made.putpixel((x, y), bare.getpixel((x, y + 3)))
    return made


def sheet(size, columns, out):
    """`columns`, each its two lines of text and the standing and walking rigs on screen."""
    font = ImageFont.truetype("DejaVuSans-Bold.ttf", 22)
    plain = ImageFont.truetype("DejaVuSans.ttf", 18)
    wide, high = size[0] * ZOOM * TIMES, size[1] * ZOOM * TIMES
    page = Image.new("RGB", ((wide + 12) * len(columns) - 12, HEAD + high + 12 + size[1] * ZOOM), "white")
    write = ImageDraw.Draw(page)
    for column, (title, said, shown) in enumerate(columns):
        left = column * (wide + 12)
        write.text((left + 4, 4), title, fill="black", font=font)
        write.text((left + 4, 33), said, fill="black", font=plain)
        page.paste(shown[0].resize((wide, high), Image.Resampling.NEAREST).convert("RGB"), (left, HEAD))
        strip = Image.new("RGB", (wide, size[1] * ZOOM), GROUND[:3])
        for index, one in enumerate(shown):
            strip.paste(one.convert("RGB"), (wide * (2 * index + 1) // 6 - one.width // 2, 0))
        page.paste(strip, (left, HEAD + high + 12))
    page.save(out, optimize=True)
    print(out, page.size)


def main():
    parser = argparse.ArgumentParser(
        prog="questions.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the folder the two PNGs go to")
    options = parser.parse_args()
    steps = [("stand_{}", 0), ("walk_{}_1", 1), ("walk_{}_5", 2)]
    before = "cab"

    side = (74, 64)
    drawn = [
        rig(side, old(f"mother_side_{s}"), old("pram_side"), (24, 0), scale=OLD_SCALE, below=(0, 0)) for s in before
    ]
    made = [(new("mother/" + her.format("east")), new(f"stroller/east_{wheels}")) for her, wheels in steps]
    sheet(
        side,
        [
            ("Before", "wheels and shoes on one height", drawn),
            ("New", "near wheels 2 px under the shoes", [rig(side, *pair, (28, 0)) for pair in made]),
            (
                "New, stroller 2 px higher",
                "wheels and shoes on one height, the bar 2 px over the hands",
                [rig(side, *pair, (28, 0), up=2) for pair in made],
            ),
        ],
        options.out / "wheels-under-the-shoes.png",
    )

    south = (74, 76)
    drawn = [
        rig(south, old(f"mother_front_{s}"), old("pram_front"), (0, 6.3), scale=OLD_SCALE, below=(0, 0)) for s in before
    ]
    made = [(new("mother/" + her.format("south")), new(f"stroller/south_{wheels}")) for her, wheels in steps]
    sheet(
        south,
        [
            ("Before", "no bar and no hands to be seen", drawn),
            ("New", "the bar and both hands above the hood", [rig(south, *pair, (0, 12)) for pair in made]),
            (
                "New, hood over the bar",
                "the hood 3 px higher, the hands behind it",
                [rig(south, her, hood_over_the_bar(stroller), (0, 12)) for her, stroller in made],
            ),
        ],
        options.out / "bar-above-the-hood.png",
    )


if __name__ == "__main__":
    main()
