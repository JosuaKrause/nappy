"""Numbers for the real-size-streets design, from constants read in the code at main 26f9d0cb7
and the models' measures (docs/evidence/how-big-the-vehicles-are-2026-12-14/measures.json on
origin/art-how-big-the-vehicles-are, and the READMEs of the other models). Prints only.

    python3 -I numbers.py
"""
import math

K = 0.643          # sin 40 deg: ground running away from the camera, as the pictures show it
S = 1.9            # real size beside people
SIDEWALK = 64.0
HER = 28.0         # 2 * PLAYER_BODY_RADIUS, RouteSidewalkRule.HER_LANE_CLEARANCE
WALK = 92.0
MARGIN = 2.0       # TELEGRAPH_HARD_FAIL_MARGIN
LINE = 4.0

# ground length, width at today's size (px of the ground, unprojected)
models = {
    "crowd car / taxi": (46.6, 24.6),
    "police car": (43.6, 24.6),
    "delivery van / truck": (45.2, 26.4),
    "ice cream truck": (44.8, 26.0),
    "repair van (van alone)": (47.0, 26.4),
    "repair van with hole beside": (47.0, 42.8),
    "unmarked van": (46.0, 26.0),
    "fire truck": (58.6, 28.0),
    "army truck": (56.0, 26.0),
    "riot van": (52.0, 26.0),
}

print("== footprint at real size, world px: on a street across (long x deep), on a street up (wide x long)")
for name, (l, w) in models.items():
    L, W = l * S, w * S
    print(f"{name:30s} across {L:6.1f} x {W*K:5.1f}   up {W:5.1f} x {L*K:5.1f}")

print("\n== at the curb or centered, sidewalk 64, she needs 28 (parked along the street)")
for name in ["delivery van / truck", "ice cream truck", "repair van (van alone)", "repair van with hole beside", "riot van", "crowd car / taxi"]:
    l, w = models[name]
    for street, across in (("across", w * S * K), ("up", w * S)):
        at_curb = SIDEWALK - across
        if across > SIDEWALK:
            verdict = f"does not fit: {across - SIDEWALK:.1f} over"
        elif at_curb < HER:
            verdict = f"at the curb, {at_curb:.1f} left to the house"
        else:
            side = (SIDEWALK - across) / 2
            verdict = f"centered, {side:.1f} on each side" + ("" if side < HER else "  (PASSABLE)")
        print(f"{name:30s} {street:6s} stands on {across:5.1f}: {verdict}")

print("\n== road: two cars and the line")
w = models["crowd car / taxi"][1] * S
print(f"up: 2 x {w:.1f} + {LINE} = {2*w+LINE:.1f} (road 96);  across: 2 x {w*K:.1f} + {LINE} = {2*w*K+LINE:.1f} (road 64)")
for name in ["crowd car / taxi", "fire truck", "army truck", "delivery van / truck"]:
    l, wd = models[name]
    print(f"{name:30s} in its lane: up {48 - wd*S:5.1f} spare of 48, across {32 - wd*S*K:5.1f} spare of 32")

print("\n== crossing and the horn")
for road in (64.0, 96.0):
    need = road * MARGIN / WALK
    print(f"road {road:.0f}: she crosses in {road/WALK:.2f}s; shortest fair horn {need:.2f}s; "
          f"horn at today's ratio (1.6/1.39) {need*1.6/(64*MARGIN/WALK):.2f}s; side green 5.0s {'holds' if 5.0 >= need else 'FAILS'}")
print(f"horn watch for the fastest car (185): 1.6s -> {185*1.6:.0f}px (CAR_HORN_SIGHT 296); 2.4s -> {185*2.4:.0f}px; 2.1s -> {185*2.1:.0f}px")

print("\n== the amber (2s, slowest car 130): distance covered 260")
for name, box in (("across a street running across (box 192 high)", 192.0), ("across a street running up (box 224 wide)", 224.0)):
    half_len = 46.6 * S / 2 if "224" in name else 46.6 * S * K / 2
    print(f"{name}: center out after {box:.0f}; tail out after {box + half_len:.0f}; 260 {'holds' if 260 >= box + half_len else 'FAILS for the tail'}")

print("\n== a car's own numbers by heading (today 52 x 28 strike box, gap 66, setback 34)")
l, wd = models["crowd car / taxi"]
for heading, half_len, half_wid in (("across the screen", l*S/2, wd*S*K/2), ("up the screen", l*S*K/2, wd*S/2)):
    print(f"{heading:18s}: half length {half_len:.1f}, half width {half_wid:.1f}; gap (length + nose 14) {2*half_len+14:.0f}; "
          f"setback (half length + 8) {half_len+8:.0f}; cars a block of 256 holds per lane {256/(2*half_len+14):.1f} (today {256/66:.1f})")

print("\n== the map")
print(f"tiles: {7 + 11*15} wide x {6 + 11*14} high; px {(7+11*15)*32} x {(6+11*14)*32}; a block and its street: {15*32} across, {14*32} up")
print(f"walking a block and its street: across {15*32/WALK:.2f}s, up {14*32/WALK:.2f}s; signal travel along the spine (up) {14*32/157.5:.2f}s as today")
