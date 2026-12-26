"""Cuts each picture of a fall into the two the game lays over each other, so that one pair serves every color of brick.

`make.py` renders a picture on a light wall (brick 6 of `fall.WALLS`) and on a dark one (brick 7). Each pixel's color is a part that follows
the wall and a part that does not: `color = rest + bricks * wall`, two equations for two unknowns in each of red, green and blue. `NAME_bricks.png`
is laid first, times the wall's color (`Palette.building_wall()`), and `NAME_rest.png` over it.

    uv run --with numpy --with pillow python layers.py --renders DIR --out art/illustrated/house-falls [--compare DIR2]

`DIR` is what `make.py --out` wrote; `--compare` names a folder with renders on a house's own color and prints how far, in steps of 255, the
two layers laid over each other are from them. It writes `falls.json` beside the renders, where each picture's own point lies.
"""

import argparse
import json
import shutil
from pathlib import Path

import numpy as np
from PIL import Image

WALLS = ("b08a5c", "a3746a", "83715f", "9a7a50", "9a6a55", "937c68", "c0a080", "604838")
LIGHT, DARK = 6, 7


def wall(number):
    return np.array([int(WALLS[number][n : n + 2], 16) for n in (0, 2, 4)]) / 255.0


def read(path):
    return np.asarray(Image.open(path).convert("RGBA")).astype(float) / 255.0


def cut(light, dark):
    """The two layers, each with an alpha of its own, of a picture on the light wall and on the dark one."""
    alpha = light[..., 3]
    bricks = np.clip((light[..., :3] - dark[..., :3]) / (wall(LIGHT) - wall(DARK)), 0.0, None)
    rest = np.clip(light[..., :3] - bricks * wall(LIGHT), 0.0, 1.0)
    least, most = rest.max(-1), 1.0 - bricks.max(-1)  # how much of the pixel the upper layer may cover
    cover = np.clip(np.where(most >= least, least, (least + np.maximum(most, 0.0)) / 2), 0.0, 1.0)
    cover = np.where(bricks.max(-1) < 0.02, 1.0, cover)
    under = np.clip(bricks / np.maximum(1.0 - cover, 1e-6)[..., None], 0.0, 1.0)
    over = np.clip(rest / np.maximum(cover, 1e-6)[..., None], 0.0, 1.0)
    # An edge of the picture is seen through in part: the lower layer has what alpha the upper one leaves it.
    upper = cover * alpha
    lower = np.where(cover >= 1.0, 0.0, (alpha - upper) / np.maximum(1.0 - upper, 1e-6))
    under[lower < 1 / 255] = 0.0
    over[upper < 1 / 255] = 0.0
    return np.dstack([under, lower]), np.dstack([over, upper])


def laid(lower, upper, number):
    """What the game shows: the lower layer times the wall's color, the upper one over it, on no ground."""
    a = upper[..., 3] + lower[..., 3] * (1 - upper[..., 3])
    color = upper[..., :3] * upper[..., 3:] + lower[..., :3] * wall(number) * (lower[..., 3] * (1 - upper[..., 3]))[..., None]
    return np.dstack([color / np.maximum(a, 1e-6)[..., None], a])


def save(picture, path):
    Image.fromarray(np.rint(picture * 255).astype(np.uint8), "RGBA").save(path, optimize=True)


def main():
    parser = argparse.ArgumentParser(prog="layers.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--renders", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--compare", type=Path)
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    table = json.loads((options.renders / "things.json").read_text())
    known = json.loads((options.compare / "things.json").read_text()) if options.compare else {}
    points = {}
    for name in sorted(table):
        tail = "_torn" if name.endswith("_torn") else ""
        base = name.removesuffix("_torn")
        if not base.endswith(f"_{LIGHT}"):
            continue
        base = base.removesuffix(f"_{LIGHT}")
        dark = f"{base}_{DARK}{tail}"
        if dark not in table or table[dark] != table[name]:
            print("NO PAIR", name, table.get(dark), table[name])
            continue
        lower, upper = cut(read(options.renders / f"{name}.png"), read(options.renders / f"{dark}.png"))
        save(lower, options.out / f"{base}{tail}_bricks.png")
        save(upper, options.out / f"{base}{tail}_rest.png")
        points[base + tail] = table[name] | {"size": [lower.shape[1], lower.shape[0]]}
        if "shadow" in table[name]:
            save(read(options.renders / f"{name}_shadow.png"), options.out / f"{base}_shadow.png")
        for number in range(6):
            own = f"{base}_{number}{tail}"
            if own in known:
                real, shown = read(options.compare / f"{own}.png"), laid(lower, upper, number)
                if real.shape != shown.shape:
                    print("SIZE", own, real.shape, shown.shape)
                    continue
                far = (np.abs(real[..., :3] - shown[..., :3]) * 255)[real[..., 3] > 0.5]
                print(f"{own}: on average {far.mean():.2f} of 255 from its own render, 99 in 100 within {np.percentile(far, 99):.1f}")
    # What stands for the row in a badge: a whole heap in one house's color, at half its size.
    whole = laid(*(read(options.out / f"heap_front_west_{layer}.png") for layer in ("bricks", "rest")), 1)
    icon = Image.fromarray(np.rint(whole * 255).astype(np.uint8), "RGBA")
    icon.resize((icon.width // 2, icon.height // 2), Image.Resampling.BOX).save(options.out / "icon.png", optimize=True)
    for which in "abc":
        shutil.copy(Path(__file__).parent / "pictures" / f"window_{which}.png", options.out)
    (options.renders / "falls.json").write_text(json.dumps(points, indent=1) + "\n")


if __name__ == "__main__":
    main()
