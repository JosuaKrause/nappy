"""Puts the captures of `street.gd` together into the pictures and clips of this record.

    uv run python sheets.py --shots DIR --out DIR [NAME ...]

Every picture is the running game's own screen, cut out, and beneath it or beside it the same pixels three times as large. A
clip has a picture every 50 ms, as fast as the game moves; one called `slow` shows the same pictures three times as slowly.
"""

import argparse
import json
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

from pack import WAYS, WEST

ROOT = Path(__file__).resolve().parents[3]
PAGE, INK = (38, 36, 42), (236, 232, 224)
# What is kept of a capture, in the screen's pixels: the street at the game's size, and what is shown three times as large.
STILLS = {"all": ((590, 160, 1110, 440), (716, 304, 1086, 440))}


def charging(n):
    """How far the dog of the charge has gone after `n` pictures, in pixels of the screen (`scenes.py`, `charges()`)."""
    if n < 45:
        return 0.0, 0.0
    if n < 68:
        return -13.0 * (n - 44), 0.0
    return -299.0 + max(0, n - 74) * 11.0, 0.0


# A clip: the scene, what is cut out of the screen as large as in the game, what of it is shown three times as large beneath or
# beside it, how many pixels of the screen that second window moves on from each picture to the next, how long a picture
# stands, and the first and the last picture taken. With no street the large window stands alone.
CLIPS = {
    "dog-walker-goes-right": ("walk-east", (600, 200, 1120, 450), (690, 310, 890, 440), (3.2, 0.0), 50, 0, 80),
    "dog-walker-goes-left": ("walk-west", (600, 200, 1120, 450), (950, 310, 1150, 440), (-3.2, 0.0), 50, 0, 80),
    "dog-walker-goes-down": ("walk-down", (540, 60, 840, 560), (640, 115, 800, 275), (0.0, 3.2), 50, 0, 80),
    "dog-walker-goes-up": ("walk-up", (540, 60, 800, 560), (640, 390, 800, 550), (0.0, -3.2), 50, 0, 80),
    "dog-walker-stands": ("stands", (600, 200, 1120, 450), (780, 300, 980, 430), (0.0, 0.0), 50, 0, 120),
    "loose-dog-runs-past": ("loose-west", (480, 200, 1240, 450), (1250, 340, 1450, 450), (-13.2, 0.0), 50, 13, 58),
    "loose-dog-runs-past-slow": ("loose-west", None, (1250, 340, 1450, 450), (-13.2, 0.0), 150, 13, 58),
    "loose-dog-runs-down": ("loose-down", (540, 0, 840, 720), (650, -140, 810, 20), (0.0, 13.2), 50, 11, 48),
    "charging-dog-warns-and-comes": ("charge", (560, 200, 1240, 450), (1000, 340, 1200, 450), charging, 50, 0, 101),
    "charging-dog-slow": ("charge", None, (1000, 340, 1200, 450), charging, 150, 40, 80),
}


def moved(box, by, n):
    x, y = (round(c) for c in (by(n) if callable(by) else (by[0] * n, by[1] * n)))
    return (box[0] + x, box[1] + y, box[2] + x, box[3] + y)


def clip(shots, out, name):
    """The street as large as in the game and the same pixels three times as large."""
    scene, street, near, by, stands, first, last = CLIPS[name]
    frames = []
    for n in range(first, last):
        path = shots / f"{scene}-{n:04d}.png"
        picture = Image.open(path).convert("RGB")
        below = large(picture, moved(near, by, n))
        if street is None:
            frames.append(below)
            continue
        above = picture.crop(street)
        if above.height > above.width:
            made = Image.new("RGB", (above.width + below.width + 6, max(above.height, below.height)), PAGE)
            made.paste(above, (0, (made.height - above.height) // 2))
            made.paste(below, (above.width + 6, (made.height - below.height) // 2))
        else:
            made = Image.new("RGB", (max(above.width, below.width), above.height + below.height + 6), PAGE)
            made.paste(above, ((made.width - above.width) // 2, 0))
            made.paste(below, ((made.width - below.width) // 2, above.height + 6))
        frames.append(made)
    path = out / f"{name}.webp"
    for quality in range(84, 9, -8):
        frames[0].save(path, save_all=True, append_images=frames[1:], duration=stands, loop=0, quality=quality, method=6)
        if path.stat().st_size < 1_000_000:
            break
    print(path.name, len(frames), "pictures", frames[0].size, path.stat().st_size, "bytes, quality", quality)


def font(size):
    found = sorted((ROOT / "assets").rglob("*.ttf"))
    return ImageFont.truetype(str(found[0]), size) if found else ImageFont.load_default(size)


def large(picture, box, times=3):
    cut = picture.crop(box)
    return cut.resize((cut.width * times, cut.height * times), Image.Resampling.NEAREST)


def still(shots, out, name):
    street, near = STILLS[name]
    picture = Image.open(shots / f"{name}-0000.png").convert("RGB")
    above, below = picture.crop(street), large(picture, near)
    made = Image.new("RGB", (max(above.width, below.width), above.height + below.height + 56), PAGE)
    draw = ImageDraw.Draw(made)
    draw.text((6, 5), "As large as in the game", INK, font(16))
    made.paste(above, (0, 28))
    draw.text((6, above.height + 33), "Three times as large", INK, font(16))
    made.paste(below, (0, above.height + 56))
    path = out / "three-dogs-and-the-man.png"
    made.save(path, optimize=True)
    print(path.name, made.size, path.stat().st_size, "bytes")


# Every way of the map on one sheet: a row a figure and pose, at the pace the game moves it, in pixels of the map a second.
ROWS = {
    "gaits": [("man", "walks", 32.0), ("walked", "walk", 32.0), ("loose", "gallop", 132.0), ("charging", "gallop", 130.0), ("charging", "trot", 110.0)],
    "poses": [("man", "braced", 0.0), ("walked", "stands", 0.0), ("walked", "sniffs", 0.0), ("walked", "looks", 0.0), ("walked", "walk_bark", 32.0),
              ("loose", "gallop_bark", 132.0), ("charging", "sits", 0.0), ("charging", "alert", 0.0), ("charging", "alert_bark", 0.0)],
}  # fmt: skip
PAVING = (150, 133, 108)


class Cut:
    """The pictures of `pack.py`, by family, pose, way and number."""

    def __init__(self, folder):
        self.folder, self.told, self.sheets = folder, json.loads((folder / "things.json").read_text()), {}

    def picture(self, family, pose, way, n):
        its = self.told[family]
        mirrored = way not in its["poses"][pose]["ways"]
        row = its["poses"][pose]["ways"].index(WEST[way] if mirrored else way)
        wide, high = its["canvas"]
        if (family, pose) not in self.sheets:
            self.sheets[family, pose] = Image.open(self.folder / f"{family}_{pose}.png").convert("RGBA")
        made = self.sheets[family, pose].crop((n * wide, row * high, (n + 1) * wide, (row + 1) * high))
        x, y = its["foot"]
        return (made.transpose(Image.Transpose.FLIP_LEFT_RIGHT), (wide - x, y)) if mirrored else (made, (x, y))


def every_way(pictures, out, name, moment=None, times=2):
    """One moment of the sheet `name`, `moment` seconds in; the first picture of everything with none."""
    rows, cell = ROWS[name], 48
    heights = [44 if family == "man" else 40 for family, _pose, _pace in rows]
    made = Image.new("RGBA", (cell * 8, sum(heights)), (*PAVING, 255))
    y = 0
    for (family, pose, pace), high in zip(rows, heights, strict=True):
        its = pictures.told[family]["poses"][pose]
        for column, way in enumerate(WAYS):
            n = 0
            if moment is not None and pace:
                n = int(moment * pace / its["cycle"][way] * its["pictures"]) % its["pictures"]
            elif moment is not None:
                n = int(moment / 0.8 * its["pictures"]) % its["pictures"]
            picture, (fx, fy) = pictures.picture(family, pose, way, n)
            made.alpha_composite(picture, (column * cell + cell // 2 - fx, y + high - 12 - fy + (4 if family == "man" else 0)))
        y += high
    return made.resize((made.width * times, made.height * times), Image.Resampling.NEAREST).convert("RGB")


def ways(folder, out):
    pictures = Cut(folder)
    for name in ROWS:
        every_way(pictures, out, name, times=4).save(out / f"every-way-{name}.png", optimize=True)
    frames = [every_way(pictures, out, "gaits", n / 20.0) for n in range(60)]
    path = out / "every-way-moving.webp"
    frames[0].save(path, save_all=True, append_images=frames[1:], duration=50, loop=0, quality=80, method=6)
    print(path.name, frames[0].size, path.stat().st_size, "bytes")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--shots", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--pictures", type=Path, default=Path(__file__).resolve().parent / "pictures", help="`pack.py`'s folder")
    parser.add_argument("names", nargs="*", help="`ways` is every way of the map from the pictures themselves")
    options = parser.parse_args()
    for name in options.names or [*STILLS, *CLIPS, "ways"]:
        if name == "ways":
            ways(options.pictures, options.out)
            continue
        if name in STILLS:
            still(options.shots, options.out, name)
        else:
            clip(options.shots, options.out, name)


if __name__ == "__main__":
    main()
