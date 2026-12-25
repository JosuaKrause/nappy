# /// script
# requires-python = "==3.14.*"
# dependencies = ["numpy==2.3.5", "pillow==12.0.0"]
# ///
"""Lays the live water's pictures (`render.gd`) beside the prerendered ones (`harbor.py`) at the same moments: a row a moment, the
prerendered left, the live one right, over plain stone.

    uv run --no-project beside.py --live FOLDER --harbor FOLDER --out FILE --at K ... [--times 2] [--deep PX] [--first N]
"""

import argparse
from pathlib import Path

import numpy as np
from PIL import Image

UP, STONE = 28, (150, 146, 138)


def over(ground: np.ndarray, laid: np.ndarray, times_cover: bool) -> np.ndarray:
    cover = laid[..., 3:] / 255
    return laid[..., :3] * (1 if times_cover else cover) + ground * (1 - cover)


def read(path: Path) -> np.ndarray:
    return np.asarray(Image.open(path).convert("RGBA")).astype(float)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--live", type=Path, required=True)
    parser.add_argument("--harbor", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--at", type=int, nargs="+", required=True, help="pictures of the prerendered loop, 50 ms each")
    parser.add_argument("--times", type=int, default=2)
    parser.add_argument("--deep", type=int, default=100)
    parser.add_argument("--first", type=int, default=0, help="the live picture that shows the loop's first moment")
    asked = parser.parse_args()
    rows = []
    for k in asked.at:
        whole = read(asked.live / f"picture_{k + asked.first:04d}.png")[:, :320]
        ground = np.full((UP, 320, 3), STONE, dtype=float)
        ground = over(ground, read(asked.live / f"stone_{k + asked.first:04d}.png")[:, :320], True)
        live = np.concatenate([over(ground, whole[:UP], True), whole[UP : UP + asked.deep, :, :3]])
        old = np.concatenate([over(np.full((UP, 320, 3), STONE, dtype=float), read(asked.harbor / f"wall_{k:02d}.png"), False),
                              read(asked.harbor / f"water_{k:02d}.png")[: asked.deep, :, :3]])
        row = np.concatenate([old, np.zeros((UP + asked.deep, 4, 3)), live], axis=1)
        rows += [row, np.zeros((4, row.shape[1], 3))]
    sheet = Image.fromarray(np.clip(np.round(np.concatenate(rows)), 0, 255).astype(np.uint8))
    sheet.resize((sheet.width * asked.times, sheet.height * asked.times), Image.Resampling.NEAREST).save(asked.out)


if __name__ == "__main__":
    main()
