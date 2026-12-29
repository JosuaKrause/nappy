"""Writes a page that lays each new pictogram beside the public symbol it follows, for a picture of it in a headless Chrome.

Run at the repository's root: `python3 <this folder>/references.py REFERENCES OUT.html`. REFERENCES holds the files the README's table
links, under the names below; all are in the public domain or under CC0.
"""

import sys
from pathlib import Path
from urllib.parse import quote

REFERENCES, OUT = Path(sys.argv[1]).resolve(), Path(sys.argv[2])
PAIRS = (
    ("1 Bicycle", ["bicycle"], ["Z138-10"], "German road sign 138-10"),
    ("2 Dog", ["dog"], ["RS-017"], "US sign RS-017"),
    ("3 Policeman", ["policeman"], ["hi-officer", "Aiga_customs"], "Health Icons, officer · US transport symbol, customs"),
    ("4, 5A, 6A Helmet", ["guardsman"], ["hi-military-worker"], "Health Icons, military worker"),
    ("5B Beret", ["van_guard_b"], ["tk-military_checkpoint"], "Temaki, military checkpoint"),
    ("7 Army's truck", ["army_truck"], ["tk-truck", "MUTCD_W11-10"], "Temaki, truck · US road sign W11-10"),
    ("8A, 8B Van", ["van", "van_b"], ["hi-ambulance"], "Health Icons, ambulance"),
    ("9A Explosion", ["explosion"], ["tk-geyser_from_ground"], "Temaki, geyser"),
    ("9B Explosion", ["explosion_b"], ["ISO_7010_W002"], "Safety sign ISO 7010 W002"),
)


def picture(path, look=""):
    return f'<span class="{look}"><img src="file://{quote(str(path))}"></span>'


cells = [
    f"<div>{''.join(picture(Path(f'art/ui/edge_{name}.svg').resolve(), 'ours') for name in ours)}"
    f"{''.join(picture(REFERENCES / f'{name}.svg') for name in theirs)}<p><b>{title}</b><br>{text}</p></div>"
    for title, ours, theirs, text in PAIRS
]
OUT.write_text(
    "<!doctype html><meta charset=utf-8><style>body{margin:0;padding:20px;width:1460px;display:grid;grid-template-columns:repeat(3,1fr);gap:18px;"
    "background:#e4dfd3;color:#1b1920;font:19px 'Noto Sans',sans-serif}span{display:inline-flex;width:140px;height:140px;margin-right:10px;background:#fff;"
    "align-items:center;justify-content:center}span.ours{background:#221f28;border-radius:50%}img{width:122px;height:122px;object-fit:contain}"
    ".ours img{width:109px;height:109px}p{margin:6px 0 0}</style>" + "".join(cells)
)
