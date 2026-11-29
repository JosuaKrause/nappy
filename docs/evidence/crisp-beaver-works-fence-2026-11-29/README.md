# The works fence, an act I seal solid wall to wall · 2026-11-29

**Claim.** The works fence (`works_fence`, `SealPlanner`'s `works_fence_seal`) is drawn as a whole-street
scene on both street axes, stands across a street in play beside the burst water main, and gives a
pedestrian street a second picture on days 1 to 3 while leaving no way through.

**Source revision.** Branch `feature-crisp-beaver-works-fence` at the merge of `origin/main` 6b41cde56
(a40d7eee3); the `main` side of the probe comparison is `origin/main` 6b41cde56 in a detached checkout.

## Files

- `works_fence-4x.png`, `works_fence-1x.png`, `works_fence_vertical-4x.png`,
  `works_fence_vertical-1x.png`: `art/events/works_fence.svg` (north-south street) and
  `works_fence_vertical.svg` (east-west street) rendered with Godot's own SVG parser
  (`Image.load_svg_from_string()`) at scales 4 and 1 over a flat grey, from a scratch project with
  no autoloads. Source previews, not runtime frames.
- `shot-seed67-day1-works-fence.png` and `shot-seed67-day1-burst-main.png`: the game on seed 67,
  day 1, standing at the first works fence and the first burst main of the day, each walked 1.5 s
  east so she stands clear of it. Both seals stand across ordinary east-west streets of row 5
  (a carriageway in the middle), the fence drawn as its east-west sibling. Commands:
  `tools/shot.sh out.png 3 --seed 67 --day 1 --spawn event:works_fence --walk 1.5e --invincible --quit-when-still 2`
  and the same with `event:burst_water_main`. `--invincible` holds the clock, so the HUD reads
  INVINCIBLE; the debug readout on the right and the day-1 hint text are the rig's own.
- `seal-pictures-branch.txt` and `seal-pictures-main.txt`: `tools/test.sh probes/works_fence_seal_pictures.gd`
  on each tree, the seals counted once per street and picture, on precincts and on other streets,
  over days 1 to 3 and days 4 to 14, for the 23 seeds of `tests/probes/crisp_beaver_precinct_seals.gd`.
- `precinct-fences-branch.txt`: `tools/test.sh probes/crisp_beaver_precinct_seals.gd` on the
  branch, its per-seed summary lines and every line for a works fence on a precinct.

## What it shows, and its limits

- On precincts, days 1 to 3: 280 seals, all burst mains, on `main`; 146 burst mains and 134 works
  fences on the branch. Days 4 to 14: the fence takes an even share beside the four other pictures
  solid all across.
- On every other street, days 1 to 3: the same 10854 sealed streets on both trees; the hard seals
  (burst main, car accident, fallen tree, and the fence on the branch) are 2426 on `main` and 3338
  on the branch, 22.4% and 30.8%, the fence taking its share from the soft pairs, which leave the
  carriageway open.
- All 302 works fences on precincts leave no walker lane and no band for her open, and the 1060
  precinct seals stay at 0 soft and 0 with a way through.
- The stills are one build, seed and moment; neither stands on a precinct. Whether the picture
  reads as a municipal works closure at play scale is the Review item's question.
