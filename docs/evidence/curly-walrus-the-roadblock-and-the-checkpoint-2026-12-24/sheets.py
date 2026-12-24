"""Puts the captures of `shots.gd` together into the pictures of this record: she before each thing as large as on the screen, each once three
times as large, and what moves as a clip of 50 ms a picture.

    uv run python sheets.py --shots DIR --out DIR
"""

import argparse
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[3]
PAGE, INK = (38, 36, 42), (236, 232, 224)
SAYS = {
    "across-upper": "street across, she is on the upper sidewalk", "across-lower": "street across, she is on the lower sidewalk",
    "up": "street up, she comes from below", "up-from-above": "street up, she comes from above",
}  # fmt: skip
WAYS = {"across": ("across-upper", "across-lower"), "up": ("up", "up-from-above")}
NAMES = {"police": "police-roadblock", "army": "army-roadblock", "checkpoint": "checkpoint-booths-and-boom"}
# What is shown close, three times as large: the capture and the part of it, in pixels of the screen.
CLOSE = {
    "police-roadblock-close-street-up": ("police-up", (150, 60, 730, 380)), "police-roadblock-close-street-across": ("police-across-upper", (600, 220, 1000, 640)),
    "army-roadblock-close-street-up": ("army-up", (150, 20, 730, 380)), "army-roadblock-close-street-across": ("army-across-upper", (600, 220, 1000, 640)),
    "checkpoint-close-street-up": ("checkpoint-up", (150, 0, 730, 380)), "checkpoint-close-street-across": ("checkpoint-across-upper", (600, 140, 1000, 640)),
    "checkpoint-lower-booth-close-street-across": ("checkpoint-across-lower", (600, 180, 960, 480)),
}  # fmt: skip
CLIPS = {
    "boom-rises-and-comes-down-street-up": ("boom-up", (150, 0, 730, 380)), "boom-rises-and-comes-down-street-across": ("boom-across-upper", (600, 100, 960, 660)),
    "guard-steps-out-of-the-booth-and-runs-after-her": ("door-up", (150, 0, 730, 380)),
}  # fmt: skip


def font(size):
    found = sorted((ROOT / "assets").rglob("*.ttf"))
    return ImageFont.truetype(str(found[0]), size) if found else ImageFont.load_default(size)


def side_by_side(pictures, path):
    gap, head = 10, 26
    wide, high = pictures[0][1].size
    sheet = Image.new("RGB", (len(pictures) * (wide + gap) - gap, high + head), PAGE)
    draw = ImageDraw.Draw(sheet)
    for n, (says, picture) in enumerate(pictures):
        draw.text((n * (wide + gap) + 6, 4), says, INK, font(15))
        sheet.paste(picture, (n * (wide + gap), head))
    sheet.save(path, quality=90, method=6)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--shots", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    options = parser.parse_args()

    def shot(name):
        return Image.open(options.shots / f"{name}.png").convert("RGB")

    for thing, name in NAMES.items():
        for way, places in WAYS.items():
            side_by_side([(SAYS[place], shot(f"{thing}-{place}")) for place in places], options.out / f"{name}-street-{way}.webp")
    side_by_side([("the police's: she can pass on this sidewalk", shot("police_open-up")), ("the army's: she can pass on this sidewalk", shot("army_open-up"))],
                 options.out / "open-roadblocks-one-sidewalk-free.webp")  # fmt: skip
    for name, (taken, box) in CLOSE.items():
        near = shot(taken).crop(box)
        near.resize((near.width * 3, near.height * 3), Image.Resampling.NEAREST).save(options.out / f"{name}.webp", quality=85, method=6)
    for name, (taken, box) in CLIPS.items():
        frames = [Image.open(path).convert("RGB").crop(box) for path in sorted(options.shots.glob(f"{taken}-[0-9][0-9][0-9].png"))]
        for factor, suffix in ((1, ""), (3, "-close")):
            shown = [f.resize((f.width * factor, f.height * factor), Image.Resampling.NEAREST) for f in frames]
            shown[0].save(options.out / f"{name}{suffix}.webp", save_all=True, append_images=shown[1:], duration=50, loop=0, quality=60 if factor == 1 else 30, method=4)


if __name__ == "__main__":
    main()
