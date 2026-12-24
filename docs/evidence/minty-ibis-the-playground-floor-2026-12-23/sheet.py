"""Puts a playground together on each floor: today's sand, rubber tiles and poured rubber, with a path beside it and her on it.

    uv run python sheet.py --play DIR --out DIR

DIR is what `make_play.py` renders. The things and the lawn are the game's own pictures, laid by `sheet.py` of
`sandy-penguin-the-parks-things-as-pictures-2026-12-22`; where each stands is picked by hand.
"""

import argparse
import importlib.util
import random
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFont

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
ART = HERE.parents[2] / "art/illustrated"
spec = importlib.util.spec_from_file_location("park_sheet", HERE.parent / "sandy-penguin-the-parks-things-as-pictures-2026-12-22/sheet.py")
park = importlib.util.module_from_spec(spec)
spec.loader.exec_module(park)
DUSK = (0.52, 0.54, 0.74)  # the game's light at dusk, `Palette.LIGHT_DUSK`
NAMES = {"sand": "Today's sand", "tiles": "Rubber tiles", "poured": "Poured rubber"}
SEATS = 15  # how far each seat of the swing hangs from its middle


class Play(park.Page):
    def __init__(self, play, wide, high):
        super().__init__(ART, wide, high)
        self.play = play

    def piece(self, name):
        return Image.open(self.play / f"{name}.png").convert("RGBA")

    def open(self, name):
        """The swings of `make_swing.py`, once DIR has them."""
        again = self.play / f"{Path(name).name}.png"
        return Image.open(again).convert("RGBA") if again.exists() else super().open(name)

    def strip(self, one, x0, y0, x1, y1):
        for x in range(x0, x1, one.width):
            for y in range(y0, y1, one.height):
                self.lay(one.crop((0, 0, min(one.width, x1 - x), min(one.height, y1 - y))), x, y)

    def floor(self, kind, x, y, wide, high):
        """A playground of `wide` by `high` tiles whose corner is at (x, y)."""
        x1, y1 = x + wide * 32, y + high * 32
        if kind == "sand":
            self.strip(Image.open(HERE.parent / "archive/rejected-graphics/playground-sand-2026-12-23/sand.png").convert("RGBA"), x, y, x1, y1)
            return
        self.strip(self.piece(f"play_{kind}"), x, y, x1, y1)
        if kind == "tiles":
            chance, light = random.Random(wide * 10 + high + 2), self.piece("play_tile_light")
            for _ in range(wide * high // 3):
                column, row = chance.randrange(1, wide * 2 - 1), chance.randrange(1, high * 3 - 1)
                # The picture's lower row is the seam's, and the floor's first seam lies on its lower edge.
                self.lay(light, x + column * 16, y + round((row + 1) * 32 / 3) - light.height)
        elif (self.play / f"play_shape_{wide}x{high}.png").exists():  # the light island the player had taken away
            self.lay(self.piece(f"play_shape_{wide}x{high}"), x, y)
        for side, at in (("n", (x, y, x1, y + 5)), ("s", (x, y1 - 5, x1, y1)), ("w", (x, y, x + 5, y1)), ("e", (x1 - 5, y, x1, y1))):
            self.strip(self.piece(f"play_edge_{side}"), *at)

    def mats(self, x, y):
        for off in (-SEATS, SEATS):
            one = self.piece("play_mat")
            self.lay(one, x + off - one.width // 2, y - one.height // 2)

    def walks(self, x, y):
        shade = Image.new("RGBA", (72, 20))
        ImageDraw.Draw(shade).ellipse((4, 4, 32, 14), fill=(0, 0, 0, 255))
        ImageDraw.Draw(shade).ellipse((34, 4, 64, 14), fill=(0, 0, 0, 255))
        self.dark.append((shade, x - 18, y - 9))
        self.her(x, y)


def large(play, kind, mats=False):
    page = Play(play, 400, 240)
    page.lawn(0, 0, 400, 240)
    page.strip(page.open("ground/path_up"), 66, 0, 106, 240)
    x, y = 104, 60
    page.floor(kind, x, y, 7, 4)
    if kind != "sand" and mats:
        page.mats(x + 54, y + 44)
        page.lay(page.piece("play_mat"), x + 126 - 14, y + 42 - 10)
    page.stand("swing", x + 54, y + 44)
    page.stand("slide", x + 170, y + 42)
    page.stand("sandbox", x + 46, y + 104)
    page.stand("seesaw", x + 172, y + 104)
    page.walks(x + 100, y + 76)
    return page.made()


def small(play, kind, mats=False):
    page = Play(play, 200, 180)
    page.lawn(0, 0, 200, 180)
    page.strip(page.open("ground/path_up"), 26, 0, 66, 180)
    x, y = 64, 50
    page.floor(kind, x, y, 3, 3)
    if kind != "sand" and mats:
        page.mats(x + 48, y + 44)
    page.stand("swing", x + 48, y + 44)
    page.walks(x + 24, y + 80)
    return page.made()


def dusk(picture):
    return ImageChops.multiply(picture, Image.new("RGB", picture.size, tuple(round(255 * v) for v in DUSK)))


def sheet(rows, times):
    """Pictures in rows, each with its words above it, enlarged in hard pixels."""
    font = ImageFont.load_default(18)
    rows = [[(one.resize((one.width * times, one.height * times), Image.NEAREST), said) for one, said in row] for row in rows]
    wide = max(sum(one.width + 10 for one, _ in row) for row in rows) + 10
    made = Image.new("RGB", (wide, sum(max(one.height for one, _ in row) + 36 for row in rows) + 6), "#1d1b20")
    y = 0
    for row in rows:
        x = 10
        for one, said in row:
            ImageDraw.Draw(made).text((x, y + 7), said, "#f0ece4", font)
            made.paste(one, (x, y + 32))
            x += one.width + 10
        y += max(one.height for one, _ in row) + 36
    return made


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--play", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    wide = {kind: large(options.play, kind) for kind in NAMES}
    narrow = {kind: small(options.play, kind) for kind in NAMES}

    def save(name, made):
        made.save(options.out / f"{name}.webp", lossless=True)

    save("large-park-three-floors", sheet([[(wide[kind], said)] for kind, said in NAMES.items()], 2))
    save("small-park-three-floors", sheet([[(narrow[kind], said) for kind, said in NAMES.items()]], 2))
    save("close", sheet([[(wide[kind].crop((96, 50, 256, 150)), said)] for kind, said in NAMES.items()], 5))
    ways = {"A: no mats": False, "B: light mats": True}
    pairs = [(large(options.play, "poured", mats), small(options.play, "poured", mats), said) for said, mats in ways.items()]
    save("mats-or-none", sheet([[(big, said), (little, said)] for big, little, said in pairs], 2))
    save("dusk", sheet([[(dusk(wide[kind]), f"{said}, dusk")] for kind, said in NAMES.items()], 2))


if __name__ == "__main__":
    main()
