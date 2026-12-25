"""Cut this folder's clips and sheet from a movie's pictures (Godot's --write-movie, 60 pictures a second).

usage: cut.py [-h|--help] clip FRAMES_DIR FIRST LAST OUT.mp4
       cut.py [-h|--help] sheet OUT.png FRAMES_DIR:NUMBER:LABEL...

`clip` takes every third picture and shows it for 50 ms, so the clip runs at the game's own pace.
`sheet` puts single pictures in a grid, three in a row, each under its label.
"""

import subprocess
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

STEP = 3
SIZE = (640, 360)
BAR = 26


def picture(folder: str, number: int) -> Path:
    return Path(folder) / f"frame{number:08d}.png"


def clip(folder: str, first: int, last: int, out: str) -> None:
    command = ["ffmpeg", "-y", "-loglevel", "error", "-f", "image2pipe", "-framerate", "20"]
    command += ["-i", "-", "-vf", "scale=960:-2", "-c:v", "libx264", "-crf", "24"]
    command += ["-pix_fmt", "yuv420p", "-movflags", "+faststart", out]
    with subprocess.Popen(command, stdin=subprocess.PIPE) as run:
        assert run.stdin
        for number in range(first, last + 1, STEP):
            run.stdin.write(picture(folder, number).read_bytes())
    if run.returncode:
        raise SystemExit(run.returncode)


def sheet(out: str, cells: list[str]) -> None:
    rows = (len(cells) + 2) // 3
    page = Image.new("RGB", (SIZE[0] * 3, (SIZE[1] + BAR) * rows), (30, 30, 30))
    draw = ImageDraw.Draw(page)
    for i, cell in enumerate(cells):
        folder, number, label = cell.split(":", 2)
        x, y = i % 3 * SIZE[0], i // 3 * (SIZE[1] + BAR)
        page.paste(Image.open(picture(folder, int(number))).convert("RGB").resize(SIZE), (x, y + BAR))
        draw.text((x + 8, y + 3), label, font=ImageFont.load_default(size=18), fill="white")
    page.save(out, optimize=True)


def main(argv: list[str]) -> int:
    if "-h" in argv or "--help" in argv:
        print(__doc__)
        return 0
    if len(argv) == 5 and argv[0] == "clip":
        clip(argv[1], int(argv[2]), int(argv[3]), argv[4])
    elif len(argv) >= 3 and argv[0] == "sheet":
        sheet(argv[1], argv[2:])
    else:
        print(__doc__, file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
