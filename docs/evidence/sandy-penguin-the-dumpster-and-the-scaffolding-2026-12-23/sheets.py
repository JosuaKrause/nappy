"""Puts the probe's captures and the rendered pictures together into the sheets of this record.

    uv run python sheets.py --shots DIR --pictures DIR --out DIR

The captures are those of `tests/probes/sandy_penguin_what_shuts_a_sidewalk_shots.gd`, `--pictures` what `render.py` wrote.
"""

import argparse
import json
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[3]
PAGE, INK = (38, 36, 42), (236, 232, 224)
THINGS = {"skip": "dumpster", "scaffolding": "scaffolding"}
PLACES = {
    "across-upper": "upper sidewalk, street across",
    "across-lower": "lower sidewalk, street across",
    "up": "street up, she comes from below",
    "up-from-above": "street up, she comes from above",
}
CUT = (640, 420)
CLOSE = {
    "dumpster": ("dumpster_across_chute", "dumpster_across_lower", "dumpster_up"),
    "scaffolding": ("scaffold_across_upper", "scaffold_across_lower", "scaffold_up"),
}


def font(size):
    found = sorted((ROOT / "assets").rglob("*.ttf"))
    return ImageFont.truetype(str(found[0]), size) if found else ImageFont.load_default(size)


def cut(path, place):
    """The part of a capture round the thing: she stands near the middle of the screen, the thing ahead of her."""
    picture = Image.open(path).convert("RGB")
    wide, high = picture.size
    x = {"across-upper": 500, "across-lower": 500}.get(place, wide // 2 - CUT[0] // 2)
    y = {"up": 0, "up-from-above": high - CUT[1] - 40}.get(place, high // 2 - CUT[1] // 2 - 60)
    return picture.crop((x, y, x + CUT[0], y + CUT[1]))


def before_and_now(shots, row, out):
    gap, head = 10, 26
    sheet = Image.new("RGB", (2 * CUT[0] + gap, 2 * (2 * (CUT[1] + head)) + gap), PAGE)
    draw = ImageDraw.Draw(sheet)
    for n, (place, words) in enumerate(PLACES.items()):
        for k, state in enumerate(("today", "new")):
            x = (n % 2) * (CUT[0] + gap)
            y = (n // 2) * (2 * (CUT[1] + head) + gap) + k * (CUT[1] + head)
            draw.text((x + 6, y + 4), f"{state}: {words}", INK, font(15))
            sheet.paste(cut(shots / f"{row}-{place}-{state}.png", place), (x, y + head))
    sheet.save(out / f"{THINGS[row]}-today-and-new.webp", quality=92, method=6)


def close(pictures, thing, out, times=6):
    """Three times the game's size: the screen shows a pixel of a picture as two by two, so six by six here."""
    table = json.loads((pictures / "things.json").read_text())
    made = []
    for name in CLOSE[thing]:
        picture = Image.open(pictures / f"{name}.png").convert("RGBA")
        shade = Image.open(pictures / f"{name}_shadow.png").convert("RGBA")
        dark = Image.new("RGBA", shade.size, (0, 0, 0, 0))
        dark.putalpha(shade.getchannel("A").point(lambda v: v * 77 // 255))
        (a, b), (c, d) = table[name]["foot"], table[name]["shadow"]
        left, top = max(a, min(c, a + 14)), b
        size = (left + picture.width - a + 6, top + max(picture.height - b, 34) + 4)
        whole = Image.new("RGBA", size, (151, 134, 109, 255))
        whole.alpha_composite(dark.crop((max(c - left, 0), max(d - top, 0), shade.width, shade.height)), (max(left - c, 0), max(top - d, 0)))
        whole.alpha_composite(picture, (left - a, top - b))
        made.append(whole.resize((whole.width * times, whole.height * times), Image.Resampling.NEAREST))
    sheet = Image.new("RGB", (sum(p.width for p in made) + 12 * (len(made) - 1), max(p.height for p in made)), PAGE)
    x = 0
    for picture in made:
        sheet.paste(picture.convert("RGB"), (x, sheet.height - picture.height))
        x += picture.width + 12
    sheet.save(out / f"{thing}-close.webp", lossless=True, method=6)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--shots", type=Path, required=True)
    parser.add_argument("--pictures", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    for row, thing in THINGS.items():
        before_and_now(options.shots, row, options.out)
        close(options.pictures, thing, options.out)


if __name__ == "__main__":
    main()
