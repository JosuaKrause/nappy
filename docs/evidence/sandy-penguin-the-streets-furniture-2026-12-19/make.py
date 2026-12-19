"""Renders what stands on the streets and in the parks, each thing a picture of its own, and the shadow of each.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --threads 8 --python-exit-code 1 --python make.py -- \
        --out DIR [--only NAME ...] [--samples N] [--card]

For each thing DIR gets NAME.png at the game's size. `parts.json` in DIR has where the middle of its foot is on its
picture, the ground its foot covers, its height, and its shadow: the outlines round it and the gaps in them, in pixels
from the middle of its foot.
"""

import argparse
import importlib
import json
import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))

import stand  # noqa: E402
from stand import C, S, Scene, save, smaller  # noqa: E402

FOLDER = Path(__file__).resolve().parent
KINDS = [importlib.import_module(n) for n in ("trees", "lights", "square", "garden") if (FOLDER / f"{n}.py").exists()]


def solid(scene):
    return [p for (_t, _c, _s, kind), (points, _f) in scene.parts.items() if kind != "ground" for p in points]


def foot(scene):
    """The ground a thing's foot covers, in pixels of the picture: what of it is lower than 3 units."""
    low = [(x, y) for x, y, z in solid(scene) if -0.5 <= z < 3.0]
    if not low:
        return None
    xs, ys = zip(*low, strict=True)
    return [round(v, 1) for v in (min(xs), -max(ys) * S, max(xs), -min(ys) * S)]


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--only", nargs="*", help="these things alone")
    parser.add_argument("--samples", type=int, default=24, help="rays of light to a fine pixel")
    parser.add_argument("--card", action="store_true", help="render on the graphics card, through CUDA")
    options = parser.parse_args(argv)
    stand.Rendered.CARD = options.card
    standing, level, runs, cuts = {}, {}, {}, {}
    for one in KINDS:
        standing |= one.THINGS
        level |= getattr(one, "FLAT", {})
        runs |= getattr(one, "RUNS", {})
        cuts |= getattr(one, "CUTS", {})
    names = [*standing, *level]
    unknown = set(options.only or ()) - set(names)
    if unknown:
        parser.error(f"no such thing: {', '.join(sorted(unknown))}")
    options.out.mkdir(parents=True, exist_ok=True)
    listed = options.out / "parts.json"
    table = json.loads(listed.read_text()) if listed.exists() else {}
    for name in names:
        if options.only and name not in options.only:
            continue
        scene = Scene()
        size = (standing.get(name) or level[name])(scene)
        small, fine, at, northing = stand.thing_picture(scene, options.out, options.samples, size)
        if name in cuts:  # a piece of a hedge, what lies beyond its tile cut away
            south, north, half = cuts[name]
            fine[((northing < -half) & south) | ((northing > half) & north)] = 0.0
            small = smaller(fine)
        table[name] = {"foot": at}
        if name in standing:
            if name in runs:
                scene = Scene()
                runs[name](scene)
            high = max(z for _x, _y, z in solid(scene))
            table[name] |= {
                "covers": foot(scene),
                "high": round(high * C, 1),
                "shadow": stand.shadow(scene, options.out),
            }
        save(small, options.out / f"{name}.png")
        print("made", name, small.shape[1], small.shape[0], flush=True)
    ordered = {name: table[name] for name in names if name in table}
    listed.write_text(json.dumps(ordered, separators=(",", ":")).replace('},"', '},\n"') + "\n")


if __name__ == "__main__":
    main()
