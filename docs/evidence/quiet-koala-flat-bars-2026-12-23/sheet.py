"""Three windows with bars, before the bars stood flat and now, on two colors of brick, at the game's size and six times as large.

    uv run python docs/evidence/quiet-koala-flat-bars-2026-12-23/sheet.py

The windows of now and the bricks are those of `art/illustrated/house-fronts/`; those of before are read from the commit
`BEFORE` with `git show`. Everything is in the game's own pixels, enlarged in hard ones. Writes `flat-bars.png` beside
itself.
"""

import io
import subprocess
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
FAMILY = "art/illustrated/house-fronts"
BEFORE = "7e08c4a6f0e22d416755b83ddcda4558ffe88a95"  # the last commit with the bars that bellied out
WINDOWS = (("lit kitchen", "window_lit_kitchen_table_bars"), ("shutters", "window_lit_shutters_bars"),
           ("burnt", "window_burnt_bars"))  # fmt: skip
BRICKS = ((176, 138, 92), (150, 84, 70))
TIMES = 6
PAPER, INK = (241, 238, 231), (40, 36, 44)


def now(name):
    return Image.open(ROOT / FAMILY / f"{name}.png").convert("RGBA")


def before(name):
    data = subprocess.run(
        ["git", "show", f"{BEFORE}:{FAMILY}/{name}.png"], cwd=ROOT, capture_output=True, check=True
    ).stdout
    return Image.open(io.BytesIO(data)).convert("RGBA")


def on_bricks(picture, color):
    wall = now("bricks").crop((0, 0, *picture.size))
    wall = ImageChops.multiply(wall, Image.new("RGBA", wall.size, (*color, 255)))
    wall.alpha_composite(picture)
    return wall.convert("RGB")


def main():
    font, small = ImageFont.load_default(24), ImageFont.load_default(20)
    wide, gap, head = 64, 16, 76
    cell = wide * TIMES
    columns = [(color, words, read) for color in BRICKS for words, read in (("before", before), ("now", now))]
    heights = [now(name).height for _title, name in WINDOWS]
    made = Image.new("RGB", (gap + len(columns) * (cell + gap), head + sum(h * (TIMES + 1) + 68 for h in heights)), PAPER)
    draw = ImageDraw.Draw(made)
    draw.text((gap, 10), "Windows with bars, before and now: six times as large, and under each at the game's size.", INK, font)
    draw.text((gap, 42), "Look at the shadow at the left of the bars: it bellied out at the foot, and now it is straight.",
              INK, font)  # fmt: skip
    y = head
    for (title, name), high in zip(WINDOWS, heights, strict=True):
        for k, (color, words, read) in enumerate(columns):
            x = gap + k * (cell + gap)
            picture = on_bricks(read(name), color)
            draw.text((x, y), f"{title}, {words}", INK, small)
            made.paste(picture.resize((cell, high * TIMES), Image.Resampling.NEAREST), (x, y + 28))
            made.paste(picture, (x, y + 36 + high * TIMES))
        y += high * (TIMES + 1) + 68
    made.save(HERE / "flat-bars.png")


if __name__ == "__main__":
    main()
