# /// script
# requires-python = ">=3.12"
# dependencies = ["pillow==12.0.0"]
# ///
"""Puts the captures of `tests/probes/curly_walrus_the_burst_water_main_in_the_game.gd` together into the clips and the sheet of dusk.

    uv run clips.py --shots FOLDER --out FOLDER
"""

import argparse
from pathlib import Path

from PIL import Image

# What of a capture is kept, from its left and its upper edge: the water and her before it, in the screen's own pixels.
CUTS = {
    "across-upper": (180, 0, 900, 720),
    "across-lower": (180, 0, 900, 720),
    "up": (80, 0, 800, 720),
    "up-from-above": (480, 0, 1200, 720),
    "paved-across-upper": (180, 0, 900, 720),
    "paved-across-lower": (180, 0, 900, 720),
    "paved-up": (160, 0, 880, 720),
    "paved-up-from-above": (400, 0, 1120, 720),
}
DUSK = ("across-upper", "up", "paved-across-upper", "paved-up")
RIVER = 462  # the row of the screen where the quay's wall begins in the capture beside the shore


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--shots", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    asked = parser.parse_args()
    for place, box in CUTS.items():
        frames = [Image.open(path).convert("RGB").crop(box) for path in sorted(asked.shots.glob(f"{place}-0*.png"))]
        if not frames:
            continue
        if place == "paved-across-lower":  # the river moves at a pace of its own and would jump at the seam: here it stands still
            for frame in frames[1:]:
                frame.paste(frames[0].crop((0, RIVER, *frames[0].size)), (0, RIVER))
        path = asked.out / f"{place}.webp"
        for quality in range(82, 9, -8):
            frames[0].save(path, save_all=True, append_images=frames[1:], duration=50, loop=0, quality=quality, method=6)
            if path.stat().st_size < 1_000_000:
                break
        print(path.name, len(frames), "pictures", path.stat().st_size, "bytes, quality", quality)
    dusk = [Image.open(asked.shots / f"{place}-dusk-0005.png").convert("RGB").crop(CUTS[place]) for place in DUSK]
    sheet = Image.new("RGB", (1450, 1450), (38, 36, 42))
    for n, picture in enumerate(dusk):
        sheet.paste(picture, (n % 2 * 730, n // 2 * 730))
    sheet.save(asked.out / "dusk.webp", quality=88, method=6)


if __name__ == "__main__":
    main()
