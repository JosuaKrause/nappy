"""Cut this folder's clip and sheet from door bursts (`tests/probes/misty_llama_door_burst.tscn`).

usage: cut.py [-h|--help] clip BEFORE_DIR NOW_DIR OUT.webp
       cut.py [-h|--help] sheet OUT.png BURST_DIR...

`clip` puts two bursts side by side, the doorway cut out of each and three times its size, one
picture to a tick at the game's speed. `sheet` gives one row to each burst: the last picture of the
open beat and the first one she is in.
"""

import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

# The doorway and the steps below it, in the burst's 1280x720 pictures.
BOX = (550, 230, 730, 450)
SCALE = 3
SIZE = ((BOX[2] - BOX[0]) * SCALE, (BOX[3] - BOX[1]) * SCALE)
BAR = 44
GAP = 12
# The burst's last picture of the open beat, and the next, the first one she is in.
LAST_OPEN, FIRST_OUT = 32, 33


def doorway(path: Path) -> Image.Image:
    return Image.open(path).convert("RGB").crop(BOX).resize(SIZE, Image.Resampling.NEAREST)


def side_by_side(tiles: list[Image.Image], labels: list[str]) -> Image.Image:
    width = SIZE[0] * len(tiles) + GAP * (len(tiles) - 1)
    sheet = Image.new("RGB", (width, SIZE[1] + BAR), (30, 30, 30))
    draw = ImageDraw.Draw(sheet)
    for i, (tile, label) in enumerate(zip(tiles, labels, strict=True)):
        x = i * (SIZE[0] + GAP)
        sheet.paste(tile, (x, BAR))
        draw.text((x + 12, 6), label, font=ImageFont.load_default(size=28), fill="white")
    return sheet


def clip(before: Path, now: Path, out: str) -> None:
    names = sorted(p.name for p in before.glob("frame-*.png") if (now / p.name).exists())
    frames = [
        side_by_side([doorway(before / n), doorway(now / n)], ["before", "now"]) for n in names
    ]
    # A tick is a sixtieth of a second; the first and last pictures are held so the loop can be read.
    durations = [600] + [17] * (len(frames) - 2) + [1500]
    frames[0].save(
        out, save_all=True, append_images=frames[1:], duration=durations, loop=0, quality=80
    )


def sheet(out: str, bursts: list[Path]) -> None:
    rows = [
        side_by_side(
            [doorway(b / f"frame-{i:04d}.png") for i in (LAST_OPEN, FIRST_OUT)],
            ["door open", "the next picture"],
        )
        for b in bursts
    ]
    page = Image.new("RGB", (rows[0].width, sum(r.height + GAP for r in rows) - GAP), (30, 30, 30))
    y = 0
    for row in rows:
        page.paste(row, (0, y))
        y += row.height + GAP
    page.save(out, optimize=True)


def main(argv: list[str]) -> int:
    if "-h" in argv or "--help" in argv:
        print(__doc__)
        return 0
    if len(argv) == 4 and argv[0] == "clip":
        clip(Path(argv[1]), Path(argv[2]), argv[3])
    elif len(argv) >= 3 and argv[0] == "sheet":
        sheet(argv[1], [Path(a) for a in argv[2:]])
    else:
        print(__doc__, file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
