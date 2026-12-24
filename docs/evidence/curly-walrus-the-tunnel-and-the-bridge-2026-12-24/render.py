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
    save(made, out / "mountain.png")
    return {"mountain": {"foot": [320, HIGH], "repeats": 640}}


def tunnel(out, scratch, samples):
    table, by_day = {}, None
    for lit, named in ((False, False), (True, False), (False, True)):
        scene = Scene()
        mountain.mountain(scene, True)
        portal.portal(scene, lit, named)
        size = (-320, -10, (640, HIGH + 10)) if not lit else (-150, -10, (300, 100))
        if named:  # the sign alone, laid over the plain front
            size = (-66, 106, (132, 44))
        made = picture(scene, scratch, samples, size, plants=mountain.growing(scratch, samples, True))
        foot = [-size[0], size[2][1] + size[1]]
        if named:
            plain = by_day[HIGH - 150 : HIGH - 106, 254:386]
            made[np.abs(made[..., :3] - plain[..., :3]).max(axis=2) <= 0.03] = 0.0
            save(made, out / "tunnel_sign.png")
            table["tunnel_sign"] = {"foot": foot}
            continue
        if lit:  # what the burning lanterns alone change, laid over the front at night
            brighter = (made[..., :3] - by_day[-100:, 170:470, :3]).max(axis=2) > 0.05
            made[~brighter] = 0.0
            save(made, out / "tunnel_glow.png")
            table["tunnel_glow"] = {"foot": foot}
            continue
        by_day = made.copy()
        made[portal.opening(made.shape[:2], foot, 0.5) & (made[..., 3] < 0.99)] = 0.0
        cut = foot[1] - SPLIT
        low, over = made.copy(), made.copy()
        low[:cut], over[cut:] = 0.0, 0.0
        beside = np.abs(np.arange(made.shape[1]) + 0.5 - foot[0]) > 150
        low[:cut, beside], over[:cut, beside] = made[:cut, beside], 0.0
        save(low, out / "tunnel_front.png")
        save(over, out / "tunnel_over.png")
        table["tunnel_front"] = table["tunnel_over"] = {"foot": foot}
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
