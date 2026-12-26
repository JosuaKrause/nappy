"""Probe t2 (the amendment for a block of 10): the arithmetic of the plan's sections 3.4, 3.5 and 4,
and of the camera's rule, at a block of 10 tiles on the signed streets (7 tiles on a street running
up, 6 across, sidewalks of 64 px). Built on the plan's j1_numbers.py and p10_numbers.py; each line
names the constant of main it reads. No Godot.

Run:  python3 -I t2_numbers_at_10.py --lots <t1's output at a block of 10> --lots-12 <the plan's j2_block12_rows4.out.txt>

Sections:
  1. the factors a block of 10 gives a length and a time, beside a block of 12 and today;
  2. the calm zone's relation and the day's;
  3. the lights;
  4. lengths written in tiles;
  5. the crowd's box and a street's sections;
  6. a parked vehicle in the middle of a sidewalk of 64 px;
  7. the water tower, one section shorter, against the roofs of a block of 10 and of 12;
  8. the screen, the rings and the two sidewalks of a street running across.
"""
import argparse
import math
import re
from pathlib import Path

TILE, WALK, METER = 32, 92.0, 100.0
SIDEWALK = 64.0
HER = 28.0


def lattice(block, up=7, across=6):
    return dict(block=block, along_across=(block + up) * TILE, along_up=(block + across) * TILE,
                mean=((block + up) + (block + across)) * TILE / 2, up=up, across=across)


def factors():
    print("== 1. The factors ==")
    today = 14 * TILE
    for name, L in (("today (block 8, streets 6 and 6)", lattice(8, 6, 6)), ("block 10", lattice(10)), ("block 12", lattice(12))):
        b = L["block"]
        zone = math.hypot((2 * b + L["up"]) * TILE, (2 * b + L["across"]) * TILE) / WALK
        print(f"{name}: a block's side {b * TILE} px (x{b / 8:.2f}); a period along a street across {L['along_across']} px, "
              f"{L['along_across'] / WALK:.2f} s (x{L['along_across'] / today:.3f}); along a street up {L['along_up']} px, "
              f"{L['along_up'] / WALK:.2f} s (x{L['along_up'] / today:.3f}); the mean {L['mean']:.0f} px (x{L['mean'] / today:.3f})")
        print(f"   a calm zone of 2 by 2 blocks, corner to corner: {zone:.2f} s; the map {11 * b + 12 * L['up']} by {11 * b + 12 * L['across']} tiles, "
              f"{(11 * b + 12 * L['up']) * TILE} by {(11 * b + 12 * L['across']) * TILE} px; a junction box {L['up']} by {L['across']} tiles; "
              f"the screen {640 / L['along_across']:.2f} periods wide and {360 / L['along_up']:.2f} high; a front {b // 2} bays of 64 px")
    print("her door to the nearest calm ground, median over 40 cities on streets of 6 (probes p6 and t1): 45 tiles today, 50 at a block of 10, 55 at 12: "
          f"{45 * TILE / WALK:.1f}, {50 * TILE / WALK:.1f} and {55 * TILE / WALK:.1f} s (x{50 / 45:.2f} and x{55 / 45:.2f}); to the second: 54, 61 and 68 tiles")


def calm(block, up, across, gain, m):
    fill = METER / (gain * m)
    block_fill = METER / (gain * m * 2.0)
    strip_fill = METER / (gain * m * 2.0 / math.sqrt(2.0))
    zx, zy = (2 * block + up) * TILE, (2 * block + across) * TILE
    zone_cross = math.hypot(zx, zy) / WALK
    block_cross = math.sqrt(2) * block * TILE / WALK
    return fill, zone_cross, fill / zone_cross, block_fill / block_cross, min(strip_fill / (zx / WALK), strip_fill / (zy / WALK))


def meters():
    print("\n== 2. The meters and the day's clock ==")
    print("the calm zone's relation of tests/test_generator.gd (one walk across is not a whole meter; a block and a zone cost about the same a walk):")
    print("  lattice                          street rate  calm x   calm rate   zone fill  across   laps: zone block strip")
    for label, block, up, across, gain, m in (
            ("today", 8, 6, 6, 0.42, 21.0),
            ("block 10, nothing moved", 10, 7, 6, 0.42, 21.0),
            ("block 10, calm x 18", 10, 7, 6, 0.42, 18.0),
            ("block 10, calm x 17.5", 10, 7, 6, 0.42, 17.5),
            ("block 10, calm x 17", 10, 7, 6, 0.42, 17.0),
            ("block 10, street rate 0.3675, x 19.5", 10, 7, 6, 0.3675, 19.5),
            ("block 10, street rate 0.356, x 20", 10, 7, 6, 0.356, 20.0),
            ("block 12, calm x 15 (the plan)", 12, 7, 6, 0.42, 15.0)):
        fill, cross, zl, bl, sl = calm(block, up, across, gain, m)
        print(f"  {label:36s} {gain:6.4f}     {m:4.1f}    {gain * m:5.2f}/s    {fill:5.2f} s   {cross:5.2f} s   {zl:4.2f}  {bl:4.2f}  {sl:4.2f}"
              f"{'   FAILS' if min(zl, bl, sl) <= 1.0 else ''}")
    print("the day (Tuning: a whole day of street alone reaches 88% of the meter; tests/test_meters.gd holds it):")
    for label, day, curfew, gain in (("today", 210.0, 180.0, 0.42), ("clock x1.14 (the walked day's arithmetic), rate kept", 240.0, 206.0, 0.42),
                                     ("clock x1.14, rate 0.3675", 240.0, 206.0, 0.3675),
                                     ("clock x1.18 (the period, the most), rate 0.356", 248.0, 212.0, 0.356)):
        print(f"  {label:52s} day {day:.0f} s, curfew {curfew:.0f} s: a day of street alone reaches {gain * day:.0f}% and {gain * curfew:.0f}%")
    for label, leg_tiles, gain, m, day in (("today", 45, 0.42, 21.0, 210.0), ("block 10, nothing moved", 50, 0.42, 21.0, 210.0),
                                           ("block 10, calm x 17", 50, 0.42, 17.0, 210.0),
                                           ("block 12, nothing moved", 55, 0.42, 21.0, 210.0), ("block 12, calm x 15", 55, 0.42, 15.0, 210.0)):
        leg = leg_tiles * TILE / WALK
        fill = (METER - gain * leg) / (gain * m)
        total = leg + fill + leg
        print(f"  a day walked well, {label}: out {leg:.1f} s, calm {fill:.1f} s, back {leg:.1f} s = {total:.1f} s, {100 * total / day:.0f}% of a clock of {day:.0f} s")
    print("the apartment court's own relation (its comment: it crosses in 4.9 s against the 5.7 s it fills in; a court fills at twice the zone's rate):")
    for label, tiles, rate in (("today, 10 tiles", 10, 8.82), ("block 10, 10 tiles, calm rate 7.14", 10, 7.14), ("block 10, 12 tiles, calm rate 7.14", 12, 7.14),
                               ("block 12, 14 tiles, calm rate 6.30", 14, 6.30)):
        cross = math.sqrt(2) * tiles * TILE / WALK
        print(f"  {label}: crossed in {cross:.1f} s against {METER / (rate * 2):.1f} s to fill ({METER / (rate * 2) / cross:.2f})")
    print("the bar's fall while walking (Tuning.EXCITEMENT_DECAY_WALKING 6.0; a quiet street nets about 3.8 a second, so the crowd's floor is about 2.2):")
    floor = 2.2
    for label, decay, period in (("today", 6.0, 448), ("block 10, kept", 6.0, 528), ("block 10, 5.4", 5.4, 528), ("block 10, 5.1", 5.1, 528),
                                 ("block 12, 5.1 (the plan)", 5.1, 592)):
        net = decay - floor
        print(f"  {label}: net fall {net:.1f} a second; a period of quiet street ({period} px, {period / WALK:.2f} s) gives back {net * period / WALK:.1f} points; "
              f"a full bar empties in {METER / net:.0f} s")
    print(f"  the fall at which a period gives back today's 18.5: {18.5 * WALK / 528 + floor:.2f}")


def lights():
    print("\n== 3. The lights (Tuning.signal_cycle_seconds(): twice SIGNAL_PROGRESSION_BLOCKS times a car's travel over a period of the main road, which runs up) ==")
    for label, period, wave in (("today, wave 3", 448, 3), ("block 10, wave 3", 512, 3), ("block 10, wave 2", 512, 2), ("block 12, wave 3", 576, 3), ("block 12, wave 2", 576, 2)):
        travel = period / 157.5
        cycle = 2 * wave * travel
        green = cycle - 5 - 4
        wait = cycle - 5 - 2
        print(f"  {label}: cycle {cycle:.1f} s, main green {green:.1f} s ({100 * green / cycle:.0f}%), her longest wait to cross the main road {wait:.1f} s, "
              f"{wait / (period / WALK):.1f} periods of walking")


def lengths():
    print("\n== 4. Lengths written in tiles (a period is 14 tiles today; 16 and 17 at a block of 10, mean 16.5; 18 and 19 at 12, mean 18.5) ==")
    rows = (("the dog walker's route (32 px/s)", 30, 36, 40, 32.0), ("the police patrol's route (74 px/s)", 40, 48, 54, 74.0),
            ("the unmarked van's route (130 px/s)", 50, 60, 68, 130.0), ("the army column's route (120 px/s)", 50, 60, 68, 120.0),
            ("a route with no length written (RouteSpec.DEFAULT_TILES)", 24, 28, 32, 0.0),
            ("the hints' search for a crossing (NearestCrossing.SEARCH_TILES)", 10, 12, 14, 0.0),
            ("the least walk from her door to a park (MIN_HOME_TO_PARK_TILES)", 30, 36, 40, 92.0))
    for name, tiles, ten, twelve, speed in rows:
        line = (f"  {name}: {tiles} tiles = {tiles / 14:.2f} periods today; kept at a block of 10, {tiles / 16.5:.2f}; at {ten} tiles, {ten / 16.5:.2f} "
                f"(the plan at 12: {twelve} tiles, {twelve / 18.5:.2f})")
        if speed:
            line += f"; one way {tiles * TILE / speed:.1f} s -> {ten * TILE / speed:.1f} s"
        print(line)
    for name, tiles, ten, speed in (("the beat of the man who shouts (30 px/s)", 8, 10, 30.0), ("the beat of the chatting mother (26 px/s)", 8, 10, 26.0)):
        print(f"  {name}: {tiles} tiles -> {ten}; one way {tiles * TILE / speed:.1f} s -> {ten * TILE / speed:.1f} s")
    print("  the patrol car's reach on the night of the raid: half her block and half the street it ends at: 4 + 3 = 7 tiles today, 5 + 3.5 = 8.5 at a block of 10 (9.5 at 12)")
    print("  a crossing is at most half a period off: 7 tiles today, 8.5 at a block of 10")
    print(f"  the draw band (Tuning.EVENT_DRAW_AHEAD, one period, the longer of the two): 448 px today, {17 * TILE} at a block of 10 (608 at 12)")
    print("  a block's own cuts: the plaza 4 of 8 today (half the side); at a block of 10 on even rows it is 4 (leaves 6 rows, two floors) or 6 (leaves 4 rows, one floor)")
    print("  the apartment mass: 22 tiles square today with a court of 10 (6 tiles of building a side); 26 by 27 at a block of 10: a court of 10 leaves 8 rows north and south, "
          "one of 12 leaves 7 (6 and 8 on even rows)")


def crowd_and_sections():
    print("\n== 5. The crowd's box and a street's sections ==")
    box = 1600.0
    base = None
    for name, across, up in (("today", 448.0, 448.0), ("block 10", 544.0, 512.0), ("block 12", 608.0, 576.0)):
        length = box * (box / across) + box * (box / up)
        base = base or length
        print(f"  {name}: {length:.0f} px of street in the crowd's box of 1,600 px ({length / base:.2f} of today's); unmoved, the sidewalks are {base / length:.2f} times as full")
    for acts, name in (((200, 150, 42, 70), "walkers (Tuning.CROWD_PEDESTRIANS_PER_ACT)"),):
        print(f"  {name} {acts}: x0.85 -> {tuple(int(a * 0.85 + 0.5) for a in acts)}; the plan at 12, x0.76 -> {tuple(int(a * 0.76 + 0.5) for a in acts)}")
    for block in (8, 10, 12):
        ends = [round(block * k / 3.0) for k in (1, 2, 3)]
        sections = [ends[0], ends[1] - ends[0], ends[2] - ends[1]]
        print(f"  block {block}: a street's three sections (StreetLocations.SECTION_ENDS) {sections} tiles = {[s * TILE for s in sections]} px")
    print("  a lane of real-size cars over a block and its street (the signed plan's 3.5: a car and its least gap are 102.5 px heading across, 70.9 heading up):")
    for name, across, up in (("the signed plan (block 8, streets 7 and 6)", 480.0, 448.0), ("block 10", 544.0, 512.0), ("block 12", 608.0, 576.0)):
        print(f"    {name}: {across / 102.5:.1f} on a street running across, {up / 70.9:.1f} on one running up")


VEHICLES = (  # the signed plan's 4.1: the footprint as seen, its depth heading across and its width heading up
    ("crowd car, taxi", 30.1, 46.7), ("police car", 30.1, 46.7), ("delivery van and truck", 32.3, 50.2), ("ice cream truck", 31.8, 49.4),
    ("repair van", 32.3, 50.2), ("unmarked van, army truck", 31.8, 49.4), ("moving van (from the clips, measured at its install)", 32.5, 50.5),
    ("fire truck", 34.2, 53.2), ("riot van (about 38 deep with its boards, measured at its install)", 38.0, None),
    ("a wreck lying across its street on a street across, along it on a street up", 56.9, 46.7),
)


def middle():
    print("\n== 6. A parked vehicle with its footprint's middle on the middle of a sidewalk of 64 px (she needs 28) ==")
    for name, depth, width in VEHICLES:
        a = (SIDEWALK - depth) / 2
        u = (SIDEWALK - width) / 2 if width else None
        print(f"  {name}: on a street across {a:.1f} px free on each side ({HER - a:.1f} under her 28)"
              + (f"; on a street up {u:.1f} ({HER - u:.1f} under)" if u is not None else "; on a street up by its measure")
              + (f"; at the curb, as signed for a street up, it left {SIDEWALK - width:.1f} on one side" if width else ""))
    print("  a footprint shuts a sidewalk of 64 from its middle when it is wider than 64 - 2 x 28 = 8 px; nothing turns with the curb's line, since none is read")
    print("  its field's point moves with it: from the middle of the curb tile (16 px in) to the band's middle (32), 16 px toward the house on both kinds of street")
    print("  the repair van's site (the hole, its frame and cones, 20 px across in the signed table: 52.3 less 32.3) beside the van in the middle: "
          f"{(SIDEWALK - 32.3) / 2:.1f} px a side on a street across, {(SIDEWALK - 50.2) / 2:.1f} on a street up, so it stands behind the van on both")
    for name, long in (("the delivery truck", 85.9), ("the repair van", 89.3)):
        print(f"  {name} ({long} long) with a site of 32 px behind it is {long + 32:.0f} px along its sidewalk; a section of a block of 10 is 96, 128 and 96 px")


def lots_of(path, marker):
    for line in Path(path).read_text().splitlines():
        if marker in line:
            pairs = re.findall(r"(\d+)x(\d+):(\d+)", line.split("count", 1)[1])
            return [(int(d), int(w), int(n)) for d, w, n in pairs]
    raise SystemExit(f"no line with {marker!r} in {path}")


def tower(lots10, lots12):
    print("\n== 7. The water tower against the roofs it stands on ==")
    print("the plan's tower: its top 122.5 units up (4.9 m at K), a picture of 128 px from the front of its foot to the far rim of its top (236.6 px at 9 m, probe p9);")
    print("one section of its tank out (the sheet's model: the top at 103.1 units, three hoops where there were four): 4.1 m, "
          f"{103.1 * 19.15 / 25:.0f} px standing where it stood {122.5 * 19.15 / 25:.0f}, a picture of {128 - (122.5 - 103.1) * 19.15 / 25:.0f} px, "
          f"{103.1 / 25 / 9:.2f} of true; its shadow's far end {0.65 * 103.1 * 19.15 / 25:.0f} px west and south (61 before)")
    for label, path, marker in (("block 10 (probe t1)", lots10, "lots of homes and shops"), ("block 12 (the plan's j2)", lots12, "lots of homes and shops")):
        lots = lots_of(path, marker)
        total = sum(n for _, _, n in lots)
        roofs = {}
        for depth, width, n in lots:
            for storeys in (2, 3):
                s = min(storeys, max(1, (depth - 2) // 2))
                rows = depth - 2 * s
                roofs[(rows, width)] = roofs.get((rows, width), 0.0) + n / 2
        by_rows = {}
        for (rows, width), n in roofs.items():
            by_rows[rows] = by_rows.get(rows, 0.0) + n
        furnished = sum(n for (rows, width), n in roofs.items() if rows >= 3 and width >= 3)
        print(f" {label}: {total} lots of homes and shops; roofs by their rows: " + ", ".join(f"{rows} rows {100 * n / total:.0f}%" for rows, n in sorted(by_rows.items()))
              + f"; roofs with an inner cell (the ones that carry anything): {100 * furnished / total:.0f}%")
        print("   picture         of true   roofs that hold it   of the roofs that carry anything   rows to stand in, mean")
        for high, true in ((96.0, 0.41), (113.0, 0.46), (128.0, 0.54), (160.0, 0.68)):
            wide = 54.0
            span = math.ceil(wide / TILE)
            held = places = 0.0
            for (rows, width), n in roofs.items():
                if rows < 3 or width - 2 < span:
                    continue
                fit = min(rows - 2, math.floor((rows * TILE - high) / TILE))
                if fit >= 1:
                    held += n
                    places += n * fit
            print(f"   {high:5.0f} px        {true:4.2f}      {100 * held / total:5.1f}%              {100 * held / max(furnished, 1):5.1f}%"
                  f"                        {(places / held if held else 0):.1f}")
    print(" (the tank is 54 px across at both heights, so it spans two columns; the plan's table took the width as scaling with the height)")


def screen():
    print("\n== 8. The screen, the rings and a street running across (world px; the view is 640 by 360 at zoom 2) ==")
    ring_top_today = (480.0 - 49.0 - 360.0) / 2  # TouchControls.FOCUS_*.y less RUN_RADIUS, below the screen's middle
    ring_side = (640.0 - (240.0 + 49.0)) / 2     # the disc's far edge from the screen's middle
    bars = (15.0 + 16.0) / 2                      # MeterBar.BAR_TOP and BAR_HEIGHT
    print(f"  the covered corners (ScreenCover, the player's rule of feathery-lynx #581): below {ring_top_today:.1f} px under the screen's middle, beyond {ring_side:.1f} px to each side of it; "
          f"with the rings 200 design px under the middle (the entry bouncy-penguin's offer) below {ring_top_today + 40:.1f}")
    print(f"  the meter bars cover the top {bars:.1f} px")
    street = 192.0
    print(f"  a street running across is {street:.0f} px; above the rings' top the screen has {180 + ring_top_today:.1f} px, {180 + ring_top_today - street:.1f} more than the street; "
          f"under the bars {180 + ring_top_today - bars:.1f}, {180 + ring_top_today - bars - street:.1f} more")
    print("  she on the lower sidewalk, s px above its house edge (14 to 50; 32 is its middle line), the camera on her:")
    for s, name in ((14, "against the houses"), (16, "the lane by the houses"), (32, "the middle line"), (48, "the lane by the curb"), (50, "against the curb")):
        low = s  # the street's lower edge below the screen's middle
        top = street - s  # the far sidewalk's far edge above the screen's middle
        print(f"    {name:22s}: her sidewalk's lower edge {low} px under the middle ({max(0.0, low - ring_top_today):.1f} px of it in the corners' rows); "
              f"the far sidewalk's far edge {top:.0f} px over it ({max(0.0, top - 180):.0f} px off the screen, {max(0.0, top - (180 - bars)):.1f} px under the bars)")
    lead = 46.0 * 0.7
    print(f"  the look-ahead (Stroller.CAMERA_LOOK_AHEAD 46 px, 0.7 of it up and down the screen: {lead:.1f} px) when she faces up the screen from the middle line: "
          f"her sidewalk's lower edge {32 + lead:.1f} px under the middle, {32 + lead - ring_top_today:.1f} px of its 64 in the corners' rows (with the lower rings {max(0.0, 32 + lead - ring_top_today - 40):.1f})")
    print(f"  the camera on the street's middle: her sidewalk lies 32 to 96 px under the screen's middle, {96 - ring_top_today:.1f} of its 64 px in the corners' rows")
    print(f"  the camera's middle may stand from {street - 180:.0f} px (the far edge at the screen's top; {street - 180 + bars:.1f} under the bars) to {ring_top_today:.1f} px above the street's lower edge: "
          f"her sidewalk's middle line is at 32")
    print(f"  with the lower rings it may stand up to {ring_top_today + 40:.1f} px above the lower edge: the view then reaches {ring_top_today + 40 + 180 - street:.1f} px up the far fronts "
          f"({ring_top_today + 180 - street:.1f} today), of a ground floor of 64 and a door of 54")
    print("  along her sidewalk the corners begin 175.5 px to each side of the screen's middle; with the look-ahead of 46 px she sees her sidewalk "
          f"{ring_side + 46:.1f} px ahead and {ring_side - 46:.1f} behind before a corner's column, and 366 and 274 to the screen's edge above the rings")
    print("  on the upper sidewalk (s 142 to 178 above the lower edge) the lower sidewalk lies wholly in the corners' rows with today's rings and with the lower ones;")
    print(f"  a street running up is 224 px: from the middle of one sidewalk the far one lies 128 to 192 px to the side, {192 - ring_side:.1f} px of it in a corner's columns (none today, at 192)")


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--lots", required=True)
    ap.add_argument("--lots-12", required=True)
    args = ap.parse_args()
    factors()
    meters()
    lights()
    lengths()
    crowd_and_sections()
    middle()
    tower(args.lots, args.lots_12)
    screen()


main()
