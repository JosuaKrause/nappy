"""Contact sheet of one animation burst: frames `first`, `first + step`, ... cropped around her and the
bubble over her head, re-saved as one 256-colour PNG (PIL fast octree, no dither), which is not the
game's own output. Usage: make-sheet.py <burst folder> <out.png> [first=1] [step=3] [count=12]"""
import sys
from pathlib import Path

from PIL import Image

CROP = (360, 140, 860, 460)
SCALE = 0.75
COLUMNS = 4


def main(argv: list[str]) -> None:
    burst, out = Path(argv[1]), Path(argv[2])
    first = int(argv[3]) if len(argv) > 3 else 1
    step = int(argv[4]) if len(argv) > 4 else 3
    count = int(argv[5]) if len(argv) > 5 else 12
    frames = []
    for i in range(count):
        path = burst / f"frame-{first + i * step:04d}.png"
        if not path.exists():
            break
        image = Image.open(path).convert("RGB").crop(CROP)
        frames.append(image.resize((int(image.width * SCALE), int(image.height * SCALE))))
    width, height = frames[0].size
    rows = (len(frames) + COLUMNS - 1) // COLUMNS
    sheet = Image.new("RGB", (width * COLUMNS, height * rows), "black")
    for index, frame in enumerate(frames):
        sheet.paste(frame, ((index % COLUMNS) * width, (index // COLUMNS) * height))
    sheet.quantize(colors=256, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE).save(out, optimize=True)


if __name__ == "__main__":
    main(sys.argv)
