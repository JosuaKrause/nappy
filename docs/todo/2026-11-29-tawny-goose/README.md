priority: bug

# tawny-goose — A cyclist sited near the map's edge gets a badge that comes down with nothing appearing · filed 2026-11-29

**The rule broken** (minty-dolphin #852): "a badge shouldn't disappear before the entity is visible". A cyclist sited within one second's walk of the map's edge has his badge raised, and it comes down at the moment he would be created, with nothing appearing: `PendingWarning.down_her_line()` finds no place off the map by then and `EventsAhead._warn_down_her_line()` withdraws the warning (`path.size() < 2`). It is main's, found by the review of #1808 (gray-bunny) on the probe `tests/probes/gray_bunny_cyclists_sent.gd`: two of 66 cyclists over six generated cities and days 1 to 14 (seed 772134 day 14, sited start (2736, 47), her at (2736, 278); seed 772166 day 3, sited start (2288, 26), her at (2288, 226)), the same on main without #1808.

**Read as:** a badge that comes down for nothing is a defect against the player's own rule, not a difficulty setting; the rate is small (about 0.02 a day on the walk the probe measures) and the rule has no exception for it.

**Proposed, not asked for:** the band `bug` is the orchestrator's proposal, the fix and its test are the filer's. **Items.** `refuse-him-at-siting.md`.
