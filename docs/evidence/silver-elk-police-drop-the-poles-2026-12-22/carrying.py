"""Renders the policeman carrying the barrier's poles under his arm, for the game: him without the arm that drops them, and
whole with that arm at each moment of its way to the bundle and back.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python-exit-code 1 --python carrying.py -- --out DIR [--line R] [--way east]

The model, the bundle, the arms and the walk are those of `render.py` beside this (`--carry underarm`), the look the player
chose. A cordon's officer walks along the four sides of a park alone, so he is rendered in four ways, with the barrier at
his left (L) and at his right (R), in the 32 pictures of his approved walk and standing. `cut.py` beside this makes the
game's pictures out of what this writes:

- `<line>_<way>_body_<0 to 31, or stand>.png`: him without the arm on the barrier's side;
- `<line>_<way>_<state>_<0 to 31, or stand>.png`: him whole. The states are `empty000` to `empty100`, the hand going to the
  bundle by thirds, and `held067` to `held000`, coming back with the next pole;
- `<line>_<way>.json`: for each state where the middle of that hand is, in the game's pixels from the ground he stands on,
  y down, in the order of the pictures with the standing one last.
"""

import argparse
import json
import sys
from pathlib import Path

import bpy
import numpy as np

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))

import render as clips  # noqa: E402

man = clips.man
WAYS = ("north", "east", "south", "west")
STATES = [
    ("empty", 0.0),
    ("empty", 0.33),
    ("empty", 0.67),
    ("empty", 1.0),
    ("held", 0.67),
    ("held", 0.33),
    ("held", 0.0),
]


def men_with(parts_of, far, poles, without=()):
    """His meshes, with the poles named among his parts and the parts named in `without` left out."""

    def surfaces(which):
        return [part for part in [*parts_of(which), *poles] if part.name not in without]

    man.surfaces = surfaces
    return man.Man(far)


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="carrying.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--line", choices=["L", "R"], action="append", help="the side the barrier goes up on (both)")
    parser.add_argument("--way", choices=WAYS, action="append", help="one way he faces (repeatable; all four)")
    parser.add_argument("--threads", type=int, default=6, help="for the renderer (6)")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    options = parser.parse_args(given)
    out = options.out.resolve()
    out.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    parts_of = man.surfaces
    bundle = [clips.pole(n, spot) for n, spot in enumerate(clips.BUNDLE)]
    following = clips.pole("next", (0.0, 0.0, 0.0), "next")
    scene = man.set_up()
    scene.render.threads_mode, scene.render.threads = "FIXED", options.threads
    gait = man.Gait(clips.MODEL / "walk.json", man.CYCLES["walk"])
    lean = {"mean lean": float(np.mean(gait.table["lean"]))}
    for line in options.line or ["L", "R"]:
        for way in options.way or WAYS:
            view = clips.WAYS[way]
            far = "-" if view in ("front", "back") else "R" if view.endswith("_west") else "L"
            men = {
                "body": men_with(parts_of, far, bundle, (f"sleeve.{line}", f"hand.{line}")),
                "empty": men_with(parts_of, far, bundle),
                "held": men_with(parts_of, far, [*bundle, following]),
            }
            scratch = out / f"pass-{line}-{way}"
            scratch.mkdir(exist_ok=True)
            hands = {}

            def shoot(kind, name, reach, frame):
                still = frame == "stand"
                pose = man.posed("waiting", view) if still else gait.pose(frame, clips.PICTURES) | lean
                phase = 0.0 if still else frame / clips.PICTURES
                stance = clips.carrying(man.stand(pose), "underarm", line, phase, reach, way)
                stance = man.steadied(stance, view)
                for other in men.values():
                    other.show(other is men[kind])
                men[kind].stand(stance, view)
                man.frame_up(scene, clips.CANVAS, clips.ANCHOR)
                pixels, _out_of_it, _head = man.picture(scene, men[kind], scratch)
                man.save(out / f"{line}_{way}_{name}_{frame}.png", man.reduced(pixels, man.SCALE))
                return clips.on_the_picture(stance[line]["hand"], view)

            frames = [*range(clips.PICTURES), "stand"]
            for frame in frames:
                shoot("body", "body", 0.0, frame)
            for kind, reach in STATES:
                state = f"{kind}{round(reach * 100):03d}"
                hands[state] = [shoot(kind, state, reach, frame) for frame in frames]
            (out / f"{line}_{way}.json").write_text(json.dumps(hands) + "\n")
            scratch.rmdir()
            for made in men.values():
                for thing, _own, _mark in made.meshes.values():
                    bpy.data.objects.remove(thing)
            print(f"{line} {way}: done")


if __name__ == "__main__":
    main()
