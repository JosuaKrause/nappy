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
- `pan-cars-share-stretch-in-view.txt`: the share of the pan with a car in view and the longest frame, per seed, on 54
  seeds on the branch and on main, and the five low seeds and two more twice: branch minimum 0.566 (seed 15) and
  mean 0.755 against main's 0.602 and 0.772; seeds 15 and 33 (0.566 and 0.657 against
  main's 0.777) give the same with no narrowing, so the pan's new end point is the cause and not the seating; the file
  says why the number was left alone and gives the figures of the other builds.
- `pan-cars-share.txt`: the share of the pan with a car in view on 26 seeds before and after moving where she
  appears, with the rolls over the whole box: the one side effect found (the pan's end point moved, so the
  seated cars were rolled again; the mean fell from 0.77 to 0.71 and seed 4242 from 0.77 to 0.39), which the
  rolls drawn along the stretch in view mostly remove.

## Source and commands

- Source: branch `game-busy-owl-door-spawn`, the tree of the commit that adds this folder (the sheets, the share and the
  longest frame were taken from the same files, uncommitted). The bursts were each `asked/burst-*` under a run folder
  of `2026-12-11` in the agent's user folder; only the sheets are kept, each frame at a fifth of its size with a caption and a gutter, as a 256-colour PNG.
- Day 2's sheets start the day from the title's press, not from the summary's continue: a rig's `--press`
  does not reach the summary's continue (the rig's input lock empties the action bindings, and the summary
  answers a touch or the bound key), and `--tap` is sent once at the run's start, before any summary. The
  summary's continue into a day that walks the tutorial is covered by the booted case that presses it through
  the viewport (`tests/test_main.gd`, "the summary's continue ... lead her out of her door"); the sheets
  show the same walk, which both ways start at `RunFlow.day_planned`.
- Day 1: `tools/shot.sh <out>.png 12 --seed <seed> --title --press ui_accept 1 --press snapshot_burst 7.3
  --player-view`. Days 2 and 3: `tools/shot.sh <out>.png 7 --seed <seed> --day <day> --title --press
  ui_accept 1 --press snapshot_burst 1.05 --player-view`. A run with no title (`--day 2` alone) plans the day at
  the boot (`RunFlow.day_planned`, which starts the walk), so the walk is over before a burst armed with `--press`
  can begin; the sheets start at the title's press for that reason.
- The sheets: a scratch Pillow script pasting frames 1 to 36 at a fifth of their size in six columns, each labelled "frame N" and set apart by a gutter; the dark-pixel
  count, a scratch numpy script over the same frames.
- The share and the longest frame: `tests/probes/busy_owl_pan_cars.gd`, which boots the game on each seed as the
  booted cars case of `tests/test_main.gd` does; run on this branch and on main.

Left out: the bursts' frames themselves, the runs' logs and the still each `shot.sh` run writes at its end.