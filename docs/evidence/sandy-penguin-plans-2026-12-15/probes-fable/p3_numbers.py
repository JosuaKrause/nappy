"""Probe 3 (round 2, Fable): the numbers the design argues from, worked out from constants named
beside them.  Run:  python3 -I p3_numbers.py --tree <scratch export of main>

Reads docs/COSTS.md of the tree for every row's reach; everything else is arithmetic on numbers of
src/autoload/tuning.gd, the signed plan (plan.md) and probe 1.
"""
import argparse
import math
import re
from pathlib import Path

TILE = 32
WALK = 92.0
BODY = 28.0            # twice Tuning.PLAYER_BODY_RADIUS
VIEW = (640.0, 360.0)  # twice Tuning.VIEW_HALF_EXTENT
LOOK_AHEAD = 46.0      # Stroller.CAMERA_LOOK_AHEAD; 0.643 of it up and down the screen
CAR_SPEED = (130.0, 185.0)
PITCH = math.radians(40.0)
S, C = math.sin(PITCH), math.cos(PITCH)
MOTHER, FATHER, WALKER = 45.0, 47.0, 39.0  # probe 1, px high as drawn

# Footprints at 1.9, as seen (plan.md 4.1): (deep on a street across, wide on a street up)
VANS = {
    "delivery van": (32.3, 50.2), "ice cream truck": (31.8, 49.4), "repair van": (32.3, 50.2),
    "unmarked van": (31.8, 49.4), "fire truck": (34.2, 53.2), "army truck": (31.8, 49.4),
    "crowd car": (30.1, 46.7),
}


def facade():
    print("== 1. What a person needs of a front, and what each factor gives (px as drawn) ==")
    # real measures over a person of 1.68 m
    real = {"door leaf high": 2.03 / 1.68, "door leaf wide": 0.90 / 1.68, "storey": 2.9 / 1.68,
            "shop storey": 3.6 / 1.68, "window high": 1.3 / 1.68, "window wide": 0.9 / 1.68,
            "shop front wide": 5.0 / 1.68}
    # heights are drawn at cos(40) of the model's, as hers are; widths at the model's own, and her
    # model is MOTHER / cos(40) units high
    her_units = MOTHER / C
    print(f"the mother: {MOTHER:.0f} px drawn, {her_units:.1f} units of the model's height")
    today = {"door leaf high": 19.2, "door leaf wide": 8.0, "storey": 32.0, "shop storey": 36.0,
             "window high": 16.4, "window wide": 13.2, "shop front wide": 64.0}
    print(f"{'':18s} {'today':>6s} {'true to her':>12s}   x1.5   x1.9   x2.0   x2.5")
    for name, ratio in real.items():
        wide = name.endswith("wide")
        true = ratio * (her_units if wide else MOTHER)
        row = "  ".join(f"{today[name] * k:5.1f}" for k in (1.5, 1.9, 2.0, 2.5))
        print(f"{name:18s} {today[name]:6.1f} {true:12.1f}   {row}")
    print("the opening with its fanlight is 26 px today (the entrance) and 30 (a shop's door):")
    for k in (1.5, 1.9, 2.0):
        print(f"  x{k}: {26 * k:.0f} and {30 * k:.0f} px against her {MOTHER:.0f} and the father's {FATHER:.0f}")
    print("a storey of whole tiles: 1 tile 32, 2 tiles 64, 3 tiles 96; a door of 54 and a lintel need 60 or more")


def sidewalks():
    print("\n== 2. The footprint rule at each sidewalk width (gap toward the curb / toward the house) ==")
    print("at the curb if that leaves under 28 to the house, else in the middle; shut = under 28 on both sides")
    for width in (64, 80, 88, 96, 128):
        print(f"sidewalk {width}:")
        for name, (deep, wide) in VANS.items():
            if name in ("crowd car", "fire truck", "army truck"):
                continue
            cells = []
            for label, size in (("across", deep), ("up", wide)):
                at_curb = width - size
                if at_curb < BODY:
                    cells.append(f"{label}: at the curb 0 / {at_curb:.1f} shut")
                else:
                    side = (width - size) / 2
                    cells.append(f"{label}: centered {side:.1f} / {side:.1f} " + ("shut" if side < BODY else "OPEN"))
            print(f"  {name:16s} " + "; ".join(cells))
    car = VANS["crowd car"]
    print(f"the road: two cars and the line need {2 * car[0] + 4:.1f} across and {2 * car[1] + 4:.1f} up;"
          f" 2 tiles = 64, 3 tiles = 96")
    for road in (96, 128):
        print(f"  a road of {road} on a street across leaves {road - (2 * car[0] + 4):.1f} px of margin")


def lattice(routes):
    print("\n== 3. The lattice: a block of 8, 12 and 16 tiles on plan Q's streets (6 tiles across, 7 up) ==")
    for block in (8, 12, 16):
        bx = block * TILE
        px, py = (block + 7) * TILE, (block + 6) * TILE  # period along the screen's x, and its y
        cities = 11
        mapx, mapy = cities * block + (cities + 1) * 7, cities * block + (cities + 1) * 6
        print(f"block {block} tiles = {bx} px: period {px} px across the screen, {py} px up it; "
              f"the map with 11 by 11 blocks {mapx} by {mapy} tiles")
        print(f"  walking: a block {bx / WALK:.2f} s; from one junction to the next {px / WALK:.2f} s "
              f"along a street across, {py / WALK:.2f} s along one running up "
              f"({60 * WALK / px:.1f} and {60 * WALK / py:.1f} junctions a minute)")
        print(f"  the screen: {VIEW[0] / px:.2f} periods wide, {VIEW[1] / py:.2f} high; "
              f"{VIEW[0] / TILE:.0f} by {VIEW[1] / TILE:.2f} tiles")
        ahead_x = VIEW[0] / 2 + LOOK_AHEAD
        ahead_y = VIEW[1] / 2 + LOOK_AHEAD * S
        print(f"  the next junction box comes into view {max(0.0, bx - ahead_x):.0f} px into the block "
              f"walking across the screen ({max(0.0, bx - ahead_x) / WALK:.1f} s), "
              f"{max(0.0, bx - ahead_y):.0f} px walking up it ({max(0.0, bx - ahead_y) / WALK:.1f} s, "
              f"{100 * max(0.0, bx - ahead_y) / bx:.0f}% of the block)")
        travel = py / ((CAR_SPEED[0] + CAR_SPEED[1]) / 2)  # the main road runs up the screen
        for wave in (3, 2):
            cycle = 2 * wave * travel
            print(f"  lights, a wave of {wave} blocks: cycle {cycle:.1f} s, main green {cycle - 5 - 4:.1f} s, "
                  f"so her longest wait to cross the main road is {cycle - 5 - 2:.1f} s")
        thirds = [round(block / 3), round(2 * block / 3) - round(block / 3), block - round(2 * block / 3)]
        print(f"  a street's three sections: {thirds} tiles = {[t * TILE for t in thirds]} px; "
              f"the longest footprint is 111.3 (the fire truck), a van's 85.9")
        print(f"  a bay of 64: {bx // 64} to a block's front; a van of 85.9 is {100 * 85.9 / bx:.0f}% of the block")
        if block in routes:
            print(f"  measured (probe 2, the generator run on this block size with streets of 6): {routes[block]}")


def reaches(tree):
    print("\n== 4. The reach of every row, against a street and a block (px; docs/COSTS.md) ==")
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
    rows.sort(key=lambda r: -r[3])
    print(f"{len(rows)} rows; none of these numbers moves. The share of a block a field covers along its street")
    print("(twice its outer radius over the block's length), today, at 12 tiles and at 16:")
    print(f"{'row':26s} {'role':>9s} {'inner':>6s} {'outer':>6s}   256    384    512   crosses a street of 192 / 224")
    for name, role, inner, outer in rows:
        shares = "  ".join(f"{100 * 2 * outer / b:4.0f}%" for b in (256, 384, 512))
        # from the middle of one sidewalk the far sidewalk's middle is 128 (across) or 160 (up) away
        far = "both" if outer >= 160 else ("across only" if outer >= 128 else "neither")
        print(f"{name:26s} {role:>9s} {inner:6.0f} {outer:6.0f}  {shares}   reaches the far sidewalk's middle: {far}")
    outers = [r[3] for r in rows]
    print(f"median outer radius {sorted(outers)[len(outers) // 2]:.0f}; widest {max(outers):.0f}")
    print("screen-sized numbers that do not move: EVENT_STREAM_RADIUS 900, OUT_OF_SIGHT 420, "
          "AHEAD_LEAD_DISTANCE 184, CAR_HORN_SIGHT 452 (plan.md 3.6)")
    print("numbers written as blocks and streets, which grow with the block by their own formula: "
          "EVENT_DRAW_AHEAD (a period), RuledRoadblockGround.TASK_ROW_CLOSE_BY (2.5 blocks and 2 streets), "
          "WayOn.LEG_TILES (a period), signal_travel_seconds() (a period)")


def crossings():
    print("\n== 5. Crossing a road (plan.md 3.3, 3.6; no width moves here) ==")
    for name, road in (("a street across, road 64", 64), ("a street up, road 96", 96)):
        print(f"{name}: {road / WALK:.2f} s to walk, the fair horn {2 * road / WALK:.2f} s "
              f"(set 1.6 and 2.2), side green 5.0 s")
    print(f"a junction box 224 by 192: the diagonal {math.hypot(224, 192) / WALK:.2f} s")


def atlas():
    print("\n== 6. Atlas pages (probe: the baked pages of main, RGBA in memory) ==")
    pages = {"buildings": (390, 608), "decoration": (190, 220), "ground": (206, 240), "street_kit": (534, 392)}
    total = 16.96
    add = 0.0
    for name, (w, h) in pages.items():
        now = w * h * 4 / 1e6
        factor = {"buildings": 4.0, "decoration": 4.0, "ground": 2.0, "street_kit": 2.5}[name]
        add += now * (factor - 1)
        print(f"{name:11s} {w} x {h} = {now:.2f} MB today; at the new scale about {now * factor:.2f} MB (area x{factor})")
    print(f"all pages today {total:.2f} MB; the city's four pages add about {add:.1f} MB")


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--tree", required=True)
    ap.add_argument("--routes", nargs="*", default=[], help="block=summary lines of probe 2")
    args = ap.parse_args()
    routes = {}
    for item in args.routes:
        block, _, summary = item.partition("=")
        routes[int(block)] = summary
    facade()
    sidewalks()
    lattice(routes)
    reaches(Path(args.tree))
    crossings()
    atlas()


main()
