# The junction is shared with the cars that turn

**What happens:** a car that turns into a street whose queue is full stands in the junction until the queue moves, 13.0 seconds at the longest measured (pull request #2551). Until then it is in the way of the cars that cross.

**Why:** a car going straight on is asked whether there is room for it past the junction. A car that turns is asked only for room where its turn ends, which is still inside the junction.

**Tried and not kept:** asking a turning car for room in the street it joins. The junctions stayed empty, but a turning car waited 48.6 seconds at its line, since each place that came free went to a car going straight on.

**What it should do:** no car stands in a junction for a full street, whichever way it goes, and a car that wants to turn into that street gets its turn at a free place.

**Proposed, not asked for** (the assistant's, open to the player's overturn): that a free place in the full street goes to the car that has waited longest for it, whether it turns or goes straight on. The plainer alternative is to leave the turn as it is.

**Files:** `src/crowd/car_strategy.gd`, `src/crowd/crowd.gd` and the suites of the crowd's junctions; **crowd-traffic** governs them. **Check:** the eight crowds of three minutes of `tests/probes/pebbly_gecko_cars_in_a_box.gd`, which comes with pull request #2551: how long cars stand in a junction and the longest wait at a line, before and after, with neither growing.
