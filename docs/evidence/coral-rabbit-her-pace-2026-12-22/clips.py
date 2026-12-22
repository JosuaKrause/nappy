"""Cuts two recordings of one script into one clip: the game before and the game now, side by side.

    uv run python clips.py --before DIR --after DIR --from 24 --to 390 --box 0,120,1280,560 --stack --out sideways.webp

Both folders hold the pictures of Godot's movie writer (`frame%08d.png`), 60 a second. A recording draws nothing between
two ticks, so every other picture is the one before it again and is left out: 30 a second, shown for 33, 33 and 34 ms in
turn, which is the game's own speed. `--box` is the part of the screen shown, `--size` how large it is shown.
"""

import argparse
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

SHOWN = (33, 33, 34)
GAP, HEAD = 8, 24


def main() -> None:
    parser = argparse.ArgumentParser(
        prog="clips.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--before", type=Path, required=True, help="the frames of the game before")
    parser.add_argument("--after", type=Path, required=True, help="the frames of the game now")
    parser.add_argument("--from", type=int, required=True, dest="start", help="the first frame")
    parser.add_argument("--to", type=int, required=True, dest="end", help="the last frame")
    parser.add_argument("--box", required=True, help="left,top,right,bottom on the screen")
    parser.add_argument("--size", type=float, default=0.5, help="how large the box is shown (0.5)")
    parser.add_argument("--stack", action="store_true", help="one above the other in place of side by side")
    parser.add_argument("--says", default="", help="FRAME:WORD,... what she does from each frame on")
    parser.add_argument("--quality", type=int, default=40, help="of the clip's pictures (40)")
    parser.add_argument("--out", type=Path, required=True, help="the WebP to write")
    options = parser.parse_args()
    box = tuple(int(side) for side in options.box.split(","))
    wide, high = round((box[2] - box[0]) * options.size), round((box[3] - box[1]) * options.size)
    says = [(int(part.split(":")[0]), part.split(":")[1]) for part in options.says.split(",") if part]
    made = []
    for n in range(options.start, options.end + 1, 2):
        does = next((f", {word}" for frame, word in reversed(says) if n >= frame), "")
        step = (0, high + HEAD) if options.stack else (wide + GAP, 0)
        page = Image.new("RGB", (wide + step[0], high + HEAD + step[1]), "#efe9dd")
        for place, (folder, said) in enumerate(((options.before, "Before"), (options.after, "Now"))):
            x, y = step[0] * place, step[1] * place
            shown = Image.open(folder / f"frame{n:08d}.png").convert("RGB").crop(box)
            page.paste(shown.resize((wide, high), Image.Resampling.LANCZOS), (x, y + HEAD))
            ImageDraw.Draw(page).text((x + 6, y + 2), said + does, fill="#1c1a1e", font=ImageFont.load_default(16))
        made.append(page)
    times = [SHOWN[n % 3] for n in range(len(made))]
    made[0].save(
        options.out, save_all=True, append_images=made[1:], duration=times, loop=0, quality=options.quality, method=6
    )
    print(f"{options.out}: {made[0].size}, {len(made)} pictures, {options.out.stat().st_size} bytes")


if __name__ == "__main__":
    main()
