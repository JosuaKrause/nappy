priority: later
after: 2026-12-25-sandy-bunny

# crisp-puffin — The route grid is built anew each day for the same city · filed 2026-12-15

**What it is.** The orchestrating session's own finding, not asked for by the player. At each dawn the game works out the routes from home to the parks (`RouteTree.for_day()`). The search itself works nothing out twice (the record `tools/decisions.sh crisp-puffin`); what is left is the grid the search runs on (`ReachabilityGrid`), built anew at each dawn although most of the city is as it was the day before: nearly a quarter of the time of a tree.

**Item.** [the-route-grid-kept-between-days.md](the-route-grid-kept-between-days.md).

**Beside it.** golden-pelican and sandy-penguin, the bigger city, change the same code and make the map larger: this is built after their steps in `src/routes/`, and timed on the streets and blocks as they are then.

**Proposed, not asked for**: the entry itself and its band. It is `later` because what is left is about a tenth of a second at a dawn.
