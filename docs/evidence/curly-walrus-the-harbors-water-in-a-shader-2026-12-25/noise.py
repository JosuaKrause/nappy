# /// script
# requires-python = "==3.14.*"
# dependencies = ["numpy==2.3.5", "pillow==12.0.0"]
# ///
"""Writes `harbor_noise.png`, the two noises of the harbor's water, 256 by 128 px and without a seam: red in long strips along the wall, green even.

    uv run --no-project noise.py --out FILE
"""

import argparse
import math
from pathlib import Path

import numpy as np
from PIL import Image

WIDE, HIGH = 256, 128


def noise(seed: int, along: tuple[float, float], out: tuple[float, float], count: int = 260) -> np.ndarray:
    chance = np.random.default_rng(seed)
    x, y = np.meshgrid(np.arange(WIDE), np.arange(HIGH))
    whole = np.zeros((HIGH, WIDE))
    for _ in range(count):
        m = round(WIDE / chance.uniform(*along)) * chance.choice((-1, 1))
        n = round(HIGH / chance.uniform(*out)) * chance.choice((-1, 1))
        whole += np.cos(math.tau * (m * x / WIDE + n * y / HIGH) + chance.uniform(0, math.tau))
    return whole / whole.std()


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True)
    asked = parser.parse_args()
    parts = [noise(1, (9, 40), (3.5, 9)), noise(2, (3.6, 12), (3.6, 12)), np.zeros((HIGH, WIDE))]
    Image.fromarray(np.round(np.clip(np.stack(parts, axis=-1) / 6 + 0.5, 0, 1) * 255).astype(np.uint8)).save(asked.out)


if __name__ == "__main__":
    main()
