"""Two takes of one scene side by side, cropped round the junction, as an animated WebP and a strip of stills."""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

shots, name, first, last, out = Path(sys.argv[1]), sys.argv[2], int(sys.argv[3]), int(sys.argv[4]), Path(sys.argv[5])
BOX = (400, 210, 700, 510)
font = ImageFont.load_default(22)

def pair(i: int) -> Image.Image:
    sheet = Image.new("RGB", (930, 460), "white")
    for k, take in enumerate(("before", "after")):
        frame = Image.open(shots / f"{name}-{take}" / f"f{i:08d}.png").convert("RGB").crop(BOX).resize((460, 460), Image.Resampling.LANCZOS)
        ImageDraw.Draw(frame).rectangle((0, 0, 92, 30), fill="black")
        ImageDraw.Draw(frame).text((8, 2), take, fill="white", font=font)
        sheet.paste(frame, (k * 470, 0))
    return sheet

frames = [pair(i) for i in range(first, last)]
frames[0].save(out / f"{name}.webp", save_all=True, append_images=frames[1:], duration=33, loop=0, quality=72, method=4)
print((out / f"{name}.webp").stat().st_size)
