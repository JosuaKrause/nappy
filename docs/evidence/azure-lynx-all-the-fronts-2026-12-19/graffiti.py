"""The resistance's signs of today: which there are, the colors each is sprayed in, and where one stands beside a sheet.

`signs.py` sprays them on the models and `sheets.py` lays the pictures. It is run from the repository's root.
"""

import re
from pathlib import Path

# The signs on a wall, in the game's order (`GraffitiLook.Sign`), and their pairs of colors, the fill and then the
# outline (`Palette.GRAFFITI_PAIRS`).
SIGNS = ("sprout", "two_birds", "closed_eye")
PALETTE = Path("src/palette.gd").read_text()
PAIRS = re.findall(r'\[Color\("(\w{6})"\), Color\("(\w{6})"\)\]', PALETTE.split("GRAFFITI_PAIRS")[1].split("\n]")[0])
# A sign's picture is 32 by 30 and stands on a cell of today's wall as a sheet's does, its head 7 rows over the
# sheet's (`Building.GRAFFITI_ON_WALL`); a sheet's head is 47 rows over the sidewalk here. So much is its ground point.
SIZE, FOOT = (32, 30), (-16, 54)
# The smaller sprout of the delivery truck, 23 by 18, which fits on a sheet. It stands with its middle on the sheet's.
SMALL, SMALL_SIZE, SMALL_FOOT = "small_sprout", (23, 18), (-21, 45)


def drawn_as(which):
    """The name of the game's drawing of a sign, without its layer."""
    return "sprout_truck" if which == SMALL else f"{which}_wall"


def place(which):
    """A sign's size and its ground point."""
    return (SMALL_SIZE, SMALL_FOOT) if which == SMALL else (SIZE, FOOT)
