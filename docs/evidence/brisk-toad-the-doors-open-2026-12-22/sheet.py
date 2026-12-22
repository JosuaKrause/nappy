"""The vehicles with their doors shut, half open and open, at the size on screen and twice as large, put together from the
pictures of `doors.py` and `patches.py`.

    uv run python sheet.py --renders DIR --patches DIR --out DIR

Each picture is the shut vehicle with the patch laid over it, as the game would draw it. `doors-side.png` has the views from
the side with whoever gets out beside the open door, `doors-ends.png` those heading down and up the screen.
"""

import argparse
import json
from pathlib import Path

from PIL import Image, ImageDraw

ROAD = (104, 101, 106)
FACTS = {"fire_truck": (28.0, 67.1, 13.3), "police_car": (20.9, -4.1, 0.0), "riot_van": (30.2, 0.0, 0.0),
         "unmarked_van": (26.0, -4.0, 0.0)}  # fmt: skip
DOORS = {"fire_truck": "front", "police_car": "front", "riot_van": "side", "unmarked_van": "side"}
MIDDLE = {"fire_truck": 18.08, "police_car": 13.93, "riot_van": 17.67, "unmarked_van": 16.86}  # rows of ground
