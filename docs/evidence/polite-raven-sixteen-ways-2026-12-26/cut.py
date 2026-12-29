"""Lays two recordings of one steered walk, eight ways and sixteen, side by side as one clip.

    uv run python cut.py --before DIR --after DIR --from N --to N --out turn.clip.webp [--step 2]

Run from the repository root. The folders hold what `--write-movie f.png --fixed-fps 60` wrote, 60 pictures a second. Every
`--step`th is kept and shown for as long as it stood in the game, so the clip runs at the game's own pace. The box is the middle of
the screen at the size on screen.
"""

import argparse
from pathlib import Path

from PIL import Image

BOX = (460, 190, 820, 530)


def main():
    parser = argparse.ArgumentParser(prog="cut.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--before", type=Path, required=True)
    parser.add_argument("--after", type=Path, required=True)
    parser.add_argument("--from", dest="start", type=int, required=True, help="the first picture")
    parser.add_argument("--to", type=int, required=True, help="the last picture")
    parser.add_argument("--step", type=int, default=2, help="keep every so many (2: 30 a second)")
    parser.add_argument("--quality", type=int, default=60)
    parser.add_argument("--out", type=Path, required=True)
    options = parser.parse_args()
    wide, high = BOX[2] - BOX[0], BOX[3] - BOX[1]
    made = []
    for n in range(options.start, options.to + 1, options.step):
        pair = Image.new("RGB", (2 * wide + 6, high), (255, 255, 255))
        for side, folder in enumerate((options.before, options.after)):
            with Image.open(folder / f"f{n:08d}.png") as picture:
                pair.paste(picture.convert("RGB").crop(BOX), (side * (wide + 6), 0))
        made.append(pair)
    # Whole ms that add up to the game's time: 33, 33, 34.
    ends = [round(1000 * options.step * (i + 1) / 60) for i in range(len(made))]
    times = [end - start for start, end in zip([0, *ends], ends, strict=False)]
    made[0].save(options.out, "WEBP", save_all=True, append_images=made[1:], duration=times, loop=0, quality=options.quality, method=6)
    print(f"{options.out}: {len(made)} pictures, {ends[-1]} ms, {options.out.stat().st_size} bytes")


if __name__ == "__main__":
    main()
