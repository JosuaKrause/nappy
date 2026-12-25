"""Lays the two ground-floor windows of the three captures side by side, each four times as large in hard pixels.

Run it from the repository's root:

    uv run --with pillow python docs/evidence/quiet-koala-fire-flat-bars-2026-12-23/sheet.py
"""

from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
# The row that is made here: the capture of now with what differs from the one before painted over.
MARKED = "marked"
# Where the two barred windows nearest the door stand on a capture, left and right of it, in the capture's pixels.
WINDOWS = ((310, 148, 392, 244), (696, 148, 778, 244))
ROWS = (
    ("before.png", "burning, before"),
    ("now.png", "burning, now"),
    (MARKED, "burning, now: what changed, in green"),
    ("burnt.png", "burnt, the day after"),
)
# A pixel is marked where a color channel of it moved by more than this, of 255.
MARK_OVER = 4
TIMES = 4
GAP = 12
LABEL = 40


def marked() -> Image.Image:
    before = Image.open(HERE / "before.png").convert("RGB")
    now = Image.open(HERE / "now.png").convert("RGB")
    red, green, blue = ImageChops.difference(before, now).split()
    most = ImageChops.lighter(ImageChops.lighter(red, green), blue)
    now.paste((0, 255, 0), mask=most.point([255 if value > MARK_OVER else 0 for value in range(256)]))
    return now


def main() -> None:
    font = ImageFont.load_default(size=26)
    wide = WINDOWS[0][2] - WINDOWS[0][0]
    high = WINDOWS[0][3] - WINDOWS[0][1]
    size = (GAP + len(WINDOWS) * (wide * TIMES + GAP), GAP + len(ROWS) * (LABEL + high * TIMES + GAP))
    sheet = Image.new("RGB", size, (32, 32, 36))
    draw = ImageDraw.Draw(sheet)
    top = GAP
    for name, label in ROWS:
        shot = marked() if name == MARKED else Image.open(HERE / name).convert("RGB")
        draw.text((GAP, top + 4), label, font=font, fill=(240, 240, 240))
        for column, box in enumerate(WINDOWS):
            crop = shot.crop(box).resize((wide * TIMES, high * TIMES), Image.Resampling.NEAREST)
            sheet.paste(crop, (GAP + column * (wide * TIMES + GAP), top + LABEL))
        top += LABEL + high * TIMES + GAP
    sheet.save(HERE / "barred-windows.png", optimize=True)


if __name__ == "__main__":
    main()
