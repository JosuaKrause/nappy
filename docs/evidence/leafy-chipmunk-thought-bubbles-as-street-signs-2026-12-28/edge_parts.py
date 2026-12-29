"""Writes the two pictures of what is coming, each for the plate beside the sign and for the dark round of the badge."""

import sys
from pathlib import Path

UI = Path(sys.argv[1])
INK, WHITE = "#1b1920", "#fbf9f2"
# The idea of a fire truck and no model of one, facing left: a short cab with one window and a light, a short body, two
# big wheels and a raised ladder. In a box of 36 by 26.
TRUCK = (
    "M0 21.5 V14.4 L2.8 9 Q3.2 8.2 4.2 8.2 H12 V21.5 A4.8 4.8 0 0 0 2.4 21.5 Z M3 14.2 H8.8 V10.7 H4.8 Z"
    " M13.4 13.2 H36 V20.3 Q36 21.5 34.8 21.5 H32.8 A4.8 4.8 0 0 0 23.2 21.5 H13.4 Z"
    " M4.4 6.9 V6 A2.4 2.4 0 0 1 9.2 6 V6.9 Z"
    " M7.2 18.1 A3.5 3.5 0 1 1 7.19 18.1 Z M7.2 20.3 A1.3 1.3 0 1 0 7.21 20.3 Z"
    " M28 18.1 A3.5 3.5 0 1 1 27.99 18.1 Z M28 20.3 A1.3 1.3 0 1 0 28.01 20.3 Z"
)
# Two rails and four rungs, before it is turned.
LADDER = "M0 0 H24 V1.7 H0 Z M0 3.7 H24 V5.4 H0 Z" + "".join(
    f" M{x} 1.7 H{x + 1.7} V3.7 H{x} Z" for x in (2.2, 8.2, 14.2, 20.2)
)


def truck_in(color, x, y, scale):
    return (
        f'  <g transform="translate({x} {y}) scale({scale})"><path d="{TRUCK}" fill="{color}" fill-rule="evenodd"/>'
        f'<path transform="translate(34.6 12.2) rotate(197)" d="{LADDER}" fill="{color}"/></g>\n'
    )


HAT = (
    "M1.4 9.4 H1.6 V8.2 C1.6 3 5.6 0 12 0 C18.4 0 22.4 3 22.4 8.2 V9.4 H22.6 A1.4 1.4 0 0 1 24 10.8 V12.4"
    " A1.4 1.4 0 0 1 22.6 13.8 H1.4 A1.4 1.4 0 0 1 0 12.4 V10.8 A1.4 1.4 0 0 1 1.4 9.4 Z"
)
MASK = (
    "M0.6 17 C4 15.6 8.6 16 12 17.4 C15.4 16 20 15.6 23.4 17 C24 21.4 21.6 24.4 18 24.4"
    " C15 24.4 13.6 22.2 12 21.6 C10.4 22.2 9 24.4 6 24.4 C2.4 24.4 0 21.4 0.6 17 Z"
)
EYES = (
    "M4.1 20.2 A2.5 1.7 0 1 1 9.1 20.2 A2.5 1.7 0 1 1 4.1 20.2 Z"
    " M14.9 20.2 A2.5 1.7 0 1 1 19.9 20.2 A2.5 1.7 0 1 1 14.9 20.2 Z"
)


def write(name, note, size, box, body):
    w, h = size
    (UI / f"edge_{name}.svg").write_text(
        f"<!-- {note}\n     Canvas {w}x{h}, laid at half that in the world. -->\n"
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {box[0]} {box[1]}" shape-rendering="geometricPrecision">\n{body}</svg>\n'
    )


def plate(w, h, inside):
    return (
        f'  <rect x="1" y="1" width="{w - 2}" height="{h - 2}" rx="5.9" fill="{INK}"/>\n'
        f'  <rect x="3.2" y="3.2" width="{w - 6.4}" height="{h - 6.4}" rx="3.7" fill="{WHITE}"/>\n{inside}'
    )


truck = "What is coming, {}: the idea of a fire truck, drawn for this set. It faces left."
write(
    "plate_fire_truck",
    truck.format("on a plate beside the sign at the screen's edge"),
    (92, 72),
    (46, 36),
    plate(46, 36, truck_in(INK, 6.2, 5.3, 0.93)),
)
write(
    "fire_truck",
    truck.format("for the dark round of today's badge"),
    (38, 38),
    (19, 19),
    truck_in(WHITE, 1.9, 3.9, 0.42),
)
robber = "What is coming, {}: a robber, a knitted hat and a mask over the eyes and nothing else."
hat_and_mask = '  <path transform="translate({}) scale({})" d="{}" fill="{}" fill-rule="evenodd"/>\n'
write(
    "plate_robber",
    robber.format("on a plate beside the sign at the screen's edge"),
    (76, 80),
    (38, 40),
    plate(38, 40, hat_and_mask.format("5.2 6", 1.15, f"{HAT} {MASK} {EYES}", INK)),
)
write(
    "robber",
    robber.format("for the dark round of today's badge"),
    (38, 38),
    (19, 19),
    hat_and_mask.format("3 2.9", 0.54, f"{HAT} {MASK} {EYES}", WHITE),
)
