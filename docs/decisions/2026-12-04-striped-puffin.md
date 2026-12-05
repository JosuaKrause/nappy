# striped-puffin — A street of the escape stands one placed event wherever the bag holds one that fits; the trucks are owed to the director and are not a street's marble · 2026-12-04

striped-puffin's `raise-the-escape-density.md`. The player, in downy-owl (inbox #2015 in downy-owl), right
after the notes on the abduction vans: "also escape feels really empty right now -- we need more things and
less spaced out".
A re-report in part of curly-moose #803, whose record is `tools/decisions.sh lilac-marten-striped-stork`.
The player's earlier answer on how many a street holds stands, at most one placed event a street: "one per
street. fill empty in if any segment or location in the street has an event" (inbox #1185 in gentle-owl).

**Built.** (1) `MarbleDraw` does not count a row handed to the director (the escape's trucks) as one of
a street's marbles: the marble is taken and owed, as often as it comes up (at most six a street,
`MarbleDrawJob.OWED_A_UNIT_AT_MOST`, a guard against a bag of nothing else, which binds under the default
bag in about one street a plan: 23 of 712 draws over 24 seeds owed six, and the trucks it refuses stay in
the bag), the truck is judged alone
among the plans handed in and laid nowhere in the street, and the street draws on, so it stands one placed
row whenever the bag holds one that fits. Before, a truck's marble was the street's one marble and the
street stood nothing: that, and not the one empty marble, was the 44% of streets with nothing. (2)
`DaySpec.ESCAPE_BAGS` gains `E`, the default: 36 trucks, 26 explosions, 3 vans, 2 roadblocks and 1 empty
marble. The vans, roadblocks and empty marble are bag `D`'s counts; the explosions fill the rest of a
plan's streets and the trucks are the most. Bags `A` to `D` are drawn by the new rule too.
`tests/probes/escape_winnable.gd` prints the trucks owed a plan and the distance from each placed van,
roadblock and explosion to the nearest other one. The test that every bag holds as many marbles as the
others is gone: trucks no longer count against a street.

**What it moves in earlier records.** misty-plover's "a street that draws the truck marble stands
nothing" no longer holds: a street that draws a truck owes it and draws on. polite-tapir-misty-lynx's "one
marble a street, which stands a row alone in the street or leaves it empty" holds for the placed rows:
the owed truck stands in no segment or location of the street, so a street still stands one event at most
(inbox #1185 in gentle-owl). frosty-marmot's reading that her walk meets more trucks than explosions
heard does not hold under bag `D` as measured here or under bag `E` (below); its own figures for bag `D`
(commit dde7cc2a4: trucks 4.67 / 3.33 against explosions 4.00 / 3.17) were taken on an older main, whose
convoy siting has changed since (tall-raven #1850 among other changes), and which of those moved them is
not known.

**What was measured** (plans and walks over twelve seeds 4242, 1, 77, 9001, 23, 5, 31337, 2024, 7, 808,
4216201080, 11, both exits, the game's plain walker, which plays no lure; tunnel / bridge; "before" is bag
`D` on main at ed930dc44, measured on this branch before its changes; the owed trucks before are the
bag's 14 of 32 marbles over about 31 streets, not counted):

| | D, before (main, ed930dc44) | E, the default |
|---|---|---|
| Placed events a street (vans, roadblocks, explosions) | 0.55 | 0.97 |
| Streets standing none | 45% | 3% |
| Nearest other placed event, mean tiles | 14.0 | 10.8 |
| Vans and roadblocks placed a plan | 2.8 and 1.9 | 2.8 and 1.8 |
| Trucks owed to the director a plan | about 14 | 28.6 |
| Trucks met a walk | 2.8 / 3.3 | 3.3 / 4.0 |
| Explosions heard a walk | 3.9 / 3.7 | 4.9 / 6.3 |
| Walks out (of 12) | 3 / 6 | 5 / 5 |

**Trucks met and explosions heard.** The bag holds the most trucks, then explosions, then vans, then
roadblocks, then empty (the player's order, inbox #785 in minty-lemur), and her walk meets fewer trucks than
it hears explosions, in these measurements of bag `D` and of bag `E`. Owing more trucks (53 a plan, 70 truck marbles) met 4.0 / 3.1 against
6.5 / 5.5 heard, and a handout wait of 0.10 against 0.25 met 3.5 / 3.6 against 4.3 / 5.2 heard with more
crying (the walker 6 of 24 out): the trucks she can meet are the lanes', so the wait stays 0.25. Fewer
explosions would leave streets standing nothing. Whether the player's order is the bag's or what her walk
meets is the player's to say; the pull request waits for the answer.

**Not taken.** Two marbles a street (bags of 32 and 64 marbles tried) put 1.35 placed events on a street at
7 tiles, but overturn "one per street" (inbox #1185 in gentle-owl), tripled the vans and roadblocks and
left the walker 1 and 0 of 24 walks out. No empty marble: the player called the empty marble absolutely
needed (inbox #785 in minty-lemur). One placed event a street cannot stand closer than about ten tiles.

**Open to the player.** The redraw rule and the bag `E` counts; the order of trucks and explosions as the
bag's or as what she meets; the wait share left at 0.25. `--escape-bag D` plays the lilac-marten default
under the new rule.
