"""Lays a man's walk of 8 pictures above his walk of 32, on the city's sidewalk, as the game draws each.

    uv run python clip.py --before DIR --after DIR --man policeman --pose walk --speed 80 --out walk.webp

Both folders are laid out as `art/illustrated/`: `--before` the game's with 8 pictures to a cycle, `--after` with 32. **It is put
together from the game's own pictures and is no recording.** One man goes east, one west and one up the screen, `--speed`
pixels of the game a second, two pixels of the screen to one of the game, 30 pictures a second. Above, his step covers
the 54 px it has in the game before; below, the 38 px his own legs cover, and he stands where the picture shown belongs, at
most half a picture's ground from his even place. They come in from outside and are gone again after 4.4 s at 80 px a second,
so that a clip of the whole walk starts over with nobody in it. `--box` cuts a part out (in the screen's pixels of one half), `--larger`
enlarges it in hard pixels and `--slower` draws that many pictures for one of the game's speed.
"""

import argparse
import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ZOOM, HEAD = 2, 24
WIDE, HIGH = 300, 108  # of one half, in the game's pixels
# Where the ground he stands on is on his pictures and on his shadows' (`pictures.json` of each man's folder).
ON_SHADOW = {"policeman": (35, 6), "guard": (37, 6), "robber": (35, 6)}
BELOW = 7
# The game tints a shadow so (`Palette.SHADOW`).
SHADOW = (0.0, 0.0, 0.0, 0.22)
SHOWN = (33, 33, 34)
# Where each of the three starts, in the game's pixels, and the way he goes.
# They come in from outside and leave again, so that the clip starts over with nobody in it.
STARTS = (("east", (1, 0), (-24, 45)), ("west", (-1, 0), (324, 101)), ("north", (0, -1), (266, 160)))


def drawn(folder, man, pose, way, n, pictures):
    """His picture and his shadow's. A pose rendered for five ways has the western ones mirrored, a step on."""
    path = folder / man / f"{pose}_{way}_{n}.png"
    if path.exists():
        figure = Image.open(path).convert("RGBA")
    else:
        east = way.replace("west", "east")
        n_there = (n + pictures // 2) % pictures
        figure = Image.open(folder / man / f"{pose}_{east}_{n_there}.png").convert("RGBA").transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    cast = Image.open(folder / "long-shadows" / f"{man}_{pose}_{way}_{n}.png").convert("RGBA")
    alpha = cast.getchannel("A").point(lambda v: round(v * SHADOW[3]))
    flat = Image.new("RGBA", cast.size, tuple(round(255 * c) for c in SHADOW[:3]) + (0,))
    flat.putalpha(alpha)
    return figure, flat


def lay(page, picture, x, y):
    """The picture with its corner at (x, y) in the game's pixels, to the screen's own pixel."""
    large = picture.resize((picture.width * ZOOM, picture.height * ZOOM), Image.Resampling.NEAREST)
    left, top = round(x * ZOOM), round(y * ZOOM)
    if left <= -large.width or top <= -large.height or left >= page.width or top >= page.height:
        return
    page.alpha_composite(large, (max(0, left), max(0, top)), (max(0, -left), max(0, -top)))


def street(tile):
    page = Image.new("RGBA", (WIDE * ZOOM, HIGH * ZOOM))
    large = tile.resize((tile.width * ZOOM, tile.height * ZOOM), Image.Resampling.NEAREST)
    for x in range(0, page.width, large.width):
        for y in range(0, page.height, large.height):
            page.paste(large, (x, y))
    return page


def main():
    parser = argparse.ArgumentParser(prog="clip.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--before", type=Path, required=True, help="the pictures of the walk of 8")
    parser.add_argument("--after", type=Path, required=True, help="the pictures of the walk of 32")
    parser.add_argument("--man", choices=list(ON_SHADOW), required=True)
    parser.add_argument("--pose", default="walk", help="the walk (walk)")
    parser.add_argument("--speed", type=float, required=True, help="px of the game a second")
    parser.add_argument("--before-cycle", type=float, default=54.0, help="the ground a cycle of the 8 covers (54)")
    parser.add_argument("--cycle", type=float, default=38.0, help="the ground a cycle of the 32 covers (38)")
    parser.add_argument("--seconds", type=float, default=2.2, help="of the walk (2.2)")
    parser.add_argument("--up", type=float, default=1.0, help="the share of his speed he has up the screen, in both halves (1, the game's)")
    parser.add_argument("--from", type=float, default=0.0, dest="start", help="seconds into it (0)")
    parser.add_argument("--box", help="left,top,right,bottom of the part shown")
    parser.add_argument("--larger", type=int, default=1)
    parser.add_argument("--slower", type=int, default=1)
    parser.add_argument("--quality", type=int, default=75)
    parser.add_argument("--tile", type=Path, default=Path("art/illustrated/svg-transfer/tiles/sidewalk.png"))
    parser.add_argument("--out", type=Path, required=True, help="the WebP to write")
    options = parser.parse_args()
    box = tuple(int(side) for side in options.box.split(",")) if options.box else (0, 0, WIDE * ZOOM, HIGH * ZOOM)
    wide, high = (box[2] - box[0]) * options.larger, (box[3] - box[1]) * options.larger
    ground = street(Image.open(options.tile).convert("RGBA"))
    halves = ((options.before, 8, options.before_cycle, "Today: 8 pictures"), (options.after, 32, options.cycle, "New: 32 pictures"))
    made = []
    for n in range(round(options.seconds * 30 * options.slower)):
        went = options.speed * (options.start + n / (30.0 * options.slower))
        page = Image.new("RGB", (wide, 2 * (high + HEAD)), "#efe9dd")
        for turn, (folder, pictures, cycle, said) in enumerate(halves):
            half = ground.copy()
            for way, (dx, dy), (x, y) in STARTS:
                share = went / cycle
                place = math.floor(share * pictures + 0.5)
                to = went if pictures == 8 else place / pictures * cycle
                figure, cast = drawn(folder, options.man, options.pose, way, place % pictures, pictures)
                at = (x + dx * to, y + dy * to * options.up)
                lay(half, cast, at[0] - ON_SHADOW[options.man][0], at[1] - ON_SHADOW[options.man][1])
                lay(half, figure, at[0] - figure.width / 2, at[1] + BELOW - figure.height)
            shown = half.convert("RGB").crop(box).resize((wide, high), Image.Resampling.NEAREST)
            page.paste(shown, (0, turn * (high + HEAD) + HEAD))
            ImageDraw.Draw(page).text((6, turn * (high + HEAD) + 2), said, fill="#1c1a1e", font=ImageFont.load_default(16))
        made.append(page)
    times = [SHOWN[n % 3] for n in range(len(made))]
    made[0].save(options.out, save_all=True, append_images=made[1:], duration=times, loop=0, quality=options.quality, method=6)
    print(f"{options.out}: {len(made)} pictures of {made[0].size}, {options.out.stat().st_size} bytes")


if __name__ == "__main__":
    main()
