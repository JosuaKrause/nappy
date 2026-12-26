"""Models the delivery van as long and as high as a real one and renders it at the size of the people.

    blender --background --factory-startup --python long_van.py -- --out DIR

Run by Blender. The people and the houses are 25 pixels a metre, and so is this van: 5.6 m long, 2.5 m high and 2.2 m
wide over its tires, where the planned one is 3.4 m long, 1.8 m high and 2 m wide. The pieces are those of `van.py`
(brisk-toad), the render and its shadow those of `sized.py` (how-big-the-vehicles-are); here are the measures, a hood in
front of the windshield, the doors of the cab with their handles, and the doors of the hold.
"""

import argparse
import itertools
import math
import sys
from dataclasses import dataclass
from pathlib import Path

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(EVIDENCE / "brisk-toad-blender-delivery-van-2026-12-14"))

import van  # noqa: E402
from mathutils import Vector  # noqa: E402

METRE = 25.0 / 1.9  # in the model's pixels, which are rendered 1.9 times as large


@dataclass(frozen=True)
class LongVan(van.Van):
    @property
    def windshield(self):
        return self.nose - 0.72 * METRE, self.nose - 1.28 * METRE


DELIVERY = LongVan(
    length=5.6 * METRE,
    width=27.0,
    height=2.5 * METRE,
    axle=1.72 * METRE,
    hood=1.22 * METRE,
    cab=2.0 * METRE,
    corner=1.5,
    paint="707f92",
    roof="7d8a9a",
    ribs="6f7c8c",
    skirt="221f28",
    glass="2f3742",
    rear_window="141419",
    headlamp="e8ddc8",
    tail_lamp="c4503c",
    blinker="e8b64a",
)
REFLECTION, CREASE = "aeb8c2", "4e5866"
LEFT, RIGHT = 1.0, -1.0
CANVASES = van.headings(side=(78, 48, 0), aslant=(80, 80, 2), end=(38, 80, 2))


CUT, BACK = 2.0, 0.9  # how broad the cut corners of the nose and the tail are, and how far they stand back


def hull(root, stuff):
    """The body as its outline from the side, drawn out across: every face is flat, so that no line is drawn inside one.

    The outline stands a little back at both sides, the same at every height, which keeps the cut corners flat too."""
    car, body = van.car, DELIVERY
    nose, sill, (foot, top) = body.nose, car.SILL, body.windshield
    front = [
        (nose - 0.7, sill),
        (nose, sill + 1.6),
        (nose - 0.35, 0.93 * METRE),
        (foot, body.hood),
        (top, body.height - 1.2),
    ]
    rear = [(0.5 - nose, body.height - 1.2), (-nose, sill)]
    spots = []
    for y, back in ((-body.half, BACK), (CUT - body.half, 0.0), (body.half - CUT, 0.0), (body.half, BACK)):
        spots += [(x - back, y, z) for x, z in front] + [(x + back, y, z) for x, z in rear]
    count = len(front) + len(rear)
    faces = [tuple(range(count)), tuple(range(3 * count, 4 * count))]
    for strip in range(3):
        for i in range(count):
            near, far = strip * count + i, strip * count + (i + 1) % count
            faces.append((near, far, far + count, near + count))
    return car.add("body", spots, faces, stuff, root)


def lines(root):
    """Dark beams along the folds of the body: across it at the nose, the foot and the top of the windshield and the end
    of the roof, and along both its sides."""
    car, body = van.car, DELIVERY
    dark, (foot, top) = car.material("fold", car.LINE_INSIDE, flat=True), body.windshield
    folds = [
        (body.nose - 0.35, 0.93 * METRE, 1),
        (foot, body.hood, 1),
        (top, body.height - 1.2, 1),
        (0.5 - body.nose, body.height - 1.2, -1),
    ]
    half = body.half
    paths = [
        [(x - way * BACK, -half, z), (x, CUT - half, z), (x, half - CUT, z), (x - way * BACK, half, z)]
        for x, z, way in folds
    ]
    for y in (-half, half):
        paths.append([(x - way * BACK, y, z) for x, z, way in folds] + [(BACK - body.nose, y, 5.8)])
    for path in paths:
        for one, other in itertools.pairwise(path):
            beam(root, Vector(one), Vector(other), dark)


def beam(root, one, other, stuff, thick=0.19):
    along = (other - one).normalized()
    side = along.cross(Vector((0.31, 0.52, 0.79))).normalized()
    up = along.cross(side)
    spots = [
        end + thick * (math.cos(turn) * side + math.sin(turn) * up)
        for end in (one, other)
        for turn in (math.tau * n / 8 for n in range(8))
    ]
    faces = [(n, (n + 1) % 8, 8 + (n + 1) % 8, 8 + n) for n in range(8)] + [tuple(range(8)), tuple(range(8, 16))]
    van.unlined(van.car.add("fold", spots, faces, stuff, root))


def built():
    """The van of `van.py` with this body, its doors' windows set to it, and headlamps with the blinker outside."""
    car, lamp = van.car, van.corner_lamp
    loft, pane = car.loft, car.pane

    def skin(name, rings, stuff, root):
        return hull(root, stuff) if name == "body" else loft(name, rings, stuff, root)

    def window(name, corners, stuff, root, *rest):
        if name == "door_window":
            rear, low, high, over = corners
            corners = [rear, (low[0] - BACK, *low[1:]), (high[0] - BACK, *high[1:]), over]
        return pane(name, corners, stuff, root, *rest)

    def lit(body, root, out, side, up, deep, broad, stuff):
        if out > 0.0 and up[0] > 8.0:  # the blinker wraps round the corner, a little proud of the headlamp
            near, far = sorted((side * (body.half - 1.5), side * (body.half + 0.2)))
            return car.box(
                "lamp", (body.nose - 3.3, near, 7.0), (body.nose + 0.12, far, 10.6), stuff, root, lined=False
            )
        if out > 0.0:
            up, deep, broad = (7.0, 10.6), 1.0, 5.0
        return lamp(body, root, out, side, up, deep, broad, stuff)

    car.loft, car.pane, van.corner_lamp = skin, window, lit
    try:
        root = van.build(DELIVERY)
    finally:
        car.loft, car.pane, van.corner_lamp = loft, pane, lamp
    closed(root)
    lines(root)
    return root


def closed(root):
    """The body with no arches cut through it and its lines laid on as thin beams: the line tool draws hidden edges
    through the hood. What is dark behind a wheel lies on the side instead, down to the sill."""
    car, body = van.car, DELIVERY
    dark, reach = car.material("arch", car.TYRE, flat=True), body.wheel + 0.6
    for part in list(root.children):
        if part.name.startswith("body"):
            part.modifiers.clear()
            van.unlined(part)
        elif part.name.startswith("door_window"):
            van.unlined(part)
    low = math.asin((car.SILL - body.wheel) / reach)
    turns = [low + (math.pi - 2 * low) * n / 24 for n in range(25)]
    for x in (body.axle, -body.axle):
        for side in (LEFT, RIGHT):
            y = side * (body.half + 0.06)
            rim = [(x + reach * math.cos(turn), y, body.wheel + reach * math.sin(turn)) for turn in turns]
            van.unlined(car.add("arch_dark", rim, [tuple(range(len(rim)))], dark, root))


def build():
    root = built()
    car = van.car
    dark, bar = car.material("mesh", car.GLASS_DARK, flat=True), car.material("bar", "8b98a8", flat=True)
    nose, broad = DELIVERY.nose, DELIVERY.half - 5.6
    car.box("grille", (nose - 1.0, -broad, 6.8), (nose + 0.1, broad, 10.8), dark, root, lined=False)
    car.box("grille_bar", (nose - 1.0, -broad, 8.4), (nose + 0.16, broad, 9.2), bar, root, lined=False)
    line = car.material("door", car.LINE_INSIDE, flat=True)
    pale, crease = car.material("pale", REFLECTION, flat=True), car.material("crease", CREASE, flat=True)
    rail = car.material("handle", "221f28", flat=True)
    top, floor, belt = DELIVERY.height - 2.0, car.SILL + 2.8, DELIVERY.hood - 0.9
    behind = DELIVERY.cab_seam[0]
    front, over = DELIVERY.windshield[0] - 2.6, 2.0 * DELIVERY.wheel + 1.4
    for side in (LEFT, RIGHT):
        # The cab's door: its front edge down to the wheel, its foot behind the wheel, and its handle.
        van.on_side(DELIVERY, root, "seam", side, (front, front + 0.7), (over, belt), line, proud=0.1)
        van.on_side(
            DELIVERY,
            root,
            "seam",
            side,
            (behind, DELIVERY.axle - DELIVERY.wheel - 1.0),
            (floor, floor + 0.7),
            line,
            proud=0.1,
        )
        van.on_side(DELIVERY, root, "handle", side, (behind + 1.6, behind + 4.0), (belt - 2.6, belt - 1.5), rail)
        # A crease at the height of the windows' sill, the whole hold long.
        van.on_side(
            DELIVERY, root, "crease", side, (3.0 - DELIVERY.nose, behind - 1.2), (belt - 4.4, belt - 3.6), crease
        )
    # The right has the sliding door of the hold, its handle, the light along its top and the rail it slides back on.
    door = (behind - 1.3 * METRE, DELIVERY.cab_seam[1])
    van.seam(DELIVERY, root, RIGHT, door, (floor, top), line)
    van.on_side(DELIVERY, root, "reflection", RIGHT, (door[0] + 1.8, door[1] - 2.0), (top - 3.0, top - 1.8), pale)
    van.on_side(DELIVERY, root, "handle", RIGHT, (door[1] - 4.2, door[1] - 1.8), (belt - 2.6, belt - 1.5), rail)
    # The left has three pressed panels.
    ends = [3.4 - DELIVERY.nose, behind - 1.6]
    wide = (ends[1] - ends[0] - 2 * 1.4) / 3
    for n in range(3):
        x = ends[0] + n * (wide + 1.4)
        van.seam(DELIVERY, root, LEFT, (x, x + wide), (belt - 1.4, top - 1.0), crease)
    # The windows of the doors at the back begin at the height of the cab's.
    for part in root.children:
        if part.name.startswith("rear_window"):
            for vertex in part.data.vertices:
                vertex.co.z = max(vertex.co.z, belt)
    for side in (LEFT, RIGHT):
        near, far = sorted((side * 1.2, side * 2.2))
        car.box(
            "handle",
            (-DELIVERY.nose - 0.15, near, belt - 4.6),
            (0.3 - DELIVERY.nose, far, belt - 1.8),
            rail,
            root,
            lined=False,
        )
    return root


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="long_van.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--scale", type=int, default=16, help="times the game's size it is rendered at (16)")
    parser.add_argument("--blend", type=Path, help="also save the scene as this .blend file")
    options = parser.parse_args(given)
    options.out = options.out.resolve()
    (options.out / "shadow").mkdir(parents=True, exist_ok=True)
    (options.out / "passes").mkdir(parents=True, exist_ok=True)
    namespace = {"__file__": str(EVIDENCE / "how-big-the-vehicles-are-2026-12-14" / "sized.py"), "__name__": "sized"}
    text = Path(namespace["__file__"]).read_text(encoding="utf-8").removesuffix("main()\n")
    exec(compile(text, namespace["__file__"], "exec"), namespace)
    namespace["OTHERS"]["delivery_van"] = Path(__file__).resolve()
    options.size, options.view = 1.9, None
    namespace["vehicle"]("delivery_van", options)


main()
