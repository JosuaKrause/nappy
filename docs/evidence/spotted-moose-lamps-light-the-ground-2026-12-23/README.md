# A lit lamp's glass shines and lays a soft light on the ground

**Claim.** As built from the player's choice (inbox #2655): a lit lamp's glass keeps its own color and a soft warm light lies on
the ground under its head, faint as it comes on and stronger to dusk, under her, the walkers, shadows and the red rim of a
man shouting; out in the blackout and in the escape.

**Source.** Commit `32e110caf181e35662ef151e3ffe3e0d8c023e85` (kept by `refs/pull/2652/head`).

**Limits.** One crossing of seed 4242 (days 3 and 9), a second of seed 77 (day 14) for the rim, and the escape city's start, at the
window's 1280 by 720, where the world is drawn at twice its size. The light is brought to its moment with `--day-length`, which
shortens the day's clock: the lamp reads the share of the light, so the look is a full day's at the same share. `--blackout`
stands in for the last night's sabotage, on day 3. Walks are scripts. The dusk of a short day in these runs ends the day a few
seconds later.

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
| `red-rim-in-the-light.png` | 19, `--seed 77 --day 14 --spawn event:homeless_yeller --day-length 22 --press snapshot_burst 14`, the fourth frame |

The GIF is the burst's frames at its own spacing, cut to 500 by 330 px, the last held 0.7 s.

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
