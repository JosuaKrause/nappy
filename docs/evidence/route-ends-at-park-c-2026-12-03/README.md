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
