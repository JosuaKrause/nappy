"""Shows the mother's walk drawn in 8, 16 and 32 pictures a cycle, and measures how far her standing foot moves in every frame.

    uv run python planted.py --renders DIR --feet FILE --out DIR

Run from the repository root. `--renders` holds what `upright.py --gait walk --frames 32` wrote and `--feet` what `feet.py`
beside this file wrote. It writes `planted-walk-east.webp` and `-north.webp` at the size on screen, the same two with
`feet` in their names enlarged three times and cropped to the feet and the wheels, and `measured.json`.

Every frame is one tick of the game, 60 a second. She moves by her speed, the picture is the one `PushingFigure` picks
for the ground covered, and she is drawn on the screen's own pixels, two to each of a picture's. A clip repeats by starting
over: nothing leads from its last frame to its first.
"""

import argparse
import functools
import itertools
import json
import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
sys.path[:0] = [str(EVIDENCE / "golden-magpie-parents-in-game-2026-12-14"), str(EVIDENCE / "golden-magpie-blender-mother-2026-12-13")]
import compose  # noqa: E402
import pictures  # noqa: E402

TICKS = 60  # a second
SHOWN = (17, 17, 16)  # how long each frame is shown, in ms: 60 a second, which a GIF cannot hold
ART = Path("art/illustrated")
PLACES = json.loads((EVIDENCE / "golden-magpie-parents-in-game-2026-12-14" / "pictures.json").read_text())
VIEW = {"east": ("side", (1, 0)), "north": ("back", (0, -1))}
BELOW = {"mother": 6, "stroller": 7}  # `PushingFigure`: rows of a picture under its ground point
WHEEL_STEP = 8.0  # `RollingWheels.STEP`
TODAY = compose.WALK_SPEED / 1.7  # `PushingFigure.WALK_CYCLE`
LETTERS = "ABCDEFGHIJKL"


class Row:
    """One walk: a direction, a speed in px a second, how many pictures a cycle has and the ground a cycle covers in px.

    `held` draws her on the ground where the picture shown belongs, up to half a picture from the ground she has covered.
    """

    def __init__(self, letter, way, speed, count, cycle, held=False):
        self.letter, self.way, self.speed, self.count, self.cycle, self.held = letter, way, speed, count, cycle, held

    @property
    def rate(self):
        return self.speed / self.cycle

    def words(self):
        """What is written over the lane, in three pieces."""
        return [f"{self.letter}: {self.count}" + (", held" if self.held else " pictures"), f"{self.rate:.2f} cycles/s", f"{self.speed:.0f} px/s"]

    def at(self, tick):
        """The ground covered, where on it she is drawn, and the picture of the cycle that is shown."""
        ground = self.speed * tick / TICKS
        step = math.fmod(ground / self.cycle, 1.0)
        stands = math.floor(ground / self.cycle * self.count + 0.5) * self.cycle / self.count if self.held else ground
        return ground, math.floor(stands * compose.ZOOM + 0.5) / compose.ZOOM, int(step * self.count + 0.5) % self.count


def rows_of(feet):
    planted = {way: math.hypot(*feet["views"][view]["cycle"]) for way, (view, _step) in VIEW.items()}
    walk = compose.WALK_SPEED
    rate = walk / planted["east"]
    slower = 59.0
    wanted = [
        ("east", walk, 8, TODAY),
        *(("east", walk, count, planted["east"]) for count in (8, 16, 32)),
        ("east", walk, 32, planted["east"], True),
        ("north", walk, 8, TODAY),
        ("north", slower, 32, slower / rate),
        *(("north", slower, count, planted["north"]) for count in (8, 16, 32)),
        ("north", slower, 32, planted["north"], True),
        ("north", rate * planted["north"], 32, planted["north"]),
    ]
    return [Row(letter, *one) for letter, one in zip(LETTERS, wanted, strict=True)]


@functools.cache
def her(folder, way, picture):
    """One of the 32 rendered pictures, reduced as the game's are and on the game's canvas."""
    view = VIEW[way][0]
    size, anchor = compose_canvas(folder)[view]
    place = PLACES["mother"][way]
    small = pictures.reduced(folder / f"mother_walk_{view}_{picture}@{pictures.SCALE}x.png", size)
    return pictures.place(small, anchor, (tuple(place["canvas"]), tuple(place["ground"])))


@functools.cache
def compose_canvas(folder):
    table = json.loads((folder / "report.json").read_text())["her canvas"]
    return {view: (tuple(size), tuple(anchor)) for view, (size, anchor) in table.items()}


@functools.cache
def stroller(way, frame):
    return Image.open(ART / "stroller" / (f"{way}_{frame}.png" if frame and way == "east" else f"{way}.png")).convert("RGBA")


def draw(scene, folder, row, start, tick):
    """The pair on the ground at a tick, `start` being where she stands at the first one, in the game's pixels."""
    ground, drawn, picture = row.at(tick)
    step = VIEW[row.way][1]
    foot = tuple(s + drawn * w for s, w in zip(start, step, strict=True))
    there = tuple(f + p for f, p in zip(foot, PLACES["stroller's place"][row.way], strict=True))
    compose.oval(scene, foot, compose.HER_SHADOW)
    compose.oval(scene, there, compose.STROLLER_SHADOW)
    parts = [
        (her(folder, row.way, picture * 32 // row.count), foot, BELOW["mother"]),
        (stroller(row.way, int(ground // WHEEL_STEP) % 3), there, BELOW["stroller"]),
    ]
    for made, at, below in reversed(parts) if row.way == "north" else parts:
        compose.stand(scene, made, at, (made.width / 2, made.height - below), False)


def check_today(folder):
    """The 8 pictures of the walk today are every fourth of the 32, so this is the model the game draws."""
    for way in VIEW:
        for n in range(8):
            game = Image.open(ART / "mother" / f"walk_{way}_{n}.png").convert("RGBA")
            if game.tobytes() != her(folder, way, 4 * n).tobytes():
                raise SystemExit(f"walk_{way}_{n}.png is not picture {4 * n} of the 32")
    print("the game's 8 pictures going east and north are every fourth of the 32, pixel for pixel")


def measured(row, feet, ticks):
    """How the standing foot's place on the ground moves from frame to frame, in the game's pixels, along the way she goes.

    A standing is one foot from the first frame that shows it down to the last. `strays` is how far apart the two furthest
    places of one standing are, `moves` the furthest the foot goes from one frame to the next, either way, and
    `body moves` the least and the most she herself is moved on from one frame to the next.
    """
    view, step = VIEW[row.way]
    table = feet["views"][view]["pictures"]
    standings, last = [], {}
    for tick in range(ticks):
        _ground, drawn, picture = row.at(tick)
        now = table[picture * 32 // row.count]
        for name, foot in now.items():
            spot = sum(s * w for s, w in zip(foot["spot"], step, strict=True)) + drawn
            if name not in last:
                last[name] = []
                standings.append(last[name])
            last[name].append((tick, picture, spot))
        for name in [name for name in last if name not in now]:
            del last[name]
    # The first and the last may be cut off by the clip's ends.
    whole = [s for s in standings if s[0][0] > 0 and s[-1][0] < ticks - 1]
    places = [[spot for _tick, _picture, spot in standing] for standing in whole]
    body = [row.at(tick + 1)[1] - row.at(tick)[1] for tick in range(ticks - 1)]
    return {
        "row": ", ".join(row.words()),
        "way": row.way,
        "standings": len(whole),
        "strays": round(max(max(spots) - min(spots) for spots in places), 2),
        "moves": round(max(abs(b - a) for spots in places for a, b in itertools.pairwise(spots)), 2),
        "body moves": [min(body), max(body)],
        "a standing": [[tick, picture, round(spot - whole[0][0][2], 2)] for tick, picture, spot in whole[0]],
    }


# The clips: how much ground a lane shows, and where in it she stands at the first tick, in the game's pixels. The feet's are
# the same walks cut to the feet and the wheels, which cross the piece shown.
CLIPS = {
    "planted-walk-east": {"way": "east", "times": 1, "ticks": 210, "piece": (430, 58), "start": (17, 51)},
    "planted-walk-north": {"way": "north", "times": 1, "ticks": 180, "piece": (44, 246), "start": (22, 239)},
    "planted-walk-feet-east": {"way": "east", "times": 3, "ticks": 132, "piece": (146, 26), "start": (-36, 19)},
    "planted-walk-feet-north": {"way": "north", "times": 3, "ticks": 132, "piece": (20, 104), "start": (10, 120)},
}
COLUMN = 125  # how far apart the lanes going north are, on the screen


def lanes(rows, piece, scale):
    """Each row's corner on the page with what is written over it, and the page's size."""
    margin, line, gap = 10, 20, 8
    wide, high = (side * scale for side in piece)
    if rows[0].way == "east":
        spots = [(row, (margin, margin + n * (line + high + gap) + line), [", ".join(row.words())]) for n, row in enumerate(rows)]
        return spots, (2 * margin + wide, 2 * margin + len(rows) * (line + high + gap) - gap)
    spots = [(row, (margin + n * COLUMN, margin + 3 * line), row.words()) for n, row in enumerate(rows)]
    return spots, (2 * margin + len(rows) * COLUMN, 2 * margin + 3 * line + high)


def clip(path, folder, rows, how):
    times, piece = how["times"], how["piece"]
    rows = [row for row in rows if row.way == how["way"]]
    spots, size = lanes(rows, piece, compose.ZOOM * times)
    page = Image.new("RGB", size, compose.PAPER)
    pen = ImageDraw.Draw(page)
    for _row, (x, y), lines in spots:
        for n, words in enumerate(lines):
            pen.text((x, y + 20 * (n - len(lines))), words, font=ImageFont.load_default(15), fill=compose.INK)
    frames = []
    for tick in range(how["ticks"]):
        frame = page.copy()
        for row, corner, _lines in spots:
            scene = compose.three_tones(piece).copy()
            draw(scene, folder, row, how["start"], tick)
            frame.paste(scene.resize((scene.width * times, scene.height * times), compose.HARD).convert("RGB"), corner)
        frames.append(frame)
    compose.save_clip(path, frames, [SHOWN[n % len(SHOWN)] for n in range(how["ticks"])])


def main():
    parser = argparse.ArgumentParser(prog="planted.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--renders", type=Path, required=True, help="the 32 pictures of her walk, as rendered")
    parser.add_argument("--feet", type=Path, required=True, help="what feet.py wrote")
    parser.add_argument("--out", type=Path, required=True, help="the folder the clips and the numbers go to")
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    feet = json.loads(options.feet.read_text())
    check_today(options.renders)
    rows = rows_of(feet)
    found = [measured(row, feet, max(how["ticks"] for how in CLIPS.values() if how["way"] == row.way)) for row in rows]
    for each in found:
        print({key: value for key, value in each.items() if key != "a standing"})
    (options.out / "measured.json").write_text(json.dumps(found, indent=1) + "\n")
    for name, how in CLIPS.items():
        clip(options.out / f"{name}.webp", options.renders, rows, how)


if __name__ == "__main__":
    main()
