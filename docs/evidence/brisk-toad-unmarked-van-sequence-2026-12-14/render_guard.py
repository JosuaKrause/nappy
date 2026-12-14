"""Renders the modelled guard and his long shadows in the form in which the game holds the modelled policeman.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python-exit-code 1 --python render_guard.py -- --out DIR

He is the model of `guard.py` (quiet-puffin), in its own poses. The canvas round every picture and the long shadow are
those of the policeman's `render.py` (quiet-puffin, in the game). Both scripts are run from their own folders.
Under DIR go `guard/<pose>_<way>.png` and `long-shadows/guard_<pose>_<way>.png`, with a number from 0 to 7 at the end
of a gait's, and `guard.json` with the two canvases and the pixel on each that is the ground under him.
"""

import argparse
import json
import sys
from pathlib import Path

import bpy
import numpy as np

sys.dont_write_bytecode = True
FOLDERS = Path(__file__).resolve().parent.parent
sys.path[:0] = [
    str(FOLDERS / f"quiet-puffin-{name}-2026-12-14")
    for name in ("blender-policeman", "blender-guard", "policeman-in-game")
]

import render as his  # noqa: E402

guard, man = his.guard, his.man
# The policeman's script put his own cloth and light back; here the guard wears the guard's.
man.SLEEVE, man.TROUSERS, man.BLACK = guard.SKIRT, guard.toned("394237", 1.0 / 1.15), guard.BOOT
man.LIGHT = guard.LIGHT / np.linalg.norm(guard.LIGHT)
man.surfaces, man.head_of, man.through_the_jacket = guard.surfaces, guard.his_head, guard.on_his_coat
# The game's word for each pose, and the guard's.
WORDS = {
    "stand": "standing",
    "alert": "alert",
    "lunge": "lunging",
    "walk": "walk",
    "sprint": "sprint",
    "hold": "leading",
}


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="render_guard.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the folder the two folders of pictures go to")
    out = parser.parse_args(given).out.resolve()
    for folder in ("guard", "long-shadows"):
        (out / folder).mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    men = {far: man.Man(far) for far in "LR-"}
    scene = man.set_up()
    every = []
    for way, view in his.WAYS.items():
        for word, pose in WORDS.items():
            stances = guard.stances(pose, view)
            for n, stance in enumerate(stances):
                every.append((f"{word}_{way}" + (f"_{n}" if len(stances) > 1 else ""), view, stance))

    def shown_in(view, stance):
        shown = men["-" if view in ("front", "back") else "R" if view.endswith("_west") else "L"]
        for other in men.values():
            other.show(other is shown)
        shown.stand(stance, view)
        return shown

    boxes, flat = [], []
    for _name, view, stance in every:
        shown = shown_in(view, stance)
        boxes.append(shown.box())
        flat.append(his.press(shown))
    report = {}
    for kind, its_boxes in (("guard", boxes), ("long-shadows", flat)):
        canvas, anchor = his.canvas_round(its_boxes)
        report[kind] = {"canvas": canvas, "anchor": anchor}
    for name, view, stance in every:
        shown = shown_in(view, stance)
        man.frame_up(scene, **report["guard"])
        pixels, _out, _head = man.picture(scene, shown, out)
        man.save(out / "guard" / f"{name}.png", man.reduced(pixels, man.SCALE))
        his.press(shown)
        man.frame_up(scene, **report["long-shadows"])
        shown.show(True, marks=True)
        covered = (man.rendered(scene, out / "pass.png", 1, 0.01)[..., 3] > 0.5) * 1.0
        shown.show(True)
        high, wide = (v // man.SCALE for v in covered.shape)
        levels = np.rint(covered.reshape(high, man.SCALE, wide, man.SCALE).mean(axis=(1, 3)) * 255.0) / 255.0
        white = np.ones((high, wide, 3)) * (levels > 0)[..., None]
        man.save(out / "long-shadows" / f"guard_{name}.png", np.dstack([white, levels]))
    (out / "guard.json").write_text(json.dumps(report, indent=1) + "\n", encoding="utf-8")
    print(json.dumps(report), len(every))


main()
