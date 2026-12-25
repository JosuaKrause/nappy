# /// script
# requires-python = "==3.14.*"
# dependencies = ["numpy==2.3.5", "pillow==12.0.0", "scipy==1.16.3"]
# ///
"""Writes `waves.json`, the waves of the prerendered first round (`harbor.py`), for the live water to be the same water.

    uv run --no-project waves.py --harbor FOLDER_OF_HARBOR_PY --out FILE
"""

import argparse
import importlib
import json
import sys
from pathlib import Path


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--harbor", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    asked = parser.parse_args()
    sys.path.insert(0, str(asked.harbor))
    harbor = importlib.import_module("harbor")
    waves = harbor.Waves()
    rows = [dict(zip(("along", "out", "both", "turn", "high", "phase"), map(float, row), strict=True))
            for row in zip(waves.kx, waves.ks, waves.k, waves.turn, waves.high, waves.phase, strict=True)]
    asked.out.write_text(json.dumps({"around": harbor.AROUND, "waves": rows}, indent=1) + "\n")
    print(len(rows), "waves")


if __name__ == "__main__":
    main()
