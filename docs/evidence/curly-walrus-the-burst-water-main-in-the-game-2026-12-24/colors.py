# /// script
# requires-python = ">=3.12"
# dependencies = ["numpy==2.3.5", "pillow==12.0.0", "scipy==1.16.3"]
# ///
"""Paints the 48 pictures of each of the burst water main's four loops with one set of 80 colors, and copies its shadow.

    uv run colors.py --pictures FOLDER --out FOLDER

`--pictures` holds what `render.py` of the folder curly-walrus-the-burst-water-main-2026-12-23 wrote. A color is red, green, blue and how
clear it is, so a half-clear edge keeps its own. What is quite clear stays so and takes no color. Prints how far the pixels moved.

The colors stand in the order of how bright they are, so that neighbors on a picture have numbers near each other, which pack smaller.
"""

import argparse
import shutil
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.cluster.vq import kmeans2
from scipy.spatial import cKDTree

SETS = ("across", "up", "paved_across", "paved_up")
PICTURES = 48
COLORS = 80


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--pictures", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    asked = parser.parse_args()
    asked.out.mkdir(parents=True, exist_ok=True)
    for name in SETS:
        source = f"water_main_b_{name}"
        loop = np.stack(
            [np.asarray(Image.open(asked.pictures / f"{source}_{n:02d}.png").convert("RGBA")) for n in range(PICTURES)]
        ).astype(np.float32)
        seen = loop[..., 3] > 0
        pixels = loop[seen]
        some = pixels[np.random.default_rng(1).choice(len(pixels), 60000, replace=False)]
        colors, _ = kmeans2(some, COLORS, minit="++", iter=25, rng=np.random.default_rng(1))
        colors = np.clip(np.round(colors), 0, 255)
        colors[:, 3] = np.maximum(colors[:, 3], 1)
        colors = np.unique(colors, axis=0)
        colors = colors[np.argsort(colors[:, :3] @ [0.30, 0.59, 0.11], kind="stable")]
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
            picture.save(asked.out / f"{name}_{n:02d}.png", transparency=table[:, 3].tobytes(), optimize=True)
        shutil.copyfile(asked.pictures / f"{source}_shadow.png", asked.out / f"{name}_shadow.png")


if __name__ == "__main__":
    main()
