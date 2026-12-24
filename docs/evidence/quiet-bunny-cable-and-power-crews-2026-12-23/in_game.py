"""Lays the running game's captures of the three crews out as sheets and clips, under `in-game/`.

    uv run python in_game.py --day DIR --dusk DIR --clip DIR

Run from the repository root; the README says how the folders are captured. `--day` and `--dusk` hold the stills of
`tests/probes/quiet_bunny_repair_crews_shots.gd` by the day's light and at dusk, `--clip` its runs of pictures.
"""

import argparse
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

FOLDER = Path(__file__).resolve().parent / "in-game"
INK, PAPER = (240, 236, 226), (38, 35, 41)
CREWS = {"repair_van": "sewer crew", "repair_van_cable": "cable crew", "repair_van_power": "power crew"}
# What of the capture each place shows, in the screen's pixels (the game draws a pixel of a picture as two).
PLACES = {
    "across-upper": ("upper sidewalk", (612, 168, 1148, 468)),
    "across-lower": ("lower sidewalk", (612, 226, 1148, 470)),
    "up": ("street up, left side", (520, 270, 740, 716)),
    "up-right": ("street up, right side", (552, 270, 772, 716)),
}
GAP, LABEL = 10, 24
FRAME = 50  # ms a picture of a clip


def opened(path):
    with Image.open(path) as picture:
        return picture.convert("RGB")


def sheet(rows, title):
    """Rows of pictures, each with a line over it."""
    wide = max(sum(picture.width + GAP for _text, picture in row) for row in rows) + GAP
    high = 34 + sum(max(picture.height for _text, picture in row) + LABEL + GAP for row in rows)
    made = Image.new("RGB", (wide, high), PAPER)
    draw = ImageDraw.Draw(made)
    draw.text((GAP, 6), title, fill=INK, font=ImageFont.load_default(20))
    top = 34
    for row in rows:
        left = GAP
        for text, picture in row:
            draw.text((left, top), text, fill=INK, font=ImageFont.load_default(16))
            made.paste(picture, (left, top + LABEL))
            left += picture.width + GAP
        top += max(picture.height for _text, picture in row) + LABEL + GAP
    return made


def cells(shots, place):
    name, part = PLACES[place]
    return [(f"{crew}, {name}", opened(shots / f"{vehicle}-{place}.png").crop(part)) for vehicle, crew in CREWS.items()]


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--day", type=Path, required=True, help="the stills by the day's light")
    parser.add_argument("--dusk", type=Path, required=True, help="the stills at dusk")
    parser.add_argument("--clip", type=Path, required=True, help="the runs of pictures")
    options = parser.parse_args()
    FOLDER.mkdir(exist_ok=True)
    across = [cells(options.day, place) for place in ("across-upper", "across-lower")]
    sheet(across, "In the game, a street running across").save(FOLDER / "street-across.png", optimize=True)
    up = [cells(options.day, "up"), cells(options.day, "up-right")]
    sheet(up, "In the game, a street running up").save(FOLDER / "street-up.png", optimize=True)
    dusk = [cells(options.dusk, "across-upper")]
    sheet(dusk, "In the game at dusk, upper sidewalk").save(FOLDER / "dusk.png", optimize=True)
    for place, name in (("across-upper", "at-work-street-across"), ("up", "at-work-street-up")):
        frames = [opened(path) for path in sorted(options.clip.glob(f"both-{place}-*.png"))]
        out = FOLDER / f"{name}.webp"
        frames[0].save(out, save_all=True, append_images=frames[1:], duration=FRAME, loop=0, lossless=True, method=4)
        print(f"{out.name}: {len(frames)} pictures, {len(frames) * FRAME / 1000} s, {out.stat().st_size} bytes")


if __name__ == "__main__":
    main()
