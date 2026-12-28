"""Lays the sign at the screen's edge, art/ui/edge_*.svg, over a still of the game: what is coming, and from where.

Run at the repository's root: `uv run python <this folder>/edge.py RAW ACROSS UPRIGHT [FOLDER]`. RAW holds the PNGs that
`tools/svg-preview.sh --out RAW --scale 1.625 art/ui/edge_*.svg` writes; ACROSS and UPRIGHT are stills of the game on a phone
of 844 by 390 CSS px, held either way, with 3 px to a CSS px. The place on the edge is the badge's own
(game/crates/screens/src/badges.rs); the rest is a mockup. A: the sign, the pointer and the meters. B: the same with the
picture of what is coming beside it. It also writes both alone, into RAW/alone, for `tools/glance_sheet.py`.
"""
import sys
from math import atan2, cos, degrees, pi, sin
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

sys.path.insert(0, "tools")
from evidence_picture import save_still  # noqa: E402
from glance_sheet import small  # noqa: E402

RAW, ART = Path(sys.argv[1]), Path("art/illustrated")
OUT = Path(sys.argv[4]) if len(sys.argv) > 4 else Path(__file__).parent
K = 3.25  # px of the still for one px of the world, which is two of the design box
BOX, MARGIN = (1280, 720), (104, 116, 104, 148)
LETTERS = ImageFont.truetype("game/fonts/open-sans/OpenSans-SemiBold.ttf", round(10.5 * K))
# Both face right in these, and are mirrored where they come from the right.
TRUCK = ("event-vehicles/fire_truck_east", "event-vehicles/fire_truck_east_wheels")
ROBBER = ("robber/lunge_east",)


def part(name):
    return Image.open(RAW / f"edge_{name}@1.625x.png").convert("RGBA")


def lay(on, picture, x, y):
    """The picture's middle at (x, y), in px of the still."""
    on.alpha_composite(picture, (round(x - picture.width / 2), round(y - picture.height / 2)))


def thing(names, way):
    """What is coming, as large as the plate's paper holds it: the game's own picture of it, turned the way it comes."""
    whole = Image.open(ART / f"{names[0]}.png").convert("RGBA")
    for name in names[1:]:
        whole.alpha_composite(Image.open(ART / f"{name}.png").convert("RGBA"))
    whole = whole.crop(whole.getbbox())
    if cos(way) > 0:
        whole = whole.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    fit = min(41 * K / whole.width, 29 * K / whole.height)
    return whole.convert("RGBa").resize((round(whole.width * fit), round(whole.height * fit)), Image.Resampling.LANCZOS).convert("RGBA")


def badge(on, x, y, way, meters, names=None):
    """The sign with its middle at (x, y), `way` the direction it comes from, in radians clockwise from the right."""
    lay(on, part("sign"), x, y)
    plate = part("plate_meters")
    lay(on, plate, x, y + 36 * K)
    ImageDraw.Draw(on).text((x, y + 36 * K), f"{meters} m", font=LETTERS, fill="#1b1920", anchor="mm")
    pointer = part("pointer").rotate(-degrees(way), Image.Resampling.BICUBIC, expand=True)
    # Beside the sign's lower half, further out where it is aslant, and under the meters where it comes from below.
    lay(on, pointer, x + cos(way) * (39 + 14 * abs(sin(way))) * K, y + (sin(way) * (55 if sin(way) > 0.7 else 39) + 5 * abs(cos(way))) * K)
    if names:
        inward = -1 if cos(way) > 0 else 1
        lay(on, part("plate_picture"), x + inward * 54 * K, y + 8 * K)
        lay(on, thing(names, way), x + inward * 54 * K, y + 8 * K)


def on_the_edge(still, way, meters, names):
    """Where the badge's own rule puts it for something that comes from `way`."""
    middle = [side / 2 for side in BOX]
    reach = []
    for axis, step in enumerate((cos(way), sin(way))):
        if abs(step) > 1e-6:
            edge = BOX[axis] - MARGIN[axis + 2] if step > 0 else MARGIN[axis]
            reach.append((edge - middle[axis]) / step)
    x, y = (at + min(reach) * step for at, step in zip(middle, (cos(way), sin(way)), strict=True))
    badge(still, (still.width - BOX[0] * K / 2) / 2 + x * K / 2, y * K / 2, way, meters, names)


# A still, whether it is turned on the glass, and from where the truck and the robber come, in design px off
# the middle: the truck down a road, the robber along a sidewalk.
STILLS = {"across": (sys.argv[2], False, (900, 30), (-900, -150)), "upright": (sys.argv[3], True, (5, 900), (900, 270))}
for letter in "ab":
    for held, (file, turned, truck, robber) in STILLS.items():
        still = Image.open(file).convert("RGBA")
        if turned:
            still = still.transpose(Image.Transpose.ROTATE_90)
        for (dx, dy), meters, names in ((truck, 42, TRUCK), (robber, 18, ROBBER)):
            on_the_edge(still, atan2(dy, dx), meters, names if letter == "b" else None)
        looks = [still.convert("RGB")]
        looks += [small(looks[0], 3), looks[0].filter(ImageFilter.GaussianBlur(6))]
        if turned:
            looks = [look.transpose(Image.Transpose.ROTATE_270) for look in looks]
        gap = 24
        w, h = looks[0].size
        # Three beside each other held upright; held across, one over the other.
        sheet = Image.new("RGB", (3 * w + 2 * gap, h) if turned else (w, 3 * h + 2 * gap), "white")
        for i, look in enumerate(looks):
            sheet.paste(look, (i * (w + gap), 0) if turned else (0, i * (h + gap)))
        save_still(sheet.resize((sheet.width // 2, sheet.height // 2), Image.Resampling.LANCZOS), OUT / f"edge-{letter}-{held}.webp")
    alone = Image.new("RGBA", (round((264 if letter == "b" else 100) * K), round(84 * K)))
    if letter == "a":
        badge(alone, 40 * K, 33 * K, 0.0, 42)
    else:
        badge(alone, 50 * K, 33 * K, pi, 18, ROBBER)
        badge(alone, 214 * K, 33 * K, 0.0, 42, TRUCK)
    (RAW / "alone").mkdir(exist_ok=True)
    alone.save(RAW / "alone" / f"edge-{letter}-alone@3.25x.png")
