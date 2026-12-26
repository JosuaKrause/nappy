"""Probe j1 (round 2, the joint plan): arithmetic behind the plan's decisions, over constants of main
named beside each line and over the outputs of the other probes.

Run:  <repo venv>/bin/python -I j1_numbers.py --tree <scratch export of main> --lots <j2 output, row rule>
          --lots-today <p6_block8.out.txt>

Sections:
  1. the factors the city's size gives a length, a time and a rate;
  2. how far noise carries: every row's outer radius against the street's width, at each factor;
  3. the meters and the day's clock: the calm zone's relation and the day's two relations;
  4. lengths along a street written by hand: beats, routes, cuts, reaches;
  5. the curb-or-middle rule on a sidewalk of 64 px, for every vehicle, curb line and threshold;
  6. the water tower against the roofs it stands on;
  7. a street tree's crown: what it covers, today's and two sizes;
  8. the building's shadow in px for each rule.
"""
import argparse
import math
import re
from pathlib import Path

from PIL import Image

TILE, WALK = 32, 92.0
METER = 100.0


def factors():
    print("== 1. The factors ==")
    today = (8 + 6) * TILE
    across, up = (12 + 7) * TILE, (12 + 6) * TILE
    mean = (across + up) / 2
    print(f"a block's side: 256 -> 384 px, x{384 / 256:.2f}")
    print(f"a period (a block and the street after it) today {today} px, walked in {today / WALK:.2f} s")
    print(f"  along a street across (over a street running up, 7 tiles): {across} px, x{across / today:.3f}, {across / WALK:.2f} s")
    print(f"  along a street up (over a street running across, 6 tiles): {up} px, x{up / today:.3f}, {up / WALK:.2f} s")
    print(f"  the mean of the two: {mean:.0f} px, x{mean / today:.3f}; the plan's round factor for a time is 4/3 and for a rate 3/4")
    z0 = math.hypot(22 * TILE, 22 * TILE) / WALK
    z1 = math.hypot(31 * TILE, 30 * TILE) / WALK
    print(f"a calm zone of 2 by 2 blocks, corner to corner: {z0:.2f} s -> {z1:.2f} s, x{z1 / z0:.3f}")
    print("the walk from her door to the nearest calm area (probe p6, 40 cities, streets of 6): 45 -> 55 tiles, "
          f"{45 * TILE / WALK:.1f} -> {55 * TILE / WALK:.1f} s, x{55 / 45:.2f}; to the second: 54 -> 68 tiles, x{68 / 54:.2f}")
    print("a street's width: 192 -> 192 px across the screen (x1), 192 -> 224 px up it (x1.17, the signed plan)")
    return mean / today


def cost_rows(tree):
    text = (tree / "docs/COSTS.md").read_text()
    table = text.split("## Geometry and role", 1)[1].split("\n## ", 1)[0]
    rows = []
    for line in table.splitlines():
        cells = [c.strip() for c in line.strip().strip("|").split("|")]
        if len(cells) < 8 or cells[0] in ("id", "") or set(cells[0]) <= set("- "):
            continue
        try:
            rows.append((cells[0], cells[1], float(cells[5]), float(cells[6])))
        except ValueError:
            continue
    return rows


def reaches(tree):
    print("\n== 2. How far noise carries: every row's outer radius against the street (docs/COSTS.md) ==")
    rows = cost_rows(tree)
    outers = sorted(r[3] for r in rows)
    print(f"{len(rows)} rows; outer radii, px: least {outers[0]:.0f}, median {outers[len(outers) // 2]:.0f}, most {outers[-1]:.0f}; "
          f"{sum(1 for o in outers if o == 120)} rows stand at exactly 120")
    print("from the middle of her sidewalk the middle of the far one is 128 px away on a street across and 160 on a street up (sidewalk 64, road 64 and 96)")
    for f, why in ((1.0, "kept"), (1.286, "the period along a street up"), (1.32, "the mean period"),
                   (1.357, "the period along a street across"), (1.5, "the block")):
        a = sum(1 for o in outers if o * f >= 128)
        u = sum(1 for o in outers if o * f >= 160)
        print(f"  radii x{f:<5} ({why}): {a} of {len(rows)} rows reach the far sidewalk's middle on a street across, {u} on a street up")
    print("so a field scaled with the block stops leaving the other sidewalk on 23 rows of a street across (29 -> 52) and on up to 24 of a street up (25 -> 49)")
    med = outers[len(outers) // 2]
    for name, period in (("today", 448), ("block 12, along a street up", 576), ("block 12, along a street across", 608)):
        print(f"  a field of the median outer radius ({med:.0f}) covers {100 * 2 * med / period:.0f}% of a period, {name}")
    print("the excitement bar's fall while walking (Tuning.EXCITEMENT_DECAY_WALKING 6.0 a second; its comment: a quiet street nets about 3.8 a second, so the crowd's floor there is about 2.2):")
    floor = 6.0 - 3.8
    for label, decay, period in (("today", 6.0, 448), ("block 12, kept", 6.0, 592), ("block 12, x3/4", 4.5, 592), ("block 12, 5.1", 5.1, 592)):
        net = decay - floor
        print(f"  {label}: net fall {net:.1f} a second; a period of quiet street ({period} px, {period / WALK:.2f} s) gives back {net * period / WALK:.1f} points; a full bar empties in {METER / net:.0f} s")
    print("one pass straight through a field, as arithmetic on the table's pass cost (the dose is the cost plus the decay over the time inside the outer radius):")
    by_id = {r[0]: r for r in rows}
    cost = {"busker": 34.7, "homeless_yeller": 40.0, "leaf_blower": 52.9, "loudspeaker": 40.0}
    for name in ("busker", "leaf_blower", "homeless_yeller", "loudspeaker"):
        outer = by_id[name][3]
        inside = 2 * outer / WALK
        dose = cost[name] + 6.0 * inside
        kept_51 = dose - 5.1 * inside
        scaled = dose * 4 / 3 - 6.0 * inside * 4 / 3
        print(f"  {name}: outer {outer:.0f}, {inside:.2f} s inside; costs {cost[name]:.1f} today; with the fall at 5.1, {kept_51:.1f}; "
              f"with its radii x4/3 and the fall kept, {scaled:.1f} (two in a row {2 * scaled:.0f} of the bar's 100, today {2 * cost[name]:.0f})")
    between = sorted(r[0] for r in rows if 128 <= r[3] < 160)
    print(f"rows whose field ends between 128 and 160 px, which reach the far sidewalk's middle on a street across and not on one up: {', '.join(between)}")
    standing = sorted(r[0] for r in rows if r[3] >= 128)
    print(f"the {len(standing)} rows that reach it today: {', '.join(standing)}")

def calm(block, street_x, street_y, gain, m):
    fill = METER / (gain * m)            # a zone of four blocks
    block_fill = METER / (gain * m * 2.0)
    strip_fill = METER / (gain * m * 2.0 / math.sqrt(2.0))
    zx, zy = (2 * block + street_x) * TILE, (2 * block + street_y) * TILE
    zone_cross = math.hypot(zx, zy) / WALK
    block_cross = math.sqrt(2) * block * TILE / WALK
    return fill, zone_cross, fill / zone_cross, block_fill / block_cross, min(strip_fill / (zx / WALK), strip_fill / (zy / WALK))


def meters():
    print("\n== 3. The meters and the day's clock ==")
    print("the calm zone's relation of tests/test_generator.gd (one traverse is not a whole meter; a block and a zone cost about the same a traverse):")
    print("  lattice                       walking gain  calm x   calm rate   zone fill  traverse  laps: zone block strip")
    for label, block, sx, sy, gain, m in (
            ("today", 8, 6, 6, 0.42, 21.0),
            ("block 12, nothing moved", 12, 7, 6, 0.42, 21.0),
            ("block 12, calm x 15", 12, 7, 6, 0.42, 15.0),
            ("block 12, calm x 14", 12, 7, 6, 0.42, 14.0),
            ("block 12, gain x3/4, calm x 21", 12, 7, 6, 0.315, 21.0),
            ("block 12, gain x3/4, calm x 20", 12, 7, 6, 0.315, 20.0),
            ("block 12, gain x3/4, calm x 19", 12, 7, 6, 0.315, 19.0)):
        fill, cross, zl, bl, sl = calm(block, sx, sy, gain, m)
        print(f"  {label:30s} {gain:5.3f}       {m:4.1f}    {gain * m:5.2f}/s    {fill:5.2f} s   {cross:5.2f} s   {zl:4.2f}  {bl:4.2f}  {sl:4.2f}"
              f"{'   FAILS' if min(zl, bl, sl) <= 1.0 else ''}")
    print("the day (Tuning: 'a whole day of clean street walking reaches 88% of the meter'; tests/test_meters.gd holds it over day_length()):")
    for label, day, curfew, gain in (("today", 210.0, 180.0, 0.42), ("clock kept, gain kept", 210.0, 180.0, 0.42),
                                     ("clock x4/3, gain kept", 280.0, 240.0, 0.42), ("clock x4/3, gain x3/4", 280.0, 240.0, 0.315)):
        print(f"  {label:24s} day {day:.0f} s, curfew {curfew:.0f} s: a day of street alone reaches {gain * day:.0f}% and {gain * curfew:.0f}%")
    for label, leg_tiles, zone, gain, m, day in (("today", 45, 10.82, 0.42, 21.0, 210.0),
                                                ("block 12, nothing moved", 55, 15.00, 0.42, 21.0, 210.0),
                                                ("block 12, clock x4/3, gain x3/4, calm x 20", 55, 15.00, 0.315, 20.0, 280.0)):
        leg = leg_tiles * TILE / WALK
        fill = (METER - gain * leg) / (gain * m)
        total = leg + fill + leg
        print(f"  a day walked well, {label}: out {leg:.1f} s (the meter at {gain * leg:.1f}), calm {fill:.1f} s, back {leg:.1f} s = {total:.1f} s, "
              f"{100 * total / day:.0f}% of the clock; the walk out fills {gain * leg:.1f} points")
    travel0 = 448 / 157.5
    travel1 = 576 / 157.5
    print("the lights (Tuning.signal_cycle_seconds(): twice SIGNAL_PROGRESSION_BLOCKS times a car's travel over a period of the main road, which runs up):")
    for label, travel, wave in (("today, wave 3", travel0, 3), ("block 12, wave 3", travel1, 3), ("block 12, wave 2", travel1, 2)):
        cycle = 2 * wave * travel
        green = cycle - 5 - 4
        print(f"  {label}: cycle {cycle:.1f} s, main green {green:.1f} s ({100 * green / cycle:.0f}%), her longest wait to cross the main road {cycle - 5 - 2:.1f} s")


def lengths():
    print("\n== 4. Lengths along a street written by hand ==")
    print("in periods of the lattice (a period 14 tiles today; 18 along a street up and 19 along one across on a block of 12):")
    rows = (("pacing beat, the man who shouts (30 px/s)", 8, 12, 30.0),
            ("pacing beat, the chatting mother (26 px/s)", 8, 12, 26.0),
            ("the dog walker's route (32 px/s)", 30, 40, 32.0),
            ("the police patrol's route (74 px/s)", 40, 54, 74.0),
            ("the unmarked van's route (130 px/s)", 50, 68, 130.0),
            ("the army column's route (120 px/s)", 50, 68, 120.0),
            ("a route with no length written (RouteSpec.DEFAULT_TILES)", 24, 32, 0.0))
    for name, tiles, new, speed in rows:
        line = (f"  {name}: {tiles} tiles = {tiles / 14:.2f} periods today; kept, {tiles / 18.5:.2f} on 12; "
                f"at {new} tiles {new / 18.5:.2f}")
        if speed:
            line += f"; one way {tiles * TILE / speed:.1f} s -> {new * TILE / speed:.1f} s"
        print(line)
    print("  a beat of 8 passes a junction box or a side route from 100% of sidewalk tiles on a block of 8 (p6), 73% on 12, and a beat of 12 from 100% on 12 (j2)")
    print("cuts into a block (tiles), against a block of 8 and of 12:")
    for name, tiles, new, note in (
            ("the plaza in a shops' block (SQUARE_SIZE_TILES)", 4, 6, "half the block's side both times"),
            ("a court (COURTYARD_SIZE_TILES)", 4, 6, "6 wide; 4 deep, since 4 rows of building stand north and south of it"),
            ("the apartment court (APARTMENT_COURT_TILES) in a mass of 22 -> 30 or 31", 10, 14, "leaves 8 tiles of building a side where it leaves 6"),
            ("the crane's strip (RoadClosure.CRANE_REACH_TILES)", 7, 7, "kept: the reach of a crane's arm, a vehicle's"),
            ("the search for a crossing (NearestCrossing.SEARCH_TILES)", 10, 14, "a crossing is at a junction, at most half a period off: 7 tiles today, 9.5 on 12")):
        print(f"  {name}: {tiles} -> {new}; {note}")
    court0 = math.sqrt(2) * 10 * TILE / WALK
    court1 = math.sqrt(2) * 14 * TILE / WALK
    print(f"  the apartment court's own relation (its comment: 'crosses in 4.9s against the 5.7s it fills in'): today {court0:.1f} s against "
          f"{METER / (0.42 * 21 * 2):.1f} s; at 14 tiles {court1:.1f} s against {METER / (0.315 * 20 * 2):.1f} s (gain x3/4, calm x 20)")


VEHICLES = (  # the signed plan's 4.1: depth as seen heading across, width heading up
    ("crowd car, taxi, police car", 30.1, 46.7),
    ("delivery van and truck", 32.3, 50.2),
    ("ice cream truck", 31.8, 49.4),
    ("repair van alone", 32.3, 50.2),
    ("repair van with its hole beside it (across) or behind it (up)", 52.3, 50.2),
    ("unmarked van, army truck, backing truck (along the street)", 31.8, 49.4),
    ("fire truck", 34.2, 53.2),
    ("moving van, from the clips' 27.3 to 27.7 and 9 to 10 left at 4 px in", 32.5, 50.5),
)


def curb_or_middle():
    print("\n== 5. The curb-or-middle rule on a sidewalk of 64 px (she needs 28) ==")
    print("at the curb if that leaves under the threshold toward the house, otherwise centered; 'curb' is the line the footprint's side stands on, px in from the sidewalk band's edge")
    for threshold in (28.0, 24.0, 20.0):
        print(f" threshold {threshold:.0f}:")
        for name, depth, width in VEHICLES:
            cells = []
            for street, size in (("across", depth), ("up", width)):
                outcomes = []
                for inset in (0.0, 2.4, 4.0):
                    left = 64.0 - inset - size
                    if left < threshold:
                        outcomes.append(f"curb {inset:.1f}/{left:.1f}")
                    else:
                        gap = (64.0 - size) / 2
                        outcomes.append(f"middle {gap:.1f}/{gap:.1f}")
                kinds = {o.split()[0] for o in outcomes}
                near = min(abs(64.0 - inset - size - threshold) for inset in (0.0, 2.4, 4.0))
                cells.append(f"{street}: " + "; ".join(outcomes) + ("  << the curb's line decides" if len(kinds) > 1 else "")
                             + f"  (nearest to the threshold: {near:.1f} px)")
            print(f"  {name}\n      " + "\n      ".join(cells))
    print(" the player was shown a van at the curb leaving 24 of her 28 on a street across and asked for the middle, and a truck leaving 14 on a street up stays at the curb (amber-lemur)")
    print(" what these footprints leave at the curb, any curb line from 0 to 4 px in: on a street up at most 17.3 (a car), on a street across at least 25.8 (the fire truck), the repair van with its hole aside;")
    print(" a threshold of 20 is 2.7 px from the first and 5.8 from the second, and the widest gap it leaves at a curb is 20 px, 8 under her 28")

def lots_of(path, marker):
    text = Path(path).read_text()
    for line in text.splitlines():
        if marker in line:
            pairs = re.findall(r"(\d+)x(\d+):(\d+)", line.split("count", 1)[1])
            return [(int(d), int(w), int(n)) for d, w, n in pairs]
    raise SystemExit(f"no line with {marker!r} in {path}")


def tower(lots_path, today_path):
    print("\n== 6. The water tower against the roofs it stands on ==")
    print("the picture a tower makes through the vehicles' camera, from the front of its foot to the far rim of its top (probe p9): 9 m to the top with a tank 4 m across is 100 px wide and 236.6 high; it scales with the tower")
    lots = lots_of(lots_path, "lots of homes and shops")
    total = sum(n for _, _, n in lots)
    print(f"roofs: {total} lots of homes and shops over 40 cities on a block of 12 with the row rule (probe j2); a front of 2 or 3 storeys, each half the time, "
          "never more than leaves two rows of roof; a thing stands on no outermost row or column of its roof (Building._roof_interior_cells()), "
          "and its picture's top stays inside its lot")
    roofs = {}
    for depth, width, n in lots:
        for storeys in (2, 3):
            s = min(storeys, max(1, (depth - 2) // 2))
            rows = depth - 2 * s
            roofs[(rows, width)] = roofs.get((rows, width), 0.0) + n / 2
    by_rows = {}
    for (rows, width), n in roofs.items():
        by_rows[rows] = by_rows.get(rows, 0.0) + n
    print("  roofs by their rows: " + ", ".join(f"{rows} rows {100 * n / total:.0f}%" for rows, n in sorted(by_rows.items())))
    furnished = sum(n for (rows, width), n in roofs.items() if rows >= 3 and width >= 3)
    print(f"  roofs with an inner cell at all (3 rows and 3 columns or more), which are the roofs that carry anything: {100 * furnished / total:.0f}%")
    print("  tower                               picture w x h   of true   roofs that hold it   of the roofs that carry anything   rows to stand in, mean")
    for label, scale in (("today's tank, enlarged to K's 2.5 m", 56 / 236.6), ("design-fable.md's, 84 units", 84.3 / 236.6),
                         ("3 rows of roof (96 px)", 96 / 236.6), ("4 rows of roof (128 px)", 128 / 236.6),
                         ("4.5 rows (144 px)", 144 / 236.6), ("5 rows of roof (160 px)", 160 / 236.6),
                         ("6 rows (192 px)", 192 / 236.6), ("true size, 9 m (plan-opus.md)", 1.0)):
        high = 236.6 * scale
        wide = 100.0 * scale
        span = math.ceil(wide / TILE)
        held = 0.0
        places = 0.0
        for (rows, width), n in roofs.items():
            if rows < 3 or width - 2 < span:
                continue
            fit = min(rows - 2, math.floor((rows * TILE - high) / TILE))
            if fit >= 1:
                held += n
                places += n * fit
        mean = places / held if held else 0.0
        print(f"  {label:36s} {wide:5.0f} x {high:5.0f}   {scale:4.2f}      {100 * held / total:5.1f}%              {100 * held / max(furnished, 1):5.1f}%"
              f"                        {mean:.1f}")
    today = lots_of(today_path, "P6 lots")
    t_total = sum(n for _, _, n in today)
    t_ok = 0
    for depth, width, n in today:
        wall = min(3, min(depth - 1, math.floor(depth * 0.55)))
        if depth - wall >= 3 and width >= 3:
            t_ok += n
    print(f"  for comparison, today (block 8, probe p6, every lot, a front of three rows where the lot allows): {100 * t_ok / t_total:.0f}% of roofs have an inner cell")
    for name, metres in (("the tower at 128 px", 9.0 * 128 / 236.6), ("at 144 px", 9.0 * 144 / 236.6), ("at 160 px", 9.0 * 160 / 236.6)):
        print(f"  {name}: {metres:.1f} m to its top at K, {metres * 19.15:.0f} px of height on the screen, its tank {4.0 * metres / 9.0 * 25:.0f} px across; "
              f"its shadow's far end {0.65 * metres * 19.15:.0f} px west and as far south on the map at RoofSilhouettes.FALL 0.65")


def crown_rows(path):
    image = Image.open(path).convert("RGBA")
    alpha = image.getchannel("A")
    w, h = image.size
    widths = []
    for y in range(h):
        widths.append(sum(1 for x in range(w) if alpha.getpixel((x, y)) > 32))
    foot = max(y for y in range(h) if widths[y])
    trunk = min(widths[foot - 6:foot + 1])
    crown = [(foot - y, widths[y]) for y in range(h) if widths[y] > trunk + 4]
    return crown, foot


def trees(tree):
    print("\n== 7. A street tree's crown: what it covers ==")
    shapes = []
    for name in ("tree_a", "tree_b"):
        crown, _ = crown_rows(tree / "art/illustrated/svg-transfer/props" / f"{name}.png")
        low = min(h for h, _ in crown)
        high = max(h for h, _ in crown)
        area = sum(w for _, w in crown)
        widest = max(w for _, w in crown)
        print(f"today's {name}: its crown is drawn from {low} to {high} px above its foot, {widest} px at its widest, {area} px2")
        shapes.append((f"today's {name}", low, high, widest, area))
    for label, low, high, wide in (("a young tree at K, 5 m (plan-opus.md)", 46, 96, 75),
                                   ("a newly planted tree at K, 3.75 m (this plan)", 46, 72, 44)):
        area = math.pi / 4 * wide * (high - low)
        print(f"{label}: crown from {low} to {high} px above its foot, {wide} px wide, an ellipse of {area:.0f} px2")
        shapes.append((label, low, high, wide, area))
    print("a figure standing d px north of the trunk is drawn from d to d + its height above the tree's foot; rows of it under the crown, of a walker's 34 and a parent's 44, "
          "at 0, 16, 32 and 48 px north (48 is the wall's foot from a tree on the north curb):")
    for label, low, high, wide, area in shapes:
        cells = []
        for d in (0, 16, 32, 48):
            walker = max(0, min(d + 34, high) - max(d, low))
            parent = max(0, min(d + 44, high) - max(d, low))
            cells.append(f"{d} px: {walker} and {parent}")
        print(f"  {label}: " + "; ".join(cells))
    print("where a tree stands (StreetTrees: the sidewalk tile at the curb, both curbs): its foot is 16 px from the road and 48 px from the wall")
    for label, low, high, wide, area in shapes:
        road = max(0, min(high, 16 + 64) - max(low, 16))
        far_lane = max(0, min(high, 80) - max(low, 48))
        wall = max(0, high - max(low, 48))
        print(f"  {label}: on the south curb of a street across its crown lies over {road} px of the road's 64 ({far_lane} of them the far lane's 32); "
              f"on the north curb over {wall} px of the front's foot; a car is 88.5 px long and the crown {wide}")


def shadows():
    print("\n== 8. A building's shadow, px on the map, as far west as south ==")
    print("the player's rule (M122): one tile, 32 px, at any height")
    for fall, name in ((0.5, "the people's and cars' rule, half the height (coral-hedgehog)"), (0.65, "the roof things' rule (RoofSilhouettes.FALL)")):
        cells = ", ".join(f"{s} storeys {fall * 64 * s:.0f} px" for s in (1, 2, 3, 4, 5))
        print(f"  by height, {name}: {cells}")
    print("  a sidewalk is 64 px, an alley 64, a road 64 or 96: at half the height a front of 2 storeys shades its whole sidewalk and one of 3 reaches 32 px into the road")


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--tree", required=True)
    ap.add_argument("--lots", required=True)
    ap.add_argument("--lots-today", required=True)
    args = ap.parse_args()
    tree = Path(args.tree)
    factors()
    reaches(tree)
    meters()
    lengths()
    curb_or_middle()
    tower(args.lots, args.lots_today)
    trees(tree)
    shadows()


main()
