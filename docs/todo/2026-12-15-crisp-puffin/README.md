priority: next

# crisp-puffin — A day's routes are worked out three times as slowly as a month ago · filed 2026-12-15

**What it is.** The orchestrating session's own finding, not asked for by the player: at each dawn the game works out the routes from home to the parks (`RouteTree.for_day()`), and that takes 459 ms where it took 155 on 2026-11-10, on the machine it was measured on. The dawn as a whole is faster than it was (about 0.82 s for the stages timed, against 1.52), because the units are drawn as she nears them and no longer at dawn. The routes are 0.3 s of waiting at every dawn (not measured on a phone), and up to 690 of the 2,390 seconds of the fifteen heaviest test suites.

**What was found** (the record `tools/decisions.sh tawny-heron`; `docs/evidence/tawny-heron-suite-time-2026-12-15/README.md`, section 2). The change that cost most, 159 to 401 ms in the bisection's probe, is 6c6f90fbf, a route to a park ends at the park's junction (#1965, the record tiny-toad; the player's words are inbox #1950 in lilac-koala). Since then each park has bars of its own, the ground, the edge and the streets no way to it may use (`RouteTree.AreaBars`), and the whole city is flooded once for each park under its bars before a route grows (`AreaBars.reach`). About 70 ms more came later, probably by #1968, no route crosses or runs beside another open park, which adds the bars of every other open park.

**Slower too, and left.** The seals went from 22 to 53 ms at a dawn, probably because the same change places about twice as many (the record tiny-toad: 5,392 and 10,657 on open parks' streets), which is what it was for. Laying a city went from 298 to 357 ms, once a run, most of it the second tutorial park (#1987), which was asked for.

**Item.** [the-same-routes-faster.md](the-same-routes-faster.md).

**Beside it.** merry-walrus, the game is laggy, is about the play and not the dawn. golden-pelican and sandy-penguin, the bigger city, change the same code (`RouteTree`, `ReachabilityGrid`) and make the map larger: this entry is built after the route search's cells (#2386) and between two of their steps, never beside one that edits `src/routes/`, and its item takes the timing on the streets and blocks as they are then.

**Proposed, not asked for**: the entry itself and its band.
