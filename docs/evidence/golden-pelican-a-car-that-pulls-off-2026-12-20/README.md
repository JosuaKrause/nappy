# A car that pulls off warns her in time

**The claim.** A car of the crowd that speeds up toward her sounds its horn as long before its strike reaches her as
one at its own speed does, and one that would pull off nearer her than such a horn reaches, where its strike's way
covers her, stands until it has warned her for a horn, so no car pulls off at her inside a fair horn, only after one.
Whether a car reaches her is asked of the way it will drive, straight on or round a turn it is committed to, at the
strike's 14 px for the stand and at the horn's band of 28 px for the horn: a car she stands beside drives past her
and sounds its horn's band as it goes, as on main; one turning off its line short of her neither stands nor sounds
for her; one whose arc swings over her, or brings it back down the other lane at her, stands and warns her in time,
its arc already begun included. Over played walks this removes the pull-offs at her that main has, adds no strikes,
leaves the horn before every strike as it is on main, and costs under one per cent of the crowd's tick, inside the rounds' spread. A queue held
for her waits seconds longer and can back up through a junction box behind it.

**The revisions.** Main is 04fca138aa57814cf0710dc6430d1c8c45390340. Here is the branch of the pull request that adds
this folder (`refs/pull/2479/head`) at the commit that last wrote these files. The walks and the checks without each
line were run on both as they are now; the tick on 2c50d761c30b813b5a5ddc1a92a6cb92103012e5, before a car inching off
beside her below 20 px/s was made silent, a branch of the horn that adds no work. The light turning green was recorded on main
948017aedf39347c29da341ddb3c7b152752272d and on d59d2909edd6799b858fd2af0f5cb3765ce44acc, the first version of
this change, whose car standing on her line at a light does what this one's does; the walks on the two mains moved
every walker and car to the same place on every tick.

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
strike reaches, 14 px; "the horn's band" is twice that. Totals over the four crowds, main → here:

| Walk | Horns | Strikes | Pulled off at her in its path nearer than a horn reaches | Speeding up, her in the horn's band beyond a horn at its speed and within one speeding up | Car-seconds standing with her in its path | Longest such stand (s) | Such stands ended by pulling off at her | Car-seconds under 20 px/s in a junction box |
|---|---|---|---|---|---|---|---|---|
| over the main road mid-block | 87 → 87 | 3 → 3 | 0 → 0 | 1 → 1 | 5.4 → 5.4 | 0.3 → 0.3 | 0 → 0 | 59.6 → 59.6 |
| over the main road at a crosswalk | 88 → 96 | 4 → 4 | 2 → 0 | 17 → 17 | 15.2 → 16.1 | 0.3 → 0.3 | 1 → 0 | 45.8 → 45.8 |
| over the main road at a crosswalk, standing in its lane | 55 → 54 | 4 → 4 | 10 → 5 | 38 → 28 | 137.7 → 197.9 | 6.33 → 6.33 | 10 → 5 | 167.1 → 244.1 |
| over a street mid-block | 59 → 60 | 4 → 4 | 0 → 0 | 1 → 1 | 0.0 → 0.1 | 0 → 0.13 | 0 → 0 | 66.0 → 66.0 |
| over a street at a crosswalk | 5 → 5 | 0 → 0 | 0 → 0 | 0 → 0 | 136.1 → 136.1 | 0.3 → 0.3 | 0 → 0 | 312.3 → 312.3 |
| over a street, stopping in its middle | 45 → 47 | 4 → 4 | 0 → 0 | 4 → 4 | 0.0 → 0.0 | 0 → 0 | 0 → 0 | 61.4 → 61.4 |
| down the main road | 105 → 108 | 1 → 1 | 0 → 0 | 30 → 30 | 3.0 → 3.0 | 0.3 → 0.3 | 0 → 0 | 12.9 → 12.9 |
| down a street | 60 → 62 | 0 → 0 | 0 → 0 | 22 → 22 | 0.6 → 0.6 | 0.3 → 0.3 | 0 → 0 | 25.4 → 25.4 |
| **all** | 504 → 519 | 20 → 20 | 12 → 5 | 113 → 103 | 298.1 → 359.2 | 6.33 → 6.33 | 11 → 5 | 750.5 → 827.5 |

- **On main the pull-offs at her in its path come where a light turns green with her on the main road's crosswalk
  in front of the first car.** Crossing mid-block, none: a car that stood there stood for her on an ordinary
  street's crosswalk, which spares her already, and drove on once she left.
- **The five left here are the patience**: in the walk that stands six seconds in the main road's lane, the car at
  the light stands for her, sounds its horn after 1.7 s and drives off 1.6 s after that, a horn after the horn began.
- **The horn before every strike is the same on both** (`struck`, each strike in the window with the seconds since
  that car's horn began): eight strikes in the window, the same cars on the same ticks, with 0.3, 0.33, 0.03, 0.27,
  0.13, 0.03, 0.13 and 0.93 s of horn on each side. All eight are of her stepping into the lane of a car already
  moving, which no horn can be early enough for; the other twelve strikes come in the warm-up.
- **The horns rise by 15**: a car fast enough to strike speeding up past her in the horn's band sounds a little earlier than on main, which
  splits or joins a few horns. The walks down a road's middle line, where she is 16 px from each lane's line, in no
  car's path and inside every car's horn's band, sound as on main or a little more (105 → 108, 60 → 62).
- **A car inching off beside her below 20 px/s is silent, as on main**: one that slow, speeding up with only its
  horn's band over her, counts its horn from its middle at the speed it has. Counted speeding up instead, the walks
  had 522 horns rather than 519, three more at the main road's crosswalk, the strikes and their horns the same.
- **Twenty of the 32 walks moved every walker and car to the same place on every tick** (`places`), both walks down
  a road's middle line among them.
- **The car-seconds in junction boxes** count every car slower than 20 px/s in a box, a turn waited for included.
  In the seven ordinary walks they are the same on both, 583.4 s. In the walk that stands six seconds in the main
  road's lane they rise by 77 s, 66 of them in one crowd (31337), where the queue held behind the car that stands
  for her backs up through the two boxes behind it and cars drive in behind cars still rolling, the way of the
  entry pebbly-gecko (the last car of a queue stops in the junction); on main the car at the light pulls off at her
  instead.

**The limits.** The walks keep her on the road far more than a played day does, and one of them stands still in a
lane on purpose. They say where a car behaves differently, not what a day costs. Few cars in them turn near her, so
the table of cases in the suites, not the walks, is what holds a turning car.

## The crowd's tick

    tools/test.sh probes/golden_pelican_pull_off_tick_cost.gd

`tick.txt` is its lines, one process a side in turn, eight rounds with main first, on a machine running other work
beside it. Two crowds, each walked up and down the main road on its middle line and on its sidewalk, the mean tick
in µs over thirty seconds after five. Every car in the horn's watch asks its way twice a tick she is on the road,
and a car committed to a turn sweeps its arc a px at a time for each. The least over every round, main → here:

| City, day, walk | Main | Here |
|---|---|---|
| 4242, 1, on the road | 3891.6 | 3886.8 |
| 4242, 1, on the sidewalk | 3894.2 | 3904.1 |
| 478156010, 13, on the road | 1628.0 | 1641.7 |
| 478156010, 13, on the sidewalk | 1612.1 | 1612.9 |

Within 0.84 % either way, under a round's spread of 1.3 to 3 per cent; the medians are within 0.83 %. The one
reading above half a per cent, day 13 on the road, is 0.84 % on its least and 0.82 % on its median, so a cost of the
sweep there of that size is not ruled out. The crowds do not move alike on the two sides, since she crosses side
streets on both walks, so this is the whole tick on each, not the new lines alone.

## Each check without its line

`without-each-line.txt` is the five suites of the contract (`tests/test_tuning_fairness.gd`, `tests/test_car_strike.gd`
and the table, `tests/test_tuning_fairness_table_64.gd`, `_96.gd` and `_128.gd`) run with one line of the change
taken out at a time: the line, the checks that fail counted by suite, way and what went wrong, and the first failure
of each. Twelve lines were taken out on 2c50d761c30b813b5a5ddc1a92a6cb92103012e5, whose `src/` and `tests/` are this
revision's but for a car inching off beside her, and the thirteenth, that car's silence, on the revision here. As it
stands, every check passes; each line taken out fails between 3 and 596 checks.

Evidence footprint: 10 files, about 1.3 MB.
