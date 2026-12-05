# lilac-puffin — The director asks the walk's events for its live plans · 2026-12-04

**Layer:** simulation (`EventDirector`) asking a model-layer object (`WalkEvents`), the direction the layer map allows.

## Built

- `WalkEvents.placed_and_unspent()` answers the walk's plans that are placed and not yet spent, in the order of `plans()`, a new array each call. `placed_within(area)` asks it instead of looping the raw list.
- `EventDirector.start_day()` is handed the walk's events (`WalkEvents`) in place of the raw plan array; the director keeps it, reads `plans()` once for what it owes, and asks `placed_and_unspent()` for the plans a row sent ahead of her is kept clear of and for the sweep's nearby plans. `_placed_and_unspent()` is gone. `EventsAhead` hands the director its `_walk`.
- `ResistanceDirector._a_roadblock_the_day_placed()` asked the same filter of its own walk's plans and now asks `placed_and_unspent()`.
- `EventStreaming.planned_count()`, `keep_live()` and `take_away_within()` looped the same set (the last two with a further condition each) and ask it too.
- `FakeWalkEvents.placed_and_unspent()` answers from the plans a test set; the director's suites and the probes hand `start_day()` a fake. `tests/test_walk_events.gd` asks the real holder for the live plans of a hand-built list, one added and one spent since.

## Picks (open to the player's overturn)

- **The director is handed the `WalkEvents` object, not a second object beside the array.** The item says the director asks the holder; the holder is `WalkEvents`, which the director's caller already has, so `start_day()`'s plan parameter changes type rather than a new parameter or setter appearing. The plainer alternative, the loop left in the director, is the state it was in.
- **`FakeWalkEvents` copies the plans it is given** (as it already did), so a suite that appended to its array after `start_day()` would no longer reach the director; none does.
- **Left on the raw list, with their reasons:** the dev route rig planner's loops over `EventManager.plans()` (a dev tool asking the manager, each with further conditions), `dev_rig`'s, `park_cordon_sweep`'s and the telemetry observer's loops (they ask for placed plans alone, or placed and in the world, not unspent), and `EventDirector.start_day()`'s own read of every plan for what it owes (it reads all of them, spent or not).
- `tests/test_pursuer_on_foot.gd` is also in the fence of the live `SpawnSiting.least_distance()` removal; one call-site line changed there.

## Behaviour

Unchanged: the same plans are asked in the same order; the director, event-manager, sent-down-her-line, resistance and park-cordon suites pass.
