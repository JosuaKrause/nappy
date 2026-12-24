"""Puts the captures of `shots.gd` and the pictures of `render.py` together into the sheets and clips of this record.

    uv run python sheets.py stills --shots DIR --out DIR
    uv run python sheets.py clips --shots DIR --out DIR
    uv run python sheets.py rounds --pictures DIR --out DIR
    uv run python sheets.py measure --pictures DIR --out DIR
"""

import argparse
import json
from pathlib import Path

from PIL import Image

PAGE = (38, 36, 42)
PAVING = (0x9F, 0x8D, 0x78, 255)
WAYS = ("north-west", "north", "north-east", "west", None, "east", "south-west", "south", "south-east")
MIRRORED = {"south-west": "south-east", "west": "east", "north-west": "north-east"}
# What of a capture is kept round him, left, up, right and down, in the screen's pixels, of which a pixel of the game takes two: with her beside
# him, as large as on the screen, and him alone, to be shown three times as large. No roof with today's things on it is in one.
WIDE = {"upper": (-150, -150, 330, 110), "lower": (-330, -110, 150, 41), "left": (-78, -150, 222, 240), "right": (-222, -168, 78, 210)}
CLOSE = {"upper": (-56, -104, 164, 46), "lower": (-164, -104, 56, 41), "left": (-78, -96, 78, 108), "right": (-78, -140, 78, 40)}
CLOSE_WALK = {"upper": (-116, -100, 116, 36), "lower": (-116, -100, 116, 36), "left": (-60, -168, 60, 100), "right": (-60, -168, 60, 100)}
STREETS_RUN = ("east", "south", "west", "north")
NAMES = {"shouter": "shouting-man", "sweeper": "leaf-blower"}
STREETS = {"upper": "upper-sidewalk", "lower": "lower-sidewalk", "left": "left-sidewalk", "right": "right-sidewalk"}


def cut(path, at, box, times=1):
    x, y = (round(v) for v in at)
    made = Image.open(path).convert("RGB").crop((x + box[0], y + box[1], x + box[2], y + box[3]))
    return made.resize((made.width * times, made.height * times), Image.Resampling.NEAREST)


def scenes(shots):
    for path in sorted(shots.glob("*-*.json")):
        who, place = path.stem.split("-")
        yield path.stem, who, place, json.loads(path.read_text())["him"], sorted(shots.glob(f"{path.stem}-*.png"))


def stills(shots, out):
    """Four moments of each, as large as in the game, one row for each sidewalk."""
    gap = 8
    for who, name in NAMES.items():
        rows = []
        for _stem, whose, place, him, frames in scenes(shots):
            if whose == who and frames:
                moments = [frames[len(frames) * n // 4] for n in range(4)] if who == "sweeper" else [frames[n * len(frames) // 94] for n in (7, 26, 54, 80)]
                rows.append([cut(path, him, WIDE[place]) for path in moments])
        wide = max(sum(one.width + gap for one in row) for row in rows) - gap
        sheet = Image.new("RGB", (wide, sum(row[0].height + gap for row in rows) - gap), PAGE)
        y = 0
        for row in rows:
            x = 0
            for one in row:
                sheet.paste(one, (x, y))
                x += one.width + gap
            y += row[0].height + gap
        sheet.save(out / f"{name}-in-the-street.webp", quality=92, method=6)


def moving(frames, path, quality=86, lossless=False):
    for q in range(quality, 9, -8):
        frames[0].save(path, save_all=True, append_images=frames[1:], duration=50, loop=0, quality=q, method=6, lossless=lossless)
        if path.stat().st_size < 900_000 or lossless:
            break
    print(path.name, len(frames), "pictures", frames[0].size, path.stat().st_size, "bytes")


def clips(shots, out):
    """Every picture 50 ms, as large as on the screen and three times as large."""
    for _stem, who, place, him, paths in scenes(shots):
        name = f"{NAMES[who]}-{STREETS[place]}"
        moving([cut(path, him, WIDE[place]) for path in paths], out / f"{name}.webp")
        close = CLOSE_WALK if who == "shouter" else CLOSE
        moving([cut(path, him, close[place], 3) for path in paths], out / f"{name}-close.webp")


def rounds(pictures, out):
    """The shouting man in all eight ways on plain paving, his whole round, three times as large as in the game."""
    told = json.loads((pictures / "shouter.json").read_text())
    wide = told["canvas"][0]
    # Each has the room of his shadow round him: left, up, right and down of where he stands.
    room = (44, 47, 34, 34)
    cell = (room[0] + room[2], room[1] + room[3])
    frames = []
    for n in range(told["in a round"]):
        sheet = Image.new("RGBA", (3 * cell[0], 3 * cell[1]), PAVING)
        for spot, way in enumerate(WAYS):
            if way is None:
                continue
            x, y = (spot % 3) * cell[0] + room[0], (spot // 3) * cell[1] + room[1]
            shadow = Image.open(pictures / "long-shadows" / f"shouter_walk_{way}_{n // 2}.png").convert("RGBA")
            dark = Image.new("RGBA", shadow.size, (0, 0, 0, 255))
            dark.putalpha(shadow.getchannel("A").point(lambda v: round(v * 0.22)))
            anchor = told["shadow"]["anchor"]
            sheet.alpha_composite(dark, (x - anchor[0], y - anchor[1]))
            man = Image.open(pictures / "shouter" / f"walk_{MIRRORED.get(way, way)}_{n}.png").convert("RGBA")
            left = told["anchor"][0]
            if way in MIRRORED:
                man, left = man.transpose(Image.Transpose.FLIP_LEFT_RIGHT), wide - left
            sheet.alpha_composite(man, (x - left, y - told["anchor"][1]))
        frames.append(sheet.convert("RGB").resize((sheet.width * 3, sheet.height * 3), Image.Resampling.NEAREST))
    moving(frames, out / "shouting-man-all-eight-ways-close.webp")


def measure(pictures, _out):
    """How many pictures each kind is and what they add to a page: each cut to what is not empty with a pixel round it, 4 bytes a pixel in memory."""
    kinds = {
        "shouter": "shouter/*.png", "his shadows": "long-shadows/shouter_*.png", "sweeper": "sweeper/*.png",
        "the sweeper's shadows": "long-shadows/sweeper_*.png", "heap": "leaves/heap_*.png", "the heap's shadows": "long-shadows/leaves_*.png",
        "leaves and dust in the air": "leaves/air_*.png",
    }  # fmt: skip
    for kind, names in kinds.items():
        paths = sorted(pictures.glob(names))
        boxes = [Image.open(path).convert("RGBA").getchannel("A").getbbox() for path in paths]
        area = sum((x1 - x0 + 2) * (y1 - y0 + 2) for x0, y0, x1, y1 in boxes)
        print(f"{kind}: {len(paths)} pictures, {sum(path.stat().st_size for path in paths)} bytes as files, {4 * area} bytes in memory")
    for name in ("shouter", "sweeper"):
        told = json.loads((pictures / f"{name}.json").read_text())
        (x, y), found = told["anchor"], {}
        for way in told["ways"]:
            boxes = [Image.open(path).convert("RGBA").getchannel("A").getbbox() for path in pictures.glob(f"{name}/*_{way}_*.png")]
            found[way] = [min(b[0] for b in boxes) - x, min(b[1] for b in boxes) - y, max(b[2] for b in boxes) - x, max(b[3] for b in boxes) - y]
        print(name, "covers, left, up, right and down of his ground point:", found)
    told = json.loads((pictures / "leaves.json").read_text())
    for way in STREETS_RUN:
        box, (x, y) = Image.open(pictures / f"leaves/heap_{way}.png").convert("RGBA").getchannel("A").getbbox(), told["heap"]["anchor"]
        print("heap", way, [box[0] - x, box[1] - y, box[2] - x, box[3] - y])


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("what", choices=("stills", "clips", "rounds", "measure"))
    parser.add_argument("--shots", type=Path)
    parser.add_argument("--pictures", type=Path)
    parser.add_argument("--out", type=Path, required=True)
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    if options.what in ("rounds", "measure"):
        {"rounds": rounds, "measure": measure}[options.what](options.pictures, options.out)
    else:
        {"stills": stills, "clips": clips}[options.what](options.shots, options.out)


if __name__ == "__main__":
    main()
