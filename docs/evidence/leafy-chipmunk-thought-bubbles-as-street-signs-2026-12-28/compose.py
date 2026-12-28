"""Composes the thought bubbles from the signs of art/ui/thought_*.svg, each as one SVG, into the folder it is given.

Run at the repository's root: `python3 <this folder>/compose.py OUT`. What it writes is a mockup of the bubble as the
game would lay it: the cloud, the thing's sign, and to its right (to its left where it points left) the arrow's.
"""
import re
import sys
from pathlib import Path

UI = Path("art/ui")
GAP = 4
# name: the signs from left to right, each with the clockwise turn it is laid in.
BUBBLES = {
    "use-the-crosswalk-a": ["crossing"],
    "use-the-crosswalk-b": ["crossing_pram"],
    "cross-the-street": ["crossing", "go"],
    "the-man-who-shouts-a": ["shouting", "go"],
    "the-man-who-shouts-b": ["shouting_whole", "go"],
    "the-dog-that-barks": ["dog", "go"],
    "keep-away-from-the-crash": ["crash"],
    "the-way-to-the-park": ["park", "go"],
    "the-park-is-there": ["park"],
    "the-wrong-way": ["turn", "park"],
    "turn-back": ["turn", "shut"],
    "no-way-through": ["shut"],
    "turn-here": ["shut", "go"],
    "the-walk-home": ["home", "go"],
}


def sign(name):
    text = (UI / f"thought_{name}.svg").read_text()
    size = [float(v) / 2 for v in re.search(r'<svg[^>]* width="(\S+)" height="(\S+)"', text).groups()]
    box = [float(v) for v in re.search(r'viewBox="0 0 (\S+) (\S+)"', text).groups()]
    return size, size[0] / box[0], re.search(r"<svg[^>]*>(.*)</svg>", text, re.S).group(1)


def bubble(parts, cloud=True):
    signs = [(*sign(part.partition("@")[0]), int(part.partition("@")[2] or 0)) for part in parts]
    (width, height), scale, body = sign("cloud_pair" if len(parts) > 1 else "cloud_one")
    out = f'<g transform="scale({scale})">{body}</g>' if cloud else ""
    x = width / 2 - (sum(s[0][0] for s in signs) + GAP * (len(signs) - 1)) / 2
    for (w, h), scale, body, turn in signs:
        out += f'<g transform="translate({x} {33.5 - h / 2}) rotate({turn} {w / 2} {h / 2}) scale({scale})">{body}</g>'
        x += w + GAP
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" viewBox="0 0 {width} {height}">{out}</svg>\n'


if __name__ == "__main__":
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    for name, parts in BUBBLES.items():
        (out / f"{name}.svg").write_text(bubble(parts))
