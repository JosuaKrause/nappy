"""clip.py <scratch> <out folder>: the sea wall today, with A and with B, one above the other, at the game's size and
twice as large, from the frames of three movie recordings of the same moments. 20 pictures a second."""

import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

scratch, out = Path(sys.argv[1]), Path(sys.argv[2])
# The wall and the water under it, west of the bridge, in the 1280x720 frame.
LEFT, TOP = 40, 478
# Ten seconds of the game's 60 frames a second, every third one.
FIRST, COUNT, STEP = 720, 600, 3
ROWS = [("today", "today: even slide, even splashes"), ("a", "A: comes to a stop, splashes surge"),
        ("b", "B: draws back a little, splashes surge")]
FONT = ImageFont.load_default(size=15)
BAR = 22
for name, wide, high, scale, quality in (("game-size", 280, 80, 1, 35), ("2x", 144, 72, 2, 35)):
    frames = []
    for number in range(FIRST, FIRST + COUNT, STEP):
        sheet = Image.new("RGB", (wide * scale, len(ROWS) * (BAR + high * scale)), (24, 24, 24))
        draw = ImageDraw.Draw(sheet)
        for row, (folder, label) in enumerate(ROWS):
            frame = Image.open(scratch / f"movie-{folder}" / f"f{number:08d}.png").convert("RGB")
            part = frame.crop((LEFT, TOP, LEFT + wide, TOP + high))
            y = row * (BAR + high * scale)
            draw.text((6, y + 3), label, fill=(255, 255, 255), font=FONT)
            sheet.paste(part.resize((wide * scale, high * scale), Image.NEAREST), (0, y + BAR))
        frames.append(sheet)
    path = out / f"water-surge-splashes-today-a-b-{name}.webp"
    # A whole picture every second: a slow fade written by its changes alone stands in blocks.
    frames[0].save(path, save_all=True, append_images=frames[1:], duration=round(1000 * STEP / 60), loop=0,
                   quality=quality, method=4, kmin=11, kmax=20)
    frames[93].save(scratch / f"still-{name}.png")
    print(path.name, path.stat().st_size, frames[0].size, len(frames))
