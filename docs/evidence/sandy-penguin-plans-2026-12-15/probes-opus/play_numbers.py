"""Opus round-2 probe: what a block size does to walking and to the screen, from the constants of main
(read from a scratch export's src/autoload/tuning.gd and src/player/stroller.gd) and the measured
route lengths of city_walks*.out.txt. Run: python -I play_numbers.py <scratch root> <probe dir>"""

import re
import sys
from pathlib import Path

root, here = Path(sys.argv[1]), Path(sys.argv[2])
tuning = (root / "src/autoload/tuning.gd").read_text()
stroller = (root / "src/player/stroller.gd").read_text()


def const(text, name):
    m = re.search(rf"^const {name} := (?:Vector2\()?([0-9.]+)(?:, ([0-9.]+)\))?", text, re.M)
    return (float(m.group(1)), float(m.group(2))) if m.group(2) else float(m.group(1))


TILE = 32
WALK = const(tuning, "WALK_SPEED")
CAR = const(tuning, "CAR_SPEED")
HALF = (320.0, 180.0)  # Tuning.VIEW_HALF_EXTENT
LEAD = const(stroller, "CAMERA_LOOK_AHEAD")
OBLIQUE = const(stroller, "OBLIQUE_Y")
SIDE_GREEN, AMBER, WAVE = 5.0, 2.0, 3
CALM_BLOCKS = 2
print(f"constants: WALK_SPEED {WALK}, CAR_SPEED {CAR}, view half {HALF}, look-ahead {LEAD} (x{OBLIQUE} up)")


def walks(name):
    path = here / name
    if not path.exists():
        return None
    text = path.read_text()
    near = int(re.search(r"NEAREST median=(\d+)", text).group(1))
    second = int(re.search(r"SECOND median=(\d+)", text).group(1))
    return near, second


measured = {8: walks("city_walks.out.txt"), 12: walks("city_walks_b12.out.txt"), 16: walks("city_walks_b16.out.txt")}

cases = [
    ("today", 8, 6, 6),
    ("plan Q (signed)", 8, 7, 6),
    ("blocks of 10", 10, 7, 6),
    ("blocks of 12", 12, 7, 6),
    ("blocks of 16", 16, 7, 6),
]
base = None
for name, block, street_up, street_across in cases:
    # x runs across the map: the streets crossed walking east are streets running up.
    px = (block + street_up) * TILE
    py = (block + street_across) * TILE
    box_x, box_y = street_up * TILE, street_across * TILE
    row = {}
    row["period across the map, px (walking east)"] = px
    row["period down the map, px (walking north)"] = py
    row["walk a block and a street east, s"] = px / WALK
    row["walk a block and a street north, s"] = py / WALK
    row["junctions passed a minute (mean of both)"] = 60 * WALK / ((px + py) / 2)
    row["screen in blocks (640x360 over a period's area)"] = (2 * HALF[0] * 2 * HALF[1]) / (px * py)
    # From the middle of a junction box, how much of the next block's length is in view.
    seen_x = (HALF[0] + LEAD - box_x / 2) / (block * TILE)
    seen_y = (HALF[1] + LEAD * OBLIQUE - box_y / 2) / (block * TILE)
    row["next block seen from a box's middle, east (share of its length)"] = min(seen_x, 1.0)
    row["next block seen from a box's middle, north"] = min(seen_y, 1.0)
    # Where along a block she first sees the next box's near edge.
    first_x = (box_x / 2 + block * TILE) - (HALF[0] + LEAD) - box_x / 2
    first_y = (box_y / 2 + block * TILE) - (HALF[1] + LEAD * OBLIQUE) - box_y / 2
    row["next box first in view, east: px into the block"] = max(first_x, 0)
    row["next box first in view, north: px into the block"] = max(first_y, 0)
    row["going round one block instead of along, extra s (2 periods, mean)"] = (px + py) / WALK
    travel = py / ((CAR[0] + CAR[1]) / 2)  # the main road runs up the screen: its period is py
    row["signal cycle, s (2 x 3 x travel, main road up)"] = 2 * WAVE * travel
    row["main road green, s"] = 2 * WAVE * travel - SIDE_GREEN - 2 * AMBER
    row["longest wait for the side green, s"] = 2 * WAVE * travel - SIDE_GREEN
    row["map in tiles (11 blocks)"] = f"{11 * block + 12 * street_up} x {11 * block + 12 * street_across}"
    row["map in px"] = f"{(11 * block + 12 * street_up) * TILE} x {(11 * block + 12 * street_across) * TILE}"
    row["calm zone of 2x2 blocks, px across"] = (CALM_BLOCKS * block + street_up) * TILE
    row["a median field (outer radius 120) across, share of a period"] = 240 / ((px + py) / 2)
    m = measured.get(block)
    if m:
        row["home to nearest calm, median tiles (measured, streets 6)"] = m[0]
        row["home to nearest calm, s at WALK_SPEED"] = m[0] * TILE / WALK
        row["home to second calm, median tiles"] = m[1]
        row["home to second calm, s"] = m[1] * TILE / WALK
        row["home to nearest calm, in periods"] = m[0] / ((block + 6))
    print(f"\n== {name}: block {block}, street up {street_up}, across {street_across}")
    for key, value in row.items():
        ratio = ""
        if base and isinstance(value, (int, float)) and isinstance(base.get(key), (int, float)) and base[key]:
            ratio = f"   (x{value / base[key]:.2f} of today)"
        shown = f"{value:.2f}" if isinstance(value, float) else str(value)
        print(f"  {key}: {shown}{ratio}")
    if base is None:
        base = row

print("\n== what the camera's lead has to be to see the next box as today (blocks of 12, streets 7 up and 6 across)")
block, box_x, box_y = 12 * TILE, 7 * TILE, 6 * TILE
need_x = box_x / 2 + block - HALF[0]
print(f"  east: the next box's near edge from a box's middle is {box_x / 2 + block:.0f}; seen from the middle with a lead of {need_x:.0f} (today {LEAD:.0f})")
today_into = 8 * TILE + 96 - (HALF[1] + LEAD * OBLIQUE) - 96
for lead_y in (32.2, 80.0, 120.0, 150.0):
    into = block - (HALF[1] + lead_y)
    print(f"  north, lead {lead_y:.0f}: next box first in view {into:.0f} px into the block, {into / block:.0%} of it (today {today_into:.0f}, {today_into / (8 * TILE):.0%}); {HALF[1] - lead_y:.0f} px of the view behind her")
print(f"  east, lead {need_x:.0f}: {HALF[0] - need_x:.0f} px of the view behind her (today {HALF[0] - LEAD:.0f})")
