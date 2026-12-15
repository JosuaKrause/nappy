priority: next

# crisp-puffin — A day's routes are worked out three times as slowly as a month ago · filed 2026-12-15

**What it is.** The orchestrating session's own finding, not asked for by the player: at each dawn the game works out the routes from home to the parks (`RouteTree.for_day()`), and that takes 459 ms where it took 155 on 2026-11-10, on the machine it was measured on. The dawn as a whole is faster than it was (about 0.8 s for the stages timed, against 1.5), so nothing is broken; it is 0.3 s of waiting at every dawn, more on a phone, and about 690 of the 2,390 seconds of the fifteen heaviest test suites.

**What was found** (the record `tools/decisions.sh tawny-heron`; `docs/evidence/tawny-heron-suite-time-2026-12-15/README.md`, section 2). The change is 6c6f90fbf, a route to a park ends at the park's junction (#1965, the record tiny-toad; the player's words are inbox #1950 in lilac-koala). Since then each park has bars of its own, the ground, the edge and the streets no way to it may use (`RouteTree.AreaBars`), and the whole city is flooded once for each park under its bars before a route grows (`AreaBars.reach`). The seals went from 22 to 53 ms, probably by the same change; laying a city from 298 to 357, most of it the second tutorial park (#1987).

**Item.** [the-same-routes-faster.md](the-same-routes-faster.md).

**Beside it.** merry-walrus, the game is laggy, is about the play and not the dawn. The bigger city makes the map larger, so the routes take longer again: the timing is taken again after the streets and blocks change.

**Proposed, not asked for**: the entry itself and its band.
