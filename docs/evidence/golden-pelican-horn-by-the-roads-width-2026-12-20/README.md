# The horn from the car's nose and by the road's width

**The claim.** On today's streets a car's horn starts earlier by the half of the car in front of its middle,
26 px of its travel, and nothing else the crowd does changes. Timed against the width of the road, a car
driven at her warns her long enough to walk off it, on today's roads of 64 px and on the player's of 96 and 128.

**The revisions.** Main is ca831be0ca37dc1fc3332eff5aa77db3b1970d88. Here is
535ff8857dbde93f0f886c3ab5ca71a4912a6e9a, on the branch of the pull request that adds this folder (`refs/pull/2474/head`).

## One horn

`one-horn.png` is the same 0.47 s of the same scene on both, every fourth frame of a movie of 60 frames a second:
one car of the crowd at 130 px/s, the slowest a car drives, comes at her where she stands in its lane. `recipe.json` is
the scene. Recorded on each revision with

    tools/record.sh --out one.mp4 -- --recipe recipe.json --recipe-mode scripted --invincible

It shows when the horn starts, by her thought giving way to the mark over her head. It has no sound, and her
meter does not move in it.

## Two crowds, three walks

    tools/test.sh probes/golden_pelican_horn_walks.gd

`walks-main.txt` and `walks-here.txt` are the probe's lines on each revision, the probe copied into main. Each walk is
a minute after ten seconds' warm-up.

| City, day, walk | Horns, main | Horns, here | Seconds of horn, main | here | Charged where she walks, main | here | Strikes, both |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 4242, 1, over the main road | 34 | 35 | 44.3 | 46.4 | 980 | 982 | 1 |
| 4242, 1, down the main road | 38 | 38 | 74.0 | 80.0 | 1187 | 1213 | 0 |
| 4242, 1, down an ordinary street | 34 | 34 | 87.1 | 94.8 | 847 | 906 | 0 |
| 90210, 9, over the main road | 14 | 15 | 16.7 | 18.4 | 257 | 258 | 1 |
| 90210, 9, down the main road | 11 | 11 | 22.8 | 24.3 | 317 | 317 | 0 |
| 90210, 9, down an ordinary street | 9 | 9 | 16.0 | 17.0 | 191 | 194 | 0 |

- **Every walker and every car stood at the same place on every tick** of every walk (`places`).
- **The horns start 0 to 6 ticks earlier, thirty ticks to the second**, but for fifteen that start 7 to 27 earlier: cars
  that were braking or pulling off, and cars she was walking away from, for which 26 px takes longer.
  Those that start no earlier are cars she stepped in front of when they were already near.
- **Three horns are new and one is gone.** The new ones are cars whose longer reach found her on the road a moment
  before she left it. The one gone is the second of two from one car, which here sounds on through both.
- "Charged" is what the crowd emits where she stands, in points of the meter, summed over the minute, before the
  meter's own decay.

**The limits.** The walks keep her on the road for most of a minute, down the line between its two lanes, so they
hold far more horns than a played day. They say what changes, not what a day costs.

## Each check without its line

`without-each-line.txt` is `tests/test_tuning_fairness.gd` run with one line of the change taken out at a time: the
line's name, then the checks that fail.

Evidence footprint: 6 files, about 490 KB.
