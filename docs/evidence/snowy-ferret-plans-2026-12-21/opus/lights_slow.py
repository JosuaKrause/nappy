"""The joint plan's lights for a car of its own pace, the slowest and the fastest, and with a second lost at each start
(arithmetic, one car alone). Cars cruise at 130 to 185 px a second as driven (Tuning.CAR_SPEED); the offsets are set for
157.5. "joint" is plan.md 2.1's floor (two blocks' drive at 157.5 and 0.5 s); "slowest" is one block at 157.5 and one at
130, and 0.5 s."""
import math
SIDE, MEAN, EPS, SHARE = 5.0, 157.5, 1e-6, 0.540625

def amber(box):
    return math.ceil(((130.0 * 130.0 / 640.0 + box + 26.0) / 130.0 + 0.11) * 10.0 - 1e-9) / 10.0

def against(apart, green, cycle, pace, start_loss):
    offset, travel = apart / MEAN, apart / pace
    stops = delay = 0.0
    for start in range(400):
        t, j = cycle * start / 400, 0
        for _ in range(12):
            j += 1
            t += travel
            phase = (t + j * offset + EPS) % cycle
            if phase >= green:
                stops += 1
                delay += cycle - phase
                t += cycle - phase + start_loss
    return f"{stops / 4800:4.0%} {delay / 4800:4.1f}s"

for deep in (320, 368, 416):
    for share in (1.0, 0.8, 0.643, 0.5, 0.4):
        apart, am = (deep + 240) / share, amber(240 / share)
        rest = SIDE + 2 * am
        by_share = rest * SHARE / (1 - SHARE)
        for name, floor in (("joint", 2 * apart / MEAN + 0.5), ("slowest", apart / MEAN + apart / 130 + 0.5)):
            green = max(by_share, floor)
            cycle = green + rest
            print(f"{deep} {share:5} {name:8s} green {green:4.1f} cycle {cycle:4.1f} wait {cycle - SIDE:4.1f} | against the wave: "
                  + ", ".join(f"at {p} {against(apart, green, cycle, p, 0)}" for p in (130, 145, 157.5, 185))
                  + f" | half a second lost at each start: at 157.5 {against(apart, green, cycle, 157.5, 0.5)}")
