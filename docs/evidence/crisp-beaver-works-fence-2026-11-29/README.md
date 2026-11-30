# The works fence, an act I seal solid wall to wall · 2026-11-29

**Claim.** The works fence (`works_fence`, `SealPlanner`'s `works_fence_seal`) is drawn as a whole-street
scene on both street axes, gives a
pedestrian street a second picture on days 1 to 3 while leaving no way through.

**Source revision.** Branch `feature-crisp-beaver-works-fence` at the merge of `origin/main` 6b41cde56
(a40d7eee3); the `main` side of the probe comparison is `origin/main` 6b41cde56 in a detached checkout.

## Files

- `works_fence-4x.png`, `works_fence-1x.png`, `works_fence_vertical-4x.png`,
  `works_fence_vertical-1x.png`: `art/events/works_fence.svg` (north-south street) and
  `works_fence_vertical.svg` (east-west street) rendered with Godot's own SVG parser
  (`Image.load_svg_from_string()`) at scales 4 and 1 over a flat grey, from a scratch project with
  no autoloads. Source previews, not runtime frames.
- `shot-seed67-day1-works-fence-north-south.png`: the game on seed 67, day 1, standing at the first
  works fence of the day, which is across a north-south pedestrian street (the broadside picture,
  `works_fence.svg`). Command: `tools/shot.sh out.png 3 --seed 67 --day 1 --spawn event:works_fence --invincible`.
- `shot-seed67-day3-works-fence-east-west.png`: seed 67, day 3, the first works fence of the day,
  across the east-west pedestrian street along the southern shore (`works_fence_vertical.svg`).
  Command: `tools/shot.sh out.png 3 --seed 67 --day 3 --spawn event:works_fence --invincible`.
  Both stills carry the developer readout every dev-flag run draws, and she stands beside the fence
  where `--spawn event:` puts her, with no walk. Windowed as `windowed-capture.md` says, no window raised.
- `seal-pictures-branch.txt` and `seal-pictures-main.txt`: `tools/test.sh probes/works_fence_seal_pictures.gd`
  on each tree (`main` side: `origin/main` 6b41cde56, the branch's merge base), the seals counted once per
  street and picture, on precincts and on other streets, on day 1, days 2 and 3 and days 4 to 14,
  for the 23 seeds of `tests/probes/crisp_beaver_precinct_seals.gd`.
- `precinct-fences-branch.txt`: `tools/test.sh probes/crisp_beaver_precinct_seals.gd` on the
  branch, its per-seed summary lines and every line for a works fence on a precinct.

## What it shows, and its limits

- On precincts: day 1 holds 90 seals, all burst mains, on `main`, and 38 burst mains and 52 works
  fences on the branch; days 2 and 3 hold 190, all burst mains, and 108 and 82; days 4 to 14 hold 780
  on both trees, the fence taking 168 of them from the four other pictures. A precinct is sealed hard
  on every day on both trees, so the fence swaps pictures there and adds no seal.
- On every other street no works fence stands. Its hard seals are 562 on `main` and 572 on the branch
  on day 1, 1864 and 1871 on days 2 and 3, and 12468 on both on days 4 to 14: the difference is the
  seal stream drawing differently after each precinct.
- All 302 works fences on precincts leave no walker lane and no band for her open, and the 1060
  precinct seals stay at 0 soft and 0 with a way through (`precinct-fences-branch.txt`).
- Each still is one build, seed and moment. Whether the picture reads as a municipal works closure
  at play scale is the Review item's question.
