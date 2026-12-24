# Lit windows that shine at dusk (round-walrus), a trial

**Claim.** With `--window-shine` a lit window's glass keeps that much of its own color while the day's light dims
its wall, as a street lamp's glass does; nothing else in the picture differs, and no light falls on the sidewalk.

**Source.** Commit `4454f77d6962fccdb28e93c3a6fe04bad0e8b2f6` on the branch
`trial-round-walrus-lit-windows-shine-at-dusk` (`refs/pull/2748/head`), not merged. Seed 4242, day 2, she stands before a house beside
a junction with traffic lights (`--spawn signal --walk 0.7n`), windowed, 1280x720.

**How the pictures were made.** Frames from Godot's movie writer at 20 a second (50 ms a frame), so the three
strengths are the same moment of the same run:

```sh
godot --path . --resolution 1280x720 --disable-vsync --write-movie f.png --fixed-fps 20 -- \
    --player-view --no-focus-pause --no-save --screenshot end.png --after 15 \
    --seed 4242 --day 2 --daylight 0.1 --invincible --spawn signal --walk 0.7n --window-shine STRENGTH
```

The stills are frame 295, cut to 880x440 at the game's own pixels so that the clock, the meters, the pause button
and the line of text are outside. The clip is frames 120 to 279 of a run with `--day-length 15` in place of
`--daylight` and `--invincible`, so that the light falls while it records, at strength 1, cut to 880x330, encoded
as a lossy WebP with a whole frame at least every 17.

| File | What it shows |
|---|---|
| `street-as-today.png` | Strength 0, the game as it is; the street lamp at the right edge is lit |
| `street-half-strength.png` | The same moment at 0.5 |
| `street-full-strength.png` | The same moment at 1: the lit glass in the picture's own color, as the lamp's |
| `dusk-falls-full-strength.webp` | 8 seconds of the light falling, at strength 1 |

**In the clip** the shine grows with the dusk: a window that stays lit changes by under 2 levels of 255 from one
frame to the next. Two upper windows switch on in one frame, as the city's windows do with or without the flag;
their step is brighter with the shine than without it.

**Frame cost.** `tests/probes/round_walrus_window_shine_cost.tscn`, eight houses alone in the window at the last of
the light, 68 lit windows in view, means over three turns of 600 frames each way, a desktop GPU on a machine with a
load of about 11:

| | draw calls | render time, CPU | frame |
|---|---|---|---|
| off | 17 | 0.62 ms | 3.1 ms |
| on | 82 | 1.47 ms (1.1 to 1.7 by turn) | 4.8 ms (3.2 to 5.7 by turn) |

Each window's glass is a picture of its own, so each costs a draw call. Working the pictures out took about 112 ms
for the eight houses the first time, which in the game is paid as houses come into view, and 6 to 14 ms to draw all
eight again. The GPU's time reads 0 with this driver, so it is not measured, and no phone or browser is.
