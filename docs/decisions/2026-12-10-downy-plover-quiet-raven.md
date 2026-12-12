# downy-plover — The crowd duplicates: three checks removed from crowd_rig.gd · 2026-12-12

The audit's overlap step for `src/crowd/` marked two duplications as judgement removals; the player answered the board question downy-plover-crowd-duplicates with a yes. `tests/test_tuning_fairness.gd` is where the crowd-traffic skill puts the traffic contract's numbers, so the copies in `tests/crowd_rig.gd` (run by `test_crowd_streets` and `test_crowd_traffic`) went. No `src/` change.

**Removed from `tests/crowd_rig.gd`.**
- The side green against the walk across, the first check of `_test_a_signal_gives_her_time_to_cross`. `test_tuning_fairness` states it in `_test_the_side_streets_green_clears_the_carriageway`. The test keeps the amber clearing the box and the green wave, which nothing else states.
- The horn against the carriageway and the horn's watch, two of the three checks of `_test_the_traffic_contract_is_fair`, which is renamed `_test_the_slowest_cars_horn_outruns_its_own_length` for the one check it keeps. `test_tuning_fairness` states them in `_test_the_horn_is_long_enough_to_cross_the_carriageway` and `_test_the_crowd_watches_far_enough_to_sound_the_horn`. The test keeps its middle check, that the slowest car's horn reaches further than the car's own length, which `test_tuning_fairness` does not state.

**Fail without, pass with** (each mutation of the audit applied to `src/`, `test_tuning_fairness` and `test_crowd_streets` run together, `git checkout` after; 41 checks and 0 failures without a mutation):
- the horn warning 0.8 s of travel instead of 1.6 s: 1 failure, `test_tuning_fairness` (the horn against the carriageway).
- the side green cut to 1 s: 1 failure, `test_tuning_fairness`.
- amber cut to 0.5 s: 1 failure, `test_crowd_streets`, the kept amber check. `test_tuning_fairness` never failed on it; the audit has this mutation as the only failure of that test.
- the green wave reversed: 1 failure, `test_crowd_streets`, the kept wave check; the same.

Two of the audit's three named mutations are therefore held by the kept part of the rig's test and not by `test_tuning_fairness`, which does not state the amber or the wave.
