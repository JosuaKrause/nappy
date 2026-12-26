"""What each body that stands on a sidewalk leaves beside it, today and at plan Q.

Read-only arithmetic, no game code run. A sidewalk is 64 px from curb (0) to house wall (64).
She needs 28 (2 x PLAYER_BODY_RADIUS 14). The dawn's reading (RouteSidewalkRule.
closes_a_walked_sidewalk_band) takes a sidewalk tile when its centre (16 or 48 from the curb) lies
within the body's reach + 14; the band is shut when no tile row is free along it.

Today's numbers are read from src/events/data/event_catalogue.gd at 26f9d0cb7: a body is a disc
(or a capsule whose rounding is GroundShape.BAND_RADIUS 24 across) standing at the kerb-side tile
centre (16 from the curb, Pavement.AT_THE_KERB), at the house-side tile centre (48,
AGAINST_THE_BUILDING), or on the band's middle (32, any other stationary solid row).
At Q a vehicle's body is its footprint box measured from its model at 1.9 (pictures/numbers.json of
docs/evidence/how-big-the-vehicles-are-2026-12-14 on branch art-how-big-the-vehicles-are): across a
street running across the screen it covers `wide x 0.643`, across one running up it covers `wide`.
It stands flush at the curb where that leaves under 28 toward the house, and centred otherwise
(inbox #2336, the second and third additions).
"""
import json

SIDEWALK = 64.0
HER = 28.0
TILE_CENTRES = (16.0, 48.0)
R = 14.0
K = 0.643

def gaps(a, b):
    """Live gaps toward the curb and the house of a body covering [a, b] across the sidewalk."""
    return max(0.0, a), max(0.0, SIDEWALK - b)

def dawn_shut(a, b):
    def taken(c):
        d = 0.0 if a <= c <= b else min(abs(c - a), abs(c - b))
        return d <= R
    return all(taken(c) for c in TILE_CENTRES)

def live_shut(a, b):
    cg, hg = gaps(a, b)
    return cg < HER and hg < HER

def row(name, a, b, note=""):
    cg, hg = gaps(a, b)
    d, l = dawn_shut(a, b), live_shut(a, b)
    flag = "" if d == l else "  <-- the dawn and the street disagree"
    return f"| {name} | {a:.1f} to {b:.1f} | {cg:.1f} | {hg:.1f} | {'shut' if d else 'open'} | {'shut' if l else 'open'} | {note}{flag} |"

# Today: (name, half-thickness across the sidewalk, centre from curb)
TODAY = [
    ("delivery_van (disc 22, at the kerb)", 22, 16),
    ("repair_van (disc 24, at the kerb)", 24, 16),
    ("ice_cream_van (disc 24, at the kerb)", 24, 16),
    ("skip (disc 22, at the kerb)", 22, 16),
    ("moving_van (capsule, rounding 24, at the kerb)", 24, 16),
    ("food_cart (disc 14, at the kerb)", 14, 16),
    ("reversing_lorry (disc 28, against the building)", 28, 48),
    ("cafe_tables (disc 24, band middle)", 24, 32),
    ("market_stall (capsule 24, band middle)", 24, 32),
    ("construction / scaffolding (capsule 32 across, band middle)", 32, 32),
    ("night_raid (disc 44, band middle)", 44, 32),
    ("checkpoint_hut (disc 32, band middle)", 32, 32),
]

print("## Today (both kinds of street alike)\n")
print("| Body | Covers, px from the curb | Left toward the curb | Left toward the house | The dawn reads | She finds |  |")
print("|---|---|---|---|---|---|---|")
for name, r, c in TODAY:
    print(row(name, c - r, c + r))

nums = {
    "car (police car, taxi, crowd car parked)": 46.7,
    "delivery_van / delivery truck": 50.2,
    "ice_cream_van": 49.4,
    "fire_truck": 53.2,
}
try:
    with open("docs/evidence/how-big-the-vehicles-are-2026-12-14/pictures/numbers.json") as f:
        d = json.load(f)
    nums = {
        "police car / car": d["police_car"]["1.90"]["wide"],
        "delivery van / delivery truck": d["delivery_truck"]["1.90"]["wide"],
        "ice cream van": d["ice_cream_van"]["1.90"]["wide"],
        "fire truck": d["fire_truck"]["1.90"]["wide"],
    }
except OSError:
    pass
# Not in numbers.json: estimated from the models at today's size x 1.9.
nums["repair van, the van alone (estimate: as the delivery van)"] = 50.2
nums["riot van (estimate: as the delivery truck, measured at the build)"] = 50.2
nums["moving van, each (estimate: as the delivery truck)"] = 50.2

print("\n## At Q, a parked vehicle by its footprint: flush at the curb where that leaves under 28, centred otherwise\n")
for street, scale in (("a street running across", K), ("a street running up", 1.0)):
    print(f"\n### On {street}\n")
    print("| Body | Covers, px from the curb | Left toward the curb | Left toward the house | The dawn reads | She finds | Stands |")
    print("|---|---|---|---|---|---|---|")
    for name, wide in nums.items():
        depth = wide * scale
        if SIDEWALK - depth < HER:
            a, b, where = 0.0, depth, "at the curb"
        else:
            a = (SIDEWALK - depth) / 2.0
            b, where = a + depth, "centred"
        print(row(name, a, b, where))

# The backing truck stands across the sidewalk, its rear at the house wall.
lorry_long = 58.0 * 1.9
print("\n### The backing truck (reversing_lorry), across the sidewalk, its rear against the wall\n")
for street, scale in (("across", K), ("up", 1.0)):
    reach = lorry_long * scale
    print(f"- On a street running {street}: {reach:.1f} px from the wall, so {max(0.0, reach - SIDEWALK):.1f} px of it over the road "
          f"(a lane's middle is 16 from the curb across and 24 up).")

print("\n## Where the dawn and the street could disagree, for any body covering [a, b]\n")
print("- The dawn reads the house tile free when b < 34; she passes toward the house when b <= 36: b in [34, 36] disagrees.")
print("- The dawn reads the curb tile free when a > 30; she passes toward the curb when a >= 28: a in [28, 30] disagrees.")
