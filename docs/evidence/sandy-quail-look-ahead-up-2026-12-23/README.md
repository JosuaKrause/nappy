# The picture reaches further ahead when she walks up (sandy-quail)

**Why.** A figure stands upward from its feet, so something coming down the screen at her is whole in
the picture later than something coming up at her. Her view leads 42 px further straight up, and
these are what the player judged it from: "today" is the picture without that further reach.

**Source.** Commit `18be5d9ad3d1c6de340b6361e2f710c99f5a6af9` (the pull request's `refs/pull/N/head`
holds it). Recorded with `tools/record.sh`, frame-locked, on a D3D12 display.

| File | What it shows |
|---|---|
| `walk-side-by-side.webp` | The same 9 s of one walk, east along the home street and then up: left today, right with the longer lead. 20 pictures a second. |
| `from-above-still.png` | The same moment of a walk up with a walker coming down at her: today only their feet are in the picture, with the longer lead the whole figure is. |
| `walk.json`, `from-above.json` | The two scene recipes. |

**How.** Each recipe recorded twice at the source commit, the second time with that commit's
`--look-ahead-up 0`:

```sh
tools/record.sh --out with.mp4 -- --recipe docs/evidence/sandy-quail-look-ahead-up-2026-12-23/walk.json
tools/record.sh --out today.mp4 -- --recipe docs/evidence/sandy-quail-look-ahead-up-2026-12-23/walk.json --look-ahead-up 0
```

The clip is seconds 0.5 to 9.5 of each at 20 pictures a second, each the middle 400 of the 640 world
px across and the whole height, put side by side, scaled by 0.9 and saved as an animated WebP at
quality 10 to stay under 1 MB. The still is second 6.5 of each `from-above.json` recording, cropped
the same way at full size.

**Limits.** One seed, one walk, one pace (today's). The turn is pressed at once, as a key is. The
crowd is the game's own and is not the same person for person between the two recordings once
the views differ. The still's walker is placed, not met.

## The figures

Seconds from a walker coming straight at her being whole in the picture to reaching her, she walking
at it, the camera settled: the picture's edge ahead of her feet (from the windowed probe
`tests/probes/sandy_quail_view_reach.gd`), less the 42 px a figure stands above its feet where
it comes from above, over her speed and the walker's 32 px/s.

| Her pace | Up today | Down today | Up with the longer lead |
|---|---|---|---|
| 92 px/s (today) | 1.33 s | 1.67 s | 1.67 s |
| 124.2 px/s (1.35 times) | 1.06 s | 1.33 s | 1.33 s |

The 1.35 row is the probe run with the walk and run speeds and the camera smoothing of pull request
2615 set by hand for that run.

The fastest the view sweeps at the turn from along to up, read frame by frame off the recordings:
115 px/s today, 137 px/s with the longer lead (160 px/s with the further reach eased in at the same
rate as the rest, which is why it has a slower rate of its own). The largest change of that speed
within 0.1 s is 141 px/s today and 144 px/s with it, and at the stop 35 px/s in both.
