"""Takes the outlines of official signs over from their files at Wikimedia Commons, and writes them to symbols.py beside it.

Run anywhere: `python3 -I <this folder>/take_over.py FILES`. FILES is a folder of the SVG files as Commons gives them, each
under its own name with every run of other characters than letters, digits, "." and "-" as one "_". Each symbol is the file's
own curves, point for point: only moved so that it starts at (0, 0) and scaled so that its longer side is 100. Which files,
from which page and with which rights, is the README's table.
"""
import math
import re
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

# name of the symbol: the file, and which of its painted shapes, counted from 0, make it up. A list instead of a number is one
# outline of a shape: the shape, the outline, and the first and the last curve of the stretch that is taken, closed by a line.
TAKEN = {
    "exclamation mark": ("Zeichen_101_-_Gefahrstelle_StVO_1970.svg", (3, 4)),
    "fire truck": ("MUTCD_W11-8.svg", (3,)),
    "runner": ("ISO_7010_E002.svg", ([2, 0, 14, 47], [2, 1])),
    "dog": ("MUTCD_RS-017.svg", (4, 5)),
    "dog on its leash": ("MUTCD_RS-017.svg", (3, 4, 5)),
    "children": ("Zeichen_136-20_-_Kinder_Aufstellung_links_StVO_1992.svg", (3,)),
    "bicycle": ("Zeichen_138-10_-_Radverkehr_StVO_2013.svg", (3,)),
    "walker, one arm forward": ("MUTCD_W11-2.svg", (3,)),
    "stroller": ("MUTCD_RS-111.svg", (3, 4, 5)),
    "crossing": ("Zeichen_350-10_-_Fu_g_nger_berweg_rechts_StVO_1992.svg", (4,)),
    "truck": ("MUTCD_W11-10.svg", (3,)),
    "arrow": ("Zeichen_211_-_Vorgeschriebene_Fahrtrichtung_hier_rechts_StVO_2017.svg", (3,)),
    "turn": ("Zeichen_272_Verbot_des_Wendens_StVO_1992.svg", (27,)),
    "bend": ("Zeichen_209_-_Vorgeschriebene_Fahrtrichtung_rechts_StVO_2017.svg", (3,)),
    "question mark": ("AIGA_information.svg", (2,)),
    "tree": ("Zusatzzeichen_1006-39_-_Eingeschr_nktes_Lichtraumprofil_durch_B_ume_600x600_StVO_1992.svg", (7,)),
    "house": ("MUTCD_RS-015.svg", ([3, 0, 11, 21],)),
    "crash": ("Zusatzzeichen_1006-31_-_Unfallgefahr_StVO_2017.svg", (4, 5, 6, 9, 10, 11, 7, 8, 12, 13)),
    "head with ear defenders": ("ISO_7010_M003.svg", ([1, 1], 2, [1, 0])),
}
NUMBER = r"[-+]?(?:\d*\.\d+|\d+\.?)(?:[eE][-+]?\d+)?"


def cubics(d):
    """The path as lists of corners, each list one closed outline: a start, then curves of three points."""
    tokens = re.findall(rf"[A-Za-z]|{NUMBER}", d)
    at, x, y, start, turn, command, closed, out = 0, 0.0, 0.0, (0.0, 0.0), None, "", False, []

    def take(count):
        nonlocal at
        at += count
        return [float(token) for token in tokens[at - count : at]]

    def line(to):
        out[-1].append(((x, y), to, to))

    while at < len(tokens):
        if tokens[at].isalpha():
            command, at = tokens[at], at + 1
        elif command in "Mm":
            command = "L" if command == "M" else "l"
        ox, oy = (x, y) if command.islower() else (0.0, 0.0)
        kind, was, turn = command.upper(), turn, None
        if kind == "Z":
            x, y, closed = *start, True
            continue
        if kind == "M":
            a, b = take(2)
            x, y = start = (a + ox, b + oy)
            out.append([start])
            closed = False
            continue
        if closed:
            out.append([(x, y)])
            closed = False
        if kind in "LHV":
            to = (take(1)[0] + ox, y) if kind == "H" else (x, take(1)[0] + oy) if kind == "V" else tuple(v + o for v, o in zip(take(2), (ox, oy), strict=True))
            line(to)
        elif kind in "CS":
            values = take(6 if kind == "C" else 4)
            points = [(values[i] + ox, values[i + 1] + oy) for i in range(0, len(values), 2)]
            if kind == "S":
                points.insert(0, (2 * x - was[0], 2 * y - was[1]) if was else (x, y))
            out[-1].append(tuple(points))
            turn, to = points[1], points[2]
        elif kind == "A":
            # The two flags may stand with no space after them.
            for i in (at + 3, at + 4):
                if len(tokens[i]) > 1:
                    tokens[i : i + 1] = [tokens[i][0], tokens[i][1:]]
            rx, ry, tilt, large, sweep, a, b = take(7)
            to = (a + ox, b + oy)
            out[-1] += arc((x, y), to, rx, ry, math.radians(tilt), large, sweep)
        else:
            raise ValueError(f"no {kind} in any file taken so far")
        x, y = to
    return [outline for outline in out if len(outline) > 1]


def arc(at, to, rx, ry, tilt, large, sweep):
    """An arc as curves, by the rule of the SVG standard (its appendix on elliptical arcs)."""
    c, s = math.cos(tilt), math.sin(tilt)
    dx, dy = (at[0] - to[0]) / 2, (at[1] - to[1]) / 2
    px, py = c * dx + s * dy, c * dy - s * dx
    grow = max(1.0, (px / rx) ** 2 + (py / ry) ** 2) ** 0.5
    rx, ry = rx * grow, ry * grow
    part = max(0.0, (rx * ry) ** 2 - (rx * py) ** 2 - (ry * px) ** 2) / ((rx * py) ** 2 + (ry * px) ** 2)
    part = part**0.5 * (-1 if large == sweep else 1)
    ux, uy = part * rx * py / ry, -part * ry * px / rx
    middle = (c * ux - s * uy + (at[0] + to[0]) / 2, s * ux + c * uy + (at[1] + to[1]) / 2)
    first = math.atan2((py - uy) / ry, (px - ux) / rx)
    turn = math.atan2((-py - uy) / ry, (-px - ux) / rx) - first
    turn += 2 * math.pi if sweep and turn < 0 else -2 * math.pi if not sweep and turn > 0 else 0
    steps = max(1, math.ceil(abs(turn) / (math.pi / 2) - 1e-9))
    reach, out = 4 / 3 * math.tan(turn / steps / 4), []

    def place(x, y):
        return (middle[0] + c * rx * x - s * ry * y, middle[1] + s * rx * x + c * ry * y)

    for i in range(steps):
        a, b = first + turn * i / steps, first + turn * (i + 1) / steps
        out.append((place(math.cos(a) - reach * math.sin(a), math.sin(a) + reach * math.cos(a)),
                    place(math.cos(b) + reach * math.sin(b), math.sin(b) - reach * math.cos(b)), place(math.cos(b), math.sin(b))))
    return out


def matrix(text):
    """What a transform does to a point."""
    steps = []
    for name, values in re.findall(r"(\w+)\(([^)]*)\)", text or ""):
        v = [float(n) for n in re.findall(NUMBER, values)]
        steps.append({"matrix": v, "translate": [1, 0, 0, 1, *v, *[0] * (2 - len(v))], "scale": [v[0], 0, 0, v[-1], 0, 0]}[name])
    return lambda p: apply(steps, p)


def apply(steps, p):
    for a, b, c, d, e, f in reversed(steps):
        p = (a * p[0] + c * p[1] + e, b * p[0] + d * p[1] + f)
    return p


def shapes(file):
    """Every painted shape of the file, as outlines in the file's own units, y down."""
    out = []

    def walk(node, over):
        kind = node.tag.rpartition("}")[2]
        if kind in ("defs", "clipPath", "metadata"):
            return
        over = f"{over} {node.get('transform') or ''}"
        g = {key: float(value) for key, value in node.attrib.items() if re.fullmatch(NUMBER, value)}
        d = None
        if kind == "path":
            d = node.get("d")
        elif kind in ("polygon", "polyline"):
            d = f"M{node.get('points')}Z"
        elif kind == "rect":
            d = f"M{g.get('x', 0)} {g.get('y', 0)}h{g['width']}v{g['height']}h{-g['width']}Z"
        elif kind in ("circle", "ellipse"):
            rx, ry = g.get("rx", g.get("r")), g.get("ry", g.get("r"))
            d = f"M{g.get('cx', 0) - rx} {g.get('cy', 0)}a{rx} {ry} 0 1 1 {2 * rx} 0a{rx} {ry} 0 1 1 {-2 * rx} 0Z"
        if d:
            put = matrix(over)
            out.append([[put(o[0]), *[tuple(put(p) for p in curve) for curve in o[1:]]] for o in cubics(d)])
        for child in node:
            walk(child, over)

    walk(ET.parse(file).getroot(), "")
    return out


def reach(outlines):
    """The box round them: a curve is walked in short steps."""
    points = []
    for start, *curves in outlines:
        points.append(start)
        for one, two, end in curves:
            for k in range(1, 9):
                t, u = k / 8, 1 - k / 8
                points.append(tuple(u**3 * a + 3 * u * u * t * b + 3 * u * t * t * c + t**3 * d for a, b, c, d in zip(start, one, two, end, strict=True)))
            start = end
    return min(x for x, _ in points), min(y for _, y in points), max(x for x, _ in points), max(y for _, y in points)


def stretch(outline, first=0, last=None):
    start = outline[0] if first == 0 else outline[first][2]
    return [start, *outline[first + 1 : None if last is None else last + 2]]


def main():
    folder = Path(sys.argv[1])
    out = ['"""Outlines of official signs, as take_over.py takes them over from public domain files at Wikimedia Commons.\n\n'
           'name: (the file, its width, its height, its shapes). The longer side is 100. Not to be edited by hand.\n"""', "SYMBOLS = {"]
    for name, (file, wanted) in TAKEN.items():
        every = shapes(folder / file)
        taken = [every[item] if isinstance(item, int) else [stretch(every[item[0]][item[1]], *item[2:])] for item in wanted]
        x0, y0, x1, y1 = reach([outline for shape in taken for outline in shape])
        k = 100 / max(x1 - x0, y1 - y0)

        def put(p, k=k, x0=x0, y0=y0):
            return " ".join(f"{round((v - o) * k, 2):g}" for v, o in zip(p, (x0, y0), strict=True))

        out.append(f'    "{name}": ("{file}", {round((x1 - x0) * k, 2):g}, {round((y1 - y0) * k, 2):g}, [')
        for shape in taken:
            d = []
            for start, *curves in shape:
                d.append(f"M {put(start)}")
                at = start
                for one, two, end in curves:
                    d.append(f"L {put(end)}" if (one, two) == (at, end) else f"C {put(one)} {put(two)} {put(end)}")
                    at = end
                d.append("Z")
            out.append(f'        "{" ".join(d)}",')
        out.append("    ]),")
    (Path(__file__).parent / "symbols.py").write_text("\n".join([*out, "}\n"]))


if __name__ == "__main__":
    main()
