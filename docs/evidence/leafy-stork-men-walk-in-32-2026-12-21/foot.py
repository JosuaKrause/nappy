"""Measures, in pictures of the running game, how far the standing foot of one of the three men moves over the ground.

    uv run --with numpy python foot.py --frames DIR --art DIR --feet FILE --man guard --pose hold --way east --pictures 32 \\
      --near 600,380 --out FILE

`--frames` holds what `street_frames.gd` of the crowd's walk kept of a street whose view stands still, `--art` the pictures
that build draws (`art/illustrated`), with `--pictures` to a walk, and `--feet` what `render.py` beside this wrote for him.
`--near` is where on the screen the ground he stands on is in the first picture, within 12 pixels. It finds him as the
crowd's `drift.py` finds a pedestrian, by the legs of the picture that differs least from what is shown, and the model
says where in it the standing foot is. To half a pixel of the game at best: the screen's own pixel.
"""

import argparse
import importlib.util
import itertools
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.dont_write_bytecode = True
CROWD = Path(__file__).resolve().parent.parent / "leafy-stork-crowd-walks-in-32-2026-12-21" / "drift.py"
ANCHOR = {"policeman": (22, 43), "guard": (22, 43), "robber": (23, 43)}
SLANT = 0.7071
WAY = {
    "east": (1, 0),
    "south-east": (SLANT, SLANT),
    "south": (0, 1),
    "south-west": (-SLANT, SLANT),
    "west": (-1, 0),
    "north-west": (-SLANT, -SLANT),
    "north": (0, -1),
    "north-east": (SLANT, -SLANT),
}
# The rows of a picture from here down are the legs and the shoes.
LEGS = 28


def crowds():
    spec = importlib.util.spec_from_file_location("drift", CROWD)
    made = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(made)
    return made


def shapes(folder, pose, way, count, zoom):
    """His legs in each step of the way he goes. A way with no pictures is the eastern one's mirrored, half a cycle on."""
    made = []
    for n in range(count):
        path = folder / f"{pose}_{way}_{n}.png"
        if path.exists():
            picture = Image.open(path).convert("RGBA")
        else:
            east = folder / f"{pose}_{way.replace('west', 'east')}_{(n + count // 2) % count}.png"
            picture = Image.open(east).convert("RGBA").transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        large = picture.resize((picture.width * zoom, picture.height * zoom), Image.Resampling.NEAREST)
        cut = np.asarray(large).astype(np.float32)[LEGS * zoom :]
        made.append((cut[..., :3], cut[..., 3] >= 250))
    return made


def main():
    parser = argparse.ArgumentParser(prog="foot.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--frames", type=Path, required=True, help="the folder street_frames.gd wrote")
    parser.add_argument("--art", type=Path, required=True, help="that build's art/illustrated")
    parser.add_argument("--feet", type=Path, required=True, help="the feet_<man>.json render.py wrote")
    parser.add_argument("--man", choices=list(ANCHOR), required=True, help="which of the three he is")
    parser.add_argument("--pose", choices=["walk", "hold", "creep"], required=True, help="how he walks")
    parser.add_argument("--way", choices=list(WAY), required=True, help="the way he is drawn facing")
    parser.add_argument("--pictures", type=int, required=True, help="how many pictures a walk has there")
    parser.add_argument("--near", required=True, help="x,y on the screen in the picture it begins with")
    parser.add_argument("--from", type=int, default=0, dest="start", help="the picture to begin with (0)")
    parser.add_argument("--to", type=int, help="the last picture (the last there is)")
    parser.add_argument("--out", type=Path, required=True, help="the JSON file to write")
    options = parser.parse_args()
    drift = crowds()
    zoom, anchor, way = drift.ZOOM, ANCHOR[options.man], WAY[options.way]
    count = options.to + 1 if options.to else len(list(options.frames.glob("frame*.png")))
    near = [int(v) for v in options.near.split(",")]
    corner = (near[0] - anchor[0] * zoom, near[1] - (anchor[1] - LEGS) * zoom)
    made = shapes(options.art / options.man, options.pose, options.way, options.pictures, zoom)
    feet = json.loads(options.feet.read_text())[options.pose]["ways"][options.way]
    rows = []
    for n in range(options.start, count):
        reach = 12 if n == options.start else 6
        off, picture, corner = drift.best(made, drift.screen(options.frames, n), corner, reach)
        at = [corner[0] / zoom + anchor[0], corner[1] / zoom + anchor[1] - LEGS]
        row = {"frame": n, "picture": picture, "apart": round(off, 1), "at": at}
        for name, spot in feet[picture * 32 // options.pictures].items():
            row[name] = (at[0] + spot[0]) * way[0] + (at[1] + spot[1]) * way[1]
        rows.append(row)
    standings = []
    for name in "RL":
        for stands, group in itertools.groupby(rows, key=lambda row, name=name: name in row):
            if stands:
                standings.append([(row["frame"], row[name]) for row in group])
    whole = [s for s in standings if s[0][0] > options.start and s[-1][0] < count - 1 and len(s) > 3]
    if not whole:
        raise SystemExit(f"no whole standing of a foot in these pictures ({rows[0]['apart']} to {rows[-1]['apart']} apart)")
    went = np.hypot(rows[-1]["at"][0] - rows[0]["at"][0], rows[-1]["at"][1] - rows[0]["at"][1])
    told = {
        "went, px": round(float(went), 1),
        "the foot strays over, px": [round(max(p for _n, p in s) - min(p for _n, p in s), 2) for s in whole],
        "pictures shown": len({row["picture"] for row in rows}),
        "worst likeness, of 255": max(row["apart"] for row in rows),
    }
    print(json.dumps(told))
    options.out.write_text(json.dumps(told | {"rows": rows}) + "\n")


if __name__ == "__main__":
    main()
