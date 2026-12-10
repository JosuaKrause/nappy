#!/usr/bin/env python3
"""Steady stretches of the camera's lead, from the TICKLEAD lines of tick-lead-print.patch.

    git apply tick-lead-print.patch      (in a checkout of the revision the README names)
    TICK_LEAD=1 tools/shot.sh /tmp/lead.png 14 --seed 5152 --day 1 \\
        --walk 1.7w1.6s4.9w3.5s1.4w9.8s --player-view > lead-windowed.txt
    python3 lead.py lead-windowed.txt

Each TICKLEAD line is a physics tick, then the camera's tick place minus the stroller's place (x, y, world px).
A steady stretch is 40 or more ticks over which neither component strays more than 0.5 px from its first value; the
script prints each stretch's first tick, length and mean x and y. Walking west the lead is about -27.9 on x,
walking south about 14.0 on y (the look-ahead of 46 px, trailed by the camera's smoothing and the tick-behind
place; squashed on y by Stroller.OBLIQUE_Y).
"""

import sys


def main(path: str) -> None:
    ticks = []
    for text in open(path):
        parts = text.split()
        if len(parts) == 4 and parts[0] == "TICKLEAD":
            ticks.append((int(parts[1]), float(parts[2]), float(parts[3])))
    start = 0
    for i in range(1, len(ticks) + 1):
        first = ticks[start]
        if i < len(ticks) and abs(ticks[i][1] - first[1]) <= 0.5 and abs(ticks[i][2] - first[2]) <= 0.5:
            continue
        run = ticks[start:i]
        if len(run) >= 40:
            xs = sum(t[1] for t in run) / len(run)
            ys = sum(t[2] for t in run) / len(run)
            print(f"tick {run[0][0]} for {len(run)} ticks: x {xs:.2f} y {ys:.2f}")
        start = i


if __name__ == "__main__":
    main(sys.argv[1])
