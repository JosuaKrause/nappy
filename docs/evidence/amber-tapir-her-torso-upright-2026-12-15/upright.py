"""Models the mother with her upper body upright over her hips, and renders her standing, walking and running.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --python-exit-code 1 --python upright.py -- --out DIR

It runs `her.py` of the folder of the parents' heads with four things changed: how far she leans into the push and
from where, the cut of her coat, how her hood lies, and where her head is over her shoulders. Her face, her hair, her
arms' length, her steps, her colors, the stroller and the checks are that folder's. Her options work here too, and
`--lay NAME=VALUE` tries another value of any setting in `LAID`.
"""

import runpy
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
HEADS = Path(__file__).resolve().parent.parent / "golden-magpie-front-diagonals-2026-12-14"
sys.path.insert(0, str(HEADS))
import heads  # noqa: E402, F401  isort: skip  (it puts the folder of the figure on the path)
import figure  # noqa: E402
import mother  # noqa: E402
from bob import settings  # noqa: E402
from figure import HEM, ROUND, curve, moved  # noqa: E402

LAID = {
    "STAND": 2.0,  # how many degrees more she leans into the push, standing
    "WALK": 3.5,  # walking
    "RUN": 3.5,  # running
    "WAIST": 21.5,  # 23: the height she leans from, nearer her hips
    "AHEAD": -1.2,  # -1.05: the middle of her head ahead of the top of her back, as `her.py` has it
    "HIGH": 40.5,  # 40.65: the height of her eyes when she stands straight, as `her.py` has it
}
# The coat, as `figure.py` has it: height, how far ahead, how far behind, to each side. Her back runs straight from the
# seat to the shoulder blades with less of a hollow at the waist, her chest stands as far ahead as the hem, and the hem
# flares to the sides and behind more than ahead. To each side nothing is changed.
COAT = curve(
    [
        (HEM, 4.1, -4.9, 6.2),
        (18.5, 3.9, -4.6, 5.7),
        (21.5, 3.6, -4.1, 4.9),
        (24.2, 3.5, -3.7, 4.2),
        (27.0, 3.9, -3.6, 4.4),
        (30.0, 4.0, -3.5, 4.8),
        (32.2, 3.4, -3.3, 4.5),
        (33.6, 2.4, -2.8, 3.2),
        (34.6, 0.9, -2.2, 1.9),
    ]
)
# The hood: degrees from behind, how far out, height of the middle, half its thickness, half its height. Behind it lies
# flat on her back in place of standing off it. Over the shoulders and in front it is as it was.
HOOD = curve(
    [
        (0, 2.8, 32.4, 1.5, 3.5),
        (35, 2.95, 32.9, 1.5, 3.1),
        (70, 2.9, 34.0, 1.25, 1.9),
        (105, 2.7, 33.6, 1.0, 1.4),
        (135, 2.9, 32.6, 0.85, 1.3),
        (158, 3.3, 31.0, 0.5, 0.9),
    ]
)


class Gait(mother.Gait):
    """Her cycle, leaning further into the push."""

    def __init__(self, path):
        super().__init__(path)
        self.table["lean"] = [lean + LAID[path.stem.upper()] for lean in self.table["lean"]]


def hood_laid():
    """`figure.hood_laid()` with the shape above."""
    turns = np.linspace(-158.0, 158.0, 96)  # 0 is behind her
    out, height, thick, high = HOOD(np.abs(turns)).T
    angle = np.radians(turns)
    away = np.stack([-np.cos(angle), np.sin(angle) * 1.02, np.zeros_like(angle)], axis=1)
    middles = away * out[:, None] + np.array((0.2, 0.0, 0.0))
    middles[:, 2] = height
    tilt = np.array((0.0, 0.0, 1.0)) + away * 0.1
    rest = middles[:, None, :] + np.cos(ROUND)[None, :, None] * away[:, None, :] * thick[:, None, None]
    rest = rest + np.sin(ROUND)[None, :, None] * tilt[:, None, :] * high[:, None, None]
    return lambda stance: moved(rest, stance["chest"])


def laid_settings(given):
    """Takes `--lay NAME=VALUE` out of the options into `LAID`."""
    others = ["--set" if word == "--lay" else "--keep-set" if word == "--set" else word for word in given]
    return ["--set" if word == "--keep-set" else word for word in settings(others, LAID)]


if __name__ == "__main__":
    sys.argv = laid_settings(sys.argv)
    figure.COAT, figure.hood_laid = COAT, hood_laid
    mother.Gait, mother.WAIST = Gait, LAID["WAIST"]
    sys.argv += ["--set", f"AHEAD={LAID['AHEAD']}", "--set", f"HIGH={LAID['HIGH']}"]
    runpy.run_path(str(HEADS / "her.py"), run_name="__main__")
