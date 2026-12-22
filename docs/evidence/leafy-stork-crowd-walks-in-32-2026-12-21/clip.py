"""Cuts two recordings of one street into one clip, the crowd before above and the new walk below it.

    uv run python clip.py --before DIR --after DIR --from 420 --to 540 --box 60,440,700,560 --out walk-sideways.webp

Both folders hold the pictures of Godot's movie writer (`frame%08d.png`), 60 a second, of runs with the same flags, so a
number is the same moment in both. A recording draws nothing between two ticks, so every other picture is the one before
it again and is left out: 30 a second, shown for 33, 33 and 34 ms in turn. `--box` is the part of the screen shown.
"""

import argparse
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

SHOWN = (33, 33, 34)
HEAD = 24


def main():
    parser = argparse.ArgumentParser(prog="clip.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--before", type=Path, required=True, help="the frames of the game before")
    parser.add_argument("--after", type=Path, required=True, help="the frames of the new walk")
    parser.add_argument("--from", type=int, required=True, dest="start", help="the first frame")
    parser.add_argument("--to", type=int, required=True, dest="end", help="the last frame")
    parser.add_argument("--box", required=True, help="left,top,right,bottom on the screen")
    parser.add_argument("--beside", action="store_true", help="before on the left and after on the right")
    parser.add_argument("--slower", type=int, default=1, help="how many times as long each picture is shown (1)")
    parser.add_argument("--larger", type=int, default=1, help="how many times as large, in hard pixels (1)")
    parser.add_argument("--quality", type=int, default=60, help="of the clip's pictures (60)")
    parser.add_argument("--out", type=Path, required=True, help="the WebP to write")
    options = parser.parse_args()
    box = tuple(int(side) for side in options.box.split(","))
    wide, high = (box[2] - box[0]) * options.larger, (box[3] - box[1]) * options.larger
    step = (wide + 8, 0) if options.beside else (0, high + HEAD)
    made = []
    for n in range(options.start, options.end + 1, 2):
        page = Image.new("RGB", (wide + step[0], high + HEAD + step[1]), "#efe9dd")
        for turn, (folder, said) in enumerate(((options.before, "Today: 8 pictures"), (options.after, "New: 32 pictures"))):
            x, y = turn * step[0], turn * step[1]
            shown = Image.open(folder / f"frame{n:08d}.png").convert("RGB").crop(box)
            page.paste(shown.resize((wide, high), Image.Resampling.NEAREST), (x, y + HEAD))
            ImageDraw.Draw(page).text((x + 6, y + 2), said, fill="#1c1a1e", font=ImageFont.load_default(16))
        made.append(page)
    times = [SHOWN[n % 3] * options.slower for n in range(len(made))]
    made[0].save(options.out, save_all=True, append_images=made[1:], duration=times, loop=0, quality=options.quality, method=6)
    print(f"{options.out}: {len(made)} pictures, {options.out.stat().st_size} bytes")


if __name__ == "__main__":
    main()
