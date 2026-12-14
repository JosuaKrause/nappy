"""Every picture of the modelled pedestrian, and the pedestrian beside the people still drawn as before.

    uv run python sheet.py --pictures DIR --svg DIR --out DIR

`--pictures` holds the pictures `walkers.py` writes (`art/illustrated/crowd-walkers/`), `--svg` what
`tools/svg-preview.sh --scale 1` writes of the drawings named in `NEIGHBORS`. Writes `frames.png`, three
times the game's size, one row a view: standing, the posed walk, the library walk; and `neighbors.png`,
at the game's size and three times it.
"""

import argparse
from pathlib import Path

from PIL import Image, ImageChops

GROUND = "#9e8c78"
COAT = (0x6B, 0x7A, 0x8C)
SIZE = (26, 42)
ANCHOR = (13, 35)
VIEWS = ("front", "front_diagonal", "side", "back_diagonal", "back")
POSES = ("stand", *(f"{walk}_{frame}" for walk in ("by_hand", "library") for frame in range(8)))
# The still drawn people, all standing on the bottom center of their pictures: layers, the first tinted.
NEIGHBORS = (
    ("walker_front_body", "walker_front_trim"),
    ("park_stander_body", "park_stander_trim"),
    ("held_passer_by_front_body", "held_passer_by_front_trim"),
    ("policeman_waiting_front",),
)


def tinted(picture):
    red, green, blue, alpha = picture.split()
    flat = Image.new("RGB", picture.size, COAT)
    return Image.merge("RGBA", (*ImageChops.multiply(Image.merge("RGB", (red, green, blue)), flat).split(), alpha))


def opened(path):
    with Image.open(path) as picture:
        return picture.convert("RGBA")


def person(folder, view, pose):
    whole = tinted(opened(folder / f"walker_{view}_body_{pose}.png"))
    whole.alpha_composite(opened(folder / f"walker_{view}_trim_{pose}.png"))
    return whole


def neighbor(folder, layers):
    pictures = [opened(folder / f"{name}@1x.png") for name in layers]
    whole = tinted(pictures[0]) if len(pictures) > 1 else pictures[0]
    for picture in pictures[1:]:
        whole.alpha_composite(picture)
    return whole


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--pictures", type=Path, required=True)
    parser.add_argument("--svg", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)

    sheet = Image.new("RGBA", (SIZE[0] * len(POSES), SIZE[1] * len(VIEWS)), GROUND)
    for row, view in enumerate(VIEWS):
        for column, pose in enumerate(POSES):
            sheet.alpha_composite(person(options.pictures, view, pose), (column * SIZE[0], row * SIZE[1]))
    large = sheet.resize((sheet.width * 3, sheet.height * 3), Image.Resampling.NEAREST)
    large.convert("RGB").save(options.out / "frames.png", optimize=True)

    step, feet = 34, 50
    line = Image.new("RGBA", (step * (len(NEIGHBORS) + 2), feet + 10), GROUND)
    for index, pose in enumerate(("stand", "by_hand_1")):
        line.alpha_composite(
            person(options.pictures, "front", pose), (step * index + step // 2 - ANCHOR[0], feet - ANCHOR[1])
        )
    for index, layers in enumerate(NEIGHBORS, 2):
        picture = neighbor(options.svg, layers)
        line.alpha_composite(picture, (step * index + (step - picture.width) // 2, feet - picture.height))
    both = Image.new("RGB", (line.width * 4, line.height * 3), GROUND)
    both.paste(line.convert("RGB"), (0, line.height * 2))
    both.paste(line.resize((line.width * 3, line.height * 3), Image.Resampling.NEAREST).convert("RGB"), (line.width, 0))
    both.save(options.out / "neighbors.png", optimize=True)


if __name__ == "__main__":
    main()
