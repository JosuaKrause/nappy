"""Makes and measures the clips of the larger fire truck's lamps with the slow fade: A with one run, B with two.

    uv run --with pillow python runs.py [--out DIR]

In A the row of the roof runs once; in B it runs twice at once, the second run half a round behind the first. In both,
every lamp fades until it is dark just before it comes on again, and each pair goes by turns in the same way. It needs
no render: the truck is its committed picture, the shining lamps are those of `models/` beside this script, and how a
lamp is laid over a vehicle and how a clip is written are `compose.py` of the flashing lamps. It stops with an error if
a lamp does not flash as said, or a clip's pictures do not all last as long.
"""

import argparse
import importlib.util
import struct
from pathlib import Path

from PIL import Image, ImageChops

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent.parent
FOUND = importlib.util.spec_from_file_location(
    "compose", HERE.parent / "lilac-lemur-flashing-lights-2026-12-22" / "compose.py"
)
assert FOUND and FOUND.loader
compose = importlib.util.module_from_spec(FOUND)
FOUND.loader.exec_module(compose)

TRUCK = HERE.parent / "brisk-toad-a-larger-fire-truck-2026-12-21" / "models" / "1.00" / "fire_truck"
LAMPS = HERE / "models" / "1.00" / "fire_truck"

# The roof's lamps in the player's order, numbered from left to right as one looks at the truck's front.
ORDER = "5 7 4 2 6 8 3 1"
PAIRS = ("m_left m_right", "front_left front_right", "rear_red rear_blue")
# Seconds a lamp of the row is on, and one of a pair.
TURN, PAIR = 0.1, 0.3
STEP = 0.05  # seconds of a step of a fade, and of a picture of a clip
LONG = 2.4  # seconds in which the rows and the pairs all come round
# The part of each picture the close clips show: from the left, from the top, how wide and how high.
CLOSE = {"south-east": (76, 58, 98, 88), "south": (0, 96, 74, 84), "north-west": (102, 80, 80, 88)}
# The day's light at dusk, as `City.set_daylight()` makes it: between `Palette.LIGHT_MIDDAY` and `LIGHT_DUSK` with 0.12
# of the day left, times the first act's cast. The game draws a shining lamp unshaded, so its color is left as it is.
LEFT = 0.12
DUSK_LIGHT, FIRST_ACT = (0.52, 0.54, 0.74), (1.02, 0.99, 0.93)
DUSK = tuple((1.0 - (1.0 - dusk) * (1.0 - LEFT)) * act for dusk, act in zip(DUSK_LIGHT, FIRST_ACT, strict=True))
# The play zoom and the screen, for the share of it that the lamps cover.
ZOOM, SCREEN = 2, (1280, 720)

# Each row is the seconds of a turn, the turns, what a lamp gives after its own, and how much later its run starts. A
# fade's last step is dark. A lamp of a pair fades over the other's turn, in A and B alike.
PAIR_ROWS = tuple((PAIR, pair, compose.fade(1, round(PAIR / STEP))) for pair in PAIRS)
ROUND = len(ORDER.split())  # turns in a round of the row
# A: one run, a lamp fades over all the other turns of the round.
ONE_RUN = ((TURN, ORDER, compose.fade(ROUND - 1, round(TURN / STEP))), *PAIR_ROWS)
# B: two runs half a round apart, a lamp fades over the turns until the other run lights it.
HALF_FADE = compose.fade(ROUND // 2 - 1, round(TURN / STEP))
TWO_RUNS = ((TURN, ORDER, HALF_FADE), (TURN, ORDER, HALF_FADE, ROUND // 2 * TURN), *PAIR_ROWS)
KINDS = (("A, one run", ONE_RUN, 1), ("B, two runs half a round apart", TWO_RUNS, 2))


def truck(rows, light=None):
    """The truck flashing `rows`, its body as it is or in `light`."""

    def body(way):
        made = compose.opened(TRUCK / f"fire_truck_{way}.png")
        return made if light is None else lit_by(made, light)

    def lamp(way, name):
        return compose.opened(LAMPS / f"fire_truck_{way}_{name}.png")

    return compose.Vehicle(rows, compose.cached(body), compose.cached(lamp))


def lit_by(picture, light):
    """`picture` in a day's light: each color times the light's, its alpha as it is."""
    bands = picture.split()
    pairs = zip(bands[:3], light, strict=True)
    colors = [band.point(lambda v, share=share: round(min(255.0, v * share))) for band, share in pairs]
    return Image.merge(picture.mode, (*colors, *bands[3:]))


def her():
    """Her, on a piece of the road."""
    made = Image.open(ROOT / "art" / "illustrated" / "mother" / "run_south_0.png").convert("RGBA")
    made = made.crop(made.getbbox())
    stands = Image.new("RGBA", (made.width + 12, made.height + 6), (*compose.ROAD, 255))
    stands.alpha_composite(made, (8, 0))
    return stands


def whole(vehicle, seconds, beside_it):
    """Her and the truck's three ways, as large as on the screen."""
    return compose.beside([beside_it, *(vehicle.at(way, seconds) for way in CLOSE)], ZOOM, ground=compose.ROAD)


def close(vehicle, seconds):
    """The lamps of the three ways, twice as large as on the screen."""
    parts = []
    for way, (left, top, wide, high) in CLOSE.items():
        parts.append(vehicle.at(way, seconds).crop((left, top, left + wide, top + high)))
    return compose.beside(parts, 2 * ZOOM, ground=compose.ROAD)


def levels(rows, seconds):
    """How brightly each lamp of `rows` shines at `seconds`, asked of the composer that draws the clips: a vehicle one
    pixel high whose every lamp is a white pixel of its own on black."""
    names = sorted({name for row in rows for name in row[1].split()})

    def pixel(_way, name):
        made = Image.new("RGBA", (len(names), 1), (0, 0, 0, 0))
        made.putpixel((names.index(name), 0), (255, 255, 255, 255))
        return made

    road, compose.ROAD = compose.ROAD, (0, 0, 0)
    seen = compose.Vehicle(rows, lambda _way: Image.new("RGBA", (len(names), 1)), pixel).at("", seconds)
    compose.ROAD = road
    return {name: round(seen.getpixel((4 + x, 4))[0] / 255, 2) for x, name in enumerate(names)}


def measure_flashing(said, rows, runs):
    """Checks that every lamp of `rows` is full for its turn, fades evenly and is dark for one step before it is lit
    again, all through `LONG` and round its end; the row has `runs` runs."""
    print(said)
    steps = [levels(rows, (n + 0.5) * STEP) for n in range(round(LONG / STEP))]
    for name in steps[0]:
        shares = [step[name] for step in steps]
        turn, period = (TURN, TURN * ROUND / runs) if name.isdigit() else (PAIR, PAIR * 2)
        full, after = round(turn / STEP), round((period - turn) / STEP)
        one = [1.0] * full + [round(1.0 - (step + 1) / after, 2) for step in range(after)]
        start = next(n for n, share in enumerate(shares) if share == 1.0 and shares[n - 1] != 1.0)
        went = shares[start:] + shares[:start]
        if any(abs(a - b) > 0.011 for a, b in zip(went, one * round(LONG / period), strict=True)):
            raise SystemExit(f"lamp {name}: {went[: len(one)]}, not {one}")
        print(f"lamp {name}: {1 / period:.2f} times a second, full {turn} s, dark {STEP} s before it is on again")
    together = {tuple(sorted(name for name in step if name.isdigit() and step[name] == 1.0)) for step in steps}
    print("lamps of the row full together:", ", ".join("+".join(pair) for pair in sorted(together)))


def measure_area():
    """The most of the screen that all the lamps of the truck cover together, over its eight ways."""
    names = {name for row in ONE_RUN for name in row[1].split()}
    most = 0
    for way in ("east", "south-east", "south", "south-west", "west", "north-west", "north", "north-east"):
        covered = None
        for path in (LAMPS / f"fire_truck_{way}_{name}.png" for name in sorted(names)):
            if path.exists():
                alpha = compose.opened(path).getchannel("A").point(lambda a: 255 if a else 0)
                covered = alpha if covered is None else ImageChops.lighter(covered, alpha)
        assert covered is not None, way
        most = max(most, covered.histogram()[255])
    share = most * ZOOM * ZOOM / (SCREEN[0] * SCREEN[1])
    print(f"all the lamps cover at most {most} pixels of the game, {share:.3%} of the screen at the play zoom")


def played(path):
    """The milliseconds of every picture as the file holds them, and how often it plays (0 is for ever)."""
    data, at, times, loops = path.read_bytes(), 12, [], None
    while at + 8 <= len(data):
        kind, size = data[at : at + 4], struct.unpack_from("<I", data, at + 4)[0]
        if kind == b"ANIM":
            loops = struct.unpack_from("<H", data, at + 12)[0]
        elif kind == b"ANMF":
            times.append(int.from_bytes(data[at + 20 : at + 23], "little"))
        at += 8 + size + size % 2
    return times, loops


def clip(name, scene, slower=1):
    """A clip of one `LONG`, read back: every picture as long as the next, played for ever, no picture the same as the
    one before it (the first after the last included), and the scene the same a `LONG` later."""
    compose.even_clip(name, scene, LONG, slower)
    path = compose.HERE / name
    times, loops = played(path)
    count = round(LONG / STEP)
    if times != [round(STEP * 1000) * slower] * count or loops != 0:
        raise SystemExit(f"{name}: {len(times)} pictures of {sorted(set(times))} ms, {loops} loops")
    pictures = []
    with Image.open(path) as written:
        for n in range(count):
            written.seek(n)
            pictures.append(written.convert("RGB"))
    if any(ImageChops.difference(pictures[n - 1], picture).getbbox() is None for n, picture in enumerate(pictures)):
        raise SystemExit(f"{name}: a picture stands twice in a row")
    if any(scene((n + 0.5) * STEP).tobytes() != scene(LONG + (n + 0.5) * STEP).tobytes() for n in range(2)):
        raise SystemExit(f"{name}: it does not come round after {LONG} s")
    if path.stat().st_size >= 1024 * 1024:
        raise SystemExit(f"{name}: over 1 MB")


def main():
    parser = argparse.ArgumentParser(prog="runs.py", description=__doc__)
    parser.formatter_class = argparse.RawDescriptionHelpFormatter
    parser.add_argument("--out", type=Path, default=HERE, help="the folder the clips go to (this one)")
    options = parser.parse_args()
    compose.HERE = options.out
    options.out.mkdir(parents=True, exist_ok=True)
    for said, rows, runs in KINDS:
        measure_flashing(said, rows, runs)
    measure_area()

    def made(name, picture, slower=1, light=None, size=""):
        """The clip `name`, A above B, each drawn by `picture(vehicle, seconds)`."""
        trucks = [(said, truck(rows, light)) for said, rows, _runs in KINDS]
        clip(
            f"larger-truck-one-and-two-runs-{name}.webp",
            lambda seconds: compose.stacked([(f"{said}. {size}", picture(one, seconds)) for said, one in trucks]),
            slower,
        )

    beside_her = her()
    made("true-speed", lambda one, seconds: whole(one, seconds, beside_her), size="As large as on the screen")
    made("close-true-speed", close, size="Twice as large")
    made("close-quarter-speed", close, 4, size="Twice as large, a quarter of the speed")

    # At dusk the road and the bodies dim and the shining lamps do not. The composer's road is one color of its
    # module, so it is set to the dimmed one for this clip, which is the last made.
    compose.ROAD = lit_by(Image.new("RGB", (1, 1), compose.ROAD), DUSK).getpixel((0, 0))
    waits = lit_by(beside_her, DUSK)
    made("dusk", lambda one, seconds: whole(one, seconds, waits), light=DUSK, size="At dusk, as large as on the screen")


if __name__ == "__main__":
    main()
