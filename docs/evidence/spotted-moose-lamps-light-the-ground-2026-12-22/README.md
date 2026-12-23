# A lit lamp's glass shines and lays a soft light on the ground

**Claim.** As built from the player's choice (inbox #2655 in silky-bison): a lit lamp's glass keeps its own color and a soft warm light lies on
the ground under its head, faint as it comes on and stronger to dusk, under her, the walkers, shadows and the red rim of a
man shouting; out in the blackout and in the escape. Every step of that rim reads in the light's middle, on road, sidewalk and
crosswalk, and the first lamp to come on costs no slow frame.

**Source.** Commit `32e110caf181e35662ef151e3ffe3e0d8c023e85` for "before" in both comparisons, `escape-dark.png` and the draw
calls; `a683cca7ee95030f2fd35f245e2e5d759b34e27b` for the rest (both kept by `refs/pull/2652/head`).

**Limits.** One crossing of seed 4242 (days 3 and 9), and the escape city's start, at the
window's 1280 by 720, where the world is drawn at twice its size. The light is brought to its moment with `--day-length`, which
shortens the day's clock: the lamp reads the share of the light, so the look is a full day's at the same share. `--blackout`
stands in for the last night's sabotage, on day 3. Walks are scripts. The dusk of a short day in these runs ends the day a few
seconds later. The rims are measured on a stand of the game's own parts (lamp, light, rim, ground tiles, dusk), not in a played
street. The strip's two rows are a few px apart, since her walk ends a frame earlier or later from run to run.

## Pictures

Stills are `tools/shot.sh <file> <seconds> --player-view` and the flags below; the panels of `strip-before-and-now.png` are crops of them,
the upper row from the first light and the lower from the light as it is.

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

`rims-in-the-light.png` is crops of what the probe draws at full dusk of day 1: a man whose rim is what 1, 5, 15 and 40 points give it
(`ExcitementHalo`'s own color and strength), in the middle of a lamp's light. `old.svg` is the first light,
`git show 32e110caf181e35662ef151e3ffe3e0d8c023e85:art/props/street_lamp_light.svg`.

```sh
LAMP_RIMS_OUT=<folder> LAMP_RIMS_LIGHTS="first=old.svg=0.35" godot --path . --resolution 1280x720 --disable-vsync \
    res://tests/probes/spotted_moose_rims_in_the_lamp_light.tscn -- --no-save
```

The distance of the rim's color from the ground's (CIELAB, about 2 is the least an eye tells apart), the median over the rim's
pixels in the light's middle: with no light, in the first light, in the light as it is.

| | 1 point | 5 | 15 | 25 | 40 |
|---|---|---|---|---|---|
| Road, day 1, full dusk | 19, 3, 10 | 31, 2, 16 | 45, 21, 29 | 48, 30, 34 | 39, 33, 28 |
| Road, day 9, full dusk | 16, 6, 8 | 25, 6, 11 | 38, 18, 24 | 42, 27, 29 | 31, 31, 22 |
| Sidewalk, day 1, full dusk | 10, 7, 5 | 18, 12, 9 | 35, 25, 25 | 41, 35, 33 | 35, 41, 31 |
| Sidewalk, day 9, full dusk | 8, 9, 4 | 16, 14, 8 | 33, 25, 23 | 38, 34, 31 | 30, 40, 28 |
| Crosswalk, day 1, full dusk | 13, 4, 9 | 23, 2, 17 | 40, 21, 30 | 47, 31, 35 | 39, 34, 29 |
| Crosswalk, day 9, full dusk | 12, 7, 8 | 21, 7, 12 | 39, 18, 24 | 42, 27, 30 | 32, 31, 23 |
| Road, day 1, as it comes on | 27, 20, 21 | 44, 33, 35 | 60, 48, 50 | 63, 53, 54 | 55, 48, 47 |
| Road, day 9, as it comes on | 22, 15, 17 | 37, 25, 28 | 51, 40, 42 | 55, 45, 46 | 44, 38, 37 |
| Sidewalk, day 1, as it comes on | 14, 9, 10 | 25, 16, 18 | 43, 36, 37 | 50, 45, 45 | 46, 44, 43 |
| Sidewalk, day 9, as it comes on | 12, 7, 8 | 22, 13, 15 | 40, 33, 34 | 47, 41, 41 | 40, 38, 37 |
| Crosswalk, day 1, as it comes on | 18, 14, 15 | 34, 25, 27 | 53, 44, 45 | 56, 54, 54 | 54, 48, 48 |
| Crosswalk, day 9, as it comes on | 16, 11, 12 | 28, 21, 22 | 46, 40, 42 | 54, 46, 47 | 45, 39, 38 |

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
