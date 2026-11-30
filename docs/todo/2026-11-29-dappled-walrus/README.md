priority: next

# dappled-walrus — The route tree's heading claim holds on every city · filed 2026-11-29

**Found** by the review of the tutorial-ground pull request, which confirmed it on origin/main (a8db2bde0): the claim of `tests/test_route_tree.gd`, that standing on a route the cells counted as ahead of her are the same set for any heading within 30 degrees of the route's own, and that a place a block down the route stays ahead, fails on 2 of 30 cities (seeds 4400 + 31 a step, below 30). Seed 4741, day 9: 193 cells ahead against 95, at 15 and 30 degrees off square. Seed 5144, day 1: 173 against 116 at 30 degrees, and a place a block down the route is no longer ahead. The builder of that pull request measured 4 of 30 cities on the tutorial-first generator, with the same shape of failure (a few cells to dozens). The suite now sweeps six seeds that hold it.

**Proposed, not asked for:** filing it, and the band `next`, are the filer's. **Read as:** `RouteTree.cells_ahead()` answers by heading in a way that is not stable within the 30 degrees the claim is about on some routes; whatever reads it (the placement of events ahead of her) then sees a different "ahead" for a small turn of her heading. Either the tree's answer or the claim is wrong, and which one is a design call.

**Items.** `is-the-tree-or-the-claim-wrong.md`.
