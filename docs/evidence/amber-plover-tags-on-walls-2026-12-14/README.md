# amber-plover, graffiti on buildings and posters grows with the resistance's tasks: the tags on the walls

Evidence for step 3 of the plan (`docs/todo/2026-12-14-amber-plover/plan.md`, "Tags on walls and
posters, paint over or beneath the paper"): the resistance's tags drawn on the fronts' blank
ground-floor cells, and what they cost.

**Where**: built from commit aa054e9e573f057b169f3896a2587c3aeb07b3d1, the head of the pull request
that adds this folder at the time (`refs/pull/N/head`, the pull request this folder came in with).
The `--tasks 0` run log is marked dirty only because this folder was not yet committed.

Footprint: 6 files.

## What each file shows, and its limits

- `seed4242-day8-tasks8-west-of-home.png` and `seed4242-day8-tasks0-west-of-home.png`: the same
  still of seed 4242, day 8, four and a half seconds after she leaves her door, at eight tasks and
  at none. With eight tasks the place the run's list puts first (the nearest her door, at the
  front tile (68, 84), the sprout in violet and sand, shifted five pixels right) wears its tag, here
  over a sheet hung at dawn; with no task the wall is clean. The run log says `32 tags of the
  resistance stand` at the eight-task dawn and nothing at the other.
- `seed4242-day8-tasks8-tag-over-sheet-x3.png`: that front cut out of the eight-task still and
  enlarged three times, nearest neighbor.
- `frame-lines.txt`: the `frame` lines of both run logs. On the last second, with the tag in view,
  the eight-task run drew 462 draw calls and the no-task run 464, so the tags add none: a tag is
  two pictures from the `buildings` page the front already draws from. The two runs' crowds differ,
  so the draws differ by a few either way.
- `tag-list-cost.txt`: what the tags add to standing a city, on ten seeds, from the probe
  `tests/probes/amber_plover_tag_list_cost.gd`: reading the walls for candidates 4 to 10 ms, making
  the list about 1 ms, 5 to 11 ms together. The machine was busy (a load of 0.58 a core, other
  agents' Godot and Blender running; its readings are in the file), so these are an upper reading.

Not shown: the street at 1 and 3 tasks and at dusk, a torn sprayed sheet, a crew's sheet over a tag,
the tag nearest a chalk mark's alley, one on a shuttered shop's street and a burnt building that
holds a place. The suites hold the paint-and-paper order, the torn sheet and the crew's sheet
(`tests/test_front_graffiti.gd`, `tests/test_posters.gd`).

## How

```sh
tools/shot.sh out.png 4.5 --seed 4242 --day 8 --tasks 8 --walk 0.8s2.6w --invincible --no-save
tools/shot.sh out.png 4.5 --seed 4242 --day 8 --tasks 0 --walk 0.8s2.6w --invincible --no-save
uv run python tools/machine-quiet.py --record before.json
tools/test.sh probes/amber_plover_tag_list_cost.gd
uv run python tools/machine-quiet.py --record after.json
```
