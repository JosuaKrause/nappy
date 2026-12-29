"""The catalogue of the symbols the player has said yes to, each alone and once, and under a line the new ones, as one page.

Run at the repository's root as `python3 catalogue.py OUT.html`; it reads art/ui/thought_*.svg.
"""

import re
import sys
from pathlib import Path

APPROVED = [
    ("crossing", "Crosswalk"),
    ("park", "Park"),
    ("home", "Home"),
    ("go", "Straight arrow"),
    ("shut", "Closed"),
    ("people_b", "Loud people"),
    ("music", "Musician"),
    ("kids", "Kids"),
    ("bicycle", "Biker"),
    ("chalk_mark", "Chalk mark"),
    ("look", "Question mark"),
]
TO_LOOK_AT = [
    ("shouting", "Shouting man"),
    ("dog", "Barking dog"),
    ("crash", "Crash"),
    ("turn", "U-turn arrow A"),
    ("turn_b", "U-turn arrow B"),
    ("bend", "Turn arrow"),
    ("door", "Guardhouse A"),
    ("door_b", "Guardhouse B"),
]


def tile(name: str, title: str) -> str:
    text = Path(f"art/ui/thought_{name}.svg").read_text()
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
    + "</div>"
)
