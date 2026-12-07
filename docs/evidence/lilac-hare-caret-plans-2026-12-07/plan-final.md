# lilac-hare, the caret's projection from a calm bar: the joint plan

The one plan of the two planners (Fable and Opus) for the queue entry **lilac-hare, "the caret's
projection from a calm bar under-reads what will land"** (`docs/todo/2026-12-07-lilac-hare/`, on the
branch of pull request #2056). A builder works from it and the reviewer reviews against it. The working
(both plans, both critiques, both round-1 files, the probes) is beside this file and is evidence, not
instructions: where it differs from this file, this file holds.

**The things named here.** The **amber caret** is the mark over a thing that is projected to net her 40
points on the baby's excitement bar in the next five seconds (`Tuning.EXPECTED_IMPACT_POINTS`, 40, over
`Tuning.EXPECTED_IMPACT_HORIZON`, 5.0 s). The **rim** is the glow around a thing, colored by what that
thing netted on the bar over the last five seconds, full red at 40. The caret is the net gain she very
likely gets if she keeps doing what she is doing, and the rim, once she does, roughly matches it
(PLAYTEST-115 7).

## 1. What is built, and what it changes in play

**The caret's net counts the decay the bar would give back, not the decay walking nominally takes.**
Today `ExcitementSource.expected_impact_at()` subtracts the whole decay over the horizon (30 points
while walking: `Tuning.EXCITEMENT_DECAY_WALKING`, 6.0 a second, times 5 s) whatever the bar holds. An
empty bar gives back only what has just arrived, so on a calm approach the caret reads low: at the dog
walker the day-1 route passes, the projected gross is 29.1 and the caret's net 0.0 to 1.8 on five of
six seeds, against 17.4 that lands and that his rim shows. The rim's half was corrected by the record
bouncy-walrus (`Baby._record_decay()` records the decay the bar took); this is the caret's half.

**Measured before the build** (22 walks of the tutorial rig's route, days 1, 5, 8 and 11 with the crowd,
six seeds; `probe-fable/`; the ticks after the one cry left out, section 6):

| | as built | after this plan |
|---|---|---|
| Things that ever carry an amber caret, days 1 / 5 / 8 / 11 | 0 / 11 / 13 / 1 | the same 25 things |
| Seconds an amber caret is up, days 5 / 8 / 11 | 12.7 / 17.0 / 1.8 | 16.4 / 20.6 / 2.2 |
| First amber tick per thing | | equal on 13, 0.1 to 0.5 s sooner on 9, 1.2 and 1.3 s sooner on two pigeon flocks, one single early tick |
| Day-1 dog walker, top projected net (17.4 lands) | 0.0 to 1.8 on five seeds, 15.4 on seed 5152 | 13.5 on five seeds, 17.7 on 5152 |
| Day-1 dog walker, mean absolute difference to his rim five seconds on | 10.3 | 3.3 |

Nothing changes on screen on day 1 (no thing projects 40 under either rule). On busy days the same things
are marked, a little longer and sooner. No caret is lost anywhere (section 2, property 1).
## 2. The rule

Per drawn frame, for every candidate source `i` the halo already walks:

- `G_i`, **its gain above the present**: `expected_gross_at(here)` exactly as built, in name, value and
  bits: `max((its projected landing over the horizon − its present rate × horizon) × her sensitivity, 0)`.
- `L`, **all that is projected to land**: the sum over every candidate of its whole projected landing
  over the horizon (the present rate included), times her sensitivity.
- `T`, **the decay the bar would give back**: the bar is stepped through the horizon from what it holds
  now. At each of the 20 steps of 0.25 s (`ExcitementSource.SAMPLE_STEP`), with `in` the points arriving
  in that step (every source's projected rate at that step, plus her own running and alley noise held at
  its present rate) and `d` her decay rate times the step:
  `taken = min(d, bar + in)`, then `bar = clamp(bar + in − d, 0, Tuning.METER_MAX)`. `T` is the sum of
  `taken`. Her decay rate (`Baby.decay_rate()`) and her sensitivity are held for the horizon.
- **The caret's net** is `ExcitementSource.net_landed(G_i, L, T)` = `max(0, G_i − T × G_i / L)`, the
  rim's own arithmetic turned forward. Amber stays at 40.

**Amber therefore means: this thing will net her 40 over the next five seconds beyond what it lands
now.** It does not mean "its rim will be full red": a thing already landing on her with nothing about to
change has a gain of 0 and no caret, and its rim reports it.

**Properties the build keeps and the tests hold:**

1. **No caret is ever lost.** The net is never below the as-built net: `G_i` is the same number, `T` is
   at most the nominal decay (each step takes at most `d`), and `L` is at least the sum of the gains
   (a source's whole landing is at least its gain).
2. **Nothing whose gross stays under 40 gains a caret**, since the net never exceeds `G_i`: the day-1
   dog walker (29.1) stays unmarked.
3. **A still thing beside a still mother never goes amber**: both still, `G_i` is 0 as today.
4. **Equal to the as-built net** wherever the projected bar never touches its floor and nothing else
   lands (then `T` is the nominal decay and `L` the sum of the gains).

**Three worked cases** (walking, decay 6 a second, sensitivity 1), which the tests re-derive:

- *Empty bar, a thing that lands 14.5 a second for the last 2 s* (gross 29): `T` = 12, `L` = 29, net 17;
  as built 0.
- *Empty bar, the same thing, and a second thing already landing a steady 3 a second*: `T` = 9 + 12 = 21,
  `L` = 15 + 29 = 44, the newcomer's net 29 × (1 − 21/44) = 15.2, which is what its rim then shows; the
  steady thing's net is 0 (gain 0) while its rim shows 7.8; as built the newcomer reads 0.
- *Bar at 50, a thing with gross 35*: `T` = 30, net 5, as built 5.

## 3. Who owns what

Three classes change, each in its own layer (**designing-classes**): `Baby` (simulation) owns the bar
and so the rule of what a bar gives back; `ExcitementSource` (world) owns its projection and its share;
`ExcitementHalo` (view) runs the once-a-frame pass and decides nothing about the rule. The view already
calls both; the source still knows no baby. **No balance number changes**: `Tuning` and `Baby`'s
constants are untouched.

### `src/player/baby.gd`

- **One static step, called by both the frame and the stepping.**
  `static func _decay_taken(bar: float, incoming_points: float, decay_points: float) -> float`, which
  answers `minf(decay_points, bar + incoming_points)`. `_update_excitement()` records
  `_record_decay(_decay_taken(_excitement, incoming * delta, decay * delta))`, the as-built value bit for
  bit. It is private because only this file calls it.
- **`func decay_taken_over(income: PackedFloat64Array, step: float) -> float`**, public, asked by the
  halo. `income[k]` is the points per second landing from the sources at step `k`, her sensitivity
  already applied. It steps a local copy of the bar from `excitement_level()` as section 2 says, with
  `decay_rate()` read once, her own noise added to every step, `_decay_taken()` for what each step
  takes, and the clamp to `0..Tuning.METER_MAX`; it answers `T`. It writes nothing: not the bar, not
  the decay window. `step` is a parameter so a test can hand it one step of a frame's length. On a baby
  with no stroller or world it takes nothing, as `decay_rate()` answers 0.0 there.
- **Her own noise**: a private field beside `_last_incoming`, holding what the last frame added from
  running and the alley after her sensitivity (`self_incoming * sensitivity`, both already locals of
  `_update_excitement()`), reset where `_last_incoming` is reset. It has no public reader.
- **Doc fix**: `last_frame_incoming()`'s comment says "before decay and sensitivity"; the code assigns
  it after `incoming *= sensitivity`. The comment is corrected to: after her sensitivity, before the decay.

### `src/world/excitement_source.gd`

- **`expected_gross_at(player_position)` is unchanged** in name, signature line (a probe,
  `tests/probes/m159_prediction_audit.py`, anchors on that line's text), early-outs, their order, value
  and bits. It additionally leaves behind the series of the projection it just made.
- **`func projected_series() -> PackedFloat64Array`**, public, read by the halo: the rate this source is
  projected to put out at her at each sample of the horizon, in points per second **before her
  sensitivity**, as of the last `expected_gross_at()` asked; **empty when it is projected to land
  nothing**. The caller reads it and never writes into it. Which series each path of
  `expected_gross_at()` leaves:

  | Path | Gross (as today) | Series |
  |---|---|---|
  | Outranked (another source charges her in its place) | 0 | empty |
  | Beyond its reach for the whole horizon | 0 | empty |
  | Both bodies still, or it does not project (`_projects()` false: an event finished or on its way out) | 0 | its present rate, `contribution_at(player_position)`, at every sample; empty when that rate is 0 |
  | Never inside its silent distance | 0 | empty |
  | Sampled | the gain | each sample's rate as `_sample_expected_landed()` works it out, after the wall check |

- **`_sample_expected_landed()` keeps its signature** (the parity suite's two counted sources override
  it) and its sum, operation for
  operation; it also writes each sample's rate into the series. **The sampled series is cached with the
  integral, under the same key** (`_expected_landed_key`): written only where `_expected_landed_cache`
  is written, and never overwritten by a path that does not sample, so a return to the same key answers
  the sampled series again. A source with no key (a crowd body) writes it on every sampling.
- **No path allocates**: the sampled series and the held-rate series are two arrays the source keeps and
  reuses, and "empty" is one shared empty array.
- **`set_expected_total_gross(total)` becomes `set_expected_horizon(total_landing: float,
  decay_taken: float)`**, told once a frame by the halo. Told, `expected_impact_at()` answers
  `net_landed(gross, total_landing, decay_taken)`. **Untold** (the default, a data-level test among the
  callers) it answers as today: `maxf(gross − player_decay_rate × horizon, 0.0)`.
- **`_sample_count()` becomes public, `sample_count()`**, since the halo sizes its series by it.
- **Unchanged**: `net_landed()`, `will_be_lethal()` and the doubled caret, the pulse's mean over the
  horizon, `caret_strength()`'s cache and threshold, `set_her_motion()`.

### `src/ui/excitement_halo.gd`, `_pick_and_predict()`

- One series the halo owns, sized once by `ExcitementSource.sample_count(Tuning.EXPECTED_IMPACT_HORIZON)`
  and zeroed each frame.
- In the candidates loop it already runs (where it now sums `expected_gross_at(here)`): ask
  `expected_gross_at(here)`, read that source's `projected_series()`, and where it is not empty add it
  entry by entry into the halo's series. The sum of the gains is no longer kept.
- After the loop: scale the series once by her sensitivity (`player_sensitivity`, already a local);
  `total_landing` is its sum times `ExcitementSource.SAMPLE_STEP`; `decay_taken` is
  `_baby.decay_taken_over(series, ExcitementSource.SAMPLE_STEP)`.
- Where it now tells every candidate `set_expected_total_gross()`: `set_expected_horizon(total_landing,
  decay_taken)`, still before anything asks a caret.
- The rims, the picks and the budget are untouched.

## 4. Files

- **Code**: `src/player/baby.gd`, `src/world/excitement_source.gd`, `src/ui/excitement_halo.gd`, with
  their doc comments (the halo's class doc and `_process()` doc name the old setter).
- **Tests**: `tests/test_meters.gd`, `tests/test_excitement_source.gd`, `tests/test_event_carets.gd`,
  `tests/test_halo.gd`, `tests/test_prediction_reuse.gd` (its override of the setter, its two calls of
  it, its read of `_sample_count()`, its header, its `ReferenceEvent` and `ReferenceCrowd` sources).
  `tests/fixtures/prediction_reference.gd` moves: it gains the reference series beside each reference
  gross (`event_series()` and `crowd_series()`: the same samples, before her sensitivity, empty or held
  by the path table of §3). `tests/halo_rig.gd` moves: its `DecayedBaby`, which `tests/test_halo.gd`
  uses, gains the override of `decay_taken_over()` that §5's halo test needs (a fixed answer, keeping a
  copy of the series it was handed). `tests/test_event_phase.gd` and `tests/test_wall_shield.gd` call
  only `expected_gross_at()` and are expected not to move.
- **Probes**: none calls the old setter. `tests/probes/misty_raven_cues_cost.gd` and
  `tests/probes/excitement_fingerprint.gd` are run, not edited.
- **Docs**: the cues skill's `references/halo-and-projection.md`, "The amber caret moves her too" (its
  sentence that the projection subtracts the whole decay whatever the bar holds, that the caret reads
  lower from a calm bar, and that the halo publishes the summed gross, are replaced by section 2's rule
  and section 3's pass); the cues `SKILL.md` only where a sentence becomes false; `docs/EVENTS.md`, the
  caret's paragraph "Shared between every source worth a mark" and the halo's row. Comments in
  `src/events/simulation/event_instance.gd`, `src/events/simulation/views/event_look.gd`,
  `src/events/data/event_def.gd` and `src/autoload/tuning.gd` name functions that keep their names; each
  is read and changed only if a sentence becomes false.
- **`tools/test_only_members.txt`**: no new line is expected, since every new public member has a reader
  under `src/`; `tools/lint.sh` says if that is wrong.
- **The queue and the record**, as **committing** says: the entry leaves the queue, the record lilac-hare
  holds the measurement, what was rejected (section 8) and the forks (section 7), and the new entry of
  section 9 is filed.

## 5. Tests

Every expected number is derived in the test's own comment from section 2, never pasted from a run.

**`tests/test_meters.gd` (`Baby`)**

- **The frame and the stepping take the same decay, exactly.** One physics frame of a fresh baby (an
  empty decay window, walking, outside an alley) with a steady noise, against `decay_taken_over()` of a
  one-entry series holding that noise and a step of the frame's length, asked before the frame:
  `decay_in_window()` after the frame equals the answer with `==`, not `close_to`. Three bars: empty
  with the noise under the decay rate, mid bar, and at the cap with the noise over it.
- From an empty bar with income only in the last 1.5 s of the horizon, above the decay rate, it takes
  `decay_rate() × 1.5` (9 walking), not 30; from a bar at 50 it takes the whole `decay_rate() × 5`.
- It never answers more than `decay_rate() × step × the series' length`.
- In an alley on an empty bar with an empty series it takes what her own noise brings, at most the decay
  (`close_to`: her own noise is multiplied by her sensitivity apart from the sources').
- It changes nothing: `excitement_level()` and `decay_in_window()` read the same before and after.
- The two bouncy-walrus cases (`_test_the_decay_window_holds_what_the_bar_gave_back`,
  `_test_a_quiet_pass_from_a_calm_bar_gives_back_only_what_arrived`) pass unedited.

**`tests/test_excitement_source.gd`**

- A sampled source's series has `sample_count()` entries, and its sum times the step times her
  sensitivity, less the present rate over the horizon, is the gross (within 1e-6); so its whole landing
  is at least its gross.
- Both still beside a steady field: the gross stays 0 and the series holds the present rate at every
  sample. Outranked (extend `_test_an_outranked_source_projects_nothing`), out of reach, and passing
  beyond the silent distance: the series is empty.
- Told a horizon, the net is `net_landed(gross, total_landing, decay_taken)` exactly; untold, it is the
  gross less the nominal decay.
- **"No caret is ever lost"**: a source told a horizon whose decay taken is at most the nominal decay and
  whose total landing is at least its gross never nets below the same source told the nominal decay and
  the gains' total. Held over a small table (the decay taken at the nominal, half of it and zero; the
  landing at the gross and at twice it).

**`tests/test_event_carets.gd`**

- `_test_a_stationary_thing_she_stands_in_is_unmarked` is **not edited**.
- **`_test_the_caret_matches_the_halo_after_the_horizon` is rewritten** against a bar stepped by the
  test's own reference (a helper in the suite that steps a bar by section 2's sentence; it calls no
  `Baby`). The test plays the halo: it asks the gross, reads the series, steps the reference bar through
  it for `T`, tells `set_expected_horizon()`, reads the caret, then walks the pass at 60 steps a second
  stepping the same reference for the bar's rise, and holds the two within the existing 3.0.
  - **Pass 1, an empty bar and the field met late**: she starts far enough that the field's edge is met
    about 3 s into the horizon, and the gross is checked to be over 20. **This pass fails on today's
    code**: before the source is changed the builder runs it with the caret told the gains' total
    through the as-built setter and puts the failing line in the pull request's description (expected:
    the caret within a point of 0 while the bar rises by more than 10).
  - **Pass 2, a bar at 50**: the same pass; the caret is the gross less the whole 30, as built.
  - **Pass 3, the steady thing beside her**: pass 1 with a second, wide flat field landing a steady 3 a
    second on her the whole way. The newcomer's caret is held against its rim's net after the walk
    (`net_landed` of what it landed, of both landings and of the decay the reference bar took), within
    3.0; the steady thing's caret is 0. This is the case that tells this rule from its two rejected
    neighbors (section 8).
- `_test_two_sources_share_the_decay_the_way_the_halo_does` moves to the new setter on a bar that stays
  off its floor: neither field reaches her at the start, so the total landing equals the gains' total,
  the decay taken is the nominal 30, and the shared sum is the as-built figure.

**`tests/test_halo.gd`**: the halo's own frame tells every candidate one horizon. With the suite's
stand-in baby answering a fixed decay taken and keeping a copy of the series it was handed, and two things ahead
of a walking player: the series handed to the baby is the entry-wise sum of the two sources' series times
her sensitivity, and each source's `expected_impact_at()` is `net_landed` of its gross, that series'
total and the fixed decay.

**`tests/test_prediction_reuse.gd`**: the gross parity stands bit for bit, unedited in what it asserts.
Its told source overrides the new setter (with the `## Overrides` line); "total and decay affect the net
immediately" is re-derived for the two told numbers (told twice the gross and a decay taken of 5.0, the
net is the gross less 2.5, the same bits as today) and adds that a second decay taken changes the net
with no new sampling; the consumer-order parity tells every source the gains' total and the nominal
decay, the as-built arithmetic, so its lines stand. **Added**: the cached series equals a fresh one bit
for bit (same key, no new sampling run), also after a frame in between where both stood still.
Its `ReferenceEvent` and `ReferenceCrowd` sources override `projected_series()` to answer the reference
series; the reference series equals the cached source's `projected_series()` bit for bit on every case
where the gross parity is checked; the halo-driven parity (identical totals, the rims, the caret) passes
unedited in what it asserts, the told source keeping the total landing it was told.

## 6. What the build measures

The probe is `tests/probes/curly_puffin_sight.gd` with the temporary edit
`probe-fable/probe-instrumentation.patch.txt` (applied in the builder's worktree, never committed):
`ZZ_DAYS=<day> tools/test.sh probes/curly_puffin_sight.gd > day<day>-raw.txt`, then
`node analyze.js day<day>-raw.txt --things 25`. On the built branch the edit is adapted in two places
(`_sample_count` is public; where it tells the sources the gains' total it plays the halo instead:
series read back, `decay_taken_over()`, `set_expected_horizon()`), so its column A is the game's own
net and its column C stays the probe's own stepping. The adapted edit and the outputs are kept as
**verify** says, beside the before figures in `probe-fable/`.

1. **The day-1 dog walker, six seeds**: his top projected net against the 17.4 that lands, and the mean
   absolute difference to his rim five seconds on. Expected 13.5 on five seeds and 17.7 on seed 5152;
   3.3 (as built 10.3).
2. **Things that ever carry amber on days 1, 5, 8 and 11**: expected 0, 11, 13 and 1, the same 25 things
   as before the build (19 car accidents, 3 pigeon flocks, 2 leaf blowers, 1 loudspeaker), none lost.
3. **Seconds a caret is up and each thing's first amber tick**: expected 16.4 s on day 5, 20.6 s
   on day 8 and 2.2 s on day 11, and the game's net equal to the probe's column C within 0.05 on every
   thing-tick but those where the two incomings differ by the alley's 3.0 (her own noise, which the
   build also steps), which are counted. The one early single tick (day 5, seed 4431, a car accident amber for one
   tick at 2.4 s, 10.6 s before its caret proper) is described; no smoothing is added for it.
4. **The cost**: `tools/test.sh probes/misty_raven_cues_cost.gd` before and after, the cues' share of the
   tick, read with the machine's load beside it.

**The one stretch.** Day 8, seed 4431: from 84.0 s the bar is full and the baby cries.
`Baby._feel_the_frame()` returns while she cries, so the bar, its decay window and
`last_frame_incoming()` stop, and the rig, which has no cry, walks on for 96 s. A cry ends the day in
play, so the probe's ticks after it are not a state the caret meets and are left out of every figure
here. The build's probe run leaves out the ticks after a cry on every walk, by the baby's state
(`Baby.condition()` answering `GameEnums.BabyState.CRYING`).

**And one check that is not a number**: `tests/probes/excitement_fingerprint.gd` before and after (its
header gives the commands). The bar, the incoming, each source's contribution, gross and landing are
identical to the last bit; only the projected net and the caret's strength may differ, and wherever the
net differs it is higher.

## 7. Forks, each built on the pick and open to the player's overturn

**Nothing here is asked before the build and nothing blocks**: no pick drops or narrows what was asked
(PLAYTEST-115 7 is served for every thing ahead of her). The picks go in the pull request's description
and the record; if one is ever posted, it passes the board's check first (**board**).

### caret-on-a-thing-already-landing

- **Question:** should a thing that already lands on her, with nothing about to change, carry an amber
  caret when it will net 40 in the next five seconds? (built on my pick)
- **Context:**
  - **What it is:** the amber caret marks what a thing will add beyond what it lands now. A thing she
    stands in, or that walks along with her, has no caret; its rim, the glow colored by what it netted
    over the last five seconds, says what it costs.
  - **No (the pick):** a still thing beside a still mother never goes amber; the caret stays the mark of
    what she can still avoid. Cost: over the loudest thing already on her there is a rim and no caret.
  - **Yes (the whole projected landing):** a mother standing beside a steady noise of 8 a second or more
    sees it go amber every time she waits. Measured in the 22 walks it differs from the pick for 0.6 s
    and warns of nothing: on the 470 thing-ticks with a full red rim no caret stands under either
    answer, because by then the thing has mostly landed.
  - **My pick:** no. Both planners.
  - **You:** 
  - **Me:** 

### caret-beside-a-thing-already-landing

- **Question:** when something already lands on her, should a second thing she is walking toward read
  higher than it does today? (built on my pick)
- **Context:**
  - **What it is:** the decay the bar gives back is shared between the things that land, as the rim
    shares it. The pick shares it over everything projected to land; the alternative shares it over the
    gains only, which is today's sharing.
  - **Over everything that lands (the pick):** beside a steady 8 a second on a loaded bar, a newcomer
    with a gross of 50 reads 33 where today it reads 20, and its rim then shows 33. A newcomer can so
    go amber where today it does not. Measured: 0.1 s of caret in the 22 walks.
  - **Over the gains only:** equal to today wherever the bar stays off its floor; beside a steady
    trickle on an empty bar the newcomer reads 8 where its rim then shows 15.
  - **My pick:** over everything that lands, so the caret and the rim of one thing use one arithmetic.
    Both planners.
  - **You:** 
  - **Me:** 

**The planners' own calls, not for the player** (named in the pull request's description):

- **Amber stays 40**, the rim's full red, so the two cues keep one scale.
- **Her decay rate is held over the horizon**; the ground she walks onto is not projected. Walking onto
  calm ground makes the caret read slightly high, the safe side.
- **Her own running and alley noise is held at its present rate** inside the stepping, and is not in the
  total the decay is shared over, as it is not in the rim's.
- **A thing in reach that is not sampled holds its present rate** over the horizon (both still, or an
  event finished or on its way out): a named approximation, the same premise as its gain of 0.
- **A source nobody told a horizon nets the nominal decay**, as today.
- **No smoothing** of a one-tick caret.

## 8. Rejected, so nobody builds it

- **Leaving the caret as it is** and saying in the cues reference that it reads low from a calm bar: the
  plainer alternative the entry names. In the walks no thing gains or loses a caret, and the mean
  agreement with the rim five seconds on does not improve on busy days (10.0 against 11.7 on day 1; 16.7
  against 15.7, 22.8 against 21.4 and 16.7 against 16.4 on days 5, 8 and 11, where the projection's
  geometry dominates). It is rejected because the empty-bar pass is a known disagreement with
  PLAYTEST-115 7 of about 10 points, the rim's half is already corrected, the build is small, and a
  caret from a calm bar comes up to 1.3 s sooner.
- **The whole projected landing as the net** (a thing's rim five seconds on): fork 1.
- **Sharing the stepped decay over the gains only**: fork 2.
- **The marginal net** (what the bar's projected rise loses without the thing): it is neither the rim's
  arithmetic nor the gain.
- **Capping the decay at what the bar holds plus what arrives**: changes no net (the entry shows why).
- **A separate class for the projected bar** in the world layer: it would hold a second copy of the
  bar's clamp. The baby owns it once.
- **A series the halo hands each source to write into**: it rests on how the engine passes a packed
  array as a parameter, which the **godot** skill does not settle; reading each source's series back
  does not.

## 9. The entry to file: the projection's geometry

A separate entry, **proposed by the planners, not asked for**, filed by the build's pull request under
its own two-word name; it needs its own design by two planners. This build goes first and blocks
nothing, and its per-source series is what a better course model would feed.

> The caret projects her and each thing along a straight line at its present velocity, so it reads low on things that turn toward her or stay with her (the pigeon flock, the loose dog, the charging dog, the police patrol, the man shouting: 10 to 40 points low, and 5 of the 8 rims that reached full red in 22 walks had no caret before them) and high on a standing thing her line reaches and her route turns from (the car accident, the wreck that seals a street: 35 to 51 high).
> It is the larger disagreement between the caret and the rim, and nothing about the decay changes it: on the 470 thing-ticks with a full red rim no caret stands under any accounting of the decay.

- **A course model for the things that converge on her or stay with her** (per row: the course
  `EventInstance.caret_velocity()` answers, the flock's birds, a pursuer's steering), measured on a rig
  where a thing follows her, which the tutorial walk is not.
- **Whether the car accident's caret off her route reads as a warning or as noise**, judged in a played
  walk: the rig's route never enters a sealed street, so a caret followed by a rim of 0.0 is also what a
  heeded warning looks like, and those carets are not counted as errors.

**The lilac-hare entry's own sentence on this is corrected when this plan is filed into its folder**
(its paragraph "A second gap, the same question"). It says a thing already on her gets no caret because
its gain above the present is zero, and that stepping the bar changes that. Measured, neither holds:
with the subtraction removed no caret stands on any of the 470 full-red ticks (the highest whole
projected net there is 5.6), because by then the thing has mostly landed. The paragraph says instead:
the rim reports the five seconds behind her and the caret the five ahead, and both are true; what is
missing is the caret before the thing arrives, which is the projection's geometry and the entry above.
The item file's paragraph "What it changes about what the caret means" is replaced by section 2. The
record lilac-hare carries the same account.

## 10. Settled in this draft beyond the two round-1 files

Four details the round-1 files leave open, write differently or could not know, each for the Opus planner
to confirm or contest:

1. **The source's series is before her sensitivity, and the halo scales the summed series once.** The
   cached integral is before her sensitivity (the gross multiplies it afterwards, and the parity suite
   holds "sensitivity stays live" with no new sampling), so a series cached under the same key has to be
   too. What the baby is handed is, as agreed, the rates times her sensitivity.
2. **The series is a `PackedFloat64Array`**, not 32-bit: the rates are 64-bit floats, and a narrowed
   series would make the total landing differ from the integrals in the seventh digit for no saving at
   20 entries a source.
3. **An empty series means "projected to land nothing"**, so the halo skips most of a day's candidates
   without adding 20 zeros each.
4. **The one static step is private** (`_decay_taken()`): only `baby.gd` calls it, and
   `tools/check_test_only_members.py` refuses a new public member that only its own file and tests
   read. The exact-equality test goes through `decay_taken_over()` and `decay_in_window()`, which the
   halo reads, and the carets suite steps its own reference.
**Whose pick each part is, for the record**: the rule (the gain above the present, the stepped decay,
shared over all that lands; a still thing never amber) is the Fable planner's, taken by the Opus planner;
`Baby` owning the clamp and the stepping, the setter's name, the public sample count and the file list
are the Opus planner's, taken by the Fable planner; the handoff (each source keeps its series, the halo
reads it back and sums it) is the Opus planner's last pick, which the Fable planner signed in place of
its own (one series the halo hands each source); her own noise inside the baby's stepping is the Fable
planner's, taken by the Opus planner.

## Still disagreed

(empty)

## Signed

- The Fable planner: signed (drafted this plan from `discussion/r1-fable.md` and `discussion/r1-opus.md`).
- The Opus planner: signed (checked against the branch at 7ecc59dab and 723a04e89; r2-fable.md's A and B applied in one edit, the day-8 figures reproduced from the raw lines; `discussion/r3-opus.md`).
