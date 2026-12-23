"""Lays every way into a public building beside the others, with what stands over it, from the pictures of the house fronts.

    uv run python porticos.py --sheets DIR --out FILE

`--sheets` is docs/evidence/pebbly-sparrow-stone-fronts-2026-12-22/, whose `sheet.py` lays the fronts.
"""

import argparse
import json
import sys
from dataclasses import replace
from pathlib import Path

sys.dont_write_bytecode = True
parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
parser.add_argument("--sheets", type=Path, required=True)
parser.add_argument("--out", type=Path, required=True)
options = parser.parse_args()
sys.path.insert(0, str(options.sheets.resolve()))
import sheet  # noqa: E402


class WithRelief(sheet.Front):
    """The front with a relief over the portico, laid before it as the plan has it."""

    def __init__(self, relief, plan):
        self.relief = relief
        super().__init__(sheet.FRONTS, plan)

    def way_in(self):
        if self.relief:
            carved = json.loads((sheet.FRONTS / "places_carved.json").read_text())
            self.points |= {name: place["ground_point"] for name, place in carved.items()}
            self.lay(f"over_portico_{self.relief}", self.door(), 1)
        super().way_in()


HOUSE = sheet.Plan(bays=4, floors=3, brick=sheet.RED)
STONE = replace(HOUSE, stone=1)
OLD = [
    (WithRelief(relief, HOUSE), words)
    for relief, words in (
        ("ox", "1  columns, ox skull and garlands"),
        ("eagle", "2  columns, eagle"),
        ("wreaths", "3  columns, lion and wreaths"),
    )
]
NEW = [
    (WithRelief("", replace(STONE, entrance="entrance_vase")), "4  broken arch with a vase"),
    (WithRelief("", replace(STONE, entrance="entrance_framed")), "5  framed window"),
    (
        WithRelief("", replace(STONE, line="balustrade", entrance="entrance_face", over_the_entrance=sheet.R)),
        "6  face and balcony",
    ),
]
rows = [[(front.on_the_street(), words) for front, words in row] for row in (OLD, NEW)]
sheet.sheet(rows, 2, "Every portico, with what stands over it").save(options.out)
