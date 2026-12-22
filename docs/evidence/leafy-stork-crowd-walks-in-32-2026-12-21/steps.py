"""Compares the ground each walker of a running game covered with the ground their legs stepped, from what `steps.gd` wrote.

    uv run --with numpy python steps.py FILE...

A walker's legs should step what the ground they covered in a tick comes to along the way they are drawn facing. It prints,
for each file, the ticks looked at, those in which the two differ by more than 0.6 px, how far a picture goes on in a tick
(of the 32), what the legs did of somebody held in place, and how quick the quickest steps are.
"""

import argparse
import itertools
import json

import numpy as np

TICK, WHO, X, Y, STEPPED, SECTOR, PICTURE, SEEN, ASKED_X, ASKED_Y = range(10)
STANDS, PICTURES, CYCLE, RATE, PLAIN_WALK = 32, 32, 34.907, 30, 2.35


def runs(flags):
    """The stretches of true in `flags`, as slices."""
    at = 0
    for value, group in itertools.groupby(flags):
        length = len(list(group))
        if value:
            yield slice(at, at + length)
        at += length


def read(path):
    rows = np.fromfile(path, dtype="<f4").reshape(-1, 10)
    told = {"walking and standing ticks": 0, "stepped other than covered": 0, "ran on the spot, ticks": 0, "stepped back, ticks": 0}
    jump, off, held, soonest, quick, third = 0.0, 0.0, 0, 10**9, [], 0.0
    for who in np.unique(rows[:, WHO]):
        mine = rows[rows[:, WHO] == who]
        covered, now = np.diff(mine[:, [X, Y]], axis=0), mine[1:]
        far = np.hypot(*covered.T)
        # Not the tick somebody is put elsewhere, back in at the field's edge or into a hut or out of it: no step or push is 8 px.
        there = (now[:, SEEN] > 0) & (mine[:-1, SEEN] > 0) & (far < 8)
        faced = mine[:-1, SECTOR] * np.pi / 4
        along = (covered * np.stack([np.cos(faced), np.sin(faced)], 1)).sum(1)
        stepped, stands = now[:, STEPPED], now[:, PICTURE] == STANDS
        told["walking and standing ticks"] += int(there.sum())
        told["stepped other than covered"] += int((there & ~stands & (np.minimum(abs(along - stepped), abs(far - stepped)) > 0.6)).sum())
        told["ran on the spot, ticks"] += int((there & ~stands & (far < 0.05) & (abs(stepped) > 0.15)).sum())
        told["stepped back, ticks"] += int((there & (stepped < -0.15)).sum())
        asked = np.hypot(now[:, ASKED_X], now[:, ASKED_Y]) > 5
        held += sum(1 for run in runs(there & asked & (far < 0.05)) if run.stop - run.start > 6)
        walks = there & ~stands & (mine[:-1, PICTURE] != STANDS)
        on = (now[:, PICTURE] - mine[:-1, PICTURE] + PICTURES / 2) % PICTURES - PICTURES / 2
        jump = max(jump, float(abs(on[walks]).max(initial=0)))
        off = max(off, float(abs((on - along / CYCLE * PICTURES)[walks]).max(initial=0)))
        # Between putting both feet down while held and walking on.
        turns = np.flatnonzero(np.diff(stands.astype(int)) == 1)
        soonest = min(soonest, int(np.diff(turns).min(initial=soonest)))
        pace = np.where(there, abs(stepped), 0.0) * RATE / CYCLE
        third = max(third, float(np.convolve(pace, np.ones(10) / 10, "valid").max()))
        quick += [(run.stop - run.start, float(pace[run].mean())) for run in runs(pace > PLAIN_WALK) if run.stop - run.start >= 5]
    lengths, paces = np.array([q[0] for q in quick]) / RATE, np.array([q[1] for q in quick])
    return told | {
        "times somebody was held for more than a fifth of a second": held,
        "pictures gone on in a tick, at most": round(jump, 2),
        "of them more than the covered ground asks, at most": round(off, 2),
        "ticks from one standing to the next, at least": soonest,
        "quicker than a plain walk": {
            "stretches": len(quick),
            "seconds, middle and most": [round(float(np.median(lengths)), 2), round(float(lengths.max()), 2)],
            "cycles a second, least, middle and most": [round(float(v), 2) for v in (paces.min(), np.median(paces), paces.max())],
        },
        "cycles a second over a third of a second, at most": round(third, 2),
    }


def main():
    parser = argparse.ArgumentParser(prog="steps.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("files", nargs="+", help="what steps.gd wrote")
    for path in parser.parse_args().files:
        print(path, json.dumps(read(path), indent=1))


if __name__ == "__main__":
    main()
