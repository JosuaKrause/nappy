# jolly-penguin: whoever of the crowd stands has a small motion, in the game

Evidence for the queue entry jolly-penguin, its crowd walkers: somebody of the crowd who stands breathes, shifts their weight and turns
their head, each by waits of their own.

**Why.** Every person who stands in one place is to have some motion, "even if it's just a blink or something" (inbox #2418 in
speckled-marmot). Shown the two clips below, the player answered, direct quote: "New: people who stand still move a little - yes"
(inbox #2601 in misty-hare).

**Claim.** In the running game a standing walker's picture changes while they stand, two who stand side by side do not move in step, nobody
walks elsewhere than before, and on a desktop computer no time that can be told from the runs without it is spent. **Limits.** Few seeds,
one busy desktop computer, and **no phone**. The before and the now of the clips and of the frame records are the same tree with one part
swapped, not two releases. Who stands how often is not measured: the counts are of a few runs with a player who stands or walks blind.

**Where the numbers come from.** `refs/pull/N/head` holds every commit named here
(`git fetch origin refs/pull/N/head`).

- The clips: before is `src/crowd/walker_look.gd` and `walker_figure.gd` of `45dff8d6cc770be38698e2abce31c638a28c0e2b` over the tree of
  `0e5a63a0b413fb7548768c630703453b70639e1b`, now is that tree.
- The frame records: `7aa6c862df0f9926540690a6abaaaf6934ce61c1` for runs 1 to 3 and `ec9ada78fc9ba948b63fb6ffa937529eca5e2400` for runs 7
  to 13. "Off" is that tree with the one line of `walker_look.gd` that runs the motion (`_motion.run_on(…)`) commented out, so a stander
  keeps the first standing picture.

## What is in the folder

- `waiting-for-a-man-to-pass.webp`: a crossing on day 4, before above and now below it, at the size on screen and the game's speed.
- `one-beside-her-three-times-as-large.webp`: somebody who waits beside her on day 1, before on the left and now on the right.
- `stands.py`: renders the standing pictures from the model, and checks that no sole moves. `clip.py`: the clips.
- `standing_redraws.gd`: counts, in a running game, who stands on the screen and how often their picture changes. `stand_times.py`: reads
  redraws and frame times out of the frame records.
- `who_stands.gd`: who stands, how long and why. `look_there.gd`: puts the camera at a place while she stays where she is.

The three `.gd` files are autoloads for a worktree's own git-ignored `override.cfg`, never the game's: copy them into an ignored folder
such as `build/` and name them under `[autoload]`, as `LookThere="*res://build/look_there.gd"` with `LOOK_AT=x,y` in the environment,
`CountStands="*res://build/standing_redraws.gd"` or `WhoStands="*res://build/who_stands.gd"` with `STANDS_TICKS=1200`.

## The pictures

`tools/render-models.sh --check crowd-walkers` runs `stands.py` after the walk's script and compares: the 94 standing pictures come out
byte for byte, and 46 of the walk's own pictures and shadows differ by a few pixels, none of them touched here (the walk's record counts
45). 94 new pictures of 26×42: the coat for
the weight on both legs and on either, breath in and out, and the head, hands and legs for each of those looking ahead, left and right. From
the side no weight shift shows, so it has none. One coat serves the three looks: of the 52 figures with a turned head, none is off the
figure rendered whole by more than 8 of 255 on more than 9 pixels, and the largest difference is 74 of 255.

The breath goes down a pixel and not up, since the canvas has no room above the head. The crowd's page is 1176×1026 where it was 928×1181,
4.83 MB held in memory against 4.38 at four bytes a pixel.

## Redraws and frame time

```
"$GODOT" --path . --resolution 1280x720 --disable-vsync --fixed-fps 60 -- --frame-record --player-view --no-focus-pause \
  --no-save --no-telemetry --invincible --parent mother --no-title --seed 4242 --day DAY --spawn arterial --after 37
python3 stand_times.py RECORD.json ...
```

A real window. Day 4 with the camera at `LOOK_AT=5530,3000`, a crossing where people wait for a man who paces; day 1 with no camera. The
last twenty seconds of each record are read.

| | Standing in view | Changes of a standing picture a second | Crowd redraws a second, off / on |
|---|---|---|---|
| Day 4 | 4.37 | 4.65, of which 28 of 93 draw the same picture | 712.90 / 717.70 |
| Day 1 | 1.00 | 1.15, none the same picture | 2255.95 / 2257.10 |

The same picture drawn again is the weight shifting on somebody seen from the side, about 1.4 redraws a second in the busiest view measured.
It is left, since it is one redraw of a figure among seven hundred a second. A walker who walks is drawn anew in every drawn frame, so the
crowd's redraws a second move with the frame rate.

Day 4, three pairs of runs, the mean of the three, off / on: the rest of the process step 0.54 / 0.53 ms, drawing 0.57 / 0.57 ms, the
renderer 5.53 / 6.03 ms (the pairs differ by +0.78, +0.78 and -0.07 ms), the median of a frame's work 14.47 / 14.64 ms, draw calls equal.

Day 1, ten pairs, each off / on in ms. "First" is the side run first in the pair; runs 4 to 6 were stopped and are not used. The load is
the machine's one-minute load after each run, on 24 cores.

| Pair | First | Frame's work, median | Drawing, mean | Rest of the process step, mean | Load |
|---|---|---|---|---|---|
| 1 | off | 17.48 / 18.06 | 1.198 / 1.227 | 0.636 / 0.658 | 7.3 / 7.8 |
| 2 | off | 15.85 / 18.48 | 1.261 / 1.363 | 0.663 / 0.768 | 8.0 / 7.4 |
| 3 | off | 16.82 / 18.19 | 1.247 / 1.264 | 0.665 / 0.666 | 6.8 / 6.6 |
| 7 | on | 18.61 / 20.17 | 1.603 / 1.642 | 1.041 / 1.026 | 12.6 / 9.6 |
| 8 | on | 18.33 / 19.12 | 1.557 / 1.631 | 1.021 / 1.022 | 16.0 / 13.7 |
| 9 | on | 36.98 / 21.10 | 3.501 / 2.176 | 4.036 / 1.541 | 35.0 / 21.1 |
| 10 | on | 18.57 / 18.67 | 1.497 / 1.515 | 0.824 / 0.859 | 12.8 / 12.9 |
| 11 | off | 20.12 / 19.63 | 1.699 / 1.607 | 0.956 / 0.903 | 14.9 / 13.4 |
| 12 | on | 28.86 / 40.08 | 3.576 / 4.533 | 2.947 / 4.015 | 30.3 / 27.1 |
| 13 | off | 25.47 / 26.96 | 3.108 / 3.010 | 2.395 / 2.388 | 28.6 / 26 |

**What it shows.** The frame's work is higher with the motion in eight of the ten pairs and lower in two, and running "on" first does not
turn it round (pairs 7, 8 and 10). The differences are small beside what one side moves by between rounds, pairs 9 and 12 were taken in a
load spike and compare nothing, and no cause in the motion was found: the draw calls are equal, one walker stands in view, the redraws
differ by 1.15 a second in 2256, and one tick of one walker's motion takes 0.18 microseconds (timed headless, a million calls), so even all
234 of day 1's crowd standing would take 0.04 ms a tick. So no time is told as the motion's; why the pairs lean one way is not known.

## Who stands

Nobody of the crowd waits at a traffic light: only cars obey them. A walker stands while letting her or an event's figure by, while a body
holds their step and in the line at a checkpoint hut. `who_stands.gd`, headless with `--fixed-fps 30`, twelve runs of 40 seconds (seed 4242
days 9, 10 and 13 and seed 7 day 9, at each of the first three huts): never more than two stood on the screen at once, most stands at a hut
lasted under a tenth of a second and the longest 2.1 s. In other runs, with a throwaway logger that is not kept, somebody stood beside her
for as long as she stood, up to a minute on day 1, and people stood up to 30 s at the day-4 crossing above.

**Found and left.** Somebody who lets a figure by for long steps on for one tick when their wait of 2.5 s runs out, and is stopped again,
still drawn standing: a creep of about 2 px, the same before and now. It is the crowd's movement and not this change; the queue entry pebbly-goose holds it.

## Nobody moved

`tools/test.sh probes/teal_osprey_crowd_and_redraws.gd`, before and now: the nine hashes of where everybody walked are equal. It redraws as
good as the same (at most 0.03 a tick apart), since few stand there.

## Time at start

The boot's own line, "atlas pages held from startup in N ms", in a real window: main (`645ce428f89b71dca3258171f2aad130b3a9a0d6`) and the
branch (`ec9ada78fc9ba948b63fb6ffa937529eca5e2400`) in checkouts of their own, each with its own baked pages, 24 boots a side in turn
(`--quit-after 3 -- --no-focus-pause --no-save --no-telemetry --no-title --seed 4242`), at a load of 13 to 32. Before: 103 to 405 ms,
median 135. Now: 102 to 396 ms, median 153. The quicker half of each has a median of 119.5 and 118.5. The pairs differ either way by up to
300 ms, so no difference in the time at start can be told.
