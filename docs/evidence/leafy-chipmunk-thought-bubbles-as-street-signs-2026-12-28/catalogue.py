"""The catalogue of the symbols the player has said yes to, each alone and once, and under a line the new ones
and the same as they were before, as one page.

Run at the repository's root as `python3 catalogue.py OUT.html`; it reads art/ui/thought_*.svg.
"""

import re
import subprocess
import sys
from pathlib import Path

APPROVED = [
    ("crossing", "Crosswalk"),
    ("park", "Park"),
    ("home", "Home"),
    ("door", "Guardhouse"),
    ("go", "Straight arrow"),
    ("bend", "Turn arrow"),
    ("turn", "U-turn arrow"),
    ("shut", "Closed"),
    ("people_b", "Loud people"),
    ("music", "Musician"),
    ("shouting", "Shouting man"),
    ("dog", "Barking dog"),
    ("kids", "Kids"),
    ("bicycle", "Biker"),
    ("chalk_mark", "Chalk mark"),
    ("look", "Question mark"),
]
TO_LOOK_AT = [
    ("crash", "Crash A"),
    ("crash_b", "Crash B"),
    ("loud", "Loud machine"),
    ("edge_plate_fire_truck", "Fire truck"),
    ("edge_plate_robber", "Robber"),
]
# The three dogs beside each other.
DOGS = [("dog", "Sitting (approved)"), ("dog_leash", "On its leash"), ("dog_loose", "Without a leash")]
BIRDS = [("birds", "Birds A"), ("birds_arcs", "Birds B: two arcs"), ("birds_above", "Birds C: from above")]
# The same ones as they were shown the time before, at this commit.
BEFORE = "f539b1f7c951d926605ad70e31cc6519b53517c2"
AS_THEY_WERE = [
    ("crash", "Crash"),
    ("loud", "Loud machine"),
    ("edge_plate_fire_truck", "Fire truck"),
    ("edge_plate_robber", "Robber"),
]


def tile(name: str, title: str, commit: str = "") -> str:
    path = f"art/ui/{name if name.startswith('edge_') else f'thought_{name}'}.svg"
    text = subprocess.check_output(["git", "show", f"{commit}:{path}"], text=True) if commit else Path(path).read_text()
    svg = text[text.index("<svg") :]
    width, height = (float(v) for v in re.search(r'width="(\S+)" height="(\S+)"', svg).groups())
    shown = []
    for scale in (1.6, 0.5):
        size = f'width="{width * scale:g}" height="{height * scale:g}"'
        shown.append(re.sub(r'width="\S+" height="\S+"', size, svg, count=1))
    return f'<div class="tile"><div class="row">{"".join(shown)}</div><b>{title}</b></div>'


Path(sys.argv[1]).write_text(
    "<!doctype html><meta charset=utf-8><style>"
    "body{margin:0;padding:28px 32px;width:1336px;background:#e3dfd2;font:22px 'Noto Sans',sans-serif;color:#1b1920}"
    "h1{font-size:30px;margin:4px 0 18px}h1.second{margin-top:30px;border-top:2px solid #1b1920;padding-top:22px}"
    ".grid{display:grid;grid-template-columns:repeat(4,1fr);gap:26px 18px}"
    ".row{display:flex;align-items:flex-end;gap:16px;height:160px}b{display:block;margin-top:8px}</style>"
    "<h1>Approved</h1><div class=grid>"
    + "".join(tile(*line) for line in APPROVED)
    + "</div><h1 class=second>New: yes or no?</h1><div class=grid>"
    + "".join(tile(*line) for line in TO_LOOK_AT)
    + "</div><h1 class=second>The three dogs</h1><div class=grid>"
    + "".join(tile(*line) for line in DOGS)
    + "</div><h1 class=second>The birds: which one?</h1><div class=grid>"
    + "".join(tile(*line) for line in BIRDS)
    + "</div><h1 class=second>Before</h1><div class=grid>"
    + "".join(tile(*line, BEFORE) for line in AS_THEY_WERE)
    + "</div>"
)
