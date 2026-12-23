"""The glass of each lit street lamp as a picture of its own, cut from the installed pictures.

A pixel of `street_lamp_<way>_lit.png` that differs from the dark picture of the same way, by more than
THRESHOLD levels summed over its four channels, is kept as it is; every other pixel is clear. The canvas is
the lamp's own, so the glass lies over the lamp with no offset. Run from the repository's root:

    uv run python -I docs/evidence/spotted-moose-lamps-light-the-ground-2026-12-23/lamp_glass.py
"""

from pathlib import Path

from PIL import Image

FOLDER = Path("art/illustrated/street-fixtures")
THRESHOLD = 30

for way in ("south", "east", "north", "west"):
    dark = Image.open(FOLDER / f"street_lamp_{way}.png").convert("RGBA")
    lit = Image.open(FOLDER / f"street_lamp_{way}_lit.png").convert("RGBA")
    glass = Image.new("RGBA", lit.size, (0, 0, 0, 0))
    kept = 0
    for y in range(lit.height):
        for x in range(lit.width):
            before, after = dark.getpixel((x, y)), lit.getpixel((x, y))
            moved = sum(abs(a - b) for a, b in zip(before, after, strict=True))
            if after[3] and moved > THRESHOLD:
                glass.putpixel((x, y), after)
                kept += 1
    glass.save(FOLDER / f"street_lamp_{way}_glass.png", optimize=True)
    print(way, kept, "pixels")
