"""Renders the park bench from four sides, empty and with who sits on it, as the game's pictures.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --threads 4 --python-exit-code 1 --python benches.py -- \
        --out DIR --game ART [--card]

Nothing is modelled here. The bench is `square.py`'s of `sandy-penguin-the-streets-furniture-2026-12-19`, in the look of
the street's other things; who sits on it is `people.py`'s of `jolly-penguin-the-parks-people-move-2026-12-19`, the park's
people the game has, in all their poses, seen from the three sides the game has no picture of. Both are 25 pixels a
meter, and both are placed by the middle of the bench on the ground.

`--game ART` gets what the game holds, each kind cut to the smallest canvas that holds all of its pictures:

- `ART/park-benches/bench_<way>.png`, the whole bench, facing `<way>` on the map;
- `ART/park-benches/bench_<way>_before.png`, what of it stands before who sits on it: the near arm rest from either
  side, the back rest from behind. From the front nothing does. It is cut out of the whole bench's own picture, so the
  two agree to the pixel;
- `ART/park-benches/sitter_<way>_<pose>{,_in}_coat.png` and `_trim_<who>.png`, as the game has them from the front;
- `ART/park-benches/head_north_<who>_<look>.png`, the heads from behind, on the canvas of the game's other heads. No
  blink shows there, so there is none with the eyes shut;
- `ART/park-benches/places.json`, the canvases, their ground points, the places of the heads and the ground the bench
  covers;
- `ART/long-shadows/bench_<way>{,_<pose>}.png`, the bench's shadow alone and with somebody on it, in one picture, since
  two laid over each other would be darker where they meet.

They are drawn in this order: the bench, the coat, the trim, the head, what stands before.
"""

import argparse
import importlib.util
import itertools
import json
import sys
from pathlib import Path

import bpy
import numpy as np
from mathutils import Matrix, Vector

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
FURNITURE = EVIDENCE / "sandy-penguin-the-streets-furniture-2026-12-19"
spec = importlib.util.spec_from_file_location(
    "people", EVIDENCE / "jolly-penguin-the-parks-people-move-2026-12-19" / "people.py"
)
people = importlib.util.module_from_spec(spec)
spec.loader.exec_module(people)
seat, corner, walker = people.seat, people.corner, people.walker

SEEN = ("east", "west", "north")  # the sides the game's own pictures of who sits do not show
LOOKS_BEHIND = ("open", "left", "right")
# The bench's canvas, as (west, foot, (wide, high)) from the middle of its foot, and how far south of that middle a
# point of it lies that is before who sits there: the near arm rest from a side, the back rest from behind.
BENCH_CANVAS = (-30, -20, (60, 60))
BEFORE = {"east": -20.5, "west": -20.5, "north": -4.2}
SHADOW_CANVAS = ((84, 70), (56, 24))
# What the game's own heads are cut to: `park-people/places.json` has them on 16 by 18 with the middle at (8, 7).
HEAD_CUT = (slice(3, 21), slice(1, 17))


def benches(out, samples):
    """The empty bench from four sides, and from three what of it stands before who sits on it."""
    sys.path.insert(0, str(FURNITURE))
    import square
    import stand

    covers = {}
    for way in people.WAYS:
        scene = stand.Scene()
        square.THINGS[f"bench_{way}"](scene)
        small, fine, at, north = stand.thing_picture(scene, out, samples, BENCH_CANVAS)
        stand.save(small, out / f"bench_{way}.png")
        if way in BEFORE:
            fine[north > BEFORE[way]] = 0.0
            stand.save(stand.smaller(fine), out / f"bench_{way}_before.png")
        low = [
            (x, y * stand.S)
            for (_t, _c, _s, kind), (points, _f) in scene.parts.items()
            if kind != "ground"
            for x, y, _z in points
        ]
        xs, ys = zip(*low, strict=True)
        covers[way] = [round(v, 1) for v in (min(xs), -max(ys), max(xs), -min(ys))]
    return list(at), covers


def shadows(out):
    """The shadow of the bench alone and of it with somebody in each of the three ways of sitting."""
    body, made = people.Grown(), {"bench": seat.bench()}
    for pose, how in people.seats().items():
        if pose not in seat.POSES:
            continue
        moves = people.moves_of(how)
        top = people.head("brown", "open", 0.0)
        for part in top:
            part.data.transform(Matrix.Translation(moves["head"] @ Vector((0.0, 0.0, walker.HEAD))))
        parts = body.struck(moves, True) + top
        made[f"bench_{pose}"] = seat.joined(made["bench"], people.solid(parts))
        people.gone(parts)
    for (name, model), way in itertools.product(made.items(), people.WAYS):
        turned = seat.turned(model, people.WAYS[way])
        called = name.replace("bench", f"bench_{way}")
        corner.render(turned.pressed(), *SHADOW_CANVAS, out / f"{called}_shadow.png")


def heads_of_sitters():
    """Where the middle of the head is from the ground point in every pose, by the name of the pose's pictures."""
    walker.CANVAS, walker.ANCHOR = people.CANVAS["sitter"]
    found = {}
    for way, (pose, how) in itertools.product(SEEN, people.seats().items()):
        middle = people.moves_of(how)["head"] @ Vector((0.0, 0.0, walker.HEAD))
        found[f"sitter_{way}_{pose}"] = people.facing_point(middle, way)
    return dict(sorted(found.items()))


def cut(out, names, at):
    """The pictures `names` cut to the smallest canvas that holds them all, that canvas and the ground point on it."""
    kept = {name: people.opened(out / f"{name}.png") for name in names}
    used = np.max([one[..., 3] for one in kept.values()], axis=0) > 0.0
    rows, columns = np.flatnonzero(used.any(axis=1)), np.flatnonzero(used.any(axis=0))
    if rows[0] == 0 or columns[0] == 0 or rows[-1] == used.shape[0] - 1 or columns[-1] == used.shape[1] - 1:
        raise SystemExit(f"{names[0]} and its like run over their canvas")
    box = (slice(rows[0], rows[-1] + 1), slice(columns[0], columns[-1] + 1))
    size = [int(box[1].stop - box[1].start), int(box[0].stop - box[0].start)]
    place = {"canvas": size, "ground": [int(at[0] - box[1].start), int(at[1] - box[0].start)], "pictures": len(kept)}
    return {name: one[box] for name, one in kept.items()}, place


def install(out, art, bench_at, covers):
    """What the game holds, cut, under the game's names."""
    here, dark = art / "park-benches", art / "long-shadows"
    here.mkdir(parents=True, exist_ok=True)
    dark.mkdir(parents=True, exist_ok=True)
    sitters = []
    for way, pose in itertools.product(SEEN, people.seats()):
        name = f"sitter_{way}_{pose}"
        sitters += [f"{name}_coat", *([] if pose.startswith("to_") else [f"{name}_in_coat"])]
        sitters += [f"{name}_trim_{who}" for who in people.GROWN]
    whole = [f"bench_{way}" for way in people.WAYS] + [f"bench_{way}_before" for way in SEEN]
    places = {"pictures": {}, "shadows": {}}
    for group, names, at in (("bench", whole, bench_at), ("sitter", sitters, people.CANVAS["sitter"][1])):
        made, places["pictures"][group] = cut(out, names, at)
        for name, one in made.items():
            walker.save(here / f"{name}.png", one[::-1])
    fallen = [f"bench_{way}{pose}_shadow" for way in people.WAYS for pose in ("", *(f"_{p}" for p in seat.POSES))]
    made, places["shadows"]["bench"] = cut(out, fallen, SHADOW_CANVAS[1])
    for name, one in made.items():
        walker.save(dark / f"{name.removesuffix('_shadow')}.png", one[::-1])
    for who, look in itertools.product(people.GROWN, LOOKS_BEHIND):
        one = people.opened(out / f"head_north_{who}_{look}.png")
        if np.count_nonzero(one[..., 3]) != np.count_nonzero(one[HEAD_CUT][..., 3]):
            raise SystemExit(f"the head of {who} from behind does not fit the canvas of the game's heads")
        walker.save(here / f"head_north_{who}_{look}.png", one[HEAD_CUT][::-1])
    places["heads"] = heads_of_sitters()
    places["covers"] = covers
    text = json.dumps(places, indent=1)
    (here / "places.json").write_text(text + "\n", encoding="utf-8")


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="benches.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the folder every picture goes to")
    parser.add_argument("--game", type=Path, required=True, metavar="ART", help="where the game's own go")
    parser.add_argument("--samples", type=int, default=24, help="rays of light to a fine pixel of the bench")
    parser.add_argument("--card", action="store_true", help="render the bench on the graphics card, through CUDA")
    parser.add_argument("--bench-only", action="store_true", help="keep the people and shadows an earlier run left in --out")
    options = parser.parse_args(given)
    out = options.out.resolve()
    out.mkdir(parents=True, exist_ok=True)
    if not options.bench_only:
        work = people.Work(out)
        work.all_heads()
        work.grown("sitter", people.seats(), lambda _pose: list(people.GROWN))
        shadows(out)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    people.STUFF.clear()
    sys.path.insert(0, str(FURNITURE))
    import stand

    stand.Rendered.CARD = options.card
    at, covers = benches(out, options.samples)
    install(out, options.game.resolve(), at, covers)


if __name__ == "__main__":
    main()
