# amber-plover, graffiti on buildings and posters grows with the resistance's tasks: the tags on the walls

Evidence for step 3 of the plan (`docs/evidence/amber-plover-plans-2026-12-14/joint-plan.md`, "Tags on walls and
posters, paint over or beneath the paper"): the resistance's tags drawn on the fronts' blank
ground-floor cells, and what they cost.

**Where**: the first pair of stills, the frame lines and the cost were built from commit
aa054e9e573f057b169f3896a2587c3aeb07b3d1; the stills at one and three tasks, the dusk, the crew and
the map from commit 8e068baa0249057d28361eb919e1b1f9c9b93250. Both were heads of pull request #2351
(`refs/pull/2351/head`). The code and the pictures of the tags, the walls and the sheets are the
same at both. Main's modelled parents came in between, so she and the stroller are drawn differently
in the stills at one and three tasks than in those at none and eight.
The `--tasks 0` run log is marked dirty only because this folder was not yet committed.

Footprint: 13 files.

## What each file shows, and its limits

All of it is seed 4242, day 8, and the run's first place, the front tile (68, 84) 13 steps west of
her door: the sprout in violet and sand, shifted five pixels right.

- `seed4242-day8-tasks{0,1,3,8}-west-of-home.png`: the same still four and a half seconds after she
  leaves her door, at no task, one, three and eight. The run logs say `4`, `12` and `32 tags of the
  resistance stand` at the three dawns that stand any, and nothing at none. The first place is in
  the first task's four, so it shows from one task on, over a sheet hung at dawn; this view holds
  no other place, since the camera shows one street (a capture's `--zoom` did not widen it).
- `seed4242-day8-front-at-0-1-3-8-tasks-x2.png`: that front cut out of the four stills, enlarged
  twice, nearest neighbor.
- `seed4242-places-map.png`: the whole city from the same list, which shows what the stills cannot:
  where the places stand from her door. Buildings dark, streets grey, parks green, alleys and
  courtyards brown, her door white; red the first task's four (all within 13 to 26 steps of her
  door), orange the eight more that stand at three tasks, yellow the twenty more at eight. Made by
  `tests/probes/amber_plover_places_map.gd`, which also prints each place and its distance.
- `seed4242-day8-tasks8-dusk-torn.png` and `-x3.png`: a run of a ten-second day, one second before
  its end, so in the dusk light, after she has pushed the sheet on the tagged cell down (`she tears
  down the curfew sheet at (68,84)`): the torn sheet's scrap lies over the tag, which shows round it.
  Two earlier runs aimed at the same cell tore its neighbors, (69,84) and (67,84), since a walk script
  lands her within a tile; those stills are not kept.
- `seed4242-day8-crew-over-tag-x2.png`: a poster crew pasting the tagged cell, from the rig
  `tests/probes/amber_plover_crew_over_tag.gd`, since a played day meets a crew on a tagged wall only
  by chance. It stands the game's city with the builder's own steps and a real `poster_crew` and
  draws through her own camera, but it never sets the city's act, so the picture keeps act I's light
  and its colors are warmer than day 8's; and it marks every dawn pasted, as the posters suite does, so the
  wall holds only the crew's sheet: before the crew the tag is on bare wall, then the crew stands at
  it, then its sheet lies over the tag's middle with the edges showing round it.
- `seed4242-day8-tasks8-west-of-home.png`'s crop, `seed4242-day8-tasks8-tag-over-sheet-x3.png`.
- `frame-lines.txt`: the `frame` lines of the runs at eight tasks and at none. Their draw calls,
  462 and 464, do not isolate the tag, since the two runs had other events in view (a van and its
  worker at eight tasks, two stalls at none). That a tag adds no draw call rests on what it is: two
  pictures from the `buildings` page the front already draws from.
- `tag-list-cost.txt`: what the tags add to standing a city, on ten seeds, from the probe
  `tests/probes/amber_plover_tag_list_cost.gd`: reading the walls for candidates 4 to 10 ms, making
  the list about 1 ms, 5 to 11 ms together. The machine was busy (a load of 0.58 a core, other
  agents' Godot and Blender running; its readings are in the file), so these are an upper reading.

Not shown, and why: the tag nearest a chalk mark's alley, one on a shuttered shop's street and a
burnt building that holds a place. No place stands within three tiles of alley ground by the rule
that makes the list, so the alley's picture would be a mark with no tag beside it; the map shows the
alleys (brown) and the places kept off them, and `tests/test_posters.gd` holds the clearance. A shop
front is never a place, since a place needs poster cells on both sides, so a shuttered shop's
street shows the shop's own painted tag, which this change does not touch. A burnt front draws no
tag, which `tests/test_front_graffiti.gd` holds. Each would have been one more window capture, past
the six this pull request was allowed.

## How

```sh
tools/shot.sh out.png 4.5 --seed 4242 --day 8 --tasks N --walk 0.8s2.6w --invincible --no-save   # N = 0, 1, 3, 8
tools/shot.sh out.png 8.6 --seed 4242 --day 8 --tasks 8 --day-length 10 --walk 0.8s4.05w1.5n1.2e --no-save
"$GODOT" --path . --resolution 1280x720 --disable-vsync res://tests/probes/amber_plover_crew_over_tag.tscn -- --no-save
tools/test.sh probes/amber_plover_places_map.gd
uv run python tools/machine-quiet.py --record before.json
tools/test.sh probes/amber_plover_tag_list_cost.gd
uv run python tools/machine-quiet.py --record after.json
```
