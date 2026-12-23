"""Puts the police car and the fire truck of two runs at dusk side by side, before and now.

    uv run python at_dusk.py --before DIR --now DIR --out FILE

Each folder holds `police/` and `truck/`, the pictures Godot's movie writer made at 30 a second of the runs the README
names. The top row is as large as on the screen, the row under it three times as large.
"""

import argparse
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

# For each vehicle: the picture taken and the part of the screen around it.
CUTS = {"police": (90, (432, 150, 542, 240)), "truck": (300, (110, 550, 250, 620))}
PAPER, INK = (244, 241, 234), (42, 38, 44)


def main():
    parser = argparse.ArgumentParser(prog="at_dusk.py", description=__doc__)
    parser.formatter_class = argparse.RawDescriptionHelpFormatter
    parser.add_argument("--before", type=Path, required=True, help="the runs without the change")
    parser.add_argument("--now", type=Path, required=True, help="the runs with it")
    parser.add_argument("--out", type=Path, required=True, help="the .png to write")
    options = parser.parse_args()
    cuts = [
        (f"{what}, {name}", Image.open(folder / name_of / f"f{frame:08d}.png").convert("RGB").crop(box))
        for name_of, what, (frame, box) in (
            ("police", "Police car", CUTS["police"]),
            ("truck", "Fire truck", CUTS["truck"]),
        )
        for name, folder in (("before", options.before), ("now", options.now))
    ]
    font = ImageFont.load_default(15)
    bands = []
    for times in (1, 3):
        for pair in (cuts[:2], cuts[2:]):
            shown = [(text, cut.resize((cut.width * times, cut.height * times), Image.Resampling.NEAREST))
                     for text, cut in pair]
            bands.append((times, shown))
    wide = max(sum(max(cut.width, 150) + 12 for _, cut in shown) for _, shown in bands) + 12
    high = sum(max(cut.height for _, cut in shown) + 30 for _, shown in bands) + 8
    made = Image.new("RGB", (wide, high), PAPER)
    draw, top = ImageDraw.Draw(made), 8
    for times, shown in bands:
        left = 12
        for text, cut in shown:
            draw.text((left, top), text if times == 1 else f"{text}, x{times}", font=font, fill=INK)
            made.paste(cut, (left, top + 22))
            left += max(cut.width, 150) + 12
        top += max(cut.height for _, cut in shown) + 30
    made.save(options.out, optimize=True)
    print(f"{options.out.name}: {made.width}x{made.height}, {options.out.stat().st_size / 1024:.0f} KiB")


main()
