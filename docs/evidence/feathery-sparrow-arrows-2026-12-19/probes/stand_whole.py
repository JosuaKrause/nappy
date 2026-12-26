"""Where lesson (3)'s dog walker stands on the screen and what his noise does to her, by the way he comes,
from the output of `tests/probes/walk_thoughts_by_seed.gd` run with `WALK_CAMTRACK=1` and `WALK_MODES=HIS`.

    python3 -I stand_whole.py LABEL OUTPUT.txt[.gz] [OUTPUT.txt ...]

It reads what `stand_in_view.py` beside it reads, and adds per layout: his loudest on her (`REACHPEAK`, to her
landing; `WHOLEPEAK`, to the end of the walk), the least room between his drawn box (18x42, feet at his place)
and each edge of the view (640x360 about the camera's centre) over the stand, when he was sent against the
probe's seven-tile mark (`DOGSENT`), how long the stall's thought stood, and when his thought went up.
A walk is "from the top" where he stands above the camera's centre and "from the bottom" where below.
"""
import collections
import gzip
import re
import statistics
import sys

VIEW = (640.0, 360.0)
BOX = (18.0, 42.0)
DECAY = 6.0


def lines(path):
    opener = gzip.open if path.endswith(".gz") else open
    with opener(path, "rt", errors="replace") as handle:
        for line in handle:
            yield line.rstrip("\n")


def share(cx, cy, x, y):
    left, right = max(cx - VIEW[0] / 2, x - BOX[0] / 2), min(cx + VIEW[0] / 2, x + BOX[0] / 2)
    top, bottom = max(cy - VIEW[1] / 2, y - BOX[1]), min(cy + VIEW[1] / 2, y)
    return max(0.0, right - left) * max(0.0, bottom - top) / (BOX[0] * BOX[1])


def room(cx, cy, x, y):
    """The least px between his box and an edge of the view (negative: that much of him is past it)."""
    return min(x - BOX[0] / 2 - (cx - VIEW[0] / 2), cx + VIEW[0] / 2 - (x + BOX[0] / 2),
               y - BOX[1] - (cy - VIEW[1] / 2), cy + VIEW[1] / 2 - y)


def read(paths):
    track = collections.defaultdict(list)
    reach, whole, thought, shows, sent = {}, {}, {}, {}, {}
    for path in paths:
        for line in lines(path):
            m = re.match(r"CAMTRACK seed (\d+) ([\d.]+) her (\S+) (\S+) cam (\S+) (\S+) dog (\S+) (\S+)", line)
            if m:
                try:
                    values = [float(m.group(i)) for i in range(2, 9)]
                except ValueError:
                    continue
                if abs(values[5]) < 1e8:
                    track[int(m.group(1))].append(values)
                continue
            m = re.match(r"(REACHPEAK|WHOLEPEAK|DOGTHOUGHT|SHOWS|DOGSENT) day 1 seed (\d+) \[bare\] \w+: (.*)", line)
            if not m:
                continue
            kind, seed, rest = m.group(1), int(m.group(2)), m.group(3)
            if kind == "REACHPEAK":
                reach[seed] = float(re.search(r"landing ([0-9.]+) a second", rest).group(1))
            elif kind == "WHOLEPEAK":
                whole[seed] = float(re.search(r"walk ([0-9.]+) a second", rest).group(1))
            elif kind == "DOGTHOUGHT":
                mm = re.match(r"(\S+) at ([0-9.]+), he is (\d+) px away", rest)
                thought[seed] = (mm.group(1), float(mm.group(2)), int(mm.group(3)))
            elif kind == "DOGSENT":
                mm = re.search(r"at ([0-9.]+) he is created.*mark (-?[0-9.]+) late (-?[0-9.]+) past (-?[0-9.]+)", rest)
                sent[seed] = tuple(float(mm.group(i)) for i in range(1, 5))
            else:
                shows[seed] = rest
    return track, reach, whole, thought, shows, sent


def stand_of(rows):
    """The first stretch of half a second or more in which he does not move: its ticks."""
    run, last = [], None
    for t, hx, hy, cx, cy, x, y in rows:
        still = last is not None and abs(x - last[0]) + abs(y - last[1]) < 1e-6
        last = (x, y)
        if still:
            run.append((t, share(cx, cy, x, y), y - cy, ((hx - x) ** 2 + (hy - y) ** 2) ** 0.5,
                        room(cx, cy, x, y), abs(hx - x), y - hy))
        elif len(run) >= 5:
            return run
        else:
            run = []
    return run if len(run) >= 5 else []


def side_of(rows):
    """Which way he comes, from his first two places: up the screen is "from the bottom"."""
    if len(rows) < 2:
        return None
    return "from the bottom" if rows[1][6] < rows[0][6] else "from the top"


def spread(values):
    if not values:
        return "none"
    return "median %.1f, least %.1f, most %.1f" % (statistics.median(values), min(values), max(values))


def main():
    label, paths = sys.argv[1], sys.argv[2:]
    track, reach, whole, thought, shows, sent = read(paths)
    print("%s: %d walks, %d land" % (label, len(shows), len(reach)))
    stall = {}
    for seed, text in shows.items():
        m = re.search(r"walk_past/fine_far/market_stall ([0-9.]+)\.\.([0-9.]+)", text)
        if m:
            stall[seed] = float(m.group(2)) - float(m.group(1))
    by_side = collections.defaultdict(list)
    for seed, rows in track.items():
        side = side_of(rows)
        if side:
            by_side[side].append(seed)
    for side in ("from the top", "from the bottom"):
        seeds = sorted(by_side[side])
        if not seeds:
            continue
        print("  %s, %d walks:" % (side, len(seeds)))
        over = [s for s in seeds if reach.get(s, 0.0) > DECAY]
        over_whole = [s for s in seeds if whole.get(s, 0.0) > DECAY]
        never = [s for s in seeds if s not in reach]
        print("    never landed: %d %s" % (len(never), never[:12]))
        print("    his noise on her over the decay, thought to landing: %d %s; the loudest: %s"
              % (len(over), over[:12], spread([reach[s] for s in seeds if s in reach])))
        print("    his noise on her over the decay, thought to the end of the walk: %d %s; the loudest: %s"
              % (len(over_whole), over_whole[:12], spread([whole[s] for s in seeds if s in whole])))
        cases = collections.Counter(thought[s][0] for s in seeds if s in thought)
        print("    his thought's case: %s; goes up at second: %s" % (dict(cases), spread([thought[s][1] for s in seeds if s in thought])))
        has = [stall[s] for s in seeds if s in stall]
        short = [s for s in seeds if s in stall and stall[s] < 3.69]
        print("    the stall's thought stands 3.7 s or more on %d of %d walks that have it; short on %s; it stands: %s"
              % (len(has) - len(short), len(has), short, spread(has)))
        print("    sent this long after the seven-tile mark, s: %s; no mark before the send: %d"
              % (spread([sent[s][2] for s in seeds if s in sent and sent[s][1] >= 0.0]),
                 sum(1 for s in seeds if s in sent and sent[s][1] < 0.0)))
        print("    created this many px past the far end of his street: %s" % spread([sent[s][3] for s in seeds if s in sent]))
        runs = [(s, stand_of(track[s])) for s in seeds]
        none = [s for s, r in runs if not r]
        runs = [(s, r) for s, r in runs if r]
        print("    walks with no stand found: %d %s" % (len(none), none[:12]))
        if not runs:
            continue
        print("    share of his box in view when the stand begins: %s" % spread([r[0][1] for _, r in runs]))
        print("    seconds of the stand with the whole of him in view: %s"
              % spread([sum(1 for e in r if e[1] >= 0.999) / 10.0 for _, r in runs]))
        print("    least room between his box and the view's edge over the stand, px: %s"
              % spread([min(e[4] for e in r) for _, r in runs]))
        print("    seconds he stands: %s" % spread([len(r) / 10.0 for _, r in runs]))
        print("    her nearest to him while he stands, px: %s" % spread([min(e[3] for e in r) for _, r in runs]))
        nearest_all = []
        for s, _ in runs:
            nearest_all.append(min(((hx - x) ** 2 + (hy - y) ** 2) ** 0.5 for _, hx, hy, _, _, x, y in track[s]))
        print("    her nearest to him on the whole walk, px: %s" % spread(nearest_all))
        after = [r[0][0] - 0.1 - thought[s][1] for s, r in runs if s in thought]
        print("    the stand begins this long after his thought goes up, s: %s" % spread(after))
        print("    his feet this far from her street's line when the stand begins (down the screen positive), px: %s"
              % spread([r[0][6] for _, r in runs]))


main()
