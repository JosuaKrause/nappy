"""Lays a drawing on the side of the boxy truck as paint: `boxy_truck.py --spray FILE.svg` reads the drawing with it.

A drawing is an SVG of `<path>`s, each with the commands M, L, H, V and C in capitals and a `stroke` color and a
`stroke-width` of its own or of the group it is in. The last lies over the first, so an outline is the same path first,
in its color and broader. Fills and transforms are not read. The drawing keeps its proportions and is made as large as
`ROOM` allows in the picture from the side.
"""

import math
import re
from xml.etree import ElementTree

# The middle of the bare side between the rear and the cab's door, along the truck and over the ground, and the room a
# drawing has there in the picture, wide and high, in the game's pixels, its line included.
MIDDLE, ROOM = (-9.6, 20.0), (19.0, 14.4)
# A height over the ground is that much shorter in the picture, seen from 40 degrees above.
SEEN = math.cos(math.radians(40))


def ways(path, steps=8):
    """The ways of a path, a curve as so many short bands."""
    found = []
    for command, rest in re.findall(r"([a-zA-Z])([^a-zA-Z]*)", path):
        numbers = [float(number) for number in re.findall(r"-?[\d.]+", rest)]
        if command == "M":
            found.append([tuple(numbers)])
            continue
        way = found[-1]
        x, y = way[-1]
        if command == "L":
            way.append(tuple(numbers))
        elif command == "H":
            way.append((numbers[0], y))
        elif command == "V":
            way.append((x, numbers[0]))
        elif command == "C":
            for n in range(1, steps + 1):
                t = n / steps
                shares = ((1 - t) ** 3, 3 * t * (1 - t) ** 2, 3 * t * t * (1 - t), t**3)
                points = list(zip((x, *numbers[0::2]), (y, *numbers[1::2]), shares, strict=True))
                way.append((sum(a * c for a, _b, c in points), sum(b * c for _a, b, c in points)))
        else:
            raise SystemExit(f"graffiti.py: the path command {command} is not read, only M, L, H, V and C")
    return found


def drawn(node, color=None, broad=None):
    """Every stroke under a node in the order it is drawn: its color, how broad it is, and its way."""
    color, broad = node.get("stroke", color), float(node.get("stroke-width", broad or 1.0))
    if node.tag.endswith("path"):
        yield from ((color.lstrip("#"), broad, way) for way in ways(node.get("d")))
    for child in node:
        yield from drawn(child, color, broad)


def strokes(file):
    """The drawing on the truck: each stroke's color, how broad it is, and its way, each point so far along the truck
    and so high over the ground, in the game's pixels."""
    found = list(drawn(ElementTree.parse(file).getroot()))
    left, right = (
        end(x + side * b / 2 for _c, b, way in found for x, _y in way) for end, side in ((min, -1), (max, 1))
    )
    top, foot = (end(y + side * b / 2 for _c, b, way in found for _x, y in way) for end, side in ((min, -1), (max, 1)))
    times = min(ROOM[0] / (right - left), ROOM[1] / (foot - top))
    across, up = (left + right) / 2, (top + foot) / 2
    return [
        (
            color,
            broad * times,
            [(MIDDLE[0] + (x - across) * times, MIDDLE[1] - (y - up) * times / SEEN) for x, y in way],
        )
        for color, broad, way in found
    ]
