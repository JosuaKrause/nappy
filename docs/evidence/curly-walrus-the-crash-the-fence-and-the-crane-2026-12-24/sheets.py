"""Puts the captures of `shots.gd` together into the pictures of this record: the new things alone, as large as on the screen, one close, and
what moves as a clip.

    uv run python sheets.py --shots DIR --out DIR [--only THING ...]
"""

import argparse
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[3]
PAGE, INK = (38, 36, 42), (236, 232, 224)
NAMES = {
    "works_fence": "fence-with-the-plate-street-closed",
    "crane": "truck-crane-with-its-cabs-and-weights",
}
PLACES = {
    "across": {"across-upper": "street across, she is on the upper sidewalk", "across-lower": "street across, she is on the lower sidewalk"},
    "up": {"up": "street up, she comes from below", "up-from-above": "street up, she comes from above"},
}
# What is shown close: the capture and the part of it, in pixels of the screen.
CLOSE = {
    ("works_fence", "across"): ("across-upper", (580, 230, 1060, 600)),
    ("works_fence", "up"): ("up", (240, 60, 860, 460)),
    ("crane", "across"): ("across-upper", (700, 0, 1280, 720)),
}
CLIPS = {("crane", "across"): {"across-upper": (560, 0, 1280, 720), "across-lower": (560, 0, 1280, 720)}}


def font(size):
    found = sorted((ROOT / "assets").rglob("*.ttf"))
    return ImageFont.truetype(str(found[0]), size) if found else ImageFont.load_default(size)


# A capture that is cut off below: there the quay's rail and lantern begin, which are still drawn the old way.
ENDS = {("works_fence", "across"): 600}


def side_by_side(shots, thing, way, out):
    """She before the thing at each place, the whole screen."""
    pictures = [(says, Image.open(shots / f"{thing}-{place}.png").convert("RGB")) for place, says in PLACES[way].items() if (shots / f"{thing}-{place}.png").exists()]
    gap, head = 10, 26
    wide, high = pictures[0][1].size
    high = ENDS.get((thing, way), high)
    sheet = Image.new("RGB", (len(pictures) * (wide + gap) - gap, high + head), PAGE)
    draw = ImageDraw.Draw(sheet)
    for n, (says, picture) in enumerate(pictures):
        draw.text((n * (wide + gap) + 6, 4), says, INK, font(15))
        sheet.paste(picture, (n * (wide + gap), head))
    sheet.save(out / f"{NAMES[thing]}-street-{way}.webp", quality=90, method=6)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--shots", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--only", nargs="*", choices=NAMES, help="these things alone")
    options = parser.parse_args()
    for thing in options.only or NAMES:
        for way, places in PLACES.items():
            if not any((options.shots / f"{thing}-{place}.png").exists() for place in places):
                continue
            side_by_side(options.shots, thing, way, options.out)
            place, box = CLOSE[thing, way]
            near = Image.open(options.shots / f"{thing}-{place}.png").convert("RGB").crop(box)
            near.resize((near.width * 3, near.height * 3), Image.Resampling.NEAREST).save(options.out / f"{NAMES[thing]}-close-street-{way}.webp", quality=85, method=6)
            for place, box in CLIPS.get((thing, way), {}).items():
                frames = [Image.open(path).convert("RGB").crop(box) for path in sorted(options.shots.glob(f"{thing}-{place}-[0-9][0-9][0-9].png"))]
                if not frames:
                    continue
                path = options.out / f"{NAMES[thing]}-tank-swings-{place}.webp"
                for quality in range(82, 9, -8):  # a file of the evidence holds at most a megabyte
                    frames[0].save(path, save_all=True, append_images=frames[1:], duration=50, loop=0, quality=quality, method=6)
                    if path.stat().st_size < 1_000_000:
                        break
                print(path.name, len(frames), "pictures", path.stat().st_size, "bytes, quality", quality)


if __name__ == "__main__":
    main()
