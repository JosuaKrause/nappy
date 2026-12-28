# Lit windows that shine at dusk (round-walrus), a trial

**Claim.** With `--window-shine` a lit window's glass keeps that much of its own color while the day's light dims
its wall, as a street lamp's glass does. At the same moment of the same run, strengths 0.5 and 1 differ from the
game as it is only inside the windows of the house, and no light falls on the sidewalk. Every car, person and prop
in the pictures is drawn from its model; street trees, which are not, are outside them.

**Source.** Commit `bac5d221d24e206e9faffe487f69cf8cafe52ba7` on the branch
`trial-round-walrus-lit-windows-shine-at-dusk` (`refs/pull/2748/head`), not merged. Seed 4242, day 3, she walks
from a junction with traffic lights (`--spawn signal --walk 0.7n1.2e`) and stands before a house, a lit street lamp
at its corner. Windowed, 1280x720.

**How the pictures are made.** Frames from Godot's movie writer at 60 a second, so a frame is 1/60 s of the game:

```sh
godot --path . --resolution 1280x720 --disable-vsync --write-movie f.png --fixed-fps 60 -- \
    --player-view --no-focus-pause --no-save --screenshot end.png --after 9.5 \
    --seed 4242 --day 3 --daylight 0.1 --invincible --spawn signal --walk 0.7n1.2e --window-shine STRENGTH
```

The stills are frame 540 of three such runs, cut to 920x476 at the game's own pixels (from 100, 48), so that the
clock, the meters, the pause button and the lines of text are outside. The phone picture is the same frame of the
0.5 and 1 runs: left 0.5, right 1; above, the middle of the house and her; below, its corner and the lamp; each
pane 252x456 of the game, twice as large.

The clip is every third frame from 507 to 984 of a run with `--day-length 17` in place of `--daylight` and
`--invincible` (`--after 16.4`), so that the light falls while it records, at strength 1, cut as the stills, each
picture shown for 50 ms (lossy WebP, quality 40). She stands in it; in the walk before it she covers 123 px of
ground a second, measured off the movie's frames, against the game's 124. What else the game shows in it stays:
the red rim on the old man who rants, the cue over her pram, and the last of a thought bubble fading in its first
pictures.

| File | What it shows |
|---|---|
| `street-as-today.webp` | Strength 0, the game as it is |
| `street-half-strength.webp` | The same moment at 0.5 |
| `street-full-strength.webp` | The same moment at 1: the lit glass in the picture's own color, as the lamp's |
| `phone-half-and-full.webp` | 1008x1824: 0.5 on the left, 1 on the right |
| `dusk-falls-full-strength.clip.webp` | 8 seconds of the light falling, at strength 1 |

**Frame cost.** `tests/probes/round_walrus_window_shine_cost.tscn`, run by itself: eight houses alone in the window
at the last of the light, 68 lit windows in view, three turns of 600 frames each way.

| | draw calls | render time, CPU | frame |
|---|---|---|---|
| off | 17 | 0.80 ms (0.63 to 0.92 by turn) | 5.1 ms (4.3 to 5.7) |
| on | 82 | 1.81 ms (1.77 to 1.86 by turn) | 6.6 ms (6.1 to 7.0) |

The machine has 24 cores and a desktop GPU and is busy while it measures: load 12.5 before and 12.0 after, other
Godot runs, a render and a browser beside it, memory pressure normal. Each window's glass is a picture of its own,
so each costs a draw call. Working the pictures out takes 105 to 144 ms for the eight houses the first time, which
in the game is paid as houses come into view, and 6 to 7 ms to draw all eight again. The GPU's time reads 0 with
this driver, so it is not measured, and no phone or browser is.
