# jolly-penguin: whoever of the crowd stands has a small motion, in the game

Evidence for the queue entry jolly-penguin, its crowd walkers: somebody of the crowd who stands breathes, shifts their weight and turns
their head, each by waits of their own.

**Why.** Every person who stands in one place is to have some motion, "even if it's just a blink or something" (inbox #2418 in
speckled-marmot). Shown the two clips below, the player answered, direct quote: "New: people who stand still move a little - yes"
(inbox #2601 in misty-hare).

**Claim.** In the running game a standing walker's picture changes while they stand, two who stand side by side do not move in step, nobody
walks elsewhere than before. The motion's own work is a few microseconds a tick, and switched off and on inside one running game it
costs no time that can be measured ("Redraws and frame time"). **Limits.** Few seeds,
one busy desktop computer, and **no phone**. The before and the now of the clips and of the frame records are the same tree with one part
swapped, not two releases. Who stands how often is not measured: the counts are of a few runs with a player who stands or walks blind.

**Where the numbers come from.** `refs/pull/2607/head` holds every commit named here
(`git fetch origin refs/pull/2607/head`).

- The clips: before is `src/crowd/walker_look.gd` and `walker_figure.gd` of `45dff8d6cc770be38698e2abce31c638a28c0e2b` over the tree of
  `0e5a63a0b413fb7548768c630703453b70639e1b`, now is that tree.
- The frame records: day 4's pairs and day 1's runs 1 to 3 at `7aa6c862df0f9926540690a6abaaaf6934ce61c1`, runs 7 to 13 at
  `ec9ada78fc9ba948b63fb6ffa937529eca5e2400`, and every later run at `791f5fa820238d050c70609d179062f4b71d1270`. "Off" is that tree
  with the one line of `walker_look.gd` that runs the motion (`_motion.run_on(…)`) commented out, so a stander keeps the first standing
  picture.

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
byte for byte, and 46 of the walk's own pictures and shadows differ by at most 4 pixels and 5 of 255, none of them touched here. 45 of
those are the pictures kept from the walk of 8, as the walk's record counts them; one more, a different one from run to run, can differ by
a single step of 255 in one pixel (`walker_front_trim_by_hand_22.png` or `_25.png` in two runs). 94 new pictures of 26×42: the coat for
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

Day 1, the median of a frame's work, "on" less "off" in ms, pair by pair. Runs 4 to 6 were stopped and are not used. The load is the
machine's one-minute load on 24 cores.

| Series | Which side ran first | Load | On less off, each pair | On higher in |
|---|---|---|---|---|
| Runs 1 to 3 | off | 7 to 8 | +0.58, +2.63, +1.37 | 3 of 3 |
| Runs 7 to 13 | on in 7 to 10 and 12, off in 11 and 13 | 10 to 35 | +1.56, +0.79, -15.88, +0.10, -0.49, +11.22, +1.49 | 5 of 7 |
| Runs 14 to 18 | turning, on in 14 | 7 to 12 | -0.39, +0.55, +1.14, +0.29, +2.18 | 4 of 5 |
| Six rounds of three | turning | 10 to 27 | +1.46, +1.02, +0.30, +1.66, +3.88, +2.30 | 6 of 6 |

Pairs 9 and 12 were taken in a load spike and compare nothing. **Running "on" first does not turn it round.** The six rounds of three
held a third side, a control: the motion on, in a tree modified only by a comment added at the file's end, since the game reads
`git status` at boot and every "off" tree is a modified one. The control less "off" is +2.18, +0.69, +0.86, +0.21, +2.18, +3.58, and "on"
less the control is -0.72, +0.32, -0.55, +1.45, +1.70, -1.28: a modified tree is not the reason.

**Where it lies.** In the six rounds every timed column of the record is higher with the motion by 8 to 14% of itself, the events' step and
the cues, which the motion does not touch, as much as the crowd's. Draw calls, drawn objects and primitives are equal, and the redraws
differ by 1.15 a second in 2256. A temporary counter in a headless run found one walker standing on day 1's whole map and its motion
taking about 4 microseconds a tick, the counter's own cost included.

**Headless it does not show.** Five pairs of the same day with `--headless --disable-vsync`, load 15 to 31, "on" less "off":
-1.18, -0.27, -8.84, -1.48, +2.97.

**Early in the same runs it does not show either.** The motion changes the stander's picture from frame 60 on, at about the same rate
throughout, yet of the 21 pairs "on" is higher in 10 over frames 60 to 300 and in 11 over frames 300 to 600. The lean is in the last
20 seconds alone.

**Inside one running game it is not there.** The review of this pull request switched the motion off, on and to 40 times its speed inside
one game, so that process, window, pages and load are the same for all three
([its figures](https://github.com/JosuaKrause/nappy/pull/2607#pullrequestreview-6464394003)): a switch in `WalkerLook.advance()` that scales the seconds given to `run_on()` by 0, 1 or
40, turned every 60 process frames in an order that changes, the records read by their `process_frame` column. Day 1, seed 4242, a real
window on a graphics card, six runs of 4020 frames, load 10 to 13, 126 comparisons of neighboring blocks:

| | Median of a frame's work, less "off" | 95% interval | Higher in |
|---|---|---|---|
| Motion on | -0.19 ms | -0.61 to +0.13 | 55 of 126 |
| Motion 40 times as fast (about 26 more crowd redraws a second) | -0.02 ms | -0.53 to +0.24 | 63 of 126 |

A cost of 1 ms is outside both intervals, and 40 times the dose shows nothing. **So the 1 ms is not the motion's**: separate runs differed
by that much in their last 20 seconds. Why they leaned one way is not known. No phone was measured.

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
