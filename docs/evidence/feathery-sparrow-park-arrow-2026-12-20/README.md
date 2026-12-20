# The park's thought points the way on day 1 (feathery-sparrow, step A2)

**Why.** On day 1 the thought "I should take her to a park. She'll sleep there." carries the slim blue arrow
beside the park tree, pointing the route's next step; day 2's shows the tree alone (inbox #2417 in golden-raven).

**What is here** (2 files):

- `day1-doorstep.png`: the game, seed 6, day 1, eight seconds into having control on the doorstep. The cloud holds the
  tree and the arrow pointing left, the route's next step along her street. One frame of one build: it does not show the
  second moment.
- `sheet-park-clouds.png`: the top of the sheet of every cloud (`tests/probes/olive_yak_thought_sheet.gd`): day 1's cloud in
  the four directions the route's next step can take, then day 2's tree alone. Drawn from the real `ThoughtBubble`, not a
  game frame.

**Limits.** The second moment, the park coming into view, is not shown: on all 150 day-1 seeds it happens in the route's last
junction box, where `TutorialRoute.way_on()` is zero, so that cloud has no arrow (the PR says so). The game's own still of
that moment and of day 2 was not taken, since the `--walk` script did not move her in the capture.

**How.** `RESOLUTION=1280x720 tools/shot.sh day1-doorstep.png 12 --seed 6 --day 1 --no-save --no-telemetry --player-view`;
`tools/test.sh probes/olive_yak_thought_sheet.gd`. Source revision 491059cdb83d12417fc18dc4813e1398f15deb1b
(the pull request's head, `refs/pull/N/head`, carries it).
