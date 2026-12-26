# The junction is shared with the cars that turn

**What happens:** a car that turns into a street whose queue is full stands in the junction until the queue moves, 13.0 seconds at the longest measured (pull request #2551). Until then it is in the way of the cars that cross.

**Why:** a car going straight on is asked whether there is room for it past the junction. A car that turns is asked only for room where its turn ends, which is still inside the junction.

**Tried and not kept:** asking a turning car for room in the street it joins. The time cars stood in junctions fell from 12.2 to 1.2 car-seconds over eight cities and from 24 to 8 over thirty-two walks, but a turning car then waited 48.6 seconds at its line and another 33.7, since each place that came free went to a car going straight on (the record pebbly-gecko, which comes with pull request #2551, "Tried on the way").

**What it should do:** no car stands in a junction for a full street, whichever way it goes, and a car that wants to turn into that street gets its turn at a free place.

**Proposed, not asked for** (the assistant's, open to the player's overturn): that a free place in the full street goes to the car that has waited longest for it, whether it turns or goes straight on. The plainer alternative is to leave the turn as it is.

**Files:** `src/crowd/car_strategy.gd`, `src/crowd/crowd.gd` and the suites of the crowd's junctions; **crowd-traffic** governs them.

**Check:** before and after, on the same cities and walks.
- **The stand has to go** where it was measured: on the thirty-two walks of `tests/probes/golden_pelican_pull_off_walks.gd`, which prints each stand in a junction (24 car-seconds with pull request #2551, 13.0 of them the one turning car, on the walk down a street in city 4242), and in city 7102 on day 3 (6.5 seconds).
- **No car may wait long for it.** No probe prints how long a car waits at a junction's line, only the longest stand anywhere, so the builder adds that count, for cars that turn and cars that go straight on apart. Neither may come near the 48.6 seconds of the attempt.
- **Nothing gets worse** in the eight crowds of `tests/probes/pebbly_gecko_cars_in_a_box.gd`, which comes with pull request #2551. They do not show the turning car: 3 car-seconds in a junction, 1.1 seconds the longest.
