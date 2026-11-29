# The thought bubbles' signs: the look sheet, and the bubbles in play (speckled-egret, pull request A)

## The look sheet, before any game code

`probe/look-sheet.png` fits every picture and sign by the bubble's rule into the 66x46 frame at 4 times
its size, from the baked pages of the branch, and `probe/look-compare.png` sets the wider frame's 28 pixel
box beside a sign against the 18 pixels the old paper would leave. **It is a Python re-statement of the
fit rule (`probe/look-sheet.py`, run from the repository root after `tools/bake-atlases.sh`), not a
capture of the game**: it is for judging the pictures and signs as files. What it settled:

- the wider frame keeps the six approved pictures at their old size (34x20 alone) and gives a wide
  barrier 28 pixels beside a sign where the old paper left 18 (a skip at 0.64 against 0.41, the moving
  van at 0.43 against 0.40 with its middle only);
- the first noise sign, drawn on the mast's own spacing, ran its three arcs together at 12x20; the arcs are
  spaced 3.4 pixels apart and the backing narrowed, so the three read apart;
- the chalk mark alone in the outline's ink at one pass of the chalk's own opacity is faint (the first
  of the three chalk cells); laid twice and fitted by its drawing and a pixel of margin (26x26 of its
  32x32 region, scale 0.77 against 0.62) it reads as the same crossed circle beside the "?".
  The cell of "chalk white, ink edge" is the design's named alternative, shown roughly (a thresholded
  edge), not as it would be drawn.

## The bubbles in play, all eight, in the wider frame

**Claim.** Each of the eight thought bubbles goes up over her in the game on a real walk in the 66x46 cloud:
the two that carry a sign show it beside the picture (the chalk mark with its "?", the pigeon with the
sound lines), the six that carry none stand alone at their old size.

**Limits.** These are a rig's walks under `--invincible`, so the run log's clock reads 0.0 and timing is
read from each `burst.json`. The pictures are one run's: seed 4242's streets, the crowd and the events it
placed. **The walk-wide bubble is shown beside an event (the pigeon flock), not beside a crowd body:**
seed 4242's day 3 puts the pigeons first, and no walk found a crowd body that carried the amber caret
first (the record names the search). Turn back is shown against a road closure's barrier and its sign,
because the walk of the earlier captures no longer ends against a day-1 seal; day 2's is the market
stall, the look-ahead's. The use-the-crosswalk and cross-the-street bubbles still show the crosswalk
tile two by two (the next items redraw them). Each walk was first run headless (`--frame-trace` with
`--walk`, no window) and its run log read for the `cue` line and for `blocked` lines (none); the windowed
runs are one at a time, no window raised, each ended by `--quit-when-still 2`. The kept frames are
re-saved as 256-colour PNGs (`PIL` median cut, no dither), which is not the game's output.

**Source.** Branch `feature-speckled-egret-signs`, revision 0f9b0fc31 (the code of this pull request, before its
docs and these captures), windowed, seed 4242, `--invincible`, 1280x720.

**Folders.** Each folder holds the frames named, its `burst.json` (the kept frames' times) and
`run-log-excerpt.txt`: the `day`, `start`, `cue`, `path`, `cross`, `closure` and `still` lines of the run
log, whose first line is the run folder's original name under `user://telemetry/2026-11-29/`.

- `chalk_mark/`: day 6, the mark in the alley south of her: the mark alone in ink beside the "?" over her head, the same crossed circle in chalk on the alley floor at the foot of the picture. Run `rig-025932-seed4242-v0.30.0-rc.11-21-g0f9b0fc31`. `tools/shot.sh out.png 13 --seed 4242 --day 6 --invincible --walk 0.4@180@8p --press snapshot_burst 0.2 --quit-when-still 2`; frames 4 at 0.9 s and 12 at 2.2 s.
- `walk_wide/`: day 3, west: the pigeon with the three amber sound lines beside it, the flock in its halo in the street. Run `rig-030144-seed4242-v0.30.0-rc.11-21-g0f9b0fc31`. `tools/shot.sh out.png 14 --seed 4242 --day 3 --invincible --force construction 1 --walk 12@270@ --press snapshot_burst 0.3 --quit-when-still 2`; frames 6 at 0.9 s and 12 at 1.8 s.
- `way_to_park/`: day 1, the park tree as play starts: a picture alone, at its old size in the wider cloud. Run `rig-030003-seed4242-v0.30.0-rc.11-21-g0f9b0fc31`. `tools/shot.sh out.png 8 --seed 4242 --invincible --walk 4@90@ --press snapshot_burst 1 --quit-when-still 2`; frames 1 at 0.0 s and 10 at 1.4 s.
- `back_to_route/`: day 1, east then north off the route: the park tree alone. Run `rig-030019-seed4242-v0.30.0-rc.11-21-g0f9b0fc31`. `tools/shot.sh out.png 13 --seed 4242 --invincible --walk 3@90@6@0@ --press snapshot_burst 4 --quit-when-still 2`; frames 4 at 0.5 s and 12 at 1.7 s.
- `use_zebra/`: day 1, south into the carriageway away from the stripes: the crosswalk tile, two by two, alone. Run `rig-030046-seed4242-v0.30.0-rc.11-21-g0f9b0fc31`. `tools/shot.sh out.png 9 --seed 4242 --invincible --walk 1@180@4@270@ --press snapshot_burst 0.5 --quit-when-still 2`; frames 1 at 0.1 s and 9 at 1.5 s.
- `turn_back/`: day 1, east along the street to the roadworks on h(8,6): the closure's barrier panels with their closed sign, alone. Run `rig-030416-seed4242-v0.30.0-rc.11-21-g0f9b0fc31`. `tools/shot.sh out.png 20 --seed 4242 --invincible --walk 1.5@160@22@90@ --press snapshot_burst 14.8 --quit-when-still 2`; frames 2 at 0.1 s and 9 at 1.0 s.
- `turn_back_day2/`: day 2, west along the doorstep street: the market stall that shuts the street, alone. Taken before main's change that makes the bubble wait for the press on every day (the look-ahead of four tiles is gone there): it shows the picture, and its timing is not this capture's claim. Run `rig-030159-seed4242-v0.30.0-rc.11-21-g0f9b0fc31`. `tools/shot.sh out.png 10 --seed 4242 --day 2 --invincible --walk 14@270@ --press snapshot_burst 3 --quit-when-still 2`; frames 9 at 0.9 s and 17 at 1.9 s.
- `cross_street/`: day 3, west past the delivery van: the crosswalk tile, two by two, alone (frames 1 to 6 of the burst, not kept, are the pigeons' bubble). Run `rig-030128-seed4242-v0.30.0-rc.11-21-g0f9b0fc31`. `tools/shot.sh out.png 16 --seed 4242 --day 3 --invincible --force construction 1 --walk 12@270@ --press snapshot_burst 3 --quit-when-still 2`; frames 8 at 1.1 s and 12 at 1.8 s.
- `walk_through_hut/`: day 9, east: the checkpoint hut she may walk through, alone. Run `rig-030213-seed4242-v0.30.0-rc.11-21-g0f9b0fc31`. `tools/shot.sh out.png 14 --seed 4242 --day 9 --invincible --walk 10@90@ --press snapshot_burst 3 --quit-when-still 2`; frames 5 at 0.4 s and 17 at 1.6 s.

**Kept**, and why: two frames of each burst that have the bubble up (the claim), each `burst.json` and
excerpt (provenance and timing), the look sheet and its scripts (how it was made). The rest of each burst
and each run's boot output stay in scratch space.