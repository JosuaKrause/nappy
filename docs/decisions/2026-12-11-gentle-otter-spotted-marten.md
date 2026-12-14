# gentle-otter — The route tree's seed pins leave for drawn parks, its four shares for a probe · 2026-12-13

`tests/test_route_tree.gd`, the last suite of the entry that asked for a mocked city in the seed-pinned suites (inbox #2130 in calm-magpie). Nothing under `src/` changed. Each mutation was made in a checkout of its own and none is committed.

**Drawn, with the mutation each case fails under.**
- The spur to the power station's door (was city 5269 on day 14): two parks, her home and a recorded power station whose door is on a park's own street, so no way there keeps off every open park's street. Without the spur's fallback onto such a street the case fails.
- The cells ahead of her along a route, at a cell several routes share and off the tree, and her heading turning only where a route doubles back (was three cities): the suite's hand-laid map of five parks under one roll. Every answer held on each of 300 rolls swept (0 up to 300, not kept in the suite), but one: the bound below, which roll 171 breaks. Choosing the worse way, no limit on the distance, an answer off the tree, following only the first route through a cell and reading her heading from one cell each fail it.
- Two areas share ground: the tree's cells are under three fifths of its routes' cells on the drawn map. A tree whose second ways end only at the doorstep fails it. The bound is a number read off the suite's fixed roll: over 400 rolls the real tree's ratio runs 0.275 to 0.623, so one roll in a few hundred breaks it, and the broken one gave 0.66 to 0.84 over eight rolls; its comment says a failure after a change to the growth is investigated and the bound is not loosened.
- Each of the fourteen days grows a tree of its own.
- A second route offered to every park is no case: it is an offer, not a promise (the tree's own doc), and a lone park on the drawn streets is left with one route on 6 of 400 rolls, so no simple map makes it certain; the probe's `TWO` line measures it. The case that held it on one roll (it failed on 105 of 400 rolls of the five-park map) was dropped, and the mutation of no second probe is held by no drawn case.
- The heading case no longer asks that the longest route double back somewhere: 82 of 300 rolls draw a longest route that does not, so the cells that do are skipped when they occur.

**Left the suite as a measurement**, `tests/probes/gentle_otter_route_tree_shares.gd`, over six cities on days 1, 5, 9 and 14: cells that two areas share 0.465, with no day without one; areas offered two routes 0.609, where the suite's floor was 0.6, so one seed's noise could cross it; the worst day's gaps 0.262 of its rim; areas reached another way on day 5 than on day 1, 1.000.

**Kept on generated cities**, the header saying why: the sweeps that ask an exact promise of every day the generator plans (a route arrives, stays off shut streets and the main road, crosses a carriageway only at a junction, ends where it touches its area, keeps off other open parks; a street that holds only ends is off the tree; two routes of one area share no cell; every reachable area is on the tree; a gap joins two strands and is on the rim; the same day grows the same tree).

**Tried and not kept.** "A cell two areas carry and one three carry" for the sharing: the broken tree passes it, since random walks to one doorstep cross anyway. "Where two routes meet they go on together": the real tree breaks it too, since the trunk and the second ways braid routes.

**One roll is left pinned:** `OWN_STREET_ROLL` (87, found by sweeping 0 up to 400, where 87, 191 and 308 hold the case's premise) for the probe that must not merge on its own park's street, which needs a random walk of the fallback route along a diagonal park's street and no drawn setup makes that certain; its comment says how to find another after a change to the growth's draws.

**One mutation survives, argued to change nothing:** without the early return in `cells_ahead()` for a tile that has no tree under it, the search finds nothing either way. Only a tile that is no node of the grid differs, and she cannot stand on one.
