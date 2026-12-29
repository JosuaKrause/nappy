"""Writes the street signs of the thought bubbles, art/ui/thought_*.svg, the two clouds they stand in, and the sign at the
screen's edge for what is coming, art/ui/edge_*.svg.

Run at the repository's root: `python3 <this folder>/draw.py`. One file so that every rim, stroke and head has one
measure. A symbol that an official sign has is that sign's own outline, out of `symbols.py`, which `take_over.py` writes; the
README says sign by sign which, and what was changed. The signs are what is drawn; `compose.py` beside it puts them into the
bubbles, and `edge.py` the edge's onto a picture of the game.
"""
import re
from math import cos, hypot, radians, sin
from pathlib import Path

from symbols import SYMBOLS

UI = Path("art/ui")
# The colors, one meaning each: danger, keep away; an action or a good place; a place of interest; figures and outlines;
# the ground inside a sign, a figure on a colored ground, and the cloud.
RED, BLUE, BROWN, INK, WHITE = "#d2232a", "#1d5fb4", "#7a4712", "#1b1920", "#fbf9f2"
# At the screen's edge alone: the yellow of a US warning sign, and the two colors the game's badge has today, for what costs
# her and for what ends the day.
YELLOW, COSTS, ENDS = "#fcd116", "#e8b64a", "#8f2f38"
# The widths of lines, in px of the world, so that they are the same in every sign whatever its own units are. A new sign
# takes its lines from here.
RIM = 4.8  # the red rim
OUTLINE = 2.2  # the cloud's outline, and a colored sign's white border
LINE = 3.7  # a line that carries the sign: the strokes of the man who shouts and of the crash, a door's frame
FINE = 2  # a detail inside a sign: a leash, a bark, an arc of sound, a stem; a thinner line grays when small (`measure.py`)
EDGE = 1.2  # at the screen's edge: the dark line round what stands on the street
BLACK = 3  # and the black line inside the edge of the solid yellow sign
# The two arcs of sound round a loudspeaker's mouth: how far out each stands, in px of the world, and how far it reaches to
# either side of straight ahead, in degrees. They are FINE.
ARCS, ARC_REACH = (7.5, 13.5), 37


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


def box(x, y, width, height, r, color=INK):
    return f'<rect x="{x}" y="{y}" width="{width}" height="{height}" rx="{r}" fill="{color}"/>'


def sound(*lines, width=LINE):
    """Straight strokes: somebody or something shouts or barks, a clear source. Arcs say general noise."""
    return [stroke(line, width) for line in lines]


def arcs(x, y):
    """The arcs of sound in a triangle, round (x, y)."""
    out = [(r * 60 / 55, r * 60 / 55 * cos(radians(ARC_REACH)), r * 60 / 55 * sin(radians(ARC_REACH))) for r in ARCS]
    return [stroke(f"M{x + a:.2f} {y - b:.2f} A{r:.2f} {r:.2f} 0 0 1 {x + a:.2f} {y + b:.2f}", FINE) for r, a, b in out]


def arcs_over(x, y):
    """Two arcs, open upward, over (x, y). They stand nearer to each other and the outer one reaches less far, since the
    triangle narrows there."""
    out = [(r * 60 / 55, radians(reach)) for r, reach in zip((7, 12.5), (42, 27), strict=True)]
    return [stroke(f"M{x - r * sin(a):.2f} {y - r * cos(a):.2f} A{r:.2f} {r:.2f} 0 0 1 {x + r * sin(a):.2f} {y - r * cos(a):.2f}", FINE) for r, a in out]


def outline(name, k, x, y, color=INK, flip=False, turn=False, grow=0.0, shapes=None, more=()):
    """An official sign's own outline (`symbols.py`), `k` times as large, its corner at (x, y). `flip` mirrors it, `turn` lays
    it over, up to the left and left up; `grow` widens every line of it by so many px of the world; `shapes` picks some,
    and `more` are paths of our own in the outline's units."""
    _, width, height, paths = SYMBOLS[name]

    def put(a, b):
        if turn:
            a, b, wide = height - b, width - a, height
        else:
            wide = width
        return f"{x + (wide - a if flip else a) * k:.2f} {y + b * k:.2f}"

    out = []
    for i, path in enumerate([*paths, *more]):
        if shapes is None or i in shapes or i >= len(paths):
            d = re.sub(r"(-?[\d.]+(?:e-\d+)?) (-?[\d.]+(?:e-\d+)?)", lambda at: put(float(at[1]), float(at[2])), path)
            line = f' stroke="{color}" stroke-width="{grow}px" stroke-linejoin="round"' if grow else ""
            out.append(f'<path d="{d}" fill="{color}" fill-rule="evenodd"{line}/>')
    return out


def seat(name, more=(), side=1.5, foot=1.5, flip=False, shapes=None):
    """How large the outline can stand in the triangle, and where: (k, x, y). It keeps `side` and `foot` px of the world from
    the red. `more` are further points it brings, in its own units, each with px of the world round it."""
    _, width, _, paths = SYMBOLS[name]
    points = [(float(a), float(b), 0.0) for i, path in enumerate(paths) if shapes is None or i in shapes
              for a, b in re.findall(r"(-?[\d.]+(?:e-\d+)?) (-?[\d.]+(?:e-\d+)?)", path)]
    points = [(width - a if flip else a, b, c) for a, b, c in points] + list(more)
    slant = hypot(41, 23.8)
    # Each side of the white triangle: which way is out, and how far out it lies.
    sides = [((41 / slant, -23.8 / slant), (53.8 * 41 - 48 * 23.8) / slant, side), ((-41 / slant, -23.8 / slant), (-6.2 * 41 - 48 * 23.8) / slant, side), ((0, 1), 48, foot)]
    weights = (slant, slant, 2 * 23.8)
    k = 1.0
    for _ in range(30):
        far = [max(a * n[0] + b * n[1] + c * 60 / 55 / k for a, b, c in points) for n, _, _ in sides]
        k = sum(w * (reach - room * 60 / 55) for w, (_, reach, room) in zip(weights, sides, strict=True)) / sum(w * f for w, f in zip(weights, far, strict=True))
    y = 48 - foot * 60 / 55 - k * far[2]
    right, left = (reach - room * 60 / 55 - k * f - n[1] * y for f, (n, reach, room) in zip(far[:2], sides[:2], strict=True))
    return k, (right / sides[0][0][0] + left / sides[1][0][0]) / 2, y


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
    """What stands at the screen's edge, on the street itself and in no cloud: so each piece has an edge of its own round it.
    Two versions of the yellow sign, the pointer and the plate of the meters in the two colors the game's badge has today, and
    what is coming, on a plate beside the sign and, white, for the badge's dark round."""
    inside, size, box_ = "M30 7 L53.8 48 L6.2 48 Z", (121, 110), (66, 60)
    mark = outline("exclamation mark", *seat("exclamation mark"))
    # The triangle whose line's outer edge lies as far out as a red rim's.
    out = RIM / 2 * 60 / 55
    middle = f"M30 {7 - 2 * out:.2f} L{53.8 + out * 3**0.5:.2f} {48 + out:.2f} L{6.2 - out * 3**0.5:.2f} {48 + out:.2f} Z"
    around = [stroke(middle, RIM + 2 * EDGE), *outline("exclamation mark", *seat("exclamation mark"), grow=2 * EDGE)]
    write("edge_sign_lines", size, box_, "The sign at the screen's edge, in lines alone: something is coming. The mark is the German sign 101's.",
          ['<g transform="translate(3 3)">', *around, stroke(middle, RIM, YELLOW), *[part.replace(INK, YELLOW) for part in mark], "</g>"])
    write("edge_sign_solid", size, box_, "The sign at the screen's edge, solid yellow: something is coming. The mark is the German sign 101's.",
          ['<g transform="translate(3 3)">', *[f'<path d="{inside}" fill="{color}" stroke="{color}" stroke-width="{2 * width:.1f}px" stroke-linejoin="round"/>'
                                               for color, width in ((YELLOW, RIM + OUTLINE), (INK, RIM), (YELLOW, RIM - BLACK))], *mark, "</g>"])
    head = "M5 4.4 L18.2 14 L5 23.6 Z"
    for name, color, about in (("costs", COSTS, "costs her"), ("ends", ENDS, "ends the day")):
        write(f"edge_pointer_{name}", (44, 56), (22, 28), f"The pointer beside the sign at the screen's edge, for what {about}: it comes from there.\n     Drawn pointing right, laid at any turn round the sign.", [
            f'<path d="{head}" fill="{INK}" stroke="{INK}" stroke-width="{2 * EDGE + 2}px" stroke-linejoin="round"/>',
            f'<path d="{head}" fill="{color}" stroke="{color}" stroke-width="2px" stroke-linejoin="round"/>'])
        write(f"edge_meters_{name}", (72, 36), (36, 18), f"The plate under the sign at the screen's edge, for what {about}: it holds how far off it is, in letters.",
              [box(1, 1, 34, 16, 5.9), box(1 + EDGE, 1 + EDGE, 34 - 2 * EDGE, 16 - 2 * EDGE, 5, color)])
    for name, symbol, w, h, about in (("fire_truck", "fire truck", 62, 30, "a fire truck, after the US sign W11-8"), ("robber", "runner", 36, 38, "a robber, who runs, after the sign ISO 7010 E002")):
        _, wide, high, _ = SYMBOLS[symbol]
        faces_right = symbol == "runner"
        k = min((w - 8) / wide, (h - 8) / high)
        write(f"edge_plate_{name}", (2 * w + 4, 2 * h + 4), (w + 2, h + 2), f"What is coming, on a plate beside the sign at the screen's edge: {about}. It faces left.", [
            box(1, 1, w, h, 5.9), box(1 + OUTLINE, 1 + OUTLINE, round(w - 2 * OUTLINE, 1), round(h - 2 * OUTLINE, 1), 3.7, WHITE),
            *outline(symbol, k, 1 + (w - wide * k) / 2, 1 + (h - high * k) / 2, flip=faces_right)])
        # The badge fits what it shows into a square of 17 px of the world, and lies on dark ground.
        k = 17 / max(wide, high)
        write(f"edge_{name}", (38, 38), (19, 19), f"What is coming, for the dark round of today's badge: {about}. It faces left.",
              outline(symbol, k, (19 - wide * k) / 2, (19 - high * k) / 2, WHITE, flip=faces_right))


def tutorial():
    crossing()
    triangle("thought_shouting", "A person who shouts: head, shoulders and two sound strokes.",
             dot(25, 30.4, 5.4), shape("M12.8 46.6 C13.4 40.8 18.6 38.6 25 38.6 C31.4 38.6 35.6 40.8 36.2 46.6 Z"),
             *sound("M34.2 27.2 L37.6 25", "M35 34.6 L41.6 36.2"))
    dogs()
    k, x, y = seat("crash", side=0.9)
    # The first six shapes are the cars, the rest their windows.
    triangle("thought_crash", "A crash that honks: two cars run into each other, after the German plate 1006-31, and three sound strokes over them.",
             *outline("crash", k, x, y, shapes=range(6), grow=0.5), *outline("crash", k, x, y, WHITE, shapes=range(6, 10), grow=0.2),
             *sound("M30 32.4 L30 25", "M24.4 33.4 L20.9 28.6", "M35.6 33.4 L39.1 28.6"))
    # On the plate a truck covers the lower left of the tree's crown: closed with the crown's lower right, mirrored.
    crown = "M 0.36 42.96 C 3 50 13 51 19.7 48.77 C 17.4 55.71 19.9 59.91 27.44 60.18 C 29.06 66.32 33 67 37 66 L 45 43 Z"
    square("thought_park", "The park: a tree on its ground, after the German plate 1006-39.",
           *outline("tree", 0.38, 26 - 0.38 * 37, 5.4, WHITE, more=[crown]), box(7, 43.2, 38, round(FINE / 44 * 52, 2), 0, WHITE))
    square("thought_home", "Home: a house with its door, after the US sign RS-015 without its flag.", *outline("house", 0.42, 5, 27 - 0.21 * SYMBOLS["house"][2], WHITE))
    k = 0.32
    disc("thought_go", "Blue: go this way, after the German sign 211. Drawn pointing right, laid in quarter turns.",
         *outline("arrow", k, 21 - 50 * k, 21 - SYMBOLS["arrow"][2] * k / 2, WHITE))
    k = 0.25
    disc("thought_turn", "Blue: turn round, this is the way back, after the US sign R3-4. Drawn with its head pointing left, laid in quarter turns.",
         *outline("turn", k, 21 - 50 * k, 21 - SYMBOLS["turn"][1] * k / 2, WHITE, turn=True))
    # The bar as the file has it: 520 of the red round's 580 across, and 90 high.
    disc("thought_shut", "Red: no entry, this street is shut, after the German sign 267.", box(3.07, 17.9, 35.86, 6.2, 0, WHITE), color=RED, size=88)


def crossing():
    """She pushes the stroller over the stripes. The file cuts two of its five stripes for the walker's feet; here they are
    whole, on the lines the file has: 63.05 from one to the next at the top and 85.2 at the foot."""
    stripes = []
    k, left, top = 43 / 391.8, 4.5, 37.4
    for i in range(5):
        a, b = 155.5 + 63.05 * i - 104.6, 85.2 * i
        corners = ((a, 0), (a + 37.8, 0), (b + 51.1, 85.2), (b, 85.2))
        stripes.append("M" + " L".join(f"{left + u * k:.2f} {top + v * k:.2f}" for u, v in corners) + " Z")
    k = 0.306
    pram = 0.64 * k * 100 / SYMBOLS["stroller"][2]
    square("thought_crossing", "The crosswalk: she pushes the stroller over five stripes that narrow away from the viewer. She is the walker of the\n     US sign W11-2, the stroller is RS-111's and the stripes are those of the German sign 350-10.",
           *outline("walker, one arm forward", k, 5.5, 4.6, WHITE, flip=True),
           *outline("stroller", pram, 19.5, 4.6 + 30.6 - pram * SYMBOLS["stroller"][2], WHITE, flip=True), shape(" ".join(stripes), WHITE))


def dogs():
    """The dog of the US sign RS-017. It barks, so two strokes stand before its mouth, and its leash stands steeper."""
    bark = [((104, 34), (118, 40)), ((97, 46), (106, 57))]
    leash = ((56.5, 27), (42, -48))
    for name, lines, about in (("thought_dog", [*bark, leash], "A dog on its leash that barks"), ("thought_dog_loose", bark, "A loose dog that barks")):
        k, x, y = seat("dog", [(*end, FINE / 2) for line in lines for end in line], side=1.2)
        drawn = [stroke("M" + " L".join(f"{x + a * k:.2f} {y + b * k:.2f}" for a, b in line), FINE) for line in lines]
        triangle(name, f"{about}, after the US sign RS-017.", *outline("dog", k, x, y), *drawn)


def people():
    """The head with ear defenders of the sign ISO 7010 M003. The file draws the face and the band as lines and lets the face
    touch the ear defenders: here it is a little smaller, so that there is paper between them. It is filled, or a line as in
    the file in the version with the letter."""
    name = "head with ear defenders"
    k, x, y = seat(name)
    whole, cups, band = (outline(name, k, x, y, shapes=[i])[0] for i in range(3))
    band = stroke(re.search(r' d="([^"]*?) Z"', band)[1], FINE)
    about = "People who are loud: a head with ear defenders on, after the sign ISO 7010 M003"
    for letter, share, version in (("", 0.84, ""), ("_b", 0.9, ", a version to choose from: the face is a line")):
        face = outline(name, k * share, x + 50 * k * (1 - share), y + 52 * k * (1 - share), shapes=[0])[0]
        drawn = stroke(re.search(r' d="([^"]*)"', face)[1], FINE) if letter else face
        triangle(f"thought_people{letter}", f"{about}{version}.", cups, whole.replace(INK, WHITE), drawn, band)


def later_days():
    people()
    triangle("thought_kids", "Children who are loud: a big one and a small one run, after the German sign 136-20.", *outline("children", *seat("children"), grow=0.5))
    triangle("thought_bicycle", "A bicycle on the sidewalk: nobody on it, after the German sign 138-10.", *outline("bicycle", *seat("bicycle"), grow=0.8))
    k, x, y = seat("truck", side=0.8)
    triangle("thought_van", "A van that is loud: after the US sign W11-10, two arcs of sound over its roof.", *outline("truck", k, x, y), *arcs_over(30, y + 4))
    triangle("thought_loud", "A machine that is loud: a loudspeaker and two arcs of sound.",
             shape("M17 32.4 H21.2 L27.6 25.2 V45.6 L21.2 38.4 H17 Z"), *arcs(26.3, 35.4))
    triangle("thought_music", "Music that is loud: two notes on one beam.",
             shape("M23 23 L36.6 19.6 V26 L23 29.4 Z"), stroke("M25 26 V42", FINE), stroke("M35.5 23 V39", FINE),
             '<ellipse cx="21.2" cy="42.6" rx="5.2" ry="4" transform="rotate(-18 21.2 42.6)" fill="' + INK + '"/>',
             '<ellipse cx="31.6" cy="39.6" rx="5.2" ry="4" transform="rotate(-18 31.6 39.6)" fill="' + INK + '"/>')
    triangle("thought_birds", "Birds that fly up: one of them, wings raised.",
             shape("M12.4 42.6 L21.6 37.6 L19.6 26.2 Q28 28.2 31 35.2 L36 23.6 Q41.6 29.2 38.6 36.6 Q40.4 34.4 42.6 35.2 L45.6 37.8 L42 38.8 Q38.6 45.8 30 45.6 Q22.6 45.2 19.6 42.6 Z"))
    brown("thought_chalk_mark", "The chalk mark: the paper boat it is drawn as.",
          shape("M9.4 30.4 H19.6 L26 12 L32.4 30.4 H42.6 L36.4 41 H15.6 Z", WHITE))
    k = 0.27
    disc("thought_look", "Blue: what is this, go and look. The question mark of the AIGA and US Department of Transportation's symbol signs.",
         *outline("question mark", k, 21 - SYMBOLS["question mark"][1] * k / 2, 21 - 50 * k, WHITE))
    k = 0.345
    square("thought_door", "A door she may walk through: one who walks, in an open doorway, after the German sign 133-10.",
           stroke("M8.2 44.6 V7.4 H43.8 V44.6", LINE, WHITE), *outline("walker", k, 26 - SYMBOLS["walker"][1] * k / 2, 45.6 - 100 * k, WHITE))


if __name__ == "__main__":
    clouds()
    tutorial()
    later_days()
    edge()
