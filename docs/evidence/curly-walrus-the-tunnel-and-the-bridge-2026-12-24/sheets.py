"""Puts the captures of `shots.gd` together: the stills as large as on the screen, some of them once three times as large, and the clips, 50 ms a
picture.

    uv run python sheets.py --shots DIR --out DIR [--clips DIR]
"""

import argparse
from pathlib import Path

from PIL import Image

STILLS = {
    "tunnel-by-day": "day-tunnel_far", "tunnel-with-a-sign": "sign-tunnel_far", "tunnel-by-night": "dusk-tunnel", "tunnel-in-the-escape": "escape-tunnel",
    "bridge-by-day": "day-bridge_far", "bridge-by-night": "dusk-bridge_far", "bridge-in-the-escape": "escape-bridge_far",
    "mountain-beside-the-tunnel": "day-mountain", "sea-wall-beside-the-bridge": "day-sea_wall",
}  # fmt: skip
CLOSE = {
    "tunnel-close": ("day-tunnel_far", (470, 235, 910, 610)), "bridge-close": ("day-bridge_far", (590, 60, 1110, 600)),
    "fence-close": ("day-fence_east", (600, 230, 810, 440)),
}  # fmt: skip
# The clips: what was captured, the first picture and one after the last, and the part of the screen.
CLIPS = {
    "clip-into-the-tunnel": ("c-tunnel", 4, 34, (520, 0, 1180, 640)), "clip-out-of-the-tunnel": ("c-tunnel", 172, 200, (520, 0, 1180, 640)),
    "clip-off-the-bridge": ("c-bridge", 18, 62, (520, 60, 1180, 720)), "clip-onto-the-bridge": ("c-bridge", 60, 90, (520, 60, 1180, 720)),
}  # fmt: skip


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--shots", type=Path, required=True)
    parser.add_argument("--clips", type=Path)
    parser.add_argument("--out", type=Path, required=True)
    options = parser.parse_args()
    for name, taken in STILLS.items():
        still = Image.open(options.shots / f"{taken}.png").convert("RGB")
        if taken in ("dusk-tunnel", "escape-tunnel"):  # at the right edge stands a street tree that has no model yet
            still = still.crop((0, 0, 1240, still.height))
        still.save(options.out / f"{name}.webp", quality=88, method=6)
    for name, (taken, box) in CLOSE.items():
        near = Image.open(options.shots / f"{taken}.png").convert("RGB").crop(box)
        near.resize((near.width * 3, near.height * 3), Image.Resampling.NEAREST).save(options.out / f"{name}.webp", quality=82, method=6)
    for name, (taken, first, last, box) in CLIPS.items() if options.clips else ():
        shown = [Image.open(options.clips / f"{taken}-{n:03d}.png").convert("RGB").crop(box) for n in range(first, last)]
        shown[0].save(options.out / f"{name}.webp", save_all=True, append_images=shown[1:], duration=50, loop=0, quality=72, method=4)


if __name__ == "__main__":
    main()
