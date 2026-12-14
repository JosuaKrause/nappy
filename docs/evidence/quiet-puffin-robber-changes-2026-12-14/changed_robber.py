"""Renders the modelled robber with the bag always under his left arm and a look back that turns less.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python changed_robber.py -- --out DIR

He is the robber of `robber.py` in the folder of evidence `quiet-puffin-blender-robber-2026-12-14`, whose options,
checks and files it keeps. This file holds what is changed of him, all of it in the flight with the stolen bag: the
arm the bag is under, its place there, and how far his hood is turned. Every other pose and gait is rendered as it
was, and `compose_changes.py` counts that no pixel of them moved.
"""

import sys
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "quiet-puffin-blender-robber-2026-12-14"))
import robber as old  # noqa: E402
from policeman import Move, turn, up  # noqa: E402

# How far his hood is turned from the way he runs, over the shoulder nearer the camera, and over his left one going
# south or north. East and west are as they were. Elsewhere a turn of that size seems to put his head on backward: he
# comes toward the camera and the opening is gone behind the hood, or he goes away from it and the opening looks at it.
LOOKS_BACK = {"side": old.LOOKS_BACK, "side_west": old.LOOKS_BACK, "front": 70.0}
LOOKS_BACK |= dict.fromkeys(("front_diagonal", "front_diagonal_west"), 80.0)
LOOKS_BACK |= dict.fromkeys(("back", "back_diagonal", "back_diagonal_west"), 90.0)

# Where the bag is under his left arm in the views that see him from his right: its middle beside his chest and how far
# its broad side is turned, as `BAG_AT` and `BAG_TURNED` of `robber.py`, which hold in the other views. Before his ribs
# it shows ahead of his chest, and back under the armpit it shows beside his back.
BEFORE_HIS_RIBS = np.array((5.0, 6.4, up(20.2))), 45.0
UNDER_THE_ARMPIT = np.array((-1.0, 9.2, up(20.9))), 10.0
BAG = {"side": BEFORE_HIS_RIBS, "front_diagonal": BEFORE_HIS_RIBS, "back_diagonal": UNDER_THE_ARMPIT}

old_stances, old_handbag = old.stances, old.handbag


def stances(name, view):
    if name != "fleeing":
        return old_stances(name, view)
    right = view in ("side", "front_diagonal", "back_diagonal")
    old.LOOKS_BACK = -LOOKS_BACK[view] if right else LOOKS_BACK[view]
    return [stance | ({"bag": BAG[view]} if view in BAG else {}) for stance in old_stances(name, view)]


def placed(laid):
    """The same part of the bag where the stance has the bag."""

    def moved(stance):
        if "bag" not in stance:
            return laid(stance)
        at, turned = stance["bag"]
        rest = laid(stance | {"chest": Move()}) - old.BAG_AT
        return stance["chest"] @ (rest @ turn("Z", old.BAG_TURNED - turned).T + at)

    return moved


def handbag(side):
    parts = old_handbag(side)
    for part in parts:
        part.laid = placed(part.laid)
    return parts


old.__doc__ = __doc__
old.stances, old.handbag, old.bag_arm = stances, handbag, lambda _name, _view: "L"
del old.CYCLES["fleeing_left"]  # the bag always under his left arm, which was beside the other to compare

if __name__ == "__main__":
    old.main()
