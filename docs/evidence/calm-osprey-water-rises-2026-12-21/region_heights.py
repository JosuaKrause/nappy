"""How high the water's regions climb the sea wall, worked out from the two shaders' own formulas
(`south_water.gdshader`'s cells, `sea_wall_splash.gdshader`'s regions) rather than from pictures.
Twelve rows of the water's tile, one per possible foot of a 32 px wall row, over sixty seconds.
Run with `uv run --with numpy python region_heights.py`."""

import numpy as np

SIDE, CELL, CELLS = 384, 24.0, 16
REACH, FULL_WIDTH = 4.0, 24.0
FEET = np.arange(12) * 32 + 0.5


def rolls() -> np.ndarray:
    """The shader's four random numbers of each of the tile's cells."""
    y, x = np.mgrid[0:CELLS, 0:CELLS].astype(np.float32) + np.float32(0.5)
    p = np.modf(np.stack([x, y, x, y], -1) * np.array([0.1031, 0.1030, 0.0973, 0.1099], np.float32))[0]
    p = p + (p * (p[..., [3, 2, 0, 1]] + np.float32(33.33))).sum(-1, keepdims=True)
    return np.modf((p[..., [0, 0, 1, 2]] + p[..., [1, 2, 2, 3]]) * p[..., [2, 1, 3, 0]])[0]


ROLLS = rolls()


def whiteness(seconds: float) -> np.ndarray:
    """How white each texel of the rows is."""
    at = np.stack(np.meshgrid(np.arange(SIDE) + 0.5, FEET), -1) / CELL
    spans, slopes = [], []
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            cell = np.floor(at).astype(int) + np.array([dx, dy])
            roll = ROLLS[cell[..., 1] % CELLS, cell[..., 0] % CELLS]
            swing = 0.25 * np.sin(2 * np.pi * (seconds / (3 + 4 * roll[..., 2]) + roll[..., 3]))
            away = at - (cell + 0.5 + (roll[..., :2] - 0.5) * 0.8)
            span = np.linalg.norm(away, axis=-1)
            spans.append(span - swing)
            slopes.append(away / np.maximum(span, 1e-4)[..., None])
    order = np.argsort(spans, 0)[:2]
    near, second = np.take_along_axis(np.array(spans), order, 0)
    near_slope, second_slope = np.take_along_axis(np.array(slopes), order[..., None], 0)
    lean = np.maximum(np.linalg.norm(second_slope - near_slope, axis=-1), 1e-4)
    part = np.clip((second - near) / lean * CELL - 0.625 + 0.5, 0, 1)
    return 1 - part * part * (3 - 2 * part)


def regions(white: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    """The top of the water and the width of its cell over each texel's column, in world pixels."""
    part = np.clip(white / 0.6, 0, 1)
    is_open = 1 - part * part * (3 - 2 * part)
    spans = []
    for way in (1, -1):
        through = is_open
        span = through * 0.5
        for step in range(1, 33):
            through = through * np.roll(is_open, way * step, 1)
            span = span + through
        spans.append(span)
    width = np.maximum(spans[0] + spans[1], 1e-3)
    climb = (REACH - 0.5) * np.minimum(width / FULL_WIDTH, 1)
    return climb * 2 * np.sqrt(spans[0] * spans[1]) / width, width


tops, widths = zip(*(regions(whiteness(tenth / 10)) for tenth in range(600)), strict=True)
top, width = np.array(tops), np.array(widths)
crest = (top >= np.roll(top, 1, -1)) & (top > np.roll(top, -1, -1)) & (top > 0.3)
print("percentiles                       5    25    50    75    95")
print("cell's width along the wall, px ", np.percentile(width[crest], [5, 25, 50, 75, 95]).round(1))
# The soft half pixel of the crest's edge lies above the curve, inside the strip.
print("region's height, px             ", np.percentile(top[crest] + 0.5, [5, 25, 50, 75, 95]).round(1))
print(f"regions at the full height       {(width[crest] >= FULL_WIDTH).mean():.2f}")
print(f"columns the water stands over    {(top > 0.5).mean():.2f}")

# Regions that part or join from one frame to the next at 60 frames a second: five columns side by
# side whose top moves by more than 0.75 px.
sudden, before = 0, regions(whiteness(0))[0]
for tick in range(1, 60 * 40):
    now = regions(whiteness(tick / 60))[0]
    moved = np.abs(now - before) > 0.75
    moved = np.logical_and.reduce([np.roll(moved, -step, 1) for step in range(5)])
    sudden += int((moved & ~np.roll(moved, 1, 1)).sum())
    before = now
print(f"sudden changes a second in 384 px of wall  {sudden / len(FEET) / 40:.1f}")
