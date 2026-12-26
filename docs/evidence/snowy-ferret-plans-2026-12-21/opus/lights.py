"""How often one car alone waits at the main road's lights, for a cycle built four ways (arithmetic, no crowd).

The rule is TrafficSignals' own: junction j's phase is (t + j * travel) mod cycle, the main green first. A car covers
157.5 px a second as driven (the mean of Tuning.CAR_SPEED), waits out a red, and goes on. 400 departures spread over a
cycle, 12 junctions. The amber is the one probe N4 prints for the share of speeds.
"""
SIDE, PACE, EPS = 5.0, 157.5, 1e-6

def trip(apart, amber, cycle, way):
    travel, green = apart / PACE, cycle - SIDE - 2 * amber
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

def line(name, apart, amber, cycle):
    green = cycle - SIDE - 2 * amber
    a, b = trip(apart, amber, cycle, -1), trip(apart, amber, cycle, 1)
    print(f"{name:42s} cycle {cycle:4.1f} main green {green:4.1f} ({green / cycle:.0%}), her wait {cycle - SIDE:4.1f} | "
          f"with the wave {a[0]:4.0%} stopped, {a[1]:4.1f} s a light | against it {b[0]:4.0%}, {b[1]:4.1f} s")

for deep in (320, 368, 416):
    for share, amber in ((1, 2.4), (0.8, 2.9), (0.643, 3.4)):
        apart = (deep + 240) / share
        travel = apart / PACE
        for blocks in (3, 2):
            line(f"{deep} deep, speeds {share}, wave of {blocks}", apart, amber, 2 * blocks * travel)
        line(f"{deep} deep, speeds {share}, green kept at 11.5", apart, amber, 11.53 + SIDE + 2 * amber)
        for part in (0.50, 0.52, 0.5406):
            line(f"{deep} deep, speeds {share}, green {part:.0%} of cycle", apart, amber, (SIDE + 2 * amber) / (1 - part))
