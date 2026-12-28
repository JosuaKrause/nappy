"""Writes the street signs of the thought bubbles, art/ui/thought_*.svg, and the two clouds they stand in.

Run at the repository's root: `python3 <this folder>/draw.py`. One file so that every rim, stroke and head has one
measure. The signs are what is drawn; `compose.py` beside it puts them into the bubbles.
"""
from pathlib import Path

UI = Path("art/ui")
RED, BLUE, BROWN, INK, WHITE = "#d2232a", "#1d5fb4", "#7a4712", "#1b1920", "#fbf9f2"


def write(name, size, box, about, body):
    """`size` is the canvas, twice the size in the world; `box` the drawing's own units."""
    head = f'width="{size[0]}" height="{size[1]}" viewBox="0 0 {box[0]} {box[1]}" shape-rendering="geometricPrecision"'
    text = f'<!-- {about}\n     Canvas {size[0]}x{size[1]}, laid at half that in the world. -->\n'
    parts = "\n".join(f"  {part}" for part in body)
    (UI / f"{name}.svg").write_text(f'{text}<svg xmlns="http://www.w3.org/2000/svg" {head}>\n{parts}\n</svg>\n')


def stroke(d, width=4.2, color=INK):
    return f'<path d="{d}" fill="none" stroke="{color}" stroke-width="{width}" stroke-linecap="round" stroke-linejoin="round"/>'


def shape(d, color=INK):
    return f'<path d="{d}" fill="{color}"/>'


def dot(x, y, r, color=INK):
    return f'<circle cx="{x}" cy="{y}" r="{r}" fill="{color}"/>'


def ring(x, y, r, width):
    return f'<circle cx="{x}" cy="{y}" r="{r}" fill="none" stroke="{INK}" stroke-width="{width}"/>'


def box(x, y, width, height, r, color=INK):
    return f'<rect x="{x}" y="{y}" width="{width}" height="{height}" rx="{r}" fill="{color}"/>'


def sound(*lines, width=3.3):
    return [stroke(line, width) for line in lines]


def triangle(name, about, *inner):
    write(name, (110, 99), (60, 54), f"A street sign of a thought bubble, red rim: danger, keep away. {about}", [
        f'<path d="M30 5.5 L55 48.5 L5 48.5 Z" fill="{RED}" stroke="{RED}" stroke-width="9" stroke-linejoin="round"/>',
        shape("M30 7 L53.8 48 L6.2 48 Z", WHITE), *inner])


def square(name, about, *inner):
    write(name, (88, 88), (52, 52), f"A street sign of a thought bubble, blue: good, this is the place. {about}",
          [f'<rect x="1" y="1" width="50" height="50" rx="7" fill="{BLUE}"/>', *inner])


def brown(name, about, *inner):
    """As the US manual of signs has it for a place of interest (MUTCD 2009, 2M.04): white on brown, with a white border."""
    border = f'<rect x="4.6" y="4.6" width="42.8" height="42.8" rx="4" fill="none" stroke="{WHITE}" stroke-width="2.2"/>'
    write(name, (88, 88), (52, 52), f"A street sign of a thought bubble, brown: a place of interest. {about}",
          [box(1, 1, 50, 50, 7, BROWN), border, *inner])


def disc(name, about, *inner, color=BLUE, size=72):
    write(name, (size, size), (42, 42), f"A street sign of a thought bubble. {about}", [dot(21, 21, 20, color), *inner])


STRIPES = ("M12.4 35.5 H17.4 L12.6 47 H4.6 Z M21 35.5 H25 L24 47 H16.6 Z "
           "M28.6 35.5 H32.6 L37 47 H29.4 Z M36 35.5 H41 L48.6 47 H40.6 Z")
# The noise of the crash: three strokes over its middle.
OVER = sound("M30 24.8 L30 18.6", "M24.4 27.2 L22 23.8", "M35.6 27.2 L38 23.8")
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
        for edge, color in ((2.2, INK), (0, WHITE)):
            body.append(f'<rect x="{-a - edge}" y="{-b - edge}" width="{2 * (a + edge)}" height="{2 * (b + edge)}" fill="{color}"/>')
            body += [dot(round(x, 1), round(y, 1), round(q + edge, 1), color) for x, y, q in lobes]
            body += [dot(x, round(y, 1), round(q + edge * 0.8, 1), color) for x, y, q in dots]
        body = [f'<g transform="translate({w / 2} 33.5)">', *body, "</g>"]
        write(f"thought_cloud_{name}", (2 * w, 2 * h), (w, h),
              f"The thought bubble's cloud round {about}: paper-white in the near-black outline, on two trailing dots.\n"
              f"     The signs' middle is ({w // 2}, 33.5), the lower dot's foot ({w // 2}, {h}).", body)


def tutorial():
    pram = [dot(12.5, 8.6, 3.9), stroke("M12 16.4 L11.6 22", 5.6), stroke("M11.2 22.4 L7.6 30.6", 4), stroke("M12.4 22.4 L16 30.6", 4),
            stroke("M13.4 16 L21.6 18.4", 3.4), shape("M23 19 H43 Q42.4 27.6 34.6 27.6 H30.6 Q23.6 27.6 23 19 Z M34.6 17 V8 Q42.6 8.6 43 17 Z"),
            dot(28.4, 30.4, 2.7), dot(38.4, 30.4, 2.7)]
    square("thought_crossing", "The crosswalk: she pushes the stroller over four stripes that narrow away from the viewer.",
           *[part.replace(INK, WHITE) for part in pram], shape(STRIPES, WHITE))
    triangle("thought_shouting", "A person who shouts: head, shoulders and two sound strokes.",
             dot(25, 30.4, 5.4), shape("M12.8 46.6 C13.4 40.8 18.6 38.6 25 38.6 C31.4 38.6 35.6 40.8 36.2 46.6 Z"),
             *sound("M34.2 27.2 L37.6 25", "M35 34.6 L41.6 36.2", width=4))
    triangle("thought_dog", "A dog that barks: it sits, from the side, with two sound strokes.",
             shape("M15.4 46.6 C14 40.6 17 37.8 20.4 36 C22.8 34.4 23.4 31.4 23.8 28.8 L24.8 23.8 L28.6 26.8 L34.6 29 V33 L30 34.2 L30.2 46.6 Z"),
             stroke("M15 44.8 L13.2 41.4", 3), *sound("M38.6 29.6 L41 28.6", "M36.8 37 L42 39.6", width=4))
    triangle("thought_crash", "A crash that honks: two cars nose to nose, three sound strokes over them.",
             car("translate(12.6 31.8)"), car("translate(47.4 31.8) scale(-1 1)"),
             *OVER)
    square("thought_park", "The park: a tree on its ground.", shape(
        "M26 5.5 C33 5.5 36.4 10 36 14 C41.4 15.4 43 20 42 24 C41 29.6 36 32 31 31.4 H29.6 V41 H45 V46 H7 V41 H22.4 V31.4 H21 "
        "C16 32 11 29.6 10 24 C9 20 10.6 15.4 16 14 C15.6 10 19 5.5 26 5.5 Z", WHITE))
    square("thought_home", "Home: a house with its door.", shape("M26 6 L47 25 H41 V45 H31 V32 H21 V45 H11 V25 H5 Z", WHITE))
    disc("thought_go", "Blue: go this way. Drawn pointing right, laid in quarter turns.",
         shape("M5 17.4 H20 V8.4 L37.4 21 L20 33.6 V24.6 H5 Z", WHITE))
    disc("thought_turn", "Blue: turn round, this is the way back. Drawn with its head pointing left, laid in quarter turns.",
         stroke("M20 11.6 H25.4 A7.7 7.7 0 0 1 25.4 27 H18", 5.4, WHITE), shape("M5.6 27 L18.6 17.4 V36.6 Z", WHITE))
    disc("thought_shut", "Red: no entry, this street is shut.",
         f'<rect x="7" y="16" width="28" height="10" rx="1.2" fill="{WHITE}"/>', color=RED, size=88)


def later_days():
    triangle("thought_people", "People who are loud: a head with thick ear defenders on.",
             dot(30, 38.4, 5.4), box(17.2, 33, 6, 12, 2.8), box(36.8, 33, 6, 12, 2.8),
             stroke("M20.2 34.4 A9.8 9.8 0 0 1 39.8 34.4", 3.3))
    triangle("thought_kids", "Children who are loud: a big one and a small one run, after the symbol of the German sign 136-20.",
             dot(25.4, 23, 3.6), stroke("M25 30.2 L24.4 35.4", 5), stroke("M26 29.6 L31.6 32.8", 3), stroke("M23.8 29.6 L18.8 31 L17 34.4", 3),
             stroke("M23.6 36.6 L20.2 41.4 L14.8 43.4", 3.6), stroke("M25.4 36.6 L27.4 45.8", 3.6),
             dot(38.4, 31.4, 3.1), stroke("M38.2 37.6 L37.8 40.4", 4.4), stroke("M39 37.2 L43.4 40.6", 2.8), stroke("M37.4 37 L33.6 38.2", 2.8),
             stroke("M37 41.8 L34.6 44.6 L31.8 45", 3), stroke("M38.8 41.8 L39.4 46", 3))
    triangle("thought_bicycle", "A bicycle on the sidewalk: nobody on it, after the symbol of the German sign 138-10. The wheels are left empty.",
             ring(19.4, 40, 5.9, 3), ring(40.6, 40, 5.9, 3), stroke("M21.4 33.6 L23.8 26 H28", 2.8), stroke("M23 29.4 H35.6 L30.2 40 Z", 2.4),
             stroke("M35.6 29.4 L36.6 26 M33.8 25.8 H39", 2.8))
    triangle("thought_van", "A van that is loud: from the side, two sound strokes before it.",
             shape("M12.6 42.6 L16.6 31.8 Q17 30.6 18.4 30.6 H27.6 Q29 30.6 29.8 31.8 L32.2 35.8 L35.6 37 Q37 37.6 37 39 V42.6 Z"),
             shape("M25.2 33 H27.6 L29.6 36.4 H25.2 Z", WHITE), dot(18.6, 43.2, 3.6), dot(31.4, 43.2, 3.6),
             *sound("M38.6 32 L40.6 30.8", "M41 38.4 L46 39.8", width=4))
    triangle("thought_loud", "A machine that is loud: a loudspeaker and two sound strokes.",
             shape("M14 33 H20 L30 23.6 V47 L20 40.4 H14 Z"),
             *sound("M34.6 30.4 L37.8 28.4", "M34.8 38 L42 39.8", width=4))
    triangle("thought_music", "Music that is loud: two notes on one beam.",
             shape("M24.4 22 L38 18.6 V25 L24.4 28.4 Z"), stroke("M26 25 V41", 3.4), stroke("M36.4 22 V38", 3.4),
             '<ellipse cx="22.6" cy="41.6" rx="5.2" ry="4" transform="rotate(-18 22.6 41.6)" fill="' + INK + '"/>',
             '<ellipse cx="33" cy="38.6" rx="5.2" ry="4" transform="rotate(-18 33 38.6)" fill="' + INK + '"/>')
    triangle("thought_birds", "Birds that fly up: one of them, wings raised.",
             shape("M12.4 41.4 L21.6 36.4 L19.6 25 Q28 27 31 34 L36 22.4 Q41.6 28 38.6 35.4 Q40.4 33.2 42.6 34 L45.6 36.6 L42 37.6 Q38.6 44.6 30 44.4 Q22.6 44 19.6 41.4 Z"))
    brown("thought_chalk_mark", "The chalk mark: the paper boat it is drawn as.",
          shape("M9.4 30.4 H19.6 L26 12 L32.4 30.4 H42.6 L36.4 41 H15.6 Z", WHITE))
    disc("thought_look", "Blue: what is this, go and look.",
         stroke("M14.6 15.4 C14.6 10.6 17.4 8.6 21 8.6 C25 8.6 27.6 11.2 27.6 14.8 C27.6 19.6 21 20 21 25", 5.2, WHITE), dot(21, 33, 3.2, WHITE))
    square("thought_door", "A door she may walk through: one who walks, in an open doorway.",
           stroke("M9 45 V8.6 H43 V45", 5, WHITE), dot(27.2, 18.4, 3.5, WHITE), stroke("M26.6 25.2 L26 30.4", 5, WHITE),
           stroke("M26 30.6 L22.4 40.4", 4, WHITE), stroke("M26.6 30.6 L30.6 40.4", 4, WHITE),
           stroke("M25 25 L20.8 28.8", 3.2, WHITE), stroke("M28 25.4 L32 29.4", 3.2, WHITE))


if __name__ == "__main__":
    clouds()
    tutorial()
    later_days()
