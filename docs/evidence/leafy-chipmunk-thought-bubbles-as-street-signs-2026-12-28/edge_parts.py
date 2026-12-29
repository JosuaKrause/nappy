"""Writes the two pictures of what is coming, each for the plate beside the sign and for the dark round of the badge."""

import sys
from pathlib import Path

UI = Path(sys.argv[1])
INK, WHITE = "#1b1920", "#fbf9f2"
# A fire truck of today from the side, facing left: a flat cab with two windows and a light on it, a long body with a stripe,
# and the ladder over it. In a box of 54 by 23.
rungs = "".join(f" M{x} 1.4 H{x + 1.2} V3.4 H{x} Z" for x in range(20, 52, 5))
TRUCK = (
    "M0 17.4 V11 L2.8 5.8 H15.6 V17.4 H11.97 A4.4 4.4 0 0 0 3.23 17.4 Z"
    " M4.1 7.6 H8.9 V11.6 H2 Z M10.4 7.6 H14 V11.6 H10.4 Z"
    " M16.8 5.8 H54 V11.8 H16.8 Z M16.8 13.4 H54 V17.4 H48.87 A4.4 4.4 0 0 0 40.13 17.4 H16.8 Z"
    " M5.6 2.6 H11.4 V4.8 H5.6 Z"
    " M15 0 H54 V1.4 H15 Z M15 3.4 H54 V4.8 H15 Z" + rungs + ""
    " M7.6 14.4 A3.5 3.5 0 1 1 7.59 14.4 Z M7.6 16.6 A1.3 1.3 0 1 0 7.61 16.6 Z"
    " M44.5 14.4 A3.5 3.5 0 1 1 44.49 14.4 Z M44.5 16.6 A1.3 1.3 0 1 0 44.51 16.6 Z"
)
HAT = "M1.6 8.2 C1.6 3 5.6 0 12 0 C18.4 0 22.4 3 22.4 8.2 Z M1.4 9.4 H22.6 A1.4 1.4 0 0 1 24 10.8 V12.4 A1.4 1.4 0 0 1 22.6 13.8 H1.4 A1.4 1.4 0 0 1 0 12.4 V10.8 A1.4 1.4 0 0 1 1.4 9.4 Z"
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


truck = "What is coming, {}: a fire truck of today, drawn for this set. It faces left."
write(
    "plate_fire_truck",
    truck.format("on a plate beside the sign at the screen's edge"),
    (128, 64),
    (64, 32),
    plate(64, 32, f'  <path transform="translate(5 5.2)" d="{TRUCK}" fill="{INK}" fill-rule="evenodd"/>\n'),
)
write(
    "fire_truck",
    truck.format("for the dark round of today's badge"),
    (38, 38),
    (19, 19),
    f'  <path transform="translate(0.6 5.7) scale(0.33)" d="{TRUCK}" fill="{WHITE}" fill-rule="evenodd"/>\n',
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
    hat_and_mask.format("1.1 1", 0.7, f"{HAT} {MASK} {EYES}", WHITE),
)
