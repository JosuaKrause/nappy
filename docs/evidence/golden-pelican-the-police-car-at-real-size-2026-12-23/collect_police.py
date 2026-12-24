"""Lays the police car's pictures at real size out under the game's names, from what its models' scripts wrote.

    uv run python collect_police.py --models DIR --lamps DIR --doors PATH --out DIR

`--models` holds `police_car_<way>_body.png`, `_wheels_<0 to 2>.png`, `report.json` and `shadow/`, as
`art-real-size-moving-vehicles-2026-12-15/render.py --vehicle police_car --size 1.9` writes them; `--lamps` the
shining lamps as `cut_lamps.py --size 1.9` cuts them; `--doors` the folder `patches.py` wrote or its `patches.zip`.
The writing is `collect.py`'s, of `golden-pelican-the-vehicles-pictures-at-real-size-2026-12-23`.
"""

import argparse
import importlib.util
import sys
from pathlib import Path

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
COLLECT = EVIDENCE / "golden-pelican-the-vehicles-pictures-at-real-size-2026-12-23" / "collect.py"
NAME = "police_car"

spec = importlib.util.spec_from_file_location("collect", COLLECT)
assert spec is not None and spec.loader is not None
collect = importlib.util.module_from_spec(spec)
sys.modules[spec.name] = collect
spec.loader.exec_module(collect)

parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
for given in ("models", "lamps", "doors", "out"):
    parser.add_argument(f"--{given}", type=Path, required=True)
options = parser.parse_args()

sources = collect.Sources([options.models])
made = collect.Made(NAME)
for way in collect.EIGHT:
    made.picture(way, "", sources.picture(f"{NAME}_{way}_body.png"))
    made.picture(way, "_wheels", sources.picture(f"{NAME}_{way}_wheels_0.png"))
    for step in () if way in collect.END_ON else collect.STEPS:
        made.picture(way, f"_wheels_{step}", sources.picture(f"{NAME}_{way}_wheels_{step}.png"))
    for kind in ("bar", "grille"):
        for path in sorted(options.lamps.glob(f"{NAME}_{way}_{kind}_*.png")):
            made.pictures[path.stem] = collect.opened(path)
    made.shadows[way] = sources.shadow(f"{NAME}_{way}", "")
collect.doors(made, options.doors.resolve())
collect.write(made, options.out.resolve())
