"""Models the army truck at the mail truck's scale and renders it in the game's eight directions.

    blender --background --factory-startup --python army_truck.py -- --out DIR

Run by Blender, with nothing installed beside it. The people and the houses are 25 pixels a metre and so is the truck:
a unit here is a pixel of the game. Its nose is toward +x and its left side at positive y. It is the truck the player
said yes to (`brisk-toad-blender-army-truck-2026-12-14`): six steel wheels, a hood, canvas over hoops, an open back with
benches and nobody in it. `--step` rolls its wheels on by a third of the way from one hole in the steel to the next.

The camera, the light, the steps of color, the lines, the way a body is cut and the long shadow are the mail truck's
(`mail_truck.py`, brisk-toad); the cloth over its hoops, the bent plates and the round bars are made by the script of
that first truck, given this one's measures. All run from their own folders.
"""

import argparse
import functools
import itertools
import json
import math
import sys
from pathlib import Path

import bpy

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(EVIDENCE / "brisk-toad-blender-delivery-van-2026-12-14"))

import van  # noqa: E402

mail = van.police.script(EVIDENCE / "brisk-toad-a-mail-truck-2026-12-19" / "mail_truck.py", "mail_truck")
old = van.police.script(EVIDENCE / "brisk-toad-blender-army-truck-2026-12-14" / "army_truck.py", "approved_truck")
car, tools = van.car, old.unmarked
flat, toned, turned, METRE = mail.flat, old.toned, tools.turned, mail.METRE
RIGHT, LEFT, BLOCK = tools.RIGHT, tools.LEFT, tools.BLOCK

# Its measures. The shackles before and behind reach from -86 to 86: 172 pixels, 6.88 m.
NOSE, TAIL, HALF = 86.0, -86.0, 27.5
AXLES, WHEEL = (60.0, -28.0, -58.0), 13.0
# The bed: its two ends, its floor, the top of its sides.
BED, GATE, DECK, RAIL = 6.0, -84.0, 30.0, 41.0
# The canvas: where it hangs to, where it bends into the arch, its top, half as wide, its sag between two hoops.
HEM, EAVES, TOP, CANVAS, SAG = 39.6, 60.0, 71.4, 26.9, 1.1
HOOPS = tuple(GATE + 1.4 + (BED - GATE - 2.8) * n / 6 for n in range(7))
# The benches: how high the seat is, and from where to where across.
SEAT, SEAT_DEEP = 41.5, (14.6, 24.4)
# The cab: its back, its front, half its width, its floor's edge, the sill of its windows, the edge and top of its roof.
CAB, COWL, CAB_HALF, CAB_LOW, BELT, CAB_EAVES, CAB_TOP = 16.0, 50.0, 24.6, 20.0, 43.0, 58.6, 62.4
DOOR, DOOR_UP = (19.4, 43.0), (22.0, 57.6)
DOOR_WINDOW, WINDOW_UP = (22.6, 40.0), (44.8, 56.0)
CAB_FLOOR = 23.0
GRILLE, HOOD_HALF, BUMPER = 80.0, 13.6, 20.6
HOLES, STEPS, LUGS = 5, 3, 22
MIRROR = 5.8  # how far a mirror stands out of the cab, which is narrower than the bed

old.TAIL, old.HOOPS, old.SAG = TAIL, HOOPS, SAG
old.HEM, old.EAVES, old.TOP, old.CANVAS = HEM, EAVES, TOP, CANVAS
old.DAYLIGHT = ((0.0, 0.78), (12.0, 0.64), (26.0, 0.48), (42.0, 0.35), (62.0, 0.26))
tools.HALF = 45.0  # `by_depth()` reaches twice as far in from the tail: the bed's whole length
tools.half_at = lambda _up: HALF
mail.HIGH = CAB_TOP  # `settled()` draws no line on a fold this high

# (canvas width, canvas height, empty rows under the drawing).
CANVASES = van.headings(side=(176, 96, 0), aslant=(172, 168, 2), end=(66, 176, 2))


class Build(old.Build):
    """The truck in the making, with what lies on the sides of its cab."""

    def on_cab(self, name, side, along, up, stuff, proud=0.14, deep=0.5):
        return self.across(name, side, (along[0], CAB_HALF - deep, up[0]), (along[1], CAB_HALF + proud, up[1]), stuff)

    def recess(self, skin, points):
        """Cuts a window's opening into a skin, its edges in the skin's own paint."""
        cutter = self.solid("arch_recess", points, BLOCK, self.paint)
        cutter.hide_render = True
        opening = skin.modifiers.new("recess", "BOOLEAN")
        opening.operation, opening.solver, opening.object = "DIFFERENCE", "EXACT", cutter
        opening.material_mode = "INDEX"


# ------------------------------------------------------------------------------- the wheels ---


def wheels(made):
    """Six wheels, the rear ones double: a tire with its lugs, and in it a dished steel wheel in the truck's paint with
    five round holes, a ring of nuts and its hub."""
    tire, lug = flat(car.TYRE), flat(old.RUBBER)
    rim, hole, nut = toned("rim", old.RIM, old.PAINT_TONES), made.hollow, flat("7d8566")
    for n, x in enumerate(AXLES):
        front = n == 0
        for side in (RIGHT, LEFT):
            for inner, outer in [(HALF - 7.4, HALF)] if front else [(HALF - 6.8, HALF), (HALF - 14.6, HALF - 7.8)]:

                def place(out, along, up, side=side):
                    return along, side * out, up

                low = WHEEL - 0.8
                profile = [(0.0, inner), (low - 0.8, inner), (low, inner + 1.0), (low, outer - 1.0)]
                profile += [(low - 1.0, outer), (8.4, outer), (8.2, inner + 1.2), (0.0, inner + 1.2)]
                made.solid("wheel", *turned((x, WHEEL), place, profile, 48), tire)
                middle = (inner + outer) / 2
                for k in range(LUGS):
                    for start, end, off in ((inner + 0.2, middle, 0.0), (middle, outer, 0.5)):
                        turn, points = math.tau * (k + off) / LUGS - made.rolled, []
                        for radius in (low - 1.6, WHEEL):
                            for a, b in ((start, -0.08), (end, -0.08), (end, 0.08), (start, 0.08)):
                                along, up = radius * math.cos(turn + b), radius * math.sin(turn + b)
                                points.append(place(a, x + along, WHEEL + up))
                        made.solid("wheel.lug", points, BLOCK, lug)
            # The steel: the front one bulges out, the rear ones lie deeper, as the outer one of a pair does.
            deep = 0.8 if front else 1.9
            dish = [(8.3, HALF + 0.1), (7.5, HALF + 0.1), (6.9, HALF - deep), (3.4, HALF - deep)]
            dish += [(2.9, HALF + 0.2), (0.0, HALF + 0.3)]
            made.solid("hub.dish", *turned((x, WHEEL), place, dish, 48), rim)
            for k in range(HOLES):
                turn = math.radians(78.0 if front else 90.0) + math.tau * k / HOLES - made.rolled
                a, b = 5.2 * math.cos(turn), 5.2 * math.sin(turn)
                ring = [math.tau * m / 16 for m in range(16)]
                spots = [
                    place(HALF - deep + 0.1, x + a + 1.5 * math.cos(m), WHEEL + b + 1.5 * math.sin(m)) for m in ring
                ]
                made.solid("hub.hole", spots, [tuple(range(16))], hole)
            made.solid("hub.cap", *turned((x, WHEEL), place, [(1.7, HALF + 0.35), (0.0, HALF + 0.5)], 16), made.dark)
            made.solid("hub.nut", *turned((x, WHEEL), place, [(0.7, HALF + 0.55), (0.0, HALF + 0.6)], 12), nut)


# -------------------------------------------------------------------------------- the frame ---


def frame(made):
    """What the truck stands on: two beams, the axles with their springs and gear, the tank, the batteries and two cans
    of fuel, and a step up to either door."""
    under = flat("1d1b20")
    for side in (RIGHT, LEFT):
        made.across("beam", side, (GATE + 2.0, 7.6, 19.0), (NOSE - 3.0, 10.6, 25.6), made.dark)
        for x in AXLES:
            for n, long in enumerate((13.0, 9.6, 6.2)):  # a pack of springs, thickest in the middle
                made.across("spring", side, (x - long, 10.8, 18.0 - 1.4 * n), (x + long, 12.8, 19.2 - 1.4 * n), under)
        # Short, so that the tires are seen standing on the road from behind.
        made.across("mud_flap", side, (AXLES[2] - 17.0, HALF - 14.0, 21.0), (AXLES[2] - 16.2, HALF - 0.6, 27.0), under)
    for x in (GATE + 4.0, -43.0, -10.0, 26.0, 46.0):
        made.box("cross_beam", (x - 1.2, -10.0, 20.0), (x + 1.2, 10.0, 25.0), made.dark)
    for x in AXLES:
        made.tube("axle", [(x, -18.0, WHEEL), (x, 18.0, WHEEL)], 2.2, under)
        gear = [(0.0, -5.0), (3.6, -4.2), (5.6, 0.0), (3.6, 4.2), (0.0, 5.0)]
        made.solid("gear", *turned((x, WHEEL), lambda out, a, b: (a, out + 2.4, b), gear, 20), under)
    made.tube("shaft", [(AXLES[2], 2.4, WHEEL), (AXLES[0], 2.4, WHEEL + 3.0)], 1.3, under)
    # The right side between the wheels: a round tank in two straps, with its cap.
    start, end = -9.0, 14.0
    tank = [(0.0, start), (6.0, start), (6.8, start + 0.8), (6.8, end - 0.8), (6.0, end), (0.0, end)]

    def lengthwise(out, a, b):
        return out, a, b

    made.smooth(made.solid("tank", *turned((-19.8, 16.4), lengthwise, tank, 32), made.paint))
    for x in (start + 5.0, end - 5.0):
        strap = [(7.0, x - 0.8), (7.0, x + 0.8)]
        made.solid("tank_strap", *turned((-19.8, 16.4), lengthwise, strap, 32), made.dark)
    made.tube("tank_cap", [(end - 2.6, -24.6, 21.0), (end - 2.6, -25.6, 22.2)], 1.3, made.steel, 12)
    # The left side: the box of the batteries with its lid and catch, and two cans in a rack.
    made.box("battery_box", (-9.0, 16.0, 12.0), (0.4, 26.0, 23.0), made.paint)
    made.box("battery_lid", (-9.4, 15.6, 23.0), (0.8, 26.4, 24.2), made.paint)
    made.box("battery_catch", (-5.0, 26.0, 20.0), (-3.4, 26.6, 23.6), made.dark)
    made.box("can_rack", (2.4, 17.0, 11.0), (14.4, 26.8, 12.2), made.dark)
    for near in (17.4, 22.2):
        can(made, (4.0, 12.8), (near, near + 4.2), 12.2)
    made.box("can_strap", (2.8, 26.4, 17.4), (14.0, 26.8, 18.4), made.dark)
    for side in (RIGHT, LEFT):
        made.across("step", side, (DOOR[0] + 1.0, CAB_HALF - 1.8, 11.8), (DOOR[1] - 1.6, HALF - 0.1, 13.4), made.dark)
        for x in (DOOR[0] + 2.0, DOOR[1] - 4.0):
            made.across("step_arm", side, (x, CAB_HALF - 3.4, 13.0), (x + 1.4, CAB_HALF - 1.6, CAB_LOW), made.dark)


def can(made, along, across, low):
    """A can of 20 litres: pressed sides with a cross in them, three handles and a spout."""
    (x0, x1), (y0, y1) = along, across
    made.box("can", (x0, y0, low), (x1, y1, low + 10.6), made.paint)
    for a, b in (((x0 + 1.0, low + 1.6), (x1 - 1.0, low + 8.8)), ((x0 + 1.0, low + 8.8), (x1 - 1.0, low + 1.6))):
        made.tube("can_cross", [(a[0], y1 + 0.05, a[1]), (b[0], y1 + 0.05, b[1])], 0.35, made.dark, 4)
    for y in (y0 + 0.6, (y0 + y1) / 2 - 0.3, y1 - 1.2):
        made.box("can_handle", (x0 + 2.0, y, low + 10.6), (x1 - 2.4, y + 0.6, low + 12.0), made.dark)


def hook(made, x, y, up, out):
    """A shackle to tow by: a bent bar that stands out of the frame, to the very end of the truck."""
    ring = [(x, y - 2.0, up), (x + out * 2.0, y - 1.8, up - 0.4), (x + out * 2.6, y, up - 0.6)]
    ring += [(x + out * 2.0, y + 1.8, up - 0.4), (x, y + 2.0, up)]
    made.tube("shackle", ring, 0.7, made.steel)


# ----------------------------------------------------------------------- the nose and the cab ---


def nose(made):
    """The hood over its engine, the grille behind its bars, the fenders over the wheels, the lamps, the bumper with the
    winch behind it."""

    def ring(x, half, top, corner):
        """Half round the hood at one place: upright sides and rounded shoulders."""
        spots = [(half, 24.0), (half, top - corner), (half - 0.3 * corner, top - 0.3 * corner), (half - corner, top)]
        spots += [(half * 0.5, top + 0.5), (0.0, top + 0.7)]
        return [old.Vector((x, y, z)) for y, z in spots] + [old.Vector((x, -y, z)) for y, z in reversed(spots[:-1])]

    rings = [ring(COWL - 0.6, 17.4, 42.4, 3.6), ring(66.0, 15.8, 41.0, 3.6), ring(GRILLE, HOOD_HALF, 38.4, 3.2)]
    car.loft("hood", rings, made.paint, made.root)
    ridge = [(COWL + 1.0, 43.6), (66.0, 42.2), (GRILLE - 0.4, 39.6)]
    made.bent("hood_ridge", ridge, (-0.6, 0.6), flat(old.STRAP), 1.0)
    slot, seam = flat("3a4230"), flat(old.STRAP)
    for side in (RIGHT, LEFT):
        for n in range(6):  # the slots the heat goes out by, and the two catches of the hood
            x = 54.4 + 3.4 * n
            half = 17.4 - (x - COWL) * 0.107
            made.across("hood_slot", side, (x, half - 0.8, 34.6), (x + 1.4, half + 0.25, 38.0), slot)
        for x in (52.6, 75.4):
            half = 17.4 - (x - COWL) * 0.115
            made.across("hood_catch", side, (x, half - 0.6, 33.0), (x + 1.2, half + 0.7, 36.6), made.dark)
        lid = [(COWL + 0.4, side * 12.6, 43.1), (66.0, side * 11.4, 41.7), (GRILLE - 0.6, side * 9.6, 39.1)]
        made.tube("hood_lid", lid, 0.35, seam, 4)
        # The handles to lift the hood by.
        made.across("hood_handle", side, (73.0, 11.0, 40.4), (76.4, 11.8, 41.2), made.dark)
    # The grille: a dark hollow with upright bars standing in it in a frame.
    made.box("grille", (GRILLE - 0.4, -11.6, 22.0), (GRILLE + 0.2, 11.6, 36.4), made.hollow)
    for n in range(9):
        y = -11.0 + 2.75 * n
        made.box("grille_bar", (GRILLE - 0.2, y - 0.62, 22.0), (GRILLE + 1.2, y + 0.62, 36.4), made.paint)
    for z in (21.4, 36.0):
        made.box("grille_rail", (GRILLE - 0.2, -12.4, z), (GRILLE + 1.4, 12.4, z + 1.2), made.paint)
    for side in (RIGHT, LEFT):
        # The fender: flat over the wheel, bent down before and behind it.
        fender = [(45.4, 23.0), (47.0, 28.0), (50.0, 30.8), (71.0, 30.8), (76.6, 29.0), (79.0, 25.6)]
        made.bent("fender", fender, (side * 14.0, side * (HALF + 0.1)), made.paint, 1.3, lined=True)
        made.across("fender_wall", side, (47.6, 13.4, 14.0), (75.0, 14.6, 30.0), made.hollow)
        for name, profile, stuff in (
            ("lamp_shell", [(0.0, -3.4), (2.6, -2.8), (3.8, 0.0), (3.8, 0.9), (3.2, 0.9), (3.1, 0.2)], made.paint),
            ("lens", [(3.1, 0.3), (1.9, 0.8), (0.0, 1.0)], flat(old.HEADLAMP)),
        ):
            made.solid(name, *turned((side * 20.4, 26.6), lambda out, y, z: (79.0 + out, y, z), profile, 28), stuff)
        made.across("lamp_foot", side, (75.6, 18.6, 22.0), (78.0, 22.2, 25.0), made.dark)
        # A small lamp on the fender.
        made.across("marker", side, (71.4, 24.6, 30.6), (73.6, 26.8, 33.4), made.dark)
        made.across("marker_lens", side, (73.5, 25.0, 31.2), (74.0, 26.4, 32.8), flat("a98a45"))
        hook(made, NOSE - 3.3, side * 12.0, 18.6, 1.0)
    made.box("bumper", (NOSE - 5.0, -BUMPER, 14.0), (NOSE - 3.4, BUMPER, 22.0), made.dark)
    for z in (14.0, 20.8):
        made.box("bumper_lip", (NOSE - 5.0, -BUMPER, z), (NOSE - 2.7, BUMPER, z + 1.2), flat("33303a"))
    # The winch in front of the grille, its drum wound with cable.
    made.tube("winch", [(NOSE - 4.6, -7.4, 23.0), (NOSE - 4.6, 7.4, 23.0)], 2.0, flat(old.CABLE), 16)
    for y in range(-6, 7, 2):
        made.tube("winch_turn", [(NOSE - 4.6, y - 0.3, 23.0), (NOSE - 4.6, y + 0.3, 23.0)], 2.2, flat("3d3a36"), 16)
    for y in (-8.4, 8.4):
        made.tube("winch_end", [(NOSE - 4.6, y - 1.0, 23.0), (NOSE - 4.6, y + 1.0, 23.0)], 2.9, made.dark, 16)


def window(made, skin, place, outline, streak):
    """An opening cut into a skin with its pane standing back in it. `place(a, b, lift)` gives a point of that face, and
    `streak` where the light falls on the pane, from its foot to its top."""
    (a0, a1), (b0, b1) = outline
    corners = tools.rectangle(*outline)
    made.recess(skin, [place(a, b, lift) for lift in (-1.5, 1.6) for a, b in corners])
    made.solid("glass", [place(a, b, -1.4) for a, b in tools.rectangle(*outline, -0.2)], [(0, 1, 2, 3)], made.glass)
    foot, wide, lean = streak
    spots = [(foot, b0 + 0.5), (foot + wide, b0 + 0.5), (foot + wide + lean, b1 - 0.5), (foot + lean, b1 - 0.5)]
    if all(a0 < a < a1 for a, _b in spots):
        made.solid("glint", [place(a, b, -1.3) for a, b in spots], [(0, 1, 2, 3)], flat("566473"))


def cab(made):
    """The cab: a steel box whose windows are cut into it with their panes standing back, an upright windshield in two
    halves, doors on hinges with a handle and a rail to climb in by, a ribbed roof, and the mirrors on their arms."""
    lean = 1.4

    def ring(up, inset=0.0):
        back = lean * max(0.0, up - BELT) / (CAB_EAVES - BELT)
        return car.plan(COWL - back - inset, CAB + inset, CAB_HALF - inset, 1.8, up)

    skin = car.loft("cab", [ring(CAB_LOW), ring(BELT), ring(CAB_EAVES)], made.paint, made.root)

    def shield(across, up, lift):
        return COWL - lean * (up - BELT) / (CAB_EAVES - BELT) + lift, across, up

    window(made, skin, shield, ((1.0, 21.6), (45.2, 56.2)), (5.0, 3.0, 5.0))
    window(made, skin, shield, ((-21.6, -1.0), (45.2, 56.2)), (-17.0, 3.0, 5.0))
    for side in (RIGHT, LEFT):

        def door(along, up, lift, side=side):
            return along, side * (CAB_HALF + lift), up

        window(made, skin, door, (DOOR_WINDOW, WINDOW_UP), (24.8, 3.0, 5.0))
    window(made, skin, lambda a, b, lift: (CAB - lift, a, b), ((-9.0, 9.0), (46.0, 55.0)), (-5.0, 2.0, 4.0))
    mail.settled(skin)
    for side in (RIGHT, LEFT):
        (x0, x1), (z0, z1) = DOOR, DOOR_UP
        edges = ((x0, x0 + 0.8), DOOR_UP), ((x1 - 0.8, x1), DOOR_UP), (DOOR, (z0, z0 + 0.8)), (DOOR, (z1 - 0.8, z1))
        for spot in edges:
            made.on_cab("door_gap", side, *spot, made.line)
        made.on_cab("door_panel", side, (x0 + 3.4, x1 - 3.4), (26.0, 36.4), flat("5a6644"), 0.12)
        made.on_cab("handle", side, (x0 + 2.0, x0 + 6.2), (39.4, 41.0), made.dark, 1.0)
        for z in (27.0, 40.0):
            made.on_cab("hinge", side, (x1 - 1.6, x1 + 1.6), (z, z + 1.8), made.dark, 0.7)
        rail = [(17.6, side * CAB_HALF, 30.0), (17.6, side * (CAB_HALF + 1.6), 31.0)]
        rail += [(17.6, side * (CAB_HALF + 1.6), 48.0), (17.6, side * CAB_HALF, 49.0)]
        made.tube("grab", rail, 0.55, made.dark, 6)
        out = side * (CAB_HALF + MIRROR - 1.8)
        for z in (47.6, 56.0):
            made.tube("mirror_arm", [(45.4, side * (CAB_HALF - 0.4), z), (49.4, out, z)], 0.5, made.dark, 6)
        near, far = CAB_HALF + 1.8, CAB_HALF + MIRROR
        made.across("mirror", side, (48.8, near, 45.6), (50.2, far, 58.0), made.dark)
        made.across("mirror_glass", side, (48.5, near + 0.5, 46.6), (48.8, far - 0.5, 57.0), made.steel)
        x, _y, z = shield(0.0, 45.4, 0.3)
        wiper = [(x, side * 9.0 - 5.0, z), (shield(0.0, 52.4, 0.4)[0], side * 9.0 + 3.6, 52.4)]
        made.tube("wiper", wiper, 0.34, made.dark, 4)
    roof = [
        car.plan(COWL + 0.2, CAB - 0.4, CAB_HALF + 0.6, 1.8, CAB_EAVES),
        car.plan(COWL + 0.2, CAB - 0.4, CAB_HALF + 0.6, 1.8, CAB_EAVES + 1.3),
        car.plan(COWL - 3.0, CAB + 2.6, CAB_HALF - 2.4, 1.8, CAB_TOP),
    ]
    car.loft("cab_roof", roof, made.paint, made.root)
    for y in (-14.4, -4.8, 4.8, 14.4):
        rib = (CAB + 4.0, y - 0.6, CAB_TOP - 0.2), (COWL - 5.0, y + 0.6, CAB_TOP + 0.5)
        made.box("roof_rib", *rib, flat("566241"))


def behind_the_cab(made):
    """In the gap between the cab and the bed: the spare wheel upright on the left in its rack, the exhaust on the
    right, no higher than the cab, so that neither stands out over it from the front."""
    x, y, z = (BED + CAB) / 2.0 - 0.4, 10.4, 38.0
    tire = [(0.0, -3.0), (10.6, -3.0), (12.2, -2.0), (12.2, 2.0), (10.6, 3.0), (8.4, 3.0), (8.0, 1.8), (0.0, 1.8)]

    def place(out, a, b):
        return x + out, a, b

    made.solid("spare", *turned((y, z), place, tire, 44), flat(car.TYRE))
    dish = [(8.0, 2.0), (5.4, 0.9), (0.0, 0.9)]
    made.solid("spare_rim", *turned((y, z), place, dish, 32), toned("spare_rim", old.RIM, old.PAINT_TONES))
    made.box("spare_rack", (x - 3.6, -2.4, 23.6), (x + 3.6, 24.0, 25.8), made.dark)
    pipe = [(x, -18.6, 20.0), (x, -18.6, 50.0), (x - 1.2, -18.6, 52.0), (x - 3.0, -18.6, 53.2)]
    made.tube("exhaust", pipe, 1.4, flat("3a3236"), 12)
    made.tube("heat_shield", [(x, -18.6, 27.0), (x, -18.6, 46.0)], 2.3, made.steel, 16)
    for up in (31.0, 36.5, 42.0):
        made.tube("heat_ring", [(x, -18.6, up), (x, -18.6, up + 0.9)], 2.5, made.dark, 16)


# --------------------------------------------------------------------------------- the bed ---


def bed(made):
    """The bed: a floor of boards on cross-beams, three drop sides on hinges on either side, and the tailgate, shut,
    with the holes and grips by which one climbs over it."""
    made.box("bed_edge", (GATE + 1.0, 0.3 - HALF, 26.4), (BED, HALF - 0.3, DECK - 0.6), made.dark)
    for n in range(9):
        x = GATE + 6.0 + 9.6 * n
        made.box("bearer", (x, 1.4 - HALF, 24.6), (x + 1.8, HALF - 1.4, 26.6), made.dark)
    boards, gap = old.by_depth("boards", old.BOARDS), old.by_depth("gap", "4a4032")
    made.box("floor", (GATE + 1.0, 0.8 - HALF, DECK - 0.6), (BED, HALF - 0.8, DECK - 0.1), gap)
    count, wide = 10, 2.0 * (HALF - 1.4)
    for n in range(count):
        y0 = 1.4 - HALF + wide * n / count
        made.box(
            "board", (GATE + 1.2, y0 + 0.35, DECK - 0.3), (BED - 0.6, y0 + wide / count - 0.35, DECK + 0.2), boards
        )
    thirds = [GATE + (BED - GATE - 1.6) * n / 3 for n in range(4)]
    rib = flat("566241")
    for side in (RIGHT, LEFT):
        for x0, x1 in itertools.pairwise(thirds):
            x0, x1 = x0 + 1.9, x1 - 0.3
            made.across("drop_side", side, (x0, HALF - 1.7, DECK - 0.8), (x1, HALF - 0.8, RAIL), made.paint)
            for z in (DECK - 0.8, RAIL - 1.6):
                made.across("side_rail", side, (x0, HALF - 1.0, z), (x1, HALF, z + 1.6), made.paint)
            for n in range(5):
                x = x0 + 1.0 + (x1 - x0 - 3.4) * n / 4
                made.across("side_rib", side, (x, HALF - 1.0, DECK + 0.8), (x + 1.4, HALF - 0.1, RAIL - 1.6), rib)
            for x in (x0 + 4.6, x1 - 6.8):
                made.across(
                    "side_hinge", side, (x, HALF - 0.6, DECK - 2.6), (x + 2.2, HALF + 0.2, DECK + 0.4), made.dark
                )
        for x in thirds:
            made.across("bed_post", side, (x, HALF - 1.7, DECK - 0.8), (x + 1.6, HALF + 0.1, RAIL + 0.4), made.paint)
            made.across("latch", side, (x + 0.2, HALF, RAIL - 3.4), (x + 1.4, HALF + 0.6, RAIL - 1.6), made.dark)
    made.box("front_wall", (BED - 1.2, 0.8 - HALF, DECK), (BED, HALF - 0.8, RAIL + 1.0), made.paint)
    # The tailgate: a pressed panel in its frame, two holes for the boot, two grips for the hands, a chain at each end.
    made.box("tailgate", (GATE + 0.2, 2.4 - HALF, DECK - 0.6), (GATE + 1.2, HALF - 2.4, RAIL - 0.4), made.paint)
    for z in (DECK - 0.8, RAIL - 1.8):
        made.box("gate_rail", (GATE - 0.6, 1.2 - HALF, z), (GATE + 0.8, HALF - 1.2, z + 1.8), made.paint)
    for y in (-24.6, -14.4, 0.0, 14.4, 24.6):
        made.box("gate_rib", (GATE - 0.4, y - 0.8, DECK + 0.8), (GATE + 0.6, y + 0.8, RAIL - 1.6), rib)
    for y in (-7.2, 7.2):
        made.box("boot_hole", (GATE + 0.05, y - 3.0, 32.8), (GATE + 0.6, y + 3.0, 36.6), made.hollow)
        grip = [(GATE - 0.2, y - 2.6, RAIL), (GATE - 0.6, y - 2.6, RAIL + 1.6)]
        grip += [(GATE - 0.6, y + 2.6, RAIL + 1.6), (GATE - 0.2, y + 2.6, RAIL)]
        made.tube("gate_grip", grip, 0.5, made.steel, 6)
    for side in (RIGHT, LEFT):
        chain = [(GATE - 0.4, side * (HALF - 4.0), RAIL - 1.0), (GATE - 0.2, side * (HALF - 1.6), RAIL + 6.0)]
        made.tube("gate_chain", chain, 0.4, made.steel, 5)
        made.across("gate_latch", side, (GATE - 0.9, HALF - 3.4, RAIL - 3.6), (GATE, HALF - 1.4, RAIL - 1.4), made.dark)


def benches(made):
    """The benches along both sides of the bed, half a metre for each man: three boards on folding legs, and the slats
    he leans against."""
    seat, leg = old.by_depth("seat", old.SEATS), old.by_depth("leg", old.STEEL)
    start, end = GATE + 3.0, BED - 2.0
    for side in (RIGHT, LEFT):
        near, far = SEAT_DEEP
        for n in range(3):
            y = near + (far - near) * n / 3
            made.across("bench", side, (start, y, SEAT - 1.2), (end, y + 2.8, SEAT), seat)
        for z in (45.6, 50.6, 55.6):
            made.across("bench_back", side, (start, 24.8, z), (end, 25.6, z + 2.6), seat)
        for n in range(6):
            x = start + 1.4 + (end - start - 4.2) * n / 5
            made.across("bench_leg", side, (x, near + 0.6, DECK), (x + 1.4, near + 1.8, SEAT - 1.2), leg)
            made.across("bench_arm", side, (x, near + 0.6, SEAT - 2.4), (x + 1.4, 25.4, SEAT - 1.2), leg)


def top(made):
    """The canvas over its hoops, laced to the bed, open behind with its curtain thrown back over the top."""
    lining, hoop = old.by_depth("lining", old.LINING), old.by_depth("hoop", old.HOOP)
    along = (HOOPS[0] - 0.7, HOOPS[-1] + 0.7)
    made.cloth_shell("canvas", along, 0.0, made.cloth, fine=1.0)
    made.cloth_shell("canvas_inside", along, 0.8, lining, fine=1.0)
    strap = toned("strap", old.STRAP, [(-1.0, 0.85), (0.20, 0.92), (0.80, 1.0)])
    for n, x in enumerate(HOOPS):
        # A hoop of tube stands in the bed under the cloth, and over it goes a strap tied to the side.
        half = [old.arch(k / 40, 1.7) for k in range(41)]
        line = [(x, half[0][0], DECK), *((x, y, z) for y, z in half), (x, half[-1][0], DECK)]
        made.tube("hoop", line, 0.8, hoop, 8)
        if 0 < n < len(HOOPS) - 1:
            made.cloth_shell("strap", (x - 1.1, x + 1.1), -0.35, strap, sags=False, fine=1.0)
    for side in (RIGHT, LEFT):
        for one, two in itertools.pairwise(HOOPS):
            for share in (0.25, 0.75):
                x = one + (two - one) * share
                rope = [(x, side * (CANVAS + 0.1), HEM + 3.4), (x, side * (HALF + 0.3), RAIL - 3.0)]
                made.tube("lashing", rope, 0.42, flat(old.ROPE), 5)
    # The end toward the cab is closed.
    edge = [old.arch(k / 44, 0.6) for k in range(45)]
    points = [(HOOPS[-1] + 0.5, y, z) for y, z in edge] + [(HOOPS[-1] + 0.5, 0.0, HEM)]
    made.solid("canvas_end", points, [(k, k + 1, 45) for k in range(44)], made.cloth)
    for x in along:  # the bound edge of the opening and of the closed end
        ring = [(x, y, z) for y, z in (old.arch(k / 44, 0.1) for k in range(45))]
        made.tube("binding", ring, 0.5, made.line, 8)
    for side in (RIGHT, LEFT):
        made.across("hem", side, (along[0], CANVAS - 0.6, HEM - 0.1), (along[1], CANVAS + 0.2, HEM + 0.8), made.line)
    made.cloth_shell("curtain", (along[0] - 0.2, HOOPS[0] + 9.0), -0.4, made.cloth, (0.24, 0.76), sags=False, fine=1.0)
    hem = (HOOPS[0] + 8.6, HOOPS[0] + 9.6)
    made.cloth_shell("curtain_hem", hem, -0.5, strap, (0.235, 0.765), sags=False, fine=1.0)


def rear(made):
    """Under the bed's end: the lamps on its edge, the hook for a trailer, the shackles, and two rungs below the
    tailgate, for a floor 1.2 m over the road."""
    for side in (RIGHT, LEFT):
        made.across("lamp_box", side, (GATE - 0.2, 18.0, 23.0), (GATE + 3.0, 26.4, 29.0), made.dark)
        made.across("tail_lamp", side, (GATE - 0.8, 18.8, 24.0), (GATE + 0.4, 25.6, 28.2), flat(old.TAIL_LAMP))
        hook(made, TAIL + 3.3, side * 11.0, 22.0, -1.0)
        made.tube("rung_arm", [(GATE + 0.4, side * 5.4, 26.0), (GATE - 0.2, side * 5.4, 12.6)], 0.6, made.steel, 6)
    made.box("end_beam", (GATE + 1.0, -17.6, 20.4), (GATE + 3.2, 17.6, 26.6), made.dark)
    for z in (12.6, 19.0):
        made.box("rung", (GATE - 1.0, -5.8, z), (GATE + 0.8, 5.8, z + 1.3), made.steel)


def build(rolled=0):
    """Builds the truck and hands back its root, which carries its heading. `rolled` counts steps of the wheels."""
    made = Build(math.tau / HOLES / STEPS * rolled)
    made.glass = flat(old.GLASS)
    for part in (wheels, frame, nose, cab, behind_the_cab, bed, benches, top, rear):
        part(made)
    return made.root


def measures():
    """What it covers and how high it is, read off the model in pixels of the game, 25 to a metre."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    spots = [
        (part.name.split(".")[0], vertex.co)
        for part in build().children
        if part.type == "MESH" and not part.name.startswith("arch")
        for vertex in part.data.vertices
    ]

    def reach(axis, names=None, without=()):
        at = [spot[axis] for name, spot in spots if name not in without and (names is None or name in names)]
        return min(at), max(at)

    def span(axis, names=None, without=()):
        low, high = reach(axis, names, without)
        return round(high - low, 1)

    stands_out = ("mirror", "mirror_arm", "mirror_glass")
    inside = [round(z, 1) for _y, z in (old.arch(0.5, 0.8), old.arch(0.5, 2.5))]
    seat = sum(SEAT_DEEP) / 2 + 2.0
    over = max(z for y, z in (old.arch(k / 400, 2.5) for k in range(401)) if y >= seat)
    middle = (AXLES[1] + AXLES[2]) / 2
    return {
        "a metre": METRE,
        "long, over its shackles": span(0),
        "wide over its bed": 2 * HALF,
        "wide over its tires": span(1, ("wheel",)),
        "wide, all but its mirrors": span(1, without=stands_out),
        "wide over its mirrors": span(1),
        "high, its canvas": round(reach(2)[1], 1),
        "high, its cab": round(reach(2, ("cab_roof", "roof_rib"))[1], 1),
        "high, its hood": round(reach(2, ("hood", "hood_ridge"))[1], 1),
        "a wheel, high": round(2 * WHEEL, 1),
        "the cab's door, wide and high": [round(b - a, 1) for a, b in (DOOR, DOOR_UP)],
        "the door's step and foot over the ground": [13.4, DOOR_UP[0]],
        "the cab inside, high": round(CAB_EAVES - CAB_FLOOR, 1),
        "the bed's floor and the top of its tailgate over the ground": [DECK, RAIL],
        "the bed inside, long and wide": [round(BED - 1.2 - GATE - 1.2, 1), round(2 * (HALF - 1.7), 1)],
        "the room in it, floor to cloth and to a hoop": [round(z - DECK, 1) for z in inside],
        "the way in over the tailgate, high": round(inside[1] - RAIL, 1),
        "a bench, long, deep and over the floor": [
            round(BED - GATE - 5.0, 1), round(SEAT_DEEP[1] - SEAT_DEEP[0], 1), round(SEAT - DECK, 1),
        ],
        "over a bench to the hoop above a head": round(over - SEAT, 1),
        "between the benches": 2 * SEAT_DEEP[0],
        "from the front axle to the middle of the rear ones": AXLES[0] - middle,
        "from that middle to the nose, and to the tail": [NOSE - middle, middle - TAIL],
    }  # fmt: skip


def main():
    given = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(
        prog="army_truck.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--view", action="append", choices=tuple(CANVASES), help="one direction (repeatable; all)")
    parser.add_argument("--step", type=int, choices=range(STEPS), default=0, help="how far its wheels have rolled (0)")
    parser.add_argument("--scale", type=int, default=16, help="times the game's size it is rendered at (16)")
    parser.add_argument("--blend", type=Path, help="also save the scene as this .blend file")
    options = parser.parse_args(given)
    canvases = {way: CANVASES[way] for way in options.view or CANVASES}
    made = functools.partial(build, options.step)
    press = mail.sized()
    car.set_up = mail.lined(car.set_up)
    van.police.long_shadows = lambda out: press.shadows(van.police, made, {way: (way, False) for way in canvases}, out)
    van.render("army_truck", made, canvases, options)
    (options.out / "measures.json").write_text(json.dumps(measures(), indent=1) + "\n", encoding="utf-8")


main()
