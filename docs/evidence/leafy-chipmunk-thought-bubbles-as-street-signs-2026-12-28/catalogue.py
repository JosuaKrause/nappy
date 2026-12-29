"""The catalogue of the signs the player has said yes to, as one page: `python3 catalogue.py SVGS OUT.html`, where SVGS is
the folder compose.py wrote from the signs as they were chosen."""

import sys
from pathlib import Path

SETTLED = [
    ("cross-the-street", "Cross the street"),
    ("use-the-crosswalk", "Use the crosswalk"),
    ("the-way-to-the-park", "The way to the park"),
    ("the-walk-home", "The walk home"),
    ("the-man-who-shouts", "The shouting man"),
    ("people-who-are-loud-b", "People who are loud"),
    ("the-street-musician", "The street musician"),
    ("the-chalk-mark", "The chalk mark"),
    ("the-kids", "The kids"),
    ("the-biker", "The biker"),
]
CHANGING = [
    ("the-dog-that-barks", "The barking dog", "gets three thinner sound lines"),
    ("keep-away-from-the-crash", "The crash", "gets somewhat better cars"),
    ("the-wrong-way", "The wrong way", "gets the German U-turn arrow"),
    ("turn-back", "Turn back", "gets the German U-turn arrow"),
    ("turn-here", "Turn here", "gets the German turn arrow"),
]


def tile(folder: Path, name: str, title: str, note: str = "") -> str:
    svg = (folder / f"{name}.svg").read_text()
    big = svg.replace("<svg ", '<svg class="big" ', 1)
    small = svg.replace("<svg ", '<svg class="small" ', 1)
    return f'<div class="tile"><div class="row">{big}{small}</div><b>{title}</b><i>{note}</i></div>'


folder, out = Path(sys.argv[1]), Path(sys.argv[2])
out.write_text(
    "<!doctype html><meta charset=utf-8><style>"
    "body{margin:0;padding:28px 32px;width:1436px;background:#e3dfd2;font:22px 'Noto Sans',sans-serif;color:#1b1920}"
    "h1{font-size:30px;margin:4px 0 18px}h1.second{margin-top:34px;border-top:2px solid #1b1920;padding-top:22px}"
    ".grid{display:grid;grid-template-columns:repeat(4,1fr);gap:26px 18px}"
    ".tile{display:flex;flex-direction:column;align-items:flex-start}"
    ".row{display:flex;align-items:flex-end;gap:14px;height:172px}"
    ".big{height:168px;width:auto}.small{height:56px;width:auto}b{margin-top:8px}i{font-size:18px}</style>"
    "<h1>Approved</h1><div class=grid>"
    + "".join(tile(folder, *line) for line in SETTLED)
    + "</div><h1 class=second>Approved, with a change you asked for still to be drawn</h1><div class=grid>"
    + "".join(tile(folder, *line) for line in CHANGING)
    + "</div>"
)
