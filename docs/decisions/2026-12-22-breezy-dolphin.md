# breezy-dolphin — A route to a courtyard ends its yellow at the archway, on trial · 2026-12-22

**A trial.** The yellow curb of a route that ends in a courtyard partway along a street ends at the courtyard's archway. The player, asked whether the yellow should stop at the entrance of a courtyard instead of running past it to nowhere: "stopping early would be too obvious -- the plan is that the new city design makes the yellow lines completely obsolete. but let's try stopping early and see how it feels in game" (inbox #2690 in azure-sparrow). So they judge it by playing, and expect it may give the way away too plainly; the review item breezy-dolphin asks both.

**It changes one case of an earlier decision, by the player's own word.** A street is tinted whole or not at all, also where the route ends at a calm area partway along (PLAYTEST-97 2; `tools/decisions.sh M170`). Every other street stays whole.

**The whole of it is one class and one question**, so it is easy to take back: `ArchwayTintEnd` (`src/routes/archway_tint_end.gd`), asked by `RouteTree.marks_the_kerb_at()`. Deleting the call and the file, with `tests/test_archway_tint_end.gd`, the checks on cut streets in `tests/test_routes_kerb_tint.gd`, the tree's record of its adopted ways and the sentences in `docs/CITY.md`, restores the whole street. The city draws the answer as it draws any tint, and nothing else asks for the marked street: the closures, the seals and the corridor's depth ask the tree which streets it is on, the thoughts and the run log never ask about the tint, the tutorial's lesson streets hold its own route from end to end, and the escape's chains answer the tint themselves.

**The street is kept whole by what the ways walk.** The class is handed every way the tree walks, the branches' routes and the trunk and spur, which no branch holds. A cell is longer than the archway's opening, so the cells a route turns in by reach a little past the far jamb; they are excused for that route alone, and any other way through the same cell walks there.
- *Rejected:* excusing those cells for every way, read off the cells the tree runs through. Where the archway stands in a street's first or last cell, the cell beside it is also the only one past the jamb that a passing route has there, so a street another route walks from end to end loses its last tile of yellow.
- *Rejected:* a case of its own for archways in a street's end cells, which mends that one shape and leaves the excuse shared.

**Picks, open to the player's overturn.**
- The yellow ends at the archway's far jamb, seen from the end of the street the route leaves toward home, so the opening itself has yellow before it.
- Both sidewalks end there, not only the archway's side: the mark says "this street" everywhere else, and a mark on one side alone is what the player turned down before (PLAYTEST-97 1).
- A street is cut wherever no route walks past the archway, the case included where the stretch beyond would lead on to other yellow streets: no route goes that way. The alternative keeps those whole and cuts only where the yellow runs into nothing.
- A route that walks past the archway keeps the street whole, and so does the court's own route where it crosses at the junction and comes back along the other sidewalk. Routes that turn in from both ends each keep what they need.

**Measured** with `tests/probes/yellow_past_the_archway.gd` (26 cities, days 2 to 14, the day's own route tree, each route judged by its own walk): 444 routes end in a courtyard, on 250 of 338 city-days. For 18 of them the archway ends the street. Of the rest:

| the stretch past the archway | routes | yellow there before | yellow there now |
|---|---|---|---|
| no route walks it, and it leads nowhere yellow | 221 | 221 | 0 |
| no route walks it, but its far junction has other yellow streets | 71 | 71 | 0 |
| a route walks it | 134 | 134 | 134 |

The stretch that leads nowhere is 155 px on average. No curb tile that a route walks is left plain, over those days and over day 1 alone. With the through-alleys taken out of the route graph, which is how the queue's entry lilac-raven would have it, the same sweep gives 221, 64 and 138, and 0 left in the first two rows.

**Parks and the other calm places: the same thing does not happen.** No route of the sweep to any other kind of calm area has its first street begin partway along it, since a way to a park ends at a corner box.

**The escape is unchanged, and has a case of its own.** Its two chains mark every street they walk the middle of, whole. Of 18 marked streets at an archway a chain goes through, over the 26 cities, 9 are walked on one side of the archway only, so there a stretch no chain walks is yellow. A chain does not end there, it comes back out, so this is another shape than the one the player was asked about; nothing was changed.
