# busy-owl: she appears below her door, centred, and the game walks her out on days 1 and 2 (2026-12-11)

**The claim.** On every day she is put down just below her front door, centred under it, facing south,
and the camera is centred on that spot before she is shown (inbox #2099 and #2101 in tiny-swan). On days
1 and 2 the game then leads her straight down onto the sidewalk and turns her to the way the route goes
before the first press is hers. The six sheets are bursts from the door's opening (day 1) or the press
that starts the day (days 2 and 3), to a second or so after she has stopped, on two seeds each. No frame
shows black ground (`no-black-ground.txt`).

**Limits.** One desktop window of 1280x720, one run per sheet, no touch and no portrait phone. A burst is
twelve frames a second over three seconds, so it cannot show a single drawn frame, only that nothing
jumps between its frames; the booted test `tests/test_main.gd` (which also continues the summary through a real touch and checks the walk starts) measures the hand-back frame itself (0.0
px) and that the view is centred on where she appears. Nobody pressed a key in any run, so "before the
player gains control" is shown by the game's own walk only; day 3 shows her appearing and standing, as no
walk runs there. Pop-in is judged by eye on the sheets and by the dark-pixel count; it is no proof about
every seed.

## What each file is

- `d1-seed4242-burst-frames-1-36.png`, `d1-seed166299-burst-frames-1-36.png`: day 1, the burst from
  7.3 s after the run starts (the title pressed at 1 s): the door opens, she appears on the stairs below
  it, centred, the view centred on her; the door shuts; she walks down and turns, west on seed 4242 and
  east on seed 166299, the view following.
- `d2-seed4242-burst-frames-1-36.png`, `d2-seed166299-burst-frames-1-36.png`: day 2, from the press that
  starts it: the same walk and turn, with no opening shot.
- `d3-seed4242-burst-frames-1-36.png`, `d3-seed166299-burst-frames-1-36.png`: day 3: she stands where she
  appeared, facing south, below the door; no walk.
- `no-black-ground.txt`: the dark-pixel count behind "no black ground".
- `pan-cars-share-400-tries.txt`: the same measure after `Crowd.SHOT_CAR_TRIES` went from 60 to 400, on 54 seeds:
  minimum 0.68, mean 0.75, seed 4242 0.74.
- `pan-cars-share.txt`: the share of the pan with a car in view, before and after, on 26 seeds: the one
  side effect found (the pan's end point moved, so the seated cars were rolled again; the mean fell from
  0.77 to 0.71 and seed 4242 from 0.77 to 0.39).

## Source and commands

- Source: branch `game-busy-owl-door-spawn`, the tree of the commit "[game] busy-owl: the walk starts where every
  day 1 or 2 begins, the way-to-park thought counts from control, the pan's cars, the title view" (the sheets were
  taken a moment before it was committed, from the same files). The bursts were each `asked/burst-*` under the
  run folders `rig-040425-seed4242`, `rig-040443-seed166299`, `rig-040500-seed4242`, `rig-040513-seed166299`, `rig-040525-seed4242`, `rig-040537-seed166299` of `2026-12-11` in the agent's user folder; only the
  sheets are kept, each frame at a fifth of its size.
- Day 2's sheets start the day from the title's press, not from the summary's continue: a rig's `--press`
  does not reach the summary's continue (the rig's input lock empties the action bindings, and the summary
  answers a touch or the bound key), and `--tap` is sent once at the run's start, before any summary. The
  summary's continue into a day that walks the tutorial is covered by the booted case that presses it through
  the viewport (`tests/test_main.gd`, "the summary's continue ... lead her out of her door"); the sheets
  show the same walk, which both ways start at `RunFlow.day_planned`.
- Day 1: `tools/shot.sh <out>.png 12 --seed <seed> --title --press ui_accept 1 --press snapshot_burst 7.3
  --player-view`. Days 2 and 3: `tools/shot.sh <out>.png 7 --seed <seed> --day <day> --title --press
  ui_accept 1 --press snapshot_burst 1.05 --player-view`. A run with no title (`--day 2` alone) starts the
  day without the walk: that dev path engages the day itself and never reaches `Main._engage_the_day()`,
  where the walk starts.
- The sheets: a scratch Pillow script pasting frames 1 to 36 at 0.22 scale in six columns; the dark-pixel
  count, a scratch numpy script over the same frames.
- The share: a scratch suite booting the game on each seed as the booted cars case of `tests/test_main.gd`
  does and counting the frames after the shot's rest with a car in the shot camera's view, run on this
  branch and on its base.

Left out: the bursts' frames themselves, the runs' logs and the still each `shot.sh` run writes at its end.