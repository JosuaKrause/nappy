"""Puts the captures of `shots.gd` together: the stills as large as on the screen, two of them once three times as large, and the clips, 50 ms a
picture, in the game's own pixels.

    uv run python sheets.py --shots DIR --clips DIR --out DIR
"""

import argparse
from pathlib import Path

from PIL import Image

STILLS = {
    "tunnel-by-day": "day-tunnel_far", "tunnel-at-dusk": "dusk-tunnel_far", "tunnel-in-the-escape": "escape-tunnel",
    "bridge-by-day": "day-bridge", "bridge-at-dusk": "dusk-bridge", "bridge-in-the-escape": "escape-bridge_far",
    "last-picture-on-the-bridge": "escape-last_of_the_bridge", "mountainside": "day-mountain", "quay-by-day": "day-sea_wall", "quay-at-dusk": "dusk-sea_wall",
    "corner-north-west": "day-corner_nw", "corner-south-east": "day-corner_se",
}  # fmt: skip
CLOSE = {"both-plates-close": (("day-tunnel_far", (700, 270, 960, 330)), ("day-bridge", (716, 640, 976, 700)))}
# The clips: what was captured, the first picture and one after the last, and the part of the screen.
CLIPS = {
    "clip-cars-at-the-tunnel": ("c-tunnel", 0, 62, (520, 0, 1180, 640)), "clip-cars-at-the-bridge": ("c-bridge", 27, 75, (520, 60, 1180, 720)),
    "clip-along-the-mountain": ("c-along_the_mountain", 26, 60, (0, 0, 1280, 720)), "clip-along-the-quay": ("c-along_the_quay", 28, 60, (0, 0, 1280, 720)),
    "clip-out-by-the-tunnel": ("e-out_by_the_tunnel", 0, 13, (320, 0, 960, 720)), "clip-out-by-the-bridge": ("e-out_by_the_bridge", 0, 80, (320, 0, 960, 720)),
}  # fmt: skip


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--shots", type=Path, required=True)
    parser.add_argument("--clips", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    options = parser.parse_args()
    for name, taken in STILLS.items():
        Image.open(options.shots / f"{taken}.png").convert("RGB").save(options.out / f"{name}.webp", quality=88, method=6)
    for name, parts in CLOSE.items():
        near = [Image.open(options.shots / f"{taken}.png").convert("RGB").crop(box) for taken, box in parts]
        both = Image.new("RGB", (near[0].width, near[0].height + near[1].height))
        both.paste(near[0], (0, 0))
        both.paste(near[1], (0, near[0].height))
        both.resize((both.width * 3, both.height * 3), Image.Resampling.NEAREST).save(options.out / f"{name}.webp", quality=88, method=6)
    for name, (taken, first, last, box) in CLIPS.items():
        shown = [Image.open(options.clips / f"{taken}-{n:03d}.png").convert("RGB").crop(box) for n in range(first, last)]
        shown = [one.resize((one.width // 2, one.height // 2), Image.Resampling.NEAREST) for one in shown]
        shown[0].save(options.out / f"{name}.webp", save_all=True, append_images=shown[1:], duration=50, loop=0, quality=72, method=4)


if __name__ == "__main__":
    main()
