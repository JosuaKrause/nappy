"""Lays captures of the running game from before and after her new pictures next to each other.

    uv run python in_game.py --captures DIR --out DIR

The folder of captures holds `before.png` and `after.png`, the stills of `tools/shot.sh`, and `before-burst/` and
`after-burst/`, the folders of the two bursts with their `burst.json`. The README has the commands. A still is a window
of 1280 by 720 and a burst one of 640 by 360, where one pixel of her pictures is one pixel of the screen. Nothing is
changed but the size, in hard pixels.
"""

import argparse
import json
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

HARD = Image.Resampling.NEAREST
PAPER, INK = "#efe9dd", "#1c1a1e"
WHO = ("before", "after")
# The part of a burst's picture that is shown, and that of a still in the same pixels, where she stands further left.
NEAR, STOOD = (265, 125, 375, 195), (245, 125, 355, 195)
TIMES = 6  # how much a burst's pixel is enlarged in the picture, and half of it a still's
# What is shown of the bursts: the words, and the numbers of the frame before and after that show the same step.
STEPS = (("walking east", 12, 12), ("running east", 15, 15), ("walking west", 22, 22), ("running west", 32, 32))
WIDE, LARGE, RATE = (250, 125, 390, 205), 4, 12  # the clip: the part shown, its enlargement, pictures a second


def words(page, at, said, size=22):
    ImageDraw.Draw(page).text(at, said, fill=INK, font=ImageFont.load_default(size))


def near(picture, box, times):
    shown = picture.convert("RGB").crop(box)
    return shown.resize((round(shown.width * times), round(shown.height * times)), HARD)


def picture(captures, path):
    """Standing from the stills and then a step of each gait each way from the bursts, before and after."""
    margin, gap, head = 16, 12, 32
    wide, high = (NEAR[2] - NEAR[0]) * TIMES, (NEAR[3] - NEAR[1]) * TIMES
    rows = [("standing", [near(Image.open(captures / f"{who}.png"), [2 * v for v in STOOD], TIMES / 2) for who in WHO])]
    for said, *frames in STEPS:
        shown = [captures / f"{who}-burst" / f"frame-{frame:04d}.png" for who, frame in zip(WHO, frames, strict=True)]
        rows.append((said, [near(Image.open(file), NEAR, TIMES) for file in shown]))
    page = Image.new("RGB", (2 * (margin + wide) + gap, 8 + len(rows) * (head + high) + margin), PAPER)
    for row, (said, pair) in enumerate(rows):
        for column, (who, shown) in enumerate(zip(WHO, pair, strict=True)):
            at = (margin + column * (wide + gap), 8 + row * (head + high))
            words(page, at, f"{who.capitalize()}, {said}")
            page.paste(shown, (at[0], at[1] + head - 4))
    page.quantize(256, dither=Image.Dither.NONE).save(path, optimize=True)


def clip(captures, path):
    """The two bursts side by side on one clock: at each moment the last frame that either had taken by then."""
    margin, gap, head = 10, 8, 28
    wide, high = (WIDE[2] - WIDE[0]) * LARGE, (WIDE[3] - WIDE[1]) * LARGE
    taken = [json.loads((captures / f"{who}-burst" / "burst.json").read_text())["frames"] for who in WHO]
    last = min(frames[-1]["elapsed_seconds"] for frames in taken)
    shown = []
    for tick in range(int(last * RATE) + 1):
        page = Image.new("RGB", (2 * (margin + wide) + gap, head + high + margin), PAPER)
        for column, (who, frames) in enumerate(zip(WHO, taken, strict=True)):
            now = [frame for frame in frames if frame["elapsed_seconds"] <= tick / RATE] or frames[:1]
            x = margin + column * (wide + gap)
            words(page, (x, 1), who.capitalize(), 18)
            page.paste(near(Image.open(captures / f"{who}-burst" / now[-1]["file"]), WIDE, LARGE), (x, head))
        shown.append(page)
    shown[0].save(
        path, save_all=True, append_images=shown[1:], duration=round(1000 / RATE), loop=0, quality=70, method=6
    )


def main():
    parser = argparse.ArgumentParser(
        prog="in_game.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--captures", type=Path, required=True, help="the folder with the stills and the bursts")
    parser.add_argument("--out", type=Path, required=True, help="the folder the picture and the clip go to")
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    picture(options.captures, options.out / "in-game.png")
    clip(options.captures, options.out / "in-game.webp")


if __name__ == "__main__":
    main()
