"""The arithmetic of the Fable plan for curly-marmot: streets, times, vehicles' gaps, corners, the horn, the lights.

    python3 -I numbers.py > numbers.out.txt

No Godot. Every input is a setting of main named in the plan, a footprint of golden-pelican's plan (4.1), or a width
of the brief's table.
"""

from math import hypot

WALK, DOWN, HER = 92.0, 0.643, 28.0
TILE = 32
LATTICES = {
    # name: (block tiles, (walk px, road px) of a street up, (walk px, road px) of a street across)
    "today": (8, (64, 64), (64, 64)),
    "signed": (10, (64, 96), (64, 64)),
    "here": (10, (80, 128), (72, 96)),
}
VEHICLES = [  # long by wide on the ground, px at 25 px a metre
    ("car, taxi (3.5 m)", 88.5, 46.7),
    ("car at 4.5 m", 112.5, 46.7),
    ("police car", 82.8, 46.7),
    ("delivery van of 5.6 m, a tad wider", 140.0, 55.1),
    ("ice cream truck", 85.1, 49.4),
    ("repair van", 89.3, 50.2),
    ("fire truck", 111.3, 53.2),
    ("unmarked van", 87.4, 49.4),
    ("army truck", 106.4, 49.4),
]
BEHIND = 27.0


def street(bands):
    walk, road = bands
    return 2 * walk + road


print("== streets, periods, the map (11 by 11 blocks, a street on every side)")
for name, (block, up, across) in LATTICES.items():
    side = block * TILE
    wide, deep = street(up), street(across)
    px, py = side + wide, side + deep
    print(f"{name:7} block {side} px; street up {up[0]}+{up[1]}+{up[0]} = {wide}; across {across[0]}+{across[1]}+{across[0]} = {deep}; "
          f"period along a street across {px} px, {px / WALK:.2f} s; along one up {py} px, {py / WALK:.2f} s; "
          f"map {11 * side + 12 * wide} by {11 * side + 12 * deep} px")
t, s, h = (LATTICES[k] for k in ("today", "signed", "here"))
def periods(l):
    return l[0] * TILE + street(l[1]), l[0] * TILE + street(l[2])
for label, other in (("today", t), ("signed", s)):
    a, b = periods(h), periods(other)
    print(f"here against {label}: period across {a[0] / b[0]:.3f}, up {a[1] / b[1]:.3f}, mean {(a[0] + a[1]) / (b[0] + b[1]):.3f}")

print("\n== crossing, in seconds at 92 px/s")
for name, (block, up, across) in LATTICES.items():
    print(f"{name:7} the road of a street up {up[1] / WALK:.2f}, the whole street {street(up) / WALK:.2f}; "
          f"the road of a street across {across[1] / WALK:.2f}, the whole street {street(across) / WALK:.2f}")

print("\n== a calm zone of two by two blocks, corner to corner; the crowd's box of 1,600 px")
for name, (block, up, across) in LATTICES.items():
    side = block * TILE
    zone = hypot(2 * side + street(up), 2 * side + street(across))
    px, py = side + street(up), side + street(across)
    print(f"{name:7} zone {zone:.0f} px, {zone / WALK:.2f} s; street in the box {1600 * 1600 * (1 / px + 1 / py):.0f} px")

print("\n== the horn (road width x 2 / 92), its watch at 185 px/s, the lights (3 blocks' travel, twice)")
for road in (64, 96, 128):
    need = road * 2.0 / WALK
    print(f"road {road}: the horn owes {need:.2f} s; the fastest car covers {185 * need:.0f} px in it")
for name, (block, up, across) in LATTICES.items():
    apart = block * TILE + street(across)
    cycle = 2 * 3 * apart / 157.5
    print(f"{name:7} junctions of the main road {apart} px apart: cycle {cycle:.1f} s, the main road's green "
          f"{cycle - 5 - 4:.1f} s ({(cycle - 9) / cycle:.0%}), her longest wait to cross it {cycle - 7:.1f} s")
print("the amber: a car at 130 px/s that commits as it begins has its front half out of the box after")
for name, box, half in (("today", 192, 26.0), ("signed", 192, 56.9 / 2), ("here, a car of 3.5 m", 240, 88.5 * DOWN / 2),
                        ("here, a car of 4.5 m", 240, 112.5 * DOWN / 2)):
    print(f"  {name}: {(130 * 130 / 640 + box + half) / 130:.2f} s")

up_walk, up_road = LATTICES["here"][1]
ac_walk, ac_road = LATTICES["here"][2]
print(f"\n== parked: in the middle of {up_walk} on a street up; on a street across {BEHIND:.0f} behind it and the rest of {ac_walk} in front")
print("vehicle | free each side, street up | deep as seen | behind, in front, street across | shut")
for name, long, wide in VEHICLES:
    side = (up_walk - wide) / 2
    deep = wide * DOWN
    front = ac_walk - BEHIND - deep
    shut = side < HER and BEHIND < HER and 0 <= front < HER
    print(f"{name:36} | {side:5.1f} | {deep:5.1f} | {BEHIND:.0f}, {front:5.1f} | {'yes' if shut else 'NO'}")
wreck = 88.5 * DOWN
print(f"a wreck lying across a street running across: {wreck:.1f} deep, more than {ac_walk - BEHIND:.0f}: centered, {(ac_walk - wreck) / 2:.1f} on each side")
print(f"the narrowest footprint that still shuts: wider than {up_walk - 2 * HER:.0f} on a street up; "
      f"deeper than {ac_walk - BEHIND - HER:.1f} as seen ({(ac_walk - BEHIND - HER) / DOWN:.1f} on the ground) on a street across")

print("\n== driving: free on each side in its half of the road")
for name, long, wide in VEHICLES:
    print(f"{name:36} | street up, half {up_road // 2}: {(up_road / 2 - wide) / 2:5.1f} | street across, half {ac_road // 2}: {(ac_road / 2 - wide * DOWN) / 2:5.1f}")

print("\n== the corner: a vehicle on the tile beside a junction, its middle 16 px from the box")
print("vehicle | on a street across: reaches into the corner, leaves of its 80 | on a street up: reaches, leaves of 72")
for name, long, wide in VEHICLES:
    a = long / 2 - 16
    b = long * DOWN / 2 - 16
    print(f"{name:36} | {a:5.1f}, {up_walk - a:5.1f}{'' if up_walk - a >= HER else '  SHUT'} | {b:5.1f}, {ac_walk - b:5.1f}{'' if ac_walk - b >= HER else '  SHUT'}")
print(f"the longest that leaves her the corner from the first tile: {2 * (16 + up_walk - HER):.0f} px on a street across, "
      f"{2 * (16 + ac_walk - HER) / DOWN:.0f} on a street up; from the second tile {2 * (48 + up_walk - HER):.0f} and {2 * (48 + ac_walk - HER) / DOWN:.0f}")

print("\n== a lane's cars: a block and its box, less nothing, over a car's least gap (its length and a nose of 14)")
for name, (block, up, across) in LATTICES.items():
    px, py = block * TILE + street(up), block * TILE + street(across)
    for label, length in (("3.5 m", 88.5), ("4.5 m", 112.5)):
        print(f"{name:7} car of {label}: along a street across {px / (length + 14):.1f}, along one up {py / (length * DOWN + 14):.1f}")

print("\n== tiles: a tile in a street is its band over its count")
for count in (2, 3, 4):
    print(f"road of {count} tiles: {up_road / count:.1f} wide on a street up, {ac_road / count:.1f} deep on one across")
print(f"sidewalk of 2 tiles: {up_walk / 2:.0f} wide on a street up, {ac_walk / 2:.0f} deep on one across")

print("\n== what else stands on a sidewalk (golden-pelican 5.2): free toward the curb / toward the house, she needs 28")
print("body | on 64 today or signed | on 80, street up | on 72, street across")
BODIES = [  # name, width across the sidewalk, where: "curb", "middle" or "wall"
    ("skip, disc 44 at the curb", 44, "curb", -6),
    ("skip, in the middle", 44, "middle", 0),
    ("scaffolding, roadworks, hut, crater: 64 across", 64, "middle", 0),
    ("market stall 56", 56, "middle", 0),
    ("cafe tables 48", 48, "middle", 0),
    ("burning building's front 60", 60, "middle", 0),
    ("steam vent, crater in a lane 32", 32, "middle", 0),
    ("leaf blower's man, a solid person 22", 22, "middle", 0),
    ("food cart 28 at the curb (leaves a lane)", 28, "curb", 2),
    ("poster crew 22 at the wall (leaves a lane)", 22, "wall", 5),
]
for name, wide, where, edge in BODIES:
    cells = []
    for walk in (64, 80, 72):
        if where == "middle":
            a = b = (walk - wide) / 2
        elif where == "curb":
            a, b = edge, walk - wide - edge
        else:
            a, b = walk - wide - edge, edge
        mark = "" if max(a, b) < HER else " open"
        cells.append(f"{a:.0f} / {b:.0f}{mark}")
    print(f"{name:46} | " + " | ".join(cells))
long = 110.6
print(f"the truck backing in, {long} long across a sidewalk of 80, nose at the road's line: {long - 80:.1f} inside the building's front (46.6 on 64)")
print(f"the far sidewalk's middle from her own sidewalk's middle: {72 + 96} px on a street across, {80 + 128} on one up (128 today; signed 128 and 160)")
print(f"the way across (from her curb to the middle of the lane against the far houses): {96 + 72 - 18} on a street across, {128 + 80 - 20} on one up (112 today)")
print(f"two lanes of a sidewalk apart: {72 // 2} and {80 // 2} px (32 today)")
