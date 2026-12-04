# Routes beside another open park, before and after R2

**Claim.** On city seed 4400, day 4, R2 (inbox #1950 part C) moves the day's routes (debug layer 5, the purple lines) off the
streets that run beside another open park. In the before frame purple lines run along the streets beside the parks; in the
after frame they keep to other streets.

**Limits.** One city and one day; a still, not a measurement (the measurement is in the decision record spry-tapir). The
event count in the readout differs between the frames because the day's events follow the routes.

**Source.** Branch `feature-route-ends-at-park-c`, at commit 5e2c694f5 plus the decision record. After: that head. Before: the
same head with `RouteTree._is_another_areas()` made to return false, which switches R2 off.

**Command.** `RESOLUTION=1600x1000 tools/shot.sh out.png 6 --seed 4400 --day 4 --overview --layers 5 --no-save --invincible`

**Retained.** `crop-before.png` and `crop-after.png`, the same region of each frame (the district right of the main road)
scaled 3x. The full frames are left out: the rest of each is the same.

## A park's streets sealed in front of her, in the game's own view

**Claim.** On city seed 4400, day 4, R2 takes the two streets of the 22-tile park at block (2,1) that its east side runs along off
the day's route tree, (4,1,1) and (4,2,1), and the seal pass seals them; the frames show the northern one, (4,1,1), at their right
edge, and call it the east street. She stands at the park's north-west corner. In
`sealed-before.png` that east street carries the route's yellow kerb tint on both kerbs; in `sealed-after.png` it carries no
tint and a seal picture stands on it. `sealed-east-before.png` and `sealed-east-after.png` are that street at the frames' own
pixels: the tint before, the seal and plain kerbs after. The street leading east from the east street's south end is tinted in
both, since the route still runs east, on a street no park holds.

**The park's north street is not R2's doing.** It was off the route tree before as well as after (the limits below say how that
was read), and open in `sealed-before.png`; in `sealed-after.png` two columns of burnt-out cars seal it. The seal pass places
its seals against the whole tree, so where it stands them moved when the tree did: the north street is sealed now because the
seal pass's choices moved with the tree, not because R2 took the street off it. A seal picture also stands, after, on the street north of the park's
north-east junction, which is no street of the park; whether that street left the tree was not read.

**Limits.** One city, one day, one park; a still, not a measurement (seals on open parks' streets over 26 cities are in the
decision record spry-tapir). Which streets of the park are on the tree was read by a throwaway probe of
`RouteTree.is_on_the_tree()` on the same city and day: before, (4,1,1) and (4,2,1); after, none; the north street's two segments, (2,1,0) and (3,1,0), in neither. The crowd and the cars
differ between the frames because the day's events follow the routes.

**Source.** Branch `feature-route-ends-at-park-c` at b2150ce36 plus the review fixes, which change no behavior. After: that
tree. Before: the same tree with `RouteTree._is_another_areas()` made to return false, which switches R2 off.

**Command.** `RESOLUTION=2400x1500 tools/shot.sh out.png 5 --seed 4400 --day 4 --spawn zone:0 --zoom 0.3 --player-view
--no-save --invincible` (`--spawn zone:0` puts her at the north-west corner of the city's first multi-block park,
`--player-view` leaves out every debug readout).

**Retained.** The two full frames (2400x1350), and from each the east street cropped at 500x700 from (1900,600), unscaled.

## The day-9 scene recipe on its main-road door

**Claim.** The redrafted `scene-recipes/task-09-crossing.json` (day 9's task: read the chalk mark, then cross the district door it
names) stands its door on the main road. Moving it there is the orchestrator's call, open to the player's overturn; the record
spry-tapir says why (a door off the main road stands only on a street the day's route tree uses, so each route change took the
scene's door away). `task-09-capture.png` is the recipe's own capture, at its `playback.capture_at` (18.5 s): she walks south
down the main road's west sidewalk towards the door, two gatehouses with a guard each and the boom over the road, the red task
arrow on the west gatehouse, her thought bubble showing a gatehouse. The chalk mark is not in that frame: she read it about two
seconds in, back up the street. `task-09-start.png` is the recipe's frame a tenth of a second in: her, the chalk mark (the
circled cross on the alley to her south-east) and her thought bubble asking about it.

**Limits.** Two stills of one scripted scene; whether the walk, the cat and the robber happen at their ticks is what the recipe's
headless observations check, not these frames.

**Source.** Branch `feature-route-ends-at-park-c` at 867032d72 (the recipe as committed in b2150ce36).

**Command.** `tools/scene-recipes.sh --recipe scene-recipes/task-09-crossing.json --screenshots --output DIR` (PASS).

**Retained.** `task-09-crossing.png` as `task-09-capture.png` and `task-09-crossing-start.png` as `task-09-start.png`, both 1280x720
and unchanged; the logs and manifests are left out.
