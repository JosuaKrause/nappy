# crisp-puffin — The same routes, worked out in about half the time · 2026-12-19

At each dawn the game works out the routes from home to the parks (`RouteTree.for_day()`). Since each park has bars of its own (the record tiny-toad, inbox #1950 in lilac-koala) that took about three times as long as before (the record tawny-heron). Every route, closure and seal stays exactly the same.

**Built** (#2406), in `src/routes/route_tree.gd` alone. Three things were worked out again and again and are worked out once: the steps that lead into each cell, for the floods back from a park; what a cell says of its street (a junction, a main road, which band of the road); and which ways are open from a cell under one park's bars.

**Nothing changed, and how that was seen.** `tests/probes/route_fingerprint.gd` prints the same 721 lines before and after, on 48 cities and all 14 days.

**The time**, for ten cities on the days 1, 2, 5, 9 and 14, before and after in turns, on a machine busy with other work (load 8 to 13), so the pairs say more than the numbers: 632 and 373 ms, 776 and 380, 764 and 474.

**Where the time went**, as shares of the first profile: the floods back from the parks 39 to 45%, the walks home 38, the grid built anew each day 14, the rest 5 or less each. After the second cut a tree took 541 ms, of which the walks home 231, the floods 150 and the grid 99. After the third no profile was taken.

**Left, and open in the entry:** the route grid is built anew each day for the same city. **Rejected for it:** building it from the list of walkable tiles, which is wrong where a recipe changes the ground outside the streets.
