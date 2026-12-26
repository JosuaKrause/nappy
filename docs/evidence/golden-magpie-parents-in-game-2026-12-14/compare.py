"""Lays the drawing from before the models beside the new pictures, from the side and going south.

    uv run python compare.py --out wheels-and-bar.png

Run from the repository root. It shows the two things the player had asked for of the drawing before: the wheels and the
shoes on one height, and no bar over the hood going south. Both parents, before and new: standing, six times as large
in hard pixels, and below it standing and in two steps of the walk at the size on screen, where the camera shows every
pixel as two by two.

The old pictures are read from the commit before this change (`OLD`), so the script needs the repository's history.
"""

import argparse
import io
import json
import subprocess
from pathlib import Path

from pictures import rolled
from PIL import Image, ImageDraw, ImageFont

OLD = "1a42354d1931e942585a3f12267331239387a73b"
OLD_RIG = "art/illustrated/svg-transfer/rig"
NEW = Path("art/illustrated")
# The camera's zoom, and how often the large picture enlarges what is on screen once more.
ZOOM, TIMES = 2, 3
GROUND = (139, 132, 120, 255)
# `Palette.SHADOW`, `GroundShape.SHADOW_SQUASH`, and the radii of her shadow and the stroller's.
SHADOW, SQUASH, HERS, ITS = (0, 0, 0, 56), 0.4, 9, 12
# `Stroller.PRAM_VISUAL_SCALE` of the old stroller.
OLD_SCALE = 7 / 6
HEAD, GAP = 38, 10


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


def rig(size, her, stroller, place, *, scale=1.0, below=(6, 7)):
    """Her and the stroller before her, as the game draws them with the stroller the nearer of the two."""
    at = (size[0] / 2 - place[0] / 2, size[1] - 14 - place[1])
    there = (at[0] + place[0], at[1] + place[1])
    return on_screen(
        size,
        [
            (None, at, HERS),
            (None, there, ITS),
            (her, (at[0], at[1] + below[0]), 1.0),
            (stroller, (there[0], there[1] + below[1]), scale),
        ],
    )


def sheet(rows, out):
    """`rows`, each a list of columns: a line of text and the standing and walking rigs on screen."""
    font = ImageFont.truetype("DejaVuSans-Bold.ttf", 20)
    blocks = []
    for columns in rows:
        size = columns[0][1][0].size
        wide, high = size[0] * TIMES, size[1] * TIMES
        block = Image.new("RGB", ((wide + GAP) * len(columns) - GAP, HEAD + high + GAP + size[1]), "white")
        for column, (title, shown) in enumerate(columns):
            left = column * (wide + GAP)
            ImageDraw.Draw(block).text((left + 4, 8), title, fill="black", font=font)
            block.paste(shown[0].resize((wide, high), Image.Resampling.NEAREST).convert("RGB"), (left, HEAD))
            for index, one in enumerate(shown):
                block.paste(one.convert("RGB"), (left + index * size[0], HEAD + high + GAP))
        blocks.append(block)
    page = Image.new("RGB", (blocks[0].width, sum(block.height + GAP for block in blocks) - GAP), "white")
    top = 0
    for block in blocks:
        page.paste(block, (0, top))
        top += block.height + GAP
    page.save(out, optimize=True)
    print(out, page.size)


def main():
    parser = argparse.ArgumentParser(
        prog="compare.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the PNG to write")
    options = parser.parse_args()
    places = json.loads((Path(__file__).resolve().parent / "pictures.json").read_text())["stroller's place"]
    steps = [("stand_{}", 0), ("walk_{}_1", 1), ("walk_{}_5", 2)]
    rows = []
    for way, view, said, size, before in (
        ("east", "side", "from the side", (74, 64), (24, 0)),
        ("south", "front", "going south", (74, 72), (0, 6.3)),
    ):
        columns = []
        for parent in ("mother", "father"):
            drawn = [
                rig(size, old(f"{parent}_{view}_{step}"), old(f"pram_{view}"), before, scale=OLD_SCALE, below=(0, 0))
                for step in "cab"
            ]
            made = [
                rig(
                    size,
                    new(f"{parent}/" + step.format(way)),
                    new(f"stroller/{list(rolled(way))[wheels if way == 'east' else 0]}"),
                    places[way],
                )
                for step, wheels in steps
            ]
            columns += [(f"Before, {said}", drawn), (f"New, {said}", made)]
        rows.append(columns)
    sheet(rows, options.out)


if __name__ == "__main__":
    main()
