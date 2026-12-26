# A walk to the bridge with no way out

In city 736225 on the last night the escape's planned walk from the power station's door to the bridge has no way out: the walk to the tunnel visits a park on each side of the door, and since a walk may not cross the other's parks, the door is closed in. It is 1 of 800 walks planned on the last day's ground (400 cities, pull request #2467); its second review found one more in 300 cities of its own, 335274. The generated city owes her both ways out (**city**).

**First:** which of the two walks is planned first and whether the second can give a park back, and how often it happens over more cities. **Check:** the city as a drawn or a named case that fails without the fix.

**How often, by the plan of a fresh city** (`FinalePlanner.route()`, found while the blocks of ten by twelve were built, pull request #2625, and counted again by the review of #2644). On `main` at a743ff6cf, seeds 1 to 1050: one city, 92; the two seeds named above are not cut short there. On #2625's branch (90013aee4), asked for blocks of ten by ten with houses of two rows (`--block 10x10 --house-rows 2`), the same seeds: four, 8, 92, 345 and 588. At that branch's own sizes, seeds 1 to 1300: one, 952. In all of these the walk to the bridge stops at its first cell and the walk to the tunnel is complete. `tests/probes/escape_plain_walks.gd`, which comes with #2625, scans cities for it.

**Also first:** what she meets there today: whether anything points her to the exit that cannot be reached, and how far she walks before she can know.
