"""Cuts the small picture of the burst water main a thought bubble shows out of a picture of its loop.

    python icon.py <art/illustrated/burst-water-main> [picture] [out]

The bubble's paper is 34 by 20 px, and the whole picture is as wide as a street, so what is cut is the middle of the break:
the slabs, the jets and the brown water, in its own pixels and colors. Its edge is a rounded one.
"""

import sys
from pathlib import Path

from PIL import Image

LEFT, TOP, WIDE, HIGH = 150, 72, 150, 92


def main() -> None:
    folder = Path(sys.argv[1])
    picture = sys.argv[2] if len(sys.argv) > 2 else "across_00"
    out = Path(sys.argv[3]) if len(sys.argv) > 3 else folder / "icon.png"
    whole = Image.open(folder / f"{picture}.png").convert("RGBA")
    cut = whole.crop((LEFT, TOP, LEFT + WIDE, TOP + HIGH))
    for down in range(HIGH):
        for right in range(WIDE):
            aside = abs((right + 0.5) / (WIDE / 2) - 1.0)
            above = abs((down + 0.5) / (HIGH / 2) - 1.0)
            if aside**3 + above**3 > 1.0:
                cut.putpixel((right, down), (0, 0, 0, 0))
    cut.save(out, optimize=True)


main()
