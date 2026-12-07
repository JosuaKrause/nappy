# Round 2, the Opus planner: plan.md read whole, checked against 7ecc59dab

**Not signed yet.** Two amendments below (A and B) change plan.md's sections 4, 5 and 6. Both are
factual, neither touches the rule, and I sign as soon as they are in. Everything else is confirmed.

## Section 10's five points

1. **The series is before her sensitivity, and the halo scales the sum once.** Confirmed.
   `expected_gross_at()` multiplies by `_player_sensitivity` only at its end
   (`maxf(gross * _player_sensitivity, 0.0)`). The cached `_expected_landed_cache` and
   `contribution_at()` are both before sensitivity, so a series cached under the same key has to be
   too.
2. **`PackedFloat64Array`.** Confirmed. GDScript's `float` is 64-bit; a 32-bit series would make
   `total_landing` disagree with the integrals for no saving.
3. **An empty series means nothing lands.** Confirmed, and the path table's order matches the code.
   The reach check comes before the still-or-not-projecting check, so a thing beyond reach answers an
   empty series and never a held one.
4. **`_decay_taken()` is private, and the equality test goes through `decay_taken_over()` and
   `decay_in_window()`.** Confirmed. `tools/check_test_only_members.py` puts a public member read only
   by its own file and its tests in the "own file only" group, so a public one would have to carry the
   underscore anyway. The `==` holds on the test as written: a fresh baby, walking, outside an alley,
   sensitivity 1, step equal to the frame's delta. The frame records
   `minf(decay * delta, bar + incoming * delta)`, where `incoming` is the source's sum plus
   `0.0 * 14.0` from running, times `1.0`. Adding 0.0 and multiplying by 1.0 are exact, so with own
   noise 0 the stepping's `(income[0] + own) * step` is the same bits.
5. **The day-8 seed-4431 stretch is explained, and the plan's account of it is wrong.** See
   amendment B.

## Named things checked at 7ecc59dab

These hold as the plan says:

- `m159_prediction_audit.py` anchors on `func expected_gross_at(player_position: Vector2) -> float:`.
- `_test_a_stationary_thing_she_stands_in_is_unmarked`, `_test_the_caret_matches_the_halo_after_the_horizon`
  and `_test_two_sources_share_the_decay_the_way_the_halo_does` (test_event_carets) exist.
- `_test_an_outranked_source_projects_nothing` (test_excitement_source) exists.
- The two bouncy-walrus cases in test_meters exist.
- `_last_incoming` is reset at baby.gd:228 and assigned after `incoming *= sensitivity` at :314;
  `last_frame_incoming()`'s doc is wrong as section 3 says.
- `EXCITEMENT_FROM_ALLEY` is 3.0.
- The halo sums `expected_gross_at(here)` at excitement_halo.gd:256 and tells
  `set_expected_total_gross()` at :267.
- test_prediction_reuse reads `ExcitementSource._sample_count(horizon)` (:602), overrides the setter
  (:38) and calls it (:751, :798).
- misty_raven_cues_cost.gd and excitement_fingerprint.gd call only `expected_gross_at()`.
- test_event_phase.gd and test_wall_shield.gd call only `expected_gross_at()`.

## Amendment A: the parity suite's reference sources need a series (sections 4 and 5)

**Wrong in the plan:** "`tests/fixtures/prediction_reference.gd` ... expected not to move", and the
parity suite moving only at its setter, its two calls and `_sample_count()`.

**The code:** `tests/test_prediction_reuse.gd` defines `ReferenceEvent` and `ReferenceCrowd`. Their
sources override `expected_gross_at()` whole (:119, :132) to answer `Reference.event_gross()` /
`Reference.crowd_gross()`, never through the base path, so under the plan they leave no series. The
suite then runs real `ExcitementHalo`s over a counted source and a reference source side by side
(:826 to :888) and checks `caret_strength()` parity between them (:876). With the new pass, the
reference halo would sum an empty series and tell `total_landing` 0. `net_landed()` answers 0 for a
total of 0, the reference caret reads 0, and the parity fails where today it passes. The told-net
parity at :790 to :805 survives, since the test tells both sides the same numbers.

**The text to put in plan.md:**

- §4 Tests: `tests/fixtures/prediction_reference.gd` **moves**. It gains the reference series beside
  each reference gross (`event_series()` and `crowd_series()`: the same samples, before her
  sensitivity, empty or held by the path table of §3).
- §4 Tests: `tests/test_prediction_reuse.gd`'s `ReferenceEvent` and `ReferenceCrowd` sources override
  `projected_series()` to answer them.
- §4 Tests: `tests/halo_rig.gd` **moves**. Its `DecayedBaby` (`extends Baby`), which `tests/test_halo.gd`
  and the parity suite already use, gains the override of `decay_taken_over()` that §5's halo test
  needs (a fixed answer, keeping a copy of the series it was handed). The plan describes that stand-in
  but does not name the file that holds it.
- §5 `test_prediction_reuse.gd` adds: the reference series equals the cached source's
  `projected_series()` bit for bit on every case where the gross parity is checked. The halo-driven
  caret parity (:876) passes unedited in what it asserts.

## Amendment B: the stretch is the baby crying, not a charge (sections 1, 6, 7 and 10)

**The code:** `Baby._feel_the_frame()` (baby.gd:255) returns at once while
`_state == GameEnums.BabyState.CRYING`. `_update_excitement()` then never runs, so
`last_frame_incoming()` keeps the last value it had and `_clock` stops, which holds the decay window
too.

**The probe's own lines show it** (`probe-fable/day8-raw.txt`, `ZT|8|4431|...`):

- At 84.0 s the bar reaches 100.00 with the incoming 12.00 and the candidates' present sum 12.00.
- From then on the incoming column reads 12.00 on every tick, while the present sum goes 12.84, 14.09,
  0.00. The window column holds at 30.60 from 83.9 s to 180.0 s, which only a stopped `_clock` gives.

The flat 12 a second is a stale reading. Nothing charges her: the baby is crying and the rig walks on.

**The text to put in plan.md:**

- §6, "The one stretch": replace it with: "Day 8, seed 4431: from 84.0 s the baby is crying at the full
  bar. `Baby._feel_the_frame()` returns while she cries, so the bar, its decay window and
  `last_frame_incoming()` stop, and the rig walks on. The probe's ticks after the cry are not a game
  state the caret meets and are excluded from every figure."
- Drop the builder's trace task, and drop "if it is the game ... a finding". Keep one check instead:
  the build's probe run excludes the ticks after a cry, by the baby's state, on every walk.
- §1's table and §7's fork 2: use the figures without the stretch (day 8's caret seconds 24.3; the two
  car accidents' first amber ticks equal; fork 2's measured difference 0.1 s, not 0.7 s), and drop
  "the two ranges are one stretch ...".
- §10 point 5 and its sentence go.

Fork 2's pick does not move. As section 10 already says, it rests on the arithmetic pass 3 holds, not
on those seconds.

## Still disagreed

(empty: nothing about the rule, the structure or the forks. A and B are corrections of fact, and I sign
plan.md once they are in it)
