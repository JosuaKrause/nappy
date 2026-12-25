"""Renders the two ways out of the city and the edge between them, each a picture of its own at the game's size.

Run by Blender, with no window and nothing installed beside it, from the root of the repository:

    blender --background --factory-startup --threads 4 --python-exit-code 1 --python render.py -- --out DIR [--card] [--only NAME ...]

`DIR/NAME.png` is the picture and `DIR/things.json` says where on it the ground point lies: the middle of the road at the map's edge for the
tunnel and the bridge, the map's edge for what repeats along it.
"""

import argparse
import json
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))

import bridge  # noqa: E402
import mountain  # noqa: E402
import portal  # noqa: E402
import shore  # noqa: E402
from edge import Rendered, Scene, picture, save  # noqa: E402

HIGH = 384  # as deep as the land the game paints outside the map
SPLIT = 50  # over this row the portal lies over whatever drives in


def slope(out, scratch, samples):
    scene = Scene()
    mountain.mountain(scene)
    made = picture(scene, scratch, samples, (-320, -1, (640, HIGH + 1)), plants=mountain.growing(scratch, samples))
    # The last row before the sidewalk is the foot of the wall again: the picture is as high as the ground it covers, with no gap.
    made[HIGH - 1] = made[HIGH - 2]
    made[..., 3] = 1.0
    save(made[:HIGH], out / "mountain.png")
    return {"mountain": {"foot": [320, HIGH], "repeats": 640}}


def tunnel(out, scratch, samples):
    table, by_day = {}, None
    for lit in (False, True):
        scene = Scene()
        mountain.mountain(scene, True)
        portal.portal(scene, lit)
        size = (-150, -10, (300, 100)) if lit else (-320, -10, (640, HIGH + 10))
        made = picture(scene, scratch, samples, size, plants=mountain.growing(scratch, samples, True))
        foot = [-size[0], size[2][1] + size[1]]
        if lit:  # what the burning lanterns alone change, laid over the front at night
            brighter = (made[..., :3] - by_day[-100:, 170:470, :3]).max(axis=2) > 0.05
            made[~brighter] = 0.0
            for named, first in (("west", 0), ("east", 200)):
                save(made[:, first : first + 100], out / f"tunnel_glow_{named}.png")
                table[f"tunnel_glow_{named}"] = {"foot": [foot[0] - first, foot[1]]}
            continue
        by_day = made.copy()
        made[portal.opening(made.shape[:2], foot, 0.5) & (made[..., 3] < 0.99)] = 0.0
        cut = foot[1] - SPLIT
        # The front stands among the walkers in three pieces round the one over them, so that no picture holds a hole.
        for named, rows, columns in (("west", slice(None), slice(0, 170)), ("east", slice(None), slice(470, 640)), ("feet", slice(cut, None), slice(170, 470)), ("over", slice(0, cut), slice(170, 470))):
            save(made[rows, columns], out / f"tunnel_{named}.png")
            table[f"tunnel_{named}"] = {"foot": [foot[0] - columns.start, foot[1] - (rows.start or 0)]}
    scene = Scene()
    portal.inside(scene)
    size = (-84, 0, (168, 92))
    made = picture(scene, scratch, samples, size)
    save(made, out / "tunnel_inside.png")
    see = portal.opening((92, 168), (84, 92), 1.0)
    for burning, after in ((True, ""), (False, "_off")):  # without power neither the lamps nor their light on the road
        shade = portal.dark((92, 168), (84, 92), burning)
        shade[~see] = 0.0
        save(shade, out / f"tunnel_dark{after}.png")
        scene = Scene()
        portal.lamps(scene, burning)
        made = picture(scene, scratch, samples, size)
        made[~see] = 0.0
        save(made, out / f"tunnel_lamps{after}.png")
        table[f"tunnel_dark{after}"] = table[f"tunnel_lamps{after}"] = {"foot": [84, 92]}
    table["tunnel_inside"] = {"foot": [84, 92]}
    return table


MAKES = {"mountain": slope, "tunnel": tunnel, "bridge": bridge.render, "shore": shore.render}


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(prog="render.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder everything goes to")
    parser.add_argument("--only", nargs="*", choices=sorted(MAKES), help="these alone")
    parser.add_argument("--samples", type=int, default=16, help="rays of light to a fine pixel")
    parser.add_argument("--card", action="store_true", help="render on the graphics card, through CUDA")
    options = parser.parse_args(argv)
    Rendered.CARD = options.card
    out = options.out.resolve()
    (out / "scratch").mkdir(parents=True, exist_ok=True)
    listed = out / "things.json"
    for name, make in MAKES.items():
        if options.only and name not in options.only:
            continue
        table = make(out, out / "scratch", options.samples)
        whole = json.loads(listed.read_text()) if listed.exists() else {}
        listed.write_text(json.dumps(whole | table, indent=1) + "\n")
        print("made", name, flush=True)


if __name__ == "__main__":
    main()
