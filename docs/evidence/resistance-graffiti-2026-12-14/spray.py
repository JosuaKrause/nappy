"""Draws the resistance's three signs as two-color spray pieces: an outline and a fill, each in white and gray.

    uv run python spray.py --out DIR

Every sign is drawn twice, for a wall (`PIECES["wall"]`) and smaller for the side of the delivery truck
(`PIECES["truck"]`), in the game's own pixels: a way the can goes is a line of cubic curves on the piece's canvas. From
one way both layers are made, so they lie on each other: `NAME_SIZE_outline.svg` is the way sprayed broad, with its
drips, and `NAME_SIZE_fill.svg` the same way sprayed narrow, with its own. The game draws the outline first, in its
tint, and the fill over it, so a drip of the fill runs down over the outline.

The edge is uneven because the line is laid in short pieces, each a little broader or narrower than the last, by a
fixed row of numbers for each piece; a run writes the same files every time.
"""

import argparse
import itertools
import random
import re
from pathlib import Path

WHITE, SHADE = "#ffffff", "#d6d6d6"
# For each size: its canvas (where it starts, and how wide and high it is), how broad the fill is, and how far the
# outline reaches past it on either side.
SIZES = {
    "wall": ((-1, -1, 38, 34), 3.0, 1.5),
    "truck": ((-1, 0, 23, 18), 2.0, 1.1),
}

# The ways of every sign; then where each layer drips: along, from how high, and how far down. A way with a number
# before it is sprayed that many times as broad.
PIECES = {
    "wall": {
        "sprout": (
            (
                "M4.5 26.5L11.5 25",
                "M23.5 25L31 26.5",
                "M18 27C17.2 23 18 20 17.5 16",
                "M17.5 16C11.5 16 6 13 4.5 6.5C11.5 5.5 17 10 17.5 16",
                "M17.5 16C17.5 8.5 23 3.5 31 3C31.5 11 25.5 16 17.5 16",
            ),
            ((7.5, 27, 4), (16.5, 28, 3), (29.5, 28, 4), (25.5, 16, 5)),
            ((10.5, 14, 6), (18.5, 27, 5), (27.5, 25, 5)),
        ),
        "closed_eye": (
            (
                "M3 6C9 18.5 27 18.5 33 6",
                (0.75, "M8 13L4.5 19.5"),
                (0.75, "M14.5 16L12.5 24"),
                (0.75, "M21.5 16L23.5 24"),
                (0.75, "M28 13L31.5 19.5"),
            ),
            ((4.5, 20, 5), (14.5, 25, 5), (18.5, 17, 5), (31.5, 20, 6)),
            ((12.5, 24, 6), (19.5, 15, 6), (23.5, 24, 8), (29.5, 14, 4)),
        ),
        "two_birds": (
            (
                "M3.5 11C7 4 13.5 5.5 16 13.5C18 6 24.5 2.5 32 4",
                "M11.5 25.5C14 20 19.5 20.5 21.5 27C23 21 27 18.5 32.5 19.5",
            ),
            ((4.5, 12, 5), (29.5, 5, 6), (20.5, 28, 3), (12.5, 26, 4)),
            ((9.5, 7, 6), (26.5, 4, 6), (22.5, 27, 5)),
        ),
    },
    "truck": {
        "sprout": (
            (
                "M3 12.5L6.5 12",
                "M13.5 12L17.5 12.5",
                "M10 12.5L10 8",
                "M10 8.4C6.5 8.4 3.8 7.2 3 4.2C6.5 3.7 9.5 5.4 10 8.4",
                "M10 8.4C10 5.4 13 3.5 17.3 3.5C17.3 6.6 14 8.4 10 8.4",
            ),
            ((5.5, 13, 2), (17.5, 13, 4)),
            ((10.5, 12, 3), (14.5, 12, 5)),
        ),
        "closed_eye": (
            (
                "M3 3.5C6 9.5 14.5 9.5 17.5 3.5",
                "M5.2 7L3 10.5",
                "M8.4 8L7.5 12.5",
                "M12.1 8L13 12.5",
                "M15.3 7L17.5 10.5",
            ),
            ((2.5, 11, 3), (15.5, 10, 5), (18.5, 11, 4)),
            ((7.5, 12, 3), (13.5, 12, 4)),
        ),
        "two_birds": (
            (
                "M3 5.4C5.6 3.6 7.8 4.6 8.8 8.2C10 5 13 3.2 17.5 3.4",
                "M8.6 12.2C10.6 10.8 12.2 11.3 13 13.6C14 11.4 15.6 10.6 17.7 10.6",
            ),
            ((3.5, 6, 4), (16.5, 12, 4)),
            ((13.5, 13, 4), (15.5, 4, 4)),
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


def line(points, broad, chance, uneven):
    """A way laid in short pieces, each with a breadth of its own."""
    made = []
    for a, b in itertools.pairwise(points):
        wide = broad + chance.uniform(0.0, 1.0) * uneven
        made.append(f'<path d="M{a[0]:.2f} {a[1]:.2f}L{b[0]:.2f} {b[1]:.2f}" stroke-width="{wide:.2f}"/>')
    return "".join(made)


def layer(name, size, part):
    """One layer of one piece, as an SVG."""
    (left, top, wide, high), fill, beside = SIZES[size]
    ways, outline_drips, fill_drips = PIECES[size][name]
    outline = part == "outline"
    broad = fill + 2 * beside if outline else fill
    chance = random.Random(f"{name} {size} {part}")
    walks = [(1.0, way) if isinstance(way, str) else way for way in ways]
    walks = [(fill * (times - 1.0), walked(way, 1.6)) for times, way in walks]
    # What the can leaves: a thin mist at the edge, the line itself in gray and, up and to the left on it, in white.
    mist = "".join(line(points, broad + more + 0.9, chance, 0.6) for more, points in walks)
    body = "".join(line(points, broad + more, chance, 0.35) for more, points in walks)
    light = [(more, [(x - 0.3, y - 0.45) for x, y in points]) for more, points in walks]
    lit = "".join(line(points, broad + more - 0.9, chance, 0.3) for more, points in light)
    drips = ""
    for x, y, run in outline_drips if outline else fill_drips:
        drips += f'<path d="M{x} {y}V{y + run - 0.5}" stroke-width="1"/>'
        drips += f'<circle cx="{x}" cy="{y + run - 0.7:.1f}" r="0.75" fill="{WHITE}" stroke="none"/>'
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{wide}" height="{high}" viewBox="{left} {top} {wide} {high}" '
        f'fill="none" stroke="{WHITE}" stroke-linecap="round" stroke-linejoin="round">\n'
        f'  <g id="mist" opacity="0.28">{mist}</g>\n  <g id="drips" stroke-linecap="butt">{drips}</g>\n'
        f'  <g id="shade" stroke="{SHADE}">{body}</g>\n  <g id="line">{lit}</g>\n</svg>\n'
    )


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder the twelve SVGs go to")
    out = parser.parse_args().out
    out.mkdir(parents=True, exist_ok=True)
    for size, pieces in PIECES.items():
        for name in pieces:
            for part in ("outline", "fill"):
                (out / f"{name}_{size}_{part}.svg").write_text(layer(name, size, part), encoding="utf-8")


if __name__ == "__main__":
    main()
