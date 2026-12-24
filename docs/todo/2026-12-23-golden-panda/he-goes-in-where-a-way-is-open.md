# He goes in where a way is open

**What happens:** on day 3 of seed 2 the neighbor stops nine tiles short of the power station's door with a way to it still open, where without the parked vehicles at real size he goes in; his search for a new way is bounded (`StationWay.REPLAN_EXPANSIONS`).

**Built when:** he goes in wherever a way to the door is open, and what shuts the last way on day 9 of seed 17 (below) is named, and filed as a fault or left as allowed under inbox #1919 in fluffy-sparrow.

**The other of the two mornings:** of 30 mornings (seeds 1 to 30, day `1 + seed % 9`) he gets in on 28. The record golden-pelican-curly-tapir (pull request #2714) names the two he fails: seed 2 day 3, above, and seed 17 day 9, where no way to the door is left, a row of burnt-out cars standing beside it. The review of pull request #2776 (what shuts a sidewalk) counts 28 of 30 again with that change in.

**Replay:** `tools/test.sh probes/golden_pelican_the_neighbors_door.gd` (about ten minutes); its `CITY` lines name each morning and what stands by the door.

**To find out,** for seed 17: what shuts the last way. The player, agreeing that no way to the station needs guaranteeing, said "agreed. no need to guarantee" (inbox #1919 in fluffy-sparrow), so a morning without a way is a fault only if what shuts it is meant to be kept off the door (the entry sunny-goose, the station's door under a sealed street). The search's bound is also the entry calm-otter's.
