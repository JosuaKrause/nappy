"""Where a point of a house is drawn: the one rule every side of a fall uses.

The game shows a roof from above and a front below it (`src/city/building.gd`): a lot's front takes its lowest `floors` * 64 pixels and
its roof the rest, so a point `high` pixels up a house is drawn that much further up the screen than the ground under it. On the front
and along both side edges of the roof that holds to the pixel. The roof's far edge alone is not drawn there: it ends 16 pixels past the
lot, wherever the rule would put it, so that a house never hides the street behind it.

Rows count down the screen, as in the game.
"""

FLOOR = 64.0  # pixels, `CityKit.FLOOR` and `FrontGrid.floor_height()`
PAST_THE_LOT = 16.0  # how far a roof reaches over the sidewalk behind it


def row(ground, high):
    """The row a point `high` pixels over the ground at row `ground` is drawn at."""
    return ground - high


def gap(side, ground, floors):
    """The row of the middle of the gap a fall leaves at the roof's edge, where the middle of its heap lies on the ground at row `ground`:
    for a house's west or east wall the heap's own, for its south wall the foot of the front, for its north wall the lot's upper end."""
    return ground - PAST_THE_LOT if side == "north" else row(ground, floors * FLOOR)


def fits(side, lot, ground, half, floors):
    """Whether gap and heap, each `half` to either side, both lie on the house whose lot has the rows `lot` (its first and its last)."""
    if side in ("north", "south"):
        return True
    return gap(side, ground, floors) - half >= lot[0] - PAST_THE_LOT and ground + half <= lot[1]
