"""Writes the white pictograms still missing in the badge at the screen's edge, art/ui/edge_*.svg.

Run at the repository's root: `python3 <this folder>/parts.py art/ui`. A canvas is 19 by 19 px of the world, as the approved
fire truck's and robber's are, and everything faces left. Where a drawing has a second version its name ends in _b.
The README says what each one follows. The bicycle and the dog are read out of the approved signs and only painted white.
"""

import re
import sys
from math import cos, radians, sin
from pathlib import Path

UI = Path(sys.argv[1])
WHITE = "#fbf9f2"


def write(name, note, body):
    (UI / f"edge_{name}.svg").write_text(
        f"<!-- What is coming, for the dark round of the badge at the screen's edge: {note}\n"
        "     Canvas 38x38, laid at half that in the world. -->\n"
        '<svg xmlns="http://www.w3.org/2000/svg" width="38" height="38" viewBox="0 0 19 19" shape-rendering="geometricPrecision">\n'
        f"{body}</svg>\n"
    )


def shape(d, put=""):
    turned = f'transform="{put}" ' if put else ""
    return f'  <path {turned}d="{d}" fill="{WHITE}" fill-rule="evenodd"/>\n'


def taken_over(sign, put):
    """The symbol of an approved sign: everything in it after the triangle's two shapes, its black made white."""
    inside = re.search(r"<svg[^>]*>(.*)</svg>", (UI / f"thought_{sign}.svg").read_text(), re.S).group(1)
    lines = inside.strip("\n").split("\n")[2:]
    return f'  <g transform="{put}">\n' + "\n".join(lines).replace("#1b1920", WHITE) + "\n  </g>\n"


# The two approved ones.
write("bicycle", "a bicycle, the approved one of the bubble's sign, in white.", taken_over("bicycle", "translate(-5.5 -8.7) scale(0.5)"))
write("dog", "a dog that barks, the approved one of the bubble's sign, in white. It faces left, so it is mirrored.",
      taken_over("dog", "translate(24.5 -8.5) scale(-0.5 0.5)"))

# The men: what is on the head, the face under it and the shoulders, each apart from the next. As high as the robber.
MAN = "translate(1.33 1.48) scale(0.86)"
SHOULDERS = "M2.7 17.3 C2.7 15.2 4.4 14.3 6.6 14 Q9.5 15.3 12.4 14 C14.6 14.3 16.3 15.2 16.3 17.3 Z"
CAP = "M9.5 1.4 C12.6 1.6 15.7 2.6 15.7 4.1 C15.7 5.3 14.3 6.2 14.3 6.2 H4.7 C4.7 6.2 3.3 5.3 3.3 4.1 C3.3 2.6 6.4 1.6 9.5 1.4 Z"
PEAK = "M4.3 7.6 H14.7 C14.7 8.9 13.7 9.5 13 9.7 C12.7 11.7 11.4 12.7 9.5 12.7 C7.6 12.7 6.3 11.7 6 9.7 C5.3 9.5 4.3 8.9 4.3 7.6 Z"
HELMET = "M9.5 1.4 C13 1.4 15 3.8 15 6.2 C15 7 15.6 7.7 16.3 8.6 C12.2 7.3 6.8 7.3 2.7 8.6 C3.4 7.7 4 7 4 6.2 C4 3.8 6 1.4 9.5 1.4 Z"
UNDER = "M5.9 9.2 Q9.5 8.6 13.1 9.2 C13.1 11.7 11.6 12.8 9.5 12.8 C7.4 12.8 5.9 11.7 5.9 9.2 Z"
BERET = "M4.6 6.6 C4 6.4 3.8 5.4 4.4 4.6 C5.6 2.6 9 1.2 12 1.6 C15.4 2 17.2 4.4 16.7 7 C16.5 8.2 15 8.4 14 7.4 C13.4 6.8 12.6 6.6 11.6 6.6 Z"
BARE = "M5.7 7.9 H12.4 C12.8 8.7 13.3 9 13.4 9.2 C13.1 11.7 11.6 12.8 9.5 12.8 C7.2 12.8 5.7 11 5.7 7.9 Z"
HOOD = (
    "M9.5 1.4 C13.4 1.4 15.2 4.5 15.2 8.2 C15.2 11 14.6 12.6 13.8 13.7 C15.4 14.4 16.4 15.4 16.4 17.3 H2.6 C2.6 15.4 3.6 14.4 5.2 13.7"
    " C4.4 12.6 3.8 11 3.8 8.2 C3.8 4.5 5.6 1.4 9.5 1.4 Z M7.4 5.6 H11.6 A2.2 2.2 0 0 1 11.6 10 H7.4 A2.2 2.2 0 0 1 7.4 5.6 Z"
    " M6.3 7.8 A1.15 1.15 0 1 1 8.6 7.8 A1.15 1.15 0 1 1 6.3 7.8 Z M10.4 7.8 A1.15 1.15 0 1 1 12.7 7.8 A1.15 1.15 0 1 1 10.4 7.8 Z"
)
write("policeman", "a policeman, by his peaked cap.", shape(f"{CAP} {PEAK} {SHOULDERS}", MAN))
write("guardsman", "a guardsman, by his helmet.", shape(f"{HELMET} {UNDER} {SHOULDERS}", MAN))
write("van_guard_b", "the van's guard, by a beret.", shape(f"{BERET} {BARE} {SHOULDERS}", MAN))
write("masked_man_b", "the masked man: a hood over his whole head, with a slit for the eyes.", shape(HOOD, MAN))

# The vehicles, in the approved fire truck's box of 36 by 26 with its wheels.
WHEELS = (" M{0} 18.1 A3.5 3.5 0 1 1 {1} 18.1 Z M{0} 20.3 A1.3 1.3 0 1 0 {2} 20.3 Z").format


def wheels(*at):
    return "".join(WHEELS(x, x - 0.01, x + 0.01) for x in at)

write("army_truck", "a truck of the army: a cab, and a canvas over its hoops.", shape(
    "M0 21.5 V12.6 Q0 6.6 4 6.6 H12 V21.5 A4.8 4.8 0 0 0 2.4 21.5 Z M3 12.8 H8.8 V9.6 H5.2 Q3.4 9.6 3 12.8 Z"
    " M14.4 15.2 V6 Q14.4 1.8 18.6 1.8 H19.7 V15.2 Z M22.3 1.8 H28.1 V15.2 H22.3 Z M30.7 1.8 H31.8 Q36 1.8 36 6 V15.2 H30.7 Z"
    " M14.4 17.7 H36 V21.5 H32.8 A4.8 4.8 0 0 0 23.2 21.5 H14.4 Z" + wheels(7.2, 28), "translate(1.94 4.6) scale(0.42)"))
VAN = ("M0 21.5 V15 Q0 13.4 1.4 12.6 L4.6 10.8 L9 4.8 Q10 3.4 11.8 3.4 H33.4 Q36 3.4 36 6 V20.2 Q36 21.5 34.7 21.5 H33.6 A4.8 4.8 0 0 0 24 21.5 H12"
       " A4.8 4.8 0 0 0 2.4 21.5 Z M8 11.4 H13.6 V6.4 H11.8 Z")
write("van", "a van with nothing on it.", shape(VAN + wheels(7.2, 28.8), "translate(1.94 4.3) scale(0.42)"))
write("van_b", "a van with nothing on it, its side door open.", shape(VAN + " M17 6.6 H24 V18 H17 Z" + wheels(7.2, 28.8), "translate(1.94 4.3) scale(0.42)"))


write("explosion", "an explosion: its cloud on a stem, over the ground it tore up.", shape(
    "M5.4 9.8 A3.1 3.1 0 0 1 3.7 4.3 A3.6 3.6 0 0 1 8.4 2 A3.7 3.7 0 0 1 14.6 3.6 A3.2 3.2 0 0 1 13.6 9.8 Z"
    " M7.7 11.2 H11.3 C11.3 12.8 11.7 13.8 12.8 14.6 L14.6 12.8 L15 15 L17 14.4 L15.8 17.2 H3.2 L2 14.4 L4 15 L4.4 12.8 L6.2 14.6 C7.3 13.8 7.7 12.8 7.7 11.2 Z",
    "translate(1.2 1.2) scale(0.875)"))


# Every point of the burst: how far round it is, in degrees from the top, and how far out, a long one and a short one in turn.
BURST = ((-4, 8.2), (17, 4.1), (38, 6.6), (58, 3.9), (82, 8.6), (106, 4), (131, 6.9), (152, 4), (176, 7.4), (199, 4.1), (226, 8.3), (249, 3.9), (274, 6.7), (295, 4), (321, 8), (341, 4.1))
write("explosion_b", "an explosion: a burst.", shape(
    "M" + " L".join(f"{9.5 + r * sin(radians(turn)):.2f} {9.5 - r * cos(radians(turn)):.2f}" for turn, r in BURST) + " Z"))
