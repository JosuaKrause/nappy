"""Cuts two recordings of one walk, before and after, into one clip with the two side by side.

    uv run python clips.py --before before.mp4 --after after.mp4 --from 0.4 --to 9 --out walk.webp

Both are written by `tools/record.sh` with the same seed, spawn and walk (the README has the commands), so a moment is
the same moment in both. The middle of the picture is cut out at the size on screen, at 20 pictures a second.
"""

import argparse
import subprocess
from pathlib import Path

from PIL import Image, ImageDraw

WIDE, HIGH, RATE = 240, 200, 20
SCREEN = (1280, 720)


def frames(recording, start, end):
    """The middle of every picture of a recording between two seconds."""
    crop = f"crop={WIDE}:{HIGH}:{(SCREEN[0] - WIDE) // 2}:{(SCREEN[1] - HIGH) // 2 - 10}"
    cut = ["-ss", str(start), "-to", str(end), "-i", str(recording), "-vf", f"fps={RATE},{crop}"]
    raw = ["-f", "rawvideo", "-pix_fmt", "rgb24", "-"]
    told = subprocess.run(["ffmpeg", "-nostdin", "-v", "error", *cut, *raw], check=True, capture_output=True).stdout
    size = WIDE * HIGH * 3
    return [Image.frombytes("RGB", (WIDE, HIGH), told[at : at + size]) for at in range(0, len(told) - size + 1, size)]


def main():
    parser = argparse.ArgumentParser(
        prog="clips.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--before", type=Path, required=True, help="the recording before the change")
    parser.add_argument("--after", type=Path, required=True, help="the recording after it")
    parser.add_argument("--from", type=float, required=True, dest="start", help="the second the clip starts at")
    parser.add_argument("--to", type=float, required=True, dest="end", help="the second it ends at")
    parser.add_argument("--quality", type=int, default=40, help="of the clip's pictures (default: %(default)s)")
    parser.add_argument("--out", type=Path, required=True, help="the WebP to write")
    options = parser.parse_args()
    made = []
    for before, after in zip(
        frames(options.before, options.start, options.end),
        frames(options.after, options.start, options.end),
        strict=False,
    ):
        picture = Image.new("RGB", (WIDE * 2 + 4, HIGH), "white")
        for at, shown, word in ((0, before, "before"), (WIDE + 4, after, "after")):
            picture.paste(shown, (at, 0))
            ImageDraw.Draw(picture).text((at + 5, 3), word, fill="white", stroke_width=2, stroke_fill="black")
        made.append(picture)
    made[0].save(
        options.out,
        save_all=True,
        append_images=made[1:],
        duration=1000 // RATE,
        loop=0,
        quality=options.quality,
        method=6,
    )
    print(f"{options.out}: {len(made)} pictures, {options.out.stat().st_size} bytes")


if __name__ == "__main__":
    main()
