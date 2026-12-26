"""Where the shapes, the camera, the light and the shadows come from: `drawing.py` of the folder
`azure-lynx-one-shop-one-door-2026-12-15`, `kit.py` of `azure-lynx-all-the-fronts-2026-12-19` and `bench.py` of
`quiet-gecko-roofs-and-water-tower-2026-12-19`, run from there and changed in nothing.

One unit is 4 cm, one pixel across the picture; x runs east, y north, z up. A thing stands with the middle of its foot
at (0, 0, 0). A shadow falls west and south by half the height of what throws it.
"""

import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path[1:1] = [str(Path(__file__).resolve().parent.parent / "quiet-gecko-roofs-and-water-tower-2026-12-19")]

from bench import C, Rendered, S, Scene, flat, shadow, smaller, thing_picture  # noqa: E402, F401
from drawing import save  # noqa: E402, F401
