"""Critique probe: the calm zone's relation of tests/test_generator.gd
(_test_a_calm_zone_is_a_route_rather_than_a_lap) and tests/test_meters.gd's day floor, as arithmetic
over main's constants, for a block of 8 and 12, streets of 6 and of 7 up, and calm rates 21 to 13.

Run: python -I c_calm_rate.py
Constants (main): METER_MAX 100, SLEEPINESS_GAIN_WALKING 0.42, CALM_ZONE_BLOCKS 2, WALK_SPEED 92,
TILE 32, MIN_HOME_TO_PARK_TILES 30. sleepiness_calm_multiplier(blocks) = M * 2 / sqrt(blocks).
"""
import math

METER, GAIN, WALK, TILE = 100.0, 0.42, 92.0, 32

def mult(m, blocks):
    return m * 2.0 / math.sqrt(blocks)

def check(block, street_x, street_y, m):
    fill = METER / (GAIN * mult(m, 4))
    block_fill = METER / (GAIN * mult(m, 1))
    strip_fill = METER / (GAIN * mult(m, 2))
    zx = (2 * block + street_x) * TILE   # zone east-west: crosses a street running up
    zy = (2 * block + street_y) * TILE   # zone north-south: crosses a street running across
    zone_cross = math.hypot(zx, zy) / WALK
    block_cross = math.sqrt(2) * block * TILE / WALK
    zone_laps, block_laps = fill / zone_cross, block_fill / block_cross
    strip_laps = min(strip_fill / (zx / WALK), strip_fill / (zy / WALK))
    ok = (zone_cross > fill * 0.25 and zone_cross < fill
          and max(zone_laps, block_laps) / min(zone_laps, block_laps) < 1.5
          and block_laps > 1 and zone_laps > 1
          and strip_laps > 1 and strip_laps < max(block_laps, zone_laps) * 1.5)
    leg = 30 * TILE / WALK
    floor = leg + (METER - GAIN * leg) / (GAIN * mult(m, 4)) + leg
    return fill, zone_cross, zone_laps, block_laps, strip_laps, ok, floor

for block, sx, sy, label in ((8, 6, 6, "today"), (12, 6, 6, "block 12, streets 6 (Fable's probe)"),
                             (12, 7, 6, "block 12, streets up 7 (plan Q)")):
    print(f"== {label}")
    for m in (21, 18, 16, 15.5, 15, 14, 13):
        fill, cross, zl, bl, sl, ok, floor = check(block, sx, sy, m)
        print(f"  rate {m:5.1f}: zone fill {fill:5.2f} s, zone traverse {cross:5.2f} s, laps zone {zl:4.2f} "
              f"block {bl:4.2f} strip {sl:4.2f}  relation {'holds' if ok else 'FAILS'};  "
              f"shortest day (test_meters) {floor:4.1f} s")
