# striped-puffin — The escape's default bag is drawn twice a street, from a bag of twice the trucks and explosions · 2026-12-04

striped-puffin's `raise-the-escape-density.md`. The player, in downy-owl, right after the notes on the
abduction vans: "also escape feels really empty right now -- we need more things and less spaced out".
A re-report in part of curly-moose #803, whose record is `tools/decisions.sh lilac-marten-striped-stork`.

**Built.** `DaySpec.ESCAPE_BAGS` gains `E`, the default now: 31 army trucks, 27 explosions, 3 vans, 2
roadblocks and 1 empty marble, drawn twice a street (`ESCAPE_MARBLES_A_STREET`). The vans, roadblocks and
the one empty marble are bag `D`'s (the former default, which `--escape-bag D` still plays, one marble a
street); the trucks and explosions are doubled, so the player's order (trucks > explosions > vans >
roadblocks > empty, inbox #785 in minty-lemur) holds. `tests/probes/escape_winnable.gd` also prints the
distance from each placed van, roadblock and explosion to the nearest other one.

**What was measured** (the probe's plans over 24 seeds; walks over twelve seeds 4242, 1, 77, 9001, 23, 5,
31337, 2024, 7, 808, 4216201080, 11, both exits, the game's own plain walker, which plays no lure):

| | D, before (one a street) | E1, D's marbles twice a street | E, the default (64 marbles, twice) |
|---|---|---|---|
| Dangers placed a street (vans, roadblocks, explosions) | 0.55 | 1.34 | 1.35 |
| Streets standing none of the three | 45% | 1% | 0% |
| Nearest other placed event, mean / median, tiles | 14.0 / 13.2 | 7.0 / 6.3 | 7.0 / 6.1 |
| Vans and roadblocks placed a plan (12 seeds) | 2.8 and 1.9 | 9.1 and 6.1 | 8.1 and 5.1 |
| Walks out, tunnel / bridge (of 12) | 3 / 6 | 0 / 1 | 0 / 0 |
| Route streets holding something, tunnel / bridge | 70% / 64% | 99% / 100% | 100% / 100% |
| Of those, a van or a roadblock | 17% / 15% | 50% / 50% | 41% / 46% |
| Trucks met a walk, tunnel / bridge | 2.8 / 3.3 | 1.8 / 0.8 | 2.4 / 1.3 |

**Why E and not E1.** The same marbles drawn twice a street (E1) tripled the vans and roadblocks: a unit
holds at most one of a row (`MarbleDraw`), so the second marble is forced off the row the first drew and
the rare rows come up far more than their share of the bag. E doubles only the trucks and explosions, which
only wake the baby; the plain walker still wins none of 24 walks, so the lethal rows come up in about the
same number of plans with either, and count in the bag moves them little (planned with counts of 100, 90, 3,
2, 1: 7 vans a plan; 60, 55, 1, 1, 1: 4.5 vans and 4.7 roadblocks). **The lethal rows rise with the second
marble whatever the counts**, so a fuller escape of this kind costs the plain walker its wins.

**Not taken.** One marble a street with the trucks and explosions given the empty marbles' share: the
player's order (trucks > explosions) caps the placed share at about half of the streets, which is what D
already stands. A shorter handout wait fills the gaps in time with trucks and moves nothing on the plan.

**Open to the player.** (1) Two marbles a street overturns inbox #1185 in gentle-owl, "one per street",
which the former test held; it is the orchestrator's pick that the later note asks for more. (2) Whether the
plain walker's loss of every win is the right price: a player who plays the lure at a roadblock and waits
for a van to drive off may win more, and only play says. `--escape-bag D` plays the former default and
`--escape-bag C` the bag of nine empty marbles twice a street.
