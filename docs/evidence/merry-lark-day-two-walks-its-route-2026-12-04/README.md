# Day 2 walks its route (merry-lark, part 2): captures

**Claim.** On a fresh run's day 2 of city seed 4242 she starts at her door, and a walk along day 2's
authored route (the junction centres of `TutorialRoute.junctions()`, the remembered streets, the leg
west to the second park's corner) reaches the second park: the leg's far junction with its barrier
seals, the second park's junction, and the park.

**Limits.** Dated runtime captures of one build, not approved references.
- The walk is a `--walk` script of timed cardinal steps down the middle of each route street, so she
  walks the carriageway (the crosswalk bubble says so) and not the line's sidewalks; it shows the
  route's streets lead to the second park, not the line's sidewalk choice.
- `--invincible` stands the day's clock still (the 3:30 in every frame); the walk is otherwise the
  ordinary game with the developer readout off after the first still.
- The spoiled first park is not captured: a fresh `--day 2` start has not settled in it, and how a
  spoiled park is shown is part 3 of the design.
- The kerb tint is visible as the yellow kerb along the route's streets; the day-2 tint cases are
  held by `tests/test_routes_kerb_tint.gd`.
- Day 1 plays as on main: shown by the existing day-1 cases of `tests/test_tutorial_route.gd`,
  `tests/test_dawn_tutorial.gd` and `tests/test_routes_kerb_tint.gd`, not by a capture.

**Files.** `day2-start.png` (her door), `route-leg-to-the-second-park.png` (the leg, a barrier
sealing the side street beyond), `second-park-junction.png` (the junction on the park's corner, the
way-to-park bubble and the red arrow), `second-park-reached.png` (in the park), `day2-route-walk.mp4`
(the whole walk, 36 s, scaled to 640 wide at 12 fps).

**Source revision.** Branch `feature-day2-walks-its-route`, the commit that adds these files, base
01586ac73.

**Commands.**
- `tools/shot.sh day2-start.png 3 --seed 4242 --day 2 --no-title --no-save --no-telemetry`
- `tools/record.sh --out day2-route-walk.mp4 -- --walk 2.43w1.04s4.87w14.6n7.3w2.43n --after 36 --invincible --seed 4242 --day 2 --no-title --no-telemetry`
  (the steps are the route's legs from `OpeningShot.line_for()` at 92 px/s over 32 px tiles), frames
  taken at 24, 30 and 34 s, the video re-encoded with ffmpeg.
