"""Lays her, the rat, the mouse and the steam into the rendered basement and makes the pictures and clips that are shown.

    uv run python show.py --room DIR --moving DIR --her DIR --out DIR

`--room` holds what `shoot.py` wrote, `--moving` what `moving.py` wrote and `--her` what `carrying.py` of the hallways'
folder wrote with `--frames 16 --gait stand --gait walk`. Everything stands where the game has it, in the color the game
would lay over the basement. The pictures are twice the game's pixels, which is their size on the screen.
"""

import argparse
import itertools
import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.dont_write_bytecode = True
sys.path.insert(
    0, str(Path(__file__).resolve().parent.parent / "curly-walrus-escape-hallways-and-stairwell-2026-12-24")
)

import lay as rooms  # noqa: E402

GLOOM = (0.76, 0.77, 0.84)  # `shoot.GLOOM`
CORNER = (9, 118)  # where the plan's first pixel is in the room's picture
VENTS = ((144, 304), (112, 208), (80, 112))
RAT = (73, 82)  # in its tile, at the foot of the passage's west wall, beside where she walks
# How the game's one crossing animal goes (`EventInstance._alley_crossing_path()`, seen in the running game): it waits in the
# first passage, on the grate, runs to one wall, across to the other and on along the passage, 200 pixels a second.
CROSSING = [(144, 304), (133, 304), (155, 304), (155, 250), (170, 224), (218, 199)]
WAITS, RUNS = 28, 10.0  # pictures of 50 ms, and pixels to a picture
POINTS = {"rat": (12, 14), "run": (15, 15), "mouse": (10, 11), "steam": (24, 74)}  # `moving.POINTS`
RAT_FRAMES, RUN_FRAMES, STEAM_LOOP = 12, 6, 16
RUN_CYCLE = {"run": 24.0, "mouse": 16.0}  # the ground of one bound, in pixels
WARNED, BLOWS = 24, 40  # pictures of 50 ms: the 1.2 s in which a vent warns and the 2 s in which it is shut
SPEED = 92.0 * 0.05  # her walk, in pixels to a picture
rooms.OVER["basement"] = GLOOM
# Her way: through the passage, up the steps, along the three stretches and to the foot of the exit's steps.
WAY = [
    (80, 446),
    (80, 372),
    (100, 352),
    (134, 344),
    (144, 330),
    (144, 262),
    (134, 238),
    (118, 209),
    (96, 209),
    (81, 196),
    (81, 64),
    (64, 40),
    (48, 24),
]


class Basement:
    def __init__(self, room, moving, her):
        self.ground = Image.new("RGBA", Image.open(room / "basement.png").size, rooms.BLACK)
        self.ground.alpha_composite(Image.open(room / "basement.png").convert("RGBA"))
        self.moving, self.her, self.made = moving, her, {}

    def thing(self, name):
        if name not in self.made:
            made = Image.open(self.moving / f"{name}.png").convert("RGBA")
            bands = [
                band.point(lambda v, s=share: round(v * s)) for band, share in zip(made.split()[:3], GLOOM, strict=True)
            ]
            self.made[name] = Image.merge("RGBA", (*bands, made.getchannel("A")))
        return self.made[name]

    def shade(self, whole, x, row, wide, deep):
        """The shadow the game lays under whatever stands on the ground."""
        x, row = (x + CORNER[0]) * 4, (row + CORNER[1]) * 4
        shade = Image.new("RGBA", (whole.width * 4, whole.height * 4))
        ImageDraw.Draw(shade).ellipse(
            (x - wide * 4, row - deep * 4, x + wide * 4, row + deep * 4), fill=(10, 8, 14, 95)
        )
        whole.alpha_composite(shade.resize(whole.size, Image.Resampling.BOX))

    def picture(self, her=None, rat=0, runner=None, steam=()):
        """`her` is (place, view, gait, frame) or None, `runner` (x, row, name) and `steam` one name or None to a vent."""
        whole = self.ground.copy()

        def put(name, x, row):
            a, b = POINTS[name.split("_")[0]]
            whole.alpha_composite(self.thing(name), (round(x) + CORNER[0] - a, round(row) + CORNER[1] - b))

        self.shade(whole, RAT[0], RAT[1] - 2, 4.5, 3.5)
        put(f"rat_{rat % RAT_FRAMES}", *RAT)
        standing = [
            (row, lambda n=name, x=x, r=row: put(n, x, r)) for (x, row), name in zip(VENTS, steam, strict=False) if name
        ]
        if runner:
            along_it = "side" in runner[2]
            self.shade(whole, runner[0], runner[1] - 1, 7 if along_it else 4, 2.2 if along_it else 4)
            standing.append((runner[1], lambda: put(runner[2], runner[0], runner[1])))
        if her:
            (x, row), view, gait, frame = her
            standing.append(
                (row, lambda: self.her.stand(whole, (x + CORNER[0], row + CORNER[1]), view, "basement", gait, frame))
            )
        for _row, draw in sorted(standing, key=lambda pair: pair[0]):
            draw()
        return whole


VIEWS = (
    "side",
    "back_diagonal",
    "back",
    "back_diagonal_west",
    "side_west",
    "front_diagonal_west",
    "front",
    "front_diagonal",
)


def view_of(x, y):
    return VIEWS[round(math.degrees(math.atan2(-y, x)) / 45.0) % 8]


def along(done, way=None):
    for (a, b), (c, d) in itertools.pairwise(way or WAY):
        long = math.dist((a, b), (c, d))
        if done <= long:
            t = done / long
            return (a + (c - a) * t, b + (d - b) * t), view_of(c - a, d - b)
        done -= long
    return None


def runner(now, kind="run"):
    """The animal that crosses before her, `now` pictures after it noticed her."""
    ran = max(0.0, (now - WAITS) * RUNS)
    there = along(ran, CROSSING)
    if there is None:
        return None
    (x, row), view = there
    return x, row, f"{kind}_{view}_{int(ran / RUN_CYCLE[kind] * RUN_FRAMES) % RUN_FRAMES}"


def blow(since):
    """The steam's picture `since` so many pictures after a vent began to warn: wisps, then the blow, then its last puffs."""
    if since < 0:
        return None
    if since < 2 * STEAM_LOOP:
        return f"steam_rise_{since // 2}"
    if since < WARNED + BLOWS:
        return f"steam_{since % STEAM_LOOP}"
    left = (since - WARNED - BLOWS) // 2
    return f"steam_end_{left}" if left < STEAM_LOOP else None


def save_clip(pictures, out, quality=70):
    pictures[0].save(out, save_all=True, append_images=pictures[1:], duration=50, loop=0, quality=quality, method=6)
    return f"{out.name}: {len(pictures)} pictures, {out.stat().st_size // 1024} KB"


def walk(basement, out, wide=300, high=180):
    """She walks from the stair to the exit, 50 ms a picture. She waits before the second grate until it blows no more."""
    arrives = (
        12  # the pictures in which she stands on the landing, as she does when the way down from the lobby lets her go
    )
    second = 20  # the picture in which the second vent begins to warn, early enough that she waits a moment only
    pictures, done, now, waited = [], 0.0, 0, 0
    while (step := along(done)) is not None:
        (x, row), view = step
        steam = (blow(now - 78), blow(now - second), blow(now - 14))
        waits = 209 <= row <= 236 and x < 144 and second + 8 <= now < second + WARNED + BLOWS
        waits |= now < arrives
        gait, frame = ("stand", 0) if waits else ("walk", int(done / rooms.CYCLE * rooms.FRAMES) % rooms.FRAMES)
        whole = basement.picture(((x, row), view, gait, frame), now // 2, runner(now), steam)
        middle = row + CORNER[1] - 20 - 26  # the camera sees ahead of her
        top = min(max(round(middle) - high // 2, 0), whole.height - high)
        shown = Image.new("RGBA", (wide, high), rooms.BLACK)
        shown.paste(whole.crop((0, top, whole.width, top + high)), ((wide - whole.width) // 2, 0))
        pictures.append(rooms.twice(shown))
        now += 1
        waited += waits
        done += 0.0 if waits else SPEED
    print("stood", waited, "pictures")
    return save_clip(pictures + [pictures[-1]] * 10, out)


def animals(basement, times=4):
    """The rat at the wall, the rat at a run and the mouse at a run, on the basement's floor color."""
    page = Image.new("RGB", (6 * 34 * times, 4 * 26 * times), (88, 87, 84))
    rows = (
        [f"rat_{2 * n}" for n in range(6)],
        [f"run_side_{n}" for n in range(6)],
        [f"run_back_diagonal_{n}" for n in range(6)],
        [f"mouse_side_{n}" for n in range(6)],
    )
    for (r, names), (n, _name) in itertools.product(enumerate(rows), enumerate(range(6))):
        made = basement.thing(names[n])
        made = made.resize((made.width * times, made.height * times), Image.Resampling.NEAREST)
        page.paste(made, ((n * 34 + 2) * times, r * 26 * times), made)
    return page


def held(room, moving, out):
    """What the game would hold: the room before its color, and each family of what moves on one sheet, a row to a sequence."""
    out.mkdir(exist_ok=True)
    (out / "basement.png").write_bytes((room / "held" / "basement.png").read_bytes())
    sheets = {
        "rat": [("rat", RAT_FRAMES)],
        "run": [(f"run_{view}", RUN_FRAMES) for view in VIEWS],
        "mouse": [(f"mouse_{view}", RUN_FRAMES) for view in VIEWS],
        "steam": [(name, STEAM_LOOP) for name in ("steam_rise", "steam", "steam_end")],
    }
    for sheet, rows in sheets.items():
        made = [[Image.open(moving / f"{name}_{n}.png").convert("RGBA") for n in range(count)] for name, count in rows]
        wide, high = made[0][0].size
        page = Image.new("RGBA", (wide * len(made[0]), high * len(made)))
        for (y, row), x in itertools.product(enumerate(made), range(len(made[0]))):
            page.paste(row[x], (x * wide, y * high))
        page.save(out / f"{sheet}.png", optimize=True)


def main():
    parser = argparse.ArgumentParser(
        prog="show.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--room", type=Path, required=True, help="what shoot.py wrote")
    parser.add_argument("--moving", type=Path, required=True, help="what moving.py wrote")
    parser.add_argument("--her", type=Path, required=True, help="what carrying.py wrote")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--no-clip", action="store_true", help="the pictures alone")
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    basement = Basement(options.room, options.moving, rooms.Her(options.her))

    def keep(picture, name, box=None, times=2):
        rooms.twice(picture.crop(box) if box else picture, times).save(options.out / name, optimize=True)

    def part(top, bottom):
        return 0, top + CORNER[1], basement.ground.width, bottom + CORNER[1]

    puddle = basement.picture(((92, 364), "back_diagonal", "walk", 3))
    keep(puddle, "basement-whole.png")
    keep(puddle, "at-the-puddle.png", part(236, 456))
    keep(basement.picture(((176, 246), "side_west", "walk", 3)), "at-the-bricks.png", part(118, 270))
    keep(basement.picture(((56, 34), "back_diagonal_west", "walk", 3)), "at-the-exit.png", part(-118, 128))
    keep(
        basement.picture(((144, 344), "back", "stand", 0), steam=("steam_4", None, None)),
        "steam-shuts-the-way.png",
        part(236, 456),
    )
    held(options.room, options.moving, options.out / "held")
    animals(basement).save(options.out / "the-animals.png", optimize=True)
    if options.no_clip:
        return
    print(walk(basement, options.out / "she-walks-out.webp"))
    loop = []
    for n in range(120):
        whole = basement.picture(((144, 350), "back", "stand", 0), n // 2, None, (blow(n), None, None))
        loop.append(rooms.twice(whole.crop(part(222, 392))))
    print(save_clip(loop, options.out / "the-steam.webp"))


if __name__ == "__main__":
    main()
