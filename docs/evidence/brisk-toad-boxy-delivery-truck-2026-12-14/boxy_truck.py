"""Models the delivery truck, a tall box with a short sloping nose, and renders it in the game's eight directions.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python boxy_truck.py -- --out DIR

It stands on the ground the plain delivery van stands on: as long, as wide, on the same axles. The parts it is put
together from, the camera, the light, the lines and the shadow are those of the plain van (`van.py`, brisk-toad), run
from its own folder; nothing of them is copied. Both its sides are the same, as a delivery truck's are: a door to slide
open on either side of the cab.
"""

import argparse
import sys
from dataclasses import replace
from pathlib import Path

import bpy

sys.dont_write_bytecode = True
PLAIN = Path(__file__).resolve().parent.parent / "brisk-toad-blender-delivery-van-2026-12-14"
sys.path.insert(0, str(PLAIN))

import van  # noqa: E402

car = van.car

# The plain van's length, width, axles and paint, and a box a third higher.
TRUCK = replace(van.police.script(PLAIN / "delivery_van.py", "delivery_van").DELIVERY, height=32.0, hood=14.6)
ROOF_EDGE, VENT, SLATS = "8e9aa8", "525d6b", ("4f5b6b", "64707f")
GLINT = "6f8496"
PARCEL, TAPE, PARCEL_LINE = "b98d5a", "e3c795", "4f3a2c"

# Along the truck from its middle, the nose toward +x: where the windshield starts at the hood and ends under the roof,
# and the sliding door. Over `BROW` the box goes on upright to the roof.
FOOT, TOP, BROW = 16.4, 11.4, TRUCK.height - 4.0
DOOR = (1.6, 10.4)
# The nose is narrower than the box behind it.
NOSE = replace(TRUCK, width=TRUCK.width - 2.0)

# (canvas width, canvas height, empty rows under the drawing).
CANVASES = van.headings(side=(48, 43, 0), aslant=(56, 58, 2), end=(34, 56, 2))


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
    """What is on both sides alike: the sliding door and the rail it hangs on, the skirt, the parcel and the mirror."""
    line, skirt, edge = flat(car.LINE_INSIDE), flat(TRUCK.skirt), flat(ROOF_EDGE)
    rear, sill, high = -TRUCK.nose, car.SILL, TRUCK.height
    for side in (-1.0, 1.0):
        clear = TRUCK.axle - TRUCK.wheel - 0.8
        for along in ((-clear, clear), (rear + 0.9, -TRUCK.axle - TRUCK.wheel - 0.8)):
            van.on_side(TRUCK, root, "skirt", side, along, (sill, sill + 2.6), skirt)
        van.seam(TRUCK, root, side, DOOR, (sill + 2.4, BROW + 0.9), line)
        van.on_side(TRUCK, root, "handle", side, (DOOR[0] + 1.2, DOOR[0] + 2.8), (11.6, 12.8), line)
        van.on_side(TRUCK, root, "rail", side, (rear + 0.9, TOP - 0.4), (high - 2.4, high - 1.2), edge)
        # The one mark on it: a parcel with a strip of tape.
        middle, low, big = -10.0, 12.6, 11.0
        out = (middle - big / 2.0, middle + big / 2.0), (low, low + big)
        van.on_side(TRUCK, root, "parcel_edge", side, *out, flat(PARCEL_LINE), 0.1)
        van.on_side(TRUCK, root, "parcel", side, *((a + 1.0, b - 1.0) for a, b in out), flat(PARCEL), 0.15)
        van.on_side(TRUCK, root, "tape", side, (middle - 1.1, middle + 1.1), (low + 0.5 * big, low + big - 1.0), flat(TAPE), 0.2)
        near, far = sorted((side * (TRUCK.half + 0.2), side * (TRUCK.half + 2.0)))
        up = (TRUCK.hood - 1.0, TRUCK.hood + 3.0)
        car.box("mirror", (FOOT - 0.8, near, up[0]), (FOOT + 0.8, far, up[1]), flat(car.TYRE), root, lined=False)


def ends(root):
    """The lamps, the grille and the bumpers, and at the back the door that rolls up."""
    head, tail, blink = flat(TRUCK.headlamp), flat(TRUCK.tail_lamp), flat(TRUCK.blinker)
    line, skirt, sill, half, nose = flat(car.LINE_INSIDE), flat(TRUCK.skirt), car.SILL, TRUCK.half, TRUCK.nose
    for side in (-1.0, 1.0):
        van.corner_lamp(NOSE, root, 1.0, side, (6.4, 8.6), 1.3, 3.8, head)
        van.corner_lamp(NOSE, root, 1.0, side, (8.6, 10.2), 2.4, 2.6, blink)
        van.corner_lamp(TRUCK, root, -1.0, side, (7.0, 10.6), 1.5, 2.0, tail)
        van.corner_lamp(TRUCK, root, -1.0, side, (10.6, 13.4), 1.5, 2.0, blink)
    car.box("grille", (nose - 1.0, 4.8 - NOSE.half, 6.4), (nose + 0.05, NOSE.half - 4.8, 9.2), flat(car.GLASS_DARK), root, lined=False)
    wide, low, top = half - 3.2, sill + 3.2, TRUCK.height - 3.4
    car.box("frame", (-nose - 0.1, -wide, low), (0.3 - nose, wide, top), line, root, lined=False)
    count = 5
    step = (top - low - 0.8) / count
    for n in range(count):
        z = low + 0.8 + step * n
        car.box("slat", (-nose - 0.2, 0.8 - wide, z), (0.3 - nose, wide - 0.8, z + step), flat(SLATS[n % 2]), root, lined=False)
    for x, out, across in ((nose, 1.0, NOSE.half), (-nose, -1.0, half)):
        near, far = sorted((x - out * 2.6, x + out * 0.6))
        car.box("bumper", (near, -across - 0.15, sill + 0.2), (far, across + 0.15, sill + 2.9), skirt, root, lined=False)


def build():
    """Builds the truck and hands back its root, which carries its heading. Its right side is at negative y."""
    bpy.data.collections.new(car.UNLINED)
    root = bpy.data.objects.new("truck", None)
    bpy.context.collection.objects.link(root)
    for part in (bodies, roof, glass, sides, ends):
        part(root)
    return root


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="boxy_truck.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--scale", type=int, default=16, help="times the game's size (16)")
    parser.add_argument("--blend", type=Path, help="also save the scene as this .blend file")
    van.render("boxy_truck", build, CANVASES, parser.parse_args(given))


main()
