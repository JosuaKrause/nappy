"""The crowd cut counted against two lines: the record's 25 ms and the 60 Hz refresh's 16.7 ms.

Reads the same folders as analyze.py and prints, by the machine's load stratum and by day group, how many
frames are over each line, how many a crowd bucket cut by 5, 10 and 20 percent takes under it (plain
arithmetic: the frame is the sum of its buckets and nothing else moves), the median overshoot of the frames
that the 20 percent cut removes, how many frames over 33.3 ms (two refreshes) there are and how many of them
the cut removes, and the three groups the rig's exclusion leaves out.

  python3 lines.py RESULTS_DIR [RESULTS_DIR ...]
"""

import statistics
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import analyze  # noqa: E402

LINES = [("25 ms (the record's line)", 25000), ("16.7 ms (one refresh at 60 Hz)", 16667)]
STRATA = [("under 0.65", 0.0, 0.65), ("0.65 to 1.5", 0.65, 1.5), ("over 1.5", 1.5, 1000.0), ("all", 0.0, 1000.0)]
DAYS = [("days 1 and 3 (234 agents)", {1, 3}), ("days 8, 12 and 14", {8, 12, 14}),
        ("every day", {1, 3, 8, 12, 14})]


def main():
    if len(sys.argv) < 2 or sys.argv[1] in ("-h", "--help"):
        sys.exit(__doc__)
    runs = analyze.load_runs(sys.argv[1:], "windowed")
    print("# The crowd's cut against two lines\n")
    print("Frames left out as the rig's, and each day's first second, are not counted (as in analyze.py's rankings).\n")
    ranked = analyze.split(runs)[1]
    for line_name, line in LINES:
        print(f"## Line: {line_name}\n")
        print("| load per core | days | frames | over the line | % | crowd -5% removes | -10% | -20% | "
              "median overshoot of the frames -20% removes (ms) | frames over 33.3 ms | of them -20% removes |")
        print("|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|")
        for stratum, low, high in STRATA:
            members = [r for r in ranked if low <= analyze.run_load(r) < high]
            for day_name, days in DAYS:
                frames = [f for r in members if r["entry"]["day"] in days for f in r["frames"] if not f["rigged"]]
                if not frames:
                    continue
                over = [f for f in frames if f["length"] > line]
                cells = []
                for cut in (0.05, 0.10, 0.20):
                    kept = [f for f in over if f["length"] - cut * f["crowd"] > line]
                    cells.append(f"{100 * (1 - len(kept) / max(1, len(over))):.0f}%")
                removed = [f for f in over if f["length"] - 0.2 * f["crowd"] <= line]
                med = statistics.median(f["length"] - line for f in removed) / 1000 if removed else float("nan")
                long = [f for f in over if f["length"] > 33333]
                long_removed = [f for f in long if f["length"] - 0.2 * f["crowd"] <= line]
                print(f"| {stratum} | {day_name} | {len(frames)} | {len(over)} | "
                      f"{100 * len(over) / len(frames):.1f} | {' | '.join(cells)} | {med:.2f} | "
                      f"{len(long)} | {len(long_removed)} |")
        print()
    print("## The rig's exclusion, by group (every load)\n")
    rigged = [f for run in runs for f in run["frames"] if f["rigged"]]
    own = [f for f in rigged if f["rig"] >= 30000]
    rest = [f for f in rigged if f["rig"] < 30000]
    catch = [f for f in rest if f["steps"] >= 2]
    single = [f for f in rest if f["steps"] < 2]
    slow = lambda group: sum(1 for f in group if f["length"] > 25000)
    print("| group | frames | over 25 ms |")
    print("|---|---:|---:|")
    print(f"| the rig's own frames (rig 30 ms or more) | {len(own)} | {slow(own)} |")
    print(f"| the next three, two or more physics steps (catch-up) | {len(catch)} | {slow(catch)} |")
    print(f"| the next three, one step or none | {len(single)} | {slow(single)} |")
    print(f"| all | {len(rigged)} | {slow(rigged)} |")


if __name__ == "__main__":
    main()
