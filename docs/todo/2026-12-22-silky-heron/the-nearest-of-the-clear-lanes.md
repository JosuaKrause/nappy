# The nearest of the clear lanes

**What happens:** in a precinct (a street paved for people) a walker of the crowd can cross the whole street to get round a body one tile wide.

**Why:** `_step_around_a_body()` in `src/crowd/walker_strategy.gd`, which picks the lane he goes round by, takes the lane with the most open tiles ahead and, of several equally open, the first it looks at. It looks at them from one side of the street to the other, not from where he walks. An ordinary sidewalk has two lanes, so it shows only in a precinct, where the whole width is one footway.

**What it should do:** of the lanes that are equally clear he takes the one nearest to his own.

**It also closes what #2549 left:** a walker put down three rows before a precinct's end, on a sidewalk's outer lane with a body in that lane's last row, sets off for the far side and is about 11 px past the curb when the paving ends.

**Files:** `src/crowd/walker_strategy.gd` and the suites of the crowd's streets; **crowd-traffic** governs them. **Better after** pull request #2549, which changes the same file. **Check:** a body one tile wide on each lane of a precinct, and how far sideways a walker on each lane goes to pass it, before and after; and that nobody stands still or leaves the paving for it.
