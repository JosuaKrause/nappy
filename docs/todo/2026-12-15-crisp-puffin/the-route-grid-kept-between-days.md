# The route grid is kept between days

Every route, closure and seal stays exactly the same: `tests/probes/route_fingerprint.gd` prints the same lines before and after.

The grid is kept as long as the ground it was built from is the same. That needs the map to say when what can be walked on has changed, a count `CityMap` raises at each such change, so that no reader keeps a grid that is out of date. Building the grid from the list of walkable tiles instead is no way out: it is wrong where a recipe changes the ground outside the streets.

Done when a dawn with no change to the ground builds no grid, a test that changes one tile gets a new one, and the timing before and after, in turns, is in the record.
