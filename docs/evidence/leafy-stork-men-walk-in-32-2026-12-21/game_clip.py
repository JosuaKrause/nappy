"""Cuts what `game_frames.gd` kept of the running game into a clip.

    uv run python game_clip.py --frames DIR --from 60 --to 260 --box 0,0,400,270 --out guard-walks.webp
    uv run python game_clip.py --frames DIR --before DIR --from 60 --to 120 --box 0,0,130,100 --larger 3 --slower 4 --out feet.webp

The pictures kept are 60 a second of the game, those between two ticks among them. A clip at the game's speed shows every
other one, 30 a second; one that is `--slower` shows every one. With `--before` the same moments of the build before are
laid above. `--follow` moves the box by so many pixels of the screen a picture, for somebody who walks out of it. Every
picture of the WebP is written whole.
"""

import argparse
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

HEAD = 24


def main():
    parser = argparse.ArgumentParser(prog="game_clip.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--frames", type=Path, required=True, help="what was kept of the new walk")
    parser.add_argument("--before", type=Path, help="what was kept of the build before")
    parser.add_argument("--from", type=int, required=True, dest="start", help="the first picture")
    parser.add_argument("--to", type=int, required=True, dest="end", help="the last picture")
    parser.add_argument("--box", required=True, help="left,top,right,bottom of the pictures kept")
    parser.add_argument("--follow", default="0,0", help="x,y the box moves by from one picture to the next (0,0)")
    parser.add_argument("--slower", type=int, default=1, help="1, or 2 and more: that many times as slow (1)")
    parser.add_argument("--larger", type=int, default=1, help="how many times as large, in hard pixels (1)")
    parser.add_argument("--quality", type=int, default=50, help="of the clip's pictures (50)")
    parser.add_argument("--out", type=Path, required=True, help="the WebP to write")
    options = parser.parse_args()
    box = [int(side) for side in options.box.split(",")]
    follow = [float(side) for side in options.follow.split(",")]
    wide, high = (box[2] - box[0]) * options.larger, (box[3] - box[1]) * options.larger
    rows = [(options.frames, "New: 32 pictures")]
    if options.before:
        rows.insert(0, (options.before, "Before: 8 pictures"))
    head = HEAD if options.before else 0
    every = 1 if options.slower > 1 else 2
    made = []
    for n in range(options.start, options.end + 1, every):
        page = Image.new("RGB", (wide, len(rows) * (high + head)), "#efe9dd")
        dx, dy = (round(side * (n - options.start)) for side in follow)
        for turn, (folder, said) in enumerate(rows):
            shown = Image.open(folder / f"frame{n:08d}.png").crop((box[0] + dx, box[1] + dy, box[2] + dx, box[3] + dy))
            page.paste(shown.resize((wide, high), Image.Resampling.NEAREST), (0, turn * (high + head) + head))
            if head:
                ImageDraw.Draw(page).text((6, turn * (high + head) + 2), said, fill="#1c1a1e", font=ImageFont.load_default(16))
        made.append(page)
    shown_for = 1000.0 * every * options.slower / 60.0
    times = [round((n + 1) * shown_for) - round(n * shown_for) for n in range(len(made))]
    made[0].save(options.out, save_all=True, append_images=made[1:], duration=times, loop=0, quality=options.quality, method=6, kmin=0, kmax=1)
    print(f"{options.out}: {len(made)} pictures of {made[0].size}, {sum(times)} ms, {options.out.stat().st_size} bytes")


if __name__ == "__main__":
    main()
