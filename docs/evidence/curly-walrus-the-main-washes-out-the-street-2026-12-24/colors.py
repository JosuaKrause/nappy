# /// script
# requires-python = ">=3.12"
# dependencies = ["numpy==2.3.5", "pillow==12.0.0", "scipy==1.16.3"]
# ///
"""Makes the game's pictures of the burst water main out of the rendered ones.

    uv run colors.py --pictures FOLDER --out FOLDER

`--pictures` holds what `render.py` wrote. The 48 pictures of the water of each kind of street are painted with one set of 255
colors. A color is red, green, blue and how clear it is, so a half-clear edge keeps its own; what is quite clear stays so and
takes no color. The holes and the rows of barricades keep all their colors; a street with no road has the same rows as one with a road.
`icon.png`, for a thought bubble, is the hole on a street running across with its water, its edge rounded off. Prints how far the pixels moved.
"""

import argparse
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.cluster.vq import kmeans2
from scipy.spatial import cKDTree

STREETS = ("across", "up", "paved_across", "paved_up")
ROWS = {"across_row0": "left", "across_row1": "right", "up_row0": "below", "up_row1": "above"}
PICTURES = 48
COLORS = 255
ICON = (150, 92)


def water(pictures: Path, out: Path, name: str) -> None:
    loop = np.stack(
        [np.asarray(Image.open(pictures / f"washout_{name}_{n:02d}.png").convert("RGBA")) for n in range(PICTURES)]
    ).astype(np.float32)
    seen = loop[..., 3] > 0
    pixels = loop[seen]
    some = pixels[np.random.default_rng(1).choice(len(pixels), min(len(pixels), 60000), replace=False)]
    colors, _ = kmeans2(some, COLORS, minit="++", iter=25, rng=np.random.default_rng(1))
    colors = np.clip(np.round(colors), 0, 255)
    colors[:, 3] = np.maximum(colors[:, 3], 1)
    colors = np.unique(colors, axis=0)
    _, nearest = cKDTree(colors).query(pixels)
    off = np.abs(pixels - colors[nearest]).max(axis=1)
    print(f"{name}: {len(colors)} colors, mean {off.mean():.2f}, 99 of 100 within {np.percentile(off, 99):.0f}, worst {off.max():.0f}")
    numbers = np.zeros(loop.shape[:3], np.uint8)
    numbers[seen] = nearest + 1
    table = np.zeros((256, 4), np.uint8)
    table[1 : len(colors) + 1] = colors
    for n in range(PICTURES):
        picture = Image.fromarray(numbers[n], "P")
        picture.putpalette(table[:, :3].tobytes())
        picture.save(out / f"{name}_{n:02d}.png", transparency=table[:, 3].tobytes(), optimize=True)


def icon(pictures: Path) -> Image.Image:
    hole = Image.open(pictures / "washout_across_hole.png").convert("RGBA")
    hole.alpha_composite(Image.open(pictures / "washout_across_00.png").convert("RGBA"))
    wide, high = ICON
    left, top = (hole.width - wide) // 2, (hole.height - high) // 2
    cut = np.asarray(hole.crop((left, top, left + wide, top + high))).copy()
    aside = np.abs((np.arange(wide) + 0.5) / (wide / 2) - 1.0)
    above = np.abs((np.arange(high) + 0.5) / (high / 2) - 1.0)
    cut[above[:, None] ** 3 + aside[None, :] ** 3 > 1.0] = 0
    return Image.fromarray(cut)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--pictures", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    asked = parser.parse_args()
    asked.out.mkdir(parents=True, exist_ok=True)
    for name in STREETS:
        water(asked.pictures, asked.out, name)
        Image.open(asked.pictures / f"washout_{name}_hole.png").save(asked.out / f"{name}_hole.png", optimize=True)
    for row, side in ROWS.items():
        Image.open(asked.pictures / f"washout_{row}.png").save(asked.out / f"barrier_{side}.png", optimize=True)
    icon(asked.pictures).save(asked.out / "icon.png", optimize=True)


if __name__ == "__main__":
    main()
