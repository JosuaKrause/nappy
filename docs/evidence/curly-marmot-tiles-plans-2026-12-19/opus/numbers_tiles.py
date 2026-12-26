"""The numbers the streets' widths set, on today's city, on the signed plans' and on the player's streets.
Arithmetic, no Godot; the formulas are the signed plan's own (t2_numbers_at_10.py, sandy-penguin), printed for today and
for the signed lattice beside the new one so the copy can be judged against that probe's output."""
import math
WALK, HER, SEEN = 92.0, 28.0, 0.643
# block; sidewalk and road of a street across (its height); of a street up (its width); tiles of each
CITIES = {"today": (256, 64, 64, 64, 64, 8, 6, 6), "signed": (320, 64, 64, 64, 96, 10, 6, 7), "these": (320, 72, 96, 80, 128, 10, 6, 7)}
for name, (b, sa, ra, su, ru, tb, ta, tu) in CITIES.items():
    across, up = 2*sa+ra, 2*su+ru
    pa, pu = b+up, b+across
    mean = (pa+pu)/2
    print(f"== {name}: street across {across} high, street up {up} wide; map {11*pa+up} by {11*pu+across} px, {11*(tb+tu)+tu} by {11*(tb+ta)+ta} tiles")
    print(f"  period along a street across {pa} px {pa/WALK:.2f} s (x{pa/448:.2f}), up {pu} px {pu/WALK:.2f} s (x{pu/448:.2f}), mean {mean:.0f} (x{mean/448:.2f}); px a tile {pa/(tb+tu):.1f} and {pu/(tb+ta):.1f}")
    print(f"  crossing a road {ra/WALK:.2f} s across, {ru/WALK:.2f} s up; from sidewalk middle to middle {(sa+ra)/WALK:.2f} s, {(su+ru)/WALK:.2f} s ({sa+ra}, {su+ru} px)")
    zx, zy = 2*b+up, 2*b+across; cross = math.hypot(zx, zy)/WALK
    for gain, m in ((.42, 21), (.42, 17), (.42, 16), (.42, 15.5)):
        rate = gain*m; fill = 100/rate
        print(f"  calm x{m} at {gain}: {rate:.2f}/s, zone {zx}x{zy} fills in {fill:.1f} s against {cross:.1f} across: laps zone {fill/cross:.2f}, block {fill/2/(math.sqrt(2)*b/WALK):.2f}, strip {fill/math.sqrt(2)/(zx/WALK):.2f}")
    print(f"  a period of quiet street gives back, at a fall of 6.0 / 5.4 / 5.0 / 4.8 less the floor of 2.2: " + " / ".join(f"{(f-2.2)*mean/WALK:.1f}" for f in (6, 5.4, 5, 4.8)))
    box = 1600*1600/pa+1600*1600/pu
    print(f"  street in the crowd's box of 1,600 px: {box:.0f} px (x{box/11429:.2f}): walkers {[round(n*box/11429) for n in (200,150,42,70)]}")
    for wave, amber in ((3, 2.0), (3, 2.3), (2, 2.3)):
        c = 2*wave*pu/157.5
        print(f"  lights, wave of {wave}, amber {amber}: cycle {c:.1f} s, main green {c-5-2*amber:.1f} s ({(c-5-2*amber)/c:.0%}), her longest wait {c-5-amber:.1f} s = {(c-5-amber)/(pu/WALK):.1f} periods")
    for label, r in (("across", ra), ("up", ru)):
        print(f"  horn on a road {label} of {r}: {2*r/WALK:.2f} s asked (twice the walk over it); watch at 185 px/s and a half-length of 44: {185*2*r/WALK+44:.0f} px")
    # the amber: what is left of the box and the way to stop after it begins; 1.90 s at a box of 192 (the signed plan's 3.3)
    print(f"  amber: the junction box along the main road is {across} px: {1.90+(across-192)/185:.2f} s")
    for label, n, t in (("dog walker", 30, 36), ("police patrol", 40, 48), ("unmarked van, army column", 50, 60), ("no length written", 24, 28), ("least walk to a park", 30, 36), ("crossing looked for", 10, 12)):
        print(f"  {label}: {n} tiles cover {n/(tb+(ta+tu)/2):.2f} periods, {t} cover {t/(tb+(ta+tu)/2):.2f}", end=";")
    print(f"\n  real-size cars in a lane: {pa/102.5:.1f} over a period across, {pu/70.9:.1f} up")
    half = 180
    print(f"  the screen is 360 high: from her sidewalk's middle the far sidewalk's outer edge is {across-sa/2:.0f} px off, {half} are shown; camera holding the whole street stands at least {max(0,across-half)} px over its lower edge (over {across-half+15.5:.1f} to clear the meter bars); its far road edge at least {max(0,across-sa-half)}, half its far sidewalk {max(0,across-sa/2-half):.0f}; thumbs allow 23.5 today, 63.5 with the lower rings")

print("\n== parked vehicles, px free up the screen (behind) / in front on a street across of 72; each side on a street up of 80; a corner left when centered on the tile beside a box")
for name, long, wide in (("car, 3.5 m", 88.5, 46.7), ("car, 4.5 m", 112.5, 46.7), ("delivery van, the player's", 140, 55), ("ice cream truck", 85.1, 49.4), ("repair van", 89.3, 50.2), ("repair van, hole behind it", 89.3+32, 50.2), ("fire truck", 111.3, 53.2), ("riot van", 95, 38/SEEN), ("wreck lying across, street across; along, street up", 46.7, 88.5)):
    deep = wide*SEEN
    up = 80-wide if "wreck" not in name else 80-46.7
    corner_a = 80-(long/2-16); corner_u = 72-(long*SEEN/2-16)
    print(f"  {name:50s} {deep:5.1f} deep: {27:.0f} / {72-27-deep:5.1f}; centered {(72-deep)/2:5.1f} / {(72-deep)/2:5.1f}; up {up/2:5.1f} / {up/2:5.1f}; corner left {corner_a:5.1f} of 80, {corner_u:5.1f} of 72")
print("  the rule holds (front under 28 and not over the curb) for depths of", 72-27-28, "to", 72-27, "px")
