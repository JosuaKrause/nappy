"""Lays the pictures of `render.py` out in time: who is where, in which picture, twenty times a second.

    uv run python scenes.py --from DIR --out DIR/timelines [NAME ...]

`street.gd` shows a timeline in the running game. Places are in pixels of the map from the middle of the street, x along the
street and y across it on a street running across; on one running up x is across and y along. Everybody moves at the pace the
game moves them: the man and his dog 32 pixels a second, the loose dog 132, the dog that charges 130 and 110 as it leaves.
"""

import argparse
import json
import math
from pathlib import Path

from pack import ANCHOR, WAYS, WEST, drag, ground_share

RATE = 20.0  # pictures a second of a clip
# How far ahead of the man his dog is, in the model's ground, and how far to his right on the map, so that he never hides it.
AHEAD = 27.0
ASIDE = {"east": 4.0, "south-east": 5.0, "south": 9.0, "south-west": 4.0, "west": 4.0, "north-west": 9.0, "north": 14.0, "north-east": 9.0}
LEASH, SLACK = "6e2f2c", "2d5c88"


def way_of(way):
    angle = math.radians(WAYS.index(way) * 45.0)
    return math.cos(angle), math.sin(angle)


class Stage:
    """The pictures there are, and the timeline that is being made."""

    def __init__(self, raw):
        self.raw, self.told, self.frames = raw, {}, []
        for path in raw.glob("*_*.json"):
            family, _, pose = path.stem.partition("_")
            self.told[family, pose] = json.loads(path.read_text())

    def frame(self):
        self.frames.append([])

    def figure(self, family, pose, n, way, at, sort=0.0):
        """Puts a figure down at a place of the street, over its shadow, and answers where its leash is there."""
        its = self.told[family, pose]
        n = min(int(n), its["pictures"] - 1)
        mirrored = family != "man" and way in WEST
        shown = WEST[way] if mirrored else way
        if not (self.raw / family / f"{pose}_{shown}_{n:02d}.png").exists():
            n = 0  # after `render.py --stills`, which renders the first alone
        shaded, count = (pose, its["shadows"]) if its["shadows"] else SHADED[family, pose]
        dark = self.raw / "shadows" / f"{family}_{shaded}_{way if way in WAYS else nearest(way)}_{n * count // its['pictures']:02d}.png"
        if dark.exists():
            self.frames[-1].append({"file": str(dark), "at": at, "shadow": True})
        self.frames[-1].append({"file": str(self.raw / family / f"{pose}_{shown}_{n:02d}.png"), "at": at, "mirrored": mirrored, "sort": sort})
        x, y = its["leash"][shown][min(n, len(its["leash"][shown]) - 1)]
        return at[0] + (-x if mirrored else x), at[1] + y

    def line(self, points, color, sort_at, wide=1.0, ground=False):
        self.frames[-1].append({"line": points, "color": color, "at": [0.0, sort_at], "wide": wide, "ground": ground})

    def cycle(self, family, pose, way):
        return self.told[family, pose]["cycle"] * ground_share(way)


    def gait(self, family, pose, way, covered):
        """Which picture of a gait the ground covered has come to, and how many pixels ago that picture's own moment was: a
        figure drawn there, as the game draws the city's people (`off_his_ground()`), keeps a standing foot where it is."""
        cycle, count = self.cycle(family, pose, way), self.told[family, pose]["pictures"]
        n = covered / cycle * count
        return int(n) % count, (n - int(n)) * cycle / count


def behind(at, way, back):
    x, y = way_of(way)
    return [at[0] - x * back, at[1] - y * back]


# Whose shadow a pose without one of its own has.
SHADED = {("walked", "walk_bark"): ("walk", 16), ("walked", "looks"): ("stands", 1), ("walked", "barks"): ("stands", 1), ("walked", "turn_left"): ("stands", 1), ("walked", "turn_right"): ("stands", 1),
          ("loose", "gallop_bark"): ("gallop", 12), ("loose", "looks"): ("stands", 1), ("loose", "barks"): ("stands", 1),
          ("charging", "alert_bark"): ("alert", 1), ("charging", "turn_left"): ("alert", 1), ("charging", "turn_right"): ("alert", 1)}  # fmt: skip


def nearest(angle):
    """The way of the eight an angle against the clock is nearest to."""
    return WAYS[round(-float(angle) / 45.0) % 8]


def sagging(one, other, sag):
    """A leash between two points, hanging through by `sag` pixels in the middle."""
    return [[one[0] + (other[0] - one[0]) * t, one[1] + (other[1] - one[1]) * t + sag * 4.0 * t * (1.0 - t)] for t in (k / 8.0 for k in range(9))]


def beside_him(way):
    """Where his dog walks, from the ground he stands on."""
    x, y = way_of(way)
    far = AHEAD * ground_share(way)
    return x * far - y * ASIDE[way], y * far + x * ASIDE[way]


def man_and_dog(stage, way, at, covered, bark=False, standing=None):
    """The man at `at` having walked `covered` pixels, his dog ahead of him and the leash between them."""
    dx, dy = beside_him(way)
    dog_at = [at[0] + dx, at[1] + dy]
    if standing is None:
        his, back = stage.gait("man", "walks", way, covered)
        hand = stage.figure("man", "walks", his, way, behind(at, way, back))
        pose = "walk_bark" if bark else "walk"
        its, back = stage.gait("walked", pose, way, covered + 2.5)
        collar = stage.figure("walked", pose, its, way, behind(dog_at, way, back))
    else:
        pose, n, his = standing
        hand = stage.figure("man", his, n * stage.told["man", his]["pictures"], way, at)
        collar = stage.figure("walked", pose, n * stage.told["walked", pose]["pictures"], way, dog_at)
    slack = 1.5 if standing is None else 0.6 if standing[2] == "braced" else 5.0
    stage.line(sagging(hand, collar, slack), LEASH, 0.5 * (at[1] + dog_at[1]))


class Dragged:
    """The end of a leash nobody holds, a chain of short links on the ground: each is pulled along by the one before it once
    that is a link away, so it lies where it was dropped until it is pulled, and follows the dog round a corner late."""

    LINKS, LINK = 13, 2.0

    def __init__(self, way, first):
        x, y = way_of(way)
        share = ground_share(way)
        self.at = [[first[0] - x * k * self.LINK * share - y * 1.6 * math.sin(k * 0.9), first[1] - y * k * self.LINK * share + x * 1.6 * math.sin(k * 0.9)] for k in range(self.LINKS)]

    def pulled(self, to):
        """The chain after its first link was taken to `to`, in steps of at most a pixel."""
        steps = max(1, math.ceil(math.dist(self.at[0], to)))
        start = self.at[0]
        for n in range(1, steps + 1):
            self.at[0] = [start[k] + (to[k] - start[k]) * n / steps for k in (0, 1)]
            for one, other in zip(self.at, self.at[1:], strict=False):
                far = math.dist(one, other)
                if far > self.LINK:
                    other[0], other[1] = (one[k] + (other[k] - one[k]) * self.LINK / far for k in (0, 1))
        return self.at


def trailing(stage, way, at, collar, dragged, covered):
    """The leash of the loose dog: from its collar past the chest and beside the legs to the ground, and along it behind."""
    beside, ground = ([at[k] + place[k] for k in (0, 1)] for place in drag(way))
    # Each bound swings the hanging part, and so the end on the ground snakes.
    x, y = way_of(way)
    swing = 2.0 * math.sin(math.tau * covered / stage.cycle("loose", "gallop", way))
    lies = [list(place) for place in dragged.pulled([ground[0] - y * swing, ground[1] + x * swing])]
    (ex, ey), (bx, by) = lies[-1], lies[-3]
    long = max(math.hypot(ex - bx, ey - by), 0.1)
    ux, uy = (ex - bx) / long, (ey - by) / long
    loop = [[ex + ux * 2.4 * (1.0 - math.cos(a)) - uy * 1.5 * math.sin(a), ey + uy * 2.4 * (1.0 - math.cos(a)) + ux * 1.5 * math.sin(a)] for a in (k * math.tau / 10.0 for k in range(11))]
    hangs = curved(collar, beside, lies[0])
    whole = rounded(hangs + lies[1:])
    # What hangs is before the dog, what lies is on the ground under it.
    cut = 4 * len(hangs) - 6
    stage.line(whole[cut - 1 :] + loop, SLACK, at[1], ground=True)
    stage.line(whole[: cut + 1], SLACK, at[1] + 0.2)


def rounded(points):
    """The same line with its corners cut off, twice over."""
    for _ in range(2):
        cut = [points[0]]
        for one, other in zip(points, points[1:], strict=False):
            cut += [[one[k] * (1.0 - t) + other[k] * t for k in (0, 1)] for t in (0.25, 0.75)]
        points = [*cut, points[-1]]
    return points


def curved(one, over, other):
    """A bend from one point to another by way of a third."""
    pull = [2.0 * over[k] - 0.5 * (one[k] + other[k]) for k in (0, 1)]
    return [[(1 - t) ** 2 * one[k] + 2 * t * (1 - t) * pull[k] + t * t * other[k] for k in (0, 1)] for t in (n / 8.0 for n in range(9))]


def barks(second, every, lasts=0.2):
    """Whether it barks: twice in short order, `every` so many seconds."""
    t = second % every
    return t < lasts or 0.35 <= t < 0.35 + lasts


# ---------------------------------------------------------------- the scenes ---


def walks_by(stage, way, start, seconds):
    x, y = way_of(way)
    for n in range(round(seconds * RATE)):
        covered = 32.0 * n / RATE
        stage.frame()
        man_and_dog(stage, way, [start[0] + x * covered, start[1] + y * covered], covered, bark=barks(n / RATE - 1.0, 3.5) and n > 19)


def runs_loose(stage, way, start, seconds):
    x, y = way_of(way)
    dragged = Dragged(way, [start[k] + drag(way)[1][k] for k in (0, 1)])
    for n in range(round(seconds * RATE)):
        covered = 132.0 * n / RATE
        stage.frame()
        at = [start[0] + x * covered, start[1] + y * covered]
        pose = "gallop_bark" if barks(n / RATE - 0.4, 2.2, 0.15) and n > 7 else "gallop"
        collar = stage.figure("loose", pose, covered / stage.cycle("loose", "gallop", way) % 1.0 * 24, way, at)
        trailing(stage, way, at, collar, dragged, covered)


def charges(stage, start, stop):
    """It sits, sees her, stands up, warns, charges to the west, gives up before it reaches her, comes round and trots off."""
    x, y = start
    for n in range(14):
        stage.frame()
        stage.figure("charging", "sits", n / 40.0 * 8, "west", [x, y])
    for n in range(5):
        stage.frame()
        stage.figure("charging", "rises", n * 6 / 5.0, "west", [x, y])
    for n in range(26):
        stage.frame()
        loud = barks(n / RATE - 0.35, 0.9, 0.1)
        stage.figure("charging", "alert_bark" if loud else "alert", 1 if loud else n / 16.0 % 1.0 * 8, "west", [x, y])
    covered = 0.0
    while x - 130.0 / RATE > stop:
        x, covered = x - 130.0 / RATE, covered + 130.0 / RATE
        stage.frame()
        stage.figure("charging", "gallop", (0.3 + covered / stage.cycle("charging", "gallop", "west")) % 1.0 * 24, "west", [x, y])
    turn(stage, x, y)
    for n in range(26):
        x += 110.0 / RATE
        stage.frame()
        stage.figure("charging", "trot", (n + 1) * 110.0 / RATE / stage.cycle("charging", "trot", "east") % 1.0 * 24, "east", [x, y])


def turn(stage, x, y):
    """From west by south to east on the spot, in eight steps: to its left, so its western half is the right turn mirrored."""
    for k in range(1, 8):
        heading = 180.0 + 22.5 * k
        stage.frame()
        its = stage.told["charging", "turn_left"]
        western = heading < 270.0
        shown = 180.0 - heading if western else heading - 360.0
        pose = "turn_right" if western else "turn_left"
        stage.frames[-1].append({"file": str(stage.raw / "shadows" / f"charging_alert_{nearest(heading)}_00.png"), "at": [x, y], "shadow": True})
        stage.frames[-1].append({"file": str(stage.raw / "charging" / f"{pose}_{shown:+06.1f}_{k % its['pictures']:02d}.png"), "at": [x, y], "mirrored": western, "sort": 0.0})


def waits(stage, way, at, seconds):
    """He stands while the dog pulls, then sniffs, then looks round."""
    for n in range(round(seconds * RATE)):
        stage.frame()
        t = n / RATE
        third = seconds / 3.0
        if t < third:
            man_and_dog(stage, way, at, 0.0, standing=("barks", 0.99, "braced") if barks(t - 0.5, 9.0) else ("stands", t / 0.8 % 1.0, "braced"))
        elif t < 2.0 * third:
            man_and_dog(stage, way, at, 0.0, standing=("sniffs", t / 0.8 % 1.0, "stands"))
        else:
            man_and_dog(stage, way, at, 0.0, standing=("looks", t / 0.8 % 1.0, "stands"))


UPPER, LANE = -78.0, -64.0  # beside the houses, and the lane along the curb
SCENES = {
    "all": lambda stage: everybody(stage),
    "walk-east": lambda stage: walks_by(stage, "east", (8.0, UPPER), 4.0),
    "walk-west": lambda stage: walks_by(stage, "west", (166.0, UPPER), 4.0),
    "walk-down": lambda stage: walks_by(stage, "south", (122.0, -50.0), 4.0),
    "walk-up": lambda stage: walks_by(stage, "north", (-100.0, 100.0), 4.0),
    "stands": lambda stage: waits(stage, "west", [74.0, UPPER], 6.0),
    "loose-west": lambda stage: runs_loose(stage, "west", (280.0, LANE), 3.0),
    "loose-down": lambda stage: runs_loose(stage, "south", (122.0, -170.0), 2.4),
    "charge": lambda stage: charges(stage, (172.0, LANE), 22.0),
}


def everybody(stage):
    """One picture: the man and his dog, the loose dog and the one that charges, on one sidewalk."""
    stage.frame()
    man_and_dog(stage, "west", [36.0, UPPER], 0.0)
    at = [86.0, UPPER + 8.0]
    collar = stage.figure("loose", "gallop", 10, "west", at)
    trailing(stage, "west", at, collar, Dragged("west", [at[k] + drag("west")[1][k] for k in (0, 1)]), 20.0)
    stage.figure("charging", "alert", 0, "west", [146.0, UPPER + 4.0])


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--from", dest="source", type=Path, required=True, help="`render.py`'s folder")
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("names", nargs="*", help=f"the scenes ({', '.join(SCENES)})")
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    for name in options.names or SCENES:
        stage = Stage(options.source.resolve() / "raw")
        SCENES[name](stage)
        up = name.endswith(("-down", "-up"))
        (options.out / f"{name}.json").write_text(json.dumps({"up": up, "foot": ANCHOR, "frames": stage.frames}))
        print(name, len(stage.frames), "pictures")


if __name__ == "__main__":
    main()
