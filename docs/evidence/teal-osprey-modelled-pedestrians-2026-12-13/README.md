# teal-osprey: the modelled pedestrians in the crowd

Evidence for the queue entry teal-osprey, item "Two walks of eight frames in the crowd".

**Claim.** The crowd's pedestrians are drawn from the modelled pedestrian, in two walks of eight
pictures and one standing picture a view, in the coats they had. The same people stand and walk in the
same places as before, and what the eight pictures cost does not show in the time of a frame.

**Limits.** The times are one street on one desktop computer; no phone and no browser was measured. The
clips of one pedestrian are put together from the pictures, the street is captured from the game. The
foot on the ground slides, since one walking cycle covers 54 pixels in every direction and the model's
own stride, seen from the game's camera, is 35 pixels east and west, 27 on the diagonals and 22 north
and south: by 10, 14 and 16 pixels a step.

## What is in the folder

- `street-before.png`, `street-after.png`: one frame of the same street, at the size on screen.
- `street-walking.gif`: the right side of it, moving, before and after side by side.
- `pace-2-usual.gif`, `pace-2-slowest.gif`, `pace-2-fastest.gif`: the pedestrian before and the modelled one
  in its two walks, going east, north and south-east at 60, 46 and 74 pixels a second, enlarged three
  times.
- `frames.png`: every picture, three times the game's size. A row a view (front, front diagonal, side,
  back diagonal, back); standing first, then the walk posed by hand, then the library's.
- `neighbors.png`: from the left, the modelled pedestrian standing and walking, the one it took the
  place of, a person standing in a park, the passer-by a van's man holds, and a policeman, at the
  game's size and three times it. The last three keep their drawings.
- `walkers.py` renders the pictures, `pace.py`, `sheet.py` and `street.py` put the others together, and
  `frame_times.py` reads the times. `walkers.py` takes the model and the two walks from
  `docs/evidence/speckled-magpie-blender-walker-2026-12-13/` and adds the standing picture and, for the
  back and the back diagonals, a head whose hair covers the ears and reaches the collar.

## The pictures

26 by 42 pixels each, the ground point at (13, 35), rendered straight at that size. The walks reach
11.8 pixels to one side and 12.7 to the other, 34.6 up and 6.6 down from the ground point, so no smaller
canvas with the point in its middle column holds them. 170 pictures: five views, coat and trim apart,
two walks of eight and one standing. Two runs into empty folders give the same files byte for byte
(Blender 5.2.5).

**The west is the east mirrored, and the mirrored picture is the true one.** Nothing on the model is on
one side only, the light comes from neither side, and the leg and the sleeve that are darker are the far
ones. `walkers.py --check-mirror` renders the model headed west, south-west and north-west, with the
other leg forward, and compares. The walk posed by hand differs in at most 5 pixels a picture, along
its edges. The library's differs in 66 to 127, out of the 2184 of the coat and the trim together: its
body was measured swaying a degree or two further to one side than to the other. Six pairs side by side
showed no difference to the eye.

The crowd's atlas page goes from 272 by 218 pixels to 522 by 490: from 39 KB to 197 KB as a file, and
from 0.2 MB to 1.0 MB in memory.

## Nobody moved

`tests/probes/teal_osprey_crowd_and_redraws.gd` steps the crowd for 35 seconds on three cities and three
days and hashes every walker's and car's position, speed, heading, coat, sector and mirror at every
tick. All nine hashes are the same before and after. It also counts the walkers in view, and how many
of them a tick (a thirtieth of a second) redraws because their picture changed:

| City | Day | Crowd | Hash, first 12 digits, before and after | In view | Redrawn a tick, before | After |
|---|---|---|---|---|---|---|
| 478156010 | 1 | 234 | 8a25d4dedec6 | 16.8 | 1.93 | 4.89 |
| 478156010 | 9 | 50 | 4fddb9bc3afe | 2.4 | 0.25 | 0.65 |
| 478156010 | 14 | 86 | 8e0ce0c1abcc | 5.2 | 0.55 | 1.38 |
| 4242 | 1 | 234 | c0157ace4665 | 16.2 | 1.84 | 4.65 |
| 4242 | 9 | 50 | 9d0fd9ecfb1e | 3.7 | 0.42 | 1.05 |
| 4242 | 14 | 86 | d3bf217a65b3 | 4.2 | 0.46 | 1.17 |
| 77 | 1 | 234 | 2beb8cd0fe46 | 19.1 | 2.15 | 5.47 |
| 77 | 9 | 50 | 429e9fd1b8fc | 4.0 | 0.46 | 1.16 |
| 77 | 14 | 86 | 6f2b591b192f | 4.5 | 0.52 | 1.29 |

That is two and a half times as many, not four, since a cycle covers more ground than before.

## The time of a frame

Day 1, the fullest crowd, on an arterial street, 16 seconds in a window, four runs of each, in the order
before, after, after, before, before, after, after, before. An Nvidia RTX 3080 Ti under WSL, a load of 2.0 to 2.5 on 24
cores throughout. The crowd's redraws count its cars too. "Redraw" is the time in which the redraws the
crowd asked for run; "work" is the whole frame without its idle time. Milliseconds a frame:

| Run | Frames | Crowd redraws a second | Redraw | Crowd tick | Draw | Render | Work, median | Work, 95th |
|---|---|---|---|---|---|---|---|---|
| before 1 | 931 | 225 | 0.33 | 2.42 | 0.86 | 6.88 | 11.39 | 20.68 |
| before 2 | 939 | 226 | 0.32 | 2.36 | 0.85 | 6.86 | 11.39 | 20.41 |
| before 3 | 883 | 224 | 0.35 | 2.60 | 0.89 | 7.13 | 12.44 | 21.78 |
| before 4 | 902 | 225 | 0.33 | 2.48 | 0.87 | 7.03 | 11.95 | 21.13 |
| after 1 | 919 | 435 | 0.38 | 2.49 | 0.86 | 6.93 | 11.49 | 20.95 |
| after 2 | 915 | 435 | 0.38 | 2.47 | 0.86 | 6.95 | 11.60 | 20.89 |
| after 3 | 869 | 433 | 0.40 | 2.65 | 0.88 | 7.12 | 12.42 | 21.79 |
| after 4 | 876 | 434 | 0.40 | 2.64 | 0.88 | 7.17 | 12.28 | 21.77 |

The redraws cost 0.06 ms a frame more, which every run shows. The whole frame's median is 0.15 ms
longer on average, inside the 1 ms the runs of one side differ by. The draw calls are the same, 287.

## Making it again

Before is `3a3c13ddde28c6d070e2d850e897a229165b1bf7`, whose game is the one of
`9e6fac82bb1cb007543fefb4b1a362696537b4d5` and which has none of the new pictures on its page; after is
`ee0fd4cae92fc34e78b5031891aa5f9cfd514b69`. Both are reachable through `refs/pull/2218/head`. In a
checkout of each, the probe copied into the first one's `tests/probes/`:

```sh
tools/test.sh probes/teal_osprey_crowd_and_redraws.gd
tools/run.sh --frame-record --after 16 --walk east --quit-when-still 3 --seed 4242 --day 1 \
    --spawn arterial --invincible --no-title --no-focus-pause --no-save --steady-camera
tools/shot.sh "$SCRATCH/shot.png" 9 --seed 4242 --day 2 --spawn signal --invincible --player-view \
    --no-title --no-save --press snapshot_burst 4
```

Then, in the second, with the drawings of the first checkout in `$BEFORE`:

```sh
HERE=docs/evidence/teal-osprey-modelled-pedestrians-2026-12-13
blender --background --factory-startup --python-exit-code 1 --python $HERE/walkers.py -- \
    --out "$SCRATCH/pictures"
tools/svg-preview.sh --out "$SCRATCH/svg" --scale 1 "$BEFORE"/art/crowd/walker_*.svg \
    art/crowd/park_stander_*.svg art/events/held_passer_by_front_{body,trim}.svg \
    art/events/policeman_waiting_front.svg
uv run python $HERE/pace.py --svg "$SCRATCH/svg" --pictures "$SCRATCH/pictures" --out "$SCRATCH/o"
uv run python $HERE/sheet.py --svg "$SCRATCH/svg" --pictures "$SCRATCH/pictures" --out "$SCRATCH/o"
uv run python $HERE/street.py --bursts BEFORE_BURST AFTER_BURST --out "$SCRATCH/o"
uv run python $HERE/frame_times.py RECORD.json ...
```

The pictures go to
`art/illustrated/crowd-walkers/`.
