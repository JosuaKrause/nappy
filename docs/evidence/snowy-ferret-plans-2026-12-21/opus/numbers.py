"""snowy-ferret, Opus: the arithmetic of the plan. Speeds and formulas are Tuning's (src/autoload/tuning.gd)."""
import math
S = 0.643
WALK, RUN = 92.0, 168.0
CAR = (130.0, 185.0)
BRAKE, SPARE = 320.0, 0.11


def fair(t):
    return math.ceil((t + SPARE) * 10 - 1e-9) / 10


def g(px, up):
    return px / S if up else px


print("share: sin 40 deg =", round(math.sin(math.radians(40)), 4))
print("her diagonal: ground 45 deg is seen at", round(math.degrees(math.atan(S)), 1), "deg and", round(WALK * math.hypot(1, S) / math.sqrt(2), 1), "px/s;",
      "a way aimed at 45 deg on the screen goes", round(WALK / math.hypot(1 / math.sqrt(2), 1 / S / math.sqrt(2)), 1), "px/s")
for depth in (320, 256, 208):
    up, across = depth + 240, 320 + 288
    print(f"blocks {depth} deep: a period up {up} px = {g(up, 1):.0f} on the ground, {g(up, 1) / WALK:.2f} s; across {across}, {across / WALK:.2f} s; mean {(g(up, 1) + across) / 2:.0f}, {(g(up, 1) + across) / 2 / 448:.2f} of 448; quiet fall for 18.5 points a period {2.2 + 18.5 / ((g(up, 1) + across) / 2 / WALK):.2f}")
    for blocks in (3, 2):
        for half in (26.0, 44.25):
            travel = g(up, 1) / (sum(CAR) / 2)
            cycle = 2 * blocks * travel
            amber = fair((CAR[0] ** 2 / 2 / BRAKE + g(240, 1) + half) / CAR[0])
            main = cycle - 5.0 - 2 * amber
            print(f"   wave of {blocks}, half a car {half}: cycle {cycle:.1f} s, amber {amber}, main green {main:.1f} ({main / cycle:.0%}), her longest wait {main + 2 * amber:.1f}")
    zone = (928.0, g(2 * depth + 240, 1))
    print(f"   calm zone corner to corner {math.hypot(*zone) / WALK:.1f} s; across {zone[0] / WALK:.1f}, up {zone[1] / WALK:.1f}; fills in 14.9 at 16")
for name, px, up in (("road of a street across, crossed up the screen", 96, True), ("road of a street up, crossed sideways", 128, False)):
    need = g(px, up) * 2 / WALK
    print(f"{name}: {g(px, up):.0f} px on the ground, {g(px, up) / WALK:.2f} s, least horn {need:.2f}, horn {fair(need)}, watch at H {CAR[1] * fair(need) + 44.25:.0f} on the ground")
print("half the view: sideways 320 px =", round(320 / WALK, 2), "s; up 180 px =", round(180 / S), "on the ground =", round(180 / S / WALK, 2), "s (today", round(180 / WALK, 2), ")")
box = 1600
up_street, across_street = box * box / 608, box * box / 560
print("street in the crowd's box, px: up", round(up_street), "across", round(across_street), "sum", round(up_street + across_street), "; on the ground", round(up_street / S + across_street), "of today's 11429 =", round((up_street / S + across_street) / 11429, 3))
print("far sidewalk's middle: across", round(168 / S), "on the ground, up 208; today 128. A reach of 210 is seen at", round(210 * S), "up the screen, 262 at", round(262.5 * S))
print("sidewalk's two lanes: across 36 px =", round(36 / S), ", up 40; way across: 150 =", round(150 / S), ", 188")
