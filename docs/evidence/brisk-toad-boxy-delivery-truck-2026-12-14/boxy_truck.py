"""Models the delivery truck, a tall box with a short sloping nose, and renders it in the game's eight directions.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python boxy_truck.py -- --out DIR

It stands on the ground the plain delivery van stands on: as long, as wide, on the same axles. The parts it is put
together from, the camera, the light, the lines and the shadow are those of the plain van (`van.py`, brisk-toad), run
from its own folder; nothing of them is copied. A door slides open on either side of the cab, and the rear stands open
on the dark inside.

`--side` says what is on the sides of the box: nothing, `clean`; sprayed shapes in two colors, others on the right than
on the left and none of them a letter, `sprayed`; or a parcel as its one mark, `parcel`.
"""

import argparse
import itertools
import math
import sys
from dataclasses import replace
from pathlib import Path

import bpy

sys.dont_write_bytecode = True
PLAIN = Path(__file__).resolve().parent.parent / "brisk-toad-blender-delivery-van-2026-12-14"
sys.path.insert(0, str(PLAIN))

import van  # noqa: E402

car = van.car

# The plain van's length, width, axles and paint, and a box two fifths higher.
TRUCK = replace(van.police.script(PLAIN / "delivery_van.py", "delivery_van").DELIVERY, height=34.0, hood=14.6)
ROOF_EDGE, VENT, INSIDE, FLOOR = "8e9aa8", "525d6b", "141419", "3a3a42"
GLINT = "6f8496"
PARCEL, TAPE, PARCEL_LINE = "b98d5a", "e3c795", "4f3a2c"
PINK, MINT = "c4708f", "9fcab0"

# The sprayed shapes of each side, the last over the first: a color, how broad the stroke is, and the way the can went,
# each point so far along the truck and so high over the ground. 1 is its left side, -1 its right, the one it shows
# heading east. Each side is a cloud of one color and a scribble of the other to and fro over it: strokes that stand
# upright one beside the other read as letters at the game's size, and a scribble does not.
SPRAYED = {
    -1.0: (
        (MINT, 8.4, ((-16.6, 16.4), (-11.0, 20.0), (-4.6, 17.4))),
        (MINT, 6.4, ((-13.4, 23.4), (-6.4, 24.0))),
        (
            PINK,
            2.2,
            ((-20.0, 22.0), (-5.0, 25.5), (-18.0, 18.2), (-1.4, 21.5), (-15.0, 14.2), (2.6, 17.2)),
        ),
        (PINK, 1.2, ((-12.0, 15.0), (-12.0, 9.8))),
        (PINK, 1.2, ((-3.4, 16.4), (-3.4, 11.6))),
    ),
    1.0: (
        (PINK, 7.6, ((-15.4, 20.6), (-9.4, 17.8))),
        (PINK, 5.4, ((-5.0, 21.4), (-9.6, 22.8))),
        (MINT, 2.0, ((-19.6, 17.4), (-6.0, 24.4), (-16.4, 15.2), (-1.6, 21.6), (-11.4, 13.6), (3.4, 17.8))),
        (MINT, 1.2, ((-8.0, 15.0), (-8.0, 10.4))),
    ),
}

# Along the truck from its middle, the nose toward +x: where the windshield starts at the hood and ends under the roof,
# and the sliding door. Over `BROW` the box goes on upright to the roof.
FOOT, TOP, BROW = 16.4, 11.4, TRUCK.height - 4.0
DOOR = (1.6, 10.4)
# The nose is narrower than the box behind it.
NOSE = replace(TRUCK, width=TRUCK.width - 2.0)

# (canvas width, canvas height, empty rows under the drawing).
CANVASES = van.headings(side=(48, 45, 0), aslant=(56, 60, 2), end=(34, 58, 2))


def flat(code):
    return car.material(code, code, flat=True)


def quad(points, stuff, root, lift=0.12):
    """A flat thing with any four corners, a little proud of the face it lies on."""
    return van.unlined(car.pane("quad", points, stuff, root, lift))


def bodies(root):
    """The box and the nose, each one skin, with the wheels under them."""
    paint, tire, hub = car.material("paint", TRUCK.paint), flat(car.TYRE), flat(car.HUB)
    rear, half, high, sill = -TRUCK.nose, TRUCK.half, TRUCK.height, car.SILL

    def box(front, height, inset=0.0):
        return car.plan(front, rear + inset, half - inset, 0.9, height)

    def nose(front, height, inset=0.0):
        return car.plan(front, 4.0, NOSE.half - inset, 1.7, height)

    rings = [box(FOOT, sill), box(FOOT, TRUCK.hood), box(TOP, BROW), box(TOP, high - 0.6), box(TOP - 0.5, high, 0.5)]
    skins = [car.loft("body", rings, paint, root)]
    tip = TRUCK.nose
    rings = [nose(tip - 0.6, sill, 0.4), nose(tip, sill + 1.4), nose(tip - 0.4, 10.6), nose(FOOT, TRUCK.hood, 0.5)]
    skins.append(car.loft("snout", rings, paint, root))
    for x in (TRUCK.axle, -TRUCK.axle):
        # As in the plain van: the arches go through from side to side, and the dark behind the wheels has no lines.
        arch = car.disc("arch", x, -half - 2.0, half + 2.0, TRUCK.wheel, TRUCK.wheel + 0.6, tire, root)
        arch.hide_render = True
        for skin in skins:
            opening = skin.modifiers.new("arch", "BOOLEAN")
            opening.operation, opening.solver, opening.object = "DIFFERENCE", "EXACT", arch
            opening.material_mode = "TRANSFER"
        car.disc("well", x, 3.4 - half, half - 3.4, TRUCK.wheel, TRUCK.wheel + 0.5, tire, root, lined=False)
        for side in (-1.0, 1.0):
            inside, outside = side * (half - 3.4), side * (half + 0.9)
            car.disc("wheel", x, inside, outside, TRUCK.wheel, TRUCK.wheel, tire, root, lined=False)
            car.disc("hub", x, outside, outside + side * 0.1, TRUCK.wheel, TRUCK.wheel * 0.45, hub, root, lined=False)


def roof(root):
    """A sunk deck with a raised edge all round it, ribs across it, and a vent at the back."""
    edge, half, high = flat(ROOF_EDGE), TRUCK.half - 0.5, TRUCK.height
    rear, front, wide = 0.5 - TRUCK.nose, TOP - 0.6, 1.5
    deck = [(rear, -half), (front, -half), (front, half), (rear, half)]
    quad([(x, y, high) for x, y in deck], car.material("roof", TRUCK.roof), root, lift=0.05)
    for low, far in (
        ((rear, -half), (front, wide - half)),
        ((rear, half - wide), (front, half)),
        ((rear, -half), (rear + wide, half)),
        ((front - wide, -half), (front, half)),
    ):
        car.box("rim", (*low, high), (*far, high + 0.5), edge, root, lined=False)
    ribs = flat(TRUCK.ribs)
    for x in (-5.0, 0.2, 5.4):
        car.box("rib", (x - 0.5, wide - half, high), (x + 0.5, half - wide, high + 0.1), ribs, root, lined=False)
    car.box("vent", (-17.0, -5.0, high), (-9.6, 5.0, high + 1.2), flat(VENT), root, lined=False)
    car.box("lid", (-15.8, -3.6, high + 1.2), (-10.8, 3.6, high + 2.0), edge, root, lined=False)


def glass(root):
    """The flat windshield with two streaks of light on it, and the windows of the doors."""
    dark, glint = flat(TRUCK.glass), flat(GLINT)
    lean = (FOOT - TOP) / (BROW - TRUCK.hood)

    def windshield(across, up):
        """A point on the windshield: -1 to 1 across it, 0 to 1 up it."""
        z = TRUCK.hood + (BROW - TRUCK.hood) * up
        return FOOT - lean * (z - TRUCK.hood), across * (TRUCK.half - 1.5), z

    car.pane("windshield", [windshield(*at) for at in ((-1, 0.05), (1, 0.05), (1, 0.97), (-1, 0.97))], dark, root)
    for start, wide in ((-0.62, 0.36), (-0.12, 0.14)):
        streak = ((start, 0.05), (start + wide, 0.05), (start + wide + 0.42, 0.97), (start + 0.42, 0.97))
        quad([windshield(*at) for at in streak], glint, root, lift=0.16)
    low, top = TRUCK.hood + 0.6, BROW - 0.6
    for side in (-1.0, 1.0):
        van.on_side(TRUCK, root, "door_window", side, (DOOR[0] + 1.4, DOOR[1] - 1.4), (low, top), dark)


def sides(root):
    """What is on both sides alike: the sliding door, the light edge of the roof, the skirt and the mirror."""
    line, skirt, edge = flat(car.LINE_INSIDE), flat(TRUCK.skirt), flat(ROOF_EDGE)
    rear, sill, high = -TRUCK.nose, car.SILL, TRUCK.height
    for side in (-1.0, 1.0):
        clear = TRUCK.axle - TRUCK.wheel - 0.8
        for along in ((-clear, clear), (rear + 0.9, -TRUCK.axle - TRUCK.wheel - 0.8)):
            van.on_side(TRUCK, root, "skirt", side, along, (sill, sill + 2.6), skirt)
        van.seam(TRUCK, root, side, DOOR, (sill + 2.4, BROW + 0.9), line)
        van.on_side(TRUCK, root, "handle", side, (DOOR[0] + 1.2, DOOR[0] + 2.8), (11.6, 12.8), line)
        van.on_side(TRUCK, root, "rail", side, (rear + 0.9, TOP - 0.4), (high - 2.4, high - 1.2), edge)
        near, far = sorted((side * (TRUCK.half + 0.2), side * (TRUCK.half + 2.0)))
        up = (TRUCK.hood - 1.0, TRUCK.hood + 3.0)
        car.box("mirror", (FOOT - 0.8, near, up[0]), (FOOT + 0.8, far, up[1]), flat(car.TYRE), root, lined=False)


def stroke(way, reach):
    """What a spray can leaves on its way: a round dot at every point, and a band from each to the next."""
    for x, z in way:
        turns = [math.tau * n / 16 for n in range(16)]
        yield [(x + reach * math.cos(turn), z + reach * math.sin(turn)) for turn in turns]
    for (x0, z0), (x1, z1) in itertools.pairwise(way):
        share = reach / math.hypot(x1 - x0, z1 - z0)
        dx, dz = (z0 - z1) * share, (x1 - x0) * share
        yield [(x0 + dx, z0 + dz), (x1 + dx, z1 + dz), (x1 - dx, z1 - dz), (x0 - dx, z0 - dz)]


def marks(root, worn):
    """What is on the sides of the box."""
    for side in (-1.0, 1.0):
        if worn == "parcel":
            middle, low, big = -10.0, 12.6, 11.0
            out = (middle - big / 2.0, middle + big / 2.0), (low, low + big)
            van.on_side(TRUCK, root, "parcel_edge", side, *out, flat(PARCEL_LINE), 0.1)
            van.on_side(TRUCK, root, "parcel", side, *((a + 1.0, b - 1.0) for a, b in out), flat(PARCEL), 0.15)
            tape = (middle - 1.1, middle + 1.1), (low + 0.5 * big, low + big - 1.0)
            van.on_side(TRUCK, root, "tape", side, *tape, flat(TAPE), 0.2)
        elif worn == "sprayed":
            for layer, (color, broad, way) in enumerate(SPRAYED[side]):
                for corners in stroke(way, broad / 2.0):
                    points = [(x, side * (TRUCK.half + 0.02), z) for x, z in corners]
                    quad(points, flat(color), root, lift=0.06 + 0.02 * layer)


def ends(root):
    """The lamps, the grille and the bumpers, and the open rear, its door rolled up under the roof."""
    head, tail, blink = flat(TRUCK.headlamp), flat(TRUCK.tail_lamp), flat(TRUCK.blinker)
    line, skirt, sill, half, nose = flat(car.LINE_INSIDE), flat(TRUCK.skirt), car.SILL, TRUCK.half, TRUCK.nose
    for side in (-1.0, 1.0):
        van.corner_lamp(NOSE, root, 1.0, side, (6.4, 8.6), 1.3, 3.8, head)
        van.corner_lamp(NOSE, root, 1.0, side, (8.6, 10.2), 2.4, 2.6, blink)
        van.corner_lamp(TRUCK, root, -1.0, side, (7.0, 10.6), 1.5, 2.0, tail)
        van.corner_lamp(TRUCK, root, -1.0, side, (10.6, 13.4), 1.5, 2.0, blink)
    car.box(
        "grille",
        (nose - 1.0, 4.8 - NOSE.half, 6.4),
        (nose + 0.05, NOSE.half - 4.8, 9.2),
        flat(car.GLASS_DARK),
        root,
        lined=False,
    )
    wide, low, top = half - 2.4, sill + 3.6, TRUCK.height - 4.6

    def rear(name, across, up, stuff, proud):
        car.box(name, (-nose - proud, across[0], up[0]), (0.3 - nose, across[1], up[1]), stuff, root, lined=False)

    rear("frame", (-wide - 0.9, wide + 0.9), (low - 0.4, top + 0.9), line, 0.06)
    rear("inside", (-wide, wide), (low, top), flat(INSIDE), 0.1)
    rear("floor", (-wide, wide), (low, low + 2.4), flat(FLOOR), 0.14)
    rear("rolled_door", (-wide, wide), (top - 2.2, top), flat(VENT), 0.14)
    # Two parcels left standing in it.
    for across, high, color in (((-7.6, -1.4), 7.4, PARCEL), ((-0.4, 4.4), 4.8, TAPE)):
        rear("load", across, (low + 1.2, low + 1.2 + high), flat(color), 0.2)
    # The small lamps along the top edge: red behind, three in the middle and one round each corner, and amber in front.
    for y in (-3.4, 0.0, 3.4):
        rear("top_lamp", (y - 0.9, y + 0.9), (TRUCK.height - 2.8, TRUCK.height - 1.2), tail, 0.14)
    for side in (-1.0, 1.0):
        van.corner_lamp(TRUCK, root, -1.0, side, (TRUCK.height - 2.8, TRUCK.height - 1.2), 1.6, 1.8, tail)
        van.on_side(
            TRUCK, root, "top_lamp", side, (TOP - 2.4, TOP - 0.8), (TRUCK.height - 2.8, TRUCK.height - 1.2), blink, 0.2
        )
    for x, out, across in ((nose, 1.0, NOSE.half), (-nose, -1.0, half)):
        near, far = sorted((x - out * 2.6, x + out * 0.6))
        car.box(
            "bumper", (near, -across - 0.15, sill + 0.2), (far, across + 0.15, sill + 2.9), skirt, root, lined=False
        )


def build(worn="clean"):
    """Builds the truck with that on its sides and hands back its root, which carries its heading. Right is -y."""
    bpy.data.collections.new(car.UNLINED)
    root = bpy.data.objects.new("truck", None)
    bpy.context.collection.objects.link(root)
    for part in (bodies, roof, glass, sides, ends):
        part(root)
    marks(root, worn)
    return root


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="boxy_truck.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--scale", type=int, default=16, help="times the game's size (16)")
    parser.add_argument("--blend", type=Path, help="also save the scene as this .blend file")
    parser.add_argument(
        "--side", choices=("clean", "sprayed", "parcel"), default="clean", help="the box's sides (clean)"
    )
    options = parser.parse_args(given)
    van.render("boxy_truck", lambda: build(options.side), CANVASES, options)


main()
