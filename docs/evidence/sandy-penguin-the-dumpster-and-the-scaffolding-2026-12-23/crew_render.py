"""Renders the two workers of the dug-up sidewalk, every picture of their rounds, as pictures of their own to lay on the site.

    blender --background --factory-startup --threads 4 --python-exit-code 1 --python crew_render.py -- --out DIR [--site NAME ...]
        [--who digs looks] [--every N | --at N ...] [--card]

`DIR/crew/<site>_<who>_<nn>.png` is what differs from the site with nobody in it, so that laid on the site it gives the whole picture back:
the barricade before him and the trench's edge cover him already. `<...>_shadow.png` is the part of his shadow the site's own does not
hold. The digger's have the earth he moves in them, the loose bank he digs in included (`earth.py`). `DIR/crew/crew.json` has, for each,
the canvas's ground point, as the site's, and the picture that shows in each 50 ms.
"""

import argparse
import json
import math
import sys
from pathlib import Path

import bpy
import numpy as np

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))

import crew  # noqa: E402
import digging  # noqa: E402
import earth  # noqa: E402
import bench  # noqa: E402
from pieces import C, Rendered, S, Scene, save, thing_picture  # noqa: E402

# What of the picture the digger, his shovel and what he throws can be on: (west, low, (wide, high)).
DIGGERS = {"dug_up_across": (-65, 17, (82, 72)), "dug_up_up": (-22, -34, (58, 82))}
LEAST = 0.02  # by how much a pixel has to differ, of 4: less is the render's own noise


def window(name, who, spot):
    """What of the picture he can be on, his shovel with him: (west, low, (wide, high))."""
    x, y, _turned = spot
    return DIGGERS[name] if who == "digs" else (int(x) - 38, math.floor((y - 26.0) * S), (72, 78))


def shade(scenes, frame, scratch):
    """What of the ground the shadows of some scenes' things cover, fine."""
    pressed = Scene()
    for scene in scenes:
        for (_t, _c, _s, kind), (points, faces) in scene.parts.items():
            if kind != "ground" and max(z for _x, _y, z in points) > 0.0:
                pressed.add([(x - bench.FALL * max(z, 0), y - bench.FALL * max(z, 0) / S, 0.0) for x, y, z in points], faces, "ffffff")
    west, low, size = frame
    e = bench.EDGE * bench.FINE
    return bench.Renders(pressed, Scene(), west, low, size, scratch).plain("color")[..., 3][e:-e, e:-e] > 0.5


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(prog="crew_render.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--site", nargs="*", choices=tuple(digging.SITES), default=tuple(digging.SITES))
    parser.add_argument("--who", nargs="*", choices=crew.WORKERS, default=crew.WORKERS)
    parser.add_argument("--every", type=int, default=1, help="every so many of the pictures alone, to look at")
    parser.add_argument("--at", type=int, nargs="*", help="the pictures at these numbers of 50 ms alone, to look at")
    parser.add_argument("--samples", type=int, default=16)
    parser.add_argument("--card", action="store_true")
    options = parser.parse_args(argv)
    Rendered.CARD = options.card
    out = options.out.resolve() / "crew"
    scratch = out / "scratch"
    scratch.mkdir(parents=True, exist_ok=True)
    listed = out / "crew.json"
    table = json.loads(listed.read_text()) if listed.exists() else {}
    for name in options.site:
        spots = digging.SITES[name]
        for who in options.who:
            spot = spots.digs if who == "digs" else spots.looks
            down = digging.DEEP if who == "digs" else 0.0
            frame = window(name, who, spot)
            fallen_frame = (frame[0] - 26, frame[1] - 20, (frame[2][0] + 26, frame[2][1]))
            made, shown = crew.steps(who, name)
            table[f"{name}_{who}"] = {
                "foot": [-frame[0], frame[2][1] + frame[1]], "shadow": [-fallen_frame[0], fallen_frame[2][1] + fallen_frame[1]],
                "pictures": len(made), "shown": shown,
            }  # fmt: skip
            listed.write_text(json.dumps(table) + "\n")
            still = Scene()
            digging.dug_up(still, name)
            empty, _fine, _at, _north = thing_picture(still, scratch, options.samples, frame)
            before = shade([still], fallen_frame, scratch)
            wanted = {shown[n] for n in options.at} if options.at else {*range(0, len(made), options.every)}
            for n, (step, moves) in enumerate(made):
                if n not in wanted:
                    continue
                parts = crew.body(who, step, spot[:2], spot[2], down)
                scene = Scene()
                digging.dug_up(scene, name)
                crew.stand(scene, who, step, parts)
                if moves:
                    earth.lay(scene, spots, moves)
                whole, _fine, _at, _north = thing_picture(scene, scratch, options.samples, frame)
                differs = np.abs(whole * whole[..., 3:] - empty * empty[..., 3:]).sum(axis=2) > LEAST * 4
                save(np.where((differs & (whole[..., 3] > 0))[..., None], whole, 0.0), out / f"{name}_{who}_{n:02d}.png")
                alone = Scene()
                crew.stand(alone, who, step, parts)
                if moves:
                    earth.lay(alone, spots, moves)
                fallen = shade([alone], fallen_frame, scratch) & ~before
                fine = np.ones((*fallen.shape, 4))
                fine[..., 3] = fallen
                save(bench.smaller(fine), out / f"{name}_{who}_{n:02d}_shadow.png")
            print("made", name, who, len(made), "pictures,", len(shown) * 0.05, "s", flush=True)


main()
