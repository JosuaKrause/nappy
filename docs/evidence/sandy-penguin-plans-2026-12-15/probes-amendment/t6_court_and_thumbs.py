"""Probe t6 (the Opus side's answer to the amendment for a block of 10): arithmetic, no Godot.

Run:  python3 -I t6_court_and_thumbs.py

1. A one-block court by its width, its depth and the rows of building kept north and south of it: its ground,
   the share of it in the one-tile shade, the walks across it that fill the sleep meter, and what it leaves.
2. The lower sidewalk of a street running across against the rings and against the thumbs on them: how high the
   camera may stand, with the rings where they are and with the lower ones.
3. The repair van with its site behind it, on the tile beside a junction: what is left of the corner.
4. The other start values of the plan's section 4 for a block of 10, worked out again from main's constants.
"""
import math

TILE, WALK, BODY, HER = 32, 92.0, 14.0, 28.0

print("== 1. A one-block court ==")
print("today: block 8, a court fills at twice the zone's rate, 8.82 x 2 a second; at a block of 10, 7.14 x 2")
for label, wide, deep, keeps, rate in (
        ("today 4x4, 2 rows kept", 4, 4, 2, 17.64),
        ("block 10, 4x2, 4 rows kept (the draft)", 4, 2, 4, 14.28),
        ("block 10, 6x2, 4 rows kept", 6, 2, 4, 14.28),
        ("block 10, 4x4, 3 rows kept", 4, 4, 3, 14.28),
        ("block 12, 4x4, 4 rows kept (the plan)", 4, 4, 4, 12.60)):
    tiles = wide * deep
    shaded = wide + (deep - 1)  # the north row, and the east column under it: the tile to the north-east is building
    w, d = wide * TILE - 2 * BODY, deep * TILE - 2 * BODY
    fill = 100 / rate
    longest = math.hypot(w, d) / WALK
    print(f"  {label:40s} {tiles:2d} tiles, {wide * TILE} by {deep * TILE} px; in the shade {shaded} of them ({100 * shaded / tiles:.0f}%); "
          f"her centre has {w:.0f} by {d:.0f} px; fills in {fill:.1f} s, {fill / longest:.1f} walks from corner to corner of it; "
          f"the escape's planner counts it: {'yes' if tiles >= 16 else 'no'} (FinalePlanner._SMALLEST_CALM_AREA 16)")

print("\n== 2. The lower sidewalk, the rings and the thumbs (world px) ==")
STREET, BARS, HALF = 192.0, 15.5, 180.0
RUN = 24.5        # TouchControls.RUN_RADIUS 49 design px
TIP = 12.0        # the thumb's tip over its ring's top, the estimate of the evidence folder's README (19 mm on a screen 68 mm high)
for label, under in (("rings where they are (120 design px under the middle)", 60.0), ("the lower rings (200)", 100.0)):
    ring = under - RUN
    thumb = ring - TIP
    least = STREET - HALF
    print(f"  {label}: a ring's top {ring:.1f} under the screen's middle, a thumb's tip {thumb:.1f}")
    print(f"    the camera's middle over the street's lower edge: {least:.1f} (the far sidewalk whole; {least + BARS:.1f} clear of the meter bars) "
          f"to {ring:.1f} (above the rings) or {thumb:.1f} (above the thumbs)")
    for where, s in (("against the houses", 14.0), ("the middle line", 32.0), ("against the curb", 50.0), ("the middle line, facing up the screen", 64.2)):
        print(f"      the camera on her, {where} ({s:.1f}): {max(0.0, s - ring):.1f} px of her sidewalk in the rings' rows, {max(0.0, s - thumb):.1f} in the thumbs'")

print("\n== 3. The repair van (89.3 px long, 57.4 as seen on a street up) with its site behind it ==")
for label, length, site in (("a street running across", 89.3, 32.0), ("a street running up, the site as deep as 20 to 32 px as seen", 57.4, 32.0)):
    for tiles in (0, 1):
        middle = 16 + tiles * TILE
        van = max(0.0, length / 2 - middle)
        both = max(0.0, length / 2 + site - middle)
        print(f"  {label}, the van's middle {middle} px from the junction: the van reaches {van:.1f} px into the corner of 64 and leaves {64 - van:.1f}; "
              f"its site behind it, when behind is the junction's side, {both:.1f} and leaves {64 - both:.1f}"
              f"{'  SHUT' if 64 - both < HER else ''}")

print("\n== 4. The start values again ==")
zone = math.hypot(27 * TILE, 26 * TILE) / WALK
for mult in (18, 17, 16):
    rate = 0.42 * mult
    fill = 100 / rate
    block = 50 / rate / (math.sqrt(2) * 320 / WALK)
    strip = 100 / (rate * math.sqrt(2)) / (27 * TILE / WALK)
    print(f"  calm x {mult}: {rate:.2f} a second, a zone {fill:.1f} s against {zone:.1f} across: {fill / zone:.2f} walks; a block {block:.2f}; a strip {strip:.2f}")
mean = (544 + 512) / 2
print(f"  mean period {mean:.0f} px, x{mean / 448:.3f}; the clock at most 210 x {mean / 448:.3f} = {210 * mean / 448:.0f}, curfew {180 * mean / 448:.0f}; the street rate then {0.42 * 448 / mean:.3f}")
street = lambda a, u: 1600 * 1600 / a + 1600 * 1600 / u
crowd = street(544, 512) / street(448, 448)
print(f"  street in the crowd's box x{crowd:.3f}: people {[round(n * crowd) for n in (200, 150, 42, 70)]}")
print(f"  the bar's fall that gives back today's {3.8 * 448 / WALK:.1f} points a period: {3.8 * 448 / mean + 2.2:.2f}")
for name, tiles, new in (("dog walker", 30, 36), ("patrol", 40, 48), ("van, column", 50, 60), ("no length", 24, 28), ("park", 30, 36), ("crossing search", 10, 12)):
    print(f"  {name}: {tiles / 14:.2f} periods today, {new / 16.5:.2f} at {new} tiles")
travel = 512 / 157.5
for wave in (3, 2):
    cycle = 2 * wave * travel
    print(f"  the lights at a wave of {wave}: cycle {cycle:.1f} s, the main road green {cycle - 9:.1f} ({100 * (cycle - 9) / cycle:.0f}%), her longest wait {cycle - 7:.1f} s")
print(f"  the map {11 * 10 + 12 * 7} by {11 * 10 + 12 * 6} tiles; the draw band {17 * TILE} px")
for side, at in (("west", 5), ("east", 5)):
    edge = (5.5 + 3.5) if side == "west" else (10 - 5.5 + 3.5)
    print(f"  the raid's patrol car from the tile the code counts from (the block's sixth) to the middle of the {side} junction: {edge:.1f} tiles")
print(f"  the raid's vans' middles at {(5 - 3 + 0.5) * TILE:.0f} and {(5 + 3 + 0.5) * TILE:.0f} px of a block of 320")
