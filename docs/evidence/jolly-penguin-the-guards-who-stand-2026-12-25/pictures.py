"""Cuts the clips out of the game's recordings and lays the men who look aside beside the men who warn.

    uv run --with pillow python pictures.py clip --frames DIR [--beside DIR] --from N --seconds S --box X Y X Y --out NAME.clip.webp
    uv run --with pillow python pictures.py sheet --game art/illustrated --out aside-and-warning.webp

`clip` takes a folder of `--write-movie`'s pictures, 60 a second, and shows every third for 50 ms, the game's own pace; `--from` is
the picture `guards_rig.gd` names in its `MEN` line. With `--beside` the same pictures of another recording go to the left, with
a gap between the two. `sheet` lays the installed pictures on the sidewalk's color: four times as large, and under them at the
size a phone in landscape shows them, 1.1 of its own pixels to one of the picture's.
"""

import argparse
from pathlib import Path

from PIL import Image, ImageDraw

GROUND = (0x9F, 0x8D, 0x78)
WAYS = ("south", "south-east", "east", "north-east", "north")
SHOWN = (("standing", "stand"), ("looks left", "stand_looks_left"), ("looks right", "stand_looks_right"), ("WARNS HER", "alert"))


def clip(options):
    pictures = []
    for n in range(options.first, options.first + int(options.seconds * 60), 3):
        sides = [folder for folder in (options.beside, options.frames) if folder]
        cut = [Image.open(folder / f"f{n:08d}.png").convert("RGB").crop(options.box) for folder in sides]
        wide, high = cut[0].size
        whole = Image.new("RGB", (len(cut) * wide + 12 * (len(cut) - 1), high), (0, 0, 0))
        for at, picture in enumerate(cut):
            whole.paste(picture, (at * (wide + 12), 0))
        pictures.append(whole)
    pictures[0].save(options.out, save_all=True, append_images=pictures[1:], duration=50, loop=0, quality=options.quality, method=4)
    print(options.out, pictures[0].size, len(pictures), options.out.stat().st_size // 1024, "KB")


def sheet(options):
    wide, high, times, phone = 44, 50, 4, 1.1
    small = (round(wide * phone), round(high * phone))
    step = wide * times
    row = high * times + small[1] + 26
    whole = Image.new("RGB", (step * len(SHOWN) * 2 + 20, row * len(WAYS)), GROUND)
    pen = ImageDraw.Draw(whole)
    for block, man in enumerate(("guard", "policeman")):
        for line, way in enumerate(WAYS):
            for at, (words, pose) in enumerate(SHOWN):
                picture = Image.open(options.game / man / f"{pose}_{way}.png").convert("RGBA")
                x, y = block * (step * len(SHOWN) + 20) + at * step, line * row
                large = picture.resize((wide * times, high * times), Image.Resampling.NEAREST)
                whole.paste(large, (x, y + 14), large)
                seen = picture.resize(small, Image.Resampling.BILINEAR)
                whole.paste(seen, (x + (step - small[0]) // 2, y + 14 + high * times), seen)
                pen.text((x + 6, y + 2), words, fill=(0, 0, 0))
    whole.save(options.out, quality=90, method=6)
    print(options.out, whole.size, options.out.stat().st_size // 1024, "KB")


def main():
    parser = argparse.ArgumentParser(prog="pictures.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    kinds = parser.add_subparsers(required=True)
    one = kinds.add_parser("clip", help="a clip out of a recording")
    one.add_argument("--frames", type=Path, required=True)
    one.add_argument("--beside", type=Path)
    one.add_argument("--from", type=int, required=True, dest="first")
    one.add_argument("--seconds", type=float, default=12.0)
    one.add_argument("--box", type=int, nargs=4, required=True)
    one.add_argument("--quality", type=int, default=70)
    one.add_argument("--out", type=Path, required=True)
    one.set_defaults(does=clip)
    other = kinds.add_parser("sheet", help="looking aside beside warning")
    other.add_argument("--game", type=Path, required=True)
    other.add_argument("--out", type=Path, required=True)
    other.set_defaults(does=sheet)
    options = parser.parse_args()
    options.does(options)


main()
