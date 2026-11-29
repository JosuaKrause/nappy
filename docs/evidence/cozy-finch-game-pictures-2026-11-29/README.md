# The thought bubbles show the street's own pictures, in play, all eight (cozy-finch)

**Claim.** Each of the eight thought bubbles goes up over her in the game on a real walk and holds the
picture the street draws for its thing, scaled into the cloud, with no arrow: the way to the park and
back to the route (the park tree), the crosswalk and crossing the street (the street's own crosswalk
tile, two by two), turning back (the scaffolding she is stopped against here; at a road closure the
closure's barrier with its sign), a noise to walk wide of (the pigeon under the amber caret), the
chalk mark over an alley tile and a checkpoint hut she may walk through. Two frames of each burst (one for the three taken at bc93078ef) and
its `burst.json` are kept; the frames named below have the bubble up.

**Limits.** These are a rig's walks under `--invincible`, so the run log's clock reads 0.0 and timing
is read from each `burst.json`. The pictures are one run's: seed 4242's streets, the crowd and events
it placed. Turning back is shown here against a scaffolding only: the other bodies it can be against
(a skip, a moving van, a fallen tree, a crash, a burst main, a road closure's barrier) are in the
probe sheet below, which is not a capture of the game. Each walk was first run headless
(`--frame-trace` with `--walk`, no window) and its run log read: she moves to the place named, the
`still` line at the barrier is where it ends against one, and no log has a `blocked` line. The
windowed runs are one at a time, no window raised, each ended by `--quit-when-still 2`.

**Source.** Branch `feature-cozy-finch-game-pictures`, windowed, seed 4242, `--invincible`, 1280x720. Each folder names the revision it was taken at: b3c1c2d6c (`origin/main` at 7d1b2a8d5 plus the branch's first commit) for the first captures, bc93078ef (the review's fixes) for `use_zebra/`, `cross_street/` and `turn_back_day2/`.

**Folders.** Each folder holds the frames named, its `burst.json` (every frame's time) and
`run-log-excerpt.txt`: the `day`, `plan`, `start`, `cue`, `path`, `cross` and `still` lines of the run
log, whose first line is the run folder's original name under `user://telemetry/2026-11-29/`. The run
log's `cue` lines say which bubble went up, the frames show it.

- `way_to_park/`, day 1, the park tree goes up as play starts (the painted tree of the street, at 0.43). Run `rig-002041-seed4242-v0.30.0-rc.11-16-gb3c1c2d6c`. `tools/shot.sh out.png 8 --seed 4242 --invincible --walk 4@90@ --press snapshot_burst 1 --quit-when-still 2`; frames 1 at 0.0 s and 19 at 1.5 s of 36 (3.0 s).
- `back_to_route/`, day 1, east then north off the route: the park tree again (the first bubble of the run, the way to the park, has come down by the burst's start). Run `rig-002113-seed4242-v0.30.0-rc.11-16-gb3c1c2d6c`. `tools/shot.sh out.png 13 --seed 4242 --invincible --walk 3@90@6@0@ --press snapshot_burst 4 --quit-when-still 2`; frames 4 at 0.3 s and 28 at 2.3 s of 36 (3.0 s).
- `use_zebra/`, day 1, south into the carriageway away from the stripes: four crosswalk tiles, two by two, clipped so no seam shows between them (frame 10; the tree again later in the burst is back to the route). Run `rig-011820-seed4242-v0.30.0-rc.11-18-gbc93078ef`. `tools/shot.sh out.png 9 --seed 4242 --invincible --walk 1@180@4@270@ --press snapshot_burst 0.5 --quit-when-still 2`; frame 10 at 1.0 s of 31 (3.0 s). Taken at bc93078ef.
- `turn_back/`, day 1, east into the sealed mouth, stopped against the scaffolding: the scaffolding's own silhouette (first frames of the burst, kept out, have no bubble). Run `rig-002143-seed4242-v0.30.0-rc.11-16-gb3c1c2d6c`. `tools/shot.sh out.png 18 --seed 4242 --invincible --walk 1.5@160@12@90@ --press snapshot_burst 8 --quit-when-still 2`; frames 28 at 2.3 s and 34 at 2.8 s of 36 (3.0 s).
- `cross_street/`, day 3, west past the delivery van: the crosswalk, clipped (the pigeons' noise comes first in the burst, not kept here: see walk_wide). Run `rig-011840-seed4242-v0.30.0-rc.11-18-gbc93078ef`. `tools/shot.sh out.png 16 --seed 4242 --day 3 --invincible --force construction 1 --walk 12@270@ --press snapshot_burst 3 --quit-when-still 2`; frame 13 at 1.3 s of 29 (3.0 s). Taken at bc93078ef.
- `walk_wide/`, day 3, west: the bubble shows the pigeon, which carried the amber caret when the bubble went up (the pigeons' flock is asked before the crowd, and a bubble stays for its four seconds). **The amber caret on screen in frame 7 is not the pigeons': it is over a crowd car stopped at the crosswalk behind a walker** (a headless run of the same walk, with a print in `WalkWideWatcher`, named `crowd/car_side_body` at (2381, 2768) as the amber source ahead once the flock was not, and the caret stands over that car's picture). The flock glows with its halo and carries no caret in that frame. Run `rig-002320-seed4242-v0.30.0-rc.11-16-gb3c1c2d6c`. `tools/shot.sh out.png 16 --seed 4242 --day 3 --invincible --force construction 1 --walk 12@270@ --press snapshot_burst 0.3 --quit-when-still 2`; frames 7 at 0.6 s and 25 at 2.0 s of 35 (2.9 s). Taken at b3c1c2d6c, before the review's fixes: nothing in these two frames is a crowd body's bubble.
- `turn_back_day2/`, day 2, west along the doorstep street: the market stall that shuts the street, as the look-ahead names it, four tiles before the stall (day 2 keeps the look-ahead; the bubble does not wait for her to be pressed against the barrier, which only day 1 does). Run `rig-011908-seed4242-v0.30.0-rc.11-18-gbc93078ef`. `tools/shot.sh out.png 10 --seed 4242 --day 2 --invincible --walk 14@270@ --press snapshot_burst 3 --quit-when-still 2`; frame 20 at 1.9 s of 30 (3.0 s). Taken at bc93078ef.
- `chalk_mark/`, day 6, the mark in the alley south of her: the mark on an alley tile (the burst is cut short at 25 frames by --quit-when-still 2). Run `rig-002213-seed4242-v0.30.0-rc.11-16-gb3c1c2d6c`. `tools/shot.sh out.png 13 --seed 4242 --day 6 --invincible --walk 0.4@180@8p --press snapshot_burst 0.2 --quit-when-still 2`; frames 4 at 0.3 s and 13 at 1.2 s of 25 (2.1 s).
- `walk_through_hut/`, day 9, east: the checkpoint hut she may walk through. Run `rig-002221-seed4242-v0.30.0-rc.11-16-gb3c1c2d6c`. `tools/shot.sh out.png 14 --seed 4242 --day 9 --invincible --walk 10@90@ --press snapshot_burst 3 --quit-when-still 2`; frames 1 at 0.0 s and 25 at 2.0 s of 36 (3.0 s).

**The probe sheet**, `probe/look-sheet.png`: the pictures of the looks a hint can be about (the bodies a
turn-back can stand against, the things a noise can be, the doors) fitted into the cloud by the rule of
`ThoughtBubble` at 4 times its size, from the baked pages of this checkout. It is a Python
re-statement of the fit rule (`probe/look-sheet.py`, run from the repository root after
`probe/look-sizes.gd` lists each look's silhouette and size), not a capture of the game: what it is
for is which pictures read at that size. The fallen tree, the crash and the burst main are cut to their
middle at 0.4; the steam of a pipe is white on the paper and the loudspeaker's mast is a thin pole,
which read badly. Nothing was redrawn.

**Kept**, and why: the two frames of each burst that have the bubble up (the claim), each `burst.json` and
excerpt (provenance and timing), the probe sheet and its two scripts (how it was made). The rest of
each burst and each run's boot output stay in scratch space.
