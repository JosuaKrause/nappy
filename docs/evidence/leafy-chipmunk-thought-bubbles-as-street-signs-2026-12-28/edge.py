"""Lays the warning at the screen's edge, art/ui/edge_*.svg, over a still of the game: what is coming, and from where.

Run at the repository's root: `uv run python <this folder>/edge.py RAW ACROSS UPRIGHT [FOLDER]`. RAW holds the PNGs that
`tools/svg-preview.sh --out RAW --scale 1.625 --png art/ui/edge_*.svg` writes; ACROSS and UPRIGHT are stills of the game on a
phone of 844 by 390 CSS px, held either way, with 3 px to a CSS px. The place on the edge is the badge's own
(game/crates/screens/src/badges.rs); the rest is a mockup. A1: the sign in yellow lines, with the pointer, the meters and what is
coming on a plate. A2: the same, the sign solid yellow. B: the badge as that file draws it today, by its numbers, with the
pictogram where it shows the thing's picture. It also writes each alone, into RAW/alone, for `tools/glance_sheet.py`.
"""
import sys
from math import atan2, cos, degrees, pi, sin
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

sys.path.insert(0, "tools")
from evidence_picture import save_still  # noqa: E402
from glance_sheet import small  # noqa: E402

RAW = Path(sys.argv[1])
OUT = Path(sys.argv[4]) if len(sys.argv) > 4 else Path(__file__).parent
K = 3.25  # px of the still for one px of the world, which is two of the design box
BOX, MARGIN = (1280, 720), (104, 116, 104, 148)
FONT = "game/fonts/open-sans/OpenSans-SemiBold.ttf"
INK, WHITE = "#1b1920", "#fbf9f2"
# What comes: its picture, how far off, and whether it ends the day, which decides the badge's color in the game.
TRUCK, ROBBER = ("fire_truck", 42, False), ("robber", 18, True)
# The game's own colors of the badge: `OUTLINE`, `MARK_LETHAL` and `MARK_COSTLY` in game/crates/base/src/palette.rs.
DARK, LETHAL, COSTLY = "#221f28", "#8f2f38", "#e8b64a"


def part(name):
    return Image.open(RAW / f"edge_{name}@1.625x.png").convert("RGBA")


def lay(on, picture, x, y):
    """The picture's middle at (x, y), in px of the still."""
    on.alpha_composite(picture, (round(x - picture.width / 2), round(y - picture.height / 2)))


def faced(name, way):
    """What is coming, turned the way it comes: drawn facing left, and mirrored where it comes from the left."""
    picture = part(name)
    return picture if cos(way) > 0 else picture.transpose(Image.Transpose.FLIP_LEFT_RIGHT)


def sign(on, x, y, way, coming, look):
    """A: the sign with its middle at (x, y), `way` the direction it comes from, in radians clockwise from the right."""
    name, meters, ends = coming
    kind = "ends" if ends else "costs"
    lay(on, part(f"sign_{look}"), x, y)
    lay(on, part(f"meters_{kind}"), x, y + 37 * K)
    ImageDraw.Draw(on).text((x, y + 37 * K), f"{meters} m", font=ImageFont.truetype(FONT, round(10.5 * K)), fill=WHITE if ends else INK, anchor="mm")
    pointer = part(f"pointer_{kind}").rotate(-degrees(way), Image.Resampling.BICUBIC, expand=True)
    # Beside the sign's lower half, further out where it is aslant, and under the meters where it comes from below.
    lay(on, pointer, x + cos(way) * (39 + 14 * abs(sin(way))) * K, y + (sin(way) * (56 if sin(way) > 0.7 else 39) + 5 * abs(cos(way))) * K)
    plate = faced(f"plate_{name}", way)
    lay(on, plate, x + (-1 if cos(way) > 0 else 1) * (33 * K + plate.width / 2), y + 8 * K)


def badge(on, x, y, way, coming, _look=None):
    """B: `draw_one` of badges.rs, in px of the design box, two of which are one px of the world."""
    name, meters, ends = coming
    d, color = K / 2, LETHAL if ends else COSTLY
    fine = 4
    side = round(80 * d)
    round_ = Image.new("RGBA", (2 * side * fine, 2 * side * fine))
    draw = ImageDraw.Draw(round_)

    def at(u, v):
        return (side + u * d) * fine, (side + v * d) * fine

    r = 34 * 0.72
    draw.ellipse((*at(-r, -r), *at(r, r)), fill=f"{DARK}{round(0.72 * 255):02x}")
    draw.ellipse((*at(-r - 1, -r - 1), *at(r + 1, r + 1)), outline=color, width=round(2 * d * fine))
    corners = []
    for u, v in ((19, 0), (-19 * 0.7, 19 * 0.8), (-19 * 0.25, 0), (-19 * 0.7, -19 * 0.8)):
        u, v = 34 * 0.95 + u, v
        corners.append(at(u * cos(way) - v * sin(way), u * sin(way) + v * cos(way)))
    draw.polygon(corners, fill=color)
    draw.line([*corners, corners[0]], fill=DARK, width=round(1.5 * d * fine))
    lay(on, round_.resize((2 * side, 2 * side), Image.Resampling.LANCZOS), x, y)
    lay(on, faced(name, way), x, y)
    letters = ImageFont.truetype(FONT, round(14 * d))
    for off, paint in ((1, DARK), (0, color)):
        ImageDraw.Draw(on).text((x + off * d, y + (r + 16 + off) * d), f"{meters} m", font=letters, fill=paint, anchor="ms")


def on_the_edge(still, way, coming, drawn, look):
    """Where the badge's own rule puts it for something that comes from `way`."""
    middle = [side / 2 for side in BOX]
    reach = []
    for axis, step in enumerate((cos(way), sin(way))):
        if abs(step) > 1e-6:
            edge = BOX[axis] - MARGIN[axis + 2] if step > 0 else MARGIN[axis]
            reach.append((edge - middle[axis]) / step)
    x, y = (at + min(reach) * step for at, step in zip(middle, (cos(way), sin(way)), strict=True))
    drawn(still, (still.width - BOX[0] * K / 2) / 2 + x * K / 2, y * K / 2, way, coming, look)


# A still, whether it is turned on the glass, and from where the truck and the robber come, in design px off
# the middle: the truck down a road, the robber along a sidewalk.
STILLS = {"across": (sys.argv[2], False, (900, 30), (-900, -150)), "upright": (sys.argv[3], True, (5, 900), (900, 270))}
for letter, drawn, look in (("a1", sign, "lines"), ("a2", sign, "solid"), ("b", badge, None)):
    for held, (file, turned, truck, robber) in STILLS.items():
        still = Image.open(file).convert("RGBA")
        if turned:
            still = still.transpose(Image.Transpose.ROTATE_90)
        for (dx, dy), coming in ((truck, TRUCK), (robber, ROBBER)):
            on_the_edge(still, atan2(dy, dx), coming, drawn, look)
        looks = [still.convert("RGB")]
        looks += [small(looks[0], 3), looks[0].filter(ImageFilter.GaussianBlur(6))]
        if turned:
            looks = [look_.transpose(Image.Transpose.ROTATE_270) for look_ in looks]
        gap = 24
        w, h = looks[0].size
        # Three beside each other held upright; held across, one over the other.
        sheet = Image.new("RGB", (3 * w + 2 * gap, h) if turned else (w, 3 * h + 2 * gap), "white")
        for i, look_ in enumerate(looks):
            sheet.paste(look_, (i * (w + gap), 0) if turned else (0, i * (h + gap)))
        save_still(sheet.resize((sheet.width // 2, sheet.height // 2), Image.Resampling.LANCZOS), OUT / f"edge-{letter}-{held}.webp")
    # The robber comes from the left, the truck from the right.
    wide, high, left, right = (300, 84, 52, 246) if drawn is sign else (100, 44, 25, 75)
    alone = Image.new("RGBA", (round(wide * K), round(high * K)))
    drawn(alone, left * K, (32 if drawn is sign else 17) * K, pi, ROBBER, look)
    drawn(alone, right * K, (32 if drawn is sign else 17) * K, 0.0, TRUCK, look)
    (RAW / "alone").mkdir(exist_ok=True)
    alone.save(RAW / "alone" / f"edge-{letter}-alone@3.25x.png")
