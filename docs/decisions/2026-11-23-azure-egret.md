# azure-egret — SpawnSiting.least_distance() is removed; the view's half height has one name · 2026-12-04

The entry (filed 2026-11-23 from polite-tapir's standing-rest design, section 2) said `SpawnSiting.least_distance()`
had been `return Offscreen.min_boundary()` since pull request 1664: the view's half height, 180px, under two
names, a place for the two to drift apart.

## What was built

`least_distance()` is deleted and every reader calls `Offscreen.min_boundary()` directly: `SpawnSiting`'s own
`just_out_of_sight()`, `lead_up_a_lane()` and `is_out_of_sight()`, `EventSpawner`, the cost table's sentence in
`docs/COSTS.md` (written by `tools/cost_table.gd`), `docs/EVENTS.md`, the comments in `src/offscreen.gd` and
`src/events/data/event_catalogue.gd`, and the suites and probe that named it. Behaviour is unchanged: the two names
returned the same number, so no check was added or removed. The search the entry gave, run again, found two suites
the entry's list did not name (`tests/test_event_carets.gd`, `tests/test_events_catalogue.gd`); they changed the same way.
`tools/cost-table.sh --check` passes and the touched suites pass with unchanged check counts.

## Open to the player's overturn

The orchestrator's pick, the plainest that keeps every recorded word: `just_out_of_sight()`'s doc comment now carries
the one sentence the removed function's own comment held (the half height is the worst case
`EventDef.validate()` checks a row's field against), since the reason the number is the floor is current and is kept.
The entry holds no player quote; the band `later` was the filer's.
