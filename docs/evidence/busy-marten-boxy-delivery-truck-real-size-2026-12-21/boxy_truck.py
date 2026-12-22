"""Models the boxy delivery truck at the mail truck's scale and renders it in the game's eight directions.

    blender --background --factory-startup --python boxy_truck.py -- --out DIR

Run by Blender, with nothing installed beside it. The people and the houses are 25 pixels a metre and so is the truck:
a unit here is a pixel of the game. Its nose is toward +x and its left side at positive y. It is the truck of
brisk-toad-boxy-delivery-truck made again, as large as people need it: a tall plain box, a flat windshield over a short
steep nose narrower than the box, square lamps round the corners, a sliding door at the cab, and the back open on a
room with shelves and parcels in which a person stands.

Its paint is the delivery van's (`delivery_van.py`), the daylight in the room and the colors there are the first boxy
truck's (`boxy_truck.py` of 2026-12-14), and the camera, the light, the lines, the way a body is cut, the cab behind
the glass, the wheels and the long shadow are the mail truck's (`mail_truck.py`), each run from its own folder.
"""

import argparse
import json
import math
import sys
import types
from pathlib import Path

import bpy

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(EVIDENCE / "brisk-toad-blender-delivery-van-2026-12-14"))

import van  # noqa: E402

car = van.car
mail = van.police.script(EVIDENCE / "brisk-toad-a-mail-truck-2026-12-19" / "mail_truck.py", "mail_truck")
first = van.police.script(EVIDENCE / "brisk-toad-boxy-delivery-truck-2026-12-14" / "boxy_truck.py", "first_truck")
METRE, HALF = mail.METRE, mail.HALF  # as wide as the mail truck's box: 54.4 pixels, 2.18 m
LEFT, RIGHT = 1.0, -1.0
PAINTS, LIGHT = first.TRUCK, first.INSIDES[first.INSIDE_LIGHT]

# Its measures. The bumpers reach from -74 to 74: 148 pixels, 5.92 m. The roof is 80 high: 3.20 m.
NOSE, TAIL, SILL, HIGH = 74.0, -71.5, 10.6, 80.0
FOOT, TOP, HOOD, BROW = 58.0, 49.5, 40.0, 70.5  # where the windshield starts and ends along it, and how high
SNOUT, TIP, HOOD_FRONT = HALF - 2.0, NOSE - 2.0, 29.5  # the nose: half as wide, its front, how high it is there
AXLES, WHEEL = (57.0, -38.0), mail.WHEEL
MIRROR = mail.MIRROR
DOOR, STEP, LINTEL = (26.0, 47.0), 12.4, 64.0  # the sliding door of the cab, 0.84 by 2.06 m
WINDOW = (28.0, 44.8), (37.6, 61.6)  # the window in it
# The room in the box: its bulkhead, half as wide, its floor and its ceiling; and the opening behind it.
BULKHEAD, WALL, DECK, CEILING = 14.0, HALF - 1.6, 17.0, 75.0
OPENING, LIFTED = 22.6, 69.5  # half as wide, and the lower edge of the rolled door
CAB = (20.0, 51.0, WALL, DECK, 67.0)
SHELF_DEEP, SHELVES = 12.4, (20.0, 37.0)  # half a metre deep, and how high over the floor the boards lie
REACH = 58.0  # how far in the daylight gets: as deep as one looks into the room from above
BOXED = (AXLES[1] - 12.8, AXLES[1] + 12.8, DECK + 6.4)  # the box in the room over a pair of wheels: from, to, top
# The part of either side with nothing on it, for what somebody sprays there: from, to, foot and top.
FREE = (TAIL + 5.0, DOOR[0] - 1.0, 24.0, HIGH - 5.4)

BROWN, DARK_BROWN, SAND = "ab7f4f", "966b41", "c29c69"
# What is stowed on either side, 1 the left, and on the floor, 0, or a shelf, 1 and 2: how far in each parcel starts,
# its length, width and height, and its color. A pixel is 4 cm. Those on the floor between 21 and 46 stand on the box
# over the wheels.
STOWED = {
    (1, 0): (
        (1.6, 10.0, 11.0, 10.0, BROWN),
        (12.6, 8.0, 10.0, 14.0, DARK_BROWN),
        (22.0, 13.0, 11.0, 8.0, SAND),
        (36.0, 9.0, 10.0, 11.0, BROWN),
        (47.6, 12.0, 11.0, 13.0, DARK_BROWN),
        (61.0, 10.0, 11.0, 9.0, BROWN),
    ),
    (1, 1): (
        (1.4, 8.0, 10.0, 8.0, SAND),
        (10.4, 11.0, 11.0, 11.0, DARK_BROWN),
        (22.6, 7.0, 9.0, 7.0, BROWN),
        (30.6, 12.0, 11.0, 12.0, BROWN),
        (44.0, 9.0, 10.0, 8.0, SAND),
        (54.0, 12.0, 11.0, 10.0, DARK_BROWN),
    ),
    (1, 2): (
        (2.2, 12.0, 11.0, 8.0, BROWN),
        (15.6, 8.0, 9.0, 11.0, SAND),
        (25.0, 13.0, 11.0, 9.0, DARK_BROWN),
        (41.0, 10.0, 10.0, 7.0, BROWN),
    ),
    (-1, 0): (
        (3.0, 8.0, 10.0, 8.0, SAND),
        (12.0, 8.4, 11.0, 12.0, BROWN),
        (22.4, 10.0, 11.0, 11.0, DARK_BROWN),
        (33.6, 11.0, 10.0, 8.0, BROWN),
        (47.4, 11.0, 11.0, 14.0, DARK_BROWN),
        (60.0, 10.0, 11.0, 10.0, SAND),
    ),
    (-1, 1): (
        (1.4, 12.0, 11.0, 11.0, DARK_BROWN),
        (15.0, 7.0, 9.0, 8.0, SAND),
        (23.4, 11.0, 11.0, 10.0, BROWN),
        (36.0, 9.0, 10.0, 12.0, DARK_BROWN),
        (47.0, 12.0, 11.0, 8.0, BROWN),
    ),
    (-1, 2): (
        (5.6, 9.0, 10.0, 7.0, SAND),
        (16.0, 12.0, 11.0, 10.0, DARK_BROWN),
        (32.0, 10.0, 10.0, 8.0, BROWN),
    ),
}
# Out in the aisle: how far in, how far from the middle to the left, length, width, height and color.
AISLE = ((29.0, 3.0, 12.0, 12.0, 12.0, BROWN), (17.0, -6.0, 8.0, 9.0, 7.0, SAND))

CANVASES = van.headings(side=(152, 100, 0), aslant=(156, 162, 2), end=(66, 160, 2))

mail.HIGH = HIGH  # `settled()` draws no line on a fold this high
mail.FOOT, mail.TOP, mail.HOOD, mail.BROW, mail.CAB = FOOT, TOP, HOOD, BROW, CAB  # `windshield()` and `cab()`
# The window of the sliding door. There is none between the door and the windshield, as on the first truck.
mail.WINDOWS = (tuple((x, z) for x, z in zip((*WINDOW[0], *reversed(WINDOW[0])), sorted(2 * WINDOW[1]), strict=True)),)

made_flats = {}


def flat(code):
    """One material for a color, since the room alone has some hundred things in it."""
    if code not in made_flats:
        made_flats[code] = car.material(code, code, flat=True)
    return made_flats[code]


piece, on_side = mail.piece, mail.on_side
mail.flat = flat


# --------------------------------------------------------------------------------- the body ---


def bodies(root):
    """The box and the nose, each one skin, with the wheels, the cab, the windows and the room cut out of them."""
    paint, tire = car.material("paint", PAINTS.paint), flat(car.TYRE)

    def box(front, height, inset=0.0):
        return car.plan(front, TAIL + inset, HALF - inset, 1.2, height)

    def nose(front, height, inset=0.0):
        return car.plan(front, 45.0, SNOUT - inset, 2.4, height)

    rings = [box(FOOT, SILL), box(FOOT, HOOD), box(TOP, BROW), box(TOP, HIGH - 1.0), box(TOP - 0.8, HIGH, 0.8)]
    body = car.loft("body", rings, paint, root)
    rings = [nose(TIP - 1.0, SILL + 1.0, 0.6), nose(TIP, SILL + 3.0), nose(TIP - 0.4, HOOD_FRONT - 1.0)]
    snout = car.loft("body", [*rings, nose(TIP - 1.6, HOOD_FRONT, 0.4), nose(FOOT - 1.0, HOOD + 0.2, 0.8)], paint, root)
    # The fold under the roof as a strip, as on the mail truck.
    strip = [car.plan(TOP + 0.12, TAIL - 0.12, HALF + 0.12, 1.2, HIGH - up) for up in (1.9, 1.1)]
    van.unlined(car.loft("eave", strip, flat(car.LINE_INSIDE), root))
    for x in AXLES:
        mail.cut([body, snout], car.disc("arch", x, -HALF - 3.0, HALF + 3.0, WHEEL, WHEEL + 1.7, tire, root))
        for side in (LEFT, RIGHT):
            # What is dark behind the wheels stays beside them, since one looks into the room between.
            near, far = side * (HALF - 13.8), side * (HALF - 6.0)
            car.disc("well", x, near, far, WHEEL + 1.6, WHEEL + 1.5, tire, root, lined=False)
            mail.wheel(root, x, side)
    for side in (LEFT, RIGHT):  # the second tire of the pair on either side at the rear
        car.disc("twin", AXLES[1], side * (HALF - 13.4), side * (HALF - 8.8), WHEEL, WHEEL, tire, root, lined=False)

    back, front, half, floor, ceiling = CAB
    room = car.box("arch_cab", (back, -half, floor), (front, half, ceiling), flat(mail.CABIN["back"]), root, False)
    mail.cut([body, snout], room)
    corners = (TAIL + 2.4, -WALL, DECK), (BULKHEAD, WALL, CEILING)
    mail.cut([body], car.box("arch_room", *corners, flat(first.FAR_END), root, False))
    corners = (TAIL - 3.0, -OPENING, DECK), (TAIL + 2.8, OPENING, LIFTED + 3.0)
    mail.cut([body], car.box("arch_opening", *corners, flat(first.VENT), root, False))
    glass = [(44.0, HOOD + 0.8), (66.0, HOOD + 0.8), (66.0, BROW - 0.8), (44.0, BROW - 0.8)]
    mail.cut([body], mail.prism("arch_windshield", glass, 2.6 - HALF, HALF - 2.6, flat(mail.CABIN["dash"]), root))
    for side in (LEFT, RIGHT):
        for n, window in enumerate(mail.WINDOWS):
            near, far = side * (HALF - 3.0), side * (HALF + 3.0)
            mail.cut([body], mail.prism(f"arch_window_{n}", window, near, far, flat(mail.CABIN["floor"]), root))
    for skin in (body, snout):
        mail.settled(skin)
    piece("underbody", (TAIL + 4.0, -13.0, 5.0), (NOSE - 6.0, 13.0, SILL + 0.4), PAINTS.skirt, root)


def sides(root):
    """On both sides alike, and the box itself plain: the light edge under the roof with a small lamp at either end, the
    dark skirt along the foot, the sliding door with its step, and the mirror."""
    dark, line = PAINTS.skirt, car.LINE_INSIDE
    for side in (LEFT, RIGHT):
        on_side("edge", side, (TAIL + 1.4, TOP - 1.0), (HIGH - 4.6, HIGH - 2.2), first.ROOF_EDGE, root, 0.14)
        for x, code in ((TAIL + 3.4, PAINTS.tail_lamp), (TOP - 4.4, PAINTS.blinker)):
            on_side("edge_lamp", side, (x - 1.6, x + 1.6), (HIGH - 4.8, HIGH - 2.4), code, root, 0.6)
        front, rear = AXLES[0] - WHEEL - 1.9, AXLES[1] + WHEEL + 1.9
        for along in ((rear, front), (TAIL + 1.4, AXLES[1] - WHEEL - 1.9)):
            on_side("skirt", side, along, (SILL, SILL + 3.4), dark, root, 0.14)
        # The gap round the door, whose lower front corner the wheel's arch takes off.
        for along, up in (
            ((DOOR[0], DOOR[0] + 0.8), (STEP, LINTEL)),
            ((DOOR[1] - 0.8, DOOR[1]), (16.4, LINTEL)),
            (DOOR, (LINTEL - 0.8, LINTEL)),
            ((DOOR[0], DOOR[1] - 1.6), (STEP, STEP + 0.8)),
        ):
            on_side("door", side, along, up, line, root, 0.12)
        on_side("door_handle", side, (DOOR[0] + 2.6, DOOR[0] + 4.0), (30.0, 35.0), dark, root, 0.7)
        piece("step", (DOOR[0], side * (HALF - 6.0), 7.8), (DOOR[1] - 2.4, side * (HALF - 0.1), 10.6), dark, root)
        piece("tank", (-14.0, side * 10.0, 6.0), (12.0, side * (HALF - 4.0), SILL + 0.2), dark, root)
        near, far = side * (HALF + 0.9), side * (HALF + MIRROR)
        piece("mirror", (TOP + 2.0, near, 44.0), (TOP + 4.8, far, 55.0), dark, root)
        for z in (45.0, 53.0):  # its arms are behind it, seen from the side: beside it they make a letter
            piece("mirror_arm", (TOP + 2.6, side * (HALF - 0.4), z), (TOP + 4.2, near + side, z + 1.0), dark, root)


def roof(root):
    """A sunk deck with a raised light edge all round it, ribs over the joints of its sheets, and a vent at the back."""
    rear, front, half, wide = TAIL + 0.8, TOP - 1.2, HALF - 0.9, 2.2
    deck = [(rear, -half, HIGH), (front, -half, HIGH), (front, half, HIGH), (rear, half, HIGH)]
    van.unlined(car.pane("deck", deck, car.material("roof", PAINTS.roof), root, 0.05))
    for low, far in (
        ((rear, -half), (front, wide - half)),
        ((rear, half - wide), (front, half)),
        ((rear, -half), (rear + wide, half)),
        ((front - wide, -half), (front, half)),
    ):
        piece("rim", (*low, HIGH), (*far, HIGH + 0.7), first.ROOF_EDGE, root)
    for n in range(6):
        x = rear + (front - rear) * (n + 1) / 7
        piece("rib", (x - 0.7, wide - half, HIGH), (x + 0.7, half - wide, HIGH + 0.4), PAINTS.ribs, root)
    piece("vent", (-55.0, -8.0, HIGH), (-41.0, 8.0, HIGH + 1.8), first.VENT, root)
    piece("vent_lid", (-53.6, -6.6, HIGH + 1.8), (-42.4, 6.6, HIGH + 3.2), first.ROOF_EDGE, root)


def front(root):
    """The grille between square lamps that reach round the corners, the bumper, the wipers and the lamps at the top."""
    dark = PAINTS.skirt
    shape = types.SimpleNamespace(nose=TIP, half=SNOUT)
    for side in (LEFT, RIGHT):
        van.corner_lamp(shape, root, 1.0, side, (16.0, 21.6), 2.6, 8.4, flat(PAINTS.headlamp))
        van.corner_lamp(shape, root, 1.0, side, (21.9, 25.0), 4.4, 5.6, flat(PAINTS.blinker))
        lid = [(TIP - 2.2, 18.6, HOOD_FRONT + 0.3), (TIP - 2.2, 19.4, HOOD_FRONT + 0.3)]
        lid += [(FOOT + 0.6, 21.2, HOOD + 0.1), (FOOT + 0.6, 20.4, HOOD + 0.1)]
        lid = [(x, side * y, z) for x, y, z in lid]
        van.unlined(car.pane("lid", lid, flat(car.toned(PAINTS.paint, 0.7)), root, 0.12))
        x, _, z = mail.windshield(0.0, 0.0, 0.3)
        arm = [(x, side * 3.0, z), (x, side * 4.0, z)]
        x, _, z = mail.windshield(0.0, 0.42, 0.3)
        arm += [(x, side * 14.6, z), (x, side * 13.6, z)]
        car.add("wiper", arm, [(0, 1, 2, 3)], flat(dark), root, lined=False)
    piece("grille", (TIP - 1.0, -14.0, 16.0), (TIP + 0.3, 14.0, 24.4), car.GLASS_DARK, root)
    for z in (17.8, 20.2, 22.6):
        piece("slat", (TIP, -13.2, z), (TIP + 0.6, 13.2, z + 0.8), first.ROOF_EDGE, root)
    for y in (-6.0, 0.0, 6.0):
        piece("top_lamp", (TOP - 1.0, y - 1.3, 74.2), (TOP + 0.6, y + 1.3, 76.4), PAINTS.blinker, root)
    piece("bumper", (NOSE - 3.4, 1.0 - HALF, 9.6), (NOSE, HALF - 1.0, 14.0), dark, root)
    piece("bumper_side", (NOSE - 7.0, 1.4 - HALF, 9.6), (NOSE - 3.0, HALF - 1.4, 13.6), dark, root)


def rear(root):
    """Round the opening: a light frame, the lamps, the sill, the step that is the bumper, and the door rolled up."""
    dark, edge = PAINTS.skirt, first.ROOF_EDGE
    shape = types.SimpleNamespace(nose=-TAIL, half=HALF)
    for side in (LEFT, RIGHT):
        van.corner_lamp(shape, root, -1.0, side, (17.0, 23.0), 2.8, 3.8, flat(PAINTS.tail_lamp))
        van.corner_lamp(shape, root, -1.0, side, (23.3, 27.4), 2.8, 3.8, flat(PAINTS.blinker))
        van.corner_lamp(shape, root, -1.0, side, (HIGH - 5.2, HIGH - 2.6), 3.0, 3.4, flat(PAINTS.tail_lamp))
        across = side * OPENING, side * (OPENING + 0.9)
        piece("frame", (TAIL - 0.14, across[0], DECK), (TAIL + 0.3, across[1], LIFTED + 3.0), edge, root)
        piece("grip", (TAIL - 1.1, side * 24.6, 34.0), (TAIL, side * 25.6, 44.0), first.VENT, root)
    piece("frame", (TAIL - 0.14, -OPENING - 0.9, LIFTED + 3.0), (TAIL + 0.3, OPENING + 0.9, LIFTED + 3.9), edge, root)
    for y in (-6.4, 0.0, 6.4):
        piece("top_lamp", (TAIL - 0.5, y - 1.5, HIGH - 5.2), (TAIL + 0.3, y + 1.5, HIGH - 2.8), PAINTS.tail_lamp, root)
    piece("sill", (TAIL - 0.4, -OPENING - 0.9, DECK - 2.0), (TAIL + 2.6, OPENING + 0.9, DECK + 0.3), edge, root)
    piece("bumper", (-NOSE, 0.4 - HALF, 8.6), (TAIL + 2.0, HALF - 0.4, 12.6), dark, root)
    piece("bumper_tread", (0.4 - NOSE, 1.4 - HALF, 12.6), (TAIL - 0.2, HALF - 1.4, 12.8), mail.STEEL, root)
    # The rolled door: its lower edge hangs in the opening, and its slats run on under the ceiling.
    for n, code in enumerate((edge, first.VENT, first.VENT)):
        low = LIFTED + 1.5 * n
        piece("rolled_door", (TAIL + 0.7, -OPENING, low), (TAIL + 2.2, OPENING, low + 1.3), code, root)


# ------------------------------------------------------------------------------- the room ---


def lit(code, far, share=1.0, z=DECK):
    """A color as it looks so far in and so high, by the first truck's rule: the daylight lies on the floor by the sill
    and fades on the way in and up to the ceiling."""
    own = LIGHT.edges if code == first.SHELF_EDGE else 1.0
    own = LIGHT.grays if code in (first.BOARDS, first.LINING, first.SHELF) else own
    own *= 1.0 - LIGHT.high * (z - DECK) / (CEILING - DECK)
    left = LIGHT.end + LIGHT.more * (1.0 - min(1.0, far / REACH)) ** LIGHT.soon
    return flat(first.shade(code, own * share * left))


def quad(points, stuff, root):
    return car.add("room", points, [(0, 1, 2, 3)], stuff, root, lined=False)


def block(far, across, up, code, long, root):
    """A box so far in, with a top in the light, a face to the opening and darker sides. A long one gets darker on its
    way in, in steps."""
    (y0, y1), (z0, z1) = sorted(across), up
    top, face, sides = LIGHT.sides
    middle, start, steps = (z0 + z1) / 2.0, TAIL + far, max(1, round(long / 6.0))
    quad([(start, y0, z0), (start, y1, z0), (start, y1, z1), (start, y0, z1)], lit(code, far, face, middle), root)
    for n in range(steps):
        x0, x1 = (min(start + long * (n + up) / steps, BULKHEAD - 0.05) for up in (0, 1))
        deep = far + long * n / steps
        quad([(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)], lit(code, deep, top, z1), root)
        for y in (y0, y1):
            quad([(x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1)], lit(code, deep, sides, middle), root)


def parcel(far, across, z, long, high, code, root):
    """A parcel, taped along its top and a little way down its face."""
    block(far, across, (z, z + high), code, long, root)
    middle, x, top = sum(across) / 2.0, TAIL + far, z + high
    tape = [(x, middle - 0.9), (x + long, middle - 0.9), (x + long, middle + 0.9), (x, middle + 0.9)]
    quad([(a, b, top + 0.06) for a, b in tape], lit(code, far, LIGHT.tape[0], top), root)
    tape = [(middle - 0.9, top), (middle + 0.9, top), (middle + 0.9, top - 3.0), (middle - 0.9, top - 3.0)]
    quad([(x - 0.06, b, c) for b, c in tape], lit(code, far, LIGHT.tape[1], top), root)


def room(root):
    """The floor and the walls with their ribs, the boxes over the wheels, shelves on posts along both walls, what is
    stowed, the straps, and the bulkhead with the door to the cab."""
    deep, start = BULKHEAD - TAIL, TAIL + 0.2
    steps = 15
    for n in range(steps):
        x0, x1 = (start + (BULKHEAD - start) * (n + up) / steps for up in (0, 1))
        half, far = OPENING if n == 0 else WALL, deep * n / steps
        quad([(x0, -half, DECK + 0.1), (x1, -half, DECK + 0.1), (x1, half, DECK + 0.1), (x0, half, DECK + 0.1)],
             lit(first.BOARDS, far), root)  # fmt: skip
        for side in (LEFT, RIGHT):
            for band in range(6):
                z0, z1 = (DECK + (CEILING - DECK) * (band + up) / 6.0 for up in (0, 1))
                y, low = side * (WALL - 0.05), max(x0, TAIL + 2.4)
                stuff = lit(first.LINING, far, z=(z0 + z1) / 2.0)
                quad([(low, y, z0), (x1, y, z0), (x1, y, z1), (low, y, z1)], stuff, root)
    for side in (LEFT, RIGHT):
        wall, edge = side * (WALL - 0.1), side * (WALL - SHELF_DEEP)
        x0, x1, top = BOXED
        block(x0 - TAIL, (wall, edge), (DECK, top), first.LINING, x1 - x0, root)
        for far in range(9, int(deep), 12):
            block(far, (wall, wall - side * 0.8), (DECK, CEILING), first.LINING, 1.6, root)
        for high in SHELVES:
            z = DECK + high
            block(2.8, (wall, edge), (z - 1.4, z), first.SHELF, deep - 3.0, root)
            for n in range(14):  # the light edge of the board, toward the aisle
                x0, x1 = (TAIL + 2.8 + (deep - 3.0) * (n + up) / 14 for up in (0, 1))
                y, stuff = edge - side * 0.08, lit(first.SHELF_EDGE, 2.8 + (deep - 3.0) * n / 14, z=z)
                quad([(x0, y, z - 1.5), (x1, y, z - 1.5), (x1, y, z), (x0, y, z)], stuff, root)
            lip = [(edge, z - 1.5), (wall, z - 1.5), (wall, z), (edge, z)]
            quad([(TAIL + 2.7, a, b) for a, b in lip], lit(first.SHELF_EDGE, 0.0, z=z), root)
        for far in (2.6, 29.0, 56.0, deep - 2.0):
            post = (edge, edge + side * 1.2)
            block(far, post, (DECK, DECK + SHELVES[-1] + 8.0), first.SHELF_EDGE, 1.2, root)
        for level, base in enumerate((0.0, *SHELVES)):
            for far, long, wide, high, code in STOWED[side, level]:
                x0, x1 = TAIL + far, TAIL + far + long
                over_wheels = level == 0 and x1 > BOXED[0] and x0 < BOXED[1]
                foot = BOXED[2] if over_wheels else DECK + base
                in_from = wall - side * 0.3
                parcel(far + 1.4, (in_from, in_from - side * wide), foot + 0.1, long, high, code, root)
    for far, middle, long, wide, high, code in AISLE:
        parcel(far, (middle - wide / 2.0, middle + wide / 2.0), DECK + 0.15, long, high, code, root)
    for half, (z0, z1), code, x in (
        (7.0, (DECK, 60.0), first.LINING, BULKHEAD - 0.1),
        (4.4, (43.0, 54.0), first.SHELF_EDGE, BULKHEAD - 0.2),
    ):
        quad([(x, -half, z0), (x, half, z0), (x, half, z1), (x, -half, z1)], lit(code, deep, z=(z0 + z1) / 2.0), root)
    for far, low in ((4.4, 40.0), (6.6, 42.0)):  # two straps that hang on the wall by the opening
        block(far, (WALL - 1.0, WALL - 0.3), (DECK + low, CEILING - 3.0), first.STRAP, 1.0, root)


def build():
    """Builds the truck and hands back its root, which carries its heading."""
    made_flats.clear()
    bpy.data.collections.new(car.UNLINED)
    root = bpy.data.objects.new("truck", None)
    bpy.context.collection.objects.link(root)
    for part in (bodies, room, mail.cab, mail.glass, sides, roof, front, rear):
        part(root)
    for part in [p for p in root.children if p.name.split(".")[0] in ("tray", "letters")]:
        bpy.data.objects.remove(part)  # the mail truck's tray of letters
    return root


# --------------------------------------------------------------------------------- measures ---


def measures():
    """What it covers and how high it is, read off the model in pixels of the game, 25 to a metre. Stops when something
    lies on the part of a side that is to stay free."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    parts = [p for p in build().children if p.type == "MESH" and not p.name.startswith("arch")]
    spots = [(part.name.split(".")[0], vertex.co) for part in parts for vertex in part.data.vertices]

    def span(axis, left_out=(), under=math.inf):
        at = [spot[axis] for name, spot in spots if name not in left_out and spot.z < under]
        return round(max(at) - min(at), 1)

    x0, x1, z0, z1 = FREE
    for part in parts:
        at = [v.co for v in part.data.vertices]
        beside = max(v.x for v in at) <= x0 or min(v.x for v in at) >= x1
        beside = beside or max(v.z for v in at) <= z0 or min(v.z for v in at) >= z1
        if not beside and max(abs(v.y) for v in at) > HALF + 0.01:
            raise SystemExit(f"{part.name} lies on the free part of the side")
    return {
        "a metre": METRE,
        "footprint, long and wide, over the bumpers and the tires": [span(0, (), 10.0), span(1, (), 10.0)],
        "long": span(0),
        "wide over its box": round(2 * HALF, 1),
        "wide over its mirrors": span(1),
        "high, to the roof": HIGH,
        "high, with the vent": span(2),
        "the cab's door, wide and high": [DOOR[1] - DOOR[0], round(LINTEL - STEP, 1)],
        "the opening behind, wide and high": [2 * OPENING, LIFTED - DECK],
        "the room, long, wide and high": [BULKHEAD - TAIL, round(2 * WALL, 1), CEILING - DECK],
        "the aisle between the shelves, wide": round(2 * (WALL - SHELF_DEEP), 1),
        "its floor over the ground": DECK,
        "free on either side, long and high": [round(x1 - x0, 1), round(z1 - z0, 1)],
        "free from, to, foot and top": [round(v, 1) for v in FREE],
    }


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="boxy_truck.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--view", action="append", choices=tuple(CANVASES), help="one direction (repeatable; all)")
    parser.add_argument("--scale", type=int, default=16, help="times the game's size it is rendered at (16)")
    parser.add_argument("--blend", type=Path, help="also save the scene as this .blend file")
    options = parser.parse_args(given)
    canvases = {way: CANVASES[way] for way in options.view or CANVASES}
    press = mail.sized()
    car.set_up = mail.lined(car.set_up)
    van.police.long_shadows = lambda out: press.shadows(van.police, build, {way: (way, False) for way in canvases}, out)
    van.render("boxy_truck", build, canvases, options)
    (options.out / "measures.json").write_text(json.dumps(measures(), indent=1) + "\n", encoding="utf-8")


main()
