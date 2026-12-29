# /// script
# requires-python = ">=3.12"
# dependencies = ["pillow==12.0.0"]
# ///
"""Puts the captures of `shots.gd` together into clips: one round of the water, 48 pictures of 50 ms.

    uv run clips.py --shots FOLDER --out FOLDER [--only PLACE ...]

`PLACE.webp` is a part of the screen in its own pixels, `PLACE-close.webp` the hole and her beside it, twice as large, in hard pixels.
"""

import argparse
from pathlib import Path

from PIL import Image

PICTURE_MS = 50
# What of a capture is kept, from its left and its upper edge, in the screen's own pixels: for the clip, and for the close one.
CUTS = {
    "across-upper": ((500, 0, 1220, 720), (615, 200, 1135, 720)),
    "across-lower": ((500, 0, 1220, 720), (615, 0, 1135, 520)),
    "up": ((120, 0, 840, 720), (240, 0, 760, 520)),
    "up-from-above": ((480, 0, 1200, 720), (560, 200, 1080, 720)),
}


def write(frames: list[Image.Image], path: Path) -> None:
    """The largest quality that stays under a megabyte."""
    for quality in range(90, 9, -8):
        frames[0].save(path, save_all=True, append_images=frames[1:], duration=PICTURE_MS, loop=0, quality=quality, method=6)
        if path.stat().st_size < 1_000_000:
            break
    print(path.name, len(frames), "pictures", path.stat().st_size, "bytes, quality", quality)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--shots", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--only", nargs="*", choices=CUTS)
    asked = parser.parse_args()
    for place in asked.only or CUTS:
        screen, close = CUTS[place]
        shots = [Image.open(path).convert("RGB") for path in sorted(asked.shots.glob(f"{place}-0*.png"))]
        write([shot.crop(screen) for shot in shots], asked.out / f"{place}.webp")
        near = [shot.crop(close) for shot in shots]
        write([shot.resize((shot.width * 2, shot.height * 2), Image.Resampling.NEAREST) for shot in near], asked.out / f"{place}-close.webp")


if __name__ == "__main__":
    main()
