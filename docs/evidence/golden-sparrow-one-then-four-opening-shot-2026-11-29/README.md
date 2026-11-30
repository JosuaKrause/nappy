# Day 1's opening shot, before and after the ground is laid one street then four

**Claim.** The opening shot, the park seen from its own street and then back toward her door, is a different walk once the tutorial's ground is one street along her own street, the bend, and four streets on (`TutorialGround` with `FIRST_RUN_STREETS = 1`, `SECOND_RUN_STREETS = 4`) rather than three and two. It is one seed's picture, not a measure.

**What it shows.** Seed 7 with `--zoom 0.5` (half zoom, so several blocks read at once), four frames of each burst, taken from one second into the shot: frames 1, 13, 25 and the last. The before burst held 35 frames and the after burst 34, so the last frames are `before-frame-0035.png` and `after-frame-0034.png`. `before-frame-*` is `main` at e5c3949ad (three streets then two); `after-frame-*` is this branch. Every city is laid again, so the two bursts show two different cities of the same park-first rule.

**Limits.** Frames from a window, not a proof of the route's line: the camera is a plain `Camera2D` of its own, so the route is read from where the park and the blocks go by. The window was not raised and ran at full speed while unfocused. No other windowed Godot was running; a headless test run of another worktree was. Nothing here shows the lessons.

**Command**, run from each tree:

    tools/shot.sh out.png 10 --seed 7 --zoom 0.5 --title --controls keyboard --press ui_accept 2 --press snapshot_burst 2.5 --invincible --no-save

**Retained:** the four frames of each run named above; the rest of each burst, `burst.json` and the run logs stay in scratch space.
