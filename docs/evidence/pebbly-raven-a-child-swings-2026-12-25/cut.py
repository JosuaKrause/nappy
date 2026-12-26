"""Cuts a clip out of a recording of the game, at the game's own pace.

    uv run python cut.py RECORDING.mp4 NAME.clip.webp --from SECONDS --for SECONDS --crop X,Y,W,H

`tools/record.sh` writes 60 pictures for every second of the game. Every third one is kept and shown for 50 ms, so a second of
the clip is a second of the game.
"""

import argparse
import subprocess
import tempfile
from pathlib import Path

from PIL import Image

EVERY, SHOWN = 3, 50


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("recording", type=Path)
    parser.add_argument("clip", type=Path)
    parser.add_argument("--from", dest="start", type=float, required=True, help="where it begins, in seconds")
    parser.add_argument("--for", dest="lasts", type=float, required=True, help="how long it lasts, in seconds")
    parser.add_argument("--crop", required=True, help="X,Y,W,H in pixels of the recording")
    parser.add_argument("--quality", type=int, default=80)
    options = parser.parse_args()
    x, y, wide, high = options.crop.split(",")
    with tempfile.TemporaryDirectory() as folder:
        subprocess.run(
            ["ffmpeg", "-v", "error", "-ss", str(options.start), "-i", str(options.recording), "-t", str(options.lasts),
             "-vf", f"crop={wide}:{high}:{x}:{y},select=not(mod(n\\,{EVERY}))", "-fps_mode", "passthrough",
             f"{folder}/%04d.png"],
            check=True,
        )  # fmt: skip
        pictures = [Image.open(path).convert("RGB") for path in sorted(Path(folder).glob("*.png"))]
    pictures[0].save(
        options.clip, save_all=True, append_images=pictures[1:], duration=SHOWN, loop=0, quality=options.quality, method=6
    )
    print(options.clip.name, len(pictures), "pictures,", len(pictures) * SHOWN / 1000, "s,", options.clip.stat().st_size, "bytes")


if __name__ == "__main__":
    main()
