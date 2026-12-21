# A car that pulls off warns her in time

**The claim.** A car of the crowd that speeds up toward her sounds its horn as long before its nose reaches her as
one at its own speed does, and one that would pull off nearer her than such a horn reaches, with her in its path,
stands until it has warned her for a horn, so no car pulls off at her inside a fair horn, only after one. A car she
stands beside, out of its path, drives past her, and one about to turn off its line short of her, round or into a
side street, neither stands nor sounds its horn for her. Over played walks this removes the pull-offs at her that main has,
adds no strikes, and costs no measurable time in the crowd's tick. A queue held for her waits seconds longer and can
back up through a junction box behind it.

**The revisions.** Main is 948017aedf39347c29da341ddb3c7b152752272d. Here is
d59d2909edd6799b858fd2af0f5cb3765ce44acc, on the branch of the pull request that adds this folder
(`refs/pull/2479/head`). Both probes below and the recipe were run on a checkout of main unchanged. The walks were
run again on 07bfded3afeea72a63236a9ba629a46b0d16ff8f, which adds the turn short of her, and came out byte for byte
the same as `walks-here.txt`: no car in them was turning off short of her.

## The light turns green with her in front of the first car

`recipe.json` is the scene: day 1, the main road on corridor 5, one car of the crowd at 130 px/s coming north up
the main road to the light at its junction with the sixth street, which is red, and she standing on the crosswalk
in its lane; the light turns green about six seconds in. Recorded on each revision with

    tools/record.sh --out green.mp4 -- --recipe recipe.json --recipe-mode scripted --invincible

`green-main.gif` and `green-here.gif` are the seconds from 5.0 to 11.5 of each recording at twelve frames a second,
cropped to the crosswalk and the car; `green-main.png` and `green-here.png` are the same at four frames a second,
side by side, each frame with its time. The mark over her blinks, so a frame between two blinks shows none.

- **On main** the light turns green at 6.0 s, the car pulls off at once, its horn sounds at 6.25 s and its nose is
  at her at 7.0 s: three quarters of a second's warning where walking off the road fairly takes 1.39 s.
- **Here** it stands through the green; its horn sounds at about 7.5 s, it moves off at about 9.2 s and reaches
  her at 10.25 s, so the horn is 2.75 s before it reaches her.
- `--invincible` keeps the day running, so the car drives through her rather than ending the day.

## Played walks

    tools/test.sh probes/golden_pelican_pull_off_walks.gd

`walks-main.txt` and `walks-here.txt` are its `PULL_OFF_WALK_JSON` lines on each revision; the probe's header says
what each field is. Four crowds (city 4242 day 1, 90210 day 9, 478156010 day 13, 31337 day 5) are each walked eight
ways for a minute after ten seconds' warm-up, on today's streets. "In her path" is as near a car's line as its
strike reaches, 14 px. Totals over the four crowds, main → here:

| Walk | Horns | Strikes | Pulled off at her in its path nearer than a horn reaches | Speeding up, her in the horn's band beyond a horn at its speed and within one speeding up | Car-seconds standing with her in its path | Longest such stand (s) | Such stands ended by pulling off at her | Car-seconds under 20 px/s in a junction box |
|---|---|---|---|---|---|---|---|---|
| over the main road mid-block | 87 → 87 | 3 → 3 | 0 → 0 | 1 → 1 | 5.4 → 5.4 | 0.3 → 0.3 | 0 → 0 | 59.6 → 59.6 |
| over the main road at a crosswalk | 88 → 99 | 4 → 4 | 2 → 0 | 17 → 17 | 15.2 → 16.1 | 0.3 → 0.3 | 1 → 0 | 45.8 → 45.8 |
| over the main road at a crosswalk, standing in its lane | 55 → 54 | 4 → 4 | 10 → 5 | 38 → 28 | 137.7 → 197.9 | 6.33 → 6.33 | 10 → 5 | 167.1 → 244.1 |
| over a street mid-block | 59 → 60 | 4 → 4 | 0 → 0 | 1 → 1 | 0.0 → 0.1 | 0 → 0.13 | 0 → 0 | 66.0 → 66.0 |
| over a street at a crosswalk | 5 → 5 | 0 → 0 | 0 → 0 | 0 → 0 | 136.1 → 136.1 | 0.3 → 0.3 | 0 → 0 | 312.3 → 312.3 |
| over a street, stopping in its middle | 45 → 47 | 4 → 4 | 0 → 0 | 4 → 4 | 0.0 → 0.0 | 0 → 0 | 0 → 0 | 61.4 → 61.4 |
| down the main road | 105 → 109 | 1 → 1 | 0 → 0 | 30 → 30 | 3.0 → 3.0 | 0.3 → 0.3 | 0 → 0 | 12.9 → 12.9 |
| down a street | 60 → 60 | 0 → 0 | 0 → 0 | 22 → 22 | 0.6 → 0.6 | 0.3 → 0.3 | 0 → 0 | 25.4 → 25.4 |
| **all** | 504 → 521 | 20 → 20 | 12 → 5 | 113 → 103 | 298.0 → 359.2 | 6.33 → 6.33 | 11 → 5 | 750.5 → 827.5 |

- **On main the pull-offs at her in its path come where a light turns green with her on the main road's crosswalk
  in front of the first car.** Crossing mid-block, none: a car that stood there stood for her on an ordinary
  street's crosswalk, which spares her already, and drove on once she left.
- **The five left here are the patience**: in the walk that stands six seconds in the main road's lane, the car at
  the light stands for her, sounds its horn after 1.7 s and drives off 1.6 s after that, a horn after the horn began.
- **Twenty of the 32 walks moved every walker and car to the same place on every tick** (`places`), among them both
  walks down a road's middle line, where she is 16 px from each lane's line and so in no car's path.
- **The horns rise by 17**: a car speeding up past her in the horn's band, out of its path, sounds a little earlier
  than on main, which splits or joins a few horns, in walks whose cars moved the same as well as in others.
- **The car-seconds in junction boxes** count every car slower than 20 px/s in a box, a turn waited for included.
  In the seven ordinary walks they are the same on both, 583.4 s. In the walk that stands six seconds in the main
  road's lane they rise by 77 s, 66 of them in one crowd (31337), where the queue held behind the car that stands
  for her backs up through the two boxes behind it and cars drive in behind cars still rolling, the way of the
  entry pebbly-gecko (the last car of a queue stops in the junction); on main the car at the light pulls off at her
  instead.

**The limits.** The walks keep her on the road far more than a played day does, and one of them stands still in a
lane on purpose. They say where a car behaves differently, not what a day costs.

## The crowd's tick

    tools/test.sh probes/golden_pelican_pull_off_tick_cost.gd

`tick.txt` is its lines, one process a side in turn, eight rounds with main first, on a machine running other work
beside it. Two crowds, each walked up and down the main road on its middle line and on its sidewalk, the mean tick
in µs over thirty seconds after five. The least over every round, main → here:

| City, day, walk | Main | Here |
|---|---|---|
| 4242, 1, on the road | 3873.4 | 3887.1 |
| 4242, 1, on the sidewalk | 3900.8 | 3895.1 |
| 478156010, 13, on the road | 1619.2 | 1620.5 |
| 478156010, 13, on the sidewalk | 1596.7 | 1593.5 |

Within 0.35 % either way, less than a round's spread of one to two per cent; the medians are up to 2 % apart, with
another agent's Godot runs beside these. The crowds do not move alike on the two sides, since she crosses side
streets on both walks, so this is the whole tick on each, not the new lines alone.

## Each check without its line

`without-each-line.txt` is `tests/test_tuning_fairness.gd` run with one line of the change taken out at a time: the
line, then the checks that fail. The first five were run on d59d2909edd6799b858fd2af0f5cb3765ce44acc, the last three,
on the turn short of her, on 07bfded3afeea72a63236a9ba629a46b0d16ff8f, whose suite has the turn's cases as well.

Evidence footprint: 10 files, about 1.3 MB.
