# The crosswalk between its curbs, and the arrow laid on it, in play (speckled-egret)

**Claim.** The two crosswalk bubbles show the crosswalk between its two curbs, laid the way the street runs on the screen, and
cross the street lays a blue arrow on the stripes pointing across to the far sidewalk. The look sheet came before the bubbles'
code was judged; the frames are the bubbles in the game, one of each layout for each bubble.

**Limits.** One run each on seed 4242 or 99, windowed, `--invincible`, 1280x720, the crowd and the events that run placed. A frame is
one frame of a burst or the run's closing still, not the burst's motion. **Every frame is a real walk**: cross the street's two frames
are walks on which a solid body that closes her sidewalk stands ahead (cafe tables, a construction), found by headless sweeps. Each cross-the-street walk
was run headless first (`--invincible --frame-trace --after 14 --walk ...`; a bare headless `--walk` waits behind the title screen,
`RunConfig.skips_the_title()` skips it only for `--screenshot`, `--no-title` or `--frame-trace`/`--frame-record` with `--after`),
its run log read for the cue, then run windowed once, ended by `--quit-when-still`, no window raised. Cross the street's second frame is
on a main road (the double yellow line and the lights): the bubble shows zebra stripes there, as it does on every street (the queue entry
about a signalled crossing is the carry-over).

**Source.** Branch `feature-speckled-egret-crosswalk`. The use-the-crosswalk frames were taken at head 50558cb00 (the picture and the
arrow are unchanged since); the cross-the-street frames at head 2fefdb912 with the review's fixes in the working tree (the arrow stays
true on a junction's corner square and the stripes; the next commit holds them), and the barrier-piece fix that followed does not touch
those walks (a headless run of each after it raised the same bubble).

- `look-sheet.png`: the look sheet, the real code over the real ground tile set (a scratch scene, not kept): left to right the street running
  up the screen without and with the arrow, running across the screen without and with the arrow, and #1828's two by two (cut off in the
  upper row, whole in the lower row at the game's zoom of 2).
- `use_zebra_street_across_screen.png`: day 1, south into the carriageway of the doorstep street: the stacked layout. `tools/shot.sh out.png 9 --seed 4242 --invincible --walk 1@180@4@270@ --press snapshot_burst 0.5 --quit-when-still 2`, frame 16 of 36.
- `use_zebra_street_up_screen.png`: day 1, east, up the first side street's sidewalk and into its road: the upright layout, the run's closing still. `tools/shot.sh out.png 22 --seed 4242 --invincible --walk 1.5@160@6.15@90@1.6@0@1.2@90@ --press snapshot_burst 11 --quit-when-still 3`.
- `cross_street_street_across_screen.png`: day 1, west along the doorstep street's north sidewalk, cafe tables ahead: the stacked layout with the arrow pointing down at the far sidewalk. `tools/shot.sh out.png 12 --seed 4242 --day 1 --invincible --walk 11@270@ --press snapshot_burst 9 --quit-when-still 2`, frame 22 of 36.
- `cross_street_street_up_screen.png`: day 2 on seed 99, east then north up the first side street's west sidewalk, a construction ahead: the upright layout with the arrow pointing right at the far sidewalk. `tools/shot.sh out.png 12 --seed 99 --day 2 --invincible --walk 1.7@90@9@0@ --press snapshot_burst 6 --quit-when-still 2`, frame 24 of 36.
- `*-run-log-excerpt.txt`: the `start`, `cue`, `cross` and `still` lines of each run's log, whose first line is the run folder's name under `user://telemetry/2026-11-29/`; the `cue` lines say which bubble went up.

**Kept**, and why: the frame of each run that has the bubble up (the claim) and each run's excerpt (provenance); the rest of every burst and the
failed walks stay in scratch space.
