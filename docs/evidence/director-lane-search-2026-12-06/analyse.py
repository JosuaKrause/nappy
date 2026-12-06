"""Prints the medians of runs.csv per city and side: the owed step's p99, its worst tick and its sum
over the 600 timed ticks, and whether every run of a city has one digest. Run: python3 -I analyse.py runs.csv"""
import csv
import statistics
import sys

rows = list(csv.DictReader(open(sys.argv[1])))
cities = sorted({(int(r["seed"]), int(r["day"])) for r in rows})
print("city | side | runs | p99 us (min..max) | worst tick us | sum over window us | ticks over 1 ms")
for seed, day in cities:
    digests = {r["digest_prefix"] for r in rows if (int(r["seed"]), int(r["day"])) == (seed, day)}
    for side in ("before", "after"):
        sel = [r for r in rows if (int(r["seed"]), int(r["day"])) == (seed, day) and r["side"] == side]

        def med(key: str) -> int:
            return int(statistics.median(int(r[key]) for r in sel))

        p99 = [int(r["owed_p99_us"]) for r in sel]
        print(f"seed {seed} day {day} | {side} | {len(sel)} | {med('owed_p99_us')} ({min(p99)}..{max(p99)})"
              f" | {med('owed_max_us')} | {med('owed_sum_us')} | {med('ticks_over_1ms')}")
    print(f"  digests over both sides: {len(digests)} ({', '.join(sorted(digests))})")
