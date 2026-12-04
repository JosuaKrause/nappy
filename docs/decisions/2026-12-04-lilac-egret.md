# lilac-egret — The crowd-yields probe leaves its signal connections behind · 2026-12-04

The entry (filed 2026-11-22 by the builder of pull request 1631) said `tests/probes/minty_quail_crowd_yields.gd`
exits 1 on main: the suite runner reports shared state left changed on three `EventBus` signals
(`car_near_miss`, `crowd_bumped`, `hard_fail_triggered`), each keeping the probe's anonymous lambda, since the
probe connected lambdas and never disconnected them. The probe's own output was complete.

## What was built

- **`minty_quail_crowd_yields`.** The three counts (horns, bumps, car strikes) are read by named methods
  (`_on_horn`, `_on_bump`, `_on_hard_fail`). `run()` connects them, hands the runs to `_the_runs()`, and
  disconnects them when it returns. The probe has no early return and GDScript has no `finally`, so the
  disconnects follow the body whichever way the body ends.
- **`minty_quail_crowd_cadence`.** It connected the same three lambdas and left them the same way (it counts
  its figures through the yields probe's `Meeting`, handed no probe, but keeps its own horn, bump and strike
  counts). It is fixed the same way, since the entry's defect is the pattern and not the one file.
- **The check that fails on the leak** is the runner's own shared-state check, which reported the three
  `LEAK` and three `FAIL` lines before and reports none after; no second check was written.

- **The lilac-pelican item.** `docs/todo/2026-11-12-lilac-pelican/crowd-probes-connections.md` described the
  same leak in both crowd probes and is answered by this fix; it is deleted, and the other lilac-pelican items
  stay.

## Measured

`tools/test.sh probes/minty_quail_crowd_yields.gd` exited 1 with three LEAK and three FAIL lines before the
change and 0 with one check and no failures after. The twenty-two `CROWD_YIELDS_JSON` lines are the same before
and after, byte for byte, once the field `crowd_tick_usec` (a wall-clock time) is left out.
`minty_quail_crowd_cadence.gd` (one seed, one frame rate) runs and passes.

## Open to the player's overturn

The cadence probe was fixed with it though the entry names one file. Disconnecting after the body, and not in
a scope guard, is the plainest form this language has.
