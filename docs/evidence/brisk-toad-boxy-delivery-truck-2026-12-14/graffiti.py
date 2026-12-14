"""What is sprayed on the side of the boxy truck: three pieces, each what somebody in this city would spray.

`PIECES` holds them by name. A piece is a list of strokes, the last over the first; a stroke is its color, how broad it
is, and the way the can went, each point so far along the truck and so high over the ground, in the game's pixels.
`boxy_truck.py` presses them onto both sides of the box, over its door and its window.

**The resistance's sign is one drawing that can be swapped**: `SIGN` holds its strokes in a square from -1 to 1, each as
broad as it says times the can's line, and `in_paint()` sets it on the truck in a color and adds the haze of paint and
the drips. Another sign is other strokes in `SIGN` and nothing else. Its cross is the diagonal one of the chalk mark and
stays inside the ring; a ring with an upright cross is a hate symbol, so on the truck's slanted views, where the side is
skewed, it may not come out upright either. Two arms equally steep keep it diagonal from every side.
"""

import math

SIDE = "6b7b90"
GREEN, PINK, LIGHT_PINK, CREAM = "8fe07a", "e0508a", "ee93b6", "e0d6bf"
OUTLINE, SHINE = "241d2b", "f6f3e8"


def mixed(color, share):
    """A color thinned over the truck's paint, as the haze beside a sprayed line is."""
    pairs = zip(bytes.fromhex(color), bytes.fromhex(SIDE), strict=True)
    return "".join(f"{round(over * share + under * (1.0 - share)):02x}" for over, under in pairs)


def arc(middle, reach, start, end, steps=24):
    """A way round an ellipse, from one angle to the other in degrees, 0 toward the truck's nose and 90 up."""
    turns = [math.radians(start + (end - start) * n / steps) for n in range(steps + 1)]
    return tuple((middle[0] + reach[0] * math.cos(turn), middle[1] + reach[1] * math.sin(turn)) for turn in turns)


# The chalk mark's ring, not quite closed and heavier where the can went slowly, and its cross.
SIGN = (
    (1.0, arc((0.0, 0.0), (1.0, 1.0), 80, 402)),
    (1.35, arc((0.0, 0.0), (1.0, 1.0), 160, 245, 6)),
    (1.2, ((-0.47, -0.60), (0.48, 0.60))),
    (1.0, ((-0.44, 0.62), (0.47, -0.58))),
)


def in_paint(drawing, color, line, middle, reach):
    """A drawing in the square from -1 to 1 set on the truck: a thin haze beside it, the line, and three drips."""

    def put(way, off=0.0):
        return tuple((middle[0] + x * reach[0] + off, middle[1] + z * reach[1] + off) for x, z in way)

    haze = [(mixed(color, 0.42), line * broad + 0.8, put(way, 0.9)) for broad, way in drawing]
    strokes = [(color, line * broad, put(way)) for broad, way in drawing]
    points = [point for _broad, way in drawing for point in way]
    drips = []
    for low, high, run in ((-1.0, -0.4, 5.2), (-0.3, 0.25, 3.4), (0.4, 1.0, 4.4)):
        lowest = min((point for point in points if low <= point[0] <= high), key=lambda point: point[1])
        x, z = put((lowest,))[0]
        drips.append((color, 1.1, ((x, z), (x, z - run))))
    return haze + strokes + drips


def crossed_out(emblem, cross):
    """The emblem of the dark uniform poster, a tall ring with a bar through it on a flat foot, under a big cross."""
    x = -9.4
    return [
        (emblem, 1.9, arc((x, 18.8), (5.4, 6.8), 0, 360)),
        (emblem, 2.0, ((x, 10.6), (x, 28.0))),
        (emblem, 2.2, ((x - 5.4, 9.6), (x + 5.4, 9.6))),
        (mixed(cross, 0.45), 4.1, ((x + 9.0, 24.6), (x + 5.0, 21.6))),
        (cross, 1.9, ((x - 10.6, 10.6), (x + 11.0, 26.0))),
        (cross, 2.3, ((x - 9.8, 26.4), (x + 10.4, 11.2))),
        (cross, 1.1, ((x - 8.8, 11.6), (x - 8.8, 7.2))),
        (cross, 1.1, ((x + 9.2, 11.6), (x + 9.2, 7.8))),
    ]


def bubbles(fill, tag):
    """Three fat shapes one over the other with a dark outline and a shine, and a scribbled tag beside them: a name in
    bubble letters as it looks from afar. The shapes are lumps and no letters, either way round."""
    shapes = (
        (6.0, (((-17.6, 15.6), (-15.8, 17.6)), ((-15.4, 22.4), (-14.6, 22.8)), ((-16.2, 18.0), (-15.4, 22.0)))),
        (5.0, (((-2.2, 22.4), (2.6, 15.0)), ((-2.6, 17.4), (0.4, 18.8)), ((0.4, 18.6), (3.2, 20.8)))),
        (4.6, (((-9.8, 14.2), (-8.4, 23.4)), ((-11.6, 17.4), (-6.0, 20.4)))),
    )
    strokes = [
        (OUTLINE, broad + 3.2, tuple((x + 1.1, z - 1.3) for x, z in way)) for broad, ways in shapes for way in ways
    ]
    for broad, ways in shapes:
        strokes += [(OUTLINE, broad + 2.4, way) for way in ways] + [(fill, broad, way) for way in ways]
        x, z = max((point for way in ways for point in way), key=lambda point: point[1] - 0.3 * point[0])
        strokes.append((SHINE, 1.3, ((x - broad * 0.28, z - 0.2), (x - broad * 0.02, z + broad * 0.26))))
    scribble = ((4.2, 9.4), (5.8, 14.6), (6.8, 10.4), (9.0, 14.6), (9.8, 10.4), (13.0, 13.4))
    return [*strokes, (tag, 1.5, scribble)]


PIECES = {
    "sign": in_paint(SIGN, GREEN, 2.1, (-9.0, 20.0), (9.0, 8.6)),
    "crossed": crossed_out(CREAM, PINK),
    "bubbles": bubbles(LIGHT_PINK, GREEN),
}
