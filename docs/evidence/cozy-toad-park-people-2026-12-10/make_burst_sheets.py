"""Builds this folder's burst sheets from the two windowed bursts its README names.
Usage: python make_burst_sheets.py <burst dir> <first> <last> <step> <out.png>"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw


def main() -> None:
    burst, first, last, step, out = (Path(sys.argv[1]), int(sys.argv[2]), int(sys.argv[3]),
                                     int(sys.argv[4]), Path(sys.argv[5]))
    numbers = list(range(first, last + 1, step))
    frames = [Image.open(burst / f"frame-{i:04d}.png").convert("RGB") for i in numbers]
    scale = 0.3
    w, h = int(frames[0].width * scale), int(frames[0].height * scale)
    columns = 3
    rows = (len(frames) + columns - 1) // columns
    sheet = Image.new("RGB", (columns * (w + 6) + 6, rows * (h + 22) + 6), (30, 30, 30))
    draw = ImageDraw.Draw(sheet)
    for n, frame in enumerate(frames):
        cx, cy = 6 + (n % columns) * (w + 6), 6 + (n // columns) * (h + 22)
        sheet.paste(frame.resize((w, h), Image.LANCZOS), (cx, cy + 16))
        draw.text((cx, cy), f"frame {numbers[n]}", fill=(230, 230, 230))
    sheet.quantize(colors=256, method=Image.Quantize.MEDIANCUT).save(out, optimize=True)


if __name__ == "__main__":
    main()
