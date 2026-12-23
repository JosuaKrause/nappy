"""Puts the sheets, the rows of steps and the clips of the flashing lamps together.

    uv run --with resvg_py python compose.py --renders DIR --cuts DIR police|truck

`--renders` is where `render.sh` wrote and `--cuts` where `cut_lamps.py` did, a folder for each of `police-1.00`,
`police-1.90`, `truck-2` and `truck-4`. Everything is written beside this script. The turns are those of
`src/events/simulation/views/vehicle_lamps.gd`, in the game's own pixels, enlarged in hard ones.
"""

import argparse
import io
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent.parent
PHOTOS = ROOT / "docs" / "reference"
GAME = ROOT / "art" / "illustrated" / "event-vehicles"
DRAWN = ROOT / "art" / "events"
SHOWN = ("east", "south-east", "south", "north-west")
ROAD, PAPER, INK, FAINT = (92, 92, 98), (244, 241, 234), (42, 38, 44), (112, 106, 112)
GLOW = (1.0, 0.4, 0.15)
POLICE_ROWS = (
    (
        0.1,
        "bar_3_red bar_2_white bar_4_white bar_1_blue bar_5_blue bar_3_red bar_2_red bar_4_red bar_1_white bar_5_white",
    ),
    (0.35, "grille_left grille_right"),
)
PAIRS = ((0.25, "m_left m_right"), (0.25, "front_left front_right"), (0.25, "rear_red rear_blue"))
TWO, FOUR = ((0.125, "3 2 4 1"), *PAIRS), ((0.1, "5 7 4 2 6 8 3 1"), *PAIRS)
# The lamps in the photographs: the file, and the box around them in its pixels.
POLICE_PHOTOS = (
    ("police-car-side-01", (490, 292, 670, 350)),
    ("police-car-side-back-01", (400, 145, 710, 215)),
    ("police-car-side-front-01", (560, 125, 840, 200)),
    ("police-car-lights-flashing-01", (165, 275, 325, 320)),
)
TRUCK_PHOTOS = (
    ("fire-trucks-from-above-02", (140, 185, 285, 295)),
    ("fire-trucks-from-above-02", (595, 385, 780, 515)),
)


class Vehicle:
    """A vehicle whose pictures `body` and `lamp` look up, and which lamps of `rows` shine on it at a moment."""

    def __init__(self, rows, body, lamp, room=(4, 4)):
        self.rows = [(seconds, turns.split()) for seconds, turns in rows]
        self.body, self.lamp, self.room = body, lamp, room

    def at(self, way, seconds):
        """It heading `way` on the road, `seconds` into its turns, or with its lamps dark for None."""
        body = self.body(way)
        aside, over = self.room
        made = Image.new("RGBA", (body.width + 2 * aside, body.height + over + 4), (*ROAD, 255))
        made.alpha_composite(body, (aside, over))
        for long, turns in self.rows if seconds is not None else ():
            turn = int(seconds / long + 0.0001)
            for ago in reversed(range(min(len(GLOW), len(turns) - 1))):
                lit = self.lamp(way, turns[(turn - ago) % len(turns)])
                if lit is None:
                    continue
                lit = lit.copy()
                lit.putalpha(lit.getchannel("A").point(lambda a, share=GLOW[ago]: round(a * share)))
                made.alpha_composite(lit, (aside - (lit.width - body.width) // 2, over - (lit.height - body.height)))
        return made


def opened(path):
    return Image.open(path).convert("RGBA") if path.exists() else None


def cached(find):
    kept = {}

    def found(*asked):
        if asked not in kept:
            kept[asked] = find(*asked)
        return kept[asked]

    return found


def police(renders, cuts, size):
    wheels = GAME if size == "1.00" else renders / "police-1.90-car"

    def body(way):
        whole = opened(renders / f"police-{size}" / "dark" / f"police_car_{way}_body.png")
        at = "" if size == "1.00" else "_0"
        whole.alpha_composite(opened(wheels / f"police_car_{way}_wheels{at}.png"))
        return whole

    return Vehicle(
        POLICE_ROWS,
        cached(body),
        cached(lambda way, lamp: opened(cuts / f"police-{size}" / f"police_car_{way}_{lamp}.png")),
    )


def drawn_truck():
    """The truck in the game, whose side is drawn heading west and whose other ways are mirrored."""
    import resvg_py

    views = {
        "east": ("", True),
        "south-east": ("_front_diagonal", False),
        "south": ("_front", False),
        "north-west": ("_back_diagonal", True),
        "north": ("_back", False),
    }

    def raster(name, mirrored):
        path = DRAWN / f"{name}.svg"
        if not path.exists():
            return None
        made = Image.open(io.BytesIO(bytes(resvg_py.svg_to_bytes(svg_string=path.read_text("utf-8"))))).convert("RGBA")
        return made.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if mirrored else made

    def body(way):
        view, mirrored = views[way]
        whole = raster(f"fire_engine{view}", mirrored)
        whole.alpha_composite(raster(f"fire_engine{view}_wheels", mirrored))
        return whole

    return Vehicle(
        TWO, cached(body), cached(lambda way, lamp: raster(f"fire_engine{views[way][0]}_lamp_{lamp}", views[way][1]))
    )


def larger_truck(renders, cuts, side):
    def body(way):
        whole = opened(renders / f"truck-{side}" / "dark" / f"fire_truck_{way}_body.png")
        whole.alpha_composite(opened(renders / f"truck-{side}" / "dark" / f"fire_truck_{way}_wheels.png"))
        return whole

    lamp = cached(lambda way, lamp: opened(cuts / f"truck-{side}" / f"fire_truck_{way}_{lamp}.png"))
    return Vehicle(TWO if side == 2 else FOUR, cached(body), lamp)


def beside(pictures, times, gap=0, ground=ROAD):
    """Pictures in a row, their feet on one line, `times` as large."""
    high = max(picture.height for picture in pictures)
    strip = Image.new("RGB", (sum(p.width for p in pictures) + gap * (len(pictures) - 1), high), ground)
    left = 0
    for picture in pictures:
        strip.paste(picture.convert("RGB"), (left, high - picture.height))
        left += picture.width + gap
    return strip.resize((strip.width * times, strip.height * times), Image.Resampling.NEAREST)


def stacked(bands, wide=0):
    """Bands under one another on paper, each a caption and a picture."""
    font = ImageFont.load_default(17)
    wide = max(wide, *(picture.width + 24 for _, picture in bands))
    made = Image.new("RGB", (wide, 12 + sum(picture.height + 34 for _, picture in bands)), PAPER)
    draw, top = ImageDraw.Draw(made), 8
    for caption, picture in bands:
        draw.text((12, top), caption, font=font, fill=INK)
        made.paste(picture, (12, top + 24))
        top += picture.height + 34
    return made


def photographs(names, high):
    cuts = [Image.open(PHOTOS / f"{name}.jpg").convert("RGB").crop(box) for name, box in names]
    cuts = [cut.resize((round(cut.width * high / cut.height), high), Image.Resampling.LANCZOS) for cut in cuts]
    return beside(cuts, 1, 8, PAPER)


def keep(picture, name):
    picture.quantize(256, dither=Image.Dither.NONE).save(HERE / name, optimize=True)


def steps(vehicle, ways, seconds, count, times, names, crop=None):
    """The steps of a round one after the other, a row for each way, with their number and the lamp that comes on."""
    font, rows = ImageFont.load_default(15), []
    for way in ways:
        frames = [vehicle.at(way, None), *(vehicle.at(way, (n + 0.5) * seconds) for n in range(count))]
        if crop:
            frames = [frame.crop(crop(way, frame)) for frame in frames]
        rows.append(beside(frames, times, 1, PAPER))
    wide, high = max(row.width for row in rows), sum(row.height + 28 for row in rows)
    made, top = Image.new("RGB", (wide, high), PAPER), 0
    draw = ImageDraw.Draw(made)
    for row in rows:
        made.paste(row, (0, top))
        step = (row.width + times) / (count + 1)
        for n, name in enumerate(["dark", *names]):
            text = name if n == 0 else f"{n}: {name}"
            draw.text((n * step + 4, top + row.height + 4), text, font=font, fill=INK)
        top += row.height + 28
    return made


def clip(name, scene, long, ticks, slower=1):
    """`scene(seconds)` from 0 to `long`, asked every `ticks` seconds; a picture stays until the next that differs."""
    frames, times = [], []
    for n in range(round(long / ticks)):
        made = scene((n + 0.5) * ticks)
        if frames and made.tobytes() == frames[-1].tobytes():
            times[-1] += ticks * 1000 * slower
        else:
            frames.append(made)
            times.append(ticks * 1000 * slower)
    path = HERE / name
    frames[0].save(
        path,
        save_all=True,
        append_images=frames[1:],
        duration=[round(t) for t in times],
        loop=0,
        lossless=True,
        method=4,
    )
    print(f"{name}: {len(frames)} pictures, {sum(times) / 1000:.1f} s, {path.stat().st_size / 1024:.0f} KiB")


def police_sheets(renders, cuts):
    today, larger = police(renders, cuts, "1.00"), police(renders, cuts, "1.90")
    photos = photographs(POLICE_PHOTOS, 110)

    def cars(vehicle, seconds, times):
        return beside([vehicle.at(way, seconds) for way in SHOWN], times)

    bands = [("The lamps in the photographs", photos)]
    for size, vehicle, times in (("The size in the game today", today, 6), ("The size to come", larger, 3)):
        for what, seconds in (
            ("dark", None),
            ("red at the tip", 0.05),
            ("blue at an end", 0.35),
            ("red beside the tip", 0.65),
        ):
            bands.append((f"{size}, {times} times as large: {what}", cars(vehicle, seconds, times)))
    bands.append(
        ("Both as large as on the screen", beside([cars(today, 0.35, 2), cars(larger, 0.35, 2)], 1, 12, PAPER))
    )
    keep(stacked(bands), "police-car-lights.png")

    names = [turn.removeprefix("bar_").replace("_", " ") for turn in POLICE_ROWS[0][1].split()]

    def roof(way, frame):
        high = {"east": 0.55, "north-west": 0.62}.get(way, 1.0)
        return (0, 0, frame.width, round(frame.height * high))

    ways = ("east", "south", "south-east", "north-west")
    keep(
        stacked(
            [
                (
                    "The ten steps of two rounds, 0.1 seconds each, in the game today, 4 times as large",
                    steps(today, ways, 0.1, 10, 4, names, roof),
                ),
                ("The same at the size to come, twice as large", steps(larger, ways, 0.1, 10, 2, names, roof)),
            ]
        ),
        "police-car-ten-steps.png",
    )

    def scene(seconds):
        small = beside([cars(today, seconds, 2), cars(larger, seconds, 2)], 1, 12, PAPER)
        return stacked(
            [
                ("As large as on the screen: in the game today, and at the size to come", small),
                ("In the game today, 5 times as large", cars(today, seconds, 5)),
            ]
        )

    clip("police-car-true-speed.webp", scene, 7.0, 0.05)
    clip("police-car-quarter-speed.webp", scene, 2.0, 0.05, 4)


def truck_sheets(renders, cuts):
    small, two, four = drawn_truck(), larger_truck(renders, cuts, 2), larger_truck(renders, cuts, 4)

    def trucks(vehicle, seconds, times):
        return beside([vehicle.at(way, seconds) for way in SHOWN], times)

    bands = [
        (
            "The lamps in the photographs: red ones on the left truck, the same places on the right one",
            photographs(TRUCK_PHOTOS, 200),
        )
    ]
    for what, seconds in (
        ("dark", None),
        ("a white one, and red at the back", 0.05),
        ("a red one, and blue at the back", 0.3),
    ):
        bands.append((f"The truck in the game today, 6 times as large: {what}", trucks(small, seconds, 6)))
    for name, vehicle in (("two lamps on each side", two), ("four lamps on each side", four)):
        for what, seconds in (
            ("dark", None),
            ("a white one, and red at the back", 0.05),
            ("a red one, and blue at the back", 0.45),
        ):
            bands.append(
                (
                    f"The larger truck, {name}, twice as large, which is its size on the screen: {what}",
                    trucks(vehicle, seconds, 2),
                )
            )
    keep(stacked(bands), "fire-truck-lights.png")

    ways = ("south", "south-east", "north-west")
    rounds = [
        (
            "The truck in the game today, 5 times as large: a round of four steps, 0.125 seconds each",
            steps(small, ways, 0.125, 4, 5, TWO[0][1].split()),
        )
    ]
    # Around the cab's roof.
    boxes = {"south": (0, 0.3, 1, 1), "south-east": (0.45, 0.3, 1, 1), "north-west": (0, 0, 0.6, 0.6)}

    def cab(way, frame):
        return tuple(round(share * (frame.width, frame.height)[n % 2]) for n, share in enumerate(boxes[way]))

    for name, vehicle, row in (("two", two, TWO[0]), ("four", four, FOUR[0])):
        turns = row[1].split()
        rounds.append(
            (
                f"The larger truck with {name} on each side, twice as large: {len(turns)} steps, {row[0]} seconds each",
                steps(vehicle, ways, row[0], len(turns), 2, turns, cab),
            )
        )
    keep(stacked(rounds), "fire-truck-steps.png")

    def scene(seconds):
        return stacked(
            [
                ("The truck in the game today, 4 times as large", trucks(small, seconds, 4)),
                ("The larger truck as large as on the screen: A, two lamps on each side", trucks(two, seconds, 2)),
                ("B, four lamps on each side", trucks(four, seconds, 2)),
            ]
        )

    clip("fire-truck-true-speed.webp", scene, 4.0, 0.025)
    clip("fire-truck-quarter-speed.webp", scene, 1.0, 0.025, 4)


def main():
    parser = argparse.ArgumentParser(prog="compose.py", description=__doc__)
    parser.formatter_class = argparse.RawDescriptionHelpFormatter
    parser.add_argument("--renders", type=Path, required=True, help="where render.sh wrote")
    parser.add_argument("--cuts", type=Path, required=True, help="where cut_lamps.py wrote, a folder for each render")
    parser.add_argument("what", choices=("police", "truck"), help="whose sheets and clips to make")
    options = parser.parse_args()
    {"police": police_sheets, "truck": truck_sheets}[options.what](options.renders, options.cuts)


if __name__ == "__main__":
    main()
