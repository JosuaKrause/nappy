# /// script
# requires-python = ">=3.12"
# dependencies = ["pillow==12.0.0"]
# ///
"""Puts the captures of `shots.gd` together into clips: the new water above, today's below, one round of the new water at 50 ms a picture.

    uv run --no-project clips.py --shots FOLDER --out FOLDER [--only PLACE ...] [--name WORD]

`PLACE-WORD.webp` is a part of the screen in its own pixels, `PLACE-WORD-close.webp` a smaller part twice as large, in hard pixels.
"""

import argparse
from pathlib import Path

from PIL import Image, ImageDraw

PICTURE_MS = 50
BETWEEN = 22  # px between the two halves, with the lower one's name in it
# What of a capture is kept, from its left and its upper edge, in the screen's own pixels: for the clip, and for the close one.
CUTS = {
    "bridge": ((360, 262, 1000, 640), (500, 262, 860, 552)),
    "corner": ((330, 262, 970, 640), (430, 262, 790, 552)),
}


def halves(new: Image.Image, old: Image.Image, cut: tuple[int, int, int, int], times: int) -> Image.Image:
    wide, high = (cut[2] - cut[0]) * times, (cut[3] - cut[1]) * times
    whole = Image.new("RGB", (wide, 2 * (high + BETWEEN)), (24, 24, 28))
    pen = ImageDraw.Draw(whole)
    for k, (shot, says) in enumerate(((new, "New: prerendered"), (old, "Today's"))):
        pen.text((8, k * (high + BETWEEN) + 5), says, fill=(235, 235, 235))
        whole.paste(shot.crop(cut).resize((wide, high), Image.Resampling.NEAREST), (0, k * (high + BETWEEN) + BETWEEN))
    return whole


def write(frames: list[Image.Image], path: Path, fixed: int | None) -> None:
    """The largest quality that stays under a megabyte."""
    for quality in (fixed,) if fixed else (90, 75, 60, 50, 40, 32, 25, 18, 12, 8):
        frames[0].save(path, save_all=True, append_images=frames[1:], duration=PICTURE_MS, loop=0, quality=quality, method=5)
        if path.stat().st_size < 1_000_000:
            break
    print(path.name, len(frames), "pictures", path.stat().st_size, "bytes, quality", quality)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--shots", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--only", nargs="*", choices=CUTS)
    parser.add_argument("--quality", type=int, help="this quality and whatever size it makes, for a look and not for the repository")
    parser.add_argument("--name", default="first", help="a word for this try, so that no clip shown before is written over (first)")
    asked = parser.parse_args()
    asked.out.mkdir(parents=True, exist_ok=True)
    for place in asked.only or CUTS:
        screen, close = CUTS[place]
        shots = [[Image.open(path).convert("RGB") for path in sorted(asked.shots.glob(f"{place}-{turn}-*.png"))] for turn in ("new", "old")]
        for cut, times, end in ((screen, 1, ""), (close, 2, "-close")):
            write([halves(new, old, cut, times) for new, old in zip(*shots, strict=True)], asked.out / f"{place}-{asked.name}{end}.webp", asked.quality)


if __name__ == "__main__":
    main()
