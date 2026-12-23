"""Cuts the pictures of the shining lamps out of a vehicle rendered with them dark and with each of them on.

    uv run python cut_lamps.py --renders DIR --vehicle police_car --out DIR [--size 1.9]

`DIR/dark/<vehicle>_<direction>_body.png` and `DIR/<state>/...` are the renders. A state's picture holds the pixels in
which its render differs from the dark one, and round them two flat steps of the lamp's own light. It is
`<vehicle>_<direction>_<state>.png`, on a canvas `GROW` wider than the body's on either side and as much higher,
with the same middle and the same bottom row, so it is laid where the body is laid. A state of which a direction shows
next to nothing (`LEAST`) has no picture there. `cut.json` says what was cut.

Where a state's folder has a `lamps.json`, several lamps shine in its renders: for each direction it has their names and
where their middles are, and a pixel is the nearest one's. So no two that stand next to each other shine in one render.
"""

import argparse
import json
from pathlib import Path

import numpy as np
from PIL import Image

# How far a color has to move to count as the lamp's and not as a renderer's noise, and how far some pixel beside it.
NOISE, SURE = 10.0, 60.0
GROW = 4
# The light round a lamp: how far each step reaches at the size in the game today, and how much it covers.
GLOW = ((1.0, 0.7), (2.0, 0.3))
LEAST = 1.0  # pixels of a lamp


def near(mask, reach):
    """The pixels within `reach` of one of `mask`."""
    rows, columns = np.nonzero(mask)
    y, x = np.mgrid[: mask.shape[0], : mask.shape[1]]
    if not len(rows):
        return np.zeros_like(mask)
    gap = np.min((y[..., None] - rows) ** 2 + (x[..., None] - columns) ** 2, axis=-1)
    return gap <= reach**2 + 0.01


def nearest(shape, middles, name):
    """The pixels that are nearer to a middle of the lamp `name` than to any other lamp's."""
    y, x = np.mgrid[: shape[0], : shape[1]]
    gaps = {
        one: np.min([(x + 0.5 - GROW - across) ** 2 + (y + 0.5 - GROW - down) ** 2 for across, down in spots], axis=0)
        for one, spots in middles.items()
    }
    return gaps[name] <= np.min(list(gaps.values()), axis=0)


def lamp(dark, lit, size, middles=None, name=None):
    """One lamp's picture, or None where it does not show: of the only one that shines, or of `name` of `middles`."""
    off, on = (np.pad(np.asarray(p, float), ((GROW, 0), (GROW, GROW), (0, 0))) for p in (dark, lit))
    moved = np.abs(on[..., :3] * on[..., 3:] - off[..., :3] * off[..., 3:]).max(axis=-1) / 255.0
    moved = np.maximum(moved, np.abs(on[..., 3] - off[..., 3]))
    if middles:
        moved = np.where(nearest(moved.shape, middles, name), moved, 0.0)
    core = moved > SURE
    glass = (moved > NOISE) & near(core, 1.5)
    if (moved / 255.0)[glass].sum() < LEAST * size**2 * 0.5:
        return None
    # The light has the color of the glass: the shining pixels without the white of the middle.
    bright = on[core][:, :3]
    colour = bright[np.argsort(np.ptp(bright, axis=1))[-max(1, len(bright) // 3) :]].mean(axis=0)
    out = np.zeros_like(on)
    for reach, share in reversed(GLOW):
        out[near(core, reach * size)] = (*colour, 255.0 * share)
    out[glass] = on[glass]
    return Image.fromarray(out.round().astype(np.uint8), "RGBA")


def main():
    parser = argparse.ArgumentParser(prog="cut_lamps.py", description=__doc__)
    parser.formatter_class = argparse.RawDescriptionHelpFormatter
    parser.add_argument("--renders", type=Path, required=True, help="the folder with a folder for each state")
    parser.add_argument("--vehicle", required=True, help="the name the renders begin with")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--size", type=float, default=1.0, help="how much larger the light round a lamp reaches (1)")
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    cut = {}
    for path in sorted((options.renders / "dark").glob(f"{options.vehicle}_*_body.png")):
        way = path.stem.removeprefix(f"{options.vehicle}_").removesuffix("_body")
        dark = Image.open(path).convert("RGBA")
        for folder in sorted(options.renders.iterdir()):
            if folder.name == "dark" or not (folder / path.name).exists():
                continue
            lit, several = Image.open(folder / path.name).convert("RGBA"), folder / "lamps.json"
            middles = json.loads(several.read_text(encoding="utf-8"))[way] if several.exists() else None
            for name in middles or [folder.name]:
                made = lamp(dark, lit, options.size, middles, name)
                if made is None:
                    continue
                made.save(options.out / f"{options.vehicle}_{way}_{name}.png")
                left, top, right, bottom = made.getbbox()
                cut.setdefault(way, {})[name] = [right - left, bottom - top]
    (options.out / "cut.json").write_text(json.dumps(cut, indent=1) + "\n", encoding="utf-8")
    boxes = [box for states in cut.values() for box in states.values()]
    print(f"{len(boxes)} pictures, {sum(w * h for w, h in boxes) * 4 / 1024:.1f} KiB on a page")


main()
