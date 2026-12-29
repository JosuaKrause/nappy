"""Writes the white pictograms that were missing in the badge at the screen's edge, art/ui/edge_*.svg.

Run at the repository's root: `python3 <this folder>/parts.py art/ui`. A canvas is 19 by 19 px of the world, as the approved
fire truck's and robber's are, and everything faces left. What was turned down is in turned-down/ beside this file.
The README says what each one follows. The bicycle and the dog are read out of the approved signs and only painted white.
"""

import re
import sys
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

# The men: the head, and the shoulders apart from it. As high as the robber.
MAN = "translate(1.33 1.48) scale(0.86)"
SHOULDERS = "M2.7 17.3 C2.7 15.2 4.4 14.3 6.6 14 Q9.5 15.3 12.4 14 C14.6 14.3 16.3 15.2 16.3 17.3 Z"
# The officer of Health Icons, his cap with its badge and his face, point for point as in its file (the README has the link).
OFFICERS_CAP = (
    "M13.5 10.0968C13.5 7.77419 24 6 24 6C24 6 34.5 7.77419 34.5 10.0968C34.5 13.1939 32.5909 14.5 32.5909 14.5H15.4091C15.4091 14.5 "
    "13.5 13.1935 13.5 10.0968ZM26 9.56667C26 9.56667 24.5333 9.03333 24 8.5C23.4667 9.03333 22 9.56667 22 9.56667C22 9.56667 22.4 12.5 "
    "24 12.5C25.6 12.5 26 9.56667 26 9.56667Z"
)
OFFICERS_FACE = (
    "M31.8143 18.2794C33.2047 17.1955 32.9877 16 32.9877 16H15.0123C15.0123 16 14.7953 17.1955 16.1857 18.2794C16.064 18.8342 16 19.41 "
    "16 20C16 24.4183 19.5817 28 24 28C28.4183 28 32 24.4183 32 20C32 19.41 31.936 18.8342 31.8143 18.2794ZM24 20C26.7215 20 28.6235 "
    "19.6861 29.9517 19.234C29.9835 19.4846 30 19.7403 30 20C30 23.3137 27.3137 26 24 26C20.6863 26 18 23.3137 18 20C18 19.7403 18.0165 "
    "19.4846 18.0483 19.234C19.3765 19.6861 21.2785 20 24 20Z"
)
OFFICERS_HEAD = "translate(-2.98 -1.07) scale(0.52)"
HELMET = "M9.5 1.4 C13 1.4 15 3.8 15 6.2 C15 7 15.6 7.7 16.3 8.6 C12.2 7.3 6.8 7.3 2.7 8.6 C3.4 7.7 4 7 4 6.2 C4 3.8 6 1.4 9.5 1.4 Z"
UNDER = "M5.9 9.2 Q9.5 8.6 13.1 9.2 C13.1 11.7 11.6 12.8 9.5 12.8 C7.4 12.8 5.9 11.7 5.9 9.2 Z"
# The star on the helmet of Health Icons' military worker, as in its file.
STAR = (
    "M23.8268 9.12528C23.8811 8.95824 24.1173 8.95824 24.1716 9.12528L24.6657 10.6458C24.69 10.7205 24.7596 10.771 24.8381 "
    "10.771H26.4369C26.6124 10.771 26.6855 10.9957 26.5434 11.0989L25.25 12.0387C25.1865 12.0849 25.1598 12.1666 25.1841 "
    "12.2413L25.6782 13.7619C25.7324 13.9288 25.5413 14.0678 25.3992 13.9646L24.1058 13.0248C24.0423 12.9786 23.9563 12.9786 23.8927 "
    "13.0248L22.5993 13.9646C22.4572 14.0678 22.266 13.9288 22.3203 13.7619L22.8144 12.2413C22.8386 12.1666 22.8121 12.0849 22.7486 "
    "12.0387L21.4551 11.0989C21.313 10.9957 21.386 10.771 21.5616 10.771H23.1604C23.2389 10.771 23.3085 10.7205 23.3328 10.6458L23.8268 "
    "9.12528Z"
)


def corners(d, scale, right, down):
    """A path of absolute places, as Health Icons writes them, moved and scaled, so that it can be a hole in another."""
    numbers = {"M": (0, 1), "L": (0, 1), "C": (0, 1) * 3, "H": (0,), "V": (1,), "Z": ()}
    out = []
    for letter, places in re.findall("([MLCHVZ])([^MLCHVZ]*)", d):
        moved = zip(numbers[letter], map(float, places.split()), strict=True)
        out.append(letter + " ".join(f"{(down if is_down else right) + place * scale:.2f}" for is_down, place in moved))
    return " ".join(out)


# Its middle is on the helmet's, a little over half as large again as it is on its own helmet: smaller, it is a dot on the smallest phone.
ON_THE_HELMET = corners(STAR, 0.9, 9.5 - 24 * 0.9, 4.85 - 11.75 * 0.9)

write("policeman", "a policeman: the head of the officer of Health Icons, his badge on the cap.",
      shape(f"{OFFICERS_CAP} {OFFICERS_FACE}", OFFICERS_HEAD) + shape(SHOULDERS, MAN))
write("soldier", "a soldier, by his helmet with a star: the guardsman, the van's guard and the masked man on the stairs.",
      shape(f"{HELMET} {ON_THE_HELMET} {UNDER} {SHOULDERS}", MAN))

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
write("van", "a van with nothing on it, its side door open.", shape(VAN + " M17 6.6 H24 V18 H17 Z" + wheels(7.2, 28.8), "translate(1.94 4.3) scale(0.42)"))


write("explosion", "an explosion: its cloud on a stem, over the ground it tore up.", shape(
    "M5.4 9.8 A3.1 3.1 0 0 1 3.7 4.3 A3.6 3.6 0 0 1 8.4 2 A3.7 3.7 0 0 1 14.6 3.6 A3.2 3.2 0 0 1 13.6 9.8 Z"
    " M7.7 11.2 H11.3 C11.3 12.8 11.7 13.8 12.8 14.6 L14.6 12.8 L15 15 L17 14.4 L15.8 17.2 H3.2 L2 14.4 L4 15 L4.4 12.8 L6.2 14.6 C7.3 13.8 7.7 12.8 7.7 11.2 Z",
    "translate(1.2 1.2) scale(0.875)"))
