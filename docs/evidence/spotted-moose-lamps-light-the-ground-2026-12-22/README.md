# A lit lamp's glass shines and lays a soft light on the ground

**Claim.** As built from the player's choice (inbox #2655 in silky-bison): a lit lamp's glass keeps its own color and a soft
warm yellow light lies on the ground under its head, faint as it comes on and stronger to dusk, under her, the walkers,
shadows and the red rim of a man shouting; out in the blackout and in the escape. The light is the chosen picture's (C) color,
size and strength with its middle evened: round a man standing in it the rim's head and shoulders read about as they do
without it, its feet keep a faint edge from 5 points on, and the first lamp to come on costs no slow frame.

**Source.** Commit `df67157e3e03ca9fcc5baf5a124f023fce0c07d4` for the light as it is (the "now" rows,
`walking-through-the-light.gif` and the measurements); `32e110caf181e35662ef151e3ffe3e0d8c023e85` for the "picture C" rows,
`escape-dark.png` and the draw calls; `a683cca7ee95030f2fd35f245e2e5d759b34e27b` for the frame the lamps come on (all kept by
`refs/pull/2652/head`).

**Limits.** One crossing of seed 4242 (days 3 and 9), and the escape city's start, at the
window's 1280 by 720, where the world is drawn at twice its size. The light is brought to its moment with `--day-length`, which
shortens the day's clock: the lamp reads the share of the light, so the look is a full day's at the same share. `--blackout`
stands in for the last night's sabotage, on day 3. Walks are scripts. The dusk of a short day in these runs ends the day a few
seconds later. The rims are measured on a stand of the game's own parts (lamp, light, rim, ground tiles, dusk), not in a played
street, with the man's foot 6 px below the light's middle. The strip's two rows are a few px apart, since her walk ends a
frame earlier or later from run to run.

## Pictures

Stills are `tools/shot.sh <file> <seconds> --player-view` and the flags below; the panels of `strip-before-and-now.png` are crops of them,
the upper row from the chosen picture's light and the lower from the light as it is.

| File | Seconds and flags |
|---|---|
| the strip, as it comes on | 4, `--seed 4242 --day 3 --walk 1.05s1.72e --day-length 6.7` |
| the strip, halfway to night | 4, the same with `--day-length 5.47` |
| the strip, full dusk | 4, the same with `--day-length 4.25` |
| the strip, day 9 | 4, the same with `--day 9 --day-length 4.25` |
| the strip, blackout | 4, the same with `--day-length 4.25 --blackout` |
| `escape-dark.png` | 8, `--seed 4242 --start-escape city --walk south` |
| `walking-through-the-light.gif` | 12, `--seed 4242 --day 3 --walk 6p1.05s1.72e0.45s1.6e --day-length 13 --press snapshot_burst 8.3` |

The GIF is the burst's frames at its own spacing, cut to 500 by 330 px, the last held 0.7 s.

## The rims in the light

`rims-in-the-light.png` is crops of what the probe draws at full dusk of day 1: a man whose rim is what 1, 5, 15 and 40 points
give it (`ExcitementHalo`'s own color and strength), standing in the middle of a lamp's light, with no light, in picture C's
light and in the light as it is. `c.svg` is picture C's, `git show 32e110caf181e35662ef151e3ffe3e0d8c023e85:art/props/street_lamp_light.svg`.

```sh
LAMP_RIMS_OUT=<folder> LAMP_RIMS_LIGHTS="c=c.svg=0.6" godot --path . --resolution 1280x720 --disable-vsync \
    res://tests/probes/spotted_moose_rims_in_the_lamp_light.tscn -- --no-save
```

The distance of the rim's color from the ground's (CIELAB, about 2 is the least an eye tells apart), the median over the rim's
pixels: **upper** is the top two thirds of the outline's height (head, arms and shoulders), **feet** the bottom third. Each
cell is with no light, in picture C's light, and in the light as it is.

| | 1 point | 5 | 15 | 25 | 40 |
|---|---|---|---|---|---|
| Road, day 1, full dusk, upper | 19, 14, 14 | 31, 23, 23 | 45, 36, 35 | 48, 39, 39 | 39, 34, 34 |
| Road, day 1, full dusk, feet | 19, 3, 4 | 30, 2, 5 | 44, 21, 21 | 47, 30, 30 | 38, 34, 36 |
| Sidewalk, day 1, full dusk, upper | 11, 8, 8 | 18, 14, 14 | 35, 30, 30 | 41, 37, 37 | 35, 34, 35 |
| Sidewalk, day 1, full dusk, feet | 10, 7, 9 | 18, 12, 15 | 35, 25, 27 | 41, 36, 37 | 34, 42, 44 |
| Crosswalk, day 1, full dusk, upper | 12, 9, 10 | 21, 19, 19 | 40, 38, 38 | 47, 44, 44 | 39, 37, 37 |
| Crosswalk, day 1, full dusk, feet | 11, 4, 5 | 21, 2, 5 | 40, 21, 21 | 47, 31, 31 | 39, 34, 36 |
| Road, day 9, full dusk, upper | 16, 12, 12 | 26, 18, 18 | 38, 30, 30 | 42, 33, 33 | 31, 28, 29 |
| Road, day 9, full dusk, feet | 16, 6, 8 | 25, 7, 11 | 38, 18, 19 | 42, 27, 28 | 31, 31, 34 |
| Sidewalk, day 9, full dusk, upper | 9, 7, 8 | 16, 12, 13 | 33, 28, 29 | 39, 35, 36 | 30, 30, 30 |
| Sidewalk, day 9, full dusk, feet | 8, 9, 11 | 16, 15, 18 | 33, 26, 28 | 38, 35, 37 | 30, 40, 42 |
| Crosswalk, day 9, full dusk, upper | 11, 9, 10 | 21, 18, 18 | 39, 35, 35 | 43, 39, 39 | 32, 30, 31 |
| Crosswalk, day 9, full dusk, feet | 11, 7, 8 | 20, 8, 11 | 38, 18, 20 | 42, 28, 29 | 32, 32, 35 |
| Road, day 1, as it comes on, upper | 28, 25, 24 | 44, 38, 37 | 60, 52, 52 | 63, 56, 56 | 54, 49, 49 |
| Road, day 1, as it comes on, feet | 26, 15, 14 | 44, 24, 22 | 59, 41, 38 | 62, 47, 46 | 54, 44, 43 |
| Sidewalk, day 1, as it comes on, upper | 16, 12, 12 | 25, 21, 20 | 43, 38, 38 | 50, 46, 46 | 46, 46, 46 |
| Sidewalk, day 1, as it comes on, feet | 14, 5, 4 | 24, 11, 10 | 43, 32, 32 | 50, 42, 42 | 46, 45, 45 |
| Crosswalk, day 1, as it comes on, upper | 16, 14, 14 | 28, 25, 24 | 45, 44, 44 | 55, 54, 54 | 54, 52, 52 |
| Crosswalk, day 1, as it comes on, feet | 15, 11, 11 | 26, 22, 21 | 48, 41, 39 | 56, 48, 46 | 54, 45, 44 |
| Road, day 9, as it comes on, upper | 23, 20, 19 | 37, 30, 30 | 51, 44, 44 | 54, 48, 48 | 44, 40, 39 |
| Road, day 9, as it comes on, feet | 22, 10, 9 | 36, 17, 15 | 51, 32, 30 | 54, 39, 38 | 44, 36, 35 |
| Sidewalk, day 9, as it comes on, upper | 13, 10, 10 | 22, 18, 17 | 40, 36, 35 | 47, 44, 43 | 40, 40, 40 |
| Sidewalk, day 9, as it comes on, feet | 12, 4, 3 | 21, 8, 8 | 40, 28, 28 | 47, 39, 38 | 40, 40, 41 |
| Crosswalk, day 9, as it comes on, upper | 14, 12, 12 | 24, 22, 21 | 46, 44, 44 | 54, 51, 51 | 45, 43, 43 |
| Crosswalk, day 9, as it comes on, feet | 14, 10, 9 | 24, 17, 15 | 46, 33, 31 | 54, 40, 39 | 45, 36, 36 |

Upper keeps at least 0.71 of its distance without light at every step, 0.87 on average (picture C: 0.69 and 0.87). Pixel by
pixel it is less even: of the upper pixels, 81 in 100 keep four fifths of their own distance or come within 2 of it, and 58
at the weakest step (picture C: 81 and 59). Feet from 5 points on are at least 4.7 (picture C: 1.8, on the road).

**Where he stands matters.** The lit ground passes through a pale rim's own color in a band, as it does under any light this
strong. With `LAMP_RIMS_FOOT=30`, the man's foot at the light's lower edge and the light behind his head and shoulders, the upper
outline of a 1-point or 5-point rim keeps only 0.2 and 0.12 of its distance without light (picture C: 0.21 and 0.11), while
the feet, out of the light, read well (3.9 or more from the ground) and the median of the whole outline stays at 3.6 or more.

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

Footprint: 6 files, under 1.8 MB.
