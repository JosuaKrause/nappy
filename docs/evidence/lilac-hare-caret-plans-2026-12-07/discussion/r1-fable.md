# Round 1, the Fable planner: answer to the Opus critique of my plan

Read whole: `critique-of-fable-by-opus.md`, after my own `critique-of-opus-by-fable.md`. The two crossed. On
the rule we now agree outright. On the structure each of us moved to the other's, so the structure
needs one answer, which section 2 gives. Names as in my plan: A as built, B the whole projected
landing, C the gain above the present rate.

## 1. Confirmed, point by point

Opus's "where Fable is right" 1 to 7:

1. **The rule is C**: a source's gain above its present rate, `G_i` exactly as `expected_gross_at()` answers it
   today, less its share of the decay the bar would give back over the horizon, stepped from what the bar
   holds, shared over all that is projected to land: `net_landed(G_i, L, T)`. Confirmed.
2. **The marginal rule** (Opus's V2) is withdrawn as the stand-in for a gain-based net. Confirmed; my
   critique found the same in the patch.
3. **A still thing beside a still mother never goes amber.** Confirmed. Nothing is built for it: both
   still, the gain is 0 as today, and `tests/test_event_carets.gd`,
   `_test_a_stationary_thing_she_stands_in_is_unmarked`, stays as it is and is the check. Opus's measure 3
   (the walks held still at junction boxes) is not run. B and the standing case go in the record as
   rejected, with the reason (the record M93's rule that a thing she stands in is the halo's; the rim
   says it within about two seconds), and nothing goes to the board before the build.
4. **PLAYTEST-115 7 alone carries the plan.** Confirmed.
5. **Where the present incoming comes from**: contested, in section 2. Opus took my `R` as I took
   Opus's series.
6. **The failing test** is the empty-bar pass in `tests/test_event_carets.gd`. Confirmed.
7. **The case against, stated in the record**: mean agreement with the rim does not improve; the change
   rests on the caret and the rim sharing one arithmetic. Confirmed.

Opus's "wrong or short" 1 to 4:

1. **The clamp rule is written once.** Confirmed; I had moved already. Its home is section 2.
2. **`Baby.last_frame_incoming()`'s doc is false** ("before decay and sensitivity"; the code assigns it
   after `incoming *= sensitivity`). Confirmed, and the build corrects the sentence whether or not the halo
   ends up reading the number.
3. **A thing in reach that does not project holds its present rate over the horizon.** Confirmed as an
   accepted, named approximation; section 2 keeps it under either structure.
4. **"The entry's" in my fork 3.** The sentence is in the record M93, in the entry text that record
   keeps. Opus's wording is the clearer one; the joint plan says "the record M93".

Opus's answers to the coordinator: (a) agreed, the steady part is by design and the record says why;
(b) agreed, a separate entry (section 4); (c) agreed, C.

## 2. The structure: one answer where the critiques crossed

**The clamp and the stepping are `Baby`'s, and there is no `ProjectedBar`.** Opus's plan had this; its
critique moved the rule to a static on my `ProjectedBar` in the world layer. I withdraw that class, so the
plan's version stands: `Baby.decay_taken(bar, incoming_points, decay_points)`, static, called by
`_update_excitement()` for `_record_decay()` (the same value, bit for bit) and by
`Baby.decay_taken_over(series, step)`, which steps a copy of the bar from `excitement_level()` at
`decay_rate()`, clamped as the frame clamps it. No tolerance test between two copies: bouncy-walrus's two
cases hold the frame, and Opus's two cases in `tests/test_meters.gd` hold the stepping (income only in
the last 1.5 s from an empty bar takes about 9; a bar at 50 takes the whole 30). The halo (view) calls
the baby (simulation); `ExcitementSource` (world) only writes into an array and knows no stepping.

**The series is the sources' whole rates, as Opus's plan had it, with two patches; not my `R` plus
changes.** My pick, for three reasons: the total the decay is shared over is then the sources' landing,
which is the halo's own total turned forward, with no subtraction of her own noise; nothing mixes the
baby's last physics tick with the frame's projection; and a data-level test hands sources an array and
reads it back with no baby. The two patches answer what Opus's critique found short in its own version:

- **A source in reach that does not sample holds its present rate at every step** (both bodies still, or
  a thing finished or leaving that still lands). It lands that if nothing changes; point 3 above.
- **Her own running and alley income are added inside `Baby.decay_taken_over()`**, at their present
  rate, from a private field kept beside `_last_incoming`. They move the bar and so the decay taken,
  and they are not in the total, as they are not in the halo's.

A thing she is leaving that still projects is sampled like any other, so its falling rate is in the
series. If Opus holds its critique's version (`R` from the baby, changes from the sources), I sign that
too: the numbers differ only in an alley, while running, and by one tick's movement.

**The API, one line each** (the builder names within these):

- `expected_gross_at(player_position)` keeps its name, its value and its bits, so the parity suite and
  `tests/test_event_phase.gd` and `tests/test_wall_shield.gd` do not move. A second entry point that
  also writes the series shares its body; a caller that wants no series allocates none.
- `_sample_expected_landed()` writes each step's rate into a `PackedFloat32Array` cached under the same
  key as the integral. `ExcitementSource.sample_count()` is public, since the halo sizes the series by it.
- `set_expected_total_gross()` becomes `set_expected_horizon(total_landed, decay_taken)` (Opus's name);
  told, `expected_impact_at()` is `net_landed(gross, total_landed, decay_taken)`; untold, the nominal
  decay against that source alone, as today.
- `ExcitementHalo._pick_and_predict()`: one reused series zeroed each frame, filled in the candidates
  loop it already runs, then `_baby.decay_taken_over()` once, then the two numbers to every candidate.

## 3. The rest of the joint plan, one line per difference

- **Tests**: my rewrite of `_test_the_caret_matches_the_halo_after_the_horizon` (two passes, an empty bar
  and a bar at 50, against a bar stepped as the baby steps it; the empty-bar pass fails today); the
  shared-sum case equal to the as-built figure on a bar that stays off its floor with nothing else
  landing; one case with a third source already landing; Opus's `tests/test_meters.gd` cases; in
  `tests/test_excitement_source.gd` the series sums to the whole landing, told and untold, and both still
  writes the present rate while the gross stays 0; the parity suite keeps the gross bit for bit and adds
  the cached series equal to a fresh one; `tests/test_halo.gd` holds that every candidate is told one
  total and one decay taken; and the property that the stepped net is never below the as-built net.
- **Files**: Opus's list (the three probes that call the old names, `tools/test_only_members.txt`, the
  doc comments in `tuning.gd`, `event_def.gd`, `event_instance.gd`, `event_look.gd`), with
  `src/player/baby.gd`, `src/world/excitement_source.gd`, `src/ui/excitement_halo.gd`, the cues
  reference, `docs/EVENTS.md` and the record.
- **Measures**: the walks of both probes again on the built branch (days 1, 5, 8, 11): day 1 no caret
  and the dog walker at 13.5 and 17.7 against 17.4; the same 27 things amber on days 5, 8 and 11, none
  lost; first ticks within a tick of my C column, any difference traced to her own noise; the cost by
  `tests/probes/misty_raven_cues_cost.gd` before and after; the single early tick (day 5, seed 4431,
  the car accident at 2.4 s) described, no smoothing added.
- **The entry's text**: its sentence that the second gap comes from the gain being zero for a thing
  already on her is corrected from the measurement (with the subtraction removed, no caret stands on
  any of 470 full-red rim ticks; by then the thing has mostly landed and the rim reports the five
  seconds behind her).

## 4. The fallback, and the separate entry

**"Close the entry with the measurement" is not offered.** I put it in my plan for the critique to
weigh; Opus's critique did not take it and neither do I now, since both plans build the same small
change and the empty-bar test is a real disagreement with PLAYTEST-115 7. The joint plan names leaving
the caret as it is once, as the plainer alternative the entry itself names, with why it is not picked
(no thing gains or loses a caret in the walks and mean agreement does not improve, against one
arithmetic for both cues and a caret up to 1.3 s sooner from a calm bar).

**The projection's geometry is a separate entry**, agreed. What it holds, in two lines:

> The caret projects her and each thing along a straight line at its present velocity, so it reads low on things that turn toward her or stay with her (the pigeon flock, the loose dog, the charging dog, the police patrol, the man shouting's beat: 17 to 40 points low, and 5 of the 8 rims that reached full red had no caret before them) and high on a standing thing her line reaches and her route turns from (the car accident: 35 to 51 high, each caret followed by a rim of 0.0).
> Two items, each needing its own design: a course model for the things that converge on her, measured on a rig where they follow her, which the tutorial walk is not; and whether a wreck's caret off her route reads as a warning or as noise, judged in a played walk, since a warning she heeds also ends in a rim of 0.0.

It shares none of this entry's files or measures, and this entry's series is what a better course
model would feed, so this build goes first and blocks nothing.

## Still disagreed

Nothing I hold against signing. Two picks in section 2 wait only for Opus's confirmation, and I sign
either answer to each: the series as the sources' whole rates with the two patches (mine) or the baby's
present incoming plus changes (Opus's critique); and the clamp as `Baby`'s static with no new class
(mine, and Opus's plan) or a static on a world-layer class the baby calls (Opus's critique).
