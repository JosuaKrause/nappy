# Day 1's bend with no sign and no yellow, in the street alone (golden-sparrow)

**Claim.** On day 1 of seed 4242, at the route's bend (junction 3 of 6, where the route turns north after three streets west along her own), nothing stands in the street that stands only on day 1: no sign, and the kerbs are plain stone, not yellow. The street she came by is behind her; the street straight on (west) and the street back south are each shut at their mouth by what stands on their sidewalks (two vehicles and a worker in the west arm, a row of objects across the south arm); the one street open is the way north. One seed's picture, not a measure; the 144-seed measure is the decision record's.

**Limits.** One frame of one run, taken at 28 s of the rig's clock with the zoom at 0.6 so that the three arms read at once; the debug readout is on at the right (a dev flag turns it on) and `INVINCIBLE` shows. The route is the earlier ground's (three streets straight on, the bend, two more); every city is now laid as one street, the bend, then four, so the frame shows a bend of a ground no city has now. A frame says nothing about whether a player reads the shut streets as shut: that is the review item's question. The crowd and the events are those of this run.

**Revision.** The capture was taken from this branch's working tree on `origin/main` at d06794e40, before the commit 33a00ffa5 that holds it; the `src/` and `assets/` of that commit are the tree that was run (the park signs and their pictures gone, the kerb tint and her facing changed), and nothing in them changed after the capture.

**Command**, windowed, no window raised, run from this worktree:

    tools/shot.sh out.png 28 --seed 4242 --no-title --controls keyboard --no-save --invincible --zoom 0.6 --quit-when-still 3 --walk 8p11w2@225@4w3p

The walk stands 8 s through the opening shot, then west 11 s along her street's north sidewalk, south-west 2 s across the junction box where the line changes sidewalk, and west 4 s along the south one to the bend. **Headless first**: the same flags run headless ended on `--quit-when-still` at tile (79,84), one tile from her door, with no `blocked ... without moving` line in the run log; a windowed run of the same walk without the guard walked the whole script (a first frame at 13 s shows her at tile (66,84)), so the headless stop is not a wedge in the walk. It is the stop-when-still guard: a pedestrian bumped her a tile west during the opening 8 s stand (`crowd walked into somebody at (80,84)` in the run log), which armed the guard (it arms on her first move of more than 4 px), and the rest of the stand outlasted its 3 s; `origin/main` ends the same way with the same flags. A capture keeps its stands shorter than the guard, or the guard longer than the stand. The run ended on its own; `ps` showed no Godot of this worktree afterwards.

**Files.** `bend-day1-seed4242.png`, the one frame. The first frame at 13 s on the way (her on the sidewalk past her door) is not kept.
