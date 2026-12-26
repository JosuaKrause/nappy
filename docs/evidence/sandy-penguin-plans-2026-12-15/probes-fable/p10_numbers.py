"""Probe 10 (round 2, the Fable side's critique of plan-opus.md): arithmetic over constants of main.

Run:  python3 -I p10_numbers.py --tree <scratch export of main>

Each section names the sentence of plan-opus.md it checks and the constant it reads.  Nothing is
measured here that a run of the game would measure better; each section says so where it applies.
"""
import argparse
import json
import math
import re
from pathlib import Path


def const(text, name):
    return float(re.search(r"^const %s\s*:?=\s*([-\d.]+)" % name, text, re.M).group(1))


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--tree", required=True)
    tree = Path(ap.parse_args().tree)
    tuning = (tree / "src/autoload/tuning.gd").read_text()
    stroller = (tree / "src/player/stroller.gd").read_text()
    tile = 32.0
    walk = const(tuning, "WALK_SPEED")
    field = const(tuning, "CROWD_FIELD_RADIUS")
    out_of_sight = const(tuning, "OUT_OF_SIGHT")
    lead = const(stroller, "CAMERA_LOOK_AHEAD")
    oblique = const(stroller, "OBLIQUE_Y")
    people = [int(n) for n in re.search(r"CROWD_PEDESTRIANS_PER_ACT[^=]*=\s*\[([^\]]+)\]", tuning).group(1).split(",")]
    cars = [int(n) for n in re.search(r"CROWD_CARS_PER_ACT[^=]*=\s*\[([^\]]+)\]", tuning).group(1).split(",")]

    print("== 1. plan-opus.md 4.2: 'a route of three blocks has the same events and the same people as today, 30 percent further apart' ==")
    print(f"the crowd is a number of people in a box of {2 * field:.0f} px a side round her (CROWD_FIELD_RADIUS {field:.0f}),")
    print(f"whatever the lattice: {people} walkers and {cars} cars by act. Street in that box, mid-map:")
    base = None
    for name, across, up in (("today, block 8, streets 6 and 6", 448.0, 448.0), ("plan Q, block 8, streets 7 up", 480.0, 448.0),
                             ("block 10 on plan Q's streets", 544.0, 512.0), ("block 12 on plan Q's streets", 608.0, 576.0),
                             ("block 16 on plan Q's streets", 736.0, 704.0)):
        box = 2.0 * field
        # Streets running up come one per period across the screen; streets running across one per period up it.
        length = box * (box / across) + box * (box / up)
        base = base or length
        print(f"  {name:34s} {length:7.0f} px of street ({length / base:.2f} of today's), so {base / length:.2f} times "
              f"today's walkers and cars on each px of street; a walk of three blocks is {3 * across / (3 * 448.0):.2f} "
              f"to {3 * up / (3 * 448.0) if up != across else 3 * across / (3 * 448.0):.2f} of today's long")
    print("  (arithmetic: the box's corridors are counted as fractions; the crowd's own measures of the balance skill are a run's)")

    print()
    print("== 2. plan-opus.md 4.2 and 4.6 ('OUT_OF_SIGHT keeps its pixels', 'nothing pops in: nothing changes') against 4.5 (the leads asked of the camera) ==")
    print(f"OUT_OF_SIGHT {out_of_sight:.0f}: the far corner of the view is {math.hypot(320, 180):.0f} px from her, and the look-ahead "
          f"({lead:.0f}, {oblique} of it up and down the screen) pushes it to {math.hypot(320 + lead, 180):.0f} across and "
          f"{math.hypot(320, 180 + lead * oblique):.0f} up")
    for name, dx, dy in (("plan-opus.md 4.5, walking across: a lead of 176", 176.0, 0.0),
                         ("plan-opus.md 4.5, walking up or down: a lead of 120", 0.0, 120.0),
                         ("design-fable.md 3.5, walking up or down: a lead of about 110", 0.0, 110.0)):
        far = math.hypot(320 + dx, 180 + dy)
        print(f"  {name}: the far corner is {far:.0f} px from her, {far - out_of_sight:+.0f} against OUT_OF_SIGHT; "
              f"the view ends {320 + dx if dx else 180 + dy:.0f} px ahead of her and {320 - dx if dx else 180 - dy:.0f} behind")
    print(f"  a pursuer at the band's top (148 px/s against her {walk:.0f}) closes 144 px in {144 / (148 - walk):.1f} s and 274 px in {274 / (148 - walk):.1f} s")
    print("  readers of Stroller.CAMERA_LOOK_AHEAD in src/: " + ", ".join(sorted(
        str(p.relative_to(tree / 'src')) for p in (tree / 'src').rglob('*.gd')
        if 'CAMERA_LOOK_AHEAD' in p.read_text() and p.name != 'stroller.gd')))

    print()
    print("== 3. plan-opus.md 4.1 and its question: 'a screen shows 0.66 of a block' ==")
    for block, across, up in ((8, 448.0, 448.0), (10, 544.0, 512.0), (12, 608.0, 576.0), (16, 736.0, 704.0)):
        print(f"  block {block:2d}: the screen's area over a block and its street's {640 * 360 / (across * up):.2f} (plan-opus.md's figure); "
              f"along the screen {640 / across:.2f} periods wide and {360 / up:.2f} high; "
              f"a block itself is {block * tile:.0f} px of the screen's 640 by 360")

    print()
    print("== 4. plan-opus.md 3.3 and 5.4: 'a paving slab 0.64 by 0.664 m, 16 by 10.7 (two by three to a tile)' ==")
    print("a joint one pixel wide, centred on each slab's edge, as shares of the two pixel rows it lies on:")
    for per_tile in (3, 2, 4):
        step = tile / per_tile
        rows = []
        for k in range(per_tile):
            centre = k * step
            lo = centre - 0.5
            first = math.floor(lo)
            share = (first + 1) - lo
            rows.append(f"at {centre:5.2f}: row {int(first) % 32} {share:.2f}, row {int(first + 1) % 32} {1 - share:.2f}")
        print(f"  {per_tile} slabs to a tile ({step:.2f} px each): " + "; ".join(rows))
    print("  three to a tile lays its three joints three ways; two or four to a tile lay every joint the same way")

    print()
    print("== 5. plan-opus.md 5.8: 'twice as large each way and half as many on a facade: the buildings' page about doubles' ==")
    members = json.loads((tree / "assets/atlases/membership.json").read_text())["groups"]["buildings"]["members"]
    kinds = {}
    for member in members:
        name = Path(member).stem
        kind = ("wall, window, door, shop, roof edge, fire escape" if "art/buildings/" in member and not name.startswith(("power_station", "home_door"))
                else "one of a kind (power station, home door, portico)" if name.startswith(("power_station", "home_door", "civic"))
                else "on a roof" if "roof-equipment" in member
                else "poster, graffiti")
        kinds[kind] = kinds.get(kind, 0) + 1
    print(f"  the page holds {len(members)} pictures, each once however many a front draws: {kinds}")
    print("  a part twice as large each way is four times the pixels; how many of it a front draws is not on the page")

    print()
    print("== 6. plan-opus.md 8, option 1: a block of 10 ==")
    for block in (8, 10, 12, 16):
        ends = [round(block * k / 3.0) for k in (1, 2, 3)]
        sections = [ends[0], ends[1] - ends[0], ends[2] - ends[1]]
        print(f"  block {block:2d}: a street's three sections (StreetLocations.SECTION_ENDS, thirds rounded) {sections} tiles = "
              f"{[int(s * tile) for s in sections]} px; front bays of 64: {block / 2:.0f}; route cells of 2: {block / 2:.0f}; "
              f"a van of 85.9 fits a section: {min(sections) * tile >= 85.9}; the fire truck of 111.3: {min(sections) * tile >= 111.3}")


if __name__ == "__main__":
    main()
