# route-ends-at-park-a, opening shot line before and after

**Claim:** the opening shot's line, `OpeningShot.line_for()` on seed 4242, no longer runs the street
along the park: before, park centre to the park's far corner junction, then north along the park's whole
side; after, park centre to the junction on the park's near corner, then the lesson streets home.
`opening-shot-line.txt` is that geometry printed from the code, kept whole.

## What the pictures show

Bursts of the opening shot (the camera's flight over the day-1 route before play), main before and this
branch after, on seed 4242 and seed 7. Each run is two 3-second bursts (36 frames each) in one
file, so the clip skips about 0.3 s between them. Per run:

- `opening-shot-<build>-<seed>.mp4`: both bursts as one clip, each frame held for its measured
  `elapsed_seconds` (`burst.json`), scaled to 960 wide.
- `opening-shot-<build>-<seed>-sheet.png`: every 6th frame of the 72, 4 across and 3 down, read left to
  right then down (about half a second apart). The first frames rest on the park, the last is the
  hand-back at her door.

Seed 4242: on main the camera leaves the park and travels the street along the park's whole side before
turning down the lesson streets; on the branch it leaves the park straight to the junction at the park's
near corner and goes down from there.

## What they do not show

- **Pace.** The shot always takes 1 s rest plus 5 s travel, so a shorter line is slower on screen
  (seed 4242: 87.3 tiles at about 559 px/s before, 73.3 tiles at about 469 px/s after). The clips are scaled and
  spaced by capture timestamps; the capture's own overhead is not a game speed (session-captures).
- **The first leg crossing the park's corner**: the first leg runs from the park's centre to the near
  corner's junction in a straight line, so it crosses the park's own corner; the pictures show that as
  the camera sliding over the grass, not as a walkable route.
- **The park's street is still yellow** (not a calm street) until the follow-up PR (PR B); nothing here
  shows or changes it.
- Day 1's tree is unchanged by this PR, so an overview still shows no difference.
- Two bursts do not cover the 0.3 s gap or the first 0.3 s of the shot.

## Source

Before = origin/main 3845bbb04 (detached checkout), after = branch head 6212926bd. No flag was added: a
title start is reached with `--title --press ui_accept 1`, which presses start 1 s in on the title
screen, then two `--press snapshot_burst` at 1.3 s and 4.6 s:

```
tools/shot.sh /private/tmp/ns-try/<label>.png 9 --seed <4242|7> --title --press ui_accept 1 \
  --press snapshot_burst 1.3 --press snapshot_burst 4.6
```

Windowed run, 1280x720, one Godot at a time. The still the command writes and the bursts' other
files are not kept; the frames were joined with ffmpeg (concat demuxer with the measured durations for
the clip, a `select`/`tile` filter for the sheet). The seed-7 runs are a second layout, not a second
claim.
