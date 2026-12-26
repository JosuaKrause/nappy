"""Models the row of cones on the road beside a parked repair van, one of them tipped over, and renders it in the game's
eight directions.

    blender --background --factory-startup --threads 4 --python cones.py -- --out DIR

Run by Blender, with nothing installed beside it. The cone, the camera, the light and the lines are the van's
(`work_site.py` and `repair_van.py`, quiet-bunny-sewer-repair-van-real-size), run from their own folder. The row is a
picture of its own beside the van's, `DIR/repair_van_cones/`, with its long shadow. The spot it stands on is on the
edge of the road, beside the middle of van and site: the van heads toward +x, and the road is on its left, at positive
y. The tipped cone lies along the row where the van heads right or left. In the other six directions it lies across the
row, its tip toward the curb and the van. It is the third from the rear, and heading down the screen the fourth. What
the cones cover of the ground goes to `DIR/cones.json`.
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
TIPPED_DOWN = 3  # heading down the screen, where the tip of the other would meet the van's mirror in the picture
UP = "up"  # how a cone stands
ALONG, ACROSS = "ahead", "curb"  # the two ways one lies: its tip toward the van's nose, or toward the curb and the van
# Degrees its tip is turned from the way the van heads. A quarter turn apart, so that it looks the same on both streets:
# heading up it is the cone of the view heading right, and heading down the one of the view heading left.
TURNED = {ALONG: 4.0, ACROSS: 4.0 - 90.0}
LEAN = math.degrees(math.atan2(3.4, 16.8))  # lying down, a cone rests on its foot's edge and on its tip

CANVASES = van.headings(side=(204, 28, 0), aslant=(152, 118, 0), end=(24, 148, 0))


def spots():
    """Where along the row each cone is: the middle of its foot, or of the tipped one's length."""
    return [-ENDS + 2.0 * ENDS * n / (COUNT - 1) for n in range(COUNT)]


def kept(root, before, n, way):
    """Marks what has been added since as cone `n` in this way, and draws the line round it."""
    for part in set(root.children) - before:
        part.name = f"{way}{n}_{part.name.split('.')[0]}"
    site.rimmed(root, {f"{way}{n}_{name}" for name in site.STANDING})
    for part in set(root.children) - before:
        part["cone"], part["way"] = n, way


def upright(root, n):
    before = set(root.children)
    place = site.Place(root)
    place.to = Matrix.Translation((spots()[n], AT, 0.0)) @ Matrix.Scale(SIZE, 4)
    site.cone(place, (0.0, 0.0))
    kept(root, before, n, UP)


def tipped(root, n, way):
    """The cone that lies on its side, one of the two ways."""
    before = set(root.children)
    lying = Matrix.Rotation(math.radians(90.0 + LEAN), 4, "Y")
    turned = Matrix.Rotation(math.radians(TURNED[way]), 4, "Z")
    place = site.Place(root)
    place.to = turned @ lying @ Matrix.Scale(SIZE, 4)
    site.cone(place, (0.0, 0.0))
    parts = set(root.children) - before
    points = [vertex.co for part in parts for vertex in part.data.vertices]
    middle = (min(point.x for point in points) + max(point.x for point in points)) / 2.0
    # Along the row it lies at the curb like the others; across it, its foot ends where theirs do, away from the cars.
    out = 0.05 - min(point.y for point in points) if way == ALONG else AT + FOOT - max(point.y for point in points)
    low = min(point.z for point in points)
    for part in parts:
        part.data.transform(Matrix.Translation((spots()[n] - middle, out, -low)))
    kept(root, before, n, way)


def build():
    """Every cone of the row upright, and the ones that lie in some view. `settled()` hides what a view has not got."""
    bpy.data.collections.new(car.UNLINED)
    root = bpy.data.objects.new("cones", None)
    bpy.context.collection.objects.link(root)
    for n in range(COUNT):
        upright(root, n)
    for n, way in ((TIPPED, ALONG), (TIPPED, ACROSS), (TIPPED_DOWN, ACROSS)):
        tipped(root, n, way)
    return root


def lies(turned):
    """Which cone lies in the view with this heading, in radians, and which way. Along a row that runs up the screen it
    would be seen end on, and look like a cone that stands on its head."""
    if abs(math.sin(turned)) < 0.1:
        return TIPPED, ALONG
    return TIPPED_DOWN if math.sin(turned) < -0.9 else TIPPED, ACROSS


def there(part, lying):
    """Whether this part is in the picture when that cone lies that way."""
    return part["way"] == (lying[1] if part["cone"] == lying[0] else UP)


def settled(root):
    for part in root.children:
        if not there(part, lies(root.rotation_euler.z)):
            part.hide_render = True


SHOWN, LOWEST = van.cut.shown, site.lowest_row


def shown(root, parts):
    SHOWN(root, parts)
    settled(root)


def lowest_row(root, pitch):
    """What the shadow's script asks for once a direction is set, so what that direction has not got is hidden, and
    counts for nothing: a tip that lies over the curb reaches lower than the row."""
    for part in root.children:
        part.hide_render = False
    settled(root)
    return LOWEST(types.SimpleNamespace(children=[part for part in root.children if not part.hide_render]), pitch)


def footprint():
    """What each cone covers of the ground, seen from above: from where to where along the row, and from the edge of the
    road out, less than nothing being the sidewalk. Once for each row there is."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    parts = [part for part in build().children if part.type == "MESH" and part.name.split(".")[0] != "rim_line"]
    made = {}
    views = {"the van heading right or left": 0.0, "heading down": -90.0, "heading any other way": 90.0}
    for view, heading in views.items():
        lying = lies(math.radians(heading))
        boxes, high = [], 0.0
        for n in range(COUNT):
            points = [v.co for part in parts if part["cone"] == n and there(part, lying) for v in part.data.vertices]
            boxes.append([round(edge(point[axis] for point in points), 1) for axis in (0, 1) for edge in (min, max)])
            high = max(high, *(point.z for point in points))
        if max(box[3] for box in boxes) > OUT:
            raise SystemExit(f"the row reaches {max(box[3] for box in boxes)} into the road")
        gaps = [round(after[0] - before[1], 1) for before, after in itertools.pairwise(boxes)]
        made[view] = {
            "the tipped one, counted from 0 at the rear": lying[0],
            "each cone from the rear: from and to along the row, from and to out from the edge of the road": boxes,
            "the widest gap between two, on the ground": max(gaps),
            "the row, long": round(boxes[-1][1] - boxes[0][0], 1),
            "the row, out into the road": max(box[3] for box in boxes),
            "the row, back over the curb": max(0.0, -min(box[2] for box in boxes)),
            "a cone, high": round(high, 1),
        }
    return made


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
