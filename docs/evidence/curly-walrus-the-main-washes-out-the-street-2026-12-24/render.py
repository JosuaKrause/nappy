"""Renders the washed-out street with its burst main.

Run by Blender, with no window and nothing installed beside it, from the root of the repository:

    blender --background --factory-startup --threads 4 --python-exit-code 1 --python render.py -- --out DIR [--only NAME ...] [--at K ...]

`DIR/NAME.png` is everything that stands still, `DIR/NAME_KK.png` the whole with the water at picture KK of the loop, both on one canvas at
the game's size, and `DIR/things.json` says where on it the middle of the street lies.
"""

import argparse
import json
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import pieces  # noqa: E402, F401  (sets where the others are found)
import bench  # noqa: E402
import spill  # noqa: E402
import washout  # noqa: E402
from pieces import S, Rendered, Scene, save, thing_picture  # noqa: E402


def damp(picture, hole, foot):
    """The wet ground round the hole, laid under what is there: a dark film on the street's own picture."""
    rows, columns = np.mgrid[0 : picture.shape[0], 0 : picture.shape[1]]
    t, s = hole.back(columns + 0.5 - foot[0], (foot[1] - rows - 0.5) / S)
    way = np.arctan2(s, t)
    off = np.hypot(t, s) - hole.rim(way)
    film = np.where((off > -1) & (off < 15.0 + 9.0 * hole.rough(way, 13, 91) + 4.0 * washout.noise(t / 6.0, s / 6.0, 92)), 0.34, 0.0)
    alpha = picture[..., 3]
    whole = alpha + film * (1 - alpha)
    out, shown = picture.copy(), whole > 0
    mixed = picture[..., :3] * alpha[..., None] + np.array([0.13, 0.10, 0.10]) * (film * (1 - alpha))[..., None]
    out[shown, :3] = mixed[shown] / whole[shown][:, None]
    out[..., 3] = whole
    return out


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(prog="render.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder everything goes to")
    parser.add_argument("--only", nargs="*", help="these pictures alone")
    parser.add_argument("--at", nargs="*", type=int, help="of the loop these pictures alone; none of them renders the still alone")
    parser.add_argument("--rows", nargs="*", type=int, default=[0, 1], help="the rows of barricades: 0, 1 or both")
    parser.add_argument("--samples", type=int, default=16, help="rays of light to a fine pixel")
    parser.add_argument("--card", action="store_true", help="render on the graphics card, through CUDA")
    options = parser.parse_args(argv)
    unknown = set(options.only or ()) - set(washout.THINGS)
    if unknown:
        parser.error(f"no such thing: {', '.join(sorted(unknown))}")
    Rendered.CARD = options.card
    out = options.out.resolve()
    (out / "scratch").mkdir(parents=True, exist_ok=True)
    listed = out / "things.json"
    table = json.loads(listed.read_text()) if listed.exists() else {}
    for name, hole in washout.THINGS.items():
        if options.only and name not in options.only:
            continue
        dry = Scene()
        washout.still(dry, hole)
        west, east, low, high = bench.bounds(dry)
        canvas = (int(west) - 3, int(low) - 3, (int(east) + 6 - int(west), int(high) + 6 - int(low)))
        for k in [None, *(range(spill.PICTURES) if options.at is None else options.at)]:
            scene = Scene()
            washout.still(scene, hole, options.rows)
            if k is not None:
                spill.water(scene, hole, k / spill.PICTURES)
            small, _fine, at, _north = thing_picture(scene, out / "scratch", options.samples, canvas)
            save(damp(small, hole, at), out / (f"{name}.png" if k is None else f"{name}_{k:02d}.png"))
            print("made", name, k, flush=True)
        table[name] = {"foot": [int(v) for v in at], "size": list(canvas[2])}
        listed.write_text(json.dumps(table, indent=1) + "\n")


if __name__ == "__main__":
    main()
