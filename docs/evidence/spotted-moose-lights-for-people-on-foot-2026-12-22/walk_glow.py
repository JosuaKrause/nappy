"""The lit glass of each light for people on foot, with the light round it, as a picture of its own.

It is cut the way the flashing lamps of the police car and the fire truck are (lilac-lemur's `cut_lamps.py`): the
pixels in which a lit picture differs from the dark one of the same way are the glass, kept as they are, and round
the brightest of them lie two flat steps of the glass's own color, one pixel out and two pixels out. The canvas is
the light's own, so the picture lies over the post with no offset. Run from the repository's root:

    uv run --with numpy==2.3.5 python \
        docs/evidence/spotted-moose-lights-for-people-on-foot-2026-12-22/walk_glow.py
"""

from pathlib import Path

import numpy as np
from PIL import Image

FOLDER = Path("art/illustrated/street-fixtures")
# How far a color has to move to count as the lamp's and not as a renderer's noise, and how far some pixel beside it.
NOISE, SURE = 10.0, 60.0
# The light round the glass: how far each step reaches, in pixels of the game, and how much it covers.
GLOW = ((1.0, 0.5), (2.0, 0.2))


def near(mask, reach):
    """The pixels within `reach` of one of `mask`."""
    rows, columns = np.nonzero(mask)
    y, x = np.mgrid[: mask.shape[0], : mask.shape[1]]
    gap = np.min((y[..., None] - rows) ** 2 + (x[..., None] - columns) ** 2, axis=-1)
    return gap <= reach**2 + 0.01


def lamp(dark, lit):
    """One lit lamp's picture."""
    off, on = (np.asarray(p.convert("RGBA"), float) for p in (dark, lit))
    moved = np.abs(on[..., :3] * on[..., 3:] - off[..., :3] * off[..., 3:]).max(axis=-1) / 255.0
    moved = np.maximum(moved, np.abs(on[..., 3] - off[..., 3]))
    core = moved > SURE
    glass = (moved > NOISE) & near(core, 1.5)
    # The light has the color of the glass: the shining pixels without the pale ones of the figure.
    bright = on[core][:, :3]
    colour = bright[np.argsort(np.ptp(bright, axis=1))[-max(1, len(bright) // 3) :]].mean(axis=0)
    out = np.zeros_like(on)
    for reach, share in reversed(GLOW):
        out[near(core, reach)] = (*colour, 255.0 * share)
    out[glass] = on[glass]
    rows, columns = np.nonzero(core)
    margin = int(GLOW[-1][0])
    high, wide = core.shape
    if min(rows.min(), columns.min()) < margin or rows.max() >= high - margin or columns.max() >= wide - margin:
        raise SystemExit("the glass is too near the edge of the canvas, so the light round it would be cut off")
    return Image.fromarray(out.round().astype(np.uint8), "RGBA")


def main():
    for way in ("south", "east", "west"):
        dark = Image.open(FOLDER / f"walk_{way}_dark.png")
        for figure in ("stop", "walk"):
            made = lamp(dark, Image.open(FOLDER / f"walk_{way}_{figure}.png"))
            made.save(FOLDER / f"walk_{way}_{figure}_glow.png", optimize=True)
            print(way, figure, made.size, made.getbbox())


if __name__ == "__main__":
    main()
