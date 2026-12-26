# The park's thought points the way on day 1 (feathery-sparrow, step A2)

**Why.** On day 1 the thought "I should take her to a park. She'll sleep there." carries the slim blue arrow
beside the park tree, pointing the route's next step; day 2's shows the tree alone (inbox #2417 in golden-raven).

**What is here** (4 files):

- `day1-doorstep.png`: the game, seed 6, day 1, eight seconds into having control on the doorstep. The cloud holds the
  tree and the arrow pointing left, the route's next step along her street. One frame of one build: it does not show the
  second moment.
- `day1-park-in-view.png` and `day2-park-in-view.png`: the game booted on seed 6 and her stood on the tile where the route's line
  enters the last junction box, where the park comes into view (`tests/probes/sparrow_park_arrow_view.gd`, which teleports her with
  `Stroller.teleport_to()` after the real game has started the day). Day 1's cloud holds the tree and the arrow pointing right,
  across the crosswalk toward the end cell's span, as the line goes; day 2's holds the tree alone. Frame 8 of 12 of each run.
- `sheet-park-clouds.png`: the top of the sheet of every cloud (`tests/probes/olive_yak_thought_sheet.gd`): day 1's cloud in
  the four directions the route's next step can take, then day 2's tree alone. Drawn from the real `ThoughtBubble`, not a
  game frame.

**Limits.** She is put on the tile, not walked there: the frames show the cloud and its arrow in the game's own drawing, not
the walk that leads to it. One seed, the tile the line enters on.

**How.** `RESOLUTION=1280x720 tools/shot.sh day1-doorstep.png 12 --seed 6 --day 1 --no-save --no-telemetry --player-view`;
`tools/test.sh probes/olive_yak_thought_sheet.gd`; `PARK_VIEW_DAY=1 PARK_VIEW_OUTPUT=<folder> <godot> --path . --resolution 1280x720 res://tests/probes/sparrow_park_arrow_view.tscn -- --no-save` (and day 2). Source revision eb232db8f679021f4b7e81b446cd0dba910af07b
(the pull request's head, `refs/pull/N/head`, carries it).
