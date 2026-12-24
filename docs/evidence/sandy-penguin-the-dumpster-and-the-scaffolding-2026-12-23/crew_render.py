"""Renders the two workers of the dug-up sidewalk, every picture of their rounds, as pictures of their own to lay on the site.

    blender --background --factory-startup --threads 4 --python-exit-code 1 --python crew_render.py -- --out DIR [--site NAME ...]
        [--who digs looks] [--every N] [--card]

`DIR/crew/<site>_<who>_<nn>.png` is what differs from the site with nobody in it, so that laid on the site it gives the whole picture back:
the barricade before him and the trench's edge cover him already. `<...>_shadow.png` is the part of his shadow the site's own does not
hold. On the lower sidewalk of a street running across the two stand as on the upper one, so their pictures there are those, less what
the lower site has before them (`digging.before_the_two()`), and are made after them. `DIR/crew/crew.json` has, for each, the canvas's ground point, as the site's, and the picture that shows in each 50 ms.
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
import bench  # noqa: E402
from pieces import C, Rendered, S, Scene, save, thing_picture  # noqa: E402

LIKE = {"dug_up_across_lower": "dug_up_across_upper"}
LEAST = 0.02  # by how much a pixel has to differ, of 4: less is the render's own noise


def window(spot, down):
    """What of the picture he can be on, his shovel with him: (west, low, (wide, high))."""
    x, y, _turned = spot
    low = math.floor((y - 26.0) * S - down * C)
    return int(x) - 38, low, (72, 78)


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


def read(path):
    """A picture as `save()` takes it, from its upper row down."""
    picture = bpy.data.images.load(str(path))
    wide, high = picture.size
    pixels = np.array(picture.pixels[:]).reshape(high, wide, 4)[::-1]
    bpy.data.images.remove(picture)
    return pixels


def as_on(name, other, who, frame, fallen_frame, count, out, options):
    """His pictures on one site from those on another where he stands at the same place."""
    front, still = Scene(), Scene()
    digging.before_the_two(front, name)
    digging.dug_up(still, name)
    before, _fine, _at, _north = thing_picture(front, out / "scratch", options.samples, frame)
    fine = np.ones((*(kept := shade([still], fallen_frame, out / "scratch")).shape, 4))
    fine[..., 3] = kept
    dark = bench.smaller(fine)[..., 3]
    for n in range(count):
        for end, hidden in (("", before[..., 3]), ("_shadow", dark)):
            path = out / f"{other}_{who}_{n:02d}{end}.png"
            if path.exists():
                pixels = read(path)
                pixels[..., 3] *= 1.0 - hidden
                save(pixels, out / f"{name}_{who}_{n:02d}{end}.png")


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(prog="crew_render.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--site", nargs="*", choices=tuple(digging.SITES), default=tuple(digging.SITES))
    parser.add_argument("--who", nargs="*", choices=tuple(crew.WORKERS), default=tuple(crew.WORKERS))
    parser.add_argument("--every", type=int, default=1, help="every so many of the pictures alone, to look at")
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
            frame = window(spot, down)
            fallen_frame = (frame[0] - 26, frame[1] - 20, (frame[2][0] + 26, frame[2][1]))
            made, shown = crew.steps(who)
            table[f"{name}_{who}"] = {
                "foot": [-frame[0], frame[2][1] + frame[1]], "shadow": [-fallen_frame[0], fallen_frame[2][1] + fallen_frame[1]],
                "pictures": len(made), "shown": shown,
            }  # fmt: skip
            listed.write_text(json.dumps(table) + "\n")
            if name in LIKE:
                as_on(name, LIKE[name], who, frame, fallen_frame, len(made), out, options)
                continue
            still = Scene()
            digging.dug_up(still, name)
            empty, _fine, _at, _north = thing_picture(still, scratch, options.samples, frame)
            before = shade([still], fallen_frame, scratch)
            for n, step in enumerate(made):
                if n % options.every:
                    continue
                parts = crew.body(who, step, spot[:2], spot[2], down)
                scene = Scene()
                digging.dug_up(scene, name)
                crew.stand(scene, who, step, spot[:2], spot[2], down, parts)
                whole, _fine, _at, _north = thing_picture(scene, scratch, options.samples, frame)
                differs = np.abs(whole * whole[..., 3:] - empty * empty[..., 3:]).sum(axis=2) > LEAST * 4
                save(np.where((differs & (whole[..., 3] > 0))[..., None], whole, 0.0), out / f"{name}_{who}_{n:02d}.png")
                alone = Scene()
                crew.stand(alone, who, step, spot[:2], spot[2], down, parts)
                fallen = shade([alone], fallen_frame, scratch) & ~before
                fine = np.ones((*fallen.shape, 4))
                fine[..., 3] = fallen
                save(bench.smaller(fine), out / f"{name}_{who}_{n:02d}_shadow.png")
            print("made", name, who, len(made), "pictures,", len(shown) * 0.05, "s", flush=True)


main()
