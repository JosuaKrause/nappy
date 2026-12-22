"""Renders the firefighters walking in 32 pictures, the long shadow of each picture, and the hose laid round the larger
truck.

    blender --background --factory-startup --python-exit-code 1 --python render.py -- \\
        --out DIR [--only NAME]... [--view VIEW]... [--shadows]

The man, his clothes, his poses and his hose are those of `firefighter.py` in
`burning-building-firefighters-2026-12-14`, which is run from there and not changed, as `here.py` of
`art-real-size-moving-vehicles-2026-12-15` runs it. What is different here:

- a walk has 32 pictures to a cycle of two steps, where it had 8, so that a foot going sideways stays where it is
  put down;
- the second man steps back in 13 pictures, where he did in 3;
- the hose on the ground lies as this folder's `layout.json` says.

`shadows/<name>_<direction>_<frame>.png` is the man of that picture pressed flat along the light and seen by the
same camera, as `shadows.py` of `coral-hedgehog-long-shadows-2026-12-14` presses the pedestrian: half as far west,
and as far south, as he is high. It is white with its cover as alpha. A western picture of him is the eastern one
mirrored; its shadow is not, and has a picture of its own. `shadows.json` says where on each canvas he stands.
`--only` and `--view` are those of `firefighter.py`; each call adds what it made to `report.json` and
`shadows.json`. `--shadows` makes the shadows alone.
"""

import json
import math
import sys
import types
from pathlib import Path

import bpy
import numpy as np

HERE = Path(__file__).resolve().parent
MAN = HERE.parent / "burning-building-firefighters-2026-12-14" / "firefighter.py"
PICTURES, BACK = 32, 13
FALLS = 0.5  # how far a point's shadow falls west, and south, for each pixel of its height
WEST = {"side", "front_diagonal", "back_diagonal"}
CHANGED = {
    "BACK = 3 ": f"BACK = {BACK} ",
}


def firefighter():
    """`firefighter.py` as a module that believes it stands here, its walks in 32 pictures."""
    sys.dont_write_bytecode = True
    sys.path.insert(0, str(MAN.parent.parent / "quiet-puffin-blender-policeman-2026-12-14"))
    import policeman

    policeman.FRAMES = PICTURES
    source = MAN.read_text(encoding="utf-8")
    for old, new in CHANGED.items():
        if source.count(old) != 1:
            raise SystemExit(f"firefighter.py no longer has {old!r} once")
        source = source.replace(old, new)
    made = types.ModuleType("firefighter")
    made.__file__ = str(HERE / MAN.name)
    exec(compile(source, str(MAN), "exec"), made.__dict__)
    return made


def pressed(grids):
    """His points where the light drops them; the camera sees a step away from it at `DOWN` of its length."""
    for name, grid in grids.items():
        fall = FALLS * np.maximum(grid[..., 2], 0.0)
        flat = np.stack([grid[..., 0] - fall, grid[..., 1] - fall / DOWN, np.zeros_like(fall)], axis=-1)
        yield name, flat


def shadows(ff, names, views, out):
    man = ff.man
    out.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    man.head_of, man.through_the_jacket = ff.HEAD_OF, ff.guard.on_his_coat
    scene, told = man.set_up(), {}
    kept = {}
    for name in names:
        holds, count, stood, own = ff.MADE[name]
        if holds not in kept:
            man.surfaces = ff.dressed(holds)
            kept[holds] = man.Man("-")
        shown = kept[holds]
        for other in kept.values():
            other.show(other is shown, marks=True)
        for east in own:
            if views and east not in views:
                continue
            for view in (east, f"{east}_west") if east in WEST else (east,):
                laid = []
                for frame in range(count):
                    stance = stood(frame)
                    shown.stand(ff.mirrored(stance) if view != east else stance, view)
                    laid.append(dict(pressed(shown.grids)))
                points = np.concatenate([grid.reshape(-1, 3) for grids in laid for grid in grids.values()])
                xs, ys = points[:, 0], -points[:, 1] * DOWN
                left, top = math.floor(xs.min()), math.floor(ys.min())
                canvas = (math.ceil(xs.max()) - left, math.ceil(ys.max()) - top)
                for frame, grids in enumerate(laid):
                    for part, grid in grids.items():
                        mesh = shown.meshes[part][0].data
                        mesh.vertices.foreach_set("co", grid.astype(np.float32).ravel())
                        mesh.update()
                    man.frame_up(scene, canvas, (-left, -top))
                    seen = man.rendered(scene, out / f"pass-{name}.png", 1, 0.01)
                    cover = man.reduced(np.dstack([np.ones((*seen.shape[:2], 3)), seen[..., 3] > 0.5]), man.SCALE)
                    man.save(out / f"{name}_{view}_{frame}.png", cover)
                told[f"{name}_{view}"] = {"canvas": canvas, "anchor": [-left, -top]}
                print(f"shadow of {name}, {view}: {canvas}")
    return told


def add_to(path, told):
    """Adds what a call has made to what the ones before it have."""
    had = json.loads(path.read_text(encoding="utf-8")) if path.exists() else {}
    for key, value in told.items():
        if isinstance(value, dict) and isinstance(had.get(key), dict) and key not in ("walk", "hose on the ground"):
            had[key] = {
                name: {**had[key].get(name, {}), **one} if isinstance(one, dict) else one
                for name, one in {**had[key], **value}.items()
            }
        else:
            had[key] = value
    path.write_text(json.dumps(had, indent=1) + "\n", encoding="utf-8")


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    if not given or given[0] in ("-h", "--help"):
        print(__doc__)
        return
    ff = firefighter()
    global DOWN
    DOWN = ff.man.DOWN
    only_shadows = "--shadows" in given
    given = [word for word in given if word != "--shadows"]
    out = Path(given[given.index("--out") + 1]).resolve()
    names = [given[n + 1] for n, word in enumerate(given) if word == "--only"]
    views = [given[n + 1] for n, word in enumerate(given) if word == "--view"]
    if not only_shadows:
        before = (out / "report.json").read_text(encoding="utf-8") if (out / "report.json").exists() else None
        sys.argv = [str(MAN), "--", *given]
        ff.main()
        made = json.loads((out / "report.json").read_text(encoding="utf-8"))
        if before is not None:
            (out / "report.json").write_text(before, encoding="utf-8")
            add_to(out / "report.json", made)
        for large in out.glob(f"*@{ff.man.LARGE}x.png"):
            large.unlink()  # finer than anything the game draws, and 32 of each walk
    wanted = [name for name in ff.MADE if name in names or (not names and not name.startswith("hook"))]
    if wanted:
        add_to(out / "shadows.json", shadows(ff, wanted, views, out / "shadows"))


main()
