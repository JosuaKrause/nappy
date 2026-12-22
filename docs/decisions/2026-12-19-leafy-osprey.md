# leafy-osprey — No precinct lies across the main road · 2026-12-21

A finding of the measuring of the new streets, fixed in pull request #2543, on the new streets (#2511). It is no part of the entry's own finding, two cars meeting in a crossing's box, which stays open.

**What was wrong.** The city has two precincts, streets paved for people only, of three blocks each, one along the southern shore and one inland. Rolled across the main road, one paved its junction over, and the main road ended there for cars. They kept driving in, had no room to turn in a full lane, turned on the spot and stood on one another; the pile did not clear while cars kept coming. An inland precinct lay so in 14 of 120 cities and the shore's in 24. The old streets had it too.

**Built.** The inland precinct is rolled again when it crosses the main road. The shore's moves along the shore to the nearer side until it ends at the main road. One that ends there keeps the junction's carriageway and stays allowed. Nothing of the cars' code changes.

**What it rests on.** The main road is one, runs from north to south and does not give way to anybody, and there are two precincts of three blocks (the record M41, the shape of the city); both hold in every city.

- **The shore's half restores what the player asked for**, as the orchestrator reads their words. The border is closed, and "the only exception is the tunnel [...] and the bridge in the south" (PLAYTEST-14 2); its junctions are T-junctions, "except for tunnel and bridge" (PLAYTEST-37 2); and people walk over the bridge "when only cars should be able to" (PLAYTEST-16 3). A precinct paved across the main road's south end shut the bridge off from the cars it is for, in 24 of 120 cities. That the shore's precinct moves to the nearer side, rather than anywhere else, is the orchestrator's pick.
- **The inland half is the orchestrator's pick, open to the player's overturn**: no words of theirs say it.

**Measured** over 120 cities by `tests/probes/leafy_osprey_precinct_across.gd`, a minute of day 1's traffic at each of the 38 junctions that had a precinct across the main road, before and after: pairs of cars whose bodies overlap, summed over the frames, 144,800 and 231; the most cars on one spot 6 and 1. 37 cities change; the other 83 have their precincts where they were. The inland one is rolled 1.81 times on average, for 1.65 before, and 6 times at most of the 24 allowed. Pictures of seed 4244 before and after are in `docs/evidence/no-precinct-across-the-main-road-leafy-osprey-2026-12-21/`.

**A scene recipe is held to it too**: spans it authors across the main road are refused (`precinct.across`). A stretch's saved city is read as saved, and the one of `task-09-crossing.json` still has such a shore precinct, off the stretch the scene shows.

**Known, the morning neighbor.** When one tile of the neighbor's way to the power station is shut, the search for another (`StationWay.way_from()`) ends at 500 tiles, and in 20 of the 120 cities it gives up in some of the asks though sidewalks still lead to the door, 42 of 1598 before this change and 45 of 1584 after. The most one needs is 929 tiles. That is the entry calm-otter's.

**Rejected.** Refusing cars the turn at the dead end: it locks the traffic. Raising the search's bound to 1000 tiles: a search that finds nothing took up to 19.1 ms, 31.9 in a second run, against 9.5 and 15.2 at 500, over a frame of 16 ms.
