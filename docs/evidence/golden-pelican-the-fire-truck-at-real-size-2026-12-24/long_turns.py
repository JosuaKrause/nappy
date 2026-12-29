"""The search for the circles of `LongTurn` (src/crowd/long_turn.gd): how the back wheels of a truck 185 by 56 px, 30 px
behind its middle, go round a corner of the game's streets with no part of it over a sidewalk.

    uv run --no-project --with numpy --with cma python long_turns.py up_near=53 across_near=55 up_far=120 across_far=70

`up_near` is the turn out of a street running up the screen round its own curb's corner, `far` the one over the far lane; the number is
the least radius it may use, in px of ground. Each is four circles, one after the other, started 16 times. It prints how
far (px) the best goes over a sidewalk, out of its lane before and after the box, and over the end of the streets it does not
drive, its circles in degrees and px, and where it begins and is straight again.

What was given up: one circle, two, and three do not stay off the sidewalk by themselves; a circle that starts sooner takes
the oncoming lane before the box.
"""

import sys
import warnings
from multiprocessing import Pool

import cma
import numpy as np

warnings.filterwarnings("ignore")

LONG, WIDE = 185.0, 56.0
BACK = 30.0
# The camera shows this much of ground running up the screen.
UP = 0.643
# Half a road, and from the middle of the junction to the edge of its box: of the street up the screen, and of the one across.
ROAD = {True: 64.0, False: 48.0 / UP}
BOX = {True: 120.0 / UP, False: 144.0}
# How far over the middle of its road it may be before and after the box: what a car in the other lane leaves there.
OVER = {True: 6.0, False: 11.0}
CORNERS = np.array([(LONG / 2, WIDE / 2), (LONG / 2, -WIDE / 2), (-LONG / 2, WIDE / 2), (-LONG / 2, -WIDE / 2)])
CIRCLES = 4
FIRST_GUESS = {True: [-28, 88, 30], False: [8, 52, 18]}


def path_of(circles, step):
    """The places of the back wheels round `circles` (radians, radius), and which way they point."""
    x, y, h = [0.0], [0.0], [0.0]
    for angle, radius in circles:
        parts = max(1, int(np.ceil(abs(angle) * radius / step)))
        chord = 2 * radius * np.sin(abs(angle) / parts / 2)
        for _ in range(parts):
            middle = h[-1] + angle / parts / 2
            x.append(x[-1] + chord * np.cos(middle))
            y.append(y[-1] + chord * np.sin(middle))
            h.append(h[-1] + angle / parts)
    return np.array(x), np.array(y), np.array(h)


def judge(up, near, circles, margin=0.0, step=3.0):
    """How far it is out of the road, before, after and beyond the box, and by how much in all."""
    road, other = ROAD[up], ROAD[not up]
    box, box_after = BOX[up], BOX[not up]
    from_line = road / 2 if near else -road / 2
    to_line = -other / 2 if near else other / 2
    x, y, h = path_of(circles, step)
    y = y + from_line
    x = x - x[-1] + to_line
    x = np.r_[np.linspace(x[0] - 260, x[0], 12), x, np.full(12, x[-1])]
    y = np.r_[np.full(12, from_line), y, y[-1] + np.linspace(10, 260, 12)]
    h = np.r_[np.zeros(12), h, np.full(12, np.pi / 2)]
    c, s = np.cos(h), np.sin(h)
    mx, my = x + BACK * c, y + BACK * s
    cx = mx[:, None] + c[:, None] * CORNERS[:, 0] - s[:, None] * CORNERS[:, 1]
    cy = my[:, None] + s[:, None] * CORNERS[:, 0] + c[:, None] * CORNERS[:, 1]
    off = np.maximum(np.minimum(abs(cy) - road, abs(cx) - other) + margin, 0)
    curbs = []
    for qx in (-other, other):
        for qy in (-road, road):
            dx, dy = qx - mx, qy - my
            along, aside = dx * c + dy * s, -dx * s + dy * c
            curbs.append(np.maximum(np.minimum(LONG / 2 - abs(along), WIDE / 2 - abs(aside)) + margin, 0))
    inside = np.array(curbs)
    side = 1 if near else -1
    share = np.linspace(-1, 1, 13)
    ex = np.hstack([mx[:, None] + c[:, None] * share * LONG / 2 - s[:, None] * w for w in (-WIDE / 2, WIDE / 2)])
    ey = np.hstack([my[:, None] + s[:, None] * share * LONG / 2 + c[:, None] * w for w in (-WIDE / 2, WIDE / 2)])
    before = np.where((ex < -box - 2) & (abs(ey) <= road + 2), np.maximum(-side * ey - OVER[up], 0), 0)
    after = np.where((ey > box_after + 2) & (abs(ex) <= other + 2), np.maximum(side * ex - OVER[not up], 0), 0)
    beyond = np.maximum(cx - box, 0) + np.maximum(-cy - box_after, 0)
    worst = (max(off.max(), inside.max()), before.max(), after.max(), beyond.max())
    return worst, off.sum() + inside.sum() + before.sum() + after.sum(), x[12], y[-13]


def circles_of(z, least):
    angles = [z[i] * 20 for i in range(CIRCLES - 1)]
    angles.append(90 - sum(angles))
    radii = [least + 60 * np.exp(min(v, 3.2)) if v > -4 else least for v in z[CIRCLES - 1 :]]
    return [(np.radians(a), r) for a, r in zip(angles, radii, strict=True)]


def one_search(job):
    name, up, near, least, seed = job

    def cost(z):
        circles = circles_of(z, least)
        worst, total, _, _ = judge(up, near, circles, margin=0.3, step=1.5)
        return sum(worst) * 3 + 0.0005 * total + 0.0015 * sum(abs(a) * r for a, r in circles)

    rng = np.random.default_rng(seed)
    start = np.r_[np.array(FIRST_GUESS[near]) / 20 + rng.normal(0, 0.4, CIRCLES - 1), rng.normal(0, 1, CIRCLES)]
    if not near:
        start[CIRCLES + 1 :] += 1.5
    options = {"verbose": -9, "maxiter": 600, "seed": seed + 1, "popsize": 16}
    search = cma.CMAEvolutionStrategy(start, 0.5, options)
    search.optimize(cost)
    circles = circles_of(search.result.xbest, least)
    worst, _, begins, straight = judge(up, near, circles, step=1.0)
    shown = [(round(float(np.degrees(a)), 1), round(float(r), 1)) for a, r in circles]
    return name, search.result.fbest, [round(float(w), 2) for w in worst], shown, round(float(begins), 1), round(float(straight), 1)


def main():
    if len(sys.argv) < 2 or "-h" in sys.argv or "--help" in sys.argv:
        print(__doc__)
        return
    jobs = []
    for text in sys.argv[1:]:
        name, least = text.split("=")
        street, side = name.split("_")
        jobs += [(name, street == "up", side == "near", float(least), seed) for seed in range(16)]
    best = {}
    with Pool(4) as pool:
        for found in pool.imap_unordered(one_search, jobs):
            if found[0] not in best or found[1] < best[found[0]][1]:
                best[found[0]] = found
    for found in best.values():
        print(*found)


if __name__ == "__main__":
    main()
