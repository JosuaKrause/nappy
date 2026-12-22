# leafy-stork: the people of the city walk in 32 pictures, in the game

Evidence for the queue entry leafy-stork: the crowd's modelled pedestrian walks in 32 pictures to a cycle of two steps where it had
8, in both of its walks, and is drawn on the ground where the picture shown belongs. The grown-ups who leave a closed park are the same people.

**Why.** Of earlier clips the player found the feet planted only with 32 pictures going sideways, and up and down the screen a little
sliding is fine (inbox #2515); with people walking at the speeds they have, no sliding is needed at all (inbox #2499).

**Claim.** In the running game a pedestrian going east or west keeps the standing foot within 0.5 px of the game, one pixel of the
screen, where it strayed 16. Going north it slides 6 px a step where it slid 22. Nobody walks elsewhere than before. **Limits.**
One street and one seed; three pedestrians were followed, one standing of a foot each before. The slant was worked out from the model and not
measured. How the legs keep to the ground was logged over 80 seconds each of days 4 and 9 of one city, with their events. The times are of one busy desktop; no phone was measured. The clips are recordings, which the game draws once a tick.

## What is in the folder

- `walk-sideways.webp`: one street, before above and after below, at the size on screen and the game's speed.
- `feet-quarter-speed.webp`: the feet of two of them, three times as large at a quarter of the speed.
- `walk-at-the-crossing.webp`: people going up, down and across, stepping aside for her, before on the left and after on the right.
- `held-at-the-roadblock.webp`: somebody whose way a roadblock holds, twice as large, before on the left and after on the right.
- `render.py`: renders the pictures, the shadows and where the feet are, by the scripts the 8 were made with. `install.py`: puts them
  into the game's folders. `street_frames.gd`: keeps every picture a running game draws. `drift.py`: finds the standing foot in them.
  `steps.gd` logs what every walker covers and steps in a running game and `steps.py` compares the two. `clip.py`: the clips.
  `measured.json`: what `drift.py` and `steps.py` found.

## The pictures

650 of the pedestrian (170 before) and 520 of its shadow (136 before), on the canvases they had, 26×42 and 38×31. The model's own check
finds a standing foot moving 0.02 px at most in every view. Every fourth picture is the file the game had, moved and not rendered again: this
Blender gives 245 of those 288 to the bit, and the others at most 4 pixels apart by at most 5 of 255. The two standing pictures that differ
as little are kept the same way, and the 864 new ones come out byte for byte: `tools/render-models.sh --check crowd-walkers` runs `render.py` and
finds the same 45 each time.

One cycle covers 34.9 px, the ground the model's legs cover seen from the side: 1.3 to 2.1 cycles a second at 46 to 74 px a second, where 54 px gave
0.9 to 1.4. The camera shows 26.7 px of it on a slant and 22.4 up or down the screen, so there a foot slides 4.1 and 6.2 px while it stands.

The western views are the eastern ones mirrored, as before. The mirror swaps the legs, so a mirrored view now shows the picture half a cycle on, and
nobody changes legs in turning.

## The foot, measured in the running game

She stands still, so the view does. Every picture drawn is kept, between two ticks as well.

| | Foot moves over, each standing, px | In one drawn picture, px, at most |
|---|---|---|
| East, before | 15.6 | 3.9 |
| East, after | 0.45, 0.46, 0.45 | 0.4 |
| West, before | 16.1 | 4.4 |
| West, after | 0.45, 0.45, 0.45, 0.45 | 0.4 |
| North, before | 21.8 | 2.3 |
| North, after | 6.3 | 2.6 |

In one of two northern runs after, the script took a neighboring picture for the one shown now and then, which cuts standings in pieces; the
number is the longest piece and agrees with the model's 6.2.

## The legs and the ground, with the day's events on the street

The legs step what the ground a walker truly covered comes to along the way they are drawn facing. First built, they counted the ground
a walker asked for, which is another wherever a figure or a barrier holds a step back: at day 9's roadblock four people ran on the spot.

| City 4242, 80 seconds from the start | Day 4, first | Day 4, now | Day 9, first | Day 9, now |
|---|---|---|---|---|
| Ticks of walkers looked at | 359,256 | 359,256 | 98,811 | 98,811 |
| Stepped more than 0.6 px other than covered, along the way faced | 1,368 | 1 | 4,915 | 1 |
| Ran on the spot | 0 | 0 | 4,711 | 0 |
| A picture goes on by more than the covered ground asks, of 32, at most | 5.9 | 1.7 | 5.3 | 1.9 |
| Stepped backward, pushed back by a figure | 0 | 217 | 0 | 2 |

**What that row measures** is the steps against the ground covered along the way the walker faces (or against its length, whichever
is nearer), which is what the legs are handed. So it is near nothing by construction, and it cannot see a foot that slides across the
way they face. Against the whole step (the ground covered less the ground stepped along the way faced), a foot of somebody drawn
walking slips more than 0.6 px in these ticks (counted in the pull request's review; `steps.py` does not print it):

| | Ticks | Of walking ticks | Stretches of 10 ticks and more |
|---|---|---|---|
| Day 4 | 2,984 | 356,856 | 86 |
| Day 9 | 425 | 93,563 | 3 |
| City 90210, day 9 | 1,163 | 98,830 | 33 |

It is mostly people stepping aside: somebody at 46 px a second covers (-3, 1.5) px a tick, a way 27 degrees off level, and is drawn
walking at 45. The foot slips about 1 px a tick, some 5 px in one standing (worked out), beside the 4 px a slant has anyway. The rest
is people a figure pushes.

**No picture jumps.** One picture goes on by at most 5 in a tick, somebody hurrying. The ticks in which somebody is brought back in elsewhere
are left out.

**Somebody held in place stands** with both feet down once they have covered nothing for more than a fifth of a second, until when they stay in the step
they were in. That wait keeps the two pictures apart for somebody held and let go in turn: over these runs nobody put both feet down
twice within 14 ticks, about half a second. Four people were held so on day 9, all at the roadblock, and none on day 4.

**How quick the steps are.** A plain walk is 1.3 to 2.1 cycles a second. Quicker stretches of five ticks and more:

| | Day 4 | Day 9 |
|---|---|---|
| Stretches, of all walkers | 221 | 36 |
| How long, middle and longest | 0.5 s, 3.2 s | 0.25 s, 1.3 s |
| Cycles a second, least, middle and most | 2.4, 3.0, 3.8 | 2.8, 3.1, 3.9 |
| Quickest third of a second | 4.1 | 4.3 |

Stepping aside gives about 3, hurrying out of the way (1.7 times their pace) up to 3.6, and both at once the most.

## What it costs

| | Before | After |
|---|---|---|
| The crowd's page | 546×903, 356,044 bytes, 1.97 MB in memory | 928×1181, 807,250 bytes, 4.38 MB |
| The shadows' page | 1073×1600, 422,871 bytes, 6.87 MB | 1482×1500, 561,853 bytes, 8.89 MB |
| Draw calls, days 1 and 9 | 108, 109 | 108, 109 |
| Crowd drawings a second, day 1 (cars too) | 400 | 1,550 to 1,810 |
| Crowd drawings a second, day 9 | 118 | 540 to 620 |
| A frame between two ticks, day 1, 25 walkers on the screen | 1.54 / 0.72 ms | 1.64 / 0.93 ms |
| The same, day 9, 7 walkers | 1.47 / 0.71 ms | 1.55 / 0.78 ms |
| The crowd's tick, day 1 | 4.2 to 4.4 ms | 4.2 to 4.4 ms |
| The crowd's tick, day 9 | 1.2 to 1.3 ms | 1.2 to 1.3 ms |

Memory is 4 bytes a pixel: 4.4 MB more in all, on the two pages there were, and 590 KB more to download. The frames are the two parts that
differ, everything's `_process()` and everything's drawing, from the quietest of three runs a side taken in turn (load 6 to 10 on 24 cores).
So 25 walkers cost about 0.3 ms a frame and 7 about 0.15. The ticks are the least of two runs a side of `tests/probes/m159_crowd_tick_cost.gd`,
medians of 600 ticks.

**Only those who may be seen are drawn between two ticks.** Who stands in the 64 px round the screen that are kept ready is drawn once a tick, and
everybody else not at all. Three things brought the cost down from about 0.7 ms: that, the names of the pictures worked out once, and the way
somebody faces taken from the tick. On its own a walker's frame went from 16 to 7 microseconds, without the engine's part.

**Nobody moved.** `tests/probes/teal_osprey_crowd_and_redraws.gd` hashes every position, speed, heading, coat and view of the crowd at every tick
for 35 seconds: the nine hashes of three cities on days 1, 9 and 14 are the same before and after, and so are the twelve of the tick's probe. With the
events on the street, place, speed and view are the same at every tick of the runs above, before the legs followed the covered ground and after.

## Making it again

Before: `77a89ae9b3bc3d405e6e3279e0df08ec65fbcb29`, on this branch, whose crowd is the game's of before with the parents' new walk beside it. After:
`abd4826f288c86a2a3cc17795e6f3b2b4772ee05`, reachable through the pull request's `refs/pull/2548/head`: the foot, the costs and the
hashes. The legs and the ground: first `471926a37afa964853e2eec00170481ff8196edf`, now `e8903e993ed08a48ddec99c31add7b9a81830384`, which the clips
show beside `4bc20e762dba43af5ca6ccc5b3660f9bc753baa6`, the game without this walk. Blender 5.2.5 LTS, Godot 4.7.2. From the
repository root, with `$SCRATCH` a fresh folder; `install.py` runs once, on the game's 8 pictures:

```sh
HERE=docs/evidence/leafy-stork-crowd-walks-in-32-2026-12-21
blender --background --factory-startup --python-exit-code 1 --python $HERE/render.py -- --out "$SCRATCH/render"
uv run --with numpy python $HERE/install.py --from "$SCRATCH/render"
tools/bake-atlases.sh
```

The measured runs, in a worktree of each revision: copy `street_frames.gd` into the git-ignored `build/`, add the two lines `[autoload]` and
`StreetFrames="*res://build/street_frames.gd"` to the worktree's own git-ignored `override.cfg`, run the game, and take both away again.

```sh
FOOT_TICK=205 FOOT_COUNT=330 FOOT_SPEED=0.2 FOOT_OUT="$SCRATCH/foot-after" $GODOT --path . --resolution 1280x720 --disable-vsync -- \
  --player-view --no-focus-pause --no-save --no-telemetry --invincible --parent mother --no-title --seed 4242 --day 1 \
  --spawn arterial --walk 2s60p --after 80
D="uv run --with numpy python $HERE/drift.py --frames $SCRATCH/foot-after --art art/illustrated/crowd-walkers --feet $SCRATCH/render/feet.json"
$D --pictures 32 --view side --west --near 197,54 --to 240 --out "$SCRATCH/west.json"
$D --pictures 32 --view side --near 170,590 --to 215 --out "$SCRATCH/east.json"
$D --pictures 32 --view back --near 912,247 --from 180 --to 329 --out "$SCRATCH/north.json"   # 912,256 before
```

The clips are from one recording of each revision, the same flags with `--walk 2s30p --after 9` and `--write-movie "$SCRATCH/after/frame.png"
--fixed-fps 60` before the `--`:

```sh
C="uv run python $HERE/clip.py --before $SCRATCH/before --after $SCRATCH/after"
$C --from 420 --to 540 --box 60,440,700,560 --out walk-sideways.webp
$C --from 440 --to 520 --box 180,496,480,550 --larger 3 --slower 4 --out feet-quarter-speed.webp
$C --beside --from 270 --to 400 --box 470,120,910,490 --quality 38 --out walk-at-the-crossing.webp
```

The roadblock's is the same with `--day 9 --after 13`, no `--walk`, and a camera put at (3200, 3100) by a script named as `street_frames.gd` is:

```sh
$C --beside --larger 2 --from 420 --to 660 --box 560,330,740,490 --quality 50 --out held-at-the-roadblock.webp
```

The legs and the ground, with `Steps="*res://build/steps.gd"` as the line in `override.cfg`, in each revision and for `--day 4` and `--day 9`:

```sh
STEPS_TICKS=2400 STEPS_OUT="$SCRATCH/day-9" $GODOT --headless --fixed-fps 30 --path . -- --no-focus-pause --no-save --no-telemetry \
  --invincible --no-title --seed 4242 --day 9 --spawn arterial --after 100
uv run --with numpy python $HERE/steps.py "$SCRATCH/day-9"
```

The frames: `tools/run.sh --frame-record --after 13 --walk 2s30p --seed 4242 --day 1 --spawn arterial --invincible --no-title
--no-focus-pause --no-save --steady-camera`, and `--day 9`.
