"""Writes the restaurant's sign, art/ui/thought_restaurant.svg, and beside this file the version on a blue square.

Run at the repository's root: `python3 <this folder>/sign.py Aiga_restaurant.svg`, the file as Wikimedia Commons gives it
(the README has the link and the sum). The knife and fork are that file's own outline, point for point, only moved and
scaled (`take_over.py`'s way), and set into the sign by the measures of the other signs (`draw.py`); both scripts are in
the folder of the set, `leafy-chipmunk-thought-bubbles-as-street-signs-2026-12-28`.
"""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "leafy-chipmunk-thought-bubbles-as-street-signs-2026-12-28"))

import draw  # noqa: E402
import take_over  # noqa: E402

NAME = "knife and fork"


def symbol(file):
    """The entry `symbols.py` would hold for the file: its width and height, the longer side 100, and its paths."""
    shapes = take_over.shapes(file)
    x0, y0, x1, y1 = take_over.reach([outline for shape in shapes for outline in shape])
    k = 100 / max(x1 - x0, y1 - y0)

    def put(point):
        return f"{round((point[0] - x0) * k, 2):g} {round((point[1] - y0) * k, 2):g}"

    paths = []
    for shape in shapes:
        d = []
        for start, *curves in shape:
            d.append(f"M {put(start)}")
            at = start
            for one, two, end in curves:
                d.append(f"L {put(end)}" if (one, two) == (at, end) else f"C {put(one)} {put(two)} {put(end)}")
                at = end
            d.append("Z")
        paths.append(" ".join(d))
    return file.name, round((x1 - x0) * k, 2), round((y1 - y0) * k, 2), paths


def main():
    draw.SYMBOLS[NAME] = symbol(Path(sys.argv[1]))
    _, width, height, _ = draw.SYMBOLS[NAME]
    about = "A restaurant: a knife and a fork, the AIGA symbol sign \"restaurant\"."
    draw.triangle("thought_restaurant", about, *draw.outline(NAME, *draw.seat(NAME, side=1.0, foot=1.0)))
    # The version the game does not use: white on the blue of the signs of a good place.
    draw.UI = HERE
    k = 40 / height
    draw.square("thought_restaurant_blue", about, *draw.outline(NAME, k, 26 - width * k / 2, 6, draw.WHITE))


if __name__ == "__main__":
    main()
