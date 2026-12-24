"""Puts the captures of `shots.gd` together into the pictures and clips of this record.

    uv run python sheets.py --shots DIR --out DIR stills|clips
"""

import argparse
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[3]
PAGE, INK = (38, 36, 42), (236, 232, 224)
PLACES = {
    "across-upper": "street across, she is on the upper sidewalk",
    "across-lower": "street across, she is on the lower sidewalk",
    "up": "street up, she comes from below",
    "up-from-above": "street up, she comes from above",
    "paved-across-upper": "pedestrian street across, she is beside the houses",
    "paved-across-lower": "pedestrian street across, she is beside the shore",
    "paved-up": "pedestrian street up, she comes from below",
    "paved-up-from-above": "pedestrian street up, she comes from above",
}
LETTERS = {"water_main_a": "Water main A", "water_main_b": "Water main B"}
# What of a capture is kept, from its left and its upper edge: the thing and her before it, in the screen's own pixels.
ACROSS, UP, UP_LEFT, PAVED_UP, PAVED_UP_LEFT = (560, 0, 1280, 720), (80, 0, 800, 720), (480, 0, 1200, 720), (160, 0, 880, 720), (400, 0, 1120, 720)
CUTS = {
    "across-upper": ACROSS, "across-lower": ACROSS, "up": UP, "up-from-above": UP_LEFT,
    "paved-across-upper": ACROSS, "paved-across-lower": ACROSS, "paved-up": PAVED_UP, "paved-up-from-above": PAVED_UP_LEFT,
}  # fmt: skip
RIVER = 462  # the row of the screen where the quay's wall begins in the capture beside the shore
STREETS = {"across": "street-across", "up": "street-up", "paved-across": "pedestrian-street-across", "paved-up": "pedestrian-street-up"}


def street_of(place):
    return max((way for way in STREETS if place.startswith(way)), key=len)


def font(size):
    found = sorted((ROOT / "assets").rglob("*.ttf"))
    return ImageFont.truetype(str(found[0]), size) if found else ImageFont.load_default(size)


def stills(shots, out):
    """For each design and each way a street runs, her on the one side of it and on the other."""
    gap, head = 10, 28
    for thing, letter in LETTERS.items():
        for way, street in STREETS.items():
            places = [place for place in PLACES if street_of(place) == way and (shots / f"{thing}-{place}.png").exists()]
            if not places:
                continue
            cuts = [Image.open(shots / f"{thing}-{place}.png").convert("RGB").crop(CUTS[place]) for place in places]
            sheet = Image.new("RGB", (sum(cut.width + gap for cut in cuts) - gap, cuts[0].height + head), PAGE)
            draw, x = ImageDraw.Draw(sheet), 0
            for place, cut in zip(places, cuts, strict=True):
                draw.text((x + 6, 5), f"{letter}: {PLACES[place]}", INK, font(16))
                sheet.paste(cut, (x, head))
                x += cut.width + gap
            sheet.save(out / f"{letter.lower().replace(' ', '-')}-{street}.webp", quality=92, method=6)


def clips(shots, out, quality=82):
    """The water as it moves, every picture 50 ms, as large as on the screen."""
    for thing, letter in LETTERS.items():
        for place, box in CUTS.items():
            names = sorted(shots.glob(f"{thing}-{place}-0*.png"))
            frames = [Image.open(path).convert("RGB").crop(box) for path in names]
            if not frames:
                continue
            if place == "paved-across-lower":  # the river moves at a pace of its own and would jump at the seam: here it stands still
                for frame in frames[1:]:
                    frame.paste(frames[0].crop((0, RIVER, frames[0].width, frames[0].height)), (0, RIVER))
            way = street_of(place)
            where = {"across-upper": "-upper-sidewalk", "across-lower": "-lower-sidewalk"}.get(place, place[len(way) :])
            path = out / f"{letter.lower().replace(' ', '-')}-moving-{STREETS[way]}{where}.webp"
            for q in range(quality, 9, -8):
                frames[0].save(path, save_all=True, append_images=frames[1:], duration=50, loop=0, quality=q, method=6)
                if path.stat().st_size < 1_000_000:
                    break
            print(path.name, len(frames), "pictures", path.stat().st_size, "bytes, quality", q)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("what", choices=("stills", "clips"))
    parser.add_argument("--shots", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    options = parser.parse_args()
    {"stills": stills, "clips": clips}[options.what](options.shots, options.out)


if __name__ == "__main__":
    main()
