# The raised hand warns alone (brisk-marmot, "the raised hand warns alone")

Two contact sheets from one real walk on the generated city of seed 78, day 8, silent stills (a still carries no
sound; the game plays the same with the sound off, since a picture and a motion are the two channels).
Each sheet is the left 640x360 of 960x540 frames, read left to right, top to bottom.

- `hand-up-no-mark-seed78.png`: frames 24, 27, 30, 33 and 36 of the second burst. The unmarked van has stopped in its
  lane and one policeman has got out at its door with his hand raised. Through the second there is **no exclamation
  mark over her head and no doubled red caret over him**; the one amber hollow caret in frame 30 is the amber caret
  his field earns, which stays (the design: "the amber caret his field earns is untouched").
- `charging-doubled-caret-seed78.png`: frames 1, 6, 11, 16, 21 and 26 of the third burst: a later van's man, once
  his hand has come down, runs at her under the **doubled red caret, filled and steady** (the man who comes for her
  raises it when he charges). The first man stands with his hand still up in the lower frames. No exclamation mark is
  up over her head in these frames because the charging man is not yet within a step of the end of the day.

## Source

- **Revision**: `35bee0b79` plus this pull request's change, built dirty (the HUD's build tag reads `-dirty`), and one
  throwaway line, reverted before committing and not part of the pull request: `EventDirector._take_the_forced_row()`
  heated the forced row to `Tuning.RESISTANCE_GOAL`, since `--force` sends the row cold and a cold van's man takes
  a passer-by and so raises no mark in either version. The run log's "a policeman gets out for her" is the hunting
  van's man.
- **Command**: `RESOLUTION=960x540 tools/shot.sh <out>/walk.png 20 --seed 78 --day 8 --force abduction 4 --walk east --invincible --press snapshot_burst 3 --press snapshot_burst 6 --press snapshot_burst 9 --press snapshot_burst 12 --press snapshot_burst 15`
  (the real clock, one run; a second run puts the vans a little differently).
- **Run log** (the lines about the vans and the mark; no `the mark over her head` line is written in the whole run):

```
57:   0.0  ahead    abduction stops at (97,86), 215px from her, and a policeman gets out for her
58:   0.0  chase    policeman_giving_chase came for her at (97,85) | exc 0, in 0.0/s (crowd 0.0, events 0.0), sleep 3
78:   0.0  ahead    abduction stops at (111,86), 213px from her, and a policeman gets out for her
79:   0.0  chase    policeman_giving_chase came for her at (111,85) | exc 0, in 0.0/s (crowd 1.1, events 16.9), sleep 6
```

## What it shows, and what it does not

- It shows the two states the design asks for in a real city: no mark and no doubled caret through the raised hand,
  and the doubled caret once he charges.
- It does not show a second of video, the exact frame the hand goes up, or the sound. A first run on seed 77 had a
  charging dog's mark over her head in the same second, a different row's, and was not kept.
