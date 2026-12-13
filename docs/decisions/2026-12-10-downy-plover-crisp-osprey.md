# downy-plover — The rest gaps: fourteen breakages held, four argued · 2026-12-13

The test audit's overlap step for the areas outside the crowd, the city and the events (player, hints, ui, telemetry, autoloads, run, day, world, resistance, interior, finale, the full runs) applied 162 mutations and found 18 that no test in the whole suite caught. No `src/` change.

**Built** (each mutation applied to `src/`, the suite of the module run, `git checkout -- src` after):
- `tests/test_stroller.gd`: her camera settles on a look-ahead down the screen of `Stroller.OBLIQUE_Y` times the one across it. A-lead-oblique: 1 failure.
- `tests/test_hud_lines.gd`: a teaching line is whole until its last second, half faded half a second from its end, gone at its end. A-teach-alpha: 2 failures.
- `tests/test_hud.gd`: the clock is white with most of the day left, red with it nearly out, never red on a day of no length. A-clock-urgent: 1 failure.
- `tests/test_walk_field.gd`: on a map of streets, a target with no reach is reached (distance 0) from the tiles a tile either side of it and a step from the tile two away. B-walkfield-reach: 2 failures.
- `tests/test_frame_record.gd`: a scenery update counts once and charges only the time beyond its budget. B-record-over-budget: 1 failure.
- `tests/test_telemetry_picture_writer.gd`: a writer that has finished takes more pictures and a second finish returns. A `Logger` attached to the engine (`OS.add_logger()`) records the errors of the second `finish()`, so B-picture-finish fails a named check ("Invalid Task ID") and not only the run.
- `tests/test_building_plan.gd` (new; `BuildingPlan` had no suite; a stand-in for `InteriorMapPlan` answers the five questions the plan asks): the mouse on the basement walk, past its entry and short of its middle (C-mouse-half: 1 failure) and each vent but the last blowing its first before its period is out (C-steam-stagger: 2 failures).
- `tests/test_save_wiring.gd`: a won day's end leaves the run on disk as a run between days (C-main-save-on-end: 1 failure).
- `tests/test_frame_record_wiring.gd`: the end-of-frame marker stands at `PRIORITY_LAST`, which the existing check (no other node reaches it) did not say (D-frame-recorder-end-not-last: 1 failure).
- `tests/test_resistance_traps.gd`: within reach of two look-alikes the contact rides the nearer, not the one the day lists last (E-traps-nearest: 1 failure).
- A cost row in `tests/suite_costs.txt` for `test_building_plan`.

**Argued, no test.**
- **B-morning-at** (the morning colour reached at 0.5 of the fade, not 0.25): the number is a setting of a colour's timing, judged by eye (**writing-tests**: colour is checked by eye, and a test of the number restates it). The fade's guarantees are held by `test_morning_fade_clock`.
- **A-shake-ease** (the shake dies away squared, not linearly): the curve is feel, a setting of the kind `MOST_PX` and `SECONDS` are; `test_view_shake` holds that it is bounded, dies away and ends still, and a test of the curve would restate `left * left`.
- **C-park-close-seconds** (the cordon's last gap closes after 12 s, not 1 s): the 12 s is a floor on pace, not the fairness contract. The contract, the walk to the gap plus `PARK_CLOSING_WARNING`, is solved for in `_time_the_close()` and held by `test_park_cordon_seeds_a/b/c`, which pass under the mutation because the deadline is the later of the two. The floor itself, and the "no officer in view, plain clock" branch, go unheld: no test fails when it drops to 1 s. That is acceptable because the floor only slows a close the contract already allows and moves nothing a player can lose by.
- **D-seed-zero-accepted** (`?seed=0` accepted): an equivalent mutant in everything a caller reads. `int("0") > 0` and `>= 0` both leave the result 0, "not given"; only the `push_warning` of the refusal differs, which no check can see. The existing test holds the refusal's result.

**Built on hand-made mocks, after the first review** (`FakeWalkEvents` gained a hand-in reach and unit draw, `FakeEventManager` a hand-in walk and ground draw, `FakeUnitDraw` answers one drawn-round distance):
- `tests/test_resistance_sealed_ground.gd` (new): a mark is not placed on ground the day's bodies seal from home (the walk's plans are a barricade on the first mark's tile; the director reads `DayReach.of()` over them). D-director-pick-ignores-home: 2 failures. A mark she has not seen is not moved to a place the ground drawn on the way seals off (a hand reach, an undrawn unit nearby, and a draw whose first ask shuts the new place). E-relocate-unchecked: 1 failure.
- `tests/test_park_cordon.gd`: with a siting that bars the ground beside the park, a taper whose edge row is all he can walk still ends his round off the park, so the cordon closes. D-cordon-outside-search-short: 1 failure.

**Judgement removals** of the report (spawn_siting's margin test, day_director's cause-name test, kept_walk_field's re-sweep test, summary_model's day-number test) are not made: they go to the player on the board.
