# The crosswalk between its curbs, and the arrow laid on it, in play (speckled-egret)

**Claim.** The two crosswalk bubbles show the crosswalk between its two curbs, laid the way the street runs on the screen, and
cross the street lays a blue arrow on the stripes pointing across to the far sidewalk. The look sheet came before the bubbles'
code was judged; the frames are the bubbles in the game, one of each layout for each bubble.

**Limits.** Seed 4242, windowed, `--invincible`, 1280x720, one run each, the crowd and the events that run placed. A frame is one frame of a
burst or the run's closing still, not the burst's motion. **The two cross-the-street frames were taken in a scratch build, the
branch's head plus a working-tree change (not committed) that lifts the requirement that a solid body stands on her sidewalk ahead**,
since the walks tried (day 3 west and east, `--force` of a skip and a delivery van, day 1's mouths) met no body on her sidewalk, and the
crosswalk within ten tiles and the open far sidewalk are what the picture and the arrow depend on. The picture, the arrow and its direction
are the code's; whether the real condition meets them in a walk is the Review item's. The walks were not run headless first: a headless
`--walk` run on this build did not walk (no `still` line), so the windowed runs are each ended by `--quit-when-still`, one at a time,
no window raised, and each run log was read for the cues. The day 3 west walk wedged against the neighbour at the doorstep and is not
kept. Day 1's lesson where her sidewalk is shut just past the junction was not walked.

**Source.** Branch `feature-speckled-egret-crosswalk`, head 50558cb00 for every capture (plus the scratch change for the two cross-the-street frames).

- `look-sheet.png`: the look sheet, the real code over the real ground tile set (a scratch scene, not kept): left to right the street running
  up the screen without and with the arrow, running across the screen without and with the arrow, and #1828's two by two (cut off in the
  upper row, whole in the lower row at the game's zoom of 2).
- `use_zebra_street_across_screen.png`: day 1, south into the carriageway of the doorstep street: the stacked layout. `tools/shot.sh out.png 9 --seed 4242 --invincible --walk 1@180@4@270@ --press snapshot_burst 0.5 --quit-when-still 2`, frame 16 of 36.
- `use_zebra_street_up_screen.png`: day 1, east, up the first side street's sidewalk and into its road: the upright layout, the run's closing still. `tools/shot.sh out.png 22 --seed 4242 --invincible --walk 1.5@160@6.15@90@1.6@0@1.2@90@ --press snapshot_burst 11 --quit-when-still 3`.
- `cross_street_street_across_screen.png`: day 3, east along the sidewalk beside the street that runs across the screen: the stacked layout with the arrow pointing down at the far sidewalk. `tools/shot.sh out.png 12 --seed 4242 --day 3 --invincible --walk 12@90@ --press snapshot_burst 0.2 --quit-when-still 2`, frame 4 of 36. Scratch build.
- `cross_street_street_up_screen.png`: day 3, east into the first side street's mouth and north up its west sidewalk: the upright layout with the arrow pointing right at the far sidewalk. `tools/shot.sh out.png 12 --seed 4242 --day 3 --invincible --walk 1.9@90@6@0@ --press snapshot_burst 1 --quit-when-still 2`, frame 30 of 37. Scratch build.
- `*-run-log-excerpt.txt`: the `start`, `cue`, `cross` and `still` lines of each run's log, whose first line is the run folder's name under `user://telemetry/2026-11-29/`; the `cue` lines say which bubble went up.

**Kept**, and why: the frame of each run that has the bubble up (the claim) and each run's excerpt (provenance); the rest of every burst and the
failed walks stay in scratch space.
