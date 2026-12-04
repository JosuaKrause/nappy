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

**Claim.** On city seed 4400, day 4, R2 takes the streets of the 22-tile park at block (2,1) off the day's route tree, and the
seal pass seals them. She stands at the park's north-west corner. In `sealed-before.png` the park's north street is open and
its east street (the street (4,1,1), at the right edge) carries the route's yellow kerb tint on both kerbs; in
`sealed-after.png` two columns of burnt-out cars seal the north street and two seal pictures stand on the east street, which
carries no tint. `sealed-east-before.png` and `sealed-east-after.png` are that east street at the frames' own pixels: the tint
before, the seal and plain kerbs after. The street leading east off its south junction is tinted in both, since the route
still runs east, on a street no park holds.

**Limits.** One city, one day, one park; a still, not a measurement (seals on open parks' streets over 26 cities are in the
decision record spry-tapir). Which streets of the park are on the tree was read by a throwaway probe of
`RouteTree.is_on_the_tree()` on the same city and day: before, (4,1,1) and (4,2,1); after, none. The crowd and the cars
differ between the frames because the day's events follow the routes.

**Source.** Branch `feature-route-ends-at-park-c` at b2150ce36 plus the review fixes, which change no behavior. After: that
tree. Before: the same tree with `RouteTree._is_another_areas()` made to return false, which switches R2 off.

**Command.** `RESOLUTION=2400x1500 tools/shot.sh out.png 5 --seed 4400 --day 4 --spawn zone:0 --zoom 0.3 --player-view
--no-save --invincible` (`--spawn zone:0` puts her at the north-west corner of the city's first multi-block park,
`--player-view` leaves out every debug readout).

**Retained.** The two full frames (2400x1350), and from each the east street cropped at 500x700 from (1900,600), unscaled.
