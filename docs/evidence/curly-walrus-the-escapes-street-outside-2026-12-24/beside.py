"""Where the shapes and the materials come from: the folders of the other models of this entry, which stand beside this one and are changed
in nothing. `pieces.py`, `street.py`, `works.py`, `front.py` and `house.py` are those of what shuts a whole street, `breaks.py` the burst
water main's, `crash.py` the crash's.

One unit is 4 cm, one pixel across the picture; x runs east, y north, z up, and (0, 0) is the middle of the street. On the screen a unit of
y is 0.64 pixels and a unit of z 0.77.
"""

import sys
from pathlib import Path

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
sys.path += [str(EVIDENCE / name) for name in (
    "curly-walrus-what-shuts-a-whole-street-2026-12-23", "curly-walrus-the-burst-water-main-2026-12-23",
    "curly-walrus-the-crash-the-fence-and-the-crane-2026-12-24")]  # fmt: skip
