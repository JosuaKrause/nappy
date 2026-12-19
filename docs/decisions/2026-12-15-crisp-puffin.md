# crisp-puffin — The same routes, worked out in about half the time · 2026-12-19

At each dawn the game works out the routes from home to the parks (`RouteTree.for_day()`). Since each park has bars of its own (the record tiny-toad, inbox #1950 in lilac-koala) that took about three times as long as before (the record tawny-heron). Every route, closure and seal stays exactly the same.

**Built** (#2406), in `src/routes/route_tree.gd` alone. Four things were worked out again and again and are worked out once: the steps that lead into each cell, for the floods back from a park; what a cell says of its street (a junction, a main road, which band of the road); which ways are open from a cell under one park's bars; and whether a tile may be walked on under those bars. One flood and one walk per park stay, since each park has its own.

**Nothing changed, and how that was seen.** `tests/probes/route_fingerprint.gd` prints the same 721 lines before and after, on 48 cities and all 14 days. Twelve more cities, on the game's streets and on streets seven tiles wide running up and six running across, give the same 361 lines of routes, closures and seals.

**The time**, main and this change in turns, on a machine busy with other work (load 11 to 26), so the pairs say more than the numbers. The routes alone, 50 of them: 1432 and 749 ms, 1024 and 602, 1251 and 686. The same part of a whole dawn: 859 and 464 ms, 845 and 546, 823 and 447. So a day's routes take between half and two thirds of the time.

**Where the time goes after it**, of a tree of 522 ms: the floods back from the parks 174, the walks home 141, the grid built anew each day 126, the rest 42 or less each. The question whether a tile may be walked on takes 130 of the floods' and walks' time. The probes, the scripts and what they printed are in `docs/evidence/crisp-puffin-same-routes-2026-12-19/`.

**Left, and open in the entry:** the route grid is built anew each day for the same city. **Rejected for it:** building it from the list of walkable tiles, which is wrong where a recipe changes the ground outside the streets.
