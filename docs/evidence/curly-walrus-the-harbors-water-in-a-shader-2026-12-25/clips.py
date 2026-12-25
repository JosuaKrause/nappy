# /// script
# requires-python = "==3.14.*"
# dependencies = ["pillow==12.0.0"]
# ///
"""Puts the captures of `shots.gd` together into a clip: the live water above, the prerendered first round in the middle, today's below, at
50 ms a picture, in the screen's own pixels.

    uv run --no-project clips.py --shots FOLDER --out FILE.webp --place PLACE [--cut LEFT TOP RIGHT BOTTOM] [--times N] [--only live]
"""

import argparse
from pathlib import Path

from PIL import Image, ImageDraw

PICTURE_MS = 50
BETWEEN = 20  # px over each part, with its name in it
NAMES = {"live": "New: worked out live in a shader, splash along the wall", "pre": "First round: prerendered", "old": "Today's"}


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--shots", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--place", required=True)
    parser.add_argument("--cut", type=int, nargs=4, default=(460, 272, 920, 530))
    parser.add_argument("--times", type=int, default=1)
    parser.add_argument("--only", nargs="+", choices=NAMES, default=list(NAMES))
    asked = parser.parse_args()
    left, top, right, bottom = asked.cut
    wide, high = (right - left) * asked.times, (bottom - top) * asked.times
    shots = {turn: sorted(asked.shots.glob(f"{asked.place}-{turn}-*.png")) for turn in asked.only}
    frames = []
    for n in range(len(shots[asked.only[0]])):
        whole = Image.new("RGB", (wide, len(shots) * (high + BETWEEN)), (24, 24, 28))
        pen = ImageDraw.Draw(whole)
        for i, (turn, paths) in enumerate(shots.items()):
            pen.text((8, i * (high + BETWEEN) + 4), NAMES[turn], fill=(235, 235, 235))
            part = Image.open(paths[n]).convert("RGB").crop((left, top, right, bottom))
            whole.paste(part.resize((wide, high), Image.Resampling.NEAREST), (0, i * (high + BETWEEN) + BETWEEN))
        frames.append(whole)
    for quality in (90, 75, 60, 50, 40, 32, 25, 18, 12):
        frames[0].save(asked.out, save_all=True, append_images=frames[1:], duration=PICTURE_MS, loop=0, quality=quality, method=5)
        if asked.out.stat().st_size < 1_000_000:
            break
    print(asked.out.name, len(frames), "pictures", asked.out.stat().st_size, "bytes, quality", quality)


if __name__ == "__main__":
    main()
