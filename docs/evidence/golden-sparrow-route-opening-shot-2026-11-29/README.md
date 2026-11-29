# Day 1's opening shot, before and after the route is the laid one

**Claim.** The opening shot follows a different route once day 1 walks the one the city was laid round (`TutorialRoute.on()`) rather than the one the search chose (`TutorialRoute.for_city()`, deleted). It is one seed's picture, not a measure.

**What it shows.** Seed 7 with `--zoom 0.5` (half zoom, so several blocks read at once), four frames of the 36-frame burst each, taken from one second into the shot, frame 1 on the park and frame 36 about three seconds along the walk back toward her door. `before-frame-*` is `main` at 8bd90bdd5 (the search's route); `after-frame-*` is this branch (the laid route). The two routes differ on this seed, which is the usual case (the search's pick is the laid one in 10 of 401 cities).

**Limits.** Frames from a window, not a proof of the route's line: the camera is a plain `Camera2D` of its own, so the route is read from where the park and the blocks go by. The window was not raised and was run at full speed while unfocused. Nothing here shows the lessons.

**Command**, run from each tree:

    tools/shot.sh out.png 10 --seed 7 --zoom 0.5 --title --controls keyboard --press ui_accept 2 --press snapshot_burst 2.5 --invincible --no-save

The title's press at second 2 starts the shot (`--press key:space` did not reach the title), and the burst begins half a second later. Retained: the four frames of each run named above; the rest of each burst, `burst.json` and the run logs stay in scratch space.
