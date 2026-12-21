"""Shows the two tries of `north.py` going up the screen beside K of `planted.py`, measures them, and lays them into a street.

    uv run python tries.py --renders DIR --feet FILE --tries DIR --street FILE --out DIR

Run from the repository root. `--renders` and `--feet` are those of `planted.py`. `--tries` holds what `north.py` and
`feet.py --walk` wrote: `M/`, `N/`, `M-stroller/`, `feet-M.json` and `feet-N.json`. `--street` is `street.png` of
`docs/evidence/azure-lynx-all-the-fronts-2026-12-19/`. It writes `planted-walk-north-m-n.webp`, `figures-in-the-street.png`
and `measured-m-n.json`.
"""

import argparse
import functools
import json
import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import planted  # noqa: E402
from planted import compose, pictures  # noqa: E402

TICKS = 132
LANE, CLOSE = ((44, 150), (22, 143)), ((24, 104), (12, 120))  # the ground each lane shows, and where in it she starts
CLOSER = 3
WORDS = {"K": "today's 25 degrees", "M": "seen from 40 degrees", "N": "25, a long stride"}


class Look:
    """One set of pictures going north: her, her stroller and where it stands before her."""

    def __init__(self, renders, stroller=None):
        self.renders, self.strollers = renders, stroller
        self.report = json.loads((renders / "report.json").read_text())
        self.place = planted.PLACES["stroller's place"]["north"]
        if stroller:
            self.place = json.loads((stroller / "report.json").read_text())["offsets"]["back"]

    @functools.cache  # noqa: B019
    def her(self, picture):
        """The picture and the pixel of it that stands on the ground."""
        size, anchor = self.report["her canvas"]["back"]
        return pictures.reduced(self.renders / f"mother_walk_back_{picture}@{pictures.SCALE}x.png", size), tuple(anchor)

    @functools.cache  # noqa: B019
    def stroller(self):
        if not self.strollers:
            made = planted.stroller("north", 0)
            return made, (made.width / 2, made.height - planted.BELOW["stroller"])
        size, anchor = json.loads((self.strollers / "report.json").read_text())["stroller canvas"]["back"]
        return pictures.reduced(self.strollers / f"stroller_back_0@{pictures.SCALE}x.png", size), tuple(anchor)

    def draw(self, scene, foot, picture):
        there = (foot[0] + self.place[0], foot[1] + self.place[1])
        compose.oval(scene, foot, compose.HER_SHADOW)
        compose.oval(scene, there, compose.STROLLER_SHADOW)
        for (made, anchor), at in ((self.stroller(), there), (self.her(picture), foot)):
            compose.stand(scene, made, at, anchor, False)


def rows_of(feet):
    k = next(row for row in planted.rows_of(feet["K"]) if row.letter == "K")
    rate = compose.WALK_SPEED / math.hypot(*feet["K"]["views"]["side"]["cycle"])
    cycles = {letter: math.hypot(*feet[letter]["views"]["back"]["cycle"]) for letter in "MN"}
    return [k] + [planted.Row(letter, "north", rate * cycle, 32, cycle, True) for letter, cycle in cycles.items()]


def clip(path, looks, rows):
    margin, line, font = 10, 20, ImageFont.load_default(14)
    pieces = [(row, LANE, 1) for row in rows] + [(row, CLOSE, CLOSER) for row in rows]
    top, x, spots = margin + 4 * line, margin, []
    for row, piece, times in pieces:
        spots.append((row, piece, times, (x, top)))
        x += max(150, piece[0][0] * compose.ZOOM * times) + 4
    page = Image.new("RGB", (x + margin - 4, top + CLOSE[0][1] * compose.ZOOM * CLOSER + margin), compose.PAPER)
    pen = ImageDraw.Draw(page)
    for row, _piece, _times, (left, _top) in spots:
        for n, words in enumerate([f"{row.letter}: {row.words()[0][3:]}", WORDS[row.letter], *row.words()[1:]]):
            pen.text((left, margin + n * line), words, font=font, fill=compose.INK)
    frames = []
    for tick in range(TICKS):
        frame = page.copy()
        for row, (size, start), times, corner in spots:
            scene = compose.three_tones(size).copy()
            _ground, drawn, picture = row.at(tick)
            looks[row.letter].draw(scene, (start[0], start[1] - drawn), picture)
            shown = scene.resize((scene.width * times, scene.height * times), compose.HARD)
            frame.paste(shown.convert("RGB"), corner)
        frames.append(frame)
    compose.save_clip(path, frames, [planted.SHOWN[n % 3] for n in range(TICKS)])


def street(path, looks, whole):
    """A pedestrian of the crowd, today's figure, M and N before a house, one of the crowd's cars on the road."""
    scene = Image.open(whole).convert("RGBA").crop((980, 440, 1300, 850))
    spots = {"a pedestrian": 21, "today": 60, "M": 99, "N": 138}  # in the game's pixels, as is the row they stand on
    row = 130
    walker = [Image.open(compose.PEDESTRIANS / f"walker_back_{part}_by_hand_0.png").convert("RGBA") for part in ("body", "trim")]
    made = compose.tinted(walker[0], "6b7a8c")
    made.alpha_composite(walker[1])
    compose.oval(scene, (spots["a pedestrian"], row), (7.0, 2.8))
    compose.stand(scene, made, (spots["a pedestrian"], row), (13, 35), False)
    for name, letter in (("today", "K"), ("M", "M"), ("N", "N")):
        looks[letter].draw(scene, (spots[name], row), 0)
    parts = [Image.open(compose.ART / f"crowd/car_side_{part}.png").convert("RGBA") for part in ("body", "trim", "wheels")]
    car = compose.tinted(parts[0], "7c8f6a")
    for part in parts[1:]:
        car.alpha_composite(part)
    for end in (-1.0, 1.0):
        compose.oval(scene, (80 + 22.0 * end, 186), (22.0, 6.0))
    compose.stand(scene, car, (80, 190), (car.width / 2, car.height), False)
    margin, head = 12, 24
    large = scene.resize((scene.width * 3, scene.height * 3), compose.HARD)
    page = Image.new("RGB", (large.width + 2 * margin, 2 * head + scene.height + large.height + 2 * margin), compose.PAPER)
    pen = ImageDraw.Draw(page)
    for picture, top, times, words in ((scene, head, 1, "At the size on screen"), (large, 2 * head + margin + scene.height, 3, "Three times as large. The pedestrian and M are seen from 40 degrees, today's figure and N from 25.")):
        page.paste(picture.convert("RGB"), (margin, top))
        pen.text((margin, top - 20), words, font=ImageFont.load_default(15), fill=compose.INK)
        for name, x in spots.items():
            at = (margin + x * 2 * times, top + (row + 9) * 2 * times)
            pen.text(at, name, font=ImageFont.load_default(11 * times), fill="#ffffff", stroke_width=times, stroke_fill=compose.INK, anchor="mt")
    page.save(path, optimize=True)


def main():
    parser = argparse.ArgumentParser(prog="tries.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--renders", type=Path, required=True, help="the 32 pictures of her walk, as rendered")
    parser.add_argument("--feet", type=Path, required=True, help="what feet.py wrote for them")
    parser.add_argument("--tries", type=Path, required=True, help="the folder of M's and N's renders and feet")
    parser.add_argument("--street", type=Path, required=True, help="the street to lay them into")
    parser.add_argument("--out", type=Path, required=True, help="the folder the clip, the still and the numbers go to")
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    files = {"K": options.feet, "M": options.tries / "feet-M.json", "N": options.tries / "feet-N.json"}
    feet = {letter: json.loads(path.read_text()) for letter, path in files.items()}
    looks = {"K": Look(options.renders), "M": Look(options.tries / "M", options.tries / "M-stroller"), "N": Look(options.tries / "N")}
    rows = rows_of(feet)
    found = [planted.measured(row, feet[row.letter], 180) for row in rows]
    for each in found:
        print({key: value for key, value in each.items() if key != "a standing"})
    (options.out / "measured-m-n.json").write_text(json.dumps(found, indent=1) + "\n")
    street(options.out / "figures-in-the-street.png", looks, options.street)
    clip(options.out / "planted-walk-north-m-n.webp", looks, rows)


if __name__ == "__main__":
    main()
