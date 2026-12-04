# Day 2 repeats day 1's streets (merry-lark, part 2, round-1 review): captures

**Claim.** On city seed 4242 day 2's route is day 1's route and one street more: the four lesson streets
from her door to the first park's corner are the same streets on both days, and day 2 goes on west
along one more street to the second park's corner.

**Limits.** Dated runtime captures of one build, not approved references.
- The coloured lines and boxes are **drawn onto the game's own overview frames afterwards** (ffmpeg
  `drawbox`), not drawn by the game. Their places are the junction centres of
  `TutorialRoute.junctions()` for each walk, in tiles, `(80,87)` (her doorstep's street), `(73,87)`,
  `(59,87)`, `(59,73)`, `(59,59)`, `(59,45)` for day 1, and `(45,45)` more for day 2, with the parks
  `(62,34)` (first, blue box) and `(34,34)` (second, orange box), each 8 by 8 tiles; one tile is 5.36 px
  in the frame and the frame's origin was fitted by eye to the parks' green blocks, so a line may sit a
  pixel or two off its street.
- The purple lines inside the frames are the game's own debug route layer (`--layers 5`, the day's tree,
  which is many more streets than the walk); they are not the walk.
- Both frames are fresh runs (`--day 1`, `--day 2`), so on day 2 the first park is clean. **No dev flag
  starts day 2 with the first park settled in** (the calendar's settled list is the run's, and a dev flag
  refuses the save that could carry it), so a picture of day 2 after she settled in the first park, and of
  day 2 after she settled in the second (route not handed, an ordinary day), is not captured. Both are
  held by tests instead: `tests/test_city_world.gd` (the route is handed with the first park settled and
  not with the second), `tests/routes_closures_rig.gd` and `tests/test_seals.gd` (day 2's closures and
  seals and the flood, each with the first park spent), `tests/test_day_director.gd` (she faces along the
  route).
- The frames also hold the developer readout (`--overview` keeps it on).

**Files.** `day1-and-day2-routes-side-by-side.png` (day 1 left, day 2 right, the same city, cropped to
the city). The two game frames it was made from, without the drawn lines, are not kept: the commands below
make them again.

**Source revision.** Branch `feature-day2-walks-its-route`, the commit that adds these files.

**Commands.**
- `RESOLUTION=1600x900 tools/shot.sh day1-overview-routes.png 4 --seed 4242 --day 1 --no-title --no-save --no-telemetry --overview --layers 5`
- `RESOLUTION=1600x900 tools/shot.sh day2-overview-routes.png 4 --seed 4242 --day 2 --no-title --no-save --no-telemetry --overview --layers 5`
- the lines: `ffmpeg -vf drawbox=...` over each frame, then `hstack` of the two crops (830 by 850 at 380,20, scaled to 800 wide).
