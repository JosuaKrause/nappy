# /// script
# requires-python = "==3.14.*"
# dependencies = ["numpy==2.3.5", "pillow==12.0.0", "scipy==1.16.3"]
# ///
"""Writes `waves.json`, the live water's waves: those of the prerendered first round (`harbor.py`), as high and as long along the wall.

    uv run --no-project waves.py --harbor FOLDER_OF_HARBOR_PY --out FILE [--same]

There every wave swings a whole number of times in the loop. Here each is a little longer or shorter out from the wall and swings as fast
as a wave of its length does on deep water, so no two of them come round together and the water never repeats in time. `--same` leaves
them as they are, for a look at the two beside each other at the same moments.
"""

import argparse
import importlib
import json
import math
import sys
from pathlib import Path

import numpy as np


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--harbor", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--same", action="store_true")
    asked = parser.parse_args()
    sys.path.insert(0, str(asked.harbor))
    harbor = importlib.import_module("harbor")
    waves = harbor.Waves()
    if not asked.same:
        freely = np.random.default_rng(5).uniform(0.86, 1.16, len(waves.k))
        waves.k = np.maximum(waves.k * freely, 1.04 * np.abs(waves.kx))
        waves.ks = np.sqrt(waves.k**2 - waves.kx**2)
        waves.turn = math.tau * 3 / harbor.LOOP * np.sqrt(waves.k * harbor.LONG / math.tau)
    rows = [dict(zip(("along", "out", "both", "turn", "high", "phase"), map(float, row), strict=True))
            for row in zip(waves.kx, waves.ks, waves.k, waves.turn, waves.high, waves.phase, strict=True)]
    asked.out.write_text(json.dumps({"around": harbor.AROUND, "waves": rows}, indent=1) + "\n")
    print(len(rows), "waves")


if __name__ == "__main__":
    main()
