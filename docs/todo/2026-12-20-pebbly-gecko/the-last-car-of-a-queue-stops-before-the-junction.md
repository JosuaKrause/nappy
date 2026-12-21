# The last car of a queue stops before the junction

**What happens:** a queue on the main road can end with its last car standing in the junction box before it. The side street then misses its green. Over eight crowds of one minute, cars stood 20 seconds or more in two on today's streets (27 s the longest) and in two on the player's (42 s).

**What it should do:** a car that can still stop waits at the line while the box's far side has no room for it, as `docs/MECHANICS.md` says of a stopped car beyond the box. **Not looked into yet:** why it goes in, whether the car ahead still rolled when it decided, or was counted as room.

**Files:** `src/crowd/car_strategy.gd`, `src/crowd/crowd.gd`, and the suites of the crowd's junctions. **Waits for:** nothing. A queue held for her at a green light (`tools/decisions.sh freckled-swan`) shows it most: the walk that stands in the main road's lane of `tests/probes/golden_pelican_pull_off_walks.gd`.

**Check:** the case made by hand on both widths, a queue that stops just beyond a box; over several crowds of some minutes, how long a car stands in a box before and after, and that no queue stands longer for it. **crowd-traffic** governs the files.
