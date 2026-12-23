"""Puts the benches and who sits on them together to look at, on the game's lawn beside the game's gravel path.

    uv run python sheet.py --out DIR

It takes the installed pictures from `art/illustrated/`, lays them as the game lays a person (the bench, the coat tinted, the
trim, the head, what of the bench stands before them, and one shadow under all), and writes:

- `benches.png`: the bench of today and the new one from four sides, empty and in the three ways of sitting, at the
  game's size and three times as large;
- `benches-moving.webp`: twelve benches with a clock each, twice as large, waits as `ParkPersonClock` has them.
"""

import argparse
import json
import random
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[3]
ART = ROOT / "art/illustrated"
HERE, OLD, DARK = ART / "park-benches", ART / "park-people", ART / "long-shadows"
NEW = json.loads((HERE / "places.json").read_text(encoding="utf-8"))
WAS = json.loads((OLD / "places.json").read_text(encoding="utf-8"))
COATS = ("6b7a8c", "7d6a5b", "59636e", "8a7d6b", "6e5f6b", "4f5b52", "94806a", "5c6a76")
WAYS = ("south", "east", "north", "west")
WHO = ("brown", "gray", "long", "curls")
POSES = ("rests", "leans", "crosses")
SHADE = 0.28  # as strong as `GroundShadow` draws a long shadow, near enough for a sheet


def opened(path):
    return Image.open(path).convert("RGBA")


def lawn(size, seed=4):
    chance, ground = random.Random(seed), Image.new("RGBA", size)
    layers = ART / "svg-transfer/tiles/layers"
    for y in range(0, size[1], 32):
        for x in range(0, size[0], 32):
            ground.paste(opened(layers / "grass_base.png"), (x, y))
            roll = chance.randrange(8)
            if roll < 3:
                ground.alpha_composite(opened(layers / f"grass_feature_{'abc'[roll]}.png"), (x, y))
    return ground


def tinted(picture, color):
    coat = Image.new("RGBA", picture.size, f"#{color}")
    coat.putalpha(255)
    return ImageChops.multiply(picture, coat)


def lay(onto, picture, at, ground):
    onto.alpha_composite(picture, (at[0] - ground[0], at[1] - ground[1]))


def dark(onto, name, at, ground):
    picture = opened(DARK / f"{name}.png")
    black = Image.new("RGBA", picture.size)
    black.putalpha(picture.getchannel("A").point(lambda a: round(a * SHADE)))
    lay(onto, black, at, ground)


def seated(onto, at, way, who, coat, pose, look="open", up=False):
    """A bench at `at`, and `who` on it if anybody is."""
    bench, sitter = NEW["pictures"]["bench"]["ground"], NEW["pictures"]["sitter"]["ground"]
    lay(onto, opened(HERE / f"bench_{way}.png"), at, bench)
    if who is None:
        return
    front = way == "south"
    folder, ground = (OLD, WAS["pictures"]["sitter"]["ground"]) if front else (HERE, sitter)
    head = (WAS if front else NEW)["heads"][f"sitter_{way}_{pose}"]
    lay(onto, tinted(opened(folder / f"sitter_{way}_{pose}{'_in' if up else ''}_coat.png"), coat), at, ground)
    lay(onto, opened(folder / f"sitter_{way}_{pose}_trim_{who}.png"), at, ground)
    if way == "north" and look == "shut":
        look = "open"
    middle = (at[0] + head[0], at[1] + head[1] - up)
    lay(onto, opened((HERE if way == "north" else OLD) / f"head_{way}_{who}_{look}.png"), middle, (8, 7))
    if not front:
        lay(onto, opened(HERE / f"bench_{way}_before.png"), at, bench)


def shadow_of(onto, at, way, pose):
    resting = pose and ("leans" if pose.startswith("to_lean") else "rests" if pose.startswith("to_") else pose)
    dark(onto, f"bench_{way}{f'_{resting}' if resting else ''}", at, NEW["shadows"]["bench"]["ground"])


def larger(picture, times):
    return picture.resize((picture.width * times, picture.height * times), Image.Resampling.NEAREST)


def still():
    wide, high, left = 76, 62, 76
    ground = lawn((left + 5 * wide, 4 * high))
    bench = WAS["pictures"]["bench"]["ground"]
    at = (left // 2 + 4, 40)
    dark(ground, "park_bench_rests", at, WAS["shadows"]["bench"]["ground"])
    lay(ground, opened(OLD / "park_bench.png"), at, bench)
    lay(ground, tinted(opened(OLD / "sitter_south_rests_coat.png"), COATS[0]), at, WAS["pictures"]["sitter"]["ground"])
    lay(ground, opened(OLD / "sitter_south_rests_trim_brown.png"), at, WAS["pictures"]["sitter"]["ground"])
    lay(ground, opened(OLD / "head_south_brown_open.png"), (at[0], at[1] - 23), (8, 7))
    for row, way in enumerate(WAYS):
        for column, pose in enumerate((None, *POSES, "rests")):
            at = (left + column * wide + 38, row * high + 38)
            shadow_of(ground, at, way, pose)
            who = None if pose is None else WHO[(row + column) % 4]
            seated(ground, at, way, who, COATS[(row * 3 + column) % 8], pose, "left" if column == 4 else "open")
    times, bar = 3, 18
    sheet = Image.new("RGBA", (ground.width * times, ground.height * (times + 1) + 2 * bar), "#ffffff")
    pen, font = ImageDraw.Draw(sheet), ImageFont.load_default(12)
    pen.text((4, 2), "the game's size. Top left: today's bench. Rows: facing south, east, north, west", "#000000", font)
    sheet.paste(ground, (0, bar))
    pen.text((4, ground.height + bar + 2), "three times as large: empty, rests, leans, legs crossed, looks aside", "#000000", font)
    sheet.paste(larger(ground, times), (0, ground.height + 2 * bar))
    return sheet.convert("RGB")


def clock(seed, seconds, rate):
    """What somebody shows at every picture of the clip: the pose, the look and whether the chest is up."""
    chance = random.Random(seed)
    poses, looks, count = [], [], round(seconds * rate)
    now, resting = "rests", chance.uniform(1.0, 5.0)
    while len(poses) < count + rate:
        poses += [now] * round(resting * rate)
        to = chance.choice(("leans", "crosses")) if now == "rests" else "rests"
        way = [f"to_{'lean' if 'leans' in (now, to) else 'cross'}_{n}" for n in (1, 2, 3)]
        poses += [p for p in (way if now == "rests" else way[::-1]) for _ in range(max(1, round(0.15 * rate)))]
        now, resting = to, chance.uniform(5.0, 10.0)
    while len(looks) < count + rate:
        looks += ["open"] * round(chance.uniform(2.5, 4.5) * rate) + ["shut"] * max(1, round(0.17 * rate))
        looks += ["open"] * round(chance.uniform(0.6, 2.5) * rate)
        looks += [chance.choice(("left", "right"))] * round(chance.uniform(1.2, 2.8) * rate)
    breath, begun = chance.uniform(3.0, 4.4), chance.uniform(0.0, 3.0)
    ups = [((n / rate + begun) % breath) / breath < 0.45 for n in range(count)]
    return [(p, k, up and not p.startswith("to_")) for p, k, up in zip(poses, looks, ups, strict=False)]


def moving(seconds=12, rate=8):
    ground = lawn((330, 212), 9)
    path = ART / "ground"
    for y in range(0, ground.height, 32):  # the game's gravel, running up the middle
        piece = opened(path / "path_up.png")
        ground.alpha_composite(piece.crop((0, 0, piece.width, min(piece.height, ground.height - y))), (165 - piece.width // 2, y))
    places = [("east", 118, 56), ("east", 118, 116), ("east", 118, 176), ("west", 212, 56), ("west", 212, 116), ("west", 212, 176)]
    places += [("south", 44, 50), ("south", 44, 112), ("north", 44, 180), ("south", 286, 50), ("north", 286, 112), ("north", 286, 180)]
    clocks = [clock(n + 1, seconds, rate) for n in range(len(places))]
    frames = []
    for n in range(seconds * rate):
        frame = ground.copy()
        for (way, x, y), told in zip(places, clocks, strict=True):
            shadow_of(frame, (x, y), way, told[n][0])
        for number, ((way, x, y), told) in enumerate(zip(places, clocks, strict=True)):
            pose, look, up = told[n]
            seated(frame, (x, y), way, WHO[number % 4], COATS[number % 8], pose, look, up)
        frames.append(larger(frame, 2).convert("RGB"))
    return frames


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder the sheet and the clip go to")
    out = parser.parse_args().out
    out.mkdir(parents=True, exist_ok=True)
    still().save(out / "benches.png", optimize=True)
    first, *rest = moving()
    first.save(out / "benches-moving.webp", save_all=True, append_images=rest, duration=125, loop=0, quality=80, method=6)


if __name__ == "__main__":
    sys.exit(main())
