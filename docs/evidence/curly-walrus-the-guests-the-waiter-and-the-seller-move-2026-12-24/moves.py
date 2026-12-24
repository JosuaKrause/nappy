"""Renders everybody at the restaurant's tables and at the market stall alone, step by step, as pictures laid on
the empty place.

    blender --background --factory-startup --threads 4 --python-exit-code 1 --python moves.py -- --out DIR [--only SET ...]

The models, the poses and who does what when are those of `places.py` in the record of the market stall and
the restaurant (sandy-penguin), taken as they are. That script's `--steps` shows one person's step with
everybody else at rest, cut out of the whole place; here each person stands alone in the empty place, and what
a step changes there is kept, so that it can be laid on the place without them, in front of whoever sits
further back. What stands before somebody is cut out of them.

A SET is one place whose people serve every sidewalk that shows them the same way: `restaurant_across` the
upper and the lower one, `restaurant_up` the left and the right one, and a stall's seller his own. The waiter
of the left one has a set of his own: on the right one a chair stands before his foot. DIR gets
`<set>_<person>_<nnn>.png`, every picture of one person on one canvas, and `<set>.json`: for each person, back
to front, the picture in each tenth of a second of the round, how many of those steps into it they are when it
begins, and the point of the canvas that lies on the middle of each place's ground. Pictures are numbered as
the round shows them, so whoever does the same has the same round. A render that is there already (`DIR/raw`)
is kept, so a run that was stopped goes on where it was.
"""

import argparse
import json
import sys
import types
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
RECORD = Path(__file__).resolve().parent.parent / "sandy-penguin-the-market-stall-and-the-restaurant-2026-12-23"
sys.path.insert(0, str(RECORD))
places = types.ModuleType("places")
places.__file__ = str(RECORD / "places.py")
exec(
    compile((RECORD / "places.py").read_text(encoding="utf-8").removesuffix("\nmain()\n"), places.__file__, "exec"),
    places.__dict__,
)

SETS = {  # the place that is rendered, and every place its people are laid on
    "restaurant_across": ("tables_upper", ("tables_upper", "tables_lower")),
    "restaurant_up": ("tables_right", ("tables_right", "tables_left")),
    "restaurant_left": ("tables_left", ("tables_left",)),
    **{f"stall_{way}": (f"stall_{way}", (f"stall_{way}",)) for way in ("west", "east", "south", "north")},
}
ALONE = {"restaurant_left": "waiter"}  # who alone is rendered for a set
APART = {("waiter", "tables_left"): "restaurant_left"}  # who has another set's pictures on a place
ROUND, STEP = 8.0, 0.1  # seconds
SEEN = 3.0 / 255.0  # a pixel that differs by less from the empty place is the render's grain


def box_of(one, canvas, anchor):
    x, y = anchor[0] + one.at[0], anchor[1] - one.at[1] * places.S
    return max(0, round(x) - 24), max(0, round(y) - 46), min(canvas[0], round(x) + 24), min(canvas[1], round(y) + 13)


def laid(full, empty):
    """What has to lie on `empty` to make it `full`: nothing where they are the same."""
    a_full, a_empty = full[..., 3], empty[..., 3]
    differs = np.abs(full - empty).max(axis=2) > SEEN
    differs &= (a_full > SEEN) | (a_empty > SEEN)
    alpha = np.where(a_empty > 0.999, 1.0, 1.0 - (1.0 - a_full) / np.maximum(1.0 - a_empty, 1e-6)).clip(0.0, 1.0)
    alpha = np.where(differs, alpha, 0.0)
    under = a_empty * (1.0 - alpha)
    color = (full[..., :3] * a_full[..., None] - empty[..., :3] * under[..., None]) / np.maximum(alpha, 1e-6)[..., None]
    made = np.dstack([color.clip(0.0, 1.0), alpha])
    made[alpha < SEEN] = 0.0
    return made


def rendered(stage, raw, box, poses):
    """The part `box` of the place with those poses, its first row the uppermost."""
    if not raw.exists():
        stage.struck(poses)
        np.save(raw, stage.picture(box).astype(np.float32))
    return np.load(raw)[::-1]


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--only", nargs="*", choices=list(SETS), help="these sets alone")
    options = parser.parse_args(argv)
    raws = options.out / "raw"
    raws.mkdir(parents=True, exist_ok=True)
    for name in options.only or SETS:
        place, on = SETS[name]
        build, canvas, anchor, _ground = places.PLACES[place]
        things, cast = build()
        stage = places.scene.Stage(things, canvas, anchor, options.out / f"_{name}.png")
        others = {other: {one.name: one.at for one, *_rest in places.PLACES[other][0]()[1]} for other in on}
        notes = {}
        for one, poses, does, late in sorted(cast, key=lambda c: -c[0].at[1]):
            if ALONE.get(name, one.name) != one.name:
                continue
            who = one.name.replace(" ", "_")
            box = box_of(one, canvas, anchor)
            # Until somebody is put into a pose, the body that all are made from stands in the picture.
            stage.struck([(one, poses["rest"])])
            empty = rendered(stage, raws / f"{name}_{who}_empty.npy", box, [])
            seen, order, made = {}, [], []
            for n in range(round(ROUND / STEP)):
                how = places.held_at(poses, does, 0.0, n * STEP)
                key = json.dumps(how, sort_keys=True)
                if key not in seen:
                    seen[key] = len(seen)
                    made.append(
                        laid(rendered(stage, raws / f"{name}_{who}_{seen[key]:02d}.npy", box, [(one, how)]), empty)
                    )
                order.append(seen[key])
            some = np.any([m[..., 3] > 0 for m in made], axis=0)
            rows, columns = np.flatnonzero(some.any(axis=1)), np.flatnonzero(some.any(axis=0))
            top, bottom, left, right = rows[0], rows[-1] + 1, columns[0], columns[-1] + 1
            for n, one_step in enumerate(made):
                places.scene.save(options.out / f"{name}_{who}_{n:03d}.png", one_step[top:bottom, left:right][::-1])
            middles = {}
            for other in on:
                if APART.get((one.name, other), name) != name:
                    continue
                _build, _canvas, (x, y), (_wide, deep) = places.PLACES[other]
                aside = others[other][one.name][0] - one.at[0]
                middles[other] = [
                    round(float(x - box[0] - left - aside), 2),
                    round(y - deep * places.S / 2.0) - box[1] - int(top),
                ]
            notes[who] = {
                "canvas": [int(right - left), int(bottom - top)],
                "middles": middles,
                "begins": round(late / STEP),
                "order": order,
            }
            print("DONE", name, who, len(made), "pictures", notes[who]["canvas"], middles, flush=True)
        (options.out / f"{name}.json").write_text(json.dumps(notes) + "\n", encoding="utf-8")


main()
