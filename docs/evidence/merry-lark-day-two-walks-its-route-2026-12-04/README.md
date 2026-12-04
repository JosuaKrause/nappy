# Day 2 walks its route (merry-lark, part 2): captures

**Claim.** On a fresh run's day 2 of city seed 4242 the game starts her at her door facing along her
street (day 2 walks the tutorial route: `DaySpec.tutorial_walk()` names the second walk), the route's
streets carry the yellow kerb tint, and a rig walk to the nearest calm area reaches a park.

**Limits.** These are dated runtime captures of one build, not approved references.
- The recorded walk is the rig's `--route calm` walk, which goes to the nearest calm area by the
  walking cost, not along the authored route; `rig-walk-wrong-way.png` shows the wrong-way bubble it
  draws on the way, off the route, as the bubble does on day 1. It does not show the route walked.
- The overview with the route layer (`--layers 5`) draws the tree's branches faintly; it does not
  point out the second park's branch and is kept as the layer's capture, not as proof of one.
- Her start is in the game's own view with the developer readout on (`--no-title`, no save).
- The second park's junction, the spoiled first park's junction and the leg are not captured here:
  the first park is not spent on a fresh `--day 2` start, and the way the spoiled park is shown is
  part 3 of the design, not part 2.
- Day 1 plays as on main: shown by the existing day-1 cases of `tests/test_tutorial_route.gd`,
  `tests/test_dawn_tutorial.gd` and `tests/test_routes_kerb_tint.gd`, not by a capture.

**Source revision.** Branch `feature-day2-walks-its-route` at d62e220b66d6268000dfab8f6a2a259d1dcac674 (base 01586ac73).

**Commands.**
- `tools/shot.sh day2-start.png 3 --seed 4242 --day 2 --no-title --no-save --no-telemetry`
- `tools/shot.sh day2-overview-route-layer.png 3 --seed 4242 --day 2 --no-title --no-save --no-telemetry --overview --layers 5`
- `tools/record.sh --out day2-walk.mp4 -- --route calm --seed 4242 --day 2 --no-title --no-telemetry`,
  from which two frames were taken (about 8 s and 16 s in); the 26 s recording itself (9.6 MB) is
  not committed.
