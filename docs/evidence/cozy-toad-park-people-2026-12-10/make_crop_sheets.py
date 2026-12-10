"""Builds this folder's day-12 sheets: consecutive burst frames cropped to one screen box.
Usage: python make_crop_sheets.py <burst dir> <first> <last> <out.png> <x0,y0,x1,y1> <scale>"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw
burst, first, last, out = Path(sys.argv[1]), int(sys.argv[2]), int(sys.argv[3]), Path(sys.argv[4])
box = tuple(int(v) for v in sys.argv[5].split(","))
scale = float(sys.argv[6])
nums = list(range(first, last + 1))
frames = [Image.open(burst / f"frame-{i:04d}.png").convert("RGB").crop(box) for i in nums]
w, h = int(frames[0].width * scale), int(frames[0].height * scale)
cols = 3
rows = (len(frames) + cols - 1) // cols
sheet = Image.new("RGB", (cols * (w + 6) + 6, rows * (h + 22) + 6), (30, 30, 30))
d = ImageDraw.Draw(sheet)
for n, f in enumerate(frames):
    cx, cy = 6 + (n % cols) * (w + 6), 6 + (n // cols) * (h + 22)
    sheet.paste(f.resize((w, h), Image.LANCZOS), (cx, cy + 16))
    d.text((cx, cy), f"frame {nums[n]}", fill=(230, 230, 230))
sheet.quantize(colors=256, method=Image.Quantize.MEDIANCUT).save(out, optimize=True)
