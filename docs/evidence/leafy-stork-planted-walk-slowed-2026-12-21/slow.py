"""Plays the clips of leafy-stork-planted-walk-2026-12-21 slower: the same frames, each held longer.

usage: uv run --with pillow python slow.py <folder of the clips> <out folder>
"""

import sys
from pathlib import Path

from PIL import Image

CLIPS = ("planted-walk-east", "planted-walk-feet-east", "planted-walk-north-m-n")


def main() -> None:
    source, out = Path(sys.argv[1]), Path(sys.argv[2])
    for name in CLIPS:
        clip = Image.open(source / f"{name}.webp")
        frames, held = [], []
        for n in range(clip.n_frames):
            clip.seek(n)
            frames.append(clip.convert("RGB"))
            held.append(clip.info["duration"])
        for word, times in (("half", 2), ("quarter", 4)):
            path = out / f"{name}-{word}-speed.webp"
            frames[0].save(
                path, save_all=True, append_images=frames[1:], duration=[ms * times for ms in held], loop=0, lossless=True, method=4
            )
            print(f"{path.name}: {clip.n_frames} frames, {sum(held) * times} ms, {path.stat().st_size // 1024} KB")


main()
