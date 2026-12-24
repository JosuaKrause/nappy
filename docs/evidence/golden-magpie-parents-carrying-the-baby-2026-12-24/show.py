"""Makes the game's pictures from what `carry.py` rendered, and the stills and clips that are shown.

    uv run python show.py --made DIR --shoulder DIR --halls DIR --basement DIR --street FILE --out DIR [--no-clips]

`--made` holds `mother/` and `father/` as `carry.py` wrote them with a run of 32 pictures, `--shoulder` the same two in the
other hold, `--halls` and `--basement` the `held/` folders of the escape's rooms (the pull requests #2778 and #2780), and
`--street` a capture of the escape's street with nobody in it (`street.gd` beside this). Every still and clip is twice the
game's pixels, which is their size on the screen, but where the README says otherwise.
"""

import argparse
import json
import math
from itertools import pairwise
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[3]
SCALE = 16
WAYS = {
    "east": "side",
    "south-east": "front_diagonal",
    "south": "front",
    "south-west": "front_diagonal_west",
    "west": "side_west",
    "north-west": "back_diagonal_west",
    "north": "back",
    "north-east": "back_diagonal",
}
ORDER = list(WAYS)
GAITS = {"stand": 1, "walk": 32, "run": 32}
RUN_KEPT = 16  # the pictures of the run that are kept for the game
# The ground of one cycle of two steps, as the model's own legs cover it, in the game's pixels: 51 and 79 of the gait
# tables at the size each parent has.
CYCLES = {"mother": {"walk": 47.02, "run": 72.84}, "father": {"walk": 48.45, "run": 75.05}}
SPEEDS = {"walk": 92.0, "run": 168.0}
# The color the game lays over whoever is in the place.
OVER = {"hall": (0.70, 0.72, 0.86), "stairs": (0.86, 0.34, 0.32), "basement": (0.76, 0.77, 0.84), "plain": (1, 1, 1)}
HALL, STAIRS, BASEMENT = (9, 82), (-23, 48), (9, 118)  # where the plan's first pixel is in each room's picture
GRAY, BLACK = (122, 122, 126), (24, 23, 28)


class Parent:
    """One parent's pictures at the game's size, each with the pixel that stands on the ground."""

    def __init__(self, folder, name):
        self.folder, self.name, self.made = folder / name, name, {}
        self.canvas = json.loads((self.folder / "report.json").read_text())["her canvas"]

    def picture(self, way, gait, n=0):
        if (way, gait, n) not in self.made:
            large = Image.open(self.folder / f"{self.name}_{gait}_{WAYS[way]}_{n}@{SCALE}x.png").convert("RGBa")
            size = (large.width // SCALE, large.height // SCALE)
            self.made[way, gait, n] = large.resize(size, Image.Resampling.BOX).convert("RGBA")
        return self.made[way, gait, n]

    def ground(self, way):
        return self.canvas[WAYS[way]][1]

    def stand(self, whole, at, way, over="plain", gait="stand", n=0):
        """Lays the parent into a picture with the feet at `at`, the game's oval under them."""
        x, y = round(at[0]), round(at[1])
        dark = Image.new("RGBA", (24 * 4, 15 * 4))
        ImageDraw.Draw(dark).ellipse((12, 14, 84, 46), fill=(10, 8, 14, 95))
        whole.alpha_composite(dark.resize((24, 15), Image.Resampling.BOX), (x - 12, y - 7))
        tone = over if isinstance(over, tuple) else OVER[over]
        made = self.picture(way, gait, n)
        bands = [band.point(lambda v, s=share: min(255, round(v * s))) for band, share in zip(made.split()[:3], tone, strict=True)]
        a, b = self.ground(way)
        whole.alpha_composite(Image.merge("RGBA", (*bands, made.getchannel("A"))), (x - a, y - b))


def larger(picture, times=2):
    return picture.resize((picture.width * times, picture.height * times), Image.Resampling.NEAREST)


def page(pictures, across, gap=10, ground=BLACK):
    if across:
        made = Image.new("RGB", (sum(p.width + gap for p in pictures) - gap, max(p.height for p in pictures)), ground)
    else:
        made = Image.new("RGB", (max(p.width for p in pictures), sum(p.height + gap for p in pictures) - gap), ground)
    at = 0
    for p in pictures:
        made.paste(p.convert("RGB"), (at, 0) if across else (0, at))
        at += (p.width if across else p.height) + gap
    return made


def written(picture, words, ground=(38, 38, 42)):
    """The picture under a line of words."""
    made = Image.new("RGB", (picture.width, picture.height + 24), ground)
    made.paste(picture.convert("RGB"), (0, 24))
    face = ImageFont.load_default(15)
    ImageDraw.Draw(made).text((5, 3), words, fill=(240, 240, 240), font=face)
    return made


# ---------------------------------------------------------------- the stills ---


def alone(parent, way, gait="stand", n=0, times=6, size=(44, 54)):
    made = Image.new("RGBA", size, (*GRAY, 255))
    parent.stand(made, (size[0] // 2, size[1] - 7), way, "plain", gait, n)
    return larger(made, times)


def row(parent, gait, n, times):
    return page([alone(parent, way, gait, n, times) for way in ORDER], True, 0)


def room(folder, name):
    drawn = Image.open(folder / f"{name}.png").convert("RGBA")
    made = Image.new("RGBA", drawn.size, (*BLACK, 255))
    made.alpha_composite(drawn)
    return made


def hallway(folder, parent):
    made = room(folder, "hallway-top-power-out")
    parent.stand(made, (240 + HALL[0], 52 + HALL[1]), "south", "hall")
    parent.stand(made, (110 + HALL[0], 30 + HALL[1]), "east", "hall", "walk", 3)
    parent.stand(made, (390 + HALL[0], 34 + HALL[1]), "west", "hall", "run", 2)
    made.alpha_composite(Image.open(folder / "chandelier-power-out.png").convert("RGBA"))
    return larger(made)


def stairwell(folder, parent):
    made = room(folder, "stairwell-power-out")
    for at, way in (((128, 144), "south-east"), ((176, 416), "south-west")):
        parent.stand(made, (at[0] + STAIRS[0], at[1] + STAIRS[1]), way, "stairs", "walk", 4)
    made.alpha_composite(Image.open(folder / "stairwell-rails-power-out.png").convert("RGBA"))
    return larger(made)


def basement(folder, parent):
    made = room(folder, "basement")
    bands = [band.point(lambda v, s=share: round(v * s)) for band, share in zip(made.split()[:3], OVER["basement"], strict=True)]
    made = Image.merge("RGBA", (*bands, made.getchannel("A")))
    for at, way, gait, n in (((100, 352), "north-east", "run", 0), ((144, 268), "north", "walk", 3)):
        parent.stand(made, (at[0] + BASEMENT[0], at[1] + BASEMENT[1]), way, "basement", gait, n)
    return larger(made.crop((0, 340, made.width, 520)))


def todays(name, times):
    """The drawn picture the game has today, of the same direction."""
    drawn = Image.open(ROOT / f"art/illustrated/svg-transfer/rig/{name}_carrying_front_diagonal_c.png").convert("RGBA")
    made = Image.new("RGBA", (44, 54), (*GRAY, 255))
    made.alpha_composite(drawn, (22 - drawn.width // 2, 54 - 6 - drawn.height))
    return larger(made, times)


def stills(parents, shoulder, options):
    out = options.out
    both = [page([row(p, "stand", 0, 4), row(p, "walk", 0, 4), row(p, "run", 8, 4)], False, 0) for p in parents]
    page(both, False, 0).save(out / "eight-directions.png", optimize=True)
    small = [row(p, gait, n, 2) for p in parents for gait, n in (("stand", 0), ("walk", 0), ("run", 8))]
    page(small, False, 0).save(out / "eight-directions-screen-size.png", optimize=True)
    holds = [
        page([written(alone(a, "south-east"), "A: in the arm"), written(alone(b, "south-east"), "B: at the shoulder")], True)
        for a, b in zip(parents, shoulder, strict=True)
    ]
    page(holds, True, 40).save(out / "two-holds.png", optimize=True)
    beside = [page([written(todays(p.name, 6), "today, drawn"), written(alone(p, "south-east"), "new, the model")], True) for p in parents]
    page(beside, True, 40).save(out / "beside-todays.png", optimize=True)
    page([hallway(options.halls, p) for p in parents], False).save(out / "in-the-hallway.png", optimize=True)
    page([stairwell(options.halls, p) for p in parents], True).save(out / "in-the-stairwell.png", optimize=True)
    page([basement(options.basement, p) for p in parents], True).save(out / "in-the-basement.png", optimize=True)


# ---------------------------------------------------------------- the clips ---


def way_of(x, y):
    return ORDER[round(math.degrees(math.atan2(y, x)) / 45.0) % 8]


def past(parent, street, tone, path, out, quality=60):
    """The parent along `path`, (gait, place) after place, 50 ms a picture. The camera stays."""
    pictures, covered, left = [], 0.0, 0.0
    for (_gait, a), (gait, b) in pairwise(path):
        if gait == "stand":
            pictures += [framed(parent, street, b, "south", tone, "stand", 0)] * 14
            covered, left = 0.0, 0.0
            continue
        far = math.dist(a, b)
        step, cycle, done = SPEEDS[gait] * 0.05, CYCLES[parent.name][gait], left
        while done < far:
            share = done / far
            n = int((covered + done) / cycle * GAITS[gait]) % GAITS[gait]
            if gait == "run":
                n -= n % (GAITS[gait] // RUN_KEPT)
            at = (a[0] + (b[0] - a[0]) * share, a[1] + (b[1] - a[1]) * share)
            pictures.append(framed(parent, street, at, way_of(b[0] - a[0], b[1] - a[1]), tone, gait, n))
            done += step
        covered, left = covered + far, done - far
    pictures[0].save(out, save_all=True, append_images=pictures[1:], duration=50, loop=0, quality=quality, method=6)
    print(out.name, len(pictures), "pictures,", out.stat().st_size // 1024, "KB")


def framed(parent, street, at, way, tone, gait, n):
    edge = 60
    wide = Image.new("RGBA", (street.width + 2 * edge, street.height + 2 * edge))
    wide.paste(street, (edge, edge))
    parent.stand(wide, (at[0] + edge, at[1] + edge), way, tone, gait, n)
    return larger(wide.crop((edge, edge, edge + street.width, edge + street.height))).convert("RGB")


def steps(parent, out):
    """The run going east on the spot in 8, 16 and 32 pictures, a tick of the game (33 ms) a picture."""
    pictures, cycle = [], CYCLES[parent.name]["run"]
    for tick in range(round(cycle / SPEEDS["run"] * 30 * 6)):
        n = int(tick * SPEEDS["run"] / 30 / cycle * 32) % 32
        shown = [written(alone(parent, "east", "run", n - n % (32 // count), 4, (60, 54)), str(count)) for count in (8, 16, 32)]
        pictures.append(page(shown, True, 0))
    pictures[0].save(out, save_all=True, append_images=pictures[1:], duration=33, loop=0, quality=70, method=6)
    print(out.name, len(pictures), "pictures,", out.stat().st_size // 1024, "KB")


# ---------------------------------------------------------------- the game's pictures ---


def held(parents, out):
    """The pictures for the game, a sheet for each parent and gait: a row to a direction, from east round by south."""
    out.mkdir(exist_ok=True)
    told = {}
    for parent in parents:
        reach = {}
        for way in ORDER:
            ax, ay = parent.ground(way)
            boxes = [parent.picture(way, gait, n).getchannel("A").getbbox() for gait, count in GAITS.items() for n in range(count)]
            reach[way] = [max(max(ax - b[0], b[2] - ax) for b in boxes), max(ay - b[1] for b in boxes), max(b[3] - ay for b in boxes)]
        half, up, down = (max(r[i] for r in reach.values()) for i in range(3))
        area = dict.fromkeys(GAITS, 0)
        for gait, count in (("stand", 1), ("walk", 32), ("run", RUN_KEPT)):
            sheet = Image.new("RGBA", (2 * half * count, (up + down) * 8))
            for r, way in enumerate(ORDER):
                ax, ay = parent.ground(way)
                for c in range(count):
                    made = parent.picture(way, gait, c * GAITS[gait] // count).crop((ax - half, ay - up, ax + half, ay + down))
                    sheet.paste(made, (c * 2 * half, r * (up + down)))
                    area[gait] += (2 * reach[way][0] + 2) * (up + down + 2) * 4
            sheet.save(out / f"{parent.name}-{gait}.png", optimize=True)
        told[parent.name] = {
            "cell": [2 * half, up + down],
            "ground": [half, up],
            "half the width a direction needs": {way: r[0] for way, r in reach.items()},
            "bytes in memory, each direction at its own width": area,
        }
    (out / "pictures.json").write_text(json.dumps(told, indent=1) + "\n")
    print(json.dumps(told))


def main():
    parser = argparse.ArgumentParser(prog="show.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--made", type=Path, required=True, help="what carry.py wrote, mother/ and father/")
    parser.add_argument("--shoulder", type=Path, required=True, help="the same in the other hold, standing, going south-east")
    parser.add_argument("--halls", type=Path, required=True, help="held/ of the hallways and the stairwell")
    parser.add_argument("--basement", type=Path, required=True, help="held/ of the basement")
    parser.add_argument("--street", type=Path, required=True, help="the capture of the street, with its .json beside it")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--no-clips", action="store_true", help="the stills alone")
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    parents, shoulder = [[Parent(folder, name) for name in ("mother", "father")] for folder in (options.made, options.shoulder)]
    held(parents, options.out / "held")
    stills(parents, shoulder, options)
    told = json.loads(options.street.with_suffix(".json").read_text())
    street = Image.open(options.street).convert("RGBA")
    street = street.resize((street.width // 2, street.height // 2), Image.Resampling.BOX).crop(told["crop"])
    tone = tuple(told["tone"])
    seen = []
    for parent in parents:
        made = street.copy()
        for at, way, gait, n in told["stands"]:
            parent.stand(made, at, way, tone, gait, n)
        seen.append(larger(made))
    page(seen, False).save(options.out / "on-the-street.webp", quality=85, method=6)
    if not options.no_clips:
        for parent in parents:
            past(parent, street, tone, told["path"], options.out / f"{parent.name}-goes-past.webp")
        steps(parents[0], options.out / "run-in-8-16-and-32.webp")


if __name__ == "__main__":
    main()
