# lilac-hare, the caret from a calm bar: Opus plan

## The call

**Change the caret, and make its net the rim's net five seconds on**: what the halo will show on
that thing if she and it both keep doing what they are doing. That is PLAYTEST-115 7 read
literally (the caret is the net gain she very likely gets, and the halo then roughly matches it),
and it is PLAYTEST-37 5's own description: the halo is what landed over the last five seconds, the
caret is what will land over the next. The halo since bouncy-walrus counts the decay the bar took;
the caret now does the same, forward, by stepping the bar through the horizon.

**How much it matters in play: little, and only ever in one direction.** Measured with the
curly_puffin_sight walk (six seeds; day 1 bare and with the crowd, days 8 and 11 with the crowd;
`probe/run-days-1-8-11.txt`, patch `probe/curly-puffin-sight-lilac.patch.txt`):

| | as built | stepped, whole rate (this plan) | stepped, gain above the present |
|---|---|---|---|
| Day 1, ticks with an amber caret, 12 walks | 0 | 0 | 0 |
| Day 1 dog walker, top projected net (landed: 17.4) | 0.0 to 1.8 (15.4 on 5152) | 13.5 (17.7 on 5152) | same |
| Day 1 dog walker, mean error against his rim 5 s later | 10.6 low | 0.4 to 1.2 low | same |
| Day 8, ticks with an amber caret, 6 walks | 200 | 239 | 208 |
| Day 11, the same | 18 | 22 | 45 |
| Sources that ever carry amber, 24 walks | 16 | 16 | 16, but two gained and two lost |

- **Day 1 shows nothing different**: no source projects 40 under any accounting (the highest is
  the man shouting at 25.9 on 4431).
- **Busy days**: the same sources go amber, a little longer and up to 1.3 s sooner (the pigeon
  flock on day 8, seed 4431: amber from 8.8 s instead of 10.1 s, its rim full red at 13.3 s; the car
  accidents about 0.5 s sooner).
- **The stepped net is never below the as-built one**, so no caret is lost: one source alone gives
  `F − D' ≥ G − D` (its whole landing F is at least its gain G, and the decay the bar takes D' is
  at most the nominal D), and with several sources the decay's share per point only falls. No
  violation in any of the 24 walks.
- **Not fixed by this, and the larger gap on busy days**: the pigeon flock on 71717 (days 8 and
  11) wears a full red rim for 102 and 208 ticks with no caret under any accounting (projection
  20 to 39 against 47 to 52 landed, 38 to 40 low on average); the man shouting on day 8 seed 5152
  (41 landed, at most 18.5 projected); the charging dog on day 8 seed 4431 (40 landed, 3.4 as
  built). That is how the projection models those things, not the decay. **I propose filing it
  as its own entry**; it is outside this plan.

The plainer alternative, leaving the caret as it is and saying in the cues reference that it reads
low from a calm bar, costs nothing in play today. I do not pick it: the two cues share one number
(the cues skill, "One number decides the caret and the halo"), the halo's half of it is now right,
and leaving the other half 10 points low on every calm approach keeps a known disagreement with
PLAYTEST-115 7 for no saving. The build is small.

## What the caret's net means after the change

`expected_impact_at()` = this source's share of the projected horizon, **its whole projected
landing** (not the gain above what it lands now) less its share of **the decay the bar would take**
over the horizon, by `ExcitementSource.net_landed()`, the halo's own arithmetic. Amber stays at
`Tuning.EXPECTED_IMPACT_POINTS` (40), which is also where `ExcitementHalo._colour_for()` reaches
full red, so **amber reads "in five seconds this thing's rim is full red"**.

**Why the whole rate, not the gain above the present** (the entry's open question). The gain
(`future_integral − current_rate × horizon`, `expected_gross_at()`) was M174's construction, not
the player's words. Measured, the stepped gain variant gives false ambers (the pigeon flock on day 8
seed 71717, 14 amber ticks while its rim reached 10; on day 11 seed 4400, 22 ticks, rim 0) and drops
two true ones (two car accidents on day 8 seed 4431): over a falling bar the gain variant's net
equals the gross, so it says "this will cost you" while the bar is not rising, against PLAYTEST-112 2
(a deep red rim means the bar is rising). The whole-rate net is the only one whose arithmetic is the
halo's.

**The visible consequence to watch**: a thing that is already on her and will stay on her now
carries an amber caret when it will land 40 net, and with her standing still (walking decay 6/s,
idle decay `Baby.EXCITEMENT_DECAY_IDLE` 0) a still thing at 8/s or more projects 40 and goes amber
(as built, both still projects nothing). That is the cues skill's own wording for amber, "stand here
and this will cost you", so I build it; the measure below counts it, and the record names it open to
the player's overturn.

## The design

- **`Baby` owns the decay rule once.** `static func decay_taken(bar, incoming_points,
  decay_points) -> float` = `minf(decay_points, bar + incoming_points)`, which
  `_update_excitement()` calls for `_record_decay()` (the same value, bit for bit), and
  `func decay_taken_over(income: PackedFloat32Array, step: float) -> float`, which steps a copy of
  the bar from `excitement_level()` at `decay_rate()` through the per-sample income, clamped to
  `0..METER_MAX` as the frame clamps it, and answers the sum taken. Her decay rate is held for the
  horizon (she keeps doing what she does; the ground's multiplier is not projected along her path).
- **`ExcitementSource`**: `expected_gross_at(her)` becomes `expected_landed_at(her, into:
  PackedFloat32Array) -> float`: it adds its points per sample (rate × sensitivity × `SAMPLE_STEP`)
  into `into` and answers its own sum. The present-rate subtraction goes. Both bodies still: the
  present rate held for every sample, no sampling. The early-outs (outranked, out of reach, not
  projecting, never inside its silent distance) are unchanged and add nothing. The cache keeps the
  series (one `PackedFloat32Array` of `sample_count()`) and its sum under the same key.
  `_sample_expected_landed()` writes per sample instead of summing. `set_expected_total_gross()`
  becomes `set_expected_horizon(total_landed, decay_taken)`; `expected_impact_at()` is
  `net_landed(own, total_landed, decay_taken)` when told, and `maxf(own − nominal decay over the
  horizon, 0)` alone when nobody told it (the untold fallback keeps its form). `_sample_count()`
  becomes public (`sample_count()`), since the halo sizes the series by it.
- **`ExcitementHalo._pick_and_predict()`**: one reused `PackedFloat32Array` zeroed each frame;
  every candidate's `expected_landed_at(here, series)` summed; `_baby.decay_taken_over(series,
  SAMPLE_STEP)` once; `set_expected_horizon(total, taken)` to every candidate before any caret is
  asked. The halo still decides nothing about the rule; `Baby` steps, the sources share.
- **Unchanged**: `will_be_lethal()` and the doubled caret, the pulse's mean over the horizon,
  `caret_strength()`'s cache and threshold, the halo's rims, `Tuning`.

**Files**: `src/player/baby.gd`, `src/world/excitement_source.gd`, `src/ui/excitement_halo.gd`;
the docs that name the gross: `src/events/simulation/event_instance.gd`,
`src/events/simulation/views/event_look.gd`, `src/events/data/event_def.gd`,
`src/autoload/tuning.gd` (comments only, wherever they say "gain above the present" or
"gross"); `docs/EVENTS.md` (the caret's row and the halo's); the cues skill's
`references/halo-and-projection.md` ("The amber caret moves her too") and the sentence in
`SKILL.md` that says what amber measures; the record; the probes that call the old names
(`tests/probes/misty_raven_cues_cost.gd`, `tests/probes/excitement_fingerprint.gd`,
`tests/probes/m159_prediction_audit.py`).

## Tests

- `tests/test_meters.gd` (`Baby`): `decay_taken_over()` from an empty bar with income only in the
  last 1.5 s of the horizon takes only the decay from the income on (about 9, not 30); from a bar at
  50 it takes the whole 30; the frame's window is unchanged (bouncy-walrus's two cases still pass).
- `tests/test_excitement_source.gd`: a source she meets late in the horizon, told a horizon,
  projects its landing less its share of the decay taken; both still beside a source at a steady
  rate projects rate × horizon (was 0); the series sums to the returned value; untold, it nets the
  nominal decay alone.
- `tests/test_danger.gd`: the promise test (four walked passes against the projected caret, within
  three points) gains a calm-bar case: a pass begun on an empty bar, the caret read at the start
  against the rim's net five seconds later, within three points (the day-1 dog walker's shape; as
  built it is about 10 low).
- `tests/test_prediction_reuse.gd` and `tests/fixtures/prediction_reference.gd`: their overrides
  move to the new names, and the cached series is equal to a fresh one bit for bit.
- `tests/test_event_carets.gd`, `tests/test_wall_shield.gd`, `tests/test_event_phase.gd`: any
  expected number that moves because a source already lands on her is re-derived from the new
  meaning in the test's own comment, never pasted from a run.

## Numbers the build measures (the patch beside this plan, kept in the record's evidence)

1. The day-1 dog walker on the six seeds: top projected net against 17.4 and mean error against
   his rim 5 s later (this plan's sketch: 13.5 to 17.7, error 0.4 to 1.2 low).
2. Amber ticks and sources ever amber on days 8 and 11 with the crowd (sketch: 239 and 22 ticks, the
   same 16 sources); no source loses amber.
3. **The still case**: the same walks held still for 5 s at each junction box they cross, counting
   the carets that are amber only under the new net, by row. If a common sidewalk row (a street
   musician, a café, a knot of people) goes amber every time she waits, that goes on the board as a
   finding, not a retune.
4. The cost: `tests/probes/misty_raven_cues_cost.gd` before and after, the CUES share of the
   frame, read with the machine's load beside it.

## Forks that do not block, and my picks

- **Whole rate, not the gain above the present**: whole rate (above). Changes every caret's number
  for a thing already on her; open to the player's overturn, named in the record.
- **The amber line stays 40**: it is the rim's full red, so the two cues keep one scale.
- **Her decay rate is held over the horizon**, not projected over the ground she walks onto: the
  caret's premise; walking onto calm ground only makes the caret read slightly high, the safe side.
- **Her own running and alley income are not projected**: neither is a source with a rim.
- **A leaving or finished thing projects nothing**, as now.
- **Two setters, not a value object, for the horizon** (`set_expected_horizon(total, taken)`):
  two numbers, set once a frame by one caller.

**Nothing here overturns the player's words**, so no fork goes to the board first. One item goes up
after the build as a look, not a question: the still case (measure 3) with its count.
