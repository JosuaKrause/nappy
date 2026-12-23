"""Renders the things of a park, each a picture of its own, and the long shadow of each.

Run by Blender, with no window and nothing installed beside it, from the root of the repository:

    blender --background --factory-startup --threads 4 --python-exit-code 1 --python render.py -- \
        --out DIR [--only NAME ...] [--samples N] [--card] [--no-shadows]

The models are the furniture's (`docs/evidence/sandy-penguin-the-streets-furniture-2026-12-19/`: `garden.py`, `lights.py`,
`square.py`, `trees.py`) and those of `models.py` beside this file. `DIR/NAME.png` is each at the game's size and
`DIR/things.json` has where the middle of its foot is on its picture, the ground its foot covers and its height, all in
pixels. `DIR/shadows/` has the shadows, by the light and the functions the street's fixtures' are made with
(`shadows.py` of `spotted-moose-the-fixtures-as-pictures-2026-12-19`), those of one kind on one canvas, and
`DIR/shadows.json` each kind's canvas and ground point. `family.py` makes the game's files of all that.
"""

import argparse
import json
import sys
import types
from pathlib import Path

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import models  # noqa: E402

import bench  # noqa: E402
import garden  # noqa: E402
import lights  # noqa: E402
import square  # noqa: E402
import trees  # noqa: E402
from stand import C, S, Rendered, Scene, save, smaller, thing_picture  # noqa: E402

FIXTURES = HERE.parent / "spotted-moose-the-fixtures-as-pictures-2026-12-19" / "shadows.py"
TREES = ("park_oak", "park_maple", "park_birch", "wood_pine", "wood_beech", "bush")
PLAY = ("swing", "slide", "seesaw", "sandbox")
PIECES = {name: piece.build for name, piece in models.HEDGES.items()}
STANDING = {name: garden.THINGS[name] for name in ("gatepost", "round_bed", "long_bed")}
STANDING |= {name: lights.THINGS[name] for name in ("park_lamp", "park_lamp_lit")}
STANDING |= {name: square.THINGS[name] for name in ("statue", *PLAY)} | {name: trees.THINGS[name] for name in TREES}
STANDING |= {"fountain": models.small_fountain, "fountain_large": models.large_fountain}
for _k in range(models.FRAMES):
    STANDING[f"fountain_{_k}"] = lambda s, t=_k / models.FRAMES: models.small_fountain(s, t)
    STANDING[f"fountain_large_{_k}"] = lambda s, t=_k / models.FRAMES: models.large_fountain(s, t)
STANDING["pond"] = models.pond
for _k in range(models.RIPPLES):
    STANDING[f"pond_{_k}"] = lambda s, t=(_k + 0.5) / models.RIPPLES: models.pond(s, t)
STANDING |= {f"pond_reeds_{name}": (lambda s, n=name: models.reeds(s, n)) for name in models.REEDS}
FLAT = {"pit": trees.FLAT["pit"]}
# The pictures of one thing that differ in its water or its light lie on one canvas, which the fullest of them gives.
SAME = {f"fountain{kind}{_end}": f"fountain{kind}_0" for kind in ("", "_large") for _end in ("", *(f"_{k}" for k in range(1, models.FRAMES)))}
SAME = {name: first for name, first in SAME.items() if name in STANDING}


def solid(scene):
    return [p for (_t, _c, _s, kind), (points, _f) in scene.parts.items() if kind not in ("ground", "glass") for p in points]


def measured(scene):
    points = solid(scene)
    low = [(x, y) for x, y, z in points if -0.5 <= z < 3.0]
    made = {"high": round(max(z for _x, _y, z in points) * C, 1)}
    if low:
        xs, ys = zip(*low, strict=True)
        made["covers"] = [round(v, 1) for v in (min(xs), -max(ys) * S, max(xs), -min(ys) * S)]
    return made


def pictures(out, only, samples):
    listed = out / "things.json"
    table = json.loads(listed.read_text()) if listed.exists() else {}
    plain_sky, canvases = bench.sky, {}
    for name, build in {**STANDING, **PIECES, **FLAT}.items():
        if only and name not in only:
            continue
        scene = Scene()
        size = build(scene)
        if name.startswith("fountain"):
            first = SAME.get(name, name)
            if first not in canvases:
                fullest = Scene()
                STANDING[first](fullest)
                west, east, low, high = bench.bounds(fullest)
                west, low = int(west) - 4, int(low) - 4
                canvases[first] = (west, low, (int(east) + 4 - west, int(high) + 6 - low))
            size = canvases[first]
        bench.sky = models.pond_sky if name.startswith("pond") and "reeds" not in name else plain_sky
        small, fine, at, northing = thing_picture(scene, out, samples, size)
        if name in PIECES:  # what lies beyond its tile is the next piece's
            half, south, north = models.HEDGES[name].cut()
            fine[((northing < -half) & south) | ((northing > half) & north)] = 0.0
            small = smaller(fine)
        table[name] = {"foot": [int(v) for v in at], **(measured(scene) if name not in FLAT else {})}
        save(small, out / f"{name}.png")
        print("made", name, small.shape[1], small.shape[0], flush=True)
    listed.write_text(json.dumps(table, indent=1) + "\n")


def moved(scene, dx, dy):
    return [([(x + dx, y + dy, z) for x, y, z in points], faces) for points, faces in scene]


def hedge_parts(solids, name):
    """A piece with the pieces it goes on into, so that its shadow goes on into theirs, and the post its end stands beside."""
    piece = models.HEDGES[name]
    beyond = (piece.long + models.TILE) / 2
    scene = Scene()
    PIECES[name](scene)
    parts = solids(scene)
    for side, dx, dy, run in (
        (garden.WEST, -beyond, 0, "across_a"), (garden.EAST, beyond, 0, "across_a"),
        (garden.NORTH, 0, beyond / S, "up_a"), (garden.SOUTH, 0, -beyond / S, "up_a"),
    ):  # fmt: skip
        if piece.links & side:
            beside = Scene()
            PIECES[f"{piece.kind}_{run}"](beside)
            parts += moved(solids(beside), dx, dy)
    if piece.post():
        right, down = piece.post()
        post = Scene()
        garden.gatepost(post)
        parts += moved(solids(post), right, -down / S)
    return parts


def shadows(out, only):
    fixtures = types.ModuleType("fixtures")
    fixtures.__file__ = str(FIXTURES)
    exec(compile(FIXTURES.read_text().rsplit("\nmain()", 1)[0], FIXTURES.name, "exec"), fixtures.__dict__)
    press = fixtures.without_its_last_line(fixtures.PRESS, "shadow")
    long = fixtures.without_its_last_line(fixtures.LONG, "long_shadows")
    kinds = {}

    def add(kind, name, parts):
        kinds.setdefault(kind, {})[name] = parts

    def of(build):
        scene = Scene()
        build(scene)
        return fixtures.solid(scene)

    for name in ("round_bed", "long_bed", "park_lamp", "statue", *PLAY):  # a gatepost's is in the hedge end's
        add(name, name, of(STANDING[name]))
    for name in TREES:
        add("park_tree", name, of(STANDING[name]))
    for name in ("fountain", "fountain_large"):
        add(name, name, of(STANDING[f"{name}_0"]))
    for name in models.REEDS:
        add("pond_reeds", f"pond_reeds_{name}", of(STANDING[f"pond_reeds_{name}"]))
    add("pond", "pond", of(models.pond))
    for name, piece in models.HEDGES.items():
        if piece.turn in ("", "a"):
            add("hedge", piece.on_its_tile, hedge_parts(fixtures.solid, name))
    folder, listed = out / "shadows", out / "shadows.json"
    folder.mkdir(exist_ok=True)
    report = json.loads(listed.read_text()) if listed.exists() else {}
    chosen = {models.HEDGES[name].on_its_tile if name in models.HEDGES else name for name in only}
    for kind, named in kinds.items():
        if only and not chosen & {*named, kind}:
            continue
        shapes = {name: fixtures.pressed(press, bench, parts, long.LENGTH) for name, parts in named.items()}
        report[kind] = long.render_all(press, shapes, folder)
        print("shadows of", kind, report[kind], flush=True)
    listed.write_text(json.dumps(report, indent=1) + "\n")


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(prog="render.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder everything goes to")
    parser.add_argument("--only", nargs="*", help="these pictures alone, and the shadows of their kinds")
    parser.add_argument("--samples", type=int, default=24, help="rays of light to a fine pixel")
    parser.add_argument("--card", action="store_true", help="render on the graphics card, through CUDA")
    parser.add_argument("--no-shadows", action="store_true", help="leave the shadows out")
    options = parser.parse_args(argv)
    unknown = set(options.only or ()) - {*STANDING, *PIECES, *FLAT}
    if unknown:
        parser.error(f"no such thing: {', '.join(sorted(unknown))}")
    Rendered.CARD = options.card
    out = options.out.resolve()
    out.mkdir(parents=True, exist_ok=True)
    on_water = models.LEVEL * C  # a place on the pond, in pixels of the picture from the pond's own ground point, up and right
    places = {name: [u * models.LONG, v * models.BROAD * S + on_water, models.BREATH[0], models.BREATH[1] * S + 1]
              for name, (u, v) in models.BREATHS.items()}  # fmt: skip
    (out / "breaths.json").write_text(json.dumps(places) + "\n")
    stand = {name: [round(x), -round(y * S + on_water)] for name in models.REEDS for x, y in [models.reeds_at(name)]}
    (out / "reeds.json").write_text(json.dumps(stand) + "\n")
    hedges = {piece.name: {"tile": piece.on_its_tile, "low": piece.kind == "hedge_low", "links": piece.links, "long": piece.long,
                           **({"post": piece.post()} if piece.post() else {})} for piece in models.HEDGES.values()}  # fmt: skip
    (out / "hedges.json").write_text(json.dumps(hedges, indent=1) + "\n")
    (out / "times.json").write_text(json.dumps(models.TIMES) + "\n")
    only = set(options.only or ())
    pictures(out, only, options.samples)
    if not options.no_shadows:
        shadows(out, only)


if __name__ == "__main__":
    main()
