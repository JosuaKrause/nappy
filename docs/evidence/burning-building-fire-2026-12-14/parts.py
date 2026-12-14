"""Draws what does not move in the second pass, as SVGs: the light on the wall, and the fronts of the openings that burn.

    python parts.py --out FOLDER

Run from the repository root. An opening is drawn in two halves, `_back` and `_front`, so that `rooms.py` can put the
fire of the room between them: the back is its surround and the dark of the room, the front what is left of its frame,
door and glass. The window and the shopfront are the burnt ones the building has from the next day on, the shopfront
without its boards. The door is the one it has today, smoked, with its glass out.

The light is one picture for one window. It is strongest at the opening and falls to nothing before the edge of its own
canvas, so it has no edge to show wherever it is placed. `ROOMS` is where the fire is seen in each opening.
"""

import argparse
import math
import re
from pathlib import Path

# The canvas, how far it reaches above the picture it takes the place of, and the openings as west, top, east, foot.
ROOMS = {
    "window": ((32, 46), 14, [(10, 8, 22, 24)]),
    "window_tall": ((32, 46), 14, [(9, 7, 23, 28)]),
    "door": ((32, 36), 0, [(8, 8, 24, 33)]),
    "shop": ((64, 36), 0, [(5, 4, 25, 34), (32, 11, 60, 29)]),
}
# How far the light reaches from the middle of a window, across and down, and where in the window's cell that is.
LIGHTS = {"narrow": (16.0, 16.0), "wide": (27.0, 29.0)}
MIDDLE = (16.0, 16.0)
GLOW, SOOT = "#ff9a3c", "#141112"
DARK, RED = "#2a1413", "#4f1c14"


def svg(size, up, body):
    wide, high = size
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{wide}" height="{high}" viewBox="0 {-up} {wide} {high}" '
        'shape-rendering="geometricPrecision" stroke="#1c1718" stroke-width="0.8" stroke-linejoin="round" '
        f'stroke-linecap="round">\n{body}\n</svg>\n'
    )


def fading(name, at, reach, color, most, core):
    """An ellipse of one color, full out to `core` of its reach and from there falling softly to nothing."""
    stops = []
    for n in range(17):
        share = 0.5 + 0.5 * math.cos(math.pi * n / 16)
        stops.append(
            f'<stop offset="{core + (1 - core) * n / 16:.4f}" stop-color="{color}" stop-opacity="{most * share:.4f}"/>'
        )
    across, down = reach
    return (
        f'<radialGradient id="{name}" gradientUnits="userSpaceOnUse" cx="0" cy="0" r="1" '
        f'gradientTransform="translate({at[0]} {at[1]}) scale({across} {down})">{"".join(stops)}</radialGradient>'
        f'<ellipse cx="{at[0]}" cy="{at[1]}" rx="{across}" ry="{down}" fill="url(#{name})" stroke="none"/>'
    )


def light(reach):
    size = (round(2 * reach[0]), round(2 * reach[1]))
    return svg(size, 0, fading("light", reach, reach, GLOW, 0.62, 0.3))


def body(text):
    return re.sub(r"<!--.*?-->", "", text[text.index(">", text.index("<svg")) + 1 : text.rindex("</svg>")], flags=re.S)


def halves(text, first, dropped=()):
    """A picture cut in two at the comment that starts with `first`, with whole comments' worth of it left out."""
    for start, end in dropped:
        one, two = text.index(f"<!-- {start}"), text.index(f"<!-- {end}")
        text = text[:one] + text[two:]
    cut = text.index(f"<!-- {first}")
    return body(text[:cut] + "</svg>"), body("<svg>" + text[cut:])


def swapped(text, pairs):
    for old, new in pairs:
        if text.count(old) != 1:
            raise SystemExit(f"{old} is there {text.count(old)} times")
        text = text.replace(old, new)
    return text


def window(art, tall=False):
    """The soot is drawn anew: it fades out up the wall and to the sides, where the burnt window's ends in straight
    lines level with the opening. The tall one is the same window drawn out over the whole of the building's tall
    window, whose pale lintel and sill would show above and below the other."""
    text = (art / "window_burnt.svg").read_text(encoding="utf-8")
    text = swapped(
        text,
        [
            ('fill="#0f0d0e"/>', f'fill="{DARK}"/>'),
            ('fill="#1b1618" stroke="none"/>', f'fill="{RED}" stroke="none"/>'),
            ('fill="#231d1c" stroke="none"/>', f'fill="{RED}" stroke="none"/>'),
        ],
    )
    back, front = halves(text, "What is left of the frame", [("The soot:", "The lintel,")])
    soot = fading("wide", (16, 4), (14, 17), SOOT, 0.5, 0.15) + fading("deep", (16.5, 3), (8.5, 14), SOOT, 0.75, 0.2)
    if tall:
        back, front = (f'<g transform="translate(-2.56 -4.17) scale(1.16 1.326)">{half}</g>' for half in (back, front))
    return soot + back, front


def door():
    """The front entrance of today, `entrance_door.svg`, smoked, its glass broken out of the doors and the light over
    them."""
    back = f"""
  <rect x="4.5" y="5" width="23" height="28" fill="#8b8275"/>
  <path d="M5.3 5.8 H26.7" fill="none" stroke="#a39a8b" stroke-width="0.9"/>
  <path d="M4.5 5 H27.5 V13 C25 11 22 14 16 12 C11 10.4 8 13.6 4.5 12 Z" fill="{SOOT}" fill-opacity="0.45" stroke="none"/>
  <path d="M7 7 H25 V33 H7 Z" fill="{DARK}"/>"""
    panes = "M9.3 15 H14.7 V24.6 H9.3 Z", "M17.3 15 H22.7 V24.6 H17.3 Z"
    front = f"""
  <path d="M12 8 V10.6 L12.5 11.2 M20 8 V12.4" fill="none" stroke="#3f342e" stroke-width="0.8"/>
  <path d="M7.6 12.4 H24.4 V13.8 H7.6 Z" fill="#463b34"/>
  <path d="M8 13.8 H16 V33 H8 Z {panes[0]} M16 13.8 H24 V33 H16 Z {panes[1]}" fill="#34493f" fill-rule="evenodd"/>
  <path d="M8.4 14.2 H23.6 V15 H8.4 Z M14.9 15 H17.1 V19 C16.4 21 15.6 21 14.9 18.4 Z" fill="{SOOT}" fill-opacity="0.6" stroke="none"/>
  <path d="M9.5 26.4 H14.5 V31 H9.5 Z M17.5 26.4 H22.5 V31 H17.5 Z" fill="#3d5649"/>
  <path d="M9.9 30.5 V26.8 H14.1 M17.9 30.5 V26.8 H22.1" fill="none" stroke="#5d7a6b" stroke-width="0.6"/>
  <path d="M9.3 24.6 V21.4 L10.6 23.2 L11.8 22.4 L12.4 24.6 Z M14.7 15 V18.6 L13.6 16.4 L12.8 15 Z M22.7 24.6 V20.8 L21.6 23 L20.4 24.6 Z" fill="#8c9aa0" fill-opacity="0.85" stroke-width="0.4"/>
  <path d="M14.3 22.5 V26.6 M17.7 22.5 V26.6" fill="none" stroke="#b3934f" stroke-width="1.1"/>
  <path d="M1.8 2.6 H30.2 V5.4 H1.8 Z" fill="#8f877a"/>
  <path d="M3 0.8 H29 L30.2 2.6 H1.8 Z" fill="#a59d8f"/>
  <path d="M8 0.8 H24 L24.6 5.4 H7 Z" fill="{SOOT}" fill-opacity="0.45" stroke="none"/>
  <path d="M4.5 5.4 H27.5" fill="none" stroke="#221f28" stroke-width="0.9" stroke-opacity="0.35"/>
  <path d="M3 32.2 H29 L30.4 34.2 H1.6 Z" fill="#b3aa9b"/>
  <path d="M1.6 34.2 H30.4 V35.6 H1.6 Z" fill="#8f887c"/>
  <path d="M1 35.6 H31" fill="none" stroke="#5f5b56" stroke-width="0.9"/>"""
    return back, front


def shop(art):
    text = (art / "storefront_burnt.svg").read_text(encoding="utf-8")
    # The boards of its entrance, from their shadow to the last nail: nobody has shut it yet.
    boards = text.index('  <path d="M3.8 12.2'), text.index('  <path d="M3 33.6')
    text = text[: boards[0]] + text[boards[1] :]
    text = swapped(
        text,
        [
            ('V34 H5 Z" fill="#0f0d0e"', f'V34 H5 Z" fill="{DARK}"'),
            ('V29.4 H32 Z" fill="#0f0d0e"', f'V29.4 H32 Z" fill="{DARK}"'),
        ],
    )
    text = re.sub(r'  <path d="M(?:5 27|32 23\.4|34\.4 25) .*?/>\n', "", text)
    return halves(text.replace('  <path d="M45.4 11.2', '  <!-- Left: -->\n  <path d="M45.4 11.2'), "Left:")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder the SVGs go to")
    parser.add_argument("--art", type=Path, default=Path("art/buildings"), help="the game's buildings (art/buildings)")
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    drawings = {f"light_{name}": light(reach) for name, reach in LIGHTS.items()}
    for name, made in (
        ("window", window(options.art)),
        ("window_tall", window(options.art, tall=True)),
        ("door", door()),
        ("shop", shop(options.art)),
    ):
        size, up, _openings = ROOMS[name]
        drawings |= {f"{name}_{half}": svg(size, up, text) for half, text in zip(("back", "front"), made, strict=True)}
    for name, text in drawings.items():
        (options.out / f"{name}.svg").write_text(text, encoding="utf-8")
    print(f"{len(drawings)} drawings")


if __name__ == "__main__":
    main()
