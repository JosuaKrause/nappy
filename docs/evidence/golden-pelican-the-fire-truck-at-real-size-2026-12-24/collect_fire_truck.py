"""Lays the fire truck's pictures at real size out under the game's names, from what its models' scripts wrote.

    uv run python collect_fire_truck.py --models DIR [--step N=DIR ...] --lamps DIR --doors PATH --out DIR

`--models` holds `fire_truck_<way>_body.png`, `_wheels.png`, `report.json` and `shadow/`, as
`brisk-toad-a-larger-fire-truck-2026-12-21/fire_truck.py` writes them, with its wheels' later steps as `_wheels_1.png` and
`_wheels_2.png` or in the folders `--step` names; `--lamps` the shining lamps as `cut_lamps.py` cuts them; `--doors`
the folder `patches.py` wrote or its `patches.zip`, with the front doors open and the two firefighters in the front
seats. The writing is `collect.py`'s, of
`golden-pelican-the-vehicles-pictures-at-real-size-2026-12-23`.
"""

import argparse
import importlib.util
import json
import sys
import zipfile
from io import BytesIO
from pathlib import Path

from PIL import Image

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
COLLECT = EVIDENCE / "golden-pelican-the-vehicles-pictures-at-real-size-2026-12-23" / "collect.py"
NAME = "fire_truck"
LAMPS = (*map(str, range(1, 9)), "m_left", "m_right", "front_left", "front_right", "rear_red", "rear_blue")

spec = importlib.util.spec_from_file_location("collect", COLLECT)
assert spec is not None and spec.loader is not None
collect = importlib.util.module_from_spec(spec)
sys.modules[spec.name] = collect
spec.loader.exec_module(collect)
collect.PLAIN[NAME] = collect.Vehicle(collect.EIGHT, drives=True)

parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
for given in ("models", "lamps", "doors", "out"):
    parser.add_argument(f"--{given}", type=Path, required=True)
parser.add_argument("--step", type=collect.stepped, action="append", default=[], help="N=DIR: its wheels at step N")
options = parser.parse_args()

steps = {number: collect.Sources([folder]) for number, folder in options.step}
made = collect.plain(NAME, collect.Sources([options.models]), steps)
for way in collect.EIGHT:
    for lamp in LAMPS:
        path = options.lamps / f"{NAME}_{way}_{lamp}.png"
        if path.is_file():
            made.pictures[f"{NAME}_{way}_lamp_{lamp}"] = collect.opened(path)

given = options.doors.resolve()
beside = given.parent if given.suffix == ".zip" else given
manned = f"{NAME}_manned"
places = json.loads((beside / "doors.json").read_text(encoding="utf-8"))[manned]
for way, patches in places.items():
    entry = f"{manned}/{NAME}_{way}_seated.png"
    if given.suffix == ".zip":
        with zipfile.ZipFile(given) as archive:
            seated = Image.open(BytesIO(archive.read(entry))).convert("RGBA")
    else:
        seated = collect.opened(given / entry)
    made.overlay(way, "men_seated", seated, patches["seated"][:2])
collect.doors(made, given)
collect.write(made, options.out.resolve())
