"""Puts the sheets, the rows of steps and the clips of the flashing lamps together.

    uv run --with resvg_py python compose.py --renders DIR --cuts DIR police|runs|truck

`--renders` is where `render.sh` wrote and `--cuts` where `cut_lamps.py` did, a folder for each of `police-1.00`
and `police-1.90`. Everything is written beside this script. The turns are those of
`src/events/simulation/views/vehicle_lamps.gd`, in the game's own pixels, enlarged in hard ones.
"""

import argparse
import io
import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent.parent
PHOTOS = ROOT / "docs" / "reference"
GAME = ROOT / "art" / "illustrated" / "event-vehicles"
DRAWN = ROOT / "art" / "events"
SHOWN = ("east", "south-east", "south", "north-west")
ROAD, PAPER, INK, FAINT = (92, 92, 98), (244, 241, 234), (42, 38, 44), (112, 106, 112)


def fade(turns, parts):
    """An even fade over `turns` turns, dark on its last step, `parts` steps to a turn."""
    count = round(turns * parts)
    return tuple(1 - (step + 1) / count for step in range(count)), parts


# How brightly a lamp shines after its turn, one share for each step, and into how many steps a turn is parted.
SHORT, OFF = ((0.4, 0.15), 1), ((), 1)
FADE, COARSE, TRUCK_FADE = fade(4, 2), fade(4, 1), fade(3, 2)
BAR = "bar_3_red bar_2_white bar_4_white bar_1_blue bar_5_blue bar_3_red bar_2_red bar_4_red bar_1_white bar_5_white"


def police_rows(after=FADE):
    """The bar's row with one run, and the grille's: seconds a turn, the turns, and what a lamp gives after its own."""
    return ((0.1, BAR, after), (0.35, "grille_left grille_right", OFF))


def two_runs(turn):
    """The bar as it is in the game: a second run half a round behind the first, `turn` seconds a turn. The first has one
    color of every lamp and the second the other, so a lamp shows them by turns, and each fades until it comes on in the
    other run."""
    turns, after = BAR.split(), fade(1.5, 2)
    runs = ((turn, " ".join(turns[:5]), after), (turn, " ".join(turns[5:]), after, 2.5 * turn))
    return (*runs, (0.35, "grille_left grille_right", OFF))


def truck_rows(after=SHORT):
    """The roof's row of the truck in the game, the two between them, and the pairs in front and at the back."""
    pairs = ("m_left m_right", "front_left front_right", "rear_red rear_blue")
    return ((0.125, "3 2 4 1", after), *((0.25, pair, OFF) for pair in pairs))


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
        self.rows = [(seconds, turns.split(), *after, *(late or (0,))) for seconds, turns, after, *late in rows]
        self.body, self.lamp, self.room = body, lamp, room

    def at(self, way, seconds):
        """It heading `way` on the road, `seconds` into its turns, or with its lamps dark for None."""
        body = self.body(way)
        aside, over = self.room
        made = Image.new("RGBA", (body.width + 2 * aside, body.height + over + 4), (*ROAD, 255))
        made.alpha_composite(body, (aside, over))
        shining = []
        for long, turns, after, parts, late in self.rows if seconds is not None else ():
            turn, into = divmod(math.floor((seconds - late) * parts / long + 0.0001), parts)
            glowing = [(ago, (ago - 1) * parts + into) for ago in range(math.ceil(len(after) / parts), 0, -1)]
            glowing = [(after[since], turns[(turn - ago) % len(turns)]) for ago, since in glowing if since < len(after)]
            shining += [*(one for one in glowing if one[0] > 0), (1.0, turns[turn % len(turns)])]
        # The faintest first over all rows, as the game lays them, so no fading lamp lies over a brighter one.
        for share, name in sorted(shining, key=lambda one: one[0]):
            lit = self.lamp(way, name)
            if lit is None:
                continue
            lit = lit.copy()
            lit.putalpha(lit.getchannel("A").point(lambda a, share=share: round(a * share)))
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


def police(renders, cuts, size, rows=None):
    wheels = GAME if size == "1.00" else renders / "police-1.90-car"

    def body(way):
        whole = opened(renders / f"police-{size}" / "dark" / f"police_car_{way}_body.png")
        at = "" if size == "1.00" else "_0"
        whole.alpha_composite(opened(wheels / f"police_car_{way}_wheels{at}.png"))
        return whole

    return Vehicle(
        rows or two_runs(0.1),
        cached(body),
        cached(lambda way, lamp: opened(cuts / f"police-{size}" / f"police_car_{way}_{lamp}.png")),
    )


def drawn_truck(after=SHORT):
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
        truck_rows(after),
        cached(body),
        cached(lambda way, lamp: raster(f"fire_engine{views[way][0]}_lamp_{lamp}", views[way][1])),
    )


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
            ("red at the tip, white at an end", 0.05),
            ("blue at an end, red beside the tip", 0.35),
            ("two white ones", 0.15),
        ):
            bands.append((f"{size}, {times} times as large: {what}", cars(vehicle, seconds, times)))
    bands.append(
        ("Both as large as on the screen", beside([cars(today, 0.35, 2), cars(larger, 0.35, 2)], 1, 12, PAPER))
    )
    keep(stacked(bands), "police-car-two-runs-lamps.png")

    # The lamps of the two runs that are at full in each step: the number, and the color's first letter.
    turns = [f"{turn.split('_')[1]}{turn.split('_')[2][0]}" for turn in BAR.split()]
    names = [f"{turns[n // 2]}+{turns[5 + (n - 5) // 2 % 5]}" for n in range(10)]

    def roof(way, frame):
        high = {"east": 0.55, "north-west": 0.62}.get(way, 1.0)
        return (0, 0, frame.width, round(frame.height * high))

    ways = ("east", "south", "south-east", "north-west")
    keep(
        stacked(
            [
                (
                    "The ten steps of a round, 0.05 seconds each, in the game today, 4 times as large",
                    steps(today, ways, 0.05, 10, 4, names, roof),
                ),
                ("The same at the size to come, twice as large", steps(larger, ways, 0.05, 10, 2, names, roof)),
            ]
        ),
        "police-car-ten-steps.png",
    )

    fades = (("before: the two before it glow", SHORT), ("now: each fades until it comes on again", FADE))

    def scene(kept):
        return lambda seconds: stacked([(caption, cars(vehicle, seconds, times)) for caption, vehicle, times in kept])

    for name, size, folder, times in (
        ("today", "In the game today, 4 times as large", "1.00", 4),
        ("to-come", "At the size to come, twice as large", "1.90", 2),
    ):
        both = [(f"{size}, {what}", police(renders, cuts, folder, police_rows(after)), times) for what, after in fades]
        clip(f"police-car-fade-{name}-true-speed.webp", scene(both), 7.0, 0.05)
        clip(f"police-car-fade-{name}-quarter-speed.webp", scene(both), 2.0, 0.05, 4)
    halves = [
        (
            f"In the game today, 4 times as large: the fade in steps of {what} seconds",
            police(renders, cuts, "1.00", police_rows(after)),
            4,
        )
        for what, after in (("0.05", FADE), ("0.1", COARSE))
    ]
    clip("police-car-fade-steps.webp", scene(halves), 7.0, 0.05)


def even_clip(name, scene, long, slower=1):
    """`scene(seconds)` from 0 to `long`, a picture every 0.05 seconds (`slower` times that), and each one its own, so
    that a browser plays them all for the same time. The file is read back, and it is an error if any was merged."""
    count = round(long / 0.05)
    frames = [scene((n + 0.5) * 0.05) for n in range(count)]
    # One palette for all of them keeps the file small; no dithering, so a still pixel stays still.
    sample = Image.new("RGB", (frames[0].width, frames[0].height * len(frames[::7])))
    for n, frame in enumerate(frames[::7]):
        sample.paste(frame, (0, n * frame.height))
    palette = sample.quantize(192, dither=Image.Dither.NONE)
    frames = [frame.quantize(palette=palette, dither=Image.Dither.NONE).convert("RGB") for frame in frames]
    path = HERE / name
    frames[0].save(
        path,
        save_all=True,
        append_images=frames[1:],
        duration=50 * slower,
        loop=0,
        lossless=True,
        method=4,
        minimize_size=True,
    )
    times = []
    with Image.open(path) as written:
        for n in range(written.n_frames):
            written.seek(n)
            written.load()
            times.append(written.info["duration"])
    if times != [50 * slower] * count:
        raise SystemExit(f"{name}: {len(times)} pictures of {sorted(set(times))} ms, not {count} of {50 * slower}")
    print(f"{name}: {count} pictures of {50 * slower} ms, {sum(times) / 1000:.1f} s, {path.stat().st_size / 1024:.0f} KiB")


def police_runs(renders, cuts):
    """One run of the lamps above two at once. The clips are seven seconds long, in which the one run's colors come
    round seven times, the two runs fourteen times and the grille ten times."""
    kinds = (
        ("A, one run, each lamp comes on twice a second", police_rows()),
        ("B, two runs, each lamp four times a second", None),
    )
    sizes = {
        "today": ("In the game today, 4 times as large", "1.00", 4),
        "to-come": ("At the size to come, twice as large", "1.90", 2),
    }

    def scene(names):
        cars = [
            (f"{size}: {what}", police(renders, cuts, folder, rows), times)
            for size, folder, times in (sizes[name] for name in names)
            for what, rows in kinds
        ]
        return lambda seconds: stacked(
            [(what, beside([car.at(way, seconds) for way in SHOWN], times)) for what, car, times in cars]
        )

    for name in sizes:
        even_clip(f"police-car-one-and-two-runs-{name}.webp", scene([name]), 7.0)
    even_clip("police-car-one-and-two-runs-quarter-speed.webp", scene(["to-come"]), 7.0, 4)


def truck_sheets(renders, cuts):
    small, faded = drawn_truck(), drawn_truck(TRUCK_FADE)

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
    keep(stacked(bands), "fire-truck-lamps.png")

    ways, turns = ("south", "south-east", "north-west"), ["3", "2", "4", "1"]
    rounds = [
        (
            f"A round of four turns, 0.125 seconds each, 5 times as large: {what}",
            steps(vehicle, ways, 0.125, 4, 5, turns),
        )
        for what, vehicle in (("A, the short glow", small), ("B, the long fade", faded))
    ]
    keep(stacked(rounds), "fire-truck-turns.png")

    def scene(seconds):
        return stacked(
            [
                (
                    "The truck in the game today, 5 times as large: A, the two lamps before it glow",
                    trucks(small, seconds, 5),
                ),
                ("B, each fades until it comes on again, as on the police car", trucks(faded, seconds, 5)),
                (
                    "As large as on the screen: A, and B",
                    beside([trucks(v, seconds, 2) for v in (small, faded)], 1, 12, PAPER),
                ),
            ]
        )

    clip("fire-truck-true-speed.webp", scene, 4.0, 0.0625)
    clip("fire-truck-quarter-speed.webp", scene, 1.0, 0.0625, 4)


def main():
    parser = argparse.ArgumentParser(prog="compose.py", description=__doc__)
    parser.formatter_class = argparse.RawDescriptionHelpFormatter
    parser.add_argument("--renders", type=Path, required=True, help="where render.sh wrote")
    parser.add_argument("--cuts", type=Path, required=True, help="where cut_lamps.py wrote, a folder for each render")
    parser.add_argument("what", choices=("police", "runs", "truck"), help="whose sheets and clips to make")
    options = parser.parse_args()
    {"police": police_sheets, "runs": police_runs, "truck": truck_sheets}[options.what](options.renders, options.cuts)


if __name__ == "__main__":
    main()
