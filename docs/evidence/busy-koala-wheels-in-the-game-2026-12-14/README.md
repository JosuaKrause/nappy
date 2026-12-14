# busy-koala: the crowd's cars with rolling spoked wheels, in the game

Evidence for the wheels of the crowd's cars (the queue entry busy-koala): five muted spokes that roll, in wheel arches
that come down to the tire, beside the plain wheels they take the place of. The wheels and arches are the ones the player
was shown in [the trial of the wheels](../busy-koala-wheels-with-spokes-2026-12-14/README.md) and called good
(inbox #2264 in sandy-heron).

**Claim.** In a run of the game the wheels roll forward on a car that drives, stand on one that stands, and go on evenly
through braking, pulling off and a turn. Nobody in the crowd stands or drives anywhere else for it. The cars are drawn
again 3 to 4 in a hundred more often, and a frame costs the same as far as a busy machine can tell.
**Limits.** The wheels roll forward while the game draws at least 30 frames a second, one for each tick; below that a fast
car can take two steps in one frame, which look like one step back. The recordings draw 60 frames for every second of the
game, so they do not show that. One machine, with other work on it through every measurement. Daylight only. Whoever made this went through the
clips picture by picture and did not see them play.

## What is in the folder

Every clip and still is cut from two recordings of the same seed and the same moment, the game before above and after
below, at the size on screen (stills three times that).

- `braking.webp`: a car comes up to a crossing with people on it and stops. `waiting.png`: the same car, standing.
- `pulling-off.webp`: it pulls off again, and drives away past her.
- `following.webp`: fast and slow cars, one closing up behind another that has stopped.
- `turning.webp`, `turning.png`: a car turns round where the street ends, at 60 pixels a second, through five of its eight ways.
- `rolling.png`: one car, after the change only, on eight ticks one under another. Its wheels take the three pictures in order.
- `numbers.json`: what was measured.
- `car_shadows.py`: renders the long shadows of the car with its arches closed. `clips.sh`: cuts the clips and the stills.

Footprint: 11 files, 2.9 MB.

## What was measured

- **Nobody moves.** The probe `tests/probes/teal_osprey_crowd_and_redraws.gd` chains a digest of every agent's position, speed,
  heading, coat and view over 1050 ticks. On nine city days it is the same before and after.
- **How often a car is drawn again.** Over the same nine days, the cars in view are drawn again 3.5 in a hundred more often. A car
  at a lane's speed waits one tick at most between two drawings, where it waited up to three. Worked out for a steady speed, it is drawn
  again 7.5 times a second at 60 pixels a second and 16.2 at 130, both as before, and 23.1 at 185, where it was 21.9.
- **The redraw key** costs 1.6 to 2.0 microseconds a car a tick, where it cost 1.4 to 1.5.
- **Frame time**, five pairs of the same 15 seconds on the main road, before and after in turn: the crowd was drawn again 464
  to 472 times a second before and 468 to 479 after. The median frame's work was 31.0 to 34.6 ms before and 31.5 to 39.7
  after; pair by pair the difference is +0.7, +3.5, -2.0, +0.6 and +5.4 ms. The machine was at a load of about one a core, and the crowd's
  tick, which the wheels touch only through the key above, swings by as much (-1.2 to +6.8 ms). So these pairs show no
  cost of the wheels, and could not show one under a millisecond or two.
- **The atlas pages.** The crowd's page goes from 522 by 490 to 508 by 534 pixels, 60 KiB more in memory, and 4 KiB more in the
  file. The shadows' page keeps its size.

## Making it again

Source revision: before is `7a138469c2ba248afd19bf6e7b47c6fbb7e2dc8e`, after is `fe666c115f5ac868795a0cbc88aff7f1332c2f04`,
reachable through `refs/pull/2308/head`. Blender 5.2.5 LTS, Godot 4.7.2.

The pictures of the car, from the repository root, with `$SCRATCH` a fresh folder; the wheels' first step goes into the game under the plain
name (`car_side_wheels.png`) and the other two under `_1` and `_2`:

```sh
blender --background --factory-startup --python-exit-code 1 \
    --python docs/evidence/busy-koala-wheels-with-spokes-2026-12-14/wheels.py -- --car car --out "$SCRATCH/renders"
blender --background --factory-startup --python-exit-code 1 \
    --python docs/evidence/busy-koala-wheels-in-the-game-2026-12-14/car_shadows.py -- --out "$SCRATCH/shadows"
```

With `--open` the second renders the shadows of the car as it was, and they are the earlier ones byte for byte.

The recordings, in a checkout of each revision:

```sh
tools/record.sh --out main.mp4 -- --invincible --no-title --seed 4242 --day 1 --spawn edge:w --walk 4e7p2w30p --after 19
tools/record.sh --out turn.mp4 -- --invincible --no-title --seed 7 --spawn closure:0 --walk 0.7s30p --after 13
```

They go into `before/` and `after/` of one folder, and `clips.sh <that folder> <out>` cuts them. The frame records are
`tools/run.sh --frame-record --after 15 --walk 4e7p2w30p --seed 4242 --day 1 --spawn edge:w --invincible --no-title
--no-focus-pause --no-save --steady-camera`, their first 120 drawn frames left out.
