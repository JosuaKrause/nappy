# The caret from a calm bar: the Fable planner's plan

For the queue entry lilac-hare, "the caret's projection from a calm bar under-reads what will land"
(`docs/todo/2026-12-07-lilac-hare/` on the branch of pull request #2056, bouncy-walrus, "a rim shows the noise
that landed"). Design only. Probe outputs and scripts: `probe-fable/` beside this file.

## 1. The decision

**Change the caret, by the entry's stepping, kept small.** The amber caret (the mark over a thing
that is projected to net her 40 points in the next five seconds) keeps its gross, its floor, its
threshold and its five seconds. One thing changes: the decay it nets against is **the decay the bar
would give back over those five seconds, stepped from what the bar holds now**, shared over
**everything projected to land**, where today it is the whole walking decay (30 points) shared over
the projected gains only. The halo's rim uses exactly that arithmetic backward since bouncy-walrus, so
the caret becomes the forward half of the same sentence with no exception.

**What the caret's net then means:** what the thing's rim will read in five seconds if she and it
keep going, less the part it already lands at its present rate. For a thing not yet on her that is
its whole rim five seconds on.

**Why change it though no caret was missing in the walks** (section 2): the calm bar is the caret's
normal state, not a corner. 30.4 of the 35.2 seconds an amber caret was up as built had the bar under
30. From such a bar the caret on a lone thing as built comes up only once 70 gross points are inside the
horizon; the stepped one comes up when 40 net will have landed by its end, which is the look-ahead the
cue claims. **The stepped net never exceeds the gross**, so nothing whose gross stays under 40 (a
walker, at most 21; the cat, about 30; day 1's dog walker, 29.1) can gain a caret.
Measured, that is the same 27 things, 14 of them sooner (0.1 to 0.5 s on eleven, 1.2 and 1.3 s on
two pigeon flocks whose rim went full red 3.2 and 3.3 s after the caret as built and 4.5 s after the
stepped one, and one single-tick early blip, below). **The case against**, stated fairly: no thing gains or
loses a caret in 22 walks, the agreement with the rim over all things does not improve (the
projection's geometry is the bigger error, section 2), and the change touches the cue code that is
tuned for cost. If the critique weighs that higher, the fallback is to close the entry with this
measurement in its record and leave the reference's sentence as it stands.

## 2. What was measured

`tests/probes/curly_puffin_sight.gd` (the tutorial rig's walk to the park in the real city, the real
`Baby`, events and crowd stepped at 0.1 s) with the temporary edit `probe-fable/probe-instrumentation.patch.txt`,
in a detached checkout of `origin/game-bouncy-walrus-halo` at 13a344d53: `ZZ_DAYS=<day> tools/test.sh probes/curly_puffin_sight.gd`,
then `node probe-fable/analyze.js probe-fable/day<day>-raw.txt --things 25`. Days 1, 5, 8 and 11 with the crowd,
seeds 4400, 5152, 71717, 4431, 5165, 71808 (day 11: four walks, 5152 and 71808 have no path): 22 walks.
The edit re-samples each source's projection step by step (it reproduces the as-built gross on every
tick: 0 mismatches), steps the bar, and prints four nets per thing per tick beside the rim's net:

- **A**, as built: gain above the present rate, less its share of 30, shared over the gains.
- **C**, the pick: the same gain, less its share of the stepped decay, shared over all that lands.
- **C2**: the same gain, stepped decay, shared over the gains only.
- **B**: the whole projected landing (present rate included), stepped decay: the projected rim itself.

| | day 1 | day 5 | day 8 | day 11 |
|---|---|---|---|---|
| Things that raise an amber caret, A / C / C2 / B | 0 / 0 / 0 / 0 | 11 / 11 / 11 / 11 | 15 / 15 / 15 / 16 | 1 / 1 / 1 / 1 |
| Seconds a caret is up, A / C / C2 / B | 0 | 12.7 / 16.4 / 16.3 / 16.7 | 20.7 / 24.9 / 24.3 / 25.4 | 1.8 / 2.2 / 2.2 / 2.2 |
| Rims that reach full red (net 40); of them with no caret in the 6 s before, every rule alike | 0 | 2; 1 | 4; 2 | 2; 2 |
| Mean absolute difference to the rim 5 s on, things not yet on her, A / C | 11.7 / 10.0 | 15.7 / 16.7 | 20.7 / 22.7 | 16.4 / 16.7 |

- **Day 1 shows no caret under any rule.** The dog walker (the man with the dog the director sends
  down her second street) projects 29.1 gross on every seed; his top net is 0.0 to 1.8 on five seeds
  and 15.4 on one as built, 13.5 on five and 17.7 on one stepped, against 17.4 landed. Over his
  approach the mean absolute difference to his rim five seconds on falls from 10.3 to 3.3. That is the
  entry's gap, closed, and it is under 40 either way.
- **The 27 carets are the same things under A, C and C2**: 21 car accidents (the two wrecked cars that
  seal a street), 3 pigeon flocks, 2 leaf blowers, 1 loudspeaker. First tick: equal on 13; 0.1 to
  0.5 s sooner on 11; 1.2 and 1.3 s sooner on two flocks; and on one car accident (day 5, seed 4431) a
  single tick at 2.4 s, 10.6 s before its caret proper, which is a flicker the build looks at (section 6).
- **C2 equals A on every one of the 8,428 thing-ticks where the stepped bar never touches its floor.**
  C differs from C2 at the amber line for 0.7 s in all (0.6 s on two car accidents with the bar at
  100, 0.1 s on a pigeon flock).
- **The decay is the smallest of three reasons the caret and the rim differ.** Things that turn
  toward her after the projection is made land more than any rule projects (loose dog -11 to -24,
  pigeon flock -17 to -32 signed, every rule alike); standing things her straight line runs into and
  her route then turns away from land less (car accident +35 to +37 as built, +45 to +51 stepped; leaf
  blower +11 to +12 and +14 to +18; loudspeaker +5 to +13 and +12 to +22): the 21 car-accident carets are each
  followed by a rim of 0.0. Stepping moves a signed error up by 0 to 14 points; it cannot fix either.
- **Limits.** The rig's crowd lands nothing on her in any walk (as in bouncy-walrus's evidence), so a
  busy sidewalk's trickle, where C and C2 differ most, is argued in section 3, not measured. The walk
  never stops, runs or avoids. Cause of the over-reads and under-reads above: not investigated here.

## 3. The rule

Per frame, with `dt` 0.25 s and 20 steps (the projection's own samples):

1. `in[k] = max(0, R + sum over projecting sources of (s_i[k] - r_i))`: `R` the baby's whole present
   incoming after sensitivity (every source and her own running and alley noise, `Baby.last_frame_incoming()`),
   `r_i` a source's present rate and `s_i[k]` its projected rate at step k, both after sensitivity. A
   source that does not sample this frame holds its present rate, which `R` already carries.
2. The bar is stepped as `Baby` steps it: from `Baby.excitement_level()`, each step lands `in[k]*dt`, gives back
   `min(decay*dt, bar + in[k]*dt)` (`decay` is `Baby.decay_rate()` now, held, as today) and clamps at 0 and
   `Tuning.METER_MAX`. `T` is the sum given back, `L` the sum landed.
3. A source's caret net is `ExcitementSource.net_landed(G_i, L, T)` = `max(0, G_i - T * G_i / L)`, with `G_i` its
   gross exactly as `expected_gross_at()` answers it today. Amber at 40, unchanged.

Checks by hand: a lone late arrival on an empty bar nets the bar's projected rise (the dog walker); a
bar that stays off its floor with nothing else landing gives `T` = 30 and `L` = the gains, the as-built
number; standing still gives `T` = 0 (idle decay is 0), as built.

**Why the shares run over all that lands (C) and not over the gains (C2).** Empty bar, a trickle of 3
a second already landing (under the decay of 6, so the bar stays empty), and a thing arriving for the
last two seconds at 14.5 a second, gross 29. The bar rises 23; the halo will show the newcomer 15.2
and the trickle 7.8. As built the caret reads 0, C2 reads 8 (it charges the newcomer all 21 points of
decay, the trickle's share included), C reads 15.2, the rim. The same on a loaded bar: 8 a second already landing
and a gross of 50 arriving reads 20 as built and under C2, 33 under C and on the rim.

## 4. The build

Layer: world for the arithmetic, view for the halo, simulation for the baby; no new dependency
direction (the halo already reads `Baby` and tells every source).

- **`src/world/projected_bar.gd`, new, `ProjectedBar` (RefCounted, world layer):** the one object that
  derives the horizon's decay, once a frame. `begin(level, incoming, decay_rate)` clears it;
  `add_change(step, rate)` adds one source's `s_i[k] - r_i`; `decay_taken()` and `landing()` step once,
  lazily, after the last add. It is handed the step count and step length (`ExcitementSource`'s, read
  through one public place), holds no reference to the baby or a source, and a test hands it numbers.
- **`src/world/excitement_source.gd`:** `_sample_expected_landed()` also writes each step's rate into a
  `PackedFloat32Array` the source keeps, cached under the same by-value key as the integral (the series
  depends on the geometry only, so the cache hits as often as today; the integral's own accumulation
  and its bits are untouched). `expected_gross_at(player_position, onto: ProjectedBar = null)`: on the
  path that samples, and only with a bar handed in, it adds its 20 changes (whatever the sign of its
  gross: a thing she is leaving lowers the incoming). `set_expected_total_gross()` is replaced by
  `set_expected_shares(landing, decay_taken)` and `expected_impact_at()` nets with them; with none
  handed (the `-1.0` default) it nets the whole nominal decay against the source alone, as today.
  The class doc and the docs of the three functions say the rule of section 3.
- **`src/ui/excitement_halo.gd`:** owns one `ProjectedBar`; in `_pick_and_predict()` it begins it from the
  baby before the candidates loop, passes it to the `expected_gross_at()` call it already makes for
  every candidate, and hands `landing()` and `decay_taken()` to every candidate where it hands the
  total gross now. No second pass over the candidates.
- **`src/player/baby.gd`:** no new member; `last_frame_incoming()`'s doc names the halo as a reader.
- **Rejected shape:** each source stepping the bar itself inside its own sampling. The bar's level
  and the present incoming would join the cache key, which then misses every frame.

**Tests** (each in the suite of the module it holds):

- `tests/test_projected_bar.gd`, new, numbers only: a bar holding the horizon's decay or more gives
  back all of it whatever arrives; an empty bar with nothing arriving gives back nothing; an empty bar
  with a late arrival gives back, step by step, at most what it holds plus what arrives (hand-worked
  figures); a rate under the decay gives back exactly what lands; the ceiling takes nothing from the decay.
- `tests/test_meters.gd` (the baby's suite, beside bouncy-walrus's two cases): over five seconds of a
  known rate series from an empty bar, the window the baby records (`decay_in_window()`) and
  `ProjectedBar.decay_taken()` for the same series agree within a point. This is the guarantee that the
  halo's backward decay and the caret's forward decay are one rule; the header says so.
- `tests/test_event_carets.gd`: `_test_the_caret_matches_the_halo_after_the_horizon` nets what landed
  against the nominal 30 today, which is no longer what the halo shows; it becomes two passes, from an
  empty bar with the field met late in the horizon and from a bar holding 50, each comparing the caret
  (shares handed as the halo hands them) with what landed less the decay a bar stepped as `Baby` steps
  it gave back, within 3 points. **The empty-bar pass fails on today's code**: it is the entry's test.
  `_test_two_sources_share_the_decay_the_way_the_halo_does` hands the shares the new way and, on a
  bar that stays off its floor, equals the as-built figure within 1e-6. One new case: with a third
  source landing steadily above the decay, an approaching source's caret is within 3 of its rim five
  seconds on (section 3's loaded example). The cat, the schoolchildren and the red-caret cases are
  untouched and still pass (a cat's gross on a standing player is about 30, under the line at any decay).
- `tests/test_prediction_reuse.gd` and `tests/fixtures/prediction_reference.gd`: the gross stays bit
  for bit; the override of `set_expected_total_gross()` follows the rename; new: after a key hit the
  changes a source adds to a bar equal a fresh sampling's, and the counters show no sampling added.
- `tests/test_halo.gd` with `tests/halo_rig.gd`: the halo begins the bar from the baby's level and
  present incoming and hands every candidate one landing and one decay taken.
- `tests/test_excitement_source.gd`: `expected_impact_at()` with shares handed and with none.

**Docs:** the cues skill's `references/halo-and-projection.md`, "The amber caret moves her too" (the
sentence that says the caret reads lower from a calm bar goes; the rule of section 3 replaces it);
`docs/EVENTS.md`, the caret's row and the "Entity halo" row of "The visual vocabulary"; the record
`docs/decisions/<date>-lilac-hare.md` with the tables of section 2 and the rejected options; the entry's
folder removed by the same pull request.

## 5. Numbers the build measures

1. **The probe again on the built branch** (the patch's two calls of `set_expected_total_gross()` follow
   the rename): its as-built column, which calls the real `expected_impact_at()`, equals its own C
   column within 0.01 on every tick of the 22 walks, and section 2's table reproduces (27 things, the
   C column's first ticks, day 1 none; the dog walker's top 13.5 and 17.7 against 17.4).
2. **Cost:** `tests/probes/misty_raven_cues_cost.gd` before and after, with the machine's load read
   beside it. Expected: one 20-step loop a frame and 20 adds per sampling source; no added sampling.
3. **The single early tick** (day 5, seed 4431, the car accident at 2.4 s): the record says what the
   bar and the incoming are on that tick and whether one-tick carets exist as built (day 8, seed 5152
   has a 0.1 s caret as built). No smoothing is added in this build.
4. **A landing crowd:** `tests/test_danger.gd`'s scenario that a crowd at ordinary arterial density
   marks nobody stands her still (idle decay is 0, so it holds under any rule). The record adds one
   walked figure, by the same rig walked along the arterial sidewalk at walking speed: the seconds any
   caret is up before and after, which the rule bounds (no walker can be marked, section 1) and the
   22 walks could not show.

## 6. Forks that do not block, with my pick

1. **Change it or leave it.** Pick: change (section 1). The alternative closes the entry on section 2.
2. **What the decay is shared over.** Pick: all that is projected to land (C). C2 (the gains only) is
   provably identical to today wherever the bar stays off its floor, and under-reads beside a trickle.
3. **Whether the gross keeps "above its present rate".** Pick: keep. B (the whole projected rim, so a
   thing she is walking beside carries a caret while its rim is red) is what the entry's item text
   describes; it showed one more caret for 0.2 s in 22 walks. It would undo the rule built with the
   caret that a thing she already stands in is the halo's and not the caret's (the record M93, the
   caret is chosen by expected impact; that sentence is the entry's, not the player's own words).
4. **The amber line stays 40**, the player's number and the rim's full red: caret time rises from
   35.2 s to 43.5 s over the 22 walks on the same things.
5. **Her own running and alley noise** count in the incoming and in what the decay is shared over.
   The rims share the decay over the sources only, so while she runs or walks an alley the caret reads
   a little above the rim-to-be (running's decay is 0.5 a second, so the share is small). The
   alternative needs the baby to report her own part separately.
6. **The present incoming is the baby's last physics tick**, the projection is the frame's; the two can
   differ by one tick's movement, floored at zero in the stepping. The alternative is the halo summing
   every candidate's present rate itself, a second field evaluation per crowd body per frame.
7. **A caller that hands no shares** (data-level tests) keeps the nominal decay against that source alone.
8. **The decay rate is held at its present value over the horizon** (the ground she stands on now), as today.

**Nothing here overturns the player's words.** PLAYTEST-115 7 (the caret is the net gain she very
likely gets if she keeps going, and the halo roughly matches it) is what the pick serves; PLAYTEST-112 2
and PLAYTEST-38 3 are about the rim, which is not touched. Only fork 3's B would go to the board
before a build, as a change to what the caret marks; it is not picked.

## 7. Findings outside this entry

Reported for the orchestrator to file or drop, not designed here: the amber caret in these walks is
mostly the car accident's (21 of 27), each followed by a rim of 0.0, and the rims that reach full red
are mostly unwarned (5 of 8: three pigeon flocks and the man shouting twice) because they land more than
a straight-line projection of them says. Neither is a decay question.
