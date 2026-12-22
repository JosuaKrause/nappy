"""Lays the larger fire truck beside her, the mail truck and the fire truck as it was, and its eight directions.

    uv run python beside.py --evidence DIR [--out DIR]

Run from the repository root. DIR is a `docs/evidence` folder that has the mail truck's pictures and those of the fire
truck as it was (how-big-the-vehicles-are, at 1.9 times the first drawing). Every picture is the game's own, at one
scale, enlarged in hard pixels. `beside.png` has them heading east and north, `side.png` the side view as large as the
game's pixels and three times as large, `directions.png` the eight directions with their shadows, and `close.png` her
before the crew's door and the truck with its two firefighters, four times as large.
"""

import argparse
import json
from dataclasses import dataclass
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
ROAD, INK = (84, 83, 90), (244, 241, 232)
SHADOW = (0, 0, 0, 56)  # `Palette.SHADOW`
OLD, MAIL = "how-big-the-vehicles-are-2026-12-14/models/1.90", "brisk-toad-a-mail-truck-2026-12-19/models/1.00"
WAYS = ("east", "south-east", "south", "south-west", "west", "north-west", "north", "north-east")


@dataclass(frozen=True)
class One:
    """A thing on the ground: her, or a vehicle with its shadow."""

    said: str
    folder: Path
    name: str  # of its pictures, or nothing for her

    def picture(self, way: str) -> Image.Image:
        path = self.folder / (f"{self.name}_{way}.png" if self.name else f"run_{way}_0.png")
        return Image.open(path).convert("RGBA")

    def box(self, way: str) -> tuple[int, int, int, int]:
        """The rows and columns with something in them."""
        found = self.picture(way).getchannel("A").point(lambda a: 255 if a > 40 else 0).getbbox()
        assert found
        return found

    def stand(self, scene: Image.Image, left: int, ground: int, way: str) -> None:
        """Puts its first column at `left` and its lowest row on `ground`."""
        made, (x0, _, x1, y1) = self.picture(way), self.box(way)
        if self.name:
            cast = json.loads((self.folder / "report.json").read_text(encoding="utf-8"))["shadow"]
            shadow = Image.open(self.folder / "shadow" / f"{self.name}_{way}.png").convert("RGBA")
            at = (left - x0 + made.width // 2 - cast["anchor"][0], ground - cast["anchor"][1])
            dark = Image.new("RGBA", shadow.size, SHADOW[:3])
            dark.putalpha(shadow.getchannel("A").point([round(v * SHADOW[3] / 255) for v in range(256)]))
            layer = Image.new("RGBA", scene.size)
            layer.paste(dark, at)
            scene.alpha_composite(layer)
        scene.alpha_composite(made.crop((x0, 0, x1, y1)), (left, ground - y1))


def row(things: list[One], way: str, gap: int, high: int) -> tuple[Image.Image, list[tuple[int, str]]]:
    """Them side by side on the road, and where each begins."""
    boxes = [one.box(way) for one in things]
    wide = gap + sum(x1 - x0 + gap for x0, _, x1, _ in boxes)
    scene, spots, left = Image.new("RGBA", (wide, high), (*ROAD, 255)), [], gap
    for one, (x0, _, x1, _) in zip(things, boxes, strict=True):
        one.stand(scene, left, high - 10, way)
        spots.append((left, one.said))
        left += x1 - x0 + gap
    return scene, spots


def labelled(scene: Image.Image, spots: list[tuple[int, str]], times: int, head: int = 44) -> Image.Image:
    page = Image.new("RGB", (scene.width * times, scene.height * times + head), ROAD)
    big = scene.resize((scene.width * times, scene.height * times), Image.Resampling.NEAREST)
    page.paste(big.convert("RGB"), (0, head))
    draw = ImageDraw.Draw(page)
    for left, said in spots:
        draw.text((left * times, 10), said, INK, ImageFont.load_default(22))
    return page


def below(pages: list[Image.Image]) -> Image.Image:
    whole = Image.new("RGB", (max(page.width for page in pages), sum(page.height for page in pages)), ROAD)
    top = 0
    for page in pages:
        whole.paste(page, (0, top))
        top += page.height
    return whole


def keep(page: Image.Image, path: Path) -> None:
    page.quantize(colors=256, dither=Image.Dither.NONE).save(path, optimize=True)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--evidence", type=Path, required=True, help="a docs/evidence folder with the other pictures")
    parser.add_argument("--models", type=Path, default=HERE / "models", help="the folder of this truck's pictures")
    parser.add_argument("--out", type=Path, default=HERE, help="the folder the pages go to (this one)")
    options = parser.parse_args()
    her = One("her", HERE.parents[2] / "art/illustrated/mother", "")
    mail = One("mail truck", options.evidence / MAIL / "mail_truck", "mail_truck")
    before = One("fire truck before", options.evidence / OLD / "fire_truck", "fire_truck")
    new = One("fire truck now", options.models / "1.00/fire_truck", "fire_truck")
    things = [her, mail, before, new]
    east, north = row(things, "east", 24, 112), row(things, "north", 52, 190)
    keep(below([labelled(*east, 2), labelled(*north, 2)]), options.out / "beside.png")
    side = row([her, mail, new], "east", 24, 112)
    keep(below([side[0].convert("RGB"), labelled(*side, 3)]), options.out / "side.png")
    manned = One("", options.models.parent / "models-driven/1.00/fire_truck", "fire_truck")
    if manned.folder.exists():
        scene = Image.new("RGBA", (420, 196), (*ROAD, 255))
        new.stand(scene, 26, 110, "east")
        her.stand(scene, 137, 115, "north")  # on the ground before the door
        manned.stand(scene, 238, 184, "south-west")
        keep(scene.resize((scene.width * 4, scene.height * 4), Image.Resampling.NEAREST), options.out / "close.png")
    if all((new.folder / f"fire_truck_{way}.png").exists() for way in WAYS):
        cell = (240, 216)
        scene = Image.new("RGBA", (4 * cell[0], 2 * cell[1]), (*ROAD, 255))
        for n, way in enumerate(WAYS):
            x0, _, x1, _ = new.box(way)
            left, top = n % 4 * cell[0], n // 4 * cell[1]
            new.stand(scene, left + (cell[0] - x1 + x0) // 2 + 14, top + cell[1] - 16, way)
        large = scene.resize((scene.width * 2, scene.height * 2), Image.Resampling.NEAREST)
        keep(large, options.out / "directions.png")


if __name__ == "__main__":
    main()
