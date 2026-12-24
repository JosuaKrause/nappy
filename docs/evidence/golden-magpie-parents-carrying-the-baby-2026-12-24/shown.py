"""Makes the pictures and clips that are shown of the parents carrying the baby.

    uv run python shown.py sheet --art DIR --out FILE.png
    uv run python shown.py beside --art DIR --drawn DIR --out FILE.png
    uv run python shown.py clip --frames DIR --from N --to N [--box L,T,R,B] [--quality 60] --out FILE.webp

`--art` is `art/illustrated/`. `sheet` lays the game's pictures together, a column to a direction: standing, two steps of the
walk and two of the run, the mother's rows and then the father's, three times the game's size. `beside` lays each parent
beside the drawing (`--drawn`, the archive's `png/`) that stood in the game before. `clip` takes every third picture of a movie
the game wrote at 60 a second, so 50 ms each, at the size on screen.
"""

import argparse
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

WAYS = ("east", "south-east", "south", "south-west", "west", "north-west", "north", "north-east")
STEPS = ("stand_{}", "walk_{}_0", "walk_{}_8", "run_{}_0", "run_{}_8")
CELL, FEET, GROUND = (44, 54), 47, (122, 122, 126, 255)


def cell(picture, below, times):
    """A picture on gray with the game's oval under its feet; `below` are the rows under its ground point."""
    made = Image.new("RGBA", CELL, GROUND)
    dark = Image.new("RGBA", (96, 60))
    ImageDraw.Draw(dark).ellipse((12, 14, 84, 46), fill=(10, 8, 14, 95))
    made.alpha_composite(dark.resize((24, 15), Image.Resampling.BOX), (CELL[0] // 2 - 12, FEET - 7))
    made.alpha_composite(picture, (CELL[0] // 2 - picture.width // 2, FEET + below - picture.height))
    return made.convert("RGB").resize((CELL[0] * times, CELL[1] * times), Image.Resampling.NEAREST)


def laid(rows, words, times):
    wide, high = CELL[0] * times, CELL[1] * times
    made = Image.new("RGB", (wide * len(rows[0]), 24 + high * len(rows)), (38, 38, 42))
    pen, face = ImageDraw.Draw(made), ImageFont.load_default(15)
    for c, word in enumerate(words):
        pen.text((c * wide + 6, 3), word, fill=(240, 240, 240), font=face)
    for r, row in enumerate(rows):
        for c, one in enumerate(row):
            made.paste(one, (c * wide, 24 + r * high))
    return made


def carrying(art, who, name):
    return Image.open(art / f"{who}-carrying" / f"{name}.png").convert("RGBA")


def main():
    parser = argparse.ArgumentParser(prog="shown.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("what", choices=["sheet", "beside", "clip"])
    parser.add_argument("--art", type=Path, help="art/illustrated/")
    parser.add_argument("--drawn", type=Path, help="the drawings out of the game")
    parser.add_argument("--frames", type=Path, help="the folder of the movie's pictures")
    parser.add_argument("--from", dest="first", type=int, default=0, help="the first picture (0)")
    parser.add_argument("--to", dest="last", type=int, default=10**6, help="the last picture (all)")
    parser.add_argument("--box", type=lambda told: tuple(map(int, told.split(","))), help="the part of the screen: left,top,right,bottom")
    parser.add_argument("--quality", type=int, default=60)
    parser.add_argument("--out", type=Path, required=True)
    given = parser.parse_args()
    if given.what == "sheet":
        rows = [[cell(carrying(given.art, who, step.format(way)), 7, 3) for way in WAYS] for who in ("mother", "father") for step in STEPS]
        laid(rows, WAYS, 3).save(given.out, optimize=True)
    elif given.what == "beside":
        row, words = [], []
        for who in ("mother", "father"):
            row.append(cell(Image.open(given.drawn / f"{who}_carrying_front_diagonal_c.png").convert("RGBA"), 0, 6))
            row.append(cell(carrying(given.art, who, "stand_south-east"), 7, 6))
            words += ["before, drawn", "now, the model"]
        laid([row], words, 6).save(given.out, optimize=True)
    else:
        files = sorted(given.frames.glob("*.png"))[given.first : given.last : 3]
        pictures = [Image.open(file).convert("RGB").crop(given.box) if given.box else Image.open(file).convert("RGB") for file in files]
        pictures[0].save(given.out, save_all=True, append_images=pictures[1:], duration=50, loop=0, quality=given.quality, method=4)
        print(given.out.name, len(pictures), "pictures,", given.out.stat().st_size // 1024, "KB")


if __name__ == "__main__":
    main()
