"""Puts the captures of `in_the_game.gd` (`CLIP=boom`) together: a street running up beside one running across, as a sheet of the boom shut, half
up and up, and as a clip at the game's own pace, 50 ms a picture.

    uv run python boom_in_the_game.py --up "DIR/checkpoint_gate-3-up-4" --across "DIR/checkpoint_gate-3-across-3" --out DIR
"""

import argparse
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

BOXES = {"up": (400, 100, 880, 660), "across": (520, 0, 1000, 560)}  # the part of a capture round the boom
SHOWN = ((3, "shut"), (5, "half up"), (12, "up"))
PICTURES, GAP, HEAD = 32, 8, 26


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    for way in BOXES:
        parser.add_argument(f"--{way}", required=True, help="the captures' name before `-boom-NN.png`")
    parser.add_argument("--out", type=Path, required=True)
    options = parser.parse_args()
    kept = {way: [Image.open(f"{getattr(options, way)}-boom-{n:02d}.png").convert("RGB").crop(box) for n in range(PICTURES)] for way, box in BOXES.items()}
    wide, high = kept["up"][0].size
    sheet = Image.new("RGB", (3 * (wide + GAP) - GAP, 2 * (high + HEAD)), (38, 36, 42))
    draw, font = ImageDraw.Draw(sheet), ImageFont.load_default(16)
    for row, (way, pictures) in enumerate(kept.items()):
        for k, (n, says) in enumerate(SHOWN):
            at = (k * (wide + GAP), row * (high + HEAD))
            draw.text((at[0] + 6, at[1] + 3), f"{says}, a street running {way}", (236, 232, 224), font)
            sheet.paste(pictures[n], (at[0], at[1] + HEAD))
    sheet.save(options.out / "boom-shut-half-up.webp", quality=88, method=6)
    clip = []
    for one, other in zip(kept["up"], kept["across"], strict=True):
        both = Image.new("RGB", (2 * wide + GAP, high), (38, 36, 42))
        both.paste(one, (0, 0))
        both.paste(other, (wide + GAP, 0))
        clip.append(both)
    clip[0].save(options.out / "boom-goes-up-and-down.webp", save_all=True, append_images=clip[1:], duration=50, loop=0, quality=80, method=4)
    for name in ("boom-shut-half-up.webp", "boom-goes-up-and-down.webp"):
        print(name, f"{(options.out / name).stat().st_size / 1000:.0f} KB")


if __name__ == "__main__":
    main()
