"""Lays two versions of a bubble's picture under each other, the earlier one on top, for the page's section
"Both versions". Takes the folder of the earlier pictures, the folder of today's and the folder to write to."""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

before, now, out = (Path(a) for a in sys.argv[1:4])
FONT = ImageFont.load_default(26)
for old in sorted(before.glob("*.webp")):
    rows = []
    for folder in (before, now):
        whole = Image.open(folder / old.name).convert("RGB")
        rows.append(whole.crop((0, 0, whole.width, whole.height // 2)))
    label = 120
    width = label + max(row.width for row in rows)
    sheet = Image.new("RGB", (width, sum(row.height for row in rows) + 10), "white")
    draw, y = ImageDraw.Draw(sheet), 0
    for row, word in zip(rows, ("before", "now"), strict=True):
        draw.text((10, y + row.height // 2 - 15), word, fill="black", font=FONT)
        sheet.paste(row, (label, y))
        y += row.height + 10
    sheet.save(out / f"both-{old.stem}.webp", quality=88, method=6)
