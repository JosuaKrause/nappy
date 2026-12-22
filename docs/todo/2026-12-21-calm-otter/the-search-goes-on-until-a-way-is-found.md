# The search goes on until a way is found

**What the player gets:** the neighbor reaches the station's door on every morning on which a way leads there.

**Tried and not taken** (pull request #2543): the bound raised to 1000 tiles. A search that finds nothing then takes about 18 ms, and 19 to 32 at the longest, where 500 take 9 and 10 to 15, on a busy desktop: more than a frame, up to eight times a morning. Its builder also tried taking the tiles nearer the door first, among equals: as many gave up, 45 (told in the builder's report, no script kept).

**Proposed, not asked for:** the search is spread over a few ticks while the neighbor stands, so that no frame pays for it all; the record breezy-hawk (the neighbor walks to work) set that aside because 500 tiles were cheap, which this shows is not enough. The plainer alternative: leave it as it is, since it takes something shutting their way.

**Files:** `src/resistance/station_way.gd` and what asks `way_from()`. **Measured by:** `tests/probes/leafy_osprey_neighbor_gives_up.gd`, which pull request #2543 brings.

**Built when:** none gives up with a way open in that probe, no tick is longer than today's longest, and a test on a drawn map holds a way round longer than 500 tiles.

**Waits for:** pull request #2543, for the probe.
