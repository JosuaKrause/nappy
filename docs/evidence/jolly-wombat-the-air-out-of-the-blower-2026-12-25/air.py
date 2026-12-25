"""Renders the air that comes out of the leaf blower's tube, as the game draws it over the man.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --threads 4 --python-exit-code 1 --python air.py -- --out DIR [--look N ...]

It writes `sweeper/air_<way>_<0 to 39>.png`, one picture for each step of a sweep there and back, the four ways a street runs, all on one
canvas, and `air.json` with that canvas and the pixel on it that is the ground the man stands on. With `--look` it renders only those steps.

The man, his tube, the camera and the color are those of `curly-walrus-the-shouting-man-and-the-leaf-blower-2026-12-24`. The air is a stream of
puffs: each leaves the tube's mouth on the way the tube points at that moment, keeps that way, slows down, widens and thins out. A sweep has no
first puff and no last, so the pictures go round.
"""

import argparse
import json
import math
import sys
from pathlib import Path

import bpy
import numpy as np

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "curly-walrus-the-shouting-man-and-the-leaf-blower-2026-12-24"))
import render as men  # noqa: E402

base, body, leaves, sweeper = men.base, men.body, men.leaves, men.sweeper

PUFFS = 120  # in a sweep of 40 steps, three a step, so close that they run together into one stream
LASTS = 6.0  # steps of 50 ms from the mouth to nothing
FAR = 27.0  # px from the mouth to where the air has thinned out, within a tile of 32
NARROW, WIDE = 1.3, 6.4  # half as wide as the stream is at the mouth, and at its end
THICK = (0.42, 0.35, 0.27, 0.19, 0.12, 0.06)  # how much of the ground it hides, as it goes: even steps, since the game's pictures are flat
# A stream that is even looks still. So it swells by a third and strays by some degrees as it leaves the mouth, and one sees that go outward.
SWELLS, EVERY = 0.34, 12
STRAYS, WANDERS = 7.0, 20


def blown(moment):
    """Where the tube's mouth is at a moment of the sweep, and which way it points, between two pictures of the man too."""
    before, after = sweeper.blown(math.floor(moment)), sweeper.blown(math.floor(moment) + 1)
    share = moment - math.floor(moment)
    return before[0] + share * (after[0] - before[0]), before[1] + share * (after[1] - before[1])


def puffs(step):
    """The puffs in the air at a step of the sweep: where, how large, and which of `THICK` they are in."""
    made = []
    for n in range(PUFFS):
        left_at = sweeper.SWEEP * n / PUFFS
        gone = ((step - left_at) % sweeper.SWEEP) / LASTS
        if gone >= 1.0:
            continue
        mouth, way = blown(left_at)
        way = math.radians(way + STRAYS * math.sin(math.tau * n / WANDERS))
        size = NARROW + (WIDE - NARROW) * gone**0.9 * (1.0 + SWELLS * math.sin(math.tau * n / EVERY))
        out = FAR * (1.0 - (1.0 - gone) ** 1.25)
        # It comes down to the ground and rolls along it.
        high = max(mouth[2] * (1.0 - gone), 0.6 * size)
        made.append(((mouth[0] + out * math.cos(way), mouth[1] + out * math.sin(way), high), size, int(gone * len(THICK))))
    return made


def ball():
    """The points and faces of a round thing of radius 1."""
    bpy.ops.mesh.primitive_uv_sphere_add(segments=40, ring_count=20, radius=1.0)
    made = bpy.context.object
    points, faces = np.array([tuple(v.co) for v in made.data.vertices]), [tuple(face.vertices) for face in made.data.polygons]
    bpy.data.objects.remove(made)
    return points, faces


def cloud(view, step, thickness, round_thing):
    """The puffs of one thickness, as one cloud."""
    facing, made = body.turn("Z", body.VIEWS[view]).T, leaves.Things()
    points, faces = round_thing
    for n, (at, size, layer) in enumerate(puffs(step)):
        if layer == thickness:
            made.add(f"puff {n}", points * size + np.array(at) @ facing, faces, leaves.color(leaves.DUST), "air")
    return made


def drawn(scene, view, step, round_thing, out):
    """One picture, large. Where clouds lie over each other the thickest counts alone, or each puff would show as a bubble."""
    whole = None
    for layer, thick in enumerate(THICK):
        made = cloud(view, step, layer, round_thing)
        if not made.parts:
            continue
        made.show(True)
        pixels = base.rendered(scene, out / "pass.png", 4, 1.5)
        made.gone()
        pixels[..., 3] *= thick
        whole = pixels if whole is None else np.where(pixels[..., 3:] > whole[..., 3:], pixels, whole)
    return base.reduced(whole, base.SCALE)


def main():
    parser = argparse.ArgumentParser(prog="air.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder everything goes to")
    parser.add_argument("--look", type=int, nargs="+", help="only these steps of the sweep")
    options = parser.parse_args(sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else [])
    out = options.out.resolve()
    (out / "sweeper").mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene, round_thing, boxes = base.set_up(), ball(), []
    for way in men.STREETS:
        for step in range(sweeper.SWEEP):
            for layer in range(len(THICK)):
                made = cloud(body.WAYS[way], step, layer, round_thing)
                if made.parts:
                    boxes.append(made.box())
                made.gone()
    canvas, anchor = men.canvas_round(boxes)
    base.frame_up(scene, canvas, anchor)
    for way in men.STREETS:
        for step in options.look or range(sweeper.SWEEP):
            base.save(out / "sweeper" / f"air_{way}_{step}.png", drawn(scene, body.WAYS[way], step, round_thing, out))
        print("DONE air", way, flush=True)
    (out / "air.json").write_text(json.dumps({"canvas": canvas, "anchor": anchor, "pictures": sweeper.SWEEP}, indent=1) + "\n")
    print(canvas, anchor)


if __name__ == "__main__":
    main()
