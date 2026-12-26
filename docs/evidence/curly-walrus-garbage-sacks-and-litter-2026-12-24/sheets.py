"""Puts the captures of `shots.gd` and the pictures of `finish.py` together into the pictures and the clip of this record.

uv run python sheets.py --shots DIR --pictures DIR --out DIR
"""

import argparse
import json
from pathlib import Path

from PIL import Image

PAGE, PAVING = (206, 202, 196), (0x9F, 0x8D, 0x78, 255)
GAP = 8
# What of a capture is kept, in the screen's pixels, of which a pixel of the game takes two.
GROWS = [(f"grows-day-{day}", (440, 200, 1080, 440)) for day in (7, 9, 13)]
KIT = [
    ["sack_a", "sack_b", "sack_torn", "sacks_two", "heap_small_across", "heap_boards_across", "heap_large_across"],
    ["heap_small_up", "heap_boards_up", "heap_large_up"],
    ["newspaper", "papers", "cup", "can", "bottle", "bag", "pizza_box", "drift_across", "drift_up"],
]


def enlarged(picture, times):
    return picture.resize((picture.width * times, picture.height * times), Image.Resampling.NEAREST)


def cut(shots, name, box, times=1):
    return enlarged(Image.open(shots / f"{name}.png").convert("RGB").crop(box), times)


def stacked(parts, beside=False):
    wide, high = [p.width for p in parts], [p.height for p in parts]
    size = (sum(wide) + GAP * (len(parts) - 1), max(high)) if beside else (max(wide), sum(high) + GAP * (len(parts) - 1))
    sheet, at = Image.new("RGB", size, PAGE), 0
    for part in parts:
        sheet.paste(part, (at, 0) if beside else (0, at))
        at += (part.width if beside else part.height) + GAP
    return sheet


def kit(pictures):
    """Every picture of the kit with its shadow, as the screen shows it: a pixel of the game is two."""
    told, rows = json.loads((pictures / "trash.json").read_text()), []
    for names in KIT:
        tiles = []
        for name in names:
            name = name if name in told else f"litter_{name}"
            note = told[name]
            (x, y), (w, h) = note["anchor"], note["canvas"]
            left, up, right, down = x, y, w - x, h - y
            shadow = note.get("shadow")
            if shadow:
                (sx, sy), (sw, sh) = shadow["anchor"], shadow["canvas"]
                left, up, right, down = max(left, sx), max(up, sy), max(right, sw - sx), max(down, sh - sy)
            tile = Image.new("RGBA", (left + right + 8, up + down + 8), PAVING)
            if shadow:
                fallen = Image.open(pictures / "long-shadows" / f"{name}.png").getchannel("A").point(lambda v: round(v * 0.22))
                dark = Image.new("RGBA", fallen.size, (0, 0, 0, 255))
                dark.putalpha(fallen)
                tile.alpha_composite(dark, (left - sx + 4, up - sy + 4))
            tile.alpha_composite(Image.open(pictures / "trash" / f"{name}.png").convert("RGBA"), (left - x + 4, up - y + 4))
            tiles.append(tile)
        high = max(t.height for t in tiles)
        row = Image.new("RGBA", (sum(t.width for t in tiles), high), PAVING)
        at = 0
        for tile in tiles:
            row.paste(tile, (at, high - tile.height))
            at += tile.width
        rows.append(row)
    sheet, at = Image.new("RGBA", (max(r.width for r in rows), sum(r.height for r in rows)), PAVING), 0
    for row in rows:
        sheet.paste(row, (0, at))
        at += row.height
    return enlarged(sheet.convert("RGB"), 2)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--shots", type=Path, required=True)
    parser.add_argument("--pictures", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    options = parser.parse_args()
    shots, out = options.shots, options.out
    made = {
        "trash-grows-over-the-days": stacked([cut(shots, *one) for one in GROWS]),
        "heaps-upper-sidewalk": cut(shots, "upper-day-13", (40, 200, 760, 440)),
        "heaps-lower-sidewalk": cut(shots, "lower-day-13", (40, 260, 760, 412)),
        "heaps-streets-running-up": stacked(
            [cut(shots, "left-day-13", (470, 0, 780, 440)), cut(shots, "right-day-13", (480, 0, 776, 440))], beside=True
        ),
        "sacks-in-an-alley": cut(shots, "alley-day-6", (560, 60, 720, 400)),
        "heap-beside-a-full-bin": cut(shots, "bins-day-13", (360, 200, 1000, 440)),
        "heaps-close": stacked([cut(shots, "upper-day-13", (40, 246, 360, 370), 3), cut(shots, "upper-day-13", (346, 246, 666, 370), 3)]),
        "bin-close": cut(shots, "bins-day-13", (640, 250, 950, 440), 3),
        "torn-sack-close": cut(shots, "bins-day-13", (460, 250, 620, 360), 3),
        "the-whole-kit": kit(options.pictures),
    }
    for name, sheet in made.items():
        sheet.save(out / f"{name}.webp", lossless=True, method=6)
        print(name, sheet.size, (out / f"{name}.webp").stat().st_size)
    frames = [Image.open(path).convert("RGB").crop((330, 200, 950, 440)) for path in sorted(shots.glob("walk-day-10-*.png"))]
    for quality in range(88, 9, -8):
        path = out / "she-walks-past.webp"
        frames[0].save(path, save_all=True, append_images=frames[1:], duration=50, loop=0, quality=quality, method=6)
        if path.stat().st_size < 900_000:
            break
    print(path.name, len(frames), path.stat().st_size)
    for kind in ("trash/sack*", "trash/heap*", "trash/litter*", "long-shadows/*"):
        paths = sorted(options.pictures.glob(f"{kind}.png"))
        boxes = [Image.open(p).getchannel("A").getbbox() for p in paths]
        area = sum((x1 - x0 + 2) * (y1 - y0 + 2) for x0, y0, x1, y1 in boxes)
        print(f"{kind}: {len(paths)} pictures, {sum(p.stat().st_size for p in paths)} bytes as files, {4 * area} bytes in memory")


if __name__ == "__main__":
    main()
