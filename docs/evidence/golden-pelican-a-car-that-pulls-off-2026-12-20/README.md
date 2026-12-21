# A car that pulls off warns her in time

**The claim.** A car of the crowd that speeds up toward her sounds its horn as long before its nose reaches her as
one at its own speed does, and one that would pull off nearer her than such a horn reaches stands until it has
warned her for a horn, so no car pulls off at her inside a fair horn, only after one. Over played walks this removes
the pull-offs at her that main has, adds no strikes, and costs no measurable time in the crowd's tick. Queues wait
for her longer, by seconds, and a queue held for her can back up through a junction box behind it.

**The revisions.** Main is 948017aedf39347c29da341ddb3c7b152752272d. Here is
32905e743de9188316457cd5cca9047a3089b995, on the branch of the pull request that adds this folder (`refs/pull/2479/head`). Both
probes below were copied into a checkout of main and run there unchanged; the walks probe's header comment was
corrected after the runs, and nothing it does changed.

## Played walks

    tools/test.sh probes/golden_pelican_pull_off_walks.gd

`walks-main.txt` and `walks-here.txt` are its `PULL_OFF_WALK_JSON` lines on each revision; the probe's header says
what each field is. Four crowds (city 4242 day 1, 90210 day 9, 478156010 day 13, 31337 day 5) are each walked eight
ways for a minute after ten seconds' warm-up, on today's streets. Totals over the four crowds, main → here:

| Walk | Horns | Strikes | Pulled off at her nearer than a horn reaches | Speeding up, her beyond a horn at its speed and within one speeding up | Car-seconds standing for her | Longest stand for her (s) | Stands for her ended by pulling off at her | Car-seconds under 20 px/s in a junction box |
|---|---|---|---|---|---|---|---|---|
| over the main road mid-block | 87 → 87 | 3 → 3 | 0 → 0 | 1 → 1 | 8.4 → 8.4 | 0.47 → 0.47 | 0 → 0 | 59.6 → 59.6 |
| over the main road at a crosswalk | 88 → 94 | 4 → 4 | 4 → 0 | 17 → 10 | 23.7 → 25.3 | 0.47 → 0.47 | 3 → 0 | 45.8 → 45.8 |
| over the main road at a crosswalk, standing in its lane | 55 → 54 | 4 → 4 | 10 → 5 | 38 → 25 | 140.5 → 200.8 | 6.5 → 6.5 | 10 → 5 | 167.1 → 244.2 |
| over a street mid-block | 59 → 60 | 4 → 4 | 0 → 0 | 1 → 1 | 0.0 → 0.3 | 0 → 0.27 | 0 → 0 | 66.0 → 66.0 |
| over a street at a crosswalk | 5 → 5 | 0 → 0 | 0 → 0 | 0 → 0 | 212.0 → 212.0 | 0.47 → 0.47 | 0 → 0 | 312.3 → 312.3 |
| over a street, stopping in its middle | 45 → 46 | 4 → 4 | 0 → 0 | 4 → 3 | 0.0 → 0.0 | 0 → 0 | 0 → 0 | 61.4 → 61.4 |
| down the main road | 105 → 100 | 1 → 1 | 9 → 0 | 30 → 19 | 45.5 → 54.1 | 2.23 → 2.23 | 9 → 0 | 12.9 → 19.1 |
| down a street | 60 → 50 | 0 → 0 | 8 → 0 | 22 → 5 | 9.1 → 13.5 | 1.1 → 1.73 | 8 → 0 | 25.4 → 35.7 |
| **all** | 504 → 496 | 20 → 20 | 31 → 5 | 113 → 64 | 439.2 → 514.4 | 6.5 → 6.5 | 30 → 5 | 750.5 → 844.1 |

- **On main the pull-offs at her come where a light turns green with her on the main road's crosswalk in front of
  the first car, and where a queue pulls off with her walking down its lane.** Crossing mid-block, none: a car that
  stood there stood for her on an ordinary street's crosswalk, which spares her already, and drove on once she left.
- **The five left here are the patience**: in the walk that stands six seconds in the main road's lane, the car at
  the light stands for her, sounds its horn after 1.7 s and drives off 1.6 s after that, a horn after the horn began.
- **Eleven of the 32 walks moved every walker and car to the same place on every tick** (`places`), those that keep
  her out of every car's reach.
- **The car-seconds in junction boxes** count every car slower than 20 px/s in a box, a turn waited for included. In
  the ordinary walks they rise by 16.5 s: one car of 6.2 s (4242, down the main road) that drove into a box behind
  a car still rolling and then stood there when that car stood, the way of the entry pebbly-gecko (the last car of
  a queue stops in the junction); three of 1.2 to 1.3 s, cars in a street's box she walked down the middle of,
  standing for her in front of them; and 6.7 s in one walk (4242, down a street) whose traffic went another way
  once a car stood for her, none of its stands in a box being for her or behind a car standing for her. In the walk that stands six seconds in the main road's lane they rise by 77 s,
  66 of them in one crowd (31337), where the queue held behind the car that stands for her backs up through the two
  boxes behind it and cars drive in behind cars still rolling, again pebbly-gecko's way; on main the car at the light
  pulls off at her instead.

**The limits.** The walks keep her on the road far more than a played day does, and one of them stands still in a
lane on purpose. They say where a car behaves differently, not what a day costs.

## The crowd's tick

    tools/test.sh probes/golden_pelican_pull_off_tick_cost.gd

`tick.txt` is its lines, one process a side in turn: six rounds with main first, then ten with here first, on a
machine running other work beside it. Two crowds, each walked up and down the main road on its middle line and on
its sidewalk, the mean tick in µs over thirty seconds after five. The least over every round, main → here:

| City, day, walk | Main | Here |
|---|---|---|
| 4242, 1, on the road | 3897.1 | 3893.0 |
| 4242, 1, on the sidewalk | 3907.3 | 3918.5 |
| 478156010, 13, on the road | 1632.2 | 1634.7 |
| 478156010, 13, on the sidewalk | 1615.4 | 1607.8 |

Within 0.3 % either way, less than a round's spread of about 1 %. The crowds do not move alike on the two sides,
since she crosses side streets on both walks, so this is the whole tick on each, not the new lines alone.

## Each check without its line

`without-each-line.txt` is `tests/test_tuning_fairness.gd` run with one line of the change taken out at a time: the
line, then the checks that fail.

Evidence footprint: 5 files, about 110 KB.
