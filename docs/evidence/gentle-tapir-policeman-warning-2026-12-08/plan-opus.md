# The policeman's warning (gentle-tapir) — the Opus plan

**Pick: the amber caret over him, made able to see his stop.** Two changes, both needed, and nothing else:
(1) his projection carries his stop; (2) the caret reads the **peak of its running net** over its 5 s
instead of the net left at the horizon's end. No mark over her head, no doubled red caret, no longer hand,
no change to his catch. Nothing here overturns the player's words, so nothing goes to the board.

## Why: measured (prototype in a detached checkout; everything in `probe-opus/` beside this file)

The rig: `tests/probes/tall_otter_follow.gd`, the policeman's nine walks plus fifteen new ones (walking
away, running away, toward him, standing, running across, at 48/96/144 px). `summary.txt`,
`perfect-forward.txt`, `peak-summary.txt`, the raw `raw-*.txt`, and the patch `prototype.patch.txt`.

- **Projecting the stop alone changes nothing.** The amber line (`Tuning.EXPECTED_IMPACT_POINTS`) is 40, and
  the stop (`EventCatalogue.OFFICER_STOP_EXCITEMENT`) is 40 gross. The caret nets the whole 5 s, and after
  a spike early in the horizon the bar gives up to about 20 back before the horizon ends. With the stop
  projected three ways (the straight line between the two of them, her held still, pure pursuit), the top
  net before the stop is 0 to 33.8 in all nine walks: no caret.
- **Even a perfect projection could not do it.** Built from what actually landed in the run, the forward
  5 s net reaches 40 before the stop in only 3 of 9 (the top is 27 to 39.5 in the other six). The rim gets
  there because it reads the 5 s *behind* her and peaks 0.2 to 0.8 s after the stop. So the fault is the
  caret's window, not a course model, which the entry rules out anyway.
- **Peak of the running net + the stop projected, catch time by pure pursuit:** amber before the stop in
  **8 of 9**, lead **1.05 to 2.7 s** (first amber 0.05 to 1.05 s, mostly while his hand is up, so the
  caret is hollow then). The ninth (ahead 80, side 48) tops at 39.2 and its rim never reaches 40 (37.4):
  they agree. Toward him and standing: amber in 6 of 6, 1.0 to 1.85 s ahead. Running away or across:
  top 25.8, never amber, correct because he never stops her.
- **The peak changes no other row** on the straight-walk probe (179 walks: the man shouting, the loose
  dog, both charging dogs, the flock, the wreck). For each of them the first caret, the caret-before-rim
  counts and the amber-then-rim-under-30 counts are identical. A series that never falls has its peak at
  its end.

## The design

1. **`ExcitementSource.expected_impact_at()` answers the peak of the source's running net over the
   horizon**: at each sample, its own arrival above what lands now (the same gain the net counts today)
   less its share of that sample's decay, the share in proportion to its arrival at that sample, so the
   nets still sum to the bar's own rise and still floor to zero together. `set_expected_horizon()` takes
   the per-sample totals (the summed arriving series and the decay taken at each sample) instead of two
   scalars. `Baby.decay_taken_over()` hands its stepped series. `ExcitementHalo` passes them as it passes
   the sums now. With nothing told, it uses the nominal decay per sample, as now. `net_landed()` and every
   rim are untouched.
2. **`EventExcitement` projects the stop of a man whose catch is a stop** (`PursuitSpec.stop_excitement() > 0`:
   the policeman or guardsman a patrol car lets out).
   - **Catch time**: the hand's time left, then pure pursuit at `chase_speed()` against her present
     velocity, `(r0 − reach)(s + u·cosθ)/(s² − u²)`. Here r0 is the distance to where she will be when
     his hand comes down, reach is `lethal_reach()` (what `EventOfficer` stops her within), and θ is the
     angle between her heading and the line from him to her.
   - **No stop is projected** when she is as fast as him or faster (u ≥ s), past the horizon, while she
     is held at a door (`WhereSheIs.is_held_at_a_door()`), or once he has stopped her, waits or leaves.
   - **From the catch on**, his samples are the stop's landing, priced at her projected place from the
     point where he catches her, with him standing. Before the catch they keep today's straight-line field.
   - **The wall test** is the same at the catch as at every sample.
   - **The stop's rate** (twice its mean, falling to nothing over `Tuning.OFFICER_STOP_SECONDS`) becomes
     one function on `EventInstance` that both `current_intensity()` and the projection read: no
     second copy.
   - **The projection key** gains the hand's time left.
3. **From the stop on he carries no caret** (projection empty once `has_stopped_her()`): the rim tells
   the stop, and a caret raised after the hit says nothing.

## Forks that do not block (my picks)

- **Catch time: pure pursuit (picked)** or her held still, the doubled red caret's geometry. Held still
  reads 8 of 9 too, with longer leads (1.0 to 3.7 s), but it raises a false caret by a hair while she runs
  away from him (top 40.0 on one tick, then 39.3). The closed form is his catch time only, and the field
  before the catch stays the straight line, so it is not a course model of his path. The record's own
  reopen line for a course model (an error over 10 points mean) is met by his row anyway (56.9). If the
  entry's "no course model" is read strictly, the fallback is held still plus "never while u ≥ s".
- **Peak for every source (picked)** or only for a source whose series carries a stop. One arithmetic,
  never a second table, and no change on the straight-walk probe. The gate is the tutorial rig (below).
  If the tutorial rig shows a new amber caret followed by a rim under 30, the build falls back to
  stop-only and says so.
- **No caret from the stop on (picked)** or projecting what is left of the stop.

## Rejected

- **The mark over her head.** Only a thing that ends the day and a closing car raise it (cues). That rule
  rests on PLAYTEST-05 3, the mark that does nothing is ignored, so giving it to a stop would overturn it,
  and that would go to the board. Not picked.
- **The doubled red caret.** The entry rules it out: it is for a catch that ends the day.
- **A longer hand.** `Tuning.WARNING_ALONE_MAX` is the cap on a warning up alone, so this is a balance
  change, and it still puts no caret before the rim.
- **A change to his catch** (smaller, or spread over longer). That is the cost inbox #669 in coral-lark
  set, and it changes how much he costs her, not how he is warned.

## Files

- `src/world/excitement_source.gd`, `src/ui/excitement_halo.gd`, `src/player/baby.gd` (the
  **balance** skill governs it; no number moves), `src/events/simulation/event_excitement.gd`,
  `src/events/simulation/event_instance.gd`. Check whether `src/crowd/crowd_excitement.gd` overrides any
  of it.
- Docs:
  - the **cues** skill's amber-caret sentence, and `references/halo-and-projection.md`;
  - the events skill's `references/pursuits.md` and `plan-and-excitement.md` (the stop is projected);
  - `docs/EVENTS.md` where it states the caret;
  - a record `docs/decisions/<date>-gentle-tapir.md` that points lilac-hare (the decay stepped through
    the horizon) and tall-otter at it.
- `docs/todo/2026-12-07-gentle-tapir/` closes. The planners' proposal of the peak (my reading of
  PLAYTEST-115 7: the halo at its height matches the caret) goes under the cues skill's "Proposed, not
  asked for".

## Tests (suites by the module each is named for)

- `tests/test_excitement_source.gd`: a fake source whose series lands a spike early in the horizon has
  its caret at the running peak, over the line where the end-of-horizon net is under it. Two sources
  sharing a sample's decay sum to the bar's rise.
- `tests/test_event_carets.gd`: a stopping man with her walking at her pace beside him shows the amber
  caret, hollow through his hand, before he stops her. With her running away at `Tuning.RUN_SPEED`, none.
  Once he has stopped her, none.
- `tests/test_halo.gd`: the halo hands the per-sample horizon.
- Each is built from the real state first, then mocked (**writing-tests**).
- The probe `tests/probes/tall_otter_follow.gd`: hands the series to `set_expected_horizon()` the way the
  halo does, keeps its `ZFCHECK` line, and gains the fifteen extra officer walks.

## Numbers to measure before and after (the before figures are in `probe-opus/`)

1. The straight-walk probe, the officer's 24 walks (`node follow.js <raw> --walks officer` and the
   build's officer table). Before: amber first in 0 of 9. After: about 8 of 9, leads 1 to 2.7 s.
   Running walks: 0 amber. Amber ticks at or after the stop: 0.
2. The straight-walk probe, all rows, with and without `ZZ_PATROL=1`. Per row: the first caret,
   caret-before-rim-40, amber-then-top-rim-under-30. Expected identical.
3. The tutorial rig, 22 walks on days 1, 5, 8 and 11, finished events retired. Before (tall-otter): 5
   things reach full red, 2 with no amber first; 25 things go amber. After: no new amber followed by a
   rim under 30 (the gate for the peak-everywhere pick), and the caret's net on every landing tick listed.
4. Cost: `tests/probes/misty_raven_cues_cost.gd` before and after (the peak adds a per-sample loop
   per source). `tests/probes/excitement_fingerprint.gd` unchanged.
