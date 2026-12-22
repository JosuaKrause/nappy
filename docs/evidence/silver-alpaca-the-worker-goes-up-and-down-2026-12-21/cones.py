"""Models the row of cones on the road beside a parked repair van, one of them tipped over, and renders it in the game's
eight directions.

    blender --background --factory-startup --threads 4 --python cones.py -- --out DIR

Run by Blender, with nothing installed beside it. The cone, the camera, the light and the lines are the van's
(`work_site.py` and `repair_van.py`, quiet-bunny-sewer-repair-van-real-size), run from their own folder. The row is a
picture of its own beside the van's, `DIR/repair_van_cones/`, with its long shadow. The spot it stands on is on the
edge of the road, beside the middle of van and site: the van heads toward +x, and the road is on its left, at positive
y. What the cones cover of the ground goes to `DIR/cones.json`.
"""

import argparse
import functools
import itertools
import json
import math
import sys
import types
from pathlib import Path

import bpy

sys.dont_write_bytecode = True
VAN = Path(__file__).resolve().parent.parent / "quiet-bunny-sewer-repair-van-real-size-2026-12-21"


def script(path):
    """The van's script as a module, without its closing call of its own `main()`."""
    module = types.ModuleType(path.stem)
    module.__file__ = str(path)
    sys.modules[module.__name__] = module
    exec(compile(path.read_text(encoding="utf-8").removesuffix("main()\n"), str(path), "exec"), module.__dict__)
    return module


repair = script(VAN / "repair_van.py")
site, van, car, mail = repair.site, repair.van, repair.car, repair.mail
Matrix, Vector = site.Matrix, site.Vector

NAME = "repair_van_cones"
SIZE = 0.9  # of the cones of the site: their feet are 7.7 wide then and stay clear of the cars, whose sides pass 9 off
FOOT = 4.3 * SIZE  # half as wide as a foot
AT = FOOT + 0.05  # how far from the edge of the road the middle of a foot is
ENDS = 92.0  # where along van and site, which reach 98 either way, the first and the last cone stand
COUNT = 7
OUT = 8.0  # how far into the road the row may reach at most
TIPPED = 2  # counted from the rear, beside the rear of the van
ASKEW = 4.0  # degrees it is turned out of the row, its tip toward the road
LEAN = math.degrees(math.atan2(3.4, 16.8))  # lying down, a cone rests on its foot's edge and on its tip

CANVASES = van.headings(side=(204, 28, 0), aslant=(152, 118, 0), end=(24, 148, 0))


def spots():
    """Where along the row each cone is: the middle of its foot, or of the tipped one's length."""
    return [-ENDS + 2.0 * ENDS * n / (COUNT - 1) for n in range(COUNT)]


def tipped(root, along, tip):
    """The cone that lies on its side, its tip toward the nose of the van (1) or toward its rear (-1)."""
    before = set(root.children)
    lying = Matrix.Rotation(math.radians(90.0 + LEAN), 4, "Y")
    turned = Matrix.Rotation(math.radians(ASKEW if tip > 0 else 180.0 - ASKEW), 4, "Z")
    place = site.Place(root)
    place.to = turned @ lying @ Matrix.Scale(SIZE, 4)
    site.cone(place, (0.0, 0.0))
    parts = set(root.children) - before
    points = [vertex.co for part in parts for vertex in part.data.vertices]
    middle = (min(point.x for point in points) + max(point.x for point in points)) / 2.0
    near, low = min(point.y for point in points), min(point.z for point in points)
    for part in parts:
        part.data.transform(Matrix.Translation((along - middle, 0.05 - near, -low)))
        part.name = f"{LYING[tip]}_{part.name.split('.')[0]}"
    site.rimmed(root, {f"{LYING[tip]}_{name}" for name in site.STANDING})
    for part in set(root.children) - before:
        part["tip"] = tip


LYING = {1: "ahead", -1: "back"}


def build():
    """The row, with the tipped cone in it twice, once either way; `settled()` hides one of the two."""
    bpy.data.collections.new(car.UNLINED)
    root = bpy.data.objects.new("cones", None)
    bpy.context.collection.objects.link(root)
    for n, along in enumerate(spots()):
        if n != TIPPED:
            place = site.Place(root)
            place.to = Matrix.Translation((along, AT, 0.0)) @ Matrix.Scale(SIZE, 4)
            site.cone(place, (0.0, 0.0))
    site.rimmed(root, site.STANDING)
    for tip in LYING:
        tipped(root, spots()[TIPPED], tip)
    return root


def settled(root):
    """Shows the tipped cone whose tip is toward the viewer: seen from its foot, its foot hides the rest of it."""
    tip = -1 if math.sin(root.rotation_euler.z) > 0.1 else 1
    for part in root.children:
        if "tip" in part and part["tip"] != tip:
            part.hide_render = True


SHOWN, LOWEST = van.cut.shown, site.lowest_row


def shown(root, parts):
    SHOWN(root, parts)
    settled(root)


def lowest_row(root, pitch):
    """What the shadow's script asks for once a direction is set, so here one of the tipped cones is hidden for it."""
    for part in root.children:
        part.hide_render = False
    settled(root)
    return LOWEST(root, pitch)


def footprint():
    """What each cone covers of the ground, seen from above: from where to where along the row, and from the edge of the
    road out."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    points = [
        vertex.co
        for part in build().children
        if part.type == "MESH" and part.name.split(".")[0] != "rim_line"
        for vertex in part.data.vertices
    ]
    boxes = []
    for along in spots():
        near = [point for point in points if abs(point.x - along) < ENDS / (COUNT - 1)]
        boxes.append([round(edge(point[axis] for point in near), 1) for axis in (0, 1) for edge in (min, max)])
    gaps = [round(after[0] - before[1], 1) for before, after in itertools.pairwise(boxes)]
    if max(box[3] for box in boxes) > OUT:
        raise SystemExit(f"the row reaches {max(box[3] for box in boxes)} into the road")
    return {
        "each cone from the rear: from and to along the row, from and to out from the edge of the road": boxes,
        "the tipped one, counted from 0": TIPPED,
        "the widest gap between two, on the ground": max(gaps),
        "the row, long": round(boxes[-1][1] - boxes[0][0], 1),
        "the row, out into the road": max(box[3] for box in boxes),
        "a cone, high": round(max(point.z for point in points), 1),
    }


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="cones.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--scale", type=int, default=16, help="times the game's size it is rendered at (16)")
    options = parser.parse_args(given)
    options.out.mkdir(parents=True, exist_ok=True)
    # The footprint first: it stops before anything is rendered when the row reaches too far.
    (options.out / "cones.json").write_text(json.dumps(footprint(), indent=1) + "\n", encoding="utf-8")
    press = mail.sized()
    car.set_up = mail.lined(car.set_up)
    car.lowest_row, van.cut.shown = lowest_row, shown
    ways = {way: (way, False) for way in CANVASES}
    van.police.long_shadows = functools.partial(press.shadows, van.police, build, ways)
    into = types.SimpleNamespace(out=options.out / NAME, scale=options.scale, blend=None)
    van.render(NAME, build, CANVASES, into)


main()
