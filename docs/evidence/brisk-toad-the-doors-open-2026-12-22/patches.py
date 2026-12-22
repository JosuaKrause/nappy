"""Cuts out of the pictures of `doors.py` what a door on its way changes, and counts what that costs.

    uv run python patches.py --renders DIR --out DIR

`--renders` holds one folder a vehicle, each what `doors.py` wrote there, and `fire_truck_manned` with two men in front.
A patch is laid over the finished picture of the shut vehicle, wheels and all, and gives the vehicle with its door open or on its
way, so the game holds the vehicle once and beside it only the doors. Every door has one canvas for all its pictures, as large as
the door: a few pixels that changed apart from it are the noise of two renders and are left out.
`fire_truck_manned` gets `fire_truck_<heading>_seated.png`, who sits in front as one sees them through the glass of the shut truck
that is empty, and the front doors that differ with somebody behind them, each laid over that. A door that is not there is the
one in `fire_truck`.

`doors.json` says for each heading and door where the patch's upper left corner is from that of the shut vehicle's
picture, and how wide and high it is, and `counted.json` the pictures, their area, and how far a patched vehicle is from the one rendered whole.
"""

import argparse
import json
from pathlib import Path

import numpy as np
from PIL import Image

NOTICED = 1.5  # in 255ths: less is the rounding of two renders
STRAY, APART = 24, 2  # fewer pixels than these, with more than so many between them and the rest, are no part of a door


def opened(path: Path) -> np.ndarray:
    with Image.open(path) as picture:
        return np.asarray(picture.convert("RGBA"), dtype=np.float64)


def bare(picture: np.ndarray) -> np.ndarray:
    """The picture as light and cover, which is what can be compared where a pixel is half empty."""
    alpha = picture[..., 3:] / 255.0
    return np.dstack([picture[..., :3] * alpha, picture[..., 3:]])


def over(low: np.ndarray, high: np.ndarray) -> np.ndarray:
    """One picture laid over another, both bare."""
    return high + low * (1.0 - high[..., 3:] / 255.0)


def patch(shut: np.ndarray, on_its_way: np.ndarray) -> tuple[np.ndarray, int]:
    """What laid over the shut vehicle, which is given bare, gives the other picture, and in how many pixels nothing can: those of which less
    is covered than before."""
    a, b = shut, bare(on_its_way)
    changed = np.abs(a - b).max(axis=2) > NOTICED
    before, after = a[..., 3] / 255.0, b[..., 3] / 255.0
    share = np.where(before < 1.0, (after - before) / np.maximum(1e-9, 1.0 - before), 1.0)
    share = np.where(after > 0.999, 1.0, np.clip(share, 0.0, 1.0)) * changed
    light = b[..., :3] - a[..., :3] * (1.0 - share[..., None])
    color = np.where(share[..., None] > 0.0, light / np.maximum(1e-9, share[..., None]), 0.0)
    made = np.dstack([np.clip(color, 0, 255), share * 255.0]).round()
    return made, int((changed & (after < before - 0.01)).sum())


def parts(way: str, sides: list[str], door: str, width: int) -> list[tuple[str, slice]]:
    """Which door each part of a picture shows, when the doors of both sides were open in one render."""
    if len(sides) == 1:
        return [(f"{sides[0]}_{door}", slice(0, width))]
    middle, right = (
        width // 2,
        "left" if way == "south" else "right",
    )  # heading down the picture its left side is on the right
    return [(f"{side}_{door}", slice(middle, width) if side == right else slice(0, middle)) for side in sides]


def without_strays(pictures: dict[int, np.ndarray]) -> int:
    """Clears what lies apart from the door in all its pictures together, and says how many pixels that was."""
    left = np.max([picture[..., 3] for picture in pictures.values()], axis=0) > 0.0
    strays = np.zeros_like(left)
    while left.any():
        piece = np.zeros_like(left)
        piece[tuple(np.argwhere(left)[0])] = True
        size = 0
        while piece.sum() > size:
            size = int(piece.sum())
            reached = np.pad(piece, APART + 1)
            steps = range(-APART - 1, APART + 2)
            wide = np.any([np.roll(reached, (y, x), (0, 1)) for y in steps for x in steps], axis=0)
            piece = wide[APART + 1 : -APART - 1, APART + 1 : -APART - 1] & left
        if size < STRAY:
            strays |= piece
        left &= ~piece
    for picture in pictures.values():
        picture[strays] = 0.0
    return int(strays.sum())


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--renders", type=Path, required=True, help="the folder of the folders doors.py wrote")
    parser.add_argument("--out", type=Path, required=True, help="the folder the patches go to")
    options = parser.parse_args()
    places: dict[str, dict[str, dict[str, list[int]]]] = {}
    counted: dict[str, dict[str, float]] = {}
    alone: dict[tuple[str, str], dict[int, np.ndarray]] = {}
    for folder in sorted(path for path in options.renders.iterdir() if (path / "whole.json").exists()):
        called = folder.name
        vehicle = called.removesuffix("_manned")
        told = json.loads((folder / "whole.json").read_text(encoding="utf-8"))
        found: dict[tuple[str, str], dict[int, np.ndarray]] = {}
        wanted: dict[tuple[str, str], dict[int, tuple[slice, np.ndarray]]] = {}
        lost, strays, worst = 0, 0, 0.0
        manned = called != vehicle
        empty = options.renders / vehicle
        below = {way: bare(opened(empty / f"{vehicle}_{way}.png")) for way in told}
        if manned:
            for way, shut in below.items():
                seated, less = patch(shut, opened(folder / f"{vehicle}_{way}.png"))
                lost += less
                found[(way, "seated")] = {0: seated}
                below[way] = over(shut, bare(seated))
        for path in sorted(folder.glob(f"{vehicle}_*_*_*_[0-9].png")):
            way, sides, door, step = path.stem.removeprefix(f"{vehicle}_").split("_")
            on_its_way = opened(path)
            made, less = patch(below[way], on_its_way)
            lost += less
            for which, columns in parts(way, sides.split("-"), door, made.shape[1]):
                only = np.zeros_like(made)
                only[:, columns] = made[:, columns]
                found.setdefault((way, which), {})[int(step)] = only
                wanted.setdefault((way, which), {})[int(step)] = columns, bare(on_its_way)[:, columns]
        for key, pictures in list(found.items()):
            if key[1] == "seated":
                continue
            strays += without_strays(pictures)
            for step, picture in pictures.items():
                columns, wants = wanted[key][step]
                worst = max(worst, float(np.abs(over(below[key[0]], bare(picture))[:, columns] - wants).max()))
            if manned and all(np.array_equal(picture, alone[key][step]) for step, picture in pictures.items()):
                del found[key]
        alone = found
        area = held = 0
        (options.out / called).mkdir(parents=True, exist_ok=True)
        for (way, door), pictures in found.items():
            if max(picture[..., 3].max() for picture in pictures.values()) == 0.0:
                continue  # nobody is seen in this heading
            any_of = np.max([picture[..., 3] for picture in pictures.values()], axis=0) > 0.0
            rows, columns = np.flatnonzero(any_of.any(axis=1)), np.flatnonzero(any_of.any(axis=0))
            y0, y1, x0, x1 = int(rows[0]), int(rows[-1]) + 1, int(columns[0]), int(columns[-1]) + 1
            placed = [x0 - told[way]["off"][0], y0, x1 - x0, y1 - y0]
            places.setdefault(called, {}).setdefault(way, {})[door] = placed
            for step, picture in pictures.items():
                name = options.out / called / f"{vehicle}_{way}_{door}{f'_{step}' if step else ''}.png"
                Image.fromarray(picture[y0:y1, x0:x1].astype(np.uint8), "RGBA").save(name, optimize=True)
                area += (x1 - x0 + 2) * (y1 - y0 + 2)
                held += 1
        bytes_ = sum(path.stat().st_size for path in (options.out / called).glob("*.png"))
        counted[called] = {
            "pictures": held,
            "pixels with a border of one": area,
            "KiB in memory": round(area * 4 / 1024, 1),
            "KiB on disk": round(bytes_ / 1024, 1),
            "pixels no patch can give": lost,
            "pixels left out as strays": strays,
            "furthest from the whole render, of 255": round(worst, 1),
        }
        print(called, counted[called])
    for name, data in (("doors.json", places), ("counted.json", counted)):
        (options.out / name).write_text(json.dumps(data, indent=1) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
