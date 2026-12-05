# striped-puffin — Every street of the escape stands its one event, from a bag with no empty marble and a truck that is not a street's marble · 2026-12-04

striped-puffin's `raise-the-escape-density.md`. The player, in downy-owl, right after the notes on the
abduction vans: "also escape feels really empty right now -- we need more things and less spaced out".
A re-report in part of curly-moose #803, whose record is `tools/decisions.sh lilac-marten-striped-stork`.
The player's earlier answer on how many a street holds stands: "one per street. fill empty in if any
segment or location in the street has an event" (gentle-owl 57).

**Built.** (1) `MarbleDraw` does not count a row handed to the director (the escape's trucks) as one of
a street's marbles: the marble is taken and owed and the street draws on, so a street stands one placed
row whenever the bag holds one that fits. Before, a truck's marble was the street's one marble and the
street stood nothing: that, and not the one empty marble, was the 45% of streets with nothing. (2)
`DaySpec.ESCAPE_BAGS` gains `E`, the default: 27 trucks, 26 explosions, 3 vans, 2 roadblocks and no empty
marble. The vans and roadblocks are bag `D`'s counts; the explosions fill the rest of a plan's streets
and the trucks stay the most (the player's order, inbox #785 in minty-lemur). Bags `A` to `D` are drawn
by the new rule too. `tests/probes/escape_winnable.gd` prints the distance from each placed van, roadblock
and explosion to the nearest other one. The test that every bag holds as many marbles as the others is
gone: trucks no longer count against a street, so a bag's size is no longer the marbles a plan draws.

**What was measured** (plans over 24 seeds; walks over twelve seeds 4242, 1, 77, 9001, 23, 5, 31337, 2024,
7, 808, 4216201080, 11, both exits, the game's plain walker, which plays no lure):

| | D before (old rule) | E, the default |
|---|---|---|
| Placed events a street (vans, roadblocks, explosions) | 0.56 | 1.00 |
| Streets standing none | 44% | 0% |
| Nearest other placed event, mean / median, tiles | 14.4 / 13.0 | 10.7 / 10.6 |
| Vans and roadblocks placed a plan | 2.9 and 1.9 | 3.0 and 1.9 |
| Trucks met a walk, tunnel / bridge | 2.8 / 3.3 | 2.0 / 4.5 |
| Walks out, tunnel / bridge (of 12) | 3 / 6 | 2 / 5 |
| Route streets holding something, tunnel / bridge | 70% / 64% | 100% / 100% |
| Of those, a van or a roadblock | 17% / 15% | 18% / 15% |

**Not taken.** Two marbles a street (bags of 32 and 64 marbles tried) put 1.35 placed events on a street at
7 tiles, but overturn gentle-owl 57, tripled the vans and roadblocks and left the walker 1 and 0 of 24
walks out. A shorter handout wait (`ESCAPE_HANDOUT_WAIT_SHARE` 0.15 against 0.25) met no more trucks (1.9
and 4.4 a walk) and made the baby cry more (the walker 5 of 24 out): the trucks she can meet are the
lanes' (`docs/EVENTS.md`), so the wait stays 0.25. One placed event a street cannot stand closer than
about ten tiles; a closer escape needs a second placed event a street, which the player's answer rules out.

**Open to the player.** The redraw rule and the bag `E` counts, the wait share left at 0.25, and the
walker's two fewer wins. `--escape-bag D` plays the lilac-marten default under the new rule.
