"""Composes this folder's pictures from three bursts of the game: `compose.py TODAY NEW EIGHT OUT`,
each of the first three a burst's folder. Run with `uv run --with pillow python compose.py ...`."""

import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

FONT = ImageFont.load_default(18)
INK, PAPER = "white", (24, 24, 28)
BAR = 26
# Frame numbers of one moment in each burst, matched by the water's own picture well below the wall.
MOMENTS = [(1, 1), (8, 8), (14, 14), (27, 26)]
TIMES = ["0.0 s", "0.8 s", "1.5 s", "2.9 s"]


def frame(folder: str, number: int) -> Image.Image:
    return Image.open(Path(folder) / f"frame-{number:04d}.png").convert("RGB")


def cut(picture: Image.Image, box: tuple[int, int, int, int], scale: int) -> Image.Image:
    part = picture.crop(box)
    return part.resize((part.width * scale, part.height * scale), Image.Resampling.NEAREST)


def grid(rows: list[tuple[str, list[Image.Image]]], heads: list[str]) -> Image.Image:
    """Rows of pictures, each under its own title, with `heads` over the columns."""
    wide, high = rows[0][1][0].size
    gap = 6
    top = BAR if heads else 0
    sheet = Image.new("RGB", (len(rows[0][1]) * (wide + gap) - gap, top + len(rows) * (high + BAR + gap)), PAPER)
    draw = ImageDraw.Draw(sheet)
    for column, head in enumerate(heads):
        draw.text((column * (wide + gap) + 4, 2), head, INK, FONT)
    for number, (title, pictures) in enumerate(rows):
        y = top + number * (high + BAR + gap)
        draw.text((4, y + 2), title, INK, FONT)
        for column, picture in enumerate(pictures):
            sheet.paste(picture, (column * (wide + gap), y + BAR))
    return sheet


def main() -> None:
    today, new, eight, out = sys.argv[1:]
    was, now = "Today: only the white goes up", "New: the whole water goes up"
    for name, box, scale in (
        ("four-moments-game-size.png", (20, 455, 340, 575), 1),
        ("four-moments-3x.png", (180, 490, 340, 550), 3),
    ):
        rows = [
            (was, [cut(frame(today, a), box, scale) for a, _ in MOMENTS]),
            (now, [cut(frame(new, b), box, scale) for _, b in MOMENTS]),
        ]
        grid(rows, TIMES).save(Path(out) / name, optimize=True)
    box = (0, 470, 350, 560)
    rows = [
        ("A: up to an eighth of a tile (built)", [cut(frame(new, 10), box, 3)]),
        ("B: up to a quarter of a tile", [cut(frame(eight, 9), box, 3)]),
    ]
    grid(rows, []).save(Path(out) / "question-how-high.png", optimize=True)
    clip = []
    for number in range(1, 27):
        box = (0, 470, 350, 560)
        pair = [
            (was, [cut(frame(today, number), box, 2)]),
            (now, [cut(frame(new, number), box, 2)]),
        ]
        clip.append(grid(pair, []).quantize(64, dither=Image.Dither.NONE))
    clip[0].save(Path(out) / "water-rises.gif", save_all=True, append_images=clip[1:], duration=110, loop=0)


if __name__ == "__main__":
    main()
