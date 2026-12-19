"""Renders what stands at the curb, each thing a picture of its own, and the shadow of each.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --threads 8 --python-exit-code 1 --python render.py -- \
        --evidence DIR --out DIR [--only NAME ...] [--samples N] [--card]

`--evidence` is a copy of `docs/evidence` with the folders the README names: the camera, the light, the lines and the
shadows are those of `sandy-penguin-the-streets-furniture-2026-12-19`, changed in nothing. For each thing `--out` gets
NAME.png at the game's size. `parts.json` there has where the middle of its foot is on its picture; the ground its foot
covers and the ground under all of it lower than her head, as west, north, east and south in pixels of the picture from
the middle of its foot; its height in units of 4 cm and in pixels of the picture; and its shadow as outlines and gaps.
"""

import argparse
import json
import sys
from pathlib import Path

sys.dont_write_bytecode = True
FOLDER = Path(__file__).resolve().parent
HER_HEAD = 44.0  # she is 1.75 m tall


def ground_under(points, below, tilt):
    low = [(x, y) for x, y, z in points if -0.5 <= z < below]
    xs, ys = zip(*low, strict=True)
    return [round(v, 1) for v in (min(xs), -max(ys) * tilt, max(xs), -min(ys) * tilt)]


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="render.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--evidence", type=Path, required=True, help="the copy of docs/evidence")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--only", nargs="*", help="these things alone")
    parser.add_argument("--samples", type=int, default=24, help="rays of light to a fine pixel (24)")
    parser.add_argument("--card", action="store_true", help="render on the graphics card, through CUDA")
    options = parser.parse_args(argv)
    sys.path[:0] = [str(FOLDER), str(options.evidence.resolve() / "sandy-penguin-the-streets-furniture-2026-12-19")]
    import stand
    from curbside import THINGS

    stand.Rendered.CARD = options.card
    unknown = set(options.only or ()) - set(THINGS)
    if unknown:
        parser.error(f"no such thing: {', '.join(sorted(unknown))}")
    options.out.mkdir(parents=True, exist_ok=True)
    listed = options.out / "parts.json"
    table = json.loads(listed.read_text()) if listed.exists() else {}
    for name in options.only or THINGS:
        scene = stand.Scene()
        THINGS[name](scene)
        small, _fine, at, _northing = stand.thing_picture(scene, options.out, options.samples)
        points = [p for (*_, kind), (spots, _faces) in scene.parts.items() if kind != "ground" for p in spots]
        high = max(z for _x, _y, z in points)
        table[name] = {
            "foot": at,
            "covers": ground_under(points, 3.0, stand.S),
            "under": ground_under(points, HER_HEAD, stand.S),
            "units high": round(high, 1),
            "high": round(high * stand.C, 1),
            "shadow": stand.shadow(scene, options.out),
        }
        stand.save(small, options.out / f"{name}.png")
        print("made", name, small.shape[1], small.shape[0], flush=True)
    ordered = {name: table[name] for name in THINGS if name in table}
    listed.write_text(json.dumps(ordered, separators=(",", ":")).replace('},"', '},\n"') + "\n")


if __name__ == "__main__":
    main()
