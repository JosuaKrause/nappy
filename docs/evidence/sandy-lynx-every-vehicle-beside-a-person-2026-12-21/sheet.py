"""Lays every vehicle's side view beside the mother at one scale (`sheet.png`), and prints the README's tables.

    uv run python sheet.py --evidence DIR [--out DIR]

Run from the repository root. DIR is a `docs/evidence` folder with the committed pictures the sheet is laid from.
The sizes of the models come from `measures.json` (`measure.py`); the real vehicles' sizes are below, in meters.
"""

import argparse
import json
import math
from dataclasses import dataclass
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
METRE = 25.0  # the game's pixels to a meter, for people, houses and vehicles of real size
DOWN = 0.643  # what the camera shows of ground that runs up the screen
PITCH = math.radians(40.0)  # how far the vehicles' camera looks down (`car.py`)
ZOOM = 2
HOW_BIG = "how-big-the-vehicles-are-2026-12-14/models/1.90"
MAIL = "brisk-toad-a-mail-truck-2026-12-19/models"
RED, INK, PAPER, ROAD = (208, 24, 24), (28, 28, 32), (232, 230, 224), (150, 148, 142)


@dataclass(frozen=True)
class Row:
    name: str
    real: tuple[float, float, float]  # long, wide without mirrors, high
    picture: str | None  # under the evidence folder, or under this one when it begins with "side/"
    cars: bool = False  # a car: the player keeps the cars' length


ROWS = [
    Row("crowd car", (4.92, 1.84, 1.45), f"{HOW_BIG}/car", cars=True),
    Row("taxi", (4.92, 1.84, 1.45), None, cars=True),
    Row("police car", (5.39, 1.99, 1.48), f"{HOW_BIG}/police_car/police_car_east.png", cars=True),
    Row("delivery van (planned)", (5.98, 2.07, 2.78), f"{HOW_BIG}/delivery_van/delivery_van_east.png"),
    Row(
        "delivery van (real size)",
        (5.98, 2.07, 2.78),
        "golden-pelican-a-van-fills-its-sidewalk-2026-12-19/models-long/1.90/delivery_van/delivery_van_east.png",
    ),
    Row("boxy delivery truck", (6.12, 2.26, 2.74), f"{HOW_BIG}/delivery_truck/delivery_truck_east.png"),
    Row("ice cream truck", (6.12, 2.26, 2.74), f"{HOW_BIG}/ice_cream_van/ice_cream_van_east.png"),
    Row("repair van", (5.5, 2.02, 2.15), "side/repair_van_alone_west.png"),
    Row("fire truck", (9.1, 2.5, 3.2), f"{HOW_BIG}/fire_truck/fire_truck_east.png"),
    Row(
        "unmarked van",
        (5.5, 2.02, 2.15),
        f"{MAIL}/1.90/unmarked_van/unmarked_van_east.png",
    ),
    Row("army truck", (6.98, 2.36, 2.82), "side/army_truck_east.png"),
    Row("riot van", (5.93, 2.02, 2.62), "side/riot_van_east.png"),
    Row("moving van", (6.9, 2.45, 3.2), "side/moving_van_west.png"),
    Row("backing truck", (10.1, 2.59, 3.66), "side/backing_truck_east.png"),
    Row("mail truck", (6.12, 2.26, 2.74), f"{MAIL}/1.00/mail_truck/mail_truck_east.png"),
]
CELL, COLUMNS, HEAD = (310, 150), 2, 40


def differs(model: dict[str, float], real: tuple[float, float, float]) -> bool:
    """Whether the model is more than a tenth off the real one in its length or its height."""
    return any(abs(model[what] / METRE / given - 1.0) > 0.1 for what, given in (("long", real[0]), ("high", real[2])))


def car(folder: Path) -> Image.Image:
    """The crowd car's three parts as one, its white body painted."""
    body, trim, wheels = (
        Image.open(folder / f"car_side_{part}.png").convert("RGBA") for part in ("body", "trim", "wheels")
    )
    paint = Image.new("RGBA", body.size, (178, 72, 60, 255))
    tinted = Image.composite(Image.blend(paint, body, 0.25), body, body.getchannel("A"))
    tinted.putalpha(body.getchannel("A"))
    for part in (trim, wheels):
        tinted.alpha_composite(part)
    return tinted


def cropped(picture: Image.Image) -> Image.Image:
    return picture.crop(picture.getchannel("A").point(lambda a: 255 if a > 40 else 0).getbbox())


def mark(draw: ImageDraw.ImageDraw, middle: int, ground: int, row: Row) -> None:
    """The real vehicle as this camera shows a box of its size: its near side below the inner line, its roof above."""
    long, wide, high = row.real
    half = round(long * METRE / 2)
    side = high * math.cos(PITCH) * METRE
    top = ground - round(side + wide * math.sin(PITCH) * METRE)
    box = (middle - half, top, middle + half, ground)
    eave = ground - round(side)
    if not row.cars:
        draw.rectangle(box, outline=RED)
        draw.line((box[0], eave, box[2], eave), fill=RED)
        return
    for x in range(box[0], box[2], 6):
        for y in (top, eave, ground):
            draw.line((x, y, min(x + 2, box[2]), y), fill=RED)
    for y in range(top, ground, 6):
        for x in (box[0], box[2]):
            draw.line((x, y, x, min(y + 2, ground)), fill=RED)


def sheet(evidence: Path, models: dict[str, dict[str, float]], out: Path) -> None:
    mother = cropped(Image.open(HERE.parents[2] / "art/illustrated/mother/run_east_0.png").convert("RGBA"))
    drawn = [row for row in ROWS if row.picture]
    lines = math.ceil(len(drawn) / COLUMNS)
    page = Image.new("RGB", (COLUMNS * CELL[0], HEAD + lines * CELL[1]), PAPER)
    draw = ImageDraw.Draw(page)
    labels = []
    for n, row in enumerate(drawn):
        assert row.picture
        left, top = (n % COLUMNS) * CELL[0], HEAD + (n // COLUMNS) * CELL[1]
        ground = top + CELL[1] - 6
        draw.line((left + 4, ground, left + CELL[0] - 4, ground), fill=ROAD)
        source = (HERE if row.picture.startswith("side/") else evidence) / row.picture
        picture = cropped(car(source) if source.is_dir() else Image.open(source).convert("RGBA"))
        page.paste(mother, (left + 8, ground - mother.height), mother)
        middle = left + 40 + (CELL[0] - 44) // 2
        page.paste(picture, (middle - picture.width // 2, ground - picture.height), picture)
        model = models[row.name]
        marked = differs(model, row.real)
        if marked:
            mark(draw, middle, ground, row)
        said = f"{model['long'] / METRE:.1f} long, {model['high'] / METRE:.1f} high"
        if marked:
            said += f"  (real {row.real[0]:.1f}, {row.real[2]:.1f})"
        name = "crowd car and taxi" if row.name == "crowd car" else row.name
        labels.append(((left + 6, top + 2), name, said))
    page = page.resize((page.width * ZOOM, page.height * ZOOM), Image.Resampling.NEAREST)
    draw = ImageDraw.Draw(page)
    title = "Side views beside her, one scale, meters. Red: the real one's size; dashed: a car, which stays."
    draw.text((12, 10), title, INK, ImageFont.load_default(26))
    for (x, y), name, said in labels:
        draw.text((x * ZOOM, y * ZOOM), name, INK, ImageFont.load_default(26))
        draw.text((x * ZOOM, y * ZOOM + 30), said, INK, ImageFont.load_default(20))
    page.quantize(colors=256, dither=Image.Dither.NONE).save(out / "sheet.png", optimize=True)


def tables(models: dict[str, dict[str, float]]) -> None:
    print("| Vehicle | Model, px: long, wide, high | Model, m | Real, m | Off: long, high |")
    print("|---|---|---|---|---|")
    for row in ROWS:
        model = models[row.name]
        size = [model[what] for what in ("long", "wide", "high")]
        metres = " x ".join(f"{v / METRE:.2f}" for v in size)
        off = [size[at] / METRE - row.real[at] for at in (0, 2)]
        print(
            f"| {row.name} | {' x '.join(f'{v:.0f}' for v in size)} | {metres} | "
            f"{' x '.join(f'{v:.2f}' for v in row.real)} | {off[0]:+.1f}, {off[1]:+.1f} |"
        )
    print()
    print("| Vehicle | Over mirrors, px | Driving up | Driving across | Parked up | Parked across |")
    print("|---|---|---|---|---|---|")
    for row in ROWS:
        wide, over = models[row.name]["wide"], models[row.name]["wide_mirrors"]
        free = ((64 - over) / 2, (48 - over * DOWN) / 2, (80 - wide) / 2, (72 - wide * DOWN) / 2)
        print(f"| {row.name} | {over:.0f} | " + " | ".join(f"{v:.1f}" for v in free) + " |")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--evidence", type=Path, required=True, help="a docs/evidence folder with the pictures")
    parser.add_argument("--out", type=Path, default=HERE, help="the folder sheet.png goes to (this one)")
    options = parser.parse_args()
    models = json.loads((HERE / "measures.json").read_text(encoding="utf-8"))
    sheet(options.evidence.resolve(), models, options.out)
    tables(models)


if __name__ == "__main__":
    main()
