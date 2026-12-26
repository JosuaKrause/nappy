# A protest's ground reaches into a building

On day 13 a protest stands 39 px inside a building in one city (the one with index 17 of `tests/probes/tile_grid_dawns.gd`, at 2128, 3824) and 8.5 px in another (index 53). Both were measured by the review of pull request #2457 with a check of its own that is not kept: the probe holds the list of cities and not the measurement, so the check below comes first.

**First:** whether it is seen (people drawn into a wall) and whether it shuts more of the street than it should; then whether its placement asks for a building at all, and for the other rows laid as people in ranks (the firefight) the same. **Check:** no body of a day reaches into a building, over cities and days, as a case of `tests/test_events_placement.gd`.
