# downy-plover — The rest gaps: eleven breakages held, four argued, three left open · 2026-12-13

The test audit's overlap step for the areas outside the crowd, the city and the events (player, hints, ui, telemetry, autoloads, run, day, world, resistance, interior, finale, the full runs) applied 162 mutations and found 18 that no test in the whole suite caught. No `src/` change.

**Built** (each mutation applied to `src/`, the suite of the module run, `git checkout -- src` after):
- `tests/test_stroller.gd`: her camera settles on a look-ahead down the screen of `Stroller.OBLIQUE_Y` times the one across it. A-lead-oblique: 1 failure.
- `tests/test_hud_lines.gd`: a teaching line is whole until its last second, half faded half a second from its end, gone at its end. A-teach-alpha: 2 failures.
- `tests/test_hud.gd`: the clock reads white above a minute left, red under it, never red on a day of no length. A-clock-urgent: 2 failures.
- `tests/test_walk_field.gd`: on a map of streets, a target with no reach is reached (distance 0) from the tiles a tile either side of it and a step from the tile two away. B-walkfield-reach: 2 failures.
- `tests/test_frame_record.gd`: a scenery update counts once and charges only the time beyond its budget. B-record-over-budget: 1 failure.
- `tests/test_telemetry_picture_writer.gd`: a writer that has finished takes more pictures and a second finish returns. B-picture-finish: no check fails, but the engine reports `Invalid Task ID` three times, which `tools/test.sh` counts as a failed run; the mutation is a defect the suite now reaches, not a harmless one.
- `tests/test_building_plan.gd` (new; `BuildingPlan` had no suite; a stand-in for `InteriorMapPlan` answers the five questions the plan asks): the mouse on the fourth tile of a nine-tile basement walk (C-mouse-half: 1 failure) and each vent but the last blowing its first before its period is out (C-steam-stagger: 2 failures).
- `tests/test_save_wiring.gd`: a won day's end leaves the run on disk as a run between days (C-main-save-on-end: 1 failure).
- `tests/test_frame_record_wiring.gd`: the end-of-frame marker stands at `PRIORITY_LAST`, which the existing check (no other node reaches it) did not say (D-frame-recorder-end-not-last: 1 failure).
- `tests/test_resistance_traps.gd`: within reach of two look-alikes the contact rides the nearer, not the one the day lists last (E-traps-nearest: 1 failure).
- A cost row in `tests/suite_costs.txt` for `test_building_plan`.

**Argued, no test.**
- **B-morning-at** (the morning colour reached at 0.5 of the fade, not 0.25): the number is a setting of a colour's timing, judged by eye (**writing-tests**: colour is checked by eye, and a test of the number restates it). The fade's guarantees are held by `test_morning_fade_clock`.
- **A-shake-ease** (the shake dies away squared, not linearly): the curve is feel, a setting of the kind `MOST_PX` and `SECONDS` are; `test_view_shake` holds that it is bounded, dies away and ends still, and a test of the curve would restate `left * left`.
- **C-park-close-seconds** (the cordon's last gap closes after 12 s, not 1 s): the 12 s is a floor on pace, not the fairness contract. The contract, the walk to the gap plus `PARK_CLOSING_WARNING`, is solved for in `_time_the_close()` and held by `test_park_cordon_seeds_a/b/c`, which pass under the mutation because the deadline is the later of the two.
- **D-seed-zero-accepted** (`?seed=0` accepted): an equivalent mutant in everything a caller reads. `int("0") > 0` and `>= 0` both leave the result 0, "not given"; only the `push_warning` of the refusal differs, which no check can see. The existing test holds the refusal's result.

**Left open, no test written here.** D-director-pick-ignores-home and E-relocate-unchecked (`resistance_director.gd`) and D-cordon-outside-search-short (`park_cordon.gd`) are behaviours worth holding: a mark never stands on ground sealed from home, a relocation is refused where no way is confirmed, an officer's round ends off the park. Each needs a day's real obstruction (`DayReach`, `WayConfirmation`, a unit draw) or a park whose rim has no open ground within a tile, which the least rig (`FakeEventManager`) and the cached maps do not give; the suites that hold the neighbouring cases stand on real cities pinned by seed (`test_resistance_reach_*`, `test_park_cordon_seeds_*`), which gentle-otter rewrites onto mocked cities. They are left for that rewrite rather than built on a seed here.

**Judgement removals** of the report (spawn_siting's margin test, day_director's cause-name test, kept_walk_field's re-sweep test, summary_model's day-number test) are not made: they go to the player on the board.
