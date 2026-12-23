# A lit lamp's glass shines and lays a soft light on the ground

**Claim.** As built from the player's choice (inbox #2655 in silky-bison): a lit lamp's glass keeps its own color and a soft
warm yellow light lies on the ground under its head, faint as it comes on and stronger to dusk, under her, the walkers,
shadows and the red rim of a man shouting; out in the blackout and in the escape. In the light the head and arms of a rim
read and rims of 15 points and up read whole; **the feet of a 5-point rim are lost on the road and the crosswalk for about
half a minute late in the day**. The first lamp to come on costs no slow frame.

**Source.** Commit `32e110caf181e35662ef151e3ffe3e0d8c023e85` for `strip.png`, `walking-through-the-light.gif`,
`escape-dark.png` and the draw calls; `a683cca7ee95030f2fd35f245e2e5d759b34e27b` for the frame the lamps come on;
`0442828b54376e9b4cd15e20966e40a4b83e32e1` for `rims-in-the-light.png` and the rim's numbers (all kept by
`refs/pull/2652/head`). The light's picture has the same stops at the first and the last of these.

**Limits.** One crossing of seed 4242 (days 3 and 9), and the escape city's start, at the
window's 1280 by 720, where the world is drawn at twice its size. The light is brought to its moment with `--day-length`, which
shortens the day's clock: the lamp reads the share of the light, so the look is a full day's at the same share. `--blackout`
stands in for the last night's sabotage, on day 3. Walks are scripts. The dusk of a short day in these runs ends the day a few
seconds later. The rims are measured on a stand of the game's own parts (lamp, light, rim, ground tiles, dusk), not in a played
street, with the man's foot 6 px below the light's middle.

## Pictures

Stills are `tools/shot.sh <file> <seconds> --player-view` and the flags below; the panels of `strip.png` are crops of them.

| File | Seconds and flags |
|---|---|
| `strip.png`, as it comes on | 4, `--seed 4242 --day 3 --walk 1.05s1.72e --day-length 6.7` |
| `strip.png`, halfway to night | 4, the same with `--day-length 5.47` |
| `strip.png`, full dusk | 4, the same with `--day-length 4.25` |
| `strip.png`, day 9 | 4, the same with `--day 9 --day-length 4.25` |
| `strip.png`, blackout | 4, the same with `--day-length 4.25 --blackout` |
| `escape-dark.png` | 8, `--seed 4242 --start-escape city --walk south` |
| `walking-through-the-light.gif` | 12, `--seed 4242 --day 3 --walk 6p1.05s1.72e0.45s1.6e --day-length 13 --press snapshot_burst 8.3` |

The GIF is the burst's frames at its own spacing, cut to 500 by 330 px, the last held 0.7 s.

## The rims in the light

`rims-in-the-light.png` is crops of what the probe draws at full dusk of day 1: a man whose rim is what 1, 5, 15 and 40 points
give it (`ExcitementHalo`'s own color and strength), standing in the middle of a lamp's light, with no light and with it. The
numbers are its printed lines, at nine moments from the lamp coming on to full dusk, days 1 and 9.

```sh
LAMP_RIMS_OUT=<folder> godot --path . --resolution 1280x720 --disable-vsync \
    res://tests/probes/spotted_moose_rims_in_the_lamp_light.tscn -- --no-save
```

The distance of the rim's color from the ground's (CIELAB, about 2 is the least an eye tells apart), the median over the rim's
pixels: **upper** is the top two thirds of the outline's height (head, arms and shoulders), **feet** the bottom third. Each
cell is with the light, then with no light. The columns are how much of the day's light is left.

| | 50% | 40% | 30% | 25% | 20% | 15% | 10% | 5% | 0 |
|---|---|---|---|---|---|---|---|---|---|
| 5 points, feet, road, day 1 | 24, 44 | 20, 41 | 14, 39 | 12, 37 | 9, 36 | 6, 34 | 4, 33 | 2, 32 | 2, 30 |
| 5 points, feet, road, day 9 | 17, 36 | 12, 34 | 7, 32 | 5, 31 | 3, 30 | 2, 29 | 3, 27 | 5, 26 | 7, 25 |
| 5 points, feet, crosswalk, day 1 | 22, 26 | 20, 25 | 16, 23 | 13, 23 | 11, 22 | 8, 22 | 5, 21 | 3, 21 | 2, 21 |
| 5 points, feet, crosswalk, day 9 | 17, 24 | 13, 23 | 8, 23 | 6, 23 | 4, 22 | 3, 21 | 3, 21 | 5, 21 | 8, 20 |
| 5 points, feet, sidewalk, day 1 | 11, 24 | 9, 23 | 8, 22 | 8, 22 | 8, 21 | 9, 20 | 10, 20 | 11, 19 | 12, 18 |
| 5 points, feet, sidewalk, day 9 | 9, 21 | 7, 20 | 8, 19 | 8, 19 | 9, 18 | 10, 18 | 12, 17 | 13, 16 | 15, 16 |
| 1 point, feet, road, day 1 | 15, 27 | 12, 25 | 9, 23 | 7, 23 | 6, 22 | 5, 21 | 4, 20 | 3, 19 | 3, 19 |
| 1 point, feet, sidewalk, day 9 | 4, 12 | 3, 12 | 4, 11 | 5, 10 | 5, 10 | 6, 10 | 7, 9 | 8, 9 | 9, 9 |
| 5 points, upper, road, day 1 | 38, 44 | 35, 42 | 31, 39 | 30, 38 | 28, 36 | 27, 35 | 25, 34 | 24, 32 | 23, 31 |
| 5 points, upper, sidewalk, day 9 | 18, 22 | 16, 21 | 15, 20 | 14, 19 | 14, 18 | 13, 18 | 13, 17 | 13, 17 | 12, 16 |
| 15 points, feet, road, day 1 | 41, 59 | 35, 56 | 31, 53 | 28, 52 | 27, 50 | 25, 49 | 23, 47 | 22, 46 | 21, 44 |
| 15 points, feet, road, day 9 | 32, 51 | 28, 48 | 24, 46 | 22, 45 | 21, 43 | 19, 42 | 19, 41 | 18, 40 | 18, 38 |

Over every ground, day, moment and step the upper outline keeps at least 0.67 of its distance without light, 0.86 on average.
Of the upper pixels, 80 in 100 keep four fifths of their own distance or come within 2 of it, and 58 at the weakest. Rims of
15 points and up are at least 17 from the ground, head and feet.

**Where he stands matters too.** With `LAMP_RIMS_FOOT=30`, the man's foot at the light's lower edge and the light behind his
head and shoulders, the upper outline of a 1-point or 5-point rim keeps only 0.21 and 0.11 of its distance without light (as
the lamp comes on and at full dusk, measured at `df67157e3e03ca9fcc5baf5a124f023fce0c07d4` with these stops as `c.svg`),
while the feet, out of the light, read well.

## The frame the lamps come on

`tools/run.sh --player-view --seed 4242 --day 3 --walk 1.05s1.72e --day-length 12 --after 8 --frame-record --no-save`, a lamp in view,
the game's own shader cache deleted before each run and Mesa's switched off (`MESA_SHADER_CACHE_DISABLE=true`), three runs each, in the
machine's ordinary load. Time the renderer took in that frame (`render_usec`), beside the median of the two seconds round it:

| | Run 1 | Run 2 | Run 3 |
|---|---|---|---|
| Before, ms (median) | 62.6 (7.1) | 36.3 (6.9) | 51.5 (7.4) |
| Now, ms (median) | 9.7 (8.4) | 9.5 (10.1) | 8.6 (7.8) |

The runs of "now" were made with an earlier try of the light's picture, which no material or draw depends on.

## The glass pictures

`lamp_glass.py` cuts `art/illustrated/street-fixtures/street_lamp_<way>_glass.png` from the lit and dark pictures; its
docstring is the rule and the command. `tests/test_street_fixture_art.gd` fails a glass picture that is not those pixels.

## What a frame costs at dusk

`tools/run.sh --player-view --seed 4242 --day 3 --frame-record` with the flags below, three runs of each tree taken in turn,
the frames of each run's last four seconds (the lamps lit) pooled. Main is `30afb539f22b93fb1606b2e1c460d07ba10e47b8`. The
machine was loaded throughout (load average 18 to 22 on 24 cores), so the frame times say only that no difference shows above
the noise; the draw calls are steady.

| | Main road (`--spawn signal --day-length 20 --after 17`), main | the same, this | A lamp in view (`--walk 1.05s1.72e --day-length 14 --after 13`), main | the same, this |
|---|---|---|---|---|
| Draw calls a frame, mean | 47.3 | 49.4 | 46.7 | 47.8 |
| The frame, median, ms | 43.0 | 37.9 | 36.8 | 36.9 |
| The frame, 95th percentile, ms | 84.6 | 104.0 | 93.0 | 67.6 |
| The frame's median by run, ms | 50.9, 48.0, 35.8 | 32.2, 47.9, 39.0 | 30.6, 41.8, 41.3 | 41.2, 36.3, 34.8 |
| Drawing on the CPU, median, ms | 4.29 | 4.33 | 4.47 | 4.63 |

Footprint: 6 files, under 1.3 MB.
