"""Round 3, point 2: how far in screen px a reach gets, along a street and in any direction.

N(v) = v - (1 - share) * (px of block before v), on each axis; blocks of 10 tiles (320 px),
streets of 7 tiles across the screen's x (224 px) and 6 along y (192 px), share 0.8.
Brute force over where the thing stands and the direction, against the two closed forms:
furthest(reach) = the most px along one axis, bound(reach) = reach / share.
"""
import math

SHARE = 0.8
BLOCK = 320.0
STREET = {"x": 224.0, "y": 192.0}


def n(v: float, street: float) -> float:
    period = BLOCK + street
    whole, rest = divmod(v, period)
    return v - (1.0 - SHARE) * (whole * BLOCK + min(rest, BLOCK))


def px_along(reach: float, start: float, street: float) -> float:
    """Px covered going up one axis from `start` until N has grown by `reach`."""
    lo, hi = 0.0, reach / SHARE + 1.0
    base = n(start, street)
    for _ in range(60):
        mid = (lo + hi) / 2
        if n(start + mid, street) - base < reach:
            lo = mid
        else:
            hi = mid
    return lo


def furthest(reach: float) -> float:
    return max(px_along(reach, s, w) for w in STREET.values() for s in [i * 4.0 for i in range(140)])


def most_any_direction(reach: float) -> float:
    best = 0.0
    for sx in [i * 16.0 for i in range(35)]:
        for sy in [i * 16.0 for i in range(33)]:
            bx, by = n(sx, STREET["x"]), n(sy, STREET["y"])
            for k in range(0, 91):
                a = math.radians(k)
                gx, gy = reach * math.cos(a), reach * math.sin(a)
                px = px_along(gx, sx, STREET["x"]) if gx > 0 else 0.0
                py = px_along(gy, sy, STREET["y"]) if gy > 0 else 0.0
                best = max(best, math.hypot(px, py))
    return best


print("reach | furthest (along a street) | most in any direction | bound = reach/share")
for name, reach in [("the cat", 120.0), ("the man who shouts", 210.0), ("a reach of 256", 256.0),
                    ("the protest", 269.0), ("the convoy", 300.0), ("the night raid", 330.0),
                    ("the firefight's mark, from its middle", 374.0), ("the firefight's field", 380.0)]:
    print(f"{name}: {reach:.0f} | {furthest(reach):.1f} | {most_any_direction(reach):.1f} | {reach / SHARE:.1f}")

print()
print("point 1, at a share of 1.0")
e = 32.0 / 500.0
print(f"the dog walker: disc 105.0, the field ahead of him 105/(1-e) = {105.0 / (1 - e):.1f}")
e = 74.0 / 500.0
print(f"the patrol car: disc 185 + its body's reach; the field behind it 185/(1+e) = {185.0 / (1 + e):.1f}")
print("the firefight: disc 374 from its middle; the field 374 from a spine of half-length 6 = 380 along its body")
