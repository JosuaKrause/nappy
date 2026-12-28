"""Writes the street signs of the thought bubbles, art/ui/thought_*.svg, the two clouds they stand in, and the sign at the
screen's edge for what is coming, art/ui/edge_*.svg.

Run at the repository's root: `python3 <this folder>/draw.py`. One file so that every rim, stroke and head has one
measure. The signs are what is drawn; `compose.py` beside it puts them into the bubbles,
and `edge.py` the edge's onto a picture of the game.
"""
import re
from math import cos, radians, sin
from pathlib import Path

UI = Path("art/ui")
# The colors, one meaning each: danger, keep away; an action or a good place; a place of interest; figures and outlines;
# the ground inside a sign, a figure on a colored ground, and the cloud.
RED, BLUE, BROWN, INK, WHITE = "#d2232a", "#1d5fb4", "#7a4712", "#1b1920", "#fbf9f2"
# The widths of lines, in px of the world, so that they are the same in every sign whatever its own units are. A new sign
# takes its lines from here.
RIM = 4.8  # the red rim
OUTLINE = 2.2  # the cloud's outline, and a colored sign's white border
THIN = 3  # an arm, a band, a stem; nothing is thinner, since it is lost when small
LINE = 3.7  # a leg, and every sound stroke
BODY = 4.6  # a trunk, a door's frame, the question mark
ARROW = 5.4  # the shaft of either arrow
# The two arcs of sound round a loudspeaker's mouth: how far out each stands, in px of the world, and how far it reaches to
# either side of straight ahead, in degrees. They are LINE wide, as every sound stroke is.
ARCS, ARC_REACH = (7, 13.7), 37


def write(name, size, box, about, body):
    """`size` is the canvas, twice the size in the world; `box` the drawing's own units; a width in px is one of the world."""
    scale = size[0] / 2 / box[0]
    body = [re.sub(r"([\d.]+)px", lambda width: f"{float(width[1]) / scale:.2f}".rstrip("0").rstrip("."), part) for part in body]
    head = f'width="{size[0]}" height="{size[1]}" viewBox="0 0 {box[0]} {box[1]}" shape-rendering="geometricPrecision"'
    text = f'<!-- {about}\n     Canvas {size[0]}x{size[1]}, laid at half that in the world. -->\n'
    parts = "\n".join(f"  {part}" for part in body)
    (UI / f"{name}.svg").write_text(f'{text}<svg xmlns="http://www.w3.org/2000/svg" {head}>\n{parts}\n</svg>\n')


def stroke(d, width=LINE, color=INK):
    return f'<path d="{d}" fill="none" stroke="{color}" stroke-width="{width}px" stroke-linecap="round" stroke-linejoin="round"/>'


def shape(d, color=INK):
    return f'<path d="{d}" fill="{color}"/>'


def dot(x, y, r, color=INK):
    return f'<circle cx="{x}" cy="{y}" r="{r}" fill="{color}"/>'


def ring(x, y, r, width=THIN):
    return f'<circle cx="{x}" cy="{y}" r="{r}" fill="none" stroke="{INK}" stroke-width="{width}px"/>'


def box(x, y, width, height, r, color=INK):
    return f'<rect x="{x}" y="{y}" width="{width}" height="{height}" rx="{r}" fill="{color}"/>'


def sound(*lines):
    """Straight strokes: somebody or something shouts or barks, a clear source. Arcs say general noise."""
    return [stroke(line, LINE) for line in lines]


def arcs(x, y):
    """The arcs of sound in a triangle, round (x, y)."""
    out = [(r * 60 / 55, r * 60 / 55 * cos(radians(ARC_REACH)), r * 60 / 55 * sin(radians(ARC_REACH))) for r in ARCS]
    return [stroke(f"M{x + a:.2f} {y - b:.2f} A{r:.2f} {r:.2f} 0 0 1 {x + a:.2f} {y + b:.2f}") for r, a, b in out]


def arcs_over(x, y):
    """The same two arcs, open upward, over (x, y). The outer one reaches less far, since the triangle narrows there."""
    out = [(r * 60 / 55, radians(reach)) for r, reach in zip(ARCS, (ARC_REACH, 25), strict=True)]
    return [stroke(f"M{x - r * sin(a):.2f} {y - r * cos(a):.2f} A{r:.2f} {r:.2f} 0 0 1 {x + r * sin(a):.2f} {y - r * cos(a):.2f}") for r, a in out]


def dog(*leash):
    return [shape("M17 34.8 H27 L29.2 27.8 L36.2 32.4 L35 35.6 H31 V41 H17 Z"), stroke("M18.8 36.4 L17.2 33.4", THIN),
            stroke("M18.8 38 V44.8", THIN), stroke("M20.8 39.6 L24 44.8", THIN), stroke("M29.2 38 V44.8", THIN), *leash,
            *sound("M38.6 30.4 L40 29.7", "M38.4 36.6 L42.6 37.9")]


def dog_larger(*leash):
    """Version B: as large as its two strokes let it be, on legs as wide as any leg of the set."""
    return [shape("M16 33 H27 L29.6 25.8 L37.6 30.8 L36.2 34.8 H32.4 V39.6 H16 Z"), stroke("M18.4 35 V31.4", THIN), stroke("M17.9 38 V44.6"),
            stroke("M20.4 38.4 L25 44.6"), stroke("M30.5 38 V44.6"), *leash, *sound("M40.2 32.8 L42 33.3", "M39.4 38.2 L44 40.2")]


def dog_silent(*leash):
    """Version C: as large as the triangle lets it be, without strokes."""
    return [shape("M15.8 34 H28.4 L31.6 24.4 L42 30.6 L40.2 35.6 H36 V40.4 H15.8 Z"), stroke("M18.2 36 V32.4", THIN), stroke("M17.7 39 V44.6"),
            stroke("M19.8 39.2 L25.2 44.6"), stroke("M34.1 39 V44.6"), *leash]


def triangle(name, about, *inner):
    write(name, (110, 99), (60, 54), f"A street sign of a thought bubble, red rim: danger, keep away. {about}", [
        f'<path d="M30 7 L53.8 48 L6.2 48 Z" fill="{RED}" stroke="{RED}" stroke-width="{2 * RIM}px" stroke-linejoin="round"/>',
        shape("M30 7 L53.8 48 L6.2 48 Z", WHITE), *inner])


def square(name, about, *inner):
    write(name, (88, 88), (52, 52), f"A street sign of a thought bubble, blue: good, this is the place. {about}",
          [f'<rect x="1" y="1" width="50" height="50" rx="7" fill="{BLUE}"/>', *inner])


def brown(name, about, *inner):
    """As the US manual of signs has it for a place of interest (MUTCD 2009, 2M.04): white on brown, with a white border."""
    border = f'<rect x="4.9" y="4.9" width="42.2" height="42.2" rx="4" fill="none" stroke="{WHITE}" stroke-width="{OUTLINE}px"/>'
    write(name, (88, 88), (52, 52), f"A street sign of a thought bubble, brown: a place of interest. {about}",
          [box(1, 1, 50, 50, 7, BROWN), border, *inner])


def disc(name, about, *inner, color=BLUE, size=72):
    write(name, (size, size), (42, 42), f"A street sign of a thought bubble. {about}", [dot(21, 21, 20, color), *inner])


STRIPES = ("M12 35.5 H17 L12.6 47 H4.6 Z M20.6 35.5 H24.6 L23.4 47 H16 Z "
           "M27.4 35.5 H31.4 L36 47 H28.6 Z M35 35.5 H40 L47.4 47 H39.4 Z")
# The noise of the crash: three strokes over its middle.
OVER = sound("M30 26 L30 19.8", "M24.8 28.8 L23 26", "M35.2 28.8 L37 26")
CAR = ("M0 10 V6.2 Q0 4.8 1.4 4.6 L3 4.2 L5.4 0.9 Q6 0 7.2 0 H11 Q12.2 0 12.8 0.9 L14.8 4.4 L16 5 "
       "Q17 5.4 17 6.4 V10 Z")


def car(place):
    return f'<g transform="{place}">{shape(CAR)}{dot(4.2, 10.2, 2.7)}{dot(12.8, 10.2, 2.7)}</g>'


def clouds():
    """The bubble's two clouds: round one sign, and round two beside each other."""
    for name, half, about in (("one", 28, "one sign"), ("pair", 48, "two signs, the thing's and the arrow's")):
        a, b, r = half - 5, 21, 8.6
        across, up = round(2 * a / 15), 3
        ring = [(-a + 2 * a * i / across, -b) for i in range(across)] + [(a, -b + 2 * b * i / up) for i in range(up)]
        ring += [(-x, -y) for x, y in ring]
        lobes = [(x, y, r + (1 if i % 2 else -0.4)) for i, (x, y) in enumerate(ring)]
        dots = [(3.5, b + r + 5.8, 3.4), (0, b + r + 12, 1.9)]
        w, h = 2 * (half + 9), 80
        body = []
        for edge, color in ((OUTLINE, INK), (0, WHITE)):
            body.append(f'<rect x="{-a - edge}" y="{-b - edge}" width="{2 * (a + edge)}" height="{2 * (b + edge)}" fill="{color}"/>')
            body += [dot(round(x, 1), round(y, 1), round(q + edge, 1), color) for x, y, q in lobes]
            body += [dot(x, round(y, 1), round(q + edge, 1), color) for x, y, q in dots]
        body = [f'<g transform="translate({w / 2} 33.5)">', *body, "</g>"]
        write(f"thought_cloud_{name}", (2 * w, 2 * h), (w, h),
              f"The thought bubble's cloud round {about}: paper-white in the near-black outline, on two trailing dots.\n"
              f"     The signs' middle is ({w // 2}, 33.5), the lower dot's foot ({w // 2}, {h}).", body)


def edge():
    """What stands at the screen's edge, on the street itself and in no cloud: so each piece has an edge of its own round it."""
    around = f'stroke-width="{2 * (RIM + OUTLINE):.1f}px" stroke-linejoin="round"'
    write("edge_sign", (121, 110), (66, 60), "The sign at the screen's edge, red rim: something is coming. After the symbol of the German sign 101.", [
        '<g transform="translate(3 3)">', f'<path d="M30 7 L53.8 48 L6.2 48 Z" fill="{WHITE}" stroke="{WHITE}" {around}/>',
        f'<path d="M30 7 L53.8 48 L6.2 48 Z" fill="{RED}" stroke="{RED}" stroke-width="{2 * RIM}px" stroke-linejoin="round"/>',
        shape("M30 7 L53.8 48 L6.2 48 Z", WHITE),
        shape("M25.9 19.9 A4.1 4.1 0 0 1 34.1 19.9 L32.5 34.6 A2.5 2.5 0 0 1 27.5 34.6 Z"), dot(30, 42.2, 3.7), "</g>"])
    head = "M5 4.4 L18.2 14 L5 23.6 Z"
    write("edge_pointer", (44, 56), (22, 28), "The pointer beside the sign at the screen's edge: it comes from there. The head of the blue arrow, in red.\n     Drawn pointing right, laid at any turn round the sign.", [
        f'<path d="{head}" fill="{WHITE}" stroke="{WHITE}" stroke-width="{2 * OUTLINE + 2}px" stroke-linejoin="round"/>',
        f'<path d="{head}" fill="{RED}" stroke="{RED}" stroke-width="2px" stroke-linejoin="round"/>'])
    for name, w, h, holds in (("edge_plate_meters", 34, 16, "how far off it is, in letters"), ("edge_plate_picture", 48, 36, "the picture of what is coming")):
        write(name, (2 * w + 4, 2 * h + 4), (w + 2, h + 2), f"A plate beside the sign at the screen's edge, as real signs have one: it holds {holds}.", [
            box(1, 1, w, h, 5.9), box(1 + OUTLINE, 1 + OUTLINE, round(w - 2 * OUTLINE, 1), round(h - 2 * OUTLINE, 1), 3.7, WHITE)])


def tutorial():
    pram = [dot(12.5, 8.6, 3.9), stroke("M12 16.4 L11.6 22", BODY), stroke("M11.2 22.4 L7.6 30.6"), stroke("M12.4 22.4 L16 30.6"),
            stroke("M13.4 16 L21.6 18.4", THIN), shape("M23 19 H43 Q42.4 27.6 34.6 27.6 H30.6 Q23.6 27.6 23 19 Z M34.6 17 V8 Q42.6 8.6 43 17 Z"),
            dot(28.4, 30.4, 2.7), dot(38.4, 30.4, 2.7)]
    square("thought_crossing", "The crosswalk: she pushes the stroller over four stripes that narrow away from the viewer.",
           *[part.replace(INK, WHITE) for part in pram], shape(STRIPES, WHITE))
    triangle("thought_shouting", "A person who shouts: head, shoulders and two sound strokes.",
             dot(25, 30.4, 5.4), shape("M12.8 46.6 C13.4 40.8 18.6 38.6 25 38.6 C31.4 38.6 35.6 40.8 36.2 46.6 Z"),
             *sound("M34.2 27.2 L37.6 25", "M35 34.6 L41.6 36.2"))
    triangle("thought_dog", "A dog on its leash that barks, two sound strokes before it: it stands, from the side, after the symbol\n     of the US sign RS-017.",
             *dog(stroke("M26.4 35.4 L24.4 21.6", THIN)))
    triangle("thought_dog_loose", "A loose dog that barks: the dog of thought_dog.svg without the leash.", *dog())
    for name, drawn, leash, about in (("b", dog_larger, "M26.6 34 L25 20.6", "larger, with its strokes"), ("c", dog_silent, "M28 35 L25.8 19.6", "larger still, with no strokes")):
        triangle(f"thought_dog_{name}", f"A dog on its leash that barks, a version to choose from: {about}.", *drawn(stroke(leash, THIN)))
        triangle(f"thought_dog_loose_{name}", f"A loose dog that barks, a version to choose from: {about}.", *drawn())
    triangle("thought_crash", "A crash that honks: two cars nose to nose, three sound strokes over them.",
             car("translate(12.6 33.2)"), car("translate(47.4 33.2) scale(-1 1)"),
             *OVER)
    square("thought_park", "The park: a tree on its ground.", shape(
        "M26 5.5 C33 5.5 36.4 10 36 14 C41.4 15.4 43 20 42 24 C41 29.6 36 32 31 31.4 H29.6 V41 H45 V46 H7 V41 H22.4 V31.4 H21 "
        "C16 32 11 29.6 10 24 C9 20 10.6 15.4 16 14 C15.6 10 19 5.5 26 5.5 Z", WHITE))
    square("thought_home", "Home: a house with its door.", shape("M26 6 L47 25 H41 V45 H31 V32 H21 V45 H11 V25 H5 Z", WHITE))
    shaft = ARROW / 2 * 42 / 36
    disc("thought_go", "Blue: go this way. Drawn pointing right, laid in quarter turns.",
         shape(f"M5 {21 - shaft} H20 V8.4 L37.4 21 L20 33.6 V{21 + shaft} H5 Z", WHITE))
    disc("thought_turn", "Blue: turn round, this is the way back. Drawn with its head pointing left, laid in quarter turns.",
         stroke("M20 11.6 H25.4 A7.7 7.7 0 0 1 25.4 27 H18", ARROW, WHITE), shape("M5.6 27 L18.6 17.4 V36.6 Z", WHITE))
    disc("thought_shut", "Red: no entry, this street is shut.",
         f'<rect x="7" y="16" width="28" height="10" rx="1.2" fill="{WHITE}"/>', color=RED, size=88)


def later_days():
    triangle("thought_people", "People who are loud: a head with thick ear defenders on.",
             dot(30, 38.4, 5.4), box(17.2, 33, 6, 12, 2.8), box(36.8, 33, 6, 12, 2.8),
             stroke("M20.2 34.4 A9.8 9.8 0 0 1 39.8 34.4", THIN))
    triangle("thought_people_b", "People who are loud, a version to choose from: the head fills the space between the ear defenders.",
             shape("M23.2 34.6 A6.8 6.8 0 0 1 36.8 34.6 C36.8 41 33.6 45.6 30 45.6 C26.4 45.6 23.2 41 23.2 34.6 Z"),
             box(15.8, 33.4, 6, 12, 2.8), box(38.2, 33.4, 6, 12, 2.8), stroke("M18.8 34.4 A11.2 11.2 0 0 1 41.2 34.4", THIN))
    triangle("thought_kids", "Children who are loud: a big one and a small one run, after the symbol of the German sign 136-20.",
             dot(26, 22.8, 3.6), stroke("M25.2 29.8 L24.6 34.8", BODY), stroke("M26 29.2 L31.4 32", THIN), stroke("M24 29.2 L19.4 30.6 L17.8 33.8", THIN),
             stroke("M23.8 36 L20.4 40.8 L15.6 42.8"), stroke("M25.6 36 L27.4 44.6"),
             dot(38.4, 31.2, 3.1), stroke("M38.2 37.2 L37.8 39.8", LINE), stroke("M39 37 L42.4 40", THIN), stroke("M37.4 36.8 L34 37.8", THIN),
             stroke("M37 41.2 L34.6 43.8 L32.2 44.2", THIN), stroke("M38.8 41.2 L39.4 45", THIN))
    triangle("thought_bicycle", "A bicycle on the sidewalk: nobody on it, after the symbol of the German sign 138-10. The wheels are left empty\n     and the frame has no upper tube, so that it stays open when small.",
             ring(19.8, 39.8, 5.4), ring(40.2, 39.8, 5.4), stroke("M21.4 33.8 L24.2 24.8 H28.6", THIN), stroke("M23 30 L30 39.6 L36.2 25.4", THIN),
             stroke("M33.2 25 H37.6", THIN))
    triangle("thought_van", "A van that is loud: from the side, two arcs of sound over its roof. After the German symbols of vehicles: a body in one piece,\n     its window cut out, and the wheels set off from it.",
             shape("M15.4 43.2 V36.4 Q15.4 34.6 17.2 34.6 H37.4 Q38.6 34.6 39.2 35.6 L41.4 39 L43.4 39.6 Q44.8 40 44.8 41.2 V43.2 Z"),
             shape("M33.8 36.9 H37.2 L39 39.2 H33.8 Z", WHITE), *[dot(x, 43.4, r, color) for x in (21.2, 38) for r, color in ((4.2, WHITE), (3.4, INK))],
             *arcs_over(30, 36.6))
    triangle("thought_loud", "A machine that is loud: a loudspeaker and two arcs of sound.",
             shape("M15.8 32.8 H19.6 L25.4 26.2 V45 L19.6 38.4 H15.8 Z"), *arcs(24.2, 35.6))
    triangle("thought_music", "Music that is loud: two notes on one beam.",
             shape("M23 23 L36.6 19.6 V26 L23 29.4 Z"), stroke("M24.6 26 V42", THIN), stroke("M35 23 V39", THIN),
             '<ellipse cx="21.2" cy="42.6" rx="5.2" ry="4" transform="rotate(-18 21.2 42.6)" fill="' + INK + '"/>',
             '<ellipse cx="31.6" cy="39.6" rx="5.2" ry="4" transform="rotate(-18 31.6 39.6)" fill="' + INK + '"/>')
    triangle("thought_birds", "Birds that fly up: one of them, wings raised.",
             shape("M12.4 42.6 L21.6 37.6 L19.6 26.2 Q28 28.2 31 35.2 L36 23.6 Q41.6 29.2 38.6 36.6 Q40.4 34.4 42.6 35.2 L45.6 37.8 L42 38.8 Q38.6 45.8 30 45.6 Q22.6 45.2 19.6 42.6 Z"))
    brown("thought_chalk_mark", "The chalk mark: the paper boat it is drawn as.",
          shape("M9.4 30.4 H19.6 L26 12 L32.4 30.4 H42.6 L36.4 41 H15.6 Z", WHITE))
    disc("thought_look", "Blue: what is this, go and look.",
         stroke("M14.6 15.4 C14.6 10.6 17.4 8.6 21 8.6 C25 8.6 27.6 11.2 27.6 14.8 C27.6 19.6 21 20 21 25", BODY, WHITE), dot(21, 33, 3.2, WHITE))
    square("thought_door", "A door she may walk through: one who walks, in an open doorway, after the German symbol of a walker.",
           stroke("M9 44.6 V8.6 H43 V44.6", BODY, WHITE), dot(26, 17.4, 3.9, WHITE), stroke("M26 25 V30.4", BODY, WHITE),
           stroke("M25.4 31 L20.4 42", LINE, WHITE), stroke("M26.6 31 L31.6 42", LINE, WHITE),
           stroke("M24.4 24.4 L20.2 31", THIN, WHITE), stroke("M27.6 24.4 L31.6 29.6", THIN, WHITE))


if __name__ == "__main__":
    clouds()
    tutorial()
    later_days()
    edge()
