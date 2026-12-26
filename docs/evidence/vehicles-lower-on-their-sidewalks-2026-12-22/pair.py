"""Lays the vans on a street running up at two places across their sidewalk side by side.

    uv run python pair.py DIR OUT     DIR/u0 and u9 hold `street.png` drawn in the middle and 9 px closer to the street
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

folder, out = Path(sys.argv[1]), Path(sys.argv[2])
drawn = [Image.open(folder / one / "street.png").convert("RGB") for one in ("u0", "u9")]
wide, high = drawn[0].size
box = (int(wide * 0.43), 0, int(wide * 0.835), int(high * 0.49))
width, height = box[2] - box[0], box[3] - box[1]
page = Image.new("RGB", (2 * width + 12, height + 40), (240, 236, 226))
write, font = ImageDraw.Draw(page), ImageFont.load_default(26)
for index, (one, label) in enumerate(zip(drawn, ("A: in the middle", "B: 9 px closer to the street"), strict=True)):
    write.text((index * (width + 12) + 8, 5), label, fill=(30, 30, 30), font=font)
    page.paste(one.crop(box), (index * (width + 12), 40))
page.save(out, optimize=True)
