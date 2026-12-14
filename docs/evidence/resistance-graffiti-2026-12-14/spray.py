"""Draws the resistance's three signs as two-color spray pieces: an outline and a fill, each in flat white.

    uv run python spray.py --out DIR

Every sign is drawn for a wall (`PIECES["wall"]`), and the sprout once more, smaller, for the side of the delivery truck
(`PIECES["truck"]`), in the game's own pixels: a way the can goes is a line of cubic curves on the piece's canvas. From
one way both layers are made, so they lie on each other: `NAME_SIZE_outline.svg` is the way sprayed broad, with its
drips, and `NAME_SIZE_fill.svg` the same way sprayed narrow, with its own. The game draws the outline first, in its
tint, and the fill over it, so a drip of the fill runs down over the outline.

The paint is flat: one white, no shade on either layer, and a pixel of the line is painted or it is not. The edge is
uneven because the line is laid in short pieces, each a little broader or narrower than the last, by a fixed row of
numbers for each piece; a run writes the same files every time.
"""

import argparse
import itertools
import math
import random
import re
from pathlib import Path

# For each size: its canvas (where it starts, and how wide and high it is), how broad the fill is, and how far the
# outline reaches past it on either side.
SIZES = {
    "wall": ((-1, -1, 32, 30), 2.5, 1.4),
    "truck": ((-1, 0, 23, 18), 2.0, 1.1),
    "tried": ((-1, 0, 23, 18), 2.0, 1.1),
}

# The sizes that files are written for.
WRITTEN = ("wall", "truck")

# The ways of every sign; then where each layer drips: along, from how high, and how far down. A way with a number
# before it is sprayed that many times as broad.
PIECES = {
    "wall": {
        "sprout": (
            (
                (0.85, "M10 23.6L17.6 23.6"),
                "M13.8 23C13 19 14.4 16 14 12.5",
                "M14 12.8C12.5 6.6 17 3 25.5 2.6C25.2 9.4 20.8 13.6 14 12.8",
                "M14 14C10 14.6 6 12.4 4.4 8C9 7.6 13 9.8 14 14",
            ),
            ((10.5, 25, 3), (17.5, 25, 4), (20.5, 14, 5), (6.5, 14, 4)),
            ((13.5, 24, 5), (10.5, 14, 6), (22.5, 8, 7)),
        ),
        "closed_eye": (
            (
                "M3 4.5C8 15.5 22.5 15.5 27.5 4.5",
                (0.8, "M7 11L4 16.5"),
                (0.8, "M12.2 13L10.6 19.5"),
                (0.8, "M18.3 13L19.9 19.5"),
                (0.8, "M23.5 11L26.5 16.5"),
            ),
            ((3.5, 18, 4), (11.5, 21, 4), (26.5, 18, 5), (18.5, 21, 3)),
            ((10.5, 19, 6), (15.5, 14, 5), (20.5, 19, 8)),
        ),
        "two_birds": (
            (
                "M3 9C6 3.5 11.5 4.5 13.5 11.2C15.2 5 20.5 2.4 26.5 3.5",
                "M9.5 21.5C11.6 17 16.2 17.2 18 22.5C19.4 17.8 22.6 15.8 27 16.6",
            ),
            ((3.5, 11, 5), (24.5, 5, 6), (10.5, 23, 5), (25.5, 18, 5)),
            ((8.5, 6, 6), (21.5, 4, 7), (18.5, 23, 5)),
        ),
    },
    "truck": {
        "sprout": (
            (
                "M9 13.2L9 8.2",
                "M9 8.2C8.6 5 11.2 3.2 16 3C16 6.2 13.2 8.4 9 8.2",
                "M9 9.6C8 8.4 6.4 7.2 4 6.6",
            ),
            ((3.5, 8, 4), (15.5, 7, 5)),
            ((9.5, 13, 3), (13.5, 7, 5)),
        ),
    },
    # Tried on the truck and left: `sheets.py` shows them, and no file is written.
    "tried": {
        "closed_eye": (
            ("M3 4C6.5 10.5 14 10.5 17.5 4", "M6 8.6L4.6 10.6", "M10.3 9.6L10.3 12.4", "M14.5 8.6L16 10.6"),
            ((4.5, 12, 4), (16.5, 12, 5)),
            ((10.5, 12, 5), (13.5, 8, 5)),
        ),
        "two_birds": (
            (
                "M3 4.4C5 3 7 3.8 7.8 6.4C9 3.8 12 2.8 16.6 2.8",
                "M7.6 12.6C9.2 11 11.2 11.8 12 14C13.2 11.4 15.4 10.2 18 10.2",
            ),
            ((3.5, 6, 5), (17.5, 11, 5)),
            ((11.5, 4, 5), (9.5, 12, 4)),
        ),
        "one_bird": (
            ("M2.6 9C4 4.6 7.6 3.8 10.2 8.8C11.8 4.8 15 3 18.4 3.6", "M10.2 8.8L10.6 10.6"),
            ((3.5, 10, 5), (17.5, 5, 5)),
            ((6.5, 6, 5), (13.5, 6, 6)),
        ),
    },
}


def walked(way, step):
    """The points of a way, `step` pixels or a little less from each other."""
    numbers = [float(v) for v in re.findall(r"-?\d+(?:\.\d+)?", way)]
    points = list(zip(numbers[::2], numbers[1::2], strict=True))
    curves = [points[n : n + 4] for n in range(0, len(points) - 1, 3)] if "C" in way else [points]
    found = [points[0]]
    for curve in curves:
        reach = sum(abs(b[0] - a[0]) + abs(b[1] - a[1]) for a, b in itertools.pairwise(curve))
        steps = max(2, round(reach / step))
        for n in range(1, steps + 1):
            at = [list(point) for point in curve]
            while len(at) > 1:
                at = [[p + (q - p) * n / steps for p, q in zip(a, b, strict=True)] for a, b in itertools.pairwise(at)]
            found.append(tuple(at[0]))
    return found


def sprayed(walks, uneven, chance):
    """The short pieces the ways are laid in: where each starts and ends, and half of how broad it is."""
    return [
        (a, b, (broad + chance.uniform(0.0, uneven)) / 2)
        for broad, points in walks
        for a, b in itertools.pairwise(points)
    ]


def covers(pieces, x, y):
    """Whether paint lies on a point."""
    for (ax, ay), (bx, by), reach in pieces:
        dx, dy = bx - ax, by - ay
        along = max(0.0, min(1.0, ((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy)))
        if math.hypot(x - ax - along * dx, y - ay - along * dy) <= reach:
            return True
    return False


def pixels(pieces, canvas):
    """The pixels that are at least half covered, each looked at in sixteen points."""
    left, top, wide, high = canvas
    points = [(n + 0.5) / 4 for n in range(4)]
    return {
        (x, y)
        for y in range(top, top + high)
        for x in range(left, left + wide)
        if sum(covers(pieces, x + u, y + v) for u in points for v in points) >= 8
    }


def rows(painted):
    """Pixels as one path, a bar for each run in a row."""
    path = ""
    for x, y in sorted(painted, key=lambda at: (at[1], at[0])):
        if (x - 1, y) in painted:
            continue
        run = 1
        while (x + run, y) in painted:
            run += 1
        path += f"M{x} {y}h{run}v1h-{run}z"
    return path


def painted(name, size, part):
    """What one layer of one piece is made of, as sets of pixels: the line, each of its drips, and the mist."""
    canvas, fill, beside = SIZES[size]
    ways, outline_drips, fill_drips = PIECES[size][name]
    outline = part == "outline"
    broad = fill + 2 * beside if outline else fill
    chance = random.Random(f"{name} {size} {part}")
    walks = [(1.0, way) if isinstance(way, str) else way for way in ways]
    walks = [(broad + fill * (times - 1.0), walked(way, 1.6)) for times, way in walks]
    line = pixels(sprayed(walks, 0.35, chance), canvas)
    drips = [{(int(x), y + n) for n in range(run)} for x, y, run in (outline_drips if outline else fill_drips)]
    mist = (
        pixels(sprayed([(broad + 1.1, points) for broad, points in walks], 0.8, chance), canvas) if outline else set()
    )
    return line, drips, mist - line.union(*drips)


def layer(name, size, part):
    """One layer of one piece, as an SVG: flat white, every pixel painted or not. The outline alone has a faint mist of
    paint outside its edge; the fill has none, since what is soft between two colors looks like a rounded edge."""
    canvas = SIZES[size][0]
    line, drips, mist = painted(name, size, part)
    faint = f'  <path id="mist" fill-opacity="0.3" d="{rows(mist)}"/>\n' if mist else ""
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{canvas[2]}" height="{canvas[3]}" '
        f'viewBox="{" ".join(map(str, canvas))}" fill="#ffffff" shape-rendering="crispEdges">\n'
        f'{faint}  <path id="paint" d="{rows(line.union(*drips))}"/>\n</svg>\n'
    )


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder the eight SVGs go to")
    out = parser.parse_args().out
    out.mkdir(parents=True, exist_ok=True)
    for size in WRITTEN:
        for name in PIECES[size]:
            for part in ("outline", "fill"):
                (out / f"{name}_{size}_{part}.svg").write_text(layer(name, size, part), encoding="utf-8")


if __name__ == "__main__":
    main()
