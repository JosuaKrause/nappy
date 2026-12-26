"""The lights' cycle built three ways, for the joint plan (arithmetic, no crowd, no game run).

The junction rule is TrafficSignals' own, as opus/lights.py has it: junction j's phase is
(t + j * travel) mod cycle, the main green first. One car alone covers 157.5 px a second as driven
(the mean of Tuning.CAR_SPEED), waits out a red and goes on: 400 departures spread over a cycle,
12 junctions. The amber is Tuning.signal_amber_seconds() of the box as driven (240 px over the share).

  kept     the cycle keeps the flip's 21.33 s (critique-of-opus-by-fable.md, (b) 5)
  share    the main green keeps 0.540625 of the cycle (critique-of-fable-by-opus.md, a3)
  joint    the main green is the larger of that share's and two blocks' drive with SPARE over it
"""
import math

SIDE, PACE, EPS, SHARE, SPARE = 5.0, 157.5, 1e-6, 0.540625, 0.5


def amber(box):
    return math.ceil(((130.0 * 130.0 / 640.0 + box + 26.0) / 130.0 + 0.11) * 10.0 - 1e-9) / 10.0


def trip(travel, green, cycle, way):
    stops = delay = 0.0
    for start in range(400):
        t, j = cycle * start / 400, 0
        for _ in range(12):
            j += way
            t += travel
            phase = (t + j * travel + EPS) % cycle
            if phase >= green:
                stops += 1
                delay += cycle - phase
                t += cycle - phase
    return stops / 4800, delay / 4800


def line(name, travel, am, green):
    cycle = green + SIDE + 2 * am
    a, b = trip(travel, green, cycle, -1), trip(travel, green, cycle, 1)
    print(f"  {name:6s} cycle {cycle:4.1f}  main green {green:4.1f} ({green / cycle:3.0%})  her wait {cycle - SIDE:4.1f}"
          f"  | with the wave {a[1]:4.1f} s a light | against it {b[0]:4.0%} stopped, {b[1]:4.1f} s a light")


for deep in (320, 416):
    for share in (1.0, 0.8, 0.643, 0.4):
        apart, am = (deep + 240) / share, amber(240 / share)
        travel = apart / PACE
        rest = SIDE + 2 * am
        by_share = rest * SHARE / (1 - SHARE)
        print(f"{deep} deep, speeds {share}: amber {am:.1f} s, two blocks' drive {2 * travel:4.1f} s")
        line("kept", travel, am, 64.0 / 3.0 - rest)
        line("share", travel, am, by_share)
        line("joint", travel, am, max(by_share, 2 * travel + SPARE))
