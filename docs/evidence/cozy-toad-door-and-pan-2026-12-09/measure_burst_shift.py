"""Per-frame view shift of a burst: for each frame, the whole-pixel offset (dx, dy) that best lines
up a central crop of it with the frame before, in screen px (a positive dx means the picture moved
right, so the view moved left). Coarse search at a quarter scale, then refined at full scale.
Usage: python measure_burst_shift.py <burst dir>"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

SEARCH = 64
CROP = (200, 140, 1080, 580)  # left, top, right, bottom: the street, clear of the HUD's corners


def grey(path: Path) -> np.ndarray:
    return np.asarray(Image.open(path).convert("L"), dtype=np.float32)


def cost(a: np.ndarray, b: np.ndarray, dx: int, dy: int, crop: tuple, step: int) -> float:
    left, top, right, bottom = (v // step for v in crop)
    patch = b[top:bottom, left:right]
    moved = a[top - dy:bottom - dy, left - dx:right - dx]
    return float(np.mean(np.abs(patch - moved)))


def shift(a: np.ndarray, b: np.ndarray) -> tuple:
    small_a, small_b = a[::4, ::4], b[::4, ::4]
    reach = SEARCH // 4
    best = min(((cost(small_a, small_b, dx, dy, CROP, 4), dx, dy)
                for dx in range(-reach, reach + 1) for dy in range(-reach, reach + 1)))
    cx, cy = best[1] * 4, best[2] * 4
    fine = min(((cost(a, b, dx, dy, CROP, 1), dx, dy)
                for dx in range(cx - 4, cx + 5) for dy in range(cy - 4, cy + 5)))
    return fine[1], fine[2], fine[0]


def main() -> None:
    burst = Path(sys.argv[1])
    meta = json.loads((burst / "burst.json").read_text())
    frames = sorted(burst.glob("frame-*.png"))
    times = [f.get("elapsed_seconds") for f in meta.get("frames", [])]
    previous = grey(frames[0])
    print(f"{frames[0].name} t={times[0]:.3f}")
    for i, path in enumerate(frames[1:], start=1):
        current = grey(path)
        dx, dy, residual = shift(previous, current)
        print(f"{path.name} t={times[i]:.3f} shift=({dx:+d},{dy:+d}) residual={residual:.2f}")
        previous = current


if __name__ == "__main__":
    main()
