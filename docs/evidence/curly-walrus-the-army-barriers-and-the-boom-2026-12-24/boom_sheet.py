"""Lays the boom out beside the player's photographs: down, half up and up between the game's booths, on both kinds of street, enlarged three
times and at the game's size. A picture put together from the game's own, no capture of the running game.

    uv run python boom_sheet.py --models DIR --photos docs/reference --out NAME.webp

`DIR` holds what `render_kit.py` left. The booths are the installed ones, each where the game stands it beside the boom.
"""

import argparse
import json
import re
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[3]
KIT = ROOT / "art/illustrated/barrier-kit"
MIDDLE = re.compile(r'"(\w+)", Vector2\(([\d.]+), ([\d.]+)\)')
MIDDLES = {name: (int(float(x)), int(float(y))) for name, x, y in MIDDLE.findall((ROOT / "src/events/data/barrier_kit.gd").read_text())}
SIDEWALK, ROAD, CURB = (140, 125, 112, 255), (62, 60, 72, 255), (178, 166, 130, 255)
HUTS = {False: (("hut_left", (-104, 0)), ("hut_right", (104, 0))), True: (("hut_upper", (0, -84)), ("hut_lower", (0, 84)))}
STEPS = ((0, "down"), (2, "half up"), (5, "up"))


def street(models, across, step):
    """The road between its two booths, the boom over it."""
    wide, high, at = (150, 330, (75, 190)) if across else (300, 190, (150, 145))
    half = 52 if across else 64
    ground = Image.new("RGBA", (wide, high), SIDEWALK)
    for out, color in ((half + 2, CURB), (half, ROAD)):
        ground.paste(color, (0, at[1] - out, wide, at[1] + out) if across else (at[0] - out, 0, at[0] + out, high))

    def put(picture, middle, x, y):
        sheet = Image.new("RGBA", ground.size)
        sheet.paste(picture.convert("RGBA"), (at[0] + x - middle[0], at[1] + y - middle[1]))
        ground.alpha_composite(sheet)

    name = f"boom_{'across' if across else 'up'}_{step}"
    said = json.loads((models / "things.json").read_text())[name]
    shade = Image.open(models / f"{name}_shadow.png").getchannel("A").point(lambda a: a * 80 // 255)
    dark = Image.new("RGBA", shade.size, (20, 18, 30, 0))
    dark.putalpha(shade)
    put(dark, said["shadow"], 0, 0)
    huts = [(Image.open(KIT / f"{hut}.png"), MIDDLES[hut], *where) for hut, where in HUTS[across]]
    put(*huts[0])
    if not across:
        put(*huts[1])
    put(Image.open(models / f"{name}.png"), said["foot"], 0, 0)
    if across:
        put(*huts[1])
    return ground.convert("RGB")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--models", type=Path, required=True)
    parser.add_argument("--photos", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    options = parser.parse_args()
    photos = [Image.open(options.photos / f"boom-gate-{name}.jpg").convert("RGB") for name in ("closed-between-booths-01", "open-arm-01", "open-pivot-01")]
    font = ImageFont.load_default(22)
    ups, acrosses = ([street(options.models, across, step) for step, _ in STEPS] for across in (False, True))
    sheet = Image.new("RGB", (2760, 1790), (38, 36, 42))
    draw = ImageDraw.Draw(sheet)

    def show(picture, x, y, scale, says=""):
        big = picture.resize((round(picture.width * scale), round(picture.height * scale)), Image.Resampling.NEAREST if scale in (1, 3) else Image.Resampling.LANCZOS)
        sheet.paste(big, (x, y + 28))
        draw.text((x + 4, y + 1), says, (236, 232, 224), font)

    for k, (picture, (_, says)) in enumerate(zip(ups, STEPS, strict=True)):
        show(picture, 10 + 915 * k, 0, 3, f"{says}, three times the game's size")
    show(photos[0], 10, 605, 1.36, "the photographs: down, up, the pivot")
    show(photos[1], 10, 980, 1.08)
    show(photos[2], 370, 980, 1.0)
    for k, (picture, (_, says)) in enumerate(zip(acrosses, STEPS, strict=True)):
        show(picture, 925 + 460 * k, 605, 3, f"{says}, a street running across")
    for k, picture in enumerate(ups):
        show(picture, 2320, 605 + 225 * k, 1, "the game's size" if k == 0 else "")
    for k, picture in enumerate(acrosses[:2]):
        show(picture, 2320 + 160 * k, 1290, 1)
    sheet.save(options.out, quality=90, method=6)
    print(options.out.name, sheet.size, f"{options.out.stat().st_size / 1000:.0f} KB")


if __name__ == "__main__":
    main()
