"""Renders the pictures and the long shadows of the man who shouts and of the man with the leaf blower, as the game would draw them.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --threads 4 --python-exit-code 1 --python render.py -- --out DIR [--only WHAT ...]

It writes, each kind on one canvas of its own:

- `shouter/walk_<way>_<0 to 63>.png`, his round of two walks, five ways, the three western ones being the eastern ones mirrored;
  and `long-shadows/shouter_walk_<way>_<0 to 31>.png`, the shadow of every second picture, all eight ways,
  a western one that of the eastern picture of its number, mirrored.
- `sweeper/stand_<way>_<0 to 20>.png`, the pictures of a sweep from his right to his left, the four ways a street runs, and
  `long-shadows/sweeper_stand_<way>_<0 to 10>.png`, of every second one.
- `leaves/heap_<way>.png` with `long-shadows/leaves_heap_<way>.png`, and `leaves/air_<way>_<0 to 39>.png`, what flies over the heap.

`<what>.json` beside the folders has each canvas and the pixel on it that is the ground the man stands on, the leaves' too.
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
import body  # noqa: E402
import leaves  # noqa: E402
import shouter  # noqa: E402
import sweeper  # noqa: E402

base = body.base
EASTERN = ("east", "south-east", "south", "north", "north-east")
MIRRORED = {"south-west": "south-east", "west": "east", "north-west": "north-east"}
STREETS = ("east", "south", "west", "north")
LENGTH = 0.5  # how far a point's shadow falls to the west, and as far to the south, for each pixel of its height: the crowd's


def canvas_round(boxes):
    """The smallest canvas of whole pixels that holds every box, and where the ground under him is on it."""
    left, top = (math.floor(min(box[n] for box in boxes) + 0.02) for n in (0, 1))
    right, bottom = (math.ceil(max(box[n] for box in boxes) - 0.02) for n in (2, 3))
    return (right - left, bottom - top), (-left, -top)


def pressed(points):
    """Points laid flat where the light drops them."""
    made = np.array(points, dtype=float)
    fall = LENGTH * np.maximum(made[..., 2], 0.0)
    made[..., 0] -= fall
    made[..., 1] -= fall / body.DOWN  # the camera sees a step away from it at `DOWN` of its length
    made[..., 2] = 0.0
    return made


def press(mesh):
    points = np.empty(len(mesh.vertices) * 3, dtype=np.float32)
    mesh.vertices.foreach_get("co", points)
    flat = pressed(points.reshape(-1, 3))
    mesh.vertices.foreach_set("co", flat.astype(np.float32).ravel())
    mesh.update()
    return flat


def flat_box(points):
    xs, ys = points[:, 0], -points[:, 1] * body.DOWN
    return [float(v) for v in (xs.min(), ys.min(), xs.max(), ys.max())]


def shade(scene, shown, canvas, anchor, out):
    """The pressed things, white, the share of each pixel they cover its alpha."""
    base.frame_up(scene, canvas, anchor)
    shown.show(True, marks=True)
    covered = (base.rendered(scene, out / "pass.png", 1, 0.01)[..., 3] > 0.5) * 1.0
    shown.show(True)
    high, wide = canvas[1], canvas[0]
    levels = np.rint(covered.reshape(high, base.SCALE, wide, base.SCALE).mean(axis=(1, 3)) * 255.0) / 255.0
    return np.dstack([np.ones((high, wide, 3)) * (levels > 0)[..., None], levels])


def figure(scene, out, name, who, pose, ways, count, every, shadow_ways):
    """All the pictures of one man, and the shadow of every `every`th."""
    base.surfaces, men = who.surfaces, {}

    def shown_from(view):
        far = "-" if view in ("front", "back") else "R" if view.endswith("_west") else "L"
        if far not in men:
            men[far] = base.Man(far)
        for other in men.values():
            other.show(other is men[far])
        return men[far]

    def stands(way, n):
        """Him in a picture of a way. One that is drawn mirrored has the shadow of the mirrored man, who has the other arm up."""
        real = way if way in ways else MIRRORED[way]
        man = shown_from(body.WAYS[real])
        man.stand(who.stance(n, body.WAYS[real]), body.WAYS[real])
        if real != way:
            for part in man.parts:
                man.grids[part.name] = man.grids[part.name] * (-1.0, 1.0, 1.0)
                mesh = man.meshes[part.name][0].data
                mesh.vertices.foreach_set("co", man.grids[part.name].astype(np.float32).ravel())
                mesh.update()
        return man

    boxes, flats = [], []
    for way in shadow_ways:
        for n in range(count):
            man = stands(way, n)
            if way in ways:
                boxes.append(man.box())
            flats.append(flat_box(pressed(np.concatenate([grid.reshape(-1, 3) for grid in man.grids.values()]))))
    canvas, anchor = base.whole(boxes) if len(ways) < len(shadow_ways) else canvas_round(boxes)
    flat, foot = canvas_round(flats)
    for way in shadow_ways:
        for n in range(count):
            if way not in ways and n % every:
                continue
            man = stands(way, n)
            if way in ways:
                base.frame_up(scene, canvas, anchor)
                pixels, _through, _head = base.picture(scene, man, out)
                for other in men.values():
                    other.show(other is man)
                base.save(out / name / f"{pose}_{way}_{n}.png", base.reduced(pixels, base.SCALE))
            if n % every == 0:
                for thing, _own, _mark in man.meshes.values():
                    press(thing.data)
                base.save(out / "long-shadows" / f"{name}_{pose}_{way}_{n // every}.png", shade(scene, man, flat, foot, out))
        print("DONE", name, way, flush=True)
    for man in men.values():
        man.show(False)
    told = {"canvas": canvas, "anchor": anchor, "shadow": {"canvas": flat, "anchor": foot}, "ways": ways, "pictures": len(ways) * count}
    told |= {"in a round": count, "shadows": len(shadow_ways) * math.ceil(count / every)}
    (out / f"{name}.json").write_text(json.dumps(told, indent=1) + "\n")
    print(json.dumps(told))


def over(below, above):
    """One picture laid over another."""
    alpha = above[..., 3:] + below[..., 3:] * (1.0 - above[..., 3:])
    color = above[..., :3] * above[..., 3:] + below[..., :3] * below[..., 3:] * (1.0 - above[..., 3:])
    return np.dstack([np.divide(color, alpha, out=np.zeros_like(color), where=alpha > 1e-6), alpha])


def the_leaves(scene, out, only_ways):
    flying = leaves.flights()
    heaps, airs, flats = [], [], []
    for way in STREETS:
        view = body.WAYS[way]
        heap = leaves.heap(view)
        heaps.append(heap.box())
        flats.append(flat_box(np.concatenate([press(thing.data) for thing, _o, _m in heap.parts])))
        heap.gone()
        for n in range(sweeper.SWEEP):
            for made in (leaves.air(view, n, flying), leaves.dust(view, n)):
                airs.append(made.box())
                made.gone()
    # The canvases are as wide for every way, so that a way is nothing but another picture.
    told = {}
    for name, boxes in (("heap", heaps), ("air", airs), ("shadow", flats)):
        told[name] = dict(zip(("canvas", "anchor"), canvas_round(boxes), strict=True))
    for way in only_ways:
        view = body.WAYS[way]
        heap = leaves.heap(view)
        canvas, anchor = told["heap"]["canvas"], told["heap"]["anchor"]
        base.frame_up(scene, canvas, anchor)
        base.save(out / "leaves" / f"heap_{way}.png", base.reduced(base.picture(scene, heap, out)[0], base.SCALE))
        for thing, _own, _mark in heap.parts:
            press(thing.data)
        base.save(out / "long-shadows" / f"leaves_heap_{way}.png", shade(scene, heap, told["shadow"]["canvas"], told["shadow"]["anchor"], out))
        heap.gone()
        canvas, anchor = told["air"]["canvas"], told["air"]["anchor"]
        base.frame_up(scene, canvas, anchor)
        hides = leaves.heap(view, True)
        for n in range(sweeper.SWEEP):
            hides.show(True)
            fly = leaves.air(view, n, flying)
            whole = base.picture(scene, fly, out)[0]
            fly.gone()
            hides.show(False)
            clouds = leaves.dust(view, n)
            clouds.show(True)
            under = base.rendered(scene, out / "pass.png", 4, 1.5)
            clouds.gone()
            under[..., 3] *= leaves.THICK
            base.save(out / "leaves" / f"air_{way}_{n}.png", base.reduced(over(under, whole), base.SCALE))
        hides.gone()
        print("DONE leaves", way, flush=True)
    (out / "leaves.json").write_text(json.dumps(told | {"pictures": sweeper.SWEEP}, indent=1) + "\n")
    print(json.dumps(told))


def main():
    parser = argparse.ArgumentParser(prog="render.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder everything goes to")
    parser.add_argument("--only", nargs="+", choices=("shouter", "sweeper", "leaves"), default=("shouter", "sweeper", "leaves"))
    options = parser.parse_args(sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else [])
    out = options.out.resolve()
    for folder in ("shouter", "sweeper", "leaves", "long-shadows"):
        (out / folder).mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = base.set_up()
    if "shouter" in options.only:
        print(body.feet_keep_their_spot([shouter.pose(n) for n in range(shouter.ROUND_PICTURES)]), flush=True)
        figure(scene, out, "shouter", shouter, "walk", EASTERN, shouter.ROUND_PICTURES, 2, tuple(body.WAYS))
    if "sweeper" in options.only:
        figure(scene, out, "sweeper", sweeper, "stand", STREETS, sweeper.COUNT, 2, STREETS)
    if "leaves" in options.only:
        the_leaves(scene, out, STREETS)


if __name__ == "__main__":
    main()
