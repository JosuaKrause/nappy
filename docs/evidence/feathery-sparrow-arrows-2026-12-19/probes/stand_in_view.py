"""Where lesson (3)'s dog walker stands on the screen, and whether the gate holds, from the output of
`tests/probes/walk_thoughts_by_seed.gd` run with `WALK_CAMTRACK=1` and `WALK_MODES=HIS`.

    python3 -I stand_in_view.py LABEL OUTPUT.txt[.gz] [OUTPUT.txt ...]

Per walk it reads the probe's `CAMTRACK` lines (her place, the camera's centre, his place, every 0.1 s),
finds the first stretch he does not move (the stand), and works out how much of his drawn box (18x42,
feet at his place) lies in the view (640x360 about the camera's centre) at each tick of it. The gate is
the probe's own `REACHPEAK` (his loudest on her from his thought to her landing) and `WHOLEPEAK` (to the
end of the walk) against the walking decay of 6.0 a second. A walk is "from the top" where he stands above
the camera's centre (he comes down the screen, feet first) and "from the bottom" where he stands below it.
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


def read(paths):
    track = collections.defaultdict(list)
    reach, whole, thought, shows = {}, {}, {}, {}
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
            m = re.match(r"(REACHPEAK|WHOLEPEAK|DOGTHOUGHT|SHOWS) day 1 seed (\d+) \[bare\] \w+: (.*)", line)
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
            else:
                shows[seed] = rest
    return track, reach, whole, thought, shows


def stand_of(rows):
    """The first stretch of half a second or more in which he does not move: its ticks."""
    run, last = [], None
    for t, hx, hy, cx, cy, x, y in rows:
        still = last is not None and abs(x - last[0]) + abs(y - last[1]) < 1e-6
        last = (x, y)
        if still:
            run.append((t, share(cx, cy, x, y), y - cy, ((hx - x) ** 2 + (hy - y) ** 2) ** 0.5))
        elif len(run) >= 5:
            return run
        else:
            run = []
    return run if len(run) >= 5 else []


def spread(values):
    if not values:
        return "none"
    return "median %.1f, least %.1f, most %.1f" % (statistics.median(values), min(values), max(values))


def main():
    label, paths = sys.argv[1], sys.argv[2:]
    track, reach, whole, thought, shows = read(paths)
    print("%s: %d walks, %d land" % (label, len(shows), len(reach)))
    over = sorted(s for s, v in reach.items() if v > DECAY)
    over_whole = sorted(s for s, v in whole.items() if v > DECAY)
    print("  his noise on her over the decay from his thought to her landing: %d walks %s" % (len(over), over[:12]))
    print("  his noise on her over the decay at any tick to the end of the walk: %d walks %s"
          % (len(over_whole), over_whole[:12]))
    cases = collections.Counter(v[0] for v in thought.values())
    print("  his thought's case: %s" % dict(cases))
    stall = []
    for seed, text in shows.items():
        m = re.search(r"walk_past/fine_far/market_stall ([0-9.]+)\.\.([0-9.]+)", text)
        if m:
            stall.append(float(m.group(2)) - float(m.group(1)))
    print("  the stall's thought stands 3.7 s or more on %d of %d walks that have it"
          % (sum(1 for d in stall if d >= 3.69), len(stall)))
    by_side = collections.defaultdict(list)
    none = 0
    for seed, rows in track.items():
        run = stand_of(rows)
        if not run:
            none += 1
            continue
        by_side["from the top" if run[0][2] < 0 else "from the bottom"].append((seed, run))
    print("  walks with no stand found: %d" % none)
    for side in ("from the top", "from the bottom"):
        runs = by_side[side]
        if not runs:
            continue
        print("  %s, %d walks:" % (side, len(runs)))
        print("    share of his box in view when the stand begins: %s" % spread([r[0][1] for _, r in runs]))
        print("    seconds of the stand with the whole of him in view: %s"
              % spread([sum(1 for e in r if e[1] >= 0.999) / 10.0 for _, r in runs]))
        print("    seconds of the stand with under half of him in view: %s"
              % spread([sum(1 for e in r if e[1] < 0.5) / 10.0 for _, r in runs]))
        print("    seconds he stands: %s" % spread([len(r) / 10.0 for _, r in runs]))
        print("    her nearest to him while he stands, px: %s" % spread([min(e[3] for e in r) for _, r in runs]))
        after = [r[0][0] - 0.1 - thought[s][1] for s, r in runs if s in thought]
        print("    the stand begins this long after his thought goes up, s: %s" % spread(after))


main()
