# lilac-puffin — The director asks the walk's events for its live plans · 2026-12-04

**Layer:** simulation (`EventDirector`) asking a model-layer object (`WalkEvents`), the direction the layer map allows.

## Built

- `WalkEvents.placed_and_unspent()` answers the walk's plans that are placed and not yet spent, in the order of `plans()`, a new array each call. `placed_within(area)` asks it instead of looping the raw list.
- `EventDirector.start_day()` is handed the walk's events (`WalkEvents`) in place of the raw plan array; the director keeps it, reads `plans()` once for what it owes, and asks `placed_and_unspent()` for the plans a row sent ahead of her is kept clear of and for the sweep's nearby plans. `_placed_and_unspent()` is gone. `EventsAhead` hands the director its `_walk`.
- `ResistanceDirector._a_roadblock_the_day_placed()` asked the same filter of its own walk's plans and now asks `placed_and_unspent()`.
- `src/events/simulation/event_streaming.gd` `planned_count()`, `keep_live()`, `take_away_within()` and `take_away_the_unseen_within()` looped the same set (the last three with further conditions) and ask it too.
- `src/dev/route_rig_planner.gd`'s five loops over placed, unspent plans (the planned doors it lets her out of, the latched doors, the doors she walks to, the fixed bodies not yet in the world, whether a point is at a door) ask `EventManager.walk_events().placed_and_unspent()` and keep their further conditions.
- `FakeWalkEvents.placed_and_unspent()` answers from the plans a test set; the director's suites and the probes hand `start_day()` a fake. `tests/test_walk_events.gd` asks the real holder for the live plans of a hand-built list, one added and one spent since.

## Picks (open to the player's overturn)

- **The director is handed the `WalkEvents` object, not a second object beside the array.** The item says the director asks the holder; the holder is `WalkEvents`, which the director's caller already has, so `start_day()`'s plan parameter changes type rather than a new parameter or setter appearing. The plainer alternative, the loop left in the director, is the state it was in.
- **`FakeWalkEvents` copies the plans it is given** (as it already did), so a suite that appended to its array after `start_day()` would no longer reach the director; none does.
- **Left on the raw list, each read and classified** (every loop over `plans()` under `src/`):
  - `src/dev/dev_rig.gd` `first_event_position()`: asks placed or not placed (an unplaced plan names a row waiting for her walk), spent or not; `_hold_beside()`: asks placed plans that detain her, spent or not.
  - `src/dev/scene_recipe_runtime.gd` (two loops): ask every plan by its recipe entry and install every plan's row and facing; no placed or spent question.
  - `src/dev/route_rig_planner.gd` `_fixed_body_plans()`: an incremental sort of the raw list by whether a row stands as a fixed body, kept so only the plans added since the last ask are read; `body_clear_tiles()` then asks that subset for placed, unspent plans not in the world, a question over the cache and not over the whole walk.
  - `src/resistance/resistance_director.gd` (four loops over `EventManager.plans()`): ask masts by id or by `is_a_live_mast()` (silenced, not spent), and place a mast beside a mark; none asks placed-and-unspent.
  - `src/events/simulation/event_manager.gd` (the day's row counts for the dev readout): counts every plan, spent or not.
  - `src/events/simulation/event_streaming.gd`: the leave-the-world pass (every plan), the streaming pass (`streaming_distance_from()`, which answers infinity for a spent or an unplaced plan, the plan's own question), `mast_foot()`, `silence_mast()` and `silence_every_mast()` (by mast id, spent or not), and the repeating-plan sort (`plan.repeats()`).
  - `src/events/simulation/events_ahead.gd`: the dawn pass over plans left for her walk (unplaced ones, the opposite set) and the dusk fire pass (`is_a_set_piece_on_her_way()`, never in the world, not spent; it does not ask placed).
  - `src/events/simulation/event_director.gd` `start_day()`: reads every plan for what the day owes, placed or not.
  - `src/telemetry/telemetry_observer.gd` `_watch_met_events()`: asks placed plans in the world, not whether spent.
  - `src/events/model/walk_events.gd`: `is_clear_at()` walks the pre-sorted plans that keep ground clear; `_catch_up()` sorts the raw list.
  - `tests/park_cordon_sweep.gd` (placed, unspent plans outside an area) and `tests/test_route_rig.gd` (placed, unspent, not in the world, fixed-body plans) and `tests/test_event_manager_units.gd` (a row's placed, unspent plans inside a rect, read back after a cordon takes plans away) asked the same set and ask `placed_and_unspent()` now. Other loops under `tests/` are test helpers with their own questions and are not converted.
- `tests/test_pursuer_on_foot.gd` is also in the fence of the live `SpawnSiting.least_distance()` removal; one call-site line changed there.

## Behaviour

Unchanged: the same plans are asked in the same order; the director, event-manager, sent-down-her-line, resistance and park-cordon suites pass.
