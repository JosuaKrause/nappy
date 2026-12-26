"""D1 of plan-draft.md: which lanes each rule shuts on a road of 96 (px from the near curb).

Read-only arithmetic on the joint plan's geometry, no game code: the near lane is 0..48 with its line
at 24, the far lane 48..96 with its line at 72, the yellow line at 48, the road tiles' middles at
16, 48 and 80. A real-size crowd car (46.7 wide) on its line covers 0.65..47.35 or 48.65..95.35.
Also today's road of 64 (lanes 0..32 and 32..64, lines and tile middles at 16 and 48, car 28 wide)
for the overlap today's rule already tolerates. python3 -I lane_rules_d1.py
"""
CAR = 46.7
LINES = {"near": 24.0, "far": 72.0}
BANDS = {"near": (0.0, 48.0), "far": (48.0, 96.0)}
TILE_MIDDLES = {"near": [16.0, 48.0], "far": [48.0, 80.0]}  # the shared middle tile


def car_ground(lane):
    line = LINES[lane]
    return line - CAR / 2, line + CAR / 2


def overlap(a, b):
    return max(0.0, min(a[1], b[1]) - max(a[0], b[0]))


bodies = {
    "fire truck's width (53.2) centred in the near lane": (24 - 26.6, 24 + 26.6),
    "disc of 12 at 38 from the curb": (26.0, 50.0),
    "the firefight's 18 to 78": (18.0, 78.0),
}
for name, (lo, hi) in bodies.items():
    mid = (lo + hi) / 2
    line_rule = [l for l in LINES if lo <= LINES[l] <= hi or BANDS[l][0] <= mid < BANDS[l][1]]
    shared = [l for l in LINES if any(lo <= m <= hi for m in TILE_MIDDLES[l])]
    ov = {l: round(overlap((lo, hi), car_ground(l)), 2) for l in LINES}
    print(f"{name}: covers {lo:.1f}..{hi:.1f}")
    print(f"  line-or-band rule (draft 3.4) shuts {line_rule}")
    print(f"  shared middle tile rule shuts      {shared}")
    print(f"  overlap with each lane's car ground {ov}")

# Today, road of 64: a body shuts a lane when it covers the lane's tile middle (= its line).
# The most a body may overlap the next lane's car (28 wide on line 48: 34..62) and not shut it:
print("today: a body reaching to just short of 48 overlaps the far car's ground by", round(48 - 34, 1),
      "of its 28 (half its width) without shutting that lane")
print("Q, line rule: a body reaching to just short of 72 overlaps the far car's ground by",
      round(72 - (72 - CAR / 2), 2), "of its", CAR, "(half its width): the same share")
