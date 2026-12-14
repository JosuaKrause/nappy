"""Draws the burning windows, the smoke and the rest of the fire as SVGs, frame by frame: way A.

    python drawn.py --out FOLDER

Run from the repository root. Every frame is a vector drawing in the game's manner, a dark line round a few flat colors,
and is made into pixels by the game's own SVG parser (`tools/svg-preview.sh`). A loop closes by itself: whatever rises
starts where the next one like it will have got to when the loop begins again, so no frame is blended with another.

Both ways use the window that burns, the burnt patch of roof, the light and the sparks. `LAYOUT` is each picture's
canvas and the point of it that is placed on the building.
"""

import argparse
import math
import random
from pathlib import Path

TAU = math.tau
FRAMES = 8
INK = "#3b2d32"
RIM, MIDDLE, SPOT = "#c2451f", "#ec7a2c", "#ffcb57"
# From the foot of the smoke to where it thins out.
SMOKE = ("#231f23", "#2d282c", "#3b3538", "#524a4b", "#6f6764", "#8f8780", "#aba398", "#bdb5a9")

# The canvas, and the point of it that is placed: on the middle of a window's sill, for the smoke on the head of the
# wall, and for what burns on the roof on its patch.
LAYOUT = {
    "flame_a": ((48, 64), (19, 60)),
    "flame_b": ((48, 64), (19, 60)),
    "flame_c": ((40, 44), (17, 40)),
    "smoke": ((136, 150), (50, 126)),
    "roof_fire": ((56, 68), (24, 60)),
    "sparks": ((48, 80), (16, 78)),
}


def ease(v):
    v = min(1.0, max(0.0, v))
    return v * v * (3 - 2 * v)


def path(points):
    """A closed smooth line through the points, as cubic curves."""
    n, out = len(points), []
    for i in range(n):
        a, b, c, d = (points[(i + k) % n] for k in (-1, 0, 1, 2))
        if i == 0:
            out.append(f"M{b[0]:.2f} {b[1]:.2f}")
        one = (b[0] + (c[0] - a[0]) / 6, b[1] + (c[1] - a[1]) / 6)
        two = (c[0] - (d[0] - b[0]) / 6, c[1] - (d[1] - b[1]) / 6)
        out.append(f"C{one[0]:.2f} {one[1]:.2f} {two[0]:.2f} {two[1]:.2f} {c[0]:.2f} {c[1]:.2f}")
    return "".join(out) + "Z"


def svg(size, body):
    w, h = size
    head = f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}" '
    return head + 'shape-rendering="geometricPrecision" stroke-linejoin="round">\n' + "\n".join(body) + "\n</svg>\n"


# ------------------------------------------------------------------ flames ---


def tongue(foot, base, top, wide, u, bend, lean, seed):
    """One tongue of fire from height `base` to height `top` over its foot: pointed, curling, its curl running up it."""
    left, right, steps = [], [], 9
    for n in range(steps + 1):
        s = n / steps
        up = base + (top - base) * s
        curl = math.sin(TAU * (up / 34.0 - u) + seed) * bend * min(1.0, up / 16.0)
        x = foot[0] + lean * up + curl
        half = wide * (1 - s) ** 0.75 * (0.75 + 0.45 * math.sin(math.pi * min(1.0, s * 1.5 + 0.2)))
        if base > 0:  # a scrap torn off is pointed at both ends
            half *= min(1.0, s * 3.2 + 0.1)
        left.append((x - half, foot[1] - up))
        right.append((x + half, foot[1] - up))
    return path(left + right[::-1])


def flame(foot, tongues, u, lean, bed):
    """The shapes of one moment, a list for each color. `bed` is the half width of what fills the opening."""
    colors = ([], [], [])
    for x, high, wide, start, bend, seed in tongues:
        t = (u + start) % 1.0
        # It climbs, tears in two, and what is left below sinks back to where it began.
        grown = 0.42 + 0.58 * ease(t / 0.5) if t < 0.62 else 0.42 + 0.3 * (1 - ease((t - 0.62) / 0.38))
        spot = (foot[0] + x, foot[1])
        top = high * grown
        for color, (tall, broad, down) in zip(colors, ((1, 1, 0), (0.74, 0.62, 0.5), (0.36, 0.3, -1.5)), strict=True):
            if color is colors[2] and not (0.15 < t < 0.8 and wide > 3.4):
                continue
            color.append(tongue((spot[0], spot[1] + down), 0, top * tall, wide * broad, t, bend, lean, seed))
        if t >= 0.62:  # the scrap, leaping off and burning out
            gone = (t - 0.62) / 0.38
            low = high * (0.66 + 0.5 * gone)
            long = high * 0.36 * (1 - gone * 0.75)
            colors[0].append(tongue(spot, low, low + long, wide * 0.75 * (1 - gone * 0.6), t, bend, lean, seed))
            if gone < 0.6:
                colors[1].append(
                    tongue(spot, low + 1.5, low + long * 0.65, wide * 0.36 * (1 - gone * 0.6), t, bend, lean, seed)
                )
    waver = 1.2 * math.sin(TAU * u)
    for color, share in zip(colors[:2], (1.0, 0.72), strict=True):
        x, y, r = *foot, bed * share
        high = 8.5 * share
        color.append(
            path(
                [
                    (x - r, y),
                    (x - r, y - high + waver),
                    (x, y - high - 1),
                    (x + r, y - high - waver),
                    (x + r, y),
                    (x, y + 0.6),
                ]
            )
        )
    return colors


def lump(at, radius, turn, seed, bumps=5):
    """A lump of smoke as circles round a middle one: (x, y, radius) each."""
    roll = random.Random(seed)
    circles = [(at[0], at[1], radius * 0.8)]
    for n in range(bumps):
        a = turn + TAU * (n + roll.uniform(-0.3, 0.3)) / bumps
        far, r = radius * roll.uniform(0.42, 0.6), radius * roll.uniform(0.45, 0.68)
        circles.append((at[0] + math.cos(a) * far * 1.1, at[1] + math.sin(a) * far * 0.85, r))
    return circles


def discs(circles, fill, grow=0.0, shift=(0.0, 0.0), share=1.0):
    return "".join(
        f'<circle cx="{x + shift[0]:.2f}" cy="{y + shift[1]:.2f}" r="{max(0.1, r * share + grow):.2f}" fill="{fill}"/>'
        for x, y, r in circles
    )


def mixed(one, two, share):
    pairs = [(int(one[i : i + 2], 16), int(two[i : i + 2], 16)) for i in (1, 3, 5)]
    return "#" + "".join(f"{round(a + (b - a) * share):02x}" for a, b in pairs)


def tone(v):
    v = min(0.999, max(0.0, v)) * (len(SMOKE) - 1)
    return mixed(SMOKE[int(v)], SMOKE[int(v) + 1], v % 1)


def puff(circles, shade, seen):
    """A lump in three tones, lit from the north-east as everything in the city is."""
    x, y, size = circles[0]
    # The edge of the bump that faces the sun, caught by the light.
    across, down, r = max(circles[1:], key=lambda c: (c[0] - x) - (c[1] - y))
    ends = [(across + r * 0.62 * math.cos(a), down + r * 0.62 * math.sin(a)) for a in (-2.2, 0.1)]
    edge = f"M{ends[0][0]:.2f} {ends[0][1]:.2f}A{r * 0.62:.2f} {r * 0.62:.2f} 0 0 1 {ends[1][0]:.2f} {ends[1][1]:.2f}"
    return (
        f'<g opacity="{seen:.2f}">'
        + discs(circles, tone(shade - 0.16), 0.7)
        + discs(circles, tone(shade))
        + discs(circles, tone(shade + 0.11), shift=(size * 0.16, -size * 0.2), share=0.8)
        + f'<path d="{edge}" fill="none" stroke="{tone(shade + 0.25)}" stroke-width="{r * 0.26:.2f}" stroke-linecap="round"/>'
        + "</g>"
    )


def fire(colors):
    rim, middle, spot = colors
    return [
        f'<path d="{"".join(rim)}" fill="{INK}" stroke="{INK}" stroke-width="1.7" fill-rule="nonzero"/>',
        *(f'<path d="{d}" fill="{RIM}"/>' for d in rim),
        *(f'<path d="{d}" fill="{MIDDLE}"/>' for d in middle),
        *(f'<path d="{d}" fill="{SPOT}"/>' for d in spot),
    ]


# x from the middle of the opening, how high, how wide, when it starts, how far it curls, and its own turn.
TONGUES = {
    "flame_a": [(-3.6, 34, 4.2, 0.1, 2.6, 0.4), (1.2, 50, 5.4, 0.45, 3.4, 2.1), (4.6, 30, 3.6, 0.8, 2.4, 4.0)],
    "flame_b": [(-1.8, 46, 4.8, 0.7, 3.2, 5.2), (3.6, 38, 4.8, 0.2, 3.0, 1.1), (-4.8, 22, 3.0, 0.4, 2.0, 3.0), (5.2, 24, 2.8, 0.95, 2.0, 0.2)],
    "flame_c": [(-2.8, 22, 3.8, 0.3, 2.0, 2.6), (2.6, 28, 4.2, 0.85, 2.4, 0.9)],
    "roof_fire": [(-7, 26, 4.4, 0.55, 2.4, 1.0), (-2.2, 44, 5.8, 0.05, 3.4, 3.3), (4.0, 36, 5.2, 0.4, 3.0, 0.2), (8.4, 22, 3.8, 0.8, 2.2, 4.4)],
}  # fmt: skip
LEAN = 0.16


def burning(name, n):
    (_size, foot), u = LAYOUT[name], n / FRAMES
    tongues = TONGUES[name]
    high = max(t[1] for t in tongues)
    # Black smoke sits on top of the flame and hides part of it: lumps that swell out of it, the young ones behind it.
    puffs, small = [], 0.72 if name == "flame_c" else 1.0
    for k in range(4):
        v = (u + k) / 4
        up = high * (0.46 + 0.62 * v)
        side = 4.0 * math.sin(v * 8 + 0.4) * (0.4 + 0.6 * v)
        at = (foot[0] + LEAN * up + side + 5.5 * v, foot[1] - up)
        radius = (3.2 + 5.8 * ease(v * 1.2)) * small
        seen = min(1.0, 5 * v, 2.2 * (1 - v)) * 0.94
        puffs.append((v, puff(lump(at, radius, v * 2.4, 7), 0.06 + 0.3 * v, seen)))
    puffs.sort(reverse=True)
    bed = 9.5 if name == "roof_fire" else 5.8
    behind, over = [d for v, d in puffs if v < 0.4], [d for v, d in puffs if v >= 0.4]
    return svg(_size, behind + fire(flame(foot, tongues, u, LEAN, bed)) + over)


# ------------------------------------------------------------------- smoke ---

# A row of lumps that follow each other up: how far to the side it starts, where between two lumps, and its own shape.
STRANDS = [(-25, 0.0, 3), (2, 0.5, 11), (24, 0.15, 29), (-12, 0.7, 41), (13, 0.85, 53), (-2, 0.1, 67)]
APART, RISES = 36.0, 108.0


def smoke(n):
    """A column of lumps that grow, pale and lean as they rise, each one exactly where the one before it was a loop
    ago."""
    (size, foot), found = LAYOUT["smoke"], []
    for side, start, seed in STRANDS:
        for k in range(-2, 5):
            up = (k + start + n / FRAMES) * APART
            v = up / RISES
            if not -0.14 < v < 1.0:
                continue
            x = foot[0] + side * (1 + 0.15 * v) + 26 * max(0.0, v) ** 1.25 + 3.5 * math.sin(v * 6 + seed)
            radius = 15.0 + 10.0 * ease(v * 1.1)
            radius *= 0.5 + 0.5 * ease((v + 0.14) / 0.2)
            seen = min(1.0, (v + 0.14) / 0.08) * (1.0 if v < 0.4 else max(0.0, 1 - ((v - 0.4) / 0.6) ** 1.3))
            found.append((up, puff(lump((x, foot[1] - up), radius, seed + v * 2.4, seed), v * 0.84, seen)))
    return svg(size, [d for _up, d in sorted(found, key=lambda one: -one[0])])


# ------------------------------------------------------------ what is shared ---


def sparks(n):
    """Specks carried up, each burning out before it is back at its start."""
    (size, foot), roll, out = LAYOUT["sparks"], random.Random(5), []
    for _k in range(7):
        start, x, far = roll.random(), roll.uniform(-9, 9), roll.uniform(34, 62)
        t = (n / FRAMES + start) % 1.0
        if t > 0.85:
            continue
        up = 10 + far * t
        at = (foot[0] + x + 0.22 * up + 2.5 * math.sin(6 * t + start * 9), foot[1] - up)
        wide = 1.8 if t < 0.45 else 1.2
        color = SPOT if t < 0.35 else MIDDLE if t < 0.65 else RIM
        out.append(f'<rect x="{round(at[0])}" y="{round(at[1])}" width="{wide}" height="{wide}" fill="{color}"/>')
    return svg(size, out)


def burning_window(art):
    """`window_burnt.svg`, the picture the front has the morning after, with the room behind it alight and its soot
    climbing on to the sill of the window above. Seven rows taller than a window, all at the top."""
    text = (art / "window_burnt.svg").read_text(encoding="utf-8")
    for old, new in (
        ('fill="#0f0d0e"/>', 'fill="#6b2416"/>'),
        ('fill="#1b1618" stroke="none"/>', 'fill="#b53d1c" stroke="none"/>'),
        ('fill="#231d1c" stroke="none"/>', 'fill="#ec7a2c" stroke="none"/>'),
        ('width="32" height="32" viewBox="0 0 32 32"', 'width="32" height="39" viewBox="0 -7 32 39"'),
    ):
        if text.count(old) != 1:
            raise SystemExit(f"window_burnt.svg: {old} is there {text.count(old)} times")
        text = text.replace(old, new)
    soot = (
        '<path d="M7 8 C4.6 4 7.4 1.4 7 -2.4 C8.8 -1 9.6 -2.6 10.2 -5.4 C12 -3.4 13.4 -4 14.4 -7 C16 -4.4 17.6 -3.6 '
        '19 -5.6 C20 -3 21.8 -2.8 23.4 -5 C24 -1.8 27 1.6 25.4 8 Z" fill="#141112" fill-opacity="0.5" stroke="none"/>'
    )
    return text.replace("  <!-- The soot:", f"  {soot}\n  <!-- The soot:", 1)


def burnt_patch():
    """Where the fire has come up through the roof, seen from above like the rest of the roof."""
    rim = [(6, 12), (10, 6), (18, 7), (25, 4), (33, 6), (41, 5), (43, 11), (40, 16), (31, 18), (22, 17), (12, 19)]
    inner = [(24 + (x - 24) * 0.66, 11.6 + (y - 11.6) * 0.6) for x, y in rim]
    glow = [(24 + (x - 24) * 0.44, 12.6 + (y - 11.6) * 0.34) for x, y in rim]
    wide = [(24 + (x - 24) * 1.22, 11.6 + (y - 11.6) * 1.3) for x, y in rim]
    return svg(
        (50, 24),
        [
            f'<path d="{path(wide)}" fill="#141112" fill-opacity="0.35"/>',
            f'<path d="{path(rim)}" fill="#2b2321"/>',
            f'<path d="{path(inner)}" fill="#5a1d14" stroke="{INK}" stroke-width="0.8"/>',
            f'<path d="{path(glow)}" fill="{MIDDLE}"/>',
        ],
    )


def light(n, ground=False):
    """The fire's light in two flat steps, a tile wide so that neighbors join into one band: on the brick from over a
    window to under its sill, or on the paving along the foot of the front."""
    deep, step = (0.0, -2.0, 2.0)[n], (0.15, 0.11, 0.19)[n]
    (top, *lows), body = (0, 24, 13) if ground else (3, 37, 31), []
    for low in lows:
        edge = [(x, low + deep + 1.6 * math.sin(TAU * x / 32 + n) + math.sin(TAU * x / 16)) for x in range(0, 33, 2)]
        line = "L".join(f"{x} {y:.2f}" for x, y in edge)
        share = 0.8 if ground else 1.0
        body.append(f'<path d="M0 {top}L{line}L32 {top}Z" fill="#ff9a3c" fill-opacity="{step * share:.3f}"/>')
    return svg((32, 30 if ground else 43), body)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder the SVGs go to")
    parser.add_argument("--art", type=Path, default=Path("art/buildings"), help="the game's buildings (art/buildings)")
    options = parser.parse_args()
    drawings = {"window_burning": burning_window(options.art), "roof_patch": burnt_patch()}
    drawings |= {f"light_{n}": light(n) for n in range(3)}
    drawings |= {f"ground_light_{n}": light(n, ground=True) for n in range(3)}
    for n in range(FRAMES):
        drawings |= {f"{name}_{n}": burning(name, n) for name in TONGUES}
        drawings |= {f"smoke_{n}": smoke(n), f"sparks_{n}": sparks(n)}
    options.out.mkdir(parents=True, exist_ok=True)
    for name, text in drawings.items():
        (options.out / f"{name}.svg").write_text(text, encoding="utf-8")
    print(f"{len(drawings)} drawings")


if __name__ == "__main__":
    main()
