# The halo's arithmetic and the caret's projection

Read this before touching `ExcitementHalo`, `trace_halo()`, `net_landed()`, `expected_impact()`,
`all_that_lands()` or a source's caret. A path below that begins with a crate's name is under
`game/crates/`. The arithmetic itself is the module doc of `screens/src/halo.rs` and the "Entity halo" row of `docs/EVENTS.md`, "The visual vocabulary"; this file holds
what keeps the halo the one narrow exception to "no rings", and what the amber caret measures.

## The halo: one cue, traced from the thing, for the cost charged now

- **One cue, not a general licence to draw.** Nothing else in the vocabulary gets a halo of its own
  by analogy to this one. `ExcitementHalo::step()` decides which entities earn one, once a
  picture, and `trace_halo()` (`paint/src/looks.rs`) is the one place that draws. **The whole crowd is in the
  candidate set** (M92-the-halo-says-how-much-it-cost), cars on a busy street and people on a busy sidewalk alike,
  so the source is attributed exactly. A source may be left out of a picture's sum ahead only where it could
  answer nothing in it (`is_out_of_reach()`, which `add_what_it_will_give()` asks), a walker who never comes
  near enough; **a change to what a source can do at a distance changes that test with it**
  (`crowd/src/keeper/excitement.rs`, a walker given a caret, a longer field or a faster hurry).
  `CONTRIBUTION_FLOOR`, `MOST_SOURCES` and `RIM_BUDGET` are what keep a busy sidewalk legible.
- **Traced from the thing, never sized to its reach** (M89-a-halo-says-what-is-costing-her).
  `trace_halo()` lays every picture of the thing once more at `HALO_PLACES` places round it, each
  `HALO_MARGIN` (4px) out, tinted to one colour. **A radius that means anything about reach is the ring this
  exception does not authorise.**
- **For the cost being charged right now, not for what exists.** Colour is `color_for()`, linear
  through `palette::HALO_MID` over `net_landed()`: the source's traced `landed()` less
  its share of the decay the bar took in the same window, floored at zero. `Baby` records that decay after the clamp at the bar's floor (an empty bar gives back only what has just arrived), so the nets sum to the bar's rise from a calm bar too. A rim reads red only
  while the bar is climbing because of it (PLAYTEST-112 2). Transparency is `strength_for()` over
  the same net on a curve that saturates early: only the amount received counts, colour and
  transparency are not the same number, and transparency emphasizes low values (PLAYTEST-38 3). Both channels ease rather
  than jump (PLAYTEST-38 3).
- **Soft and under everything.** Each rim lies right behind its own thing on the thing's layer: over what stands
  farther off, under the thing and all that stands nearer; it stays a hint rather than a wall,
  and the caret, the badge and the exclamation mark keep meaning exactly what they meant.

## The amber caret moves her too

**The amber caret is the one exception.** It is the net gain she very likely gets if she keeps
doing what she is doing, so the halo roughly matches it when she does (PLAYTEST-115 7).
`expected_impact()` (`ports/src/shared.rs`) moves her too, at her own current velocity, and its answer is the forward
half of `net_landed()`'s sentence: `net_landed()` of the thing's gain above what it
lands now, of everything projected to land over the horizon, and of the
decay the bar would give back meanwhile, floored at zero. **Amber means this thing will net her
`tuning::EXPECTED_IMPACT_POINTS` over `tuning::EXPECTED_IMPACT_HORIZON` beyond what it lands now**, not that
its rim will be full red: a thing already landing on her with nothing about to change has no gain and
no caret, and its rim reports it.

- **The decay is the bar's, stepped through the horizon.** `Baby` owns the bar and so what it gives
  back: `decay_taken_over()` (`ports/src/her.rs`) steps a copy of the bar through the horizon's steps
  (`tuning::EXPECTED_IMPACT_HORIZON` over `AHEAD_IN_STEPS_OF`) from
  what it holds now, each step taking the decay or, on an empty bar, only what has just arrived,
  and clamping the bar to `0..METER_MAX`.
  Her decay rate and sensitivity are held over the horizon; her own running and alley noise is held at
  its present rate. A calm bar gives back less than the walking decay (`tuning::EXCITEMENT_DECAY_WALKING`) over
  `tuning::EXPECTED_IMPACT_HORIZON`, which is
  why the caret from a calm bar reads what its rim will show (the rim's half is
  `BabyNow::decay_lately`). Capping the decay at what the bar holds plus what arrives, without
  stepping, changes no net.
- **What lands is found once a picture, apart from the halo.** `all_that_lands()` adds up, moment by moment, the rate
  each source is projected to put out over the horizon (`add_what_it_will_give()`), its present rate held where it
  is taken as it is (both still, or one not reckoned ahead). The sum times her sensitivity is everything
  that lands; the bar is stepped through it; both stand in `AllThatLands`, which every caret reads until the next
  picture. A source no picture has met yet answers its whole gain, with nothing going out.
- **The decay is shared over everything that lands, the gains' sum or not**, as the rim shares it, so
  beside a steady noise the newcomer's caret is the net its rim then shows, and the steady thing,
  whose gain is nothing, carries none.
- **No caret is ever lost to it**: the net is never below the nominal-decay net, since the gain is the
  same number, the decay taken is at most the nominal decay and the whole landing is at least the
  gain. Nothing whose gross stays under `tuning::EXPECTED_IMPACT_POINTS` gains a caret.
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
  the day (`PursuitSpec::stop_excitement()`: the man a patrol car lets out) is about to stop her when
  the gap between them, less his catch's reach, closes at its present rate fast enough to shut within
  `tuning::EXPECTED_IMPACT_HORIZON`: his chase speed less her velocity along the line from him to her
  (he turns to her on every tick and runs straight at her), the
  test the mark over her head uses for a closing car. Then
  `expected_impact()` answers the larger of his net and his stop times her sensitivity
  (`costs_if_it_catches()`, `an-event/src/the_event/noise.rs`), with no decay netted against it: the net charges five
  seconds of decay against a cost that lands in one, and never reaches the amber line for him. Nothing
  is counted while he waits, leaves or has stopped her, or while she is held at a door, where he does
  not stop her. Her velocity counts, so a mother running away from him has no caret
  (PLAYTEST-115 7). The stop is not written into the projected series, so no other caret's share of
  the decay moves. He is amber on every ground; where the ground gives much back (a precinct, calm
  ground) and the bar is not calm, his rim then reads under the caret. He never carries the doubled
  red caret and raises no mark over her head, since his catch does not end the day.
- **The agreement of the caret and the rim holds only where she keeps her line.** For a car
  `crowd/src/keeper/excitement/tests/caret_halo.rs` plays the course out and holds what the caret promised to what lands;
  its ignored test names the break, a car that hoots, whose caret counts the horn as if it went on. For an event nothing
  measures it. And **a rig
  that reads a thing's ledger (`landed()`) retires the finished first, as the game's step does**: a finished thing's clock has stopped, so its ledger never
  drains, it reads as a rim from anywhere, and it sits in the total the decay is shared over, which
  raises every other rim.
