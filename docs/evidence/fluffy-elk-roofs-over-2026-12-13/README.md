# fluffy-elk: roofs over the people and the shadows beside and behind them

Before and after of what a building's roof is drawn over, from one real city (seed 4242, its first
lowest building: one row of wall, 32px, under one of roof), the draw calls and the frame of a crowded
street, and one short walk up the side of a block with people about.

**Claim and its limits.** After the change the roof of a building covers whatever stands with its feet
north of the lot's south edge (beside the building, behind it) and its shadow, and whoever stands in
front of the wall is over the wall and the roof. The figures in the stills are the game's own pictures
(a person `crowd/walker_side_body`, a lorry `events/army_truck`, a car `crowd/car_side_body`) stood by
the rig at chosen feet in the city's entity layer with a shadow from the shadow page; she is the real
one. They are placed by the rig, not walked there. The rig stands a figure inside the lot where a body
cannot (the person in "behind", 6px inside the north edge): her own feet stand 8px north of the lot's
north edge at the closest, because her 14px body circle is held off the collision shape, whose north
edge is 6px inside the lot. A still is one frame; the numbers below are the rig's own.

## What is in this folder

- `beside-roof-`, `beside-wall-`, `behind-`, `in-front-`, `alley-before-left-after-right.png`: the
  middle 240x160 world pixels of each case, enlarged three times, before on the left and after on the
  right. In `beside-roof` her pram, 24px out in front of her, and its shadow pass under the roof's
  corner and the lorry's top-left corner (14x10px of its picture) is under it; in `beside-wall` the
  lorry's top 12 rows over the roof are under it and the rest over the wall; `behind` and `in-front`
  differ by nothing but the person forced into the lot; the alley's lorry is wider than the alley and
  is under both roofs' edges.
- `cases-before.txt`, `cases-after.txt`: per case, the draw calls of the frame and, for each figure,
  how many pixels of its picture lie in the roof's rectangle (the pixels drawn over the roof before and
  covered by it after).
- `cost-before.txt`, `cost-after.txt`: three runs each of 600 frames of the arterial street with its
  200 walkers and cars standing still, draw calls and frame time. The machine's load was a 1-minute
  average of 1.3 to 5 (a measurement of the game, read with that); the three runs of each alternate in
  one session.
- `walking-up-the-side-after.gif`: her walking north up the east side of a block with the street's
  people about, after the change, 400px wide.

## Commands

Source revisions: before `d387bb8c68eee2aa07912a93872febcd4f809c8a` (main), after
`12b08c41d6b2181db491c6415d73e88ced36c140` (the pull request's head is `refs/pull/2212/head`), with the rig as the branch's head holds it.

```sh
# the same rig on both checkouts: tests/probes/roofs_over_cases.{gd,tscn}
ROOFS_OUT=<dir> godot --path . --resolution 1280x720 res://tests/probes/roofs_over_cases.tscn -- \
    --no-save --no-title --seed 4242 --day 1 --invincible --steady-camera --no-telemetry
# the cost of a street (three runs each)
ROOFS_MODE=cost ROOFS_OUT=<dir> godot --path . --resolution 1280x720 res://tests/probes/roofs_over_cases.tscn -- \
    --no-save --no-title --seed 4242 --day 4 --spawn arterial --invincible --no-telemetry
# the walk, frames every third process frame, then ffmpeg to a palette GIF
ROOFS_MODE=walk ROOFS_OUT=<dir> godot --path . --resolution 1280x720 res://tests/probes/roofs_over_cases.tscn -- \
    --no-save --no-title --seed 4242 --day 4 --invincible --steady-camera --no-telemetry
```
