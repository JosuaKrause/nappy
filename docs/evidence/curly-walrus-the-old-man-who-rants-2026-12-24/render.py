"""Renders the pictures and the long shadows of the old man who rants, as the game would draw them.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --threads 4 --python-exit-code 1 --python render.py -- --out DIR [--look N ...]

It writes, on one canvas each:

- `shouter/walk_<way>_<0 to 31>.png`, he mutters, and `shouter/rant_<way>_<0 to 63>.png`, he rants, five ways, the three western ones being the
  eastern ones mirrored;
- `long-shadows/shouter_walk_<way>_<0 to 15>.png` and `long-shadows/shouter_rant_<way>_<0 to 31>.png`, the shadow of every second picture, all eight ways.

`shouter.json` beside the folders has both canvases and the pixel on them that is the ground he stands on. With `--look` it renders only those
pictures, five ways of each, and no shadow: a quick look at the model, on another canvas.
"""

import argparse
import sys
from pathlib import Path

import bpy

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "curly-walrus-the-shouting-man-and-the-leaf-blower-2026-12-24"))
import render as both  # noqa: E402

sys.path.insert(0, str(Path(__file__).resolve().parent))
import old_man  # noqa: E402

body, base = both.body, both.base


def look(scene, out, frames):
    """Some of his pictures alone, every one on a canvas of 56 by 60 with the ground he stands on at 28, 52."""
    base.surfaces = old_man.surfaces
    for way in both.EASTERN:
        view = body.WAYS[way]
        man = base.Man("-" if view in ("front", "back") else "L")
        for n in frames:
            man.stand(old_man.stance(n, view), view)
            man.show(True)
            base.frame_up(scene, (56, 60), (28, 52))
            base.save(out / "shouter" / f"walk_{way}_{n}.png", base.reduced(base.picture(scene, man, out)[0], base.SCALE))
        for thing, _own, _mark in man.meshes.values():
            bpy.data.objects.remove(thing)
        print("LOOK", way, flush=True)


def told_apart(folder, start, muttering):
    """The pictures after the first `muttering` of each way are those of the rant, numbered from 0 again."""
    for picture in sorted(folder.glob(f"{start}walk_*.png")):
        way, n = picture.stem.removeprefix(f"{start}walk_").rsplit("_", 1)
        if int(n) >= muttering:
            picture.replace(folder / f"{start}rant_{way}_{int(n) - muttering}.png")


def main():
    parser = argparse.ArgumentParser(prog="render.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder everything goes to")
    parser.add_argument("--look", type=int, nargs="+", help="only these pictures, with no shadow")
    options = parser.parse_args(sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else [])
    out = options.out.resolve()
    for folder in ("shouter", "long-shadows"):
        (out / folder).mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = base.set_up()
    print(body.feet_keep_their_spot([old_man.pose(n) for n in range(old_man.PICTURES)]), flush=True)
    if options.look:
        look(scene, out, options.look)
    else:
        both.figure(scene, out, "shouter", old_man, "walk", both.EASTERN, old_man.ROUND_PICTURES, 2, tuple(body.WAYS))
        told_apart(out / "shouter", "", old_man.MUTTERS)
        told_apart(out / "long-shadows", "shouter_", old_man.MUTTERS // 2)


if __name__ == "__main__":
    main()
