"""Lays the pair of moving vans on a street running across at four heights on its sidewalks, side by side.

    uv run python heights.py DIR OUT     DIR/o0, o6, o12 and o18 hold `street.png` drawn that many px lower
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

folder, out = Path(sys.argv[1]), Path(sys.argv[2])
labels = {0: "A: today's rule, the middle", 6: "B: 6 px lower", 12: "C: 12 px lower", 18: "D: 18 px lower"}
drawn = [Image.open(folder / f"o{low}" / "street.png").convert("RGB") for low in labels]
wide, high = drawn[0].size
box = (0, int(high * 0.33), int(wide * 0.52), int(high * 0.93))
width, height = box[2] - box[0], box[3] - box[1]
page = Image.new("RGB", (2 * width + 12, 2 * (height + 44)), (240, 236, 226))
write, font = ImageDraw.Draw(page), ImageFont.load_default(26)
for index, (one, label) in enumerate(zip(drawn, labels.values(), strict=True)):
    x, y = index % 2 * (width + 12), index // 2 * (height + 44)
    write.text((x + 8, y + 6), label, fill=(30, 30, 30), font=font)
    page.paste(one.crop(box), (x, y + 40))
page.save(out, optimize=True)
