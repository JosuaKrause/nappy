# Round 1, the Opus planner

Both critiques read whole. They crossed: Opus took Fable's rule (C), Fable took Opus's structure. What is
left is detail, settled below.

## Confirmed

1. **The net is C**: the source's gain above its present rate (`expected_gross_at()`, unchanged in name and
   bits), less its share of the decay the bar would take over the horizon, stepped from what the bar
   holds, shared over all the sources are projected to land: `net_landed(G_i, L, T)`. B (the whole
   landing) is withdrawn. Fable's point 2.1 is right: my probe's "marginal" column was not C, so my
   evidence against a gain-based net does not weigh. Under C amber means **"this thing will net her 40 over
   the next five seconds beyond what it lands now"**, not "its rim will be full red" (Fable 2.2, conceded).
2. **No amber on a still thing beside a still mother**: M93's rule and
   `_test_a_stationary_thing_she_stands_in_is_unmarked` stand untouched. **B does not go to the board**:
   the player asked for nothing that needs it, PLAYTEST-115 7 is served by C for every thing ahead, and the
   record names B as rejected with Fable's walked figure (B differs from C on 0.8 s in 22 walks, and warns of
   nothing). If the player ever asks for a caret on a thing she stands in, that is how it comes back.
3. **`Baby` owns the rule once**: `static decay_taken(bar, incoming_points, decay_points)`, called by
   `_update_excitement()` for `_record_decay()` (bit for bit) and by `decay_taken_over(series, step)`,
   which steps a copy of the bar from `excitement_level()` at `decay_rate()` held, clamped as the frame
   clamps it. No `ProjectedBar`.
4. **Her own running and alley income are added at their present rate inside `decay_taken_over()`**
   (Fable 1.2): the baby knows them, so it is no new reader. **The decay taken is shared over the sources'
   landing only**, as the halo shares its window over the sources only, so the forward half matches the
   backward half.
5. **The series**: every candidate's whole projected rate per sample, times her sensitivity: sampled where
   the projection samples; the present rate held where it does not sample but still lands (both bodies
   still, or not projecting because finished or leaving, the premise "it keeps doing what it does", which
   is also what the as-built gain of 0 assumes); zero where out of reach, outranked, or never inside its
   silent distance. Cached under the projection's existing key, beside the integral. **Handoff, my pick**:
   the source keeps its series and the halo reads it (`projected_series()`) and adds it into the one series
   it owns. A packed array written into as a parameter relies on how Godot passes packed arrays, which the
   **godot** skill does not settle; reading the series back does not depend on that.
6. **"Never below the as-built net, so no caret is lost"** goes into the joint plan as a stated property:
   the gain is the same, the decay taken is at most the nominal 30, and the total it is shared over is at
   least the gains. It is tested in `tests/test_excitement_source.gd` (a source told a horizon never nets
   below the same source told the nominal decay and the gains' total).
7. **The promise test is `tests/test_event_carets.gd`'s `_test_the_caret_matches_the_halo_after_the_horizon`**
   (Fable 2.5, conceded). It is rewritten against a bar stepped as the baby steps it, with Fable's two passes:
   an empty bar with the field met late in the horizon, which fails on today's code, and a bar at 50. Fable's
   loaded-trickle case is added beside it.
8. **Provenance** (Fable 2.4, conceded): the gain above the present is M93's construction, kept by M174.
   PLAYTEST-37 5's "turned forward" sentence is the file's reading prose, not the player's words. The
   joint plan cites PLAYTEST-115 7 alone for the change.
9. **The file list is mine plus `tools/test_only_members.txt`**, minus the rename: `expected_gross_at()`
   keeps its name, so `test_event_phase.gd`, `test_wall_shield.gd` and the three probes move only where
   they call `set_expected_total_gross()`, which becomes `set_expected_horizon(landing, decay_taken)`.
10. **`Baby.last_frame_incoming()`'s doc** says "before sensitivity", but the code records the value after
    it. The plan no longer reads it, but `baby.gd` is edited anyway, so the build corrects the doc in
    passing. It is one line, and the record names it.
11. **The entry's sentence on the second gap is corrected** in the record and the follow-up entry. It says a
    thing already on her gets no caret because its gain above the present is 0. Fable measured otherwise:
    at the full-red ticks the thing has mostly finished landing (the top B on any of the 470 ticks is 5.6).
    The rim reports the five seconds behind her and the caret the five ahead, and both are true. What is
    missing is the caret before the thing arrives.

## The fallback "close the entry with the measurement"

**Not offered in the joint plan.** Both planners pick the change. The empty-bar promise test fails on
today's code: from a calm bar the caret is about 10 points under what the dog walker lands, against
PLAYTEST-115 7. The build is small. The record lists closing the entry as the plainer alternative
considered and rejected, with the measurement that weighed it: no caret gained or lost in 22 plus 24 walks,
and no improvement in mean agreement on busy days.

## The separate entry (filed apart; this build goes first and blocks nothing)

**What it holds, in two lines:**

- The caret before arrival under-reads things that converge on her or stay with her (the pigeon flock, the
  man shouting, the charging dog, the police patrol, the loose dog). She is projected in a straight line and
  the thing on its present course, while in play it follows her or turns. 5 of 8 full-red rims had no caret
  before them.
- Its design is a per-row course model (`EventInstance.caret_velocity()`, the flock's birds, a pursuer's
  steering) measured in a rig where a thing follows her. The car accident's ambers followed by a rim of 0.0
  are not counted as errors, since the rig's route never enters a sealed street; whether they read as a
  warning or as noise is a question for a walk.

## Still disagreed

(empty)
