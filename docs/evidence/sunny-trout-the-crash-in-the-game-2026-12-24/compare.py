"""Two pictures for the player's words of inbox #2350 in woolly-elk, put together outside of the game: the arms of the two who look
on, and the steam.

    uv run python compare.py --before DIR --clip FILE

`DIR` holds the people as they were (`people.py` of refs/pull/2342/head, `--at real`), `FILE` is `real-arguing-north-south.webp` of
the same pull request, the clip the player saw. Everything else is read from `art/illustrated/`. Writes `arms.png` and `steam.clip.webp`
beside this file.
"""

import argparse
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
ART = HERE.parents[2] / "art" / "illustrated"
SIDEWALK, ROAD, INK, PAPER = "#a09182", "#47444c", "#1d1b22", "#f1eee7"
STEP = 50  # `CarCrash.STEP`, in ms
HOLDS = 2  # `CarCrash._A_PUFF_HOLDS`
PUFFS = 24


def opened(path):
    return Image.open(path).convert("RGBA")


def enlarged(picture, times):
    return picture.resize((picture.width * times, picture.height * times), Image.Resampling.NEAREST)


def walker(view, frame, coat):
    """The crowd's walker as the game tints it."""
    folder = ART / "crowd-walkers"
    body = opened(folder / f"walker_{view}_body_by_hand_{frame}.png")
    tint = [int(coat[i : i + 2], 16) for i in (0, 2, 4)]
    bands = [band.point(lambda v, c=c: v * c // 255) for band, c in zip(body.split()[:3], tint, strict=True)]
    body = Image.merge("RGBA", (*bands, body.getchannel("A")))
    body.alpha_composite(opened(folder / f"walker_{view}_trim_by_hand_{frame}.png"))
    return body


def arms(before, out, times=7):
    now = ART / "car-crash" / "people"
    rows = [
        (
            "Before",
            [opened(before / f"{who}_{way}_{n}.png") for who, way, n in
             (("phone", "north-south", 0), ("phone", "north-south", 3), ("phone", "east-west", 0),
              ("mouth", "north-south", 0), ("mouth", "east-west", 0))],
        ),
        (
            "Now",
            [opened(now / f"{way}_{who}_00{n}.png") for who, way, n in
             (("phone", "up", 0), ("phone", "up", 3), ("phone", "across", 0), ("mouth", "up", 0), ("mouth", "across", 0))],
        ),
    ]  # fmt: skip
    beside = [opened(now / "up_red_002.png"), opened(now / "up_blue_000.png"), walker("front_diagonal", 0, "6b7a8c")]
    wide, high, font = 42 * times, 47 * times, ImageFont.load_default(22)
    page = Image.new("RGBA", (wide * 8 + 40, (high + 34) * 2), PAPER)
    pen = ImageDraw.Draw(page)
    for r, (name, pictures) in enumerate(rows):
        top = r * (high + 34)
        pen.text((10, top + 4), f"{name}: the one who films, the one with a hand to the mouth", INK, font)
        pen.text((wide * 5 + 50, top + 4), "The two drivers, a walker of the crowd", INK, font)
        for n, picture in enumerate([*pictures, *beside]):
            left = n * wide + (40 if n >= 5 else 0)
            pen.rectangle((left, top + 34, left + wide - 1, top + 34 + high), SIDEWALK)
            large = enlarged(picture, times)
            page.alpha_composite(large, (left + (wide - large.width) // 2, top + 34 + high - large.height - times))
    page.convert("RGB").save(out, optimize=True)


def steam(clip, out, times=4):
    seen, at, shown = Image.open(clip), 0, []
    for n in range(seen.n_frames):
        seen.seek(n)
        seen.load()
        shown.append((at, seen.convert("RGB").crop((282, 600, 650, 1030))))
        at += seen.info["duration"]
    folder, font = ART / "car-crash", ImageFont.load_default(20)
    cars, frames = opened(folder / "up.png"), []
    for tick in range(PUFFS * HOLDS):
        page = Image.new("RGBA", (396 + (cars.width + 8) * times, 42 + (cars.height + 12) * times), PAPER)
        pen = ImageDraw.Draw(page)
        pen.text((8, 6), "The clip of 14 December", INK, font)
        pen.text((388, 6), "Now", INK, font)
        page.paste([picture for since, picture in shown if since <= tick * STEP][-1], (8, 34))
        road = Image.new("RGBA", (cars.width + 8, cars.height + 12), ROAD)
        # Both have a point on the middle of the road (`CarCrash._on_a_street_up()`).
        road.alpha_composite(cars, (4, 8))
        road.alpha_composite(opened(folder / f"up_steam_{tick // HOLDS:03d}.png"), (4 + 55 - 27, 8 + 65 - 71))
        page.alpha_composite(enlarged(road, times), (388, 34))
        frames.append(page.convert("RGB"))
    frames[0].save(out, save_all=True, append_images=frames[1:], duration=STEP, loop=0, quality=80, method=4)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--before", type=Path, required=True, help="the people as they were")
    parser.add_argument("--clip", type=Path, required=True, help="the clip the player saw")
    given = parser.parse_args()
    arms(given.before, HERE / "arms.png")
    steam(given.clip, HERE / "steam.clip.webp")


main()
