# /// script
# requires-python = ">=3.12"
# dependencies = ["numpy==2.3.5", "pillow==12.0.0", "scipy==1.16.3"]
# ///
"""Paints the pictures of what hangs from the crane with one set of 255 colors, as the burst water main's are, and cuts them and their shadows
to the part any of them fills.

    uv run colors.py --pictures FOLDER --out FOLDER

`--pictures` holds what `render.py` wrote. A color is red, green, blue and how clear it is, so a half-clear edge keeps its own. Prints how far
the pixels moved, the point of each canvas that lies on the middle of the street, and what the loop takes in memory.
"""

import argparse
import json
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.cluster.vq import kmeans2
from scipy.spatial import cKDTree

COLORS = 255


def loop_of(folder: Path, name: str, count: int) -> tuple[np.ndarray, tuple[int, int]]:
    """The pictures cut to what any of them fills, with a clear pixel round it, and how much came off at the left and the top."""
    loop = np.stack([np.asarray(Image.open(folder / f"{name}_{n:02d}.png").convert("RGBA")) for n in range(count)])
    filled = loop[..., 3].any(axis=0)
    rows, columns = np.flatnonzero(filled.any(axis=1)), np.flatnonzero(filled.any(axis=0))
    top, left = max(int(rows[0]) - 1, 0), max(int(columns[0]) - 1, 0)
    return loop[:, top : rows[-1] + 2, left : columns[-1] + 2], (left, top)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--pictures", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    asked = parser.parse_args()
    asked.out.mkdir(parents=True, exist_ok=True)
    says = json.loads((asked.pictures / "things.json").read_text())["crane_load"]
    count, bytes_held = says["pictures"], 0
    for name, foot in (("crane_load", says["foot"]), ("crane_load_shadow", says["shadow"])):
        loop, (left, top) = loop_of(asked.pictures, name, count)
        loop = loop.astype(np.float32)
        seen = loop[..., 3] > 0
        pixels = loop[seen]
        some = pixels[np.random.default_rng(1).choice(len(pixels), min(60000, len(pixels)), replace=False)]
        whole = np.unique(pixels, axis=0)
        if len(whole) > COLORS:
            whole, _ = kmeans2(some, COLORS, minit="++", iter=25, rng=np.random.default_rng(1))
            whole = np.clip(np.round(whole), 0, 255)
            whole[:, 3] = np.maximum(whole[:, 3], 1)
            whole = np.unique(whole, axis=0)
        _, nearest = cKDTree(whole).query(pixels)
        off = np.abs(pixels - whole[nearest]).max(axis=1)
        numbers = np.zeros(loop.shape[:3], np.uint8)
        numbers[seen] = nearest + 1
        table = np.zeros((256, 4), np.uint8)
        table[1 : len(whole) + 1] = whole
        for n in range(count):
            picture = Image.fromarray(numbers[n], "P")
            picture.putpalette(table[:, :3].tobytes())
            picture.save(asked.out / f"{name}_{n:02d}.png", transparency=table[:, 3].tobytes(), optimize=True)
        bytes_held += numbers.size
        print(f"{name}: canvas {loop.shape[2]} by {loop.shape[1]}, middle of the street at {foot[0] - left}, {foot[1] - top}; {len(whole)} colors, "
              f"mean {off.mean():.2f}, 99 of 100 within {np.percentile(off, 99):.0f}, worst {off.max():.0f}")  # fmt: skip
    print(f"in memory {bytes_held / 1e6:.2f} MB at a byte a pixel, {bytes_held * 4 / 1e6:.2f} MB in full color")


if __name__ == "__main__":
    main()
