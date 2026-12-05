# The unmarked van stops and its man raises his hand (brisk-marmot, "the van drives up")

`van-stopped-man-raised-hand-seed77.png` is one frame of a real walk on the generated city of seed 77, day 8:
the unmarked van has driven up in the east-west lane and stopped, and the policeman it let out stands beside it
with his hand raised, while she crosses the junction ahead of it.

## Source

- **Revision**: `8f6d2a6f0` (the head of branch `fix-brisk-marmot-van-drives-up` when this was captured), built clean:
  the frame's own HUD reads `build v0.30.0-rc.1-186-g8f6d2a6f0` with no `-dirty`.
- **Command**: `RESOLUTION=960x540 tools/shot.sh <out>/walk.png 27 --seed 77 --day 8 --force abduction 4 --walk east --invincible --press snapshot_burst 5 --press snapshot_burst 8 --press snapshot_burst 11 --press snapshot_burst 14 --press snapshot_burst 17 --press snapshot_burst 20`
  (the real clock, one run, nothing edited by hand). The frame is `frame-0008.png` of the third burst, asked
  at 11 s into the run and 0.6 s into the burst's three seconds.
- **Settings**: seed 77, day 8, `--force abduction 4` (the van is sent at her), `--walk east`, `--invincible`,
  960x540. The run's timing is the machine's: a second run puts the vans a little differently, so the command
  reproduces the stop and not this frame.

## What the run log says of the stop (retained beside the frame)

```
ahead    abduction stops at (109,86), 130px from her, and a policeman gets out for a passer-by
near     policeman_giving_chase (telegraph) at (109,85), 121px, ...
taken    'abduction' takes nobody at (109,85): no passer-by in reach
```

The run's first van stopped at (97,86), 215px from her, and its man took nobody the same way.

## What it shows, and what it does not

- It shows the stop in a real city, in view, and the man's raised hand. "No nearer than the least gap (120px)" is
  the run log's 130px, not something read off the frame.
- The van stopped after passing her (she walks east, the van stands to the west of her), and the man is the
  harmless kind of day 8: he raises his hand, takes nobody and walks back.
- It does not show how often a van stops: `tests/probes/brisk_marmot_van_stops.gd` prints the shares over many
  sitings and headings, and it draws nothing.
