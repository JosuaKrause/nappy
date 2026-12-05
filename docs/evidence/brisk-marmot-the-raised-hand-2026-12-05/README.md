# The raised hand warns alone (brisk-marmot, "the raised hand warns alone")

One real walk on the generated city of seed 80, day 8, west, run twice from the same flags: once on this pull
request's head (`this-pr-hand-up-seed80-west.png`) and once on main at `35bee0b79` (`main-hand-up-seed80-west.png`).
Each sheet is five frames of a burst (frames 11, 14, 17, 20 and 22 of one 36-frame burst, 0.83 s to 1.76 s in), the
middle 500x340 of 960x540 frames, read left to right. Silent stills: a still carries no sound, and the game plays the
same with the sound off, since a picture (the raised hand) and a motion (the van stopping to let him out) are the
two channels.

The van stops at (62,87), **145 px from her on this pull request's run and 146 px on main's**, inside the 200 px field
where main raises the mark, and the policeman gets out at its door.

- **Main** (`main-hand-up-seed80-west.png`): through his raised hand the **doubled red caret flashes hollow over him**
  (frames 11 and 14) and the run log says `the mark over her head: soon for 0.0s (0.5s of it on the road) |
  policeman_giving_chase 131px`.
- **This pull request** (`this-pr-hand-up-seed80-west.png`): the same moment, the same policeman, the same raised hand,
  **no caret over him and no mark over her head** (the run log has no `the mark over her head` line in the whole run).
  In frame 22, once he charges, the doubled red caret is up over him, as on main.

The cloaked man standing at the left of each frame, hand up for the whole burst, is the homeless yeller (the run
log's "near homeless_yeller at (57,85), 113px"), a different event's man and not a van's; he is in both runs alike
and is not the subject.

## Which van's man has his hand up

The run log's `abduction stops at (62,87), 14xpx from her, and a policeman gets out for her` is the hunting van's man:
in the frames he gets out at 0.76 s, his hand is up through frame 17 (1.33 s) and he moves from frame 18 (1.42 s), so
his hand is up for under his one second of notice (`Tuning.WARNING_ALONE_MAX`, 1.0 s) in every burst taken. A second
van of the day drives up from the right in the last frames of the earlier burst; no man holds his hand past his notice
in any frame of the five bursts of the first run (`burst.json` frame times were read against the frames).

## Source

- **Revision**: this pull request's head built dirty, and main at `35bee0b79` built dirty, each with one throwaway line,
  reverted before committing and not part of the pull request: `EventDirector._take_the_forced_row()` heated the forced
  row to `Tuning.RESISTANCE_GOAL`, since `--force` sends the row cold and a cold van's man takes a passer-by and so raises
  no mark in either version.
- **Command**: `RESOLUTION=960x540 tools/shot.sh <out>/walk.png 13 --seed 80 --day 8 --force abduction 4 --walk west --invincible --press snapshot_burst 6.6`
  (the real clock; a second run puts the vans a little differently).

## What it shows, and what it does not

- It shows the same moment on main and on this change, her 145 px from him: the mark and the hollow doubled caret
  through the raised hand on main, neither on this change, and the doubled caret from his first charging frame on both.
- It does not show a second of video, the exact frame the hand goes up, or the sound.
