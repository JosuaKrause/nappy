# The halo's arithmetic and the caret's projection

Read this before touching `ExcitementHalo`, `EntityHalo`, `ExcitementSource.net_landed()`,
`expected_impact_at()` or `caret_strength()`. The arithmetic itself is the `ExcitementHalo` class
docstring and the "Entity halo" row of `docs/EVENTS.md`, "The visual vocabulary"; this file holds
what keeps the halo the one narrow exception to "no rings", and what the amber caret measures.

## The halo: one cue, traced from the thing, for the cost charged now

- **One cue, not a general licence to draw.** Nothing else in the vocabulary gets a halo of its own
  by analogy to this one. `ExcitementHalo._select_sources()` decides which entities earn one, once a
  frame, and `EntityHalo` is the one place that draws. **The whole crowd is in the candidate set**
  (M92-the-halo-says-how-much-it-cost), cars on a busy street and people on a busy sidewalk alike,
  so the source is attributed exactly. A set may leave out of a frame only a source that could answer
  nothing to any of it (`ExcitementSources.every_source_with_anything_for()`), a walker who never comes
  near enough; **a change to what a source can do at a distance changes that test with it**
  (`CrowdExcitement.has_anything_for()`, a walker given a caret, a longer field or a faster hurry). `CONTRIBUTION_FLOOR` and `MAX_SOURCES` are what keep a busy
  sidewalk legible.
- **Traced from the thing, never sized to its reach** (M89-a-halo-says-what-is-costing-her).
  `EntityHalo` re-runs the entity's own body-drawing at a ring of offsets `HALO_MARGIN` (4px) out,
  flattened to one colour by `assets/shaders/excitement_halo.gdshader`. A `canvas_item` shader on
  the entity's own sprite cannot do it alone: it writes only inside its own rect, so a dilation is
  clipped at the silhouette's edge. **A radius that means anything about reach is the ring this
  exception does not authorise.**
- **For the cost being charged right now, not for what exists.** Colour is `_colour_for()`, linear
  through `Palette.HALO_MID` over `ExcitementSource.net_landed()`: the source's traced `landed()` less
  its share of the decay the bar took in the same window, floored at zero. `Baby` records that decay after the clamp at the bar's floor (an empty bar gives back only what has just arrived), so the nets sum to the bar's rise from a calm bar too. A rim reads red only
  while the bar is climbing because of it (PLAYTEST-112 2). Transparency is `_magnitude_for()` over
  the same net on a curve that saturates early: only the amount received counts, colour and
  transparency are not the same number, and transparency emphasizes low values (PLAYTEST-38 3). Both channels ease rather
  than jump (PLAYTEST-38 3).
- **Soft and under everything.** Each rim is a child of its own entity with `show_behind_parent`, so
  Y-sort places it behind the entity, the crowd and the player; it stays a hint rather than a wall,
  and the caret, the badge and the exclamation mark keep meaning exactly what they meant.

## The amber caret moves her too

**The amber caret is the one exception.** It is the net gain she very likely gets if she keeps
doing what she is doing, so the halo roughly matches it when she does (PLAYTEST-115 7).
`expected_impact_at()` moves her too, at her own current velocity, and its answer is the forward
half of `net_landed()`'s sentence: `ExcitementSource.net_landed()` of the thing's gain above what it
lands now (`expected_gross_at()`), of everything projected to land over the horizon, and of the
decay the bar would give back meanwhile, floored at zero. **Amber means this thing will net her
`Tuning.EXPECTED_IMPACT_POINTS` over `Tuning.EXPECTED_IMPACT_HORIZON` beyond what it lands now**, not that
its rim will be full red: a thing already landing on her with nothing about to change has no gain and
no caret, and its rim reports it.

- **The decay is the bar's, stepped through the horizon.** `Baby` owns the bar and so what it gives
  back: `Baby.decay_taken_over()` steps a copy of the bar through the horizon's steps
  (`Tuning.EXPECTED_IMPACT_HORIZON` over `ExcitementSource.SAMPLE_STEP`) from
  what it holds now, each step taking the decay or, on an empty bar, only what has just arrived
  (the one step the frame takes too, `Baby._decay_taken()`), and clamping the bar to `0..METER_MAX`.
  Her decay rate and sensitivity are held over the horizon; her own running and alley noise is held at
  its present rate. A calm bar gives back less than the walking decay (`Tuning.EXCITEMENT_DECAY_WALKING`) over
  `Tuning.EXPECTED_IMPACT_HORIZON`, which is
  why the caret from a calm bar reads what its rim will show (the rim's half is
  `Baby._record_decay()`). Capping the decay at what the bar holds plus what arrives, without
  stepping, changes no net.
- **The halo runs the pass once a frame and decides nothing.** Every candidate is asked its gross and
  its `projected_series()` is read back: the rate it is projected to put out at each sample of the
  horizon, before her sensitivity, empty when it lands nothing, its present rate held where it is not
  sampled (both bodies still, or the event finished). The sum times her sensitivity is everything
  that lands (`total_landing`); the baby steps the bar through it; both go to every candidate through
  `set_expected_horizon()` before anything asks a caret. A source nobody told a horizon nets the whole
  nominal decay against itself.
- **The decay is shared over everything that lands, the gains' sum or not**, as the rim shares it, so
  beside a steady noise the newcomer's caret is the net its rim then shows, and the steady thing,
  whose gain is nothing, carries none.
- **No caret is ever lost to it**: the net is never below the nominal-decay net, since the gain is the
  same number, the decay taken is at most the nominal decay and the whole landing is at least the
  gain. Nothing whose gross stays under `Tuning.EXPECTED_IMPACT_POINTS` gains a caret.
- **She is projected straight on, because the caret is what she gets if she keeps doing what she
  is doing** (PLAYTEST-115 7), and each thing along a straight line at its present velocity. Where
  she turns, the rim then reports a walk the caret was not asked about: a wreck down the street she
  turns out of reads high, a flock or the man shouting round the corner she turns into reads low,
  and each cue says a true thing. Her turns are nearly all of the disagreement between the two;
  the things' own courses are a few points, and a pursuer whose catch ends the day carries the
  doubled red caret before any amber one. The man a patrol car lets out is the
  one thing whose caret counts something outside its projection (the next bullet). The projected rate reads a little
  high for a thing still warning and for a flock whose burst fades inside the horizon, on the careful
  side.
- **A catch that is a stop is counted whole.** A pursuer whose catch costs her points instead of ending
  the day (`PursuitSpec.stop_excitement()`: the man a patrol car lets out) is about to stop her when
  the gap between them, less his catch's reach, closes at its present rate fast enough to shut within
  `Tuning.EXPECTED_IMPACT_HORIZON`: his chase speed less her velocity along the line from him to her
  (he turns to her on every tick and runs straight at her), the
  test the mark over her head uses for a closing car. Then
  `expected_impact_at()` answers the larger of his net and his stop times her sensitivity
  (`EventExcitement._expected_catch_at()`), with no decay netted against it: the net charges five
  seconds of decay against a cost that lands in one, and never reaches the amber line for him. Nothing
  is counted while he waits, leaves or has stopped her, or while she is held at a door, where he does
  not stop her. Her velocity counts, so a mother running away from him has no caret
  (PLAYTEST-115 7). The stop is not written into the projected series, so no other caret's share of
  the decay moves. He is amber on every ground; where the ground gives much back (a precinct, calm
  ground) and the bar is not calm, his rim then reads under the caret. He never carries the doubled
  red caret and raises no mark over her head, since his catch does not end the day.
- **The agreement of the caret and the rim is measured only where she keeps her line**
  (`tools/test.sh probes/tall_otter_follow.gd`), and **a rig that reads a thing's ledger
  (`ExcitementSource.landed()`) retires the finished first, as the game's tick does**
  (`EventManager.step_the_repeats()`): a finished thing's clock has stopped, so its ledger never
  drains, it reads as a rim from anywhere, and it sits in the total the decay is shared over, which
  raises every other rim.
