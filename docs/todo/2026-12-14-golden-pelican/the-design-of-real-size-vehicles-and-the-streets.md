# The design of real-size vehicles and footprint-sized streets, by two planners

**What the player gets:** nothing to play yet: a record of one plan for putting the vehicles at real size beside people and the streets at the widths their footprints need, in an order of pull requests each of which builds one mechanism, so that the build can start from it.

**The design comes first, by two planners, and nothing is built before it.** It is a structural change (geometry, placement and contracts), so it is drawn as a plan by two planners who criticize each other's, as **orchestrating** says for a structural design. A design is already running outside the repository, from the player's plan Q (the size study of the pull request #2338, its README and its pictures of the footprints); this item is that plan finished, criticized and written down in the repository.

**The plan covers:**
- the real size of every modelled vehicle (the crowd's cars, the police car, the delivery vans, the ice cream truck, the repair vans, the riot van, the army truck, the moving vans, the fire truck), and the footprint each stands on, measured from its model and not written by hand, as far as the entry velvet-magpie's rule goes;
- the road (64 across, 96 up) and the sidewalk (64) as numbers of tiles, and what each asks of the map, the junctions, the crossings and their timing, the lanes and their turning arcs, the route search, the roadblock, roadworks and crash pictures, listed from the code as the size study listed them;
- where a blocking object stands so that no passage of 28 pixels is left beside it, per kind of object, and the one lane a person wide on each side of the crash;
- the guarantees that every day is winnable and that the routes are redundant (**city**, **balance**), the fairness a lethal carriageway owes (**crowd-traffic**), and that the placement logic and what blocks what stay the same;
- the order of the pull requests, each one mechanism, and which of the other vehicle entries wait for which.

**The player's words it rests on:** "the road needs only be so large to fit the footprint of the cars next to each other + plus the yellow line. no margin over that needed, really" · "again only consider bounding boxes / foot prints" · "I like the plan. let's see it" (inbox #2336 in amber-lemur).

**What stays:** the passage a stroller needs, every day's winnability and the placement logic, unless the design says otherwise and the player agrees.

**What is judged:** the plan's numbers against the code, by the planners and the reviewer; the player judges the result once it is in the game, in the second item.
