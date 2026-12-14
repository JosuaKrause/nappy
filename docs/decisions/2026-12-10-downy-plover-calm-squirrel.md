# downy-plover — The route tree's two open survivors: one held, one argued to change nothing · 2026-12-13

The queue item "Settle the city survivors the first pass left open" held the two mutations of `src/routes/route_tree.gd` that the record downy-plover-striped-rabbit left. One now has a test; the other is argued to change nothing the game can show.

**`p2-end-clear-streets`, held.** The mutation drops `or bars.streets.has(at)` from `_end_is_clear()`, the half that refuses a merge into a way home running along the park's own street. `_test_a_probe_does_not_merge_on_its_own_areas_street` (`tests/test_route_tree.gd`) grows the hand-drawn map of a fenced park and its four diagonal parks under one pinned roll, 87, and asks that no branch has a cell past its first on its own park's street. With the mutation three cells are, and the test fails (`tools/mutation-run.py`); without it none is.
- **Why it was missed:** it shows in three of the first 400 rolls (87, 191, 308), and only to a check that counts the park's edge cells as well as its streets' tiles, as `_bars_for()` does.
- **A pinned roll and not a hand-laid order**, because the order of the parks and the walks draw from one generator; the suite's other hand-drawn maps pin theirs too.
- **Tried and not kept:** 24 and 300 rolls checked against the streets' tiles alone, which the mutation passed; and a sweep of rolls inside the test, which costs the suite more than the one roll that shows it.

**`p2-trunk-not-adopted`, argued equivalent, with no test.** The mutation makes `_grow_the_trunk()` find its path and add nothing. The trunk is the shortest way from the home to the nearest cell a branch colored. Every route's last cell lies one step from the home, by a step the trunk's search may take back, so the nearest colored cell is that one, the path is that cell and the home, and the cell already has its parent and its color. On the first day the doorstep's street and the first junction box are not kept ground, so the same holds there.
- **Compared with and without the mutation, with no difference in the tree or its routes:** 264 home streets under 3 rolls on the fenced park's map, 207 trees on the hand-laid first day's map, and 80 generated first days.
- **What the argument does not rule out:** a branch grown without the rule that keeps routes off other parks, which enters the home through another open park's ground while no other branch ends beside the home. No such tree was found.

**Not changed:** `src/`. If the argument holds everywhere, the call that adopts the trunk, and perhaps the whole of `_grow_the_trunk()`, does nothing; it stays, since it is what keeps the home joined to the tree in the one case the argument leaves open.
