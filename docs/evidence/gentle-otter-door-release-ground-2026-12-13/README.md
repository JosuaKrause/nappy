# How loud the ground a door lets her out onto gets, over six generated cities (gentle-otter, 2026-12-13)

**Claim.** Walking out of every door body's release points (both sides, five lanes across) from the toll
`Tuning.CHAT_EXCITEMENT`, on the worst ground in the city, over every day the region wall stands on six
generated cities, the meter peaks at 37.9 at most with the door's clear gap (`Tuning.CHECKPOINT_EVENT_GAP`) and at
176.7 at most without it; 76 of the 15330 unguarded walks reach `Tuning.METER_MAX` (100), none of the guarded
ones. It is the measurement the sweep `_test_the_ground_she_is_let_out_onto_is_survivable` of
`tests/test_checkpoints.gd` stood in for (the guarded peak under `METER_MAX`, and at least one unguarded walk
over it, on two cities); the suites now hold the exact rules, that nothing the day places reaches into a door's gap
(`tests/test_regions.gd`) and the run that ended day 7 five times with its distances (`tests/test_checkpoints.gd`).

**Limits.** A measurement of these six cities at this revision, not a guarantee for any other city. The figures
go stale when the probe's header lists a change (the gap, the toll, the meter's maximum, the walking decay, a
row's intensity or field, the region planner's doors, the clearance rule or the generator); run it again then and
file a new folder. Which unguarded walks reach the maximum is the draw's: one city reads 0 of 2290.

**Where.** Source revision: the probe added by pull request 2168 (`refs/pull/2168/head`), run on a checkout whose
base is e8386f06cbc398b86b2ec23219641710d3c70283 with that pull request's uncommitted changes.

**How.** `tools/test.sh probes/gentle_otter_door_release_ground.gd`, headless, one Godot, no flags. The cities are
the probe's `SEEDS` from `BASE_SEED` 771105 in steps of 251, the first two being the cities the suite's sweep used.

**What was kept.** `probe-output.txt` holds the probe's `GENTLE_OTTER` lines only (a line per city and the pooled
line); the run's boot output is left out as unrelated. Footprint: 2 files, one under 5 KB.
