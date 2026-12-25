"""Compares two builds' runs of `tests/probes/halo_replay.gd`: `python3 compare.py <folder>`.

The folder holds `<main|br>-d<day>-r<1|2|3>-drawn.txt` and `-us.csv` (the probe's `HALO_OUT`). For each
day it prints whether all six drawn files are alike, how many frames are played (the frames before her
excitement first stands at 100, when the day is lost and the world stops), how many rims and carets the
played frames and all frames hold, and each run's median of the halo's own time over the played frames.
"""

import csv
import hashlib
import statistics
import sys

if len(sys.argv) != 2 or sys.argv[1] in ("-h", "--help"):
    sys.exit(__doc__)
folder = sys.argv[1]
runs = [(kind, n) for kind in ("main", "br") for n in (1, 2, 3)]
for day in (1, 9):
    drawn = {r: open(f"{folder}/{r[0]}-d{day}-r{r[1]}-drawn.txt", "rb").read() for r in runs}
    digests = {hashlib.sha256(data).hexdigest() for data in drawn.values()}
    lines = drawn["br", 1].decode().splitlines()
    lost = next((int(x.split()[0]) for x in lines if float(x.split()[1]) >= 100.0), None)
    end = lost if lost is not None else 10**9
    played = [x for x in lines if int(x.split()[0]) < end]
    print(f"day {day}: all six drawn files alike: {len(digests) == 1}; lost at tick {lost};"
          f" {len(played)} of {len(lines)} frames played")
    for name, part in (("played", played), ("all", lines)):
        text = "\n".join(part)
        print(f"  {name}: {text.count('rim:')} rims, {text.count('caret:')} carets")
    for kind in ("main", "br"):
        medians = []
        for n in (1, 2, 3):
            with open(f"{folder}/{kind}-d{day}-r{n}-us.csv", newline="") as file:
                times = [int(a["us"]) for a in csv.DictReader(file) if int(a["tick"]) < end]
            medians.append(f"{statistics.median(times) / 1000.0:.2f}")
        print(f"  {kind} median ms a frame, played: {', '.join(medians)}")
