# Round 2, the Fable planner: the two corrections of r2-opus.md, checked

Read whole: `discussion/r2-opus.md`. Checked against the pull request's branch (now at 723a04e89) and
my probe's raw lines. **Amendment A holds. Amendment B's fact holds; two of the three figures it gives
do not.** As the coordinator's step says for that case, `plan.md` is left as it is, A included, and
this file gives the text that goes in, with the figures recomputed, so both go in with one edit once
the Opus planner has seen them.

## A. The parity suite's reference sources need a series: holds

**Checked in `tests/test_prediction_reuse.gd`:**

- `ReferenceEvent.Source` and `ReferenceCrowd.Source` override `expected_gross_at()` whole and answer
  `Reference.event_gross()` and `Reference.crowd_gross()`, so the base path never runs and they would
  leave no series.
- `_test_halo_and_removal` runs two real `ExcitementHalo`s, one over a `CountedEvent` and one over a
  `ReferenceEvent`, and checks that both sources were told identical totals (`told_total`, same bits)
  and that their `caret_strength()` agree. With an empty reference series the reference halo tells a
  total landing of 0 while the other tells more, so **the "identical totals" check fails first**, before
  the caret parity r2-opus.md names. Either way the reference sources need the series.

**Two small corrections to the text r2-opus.md proposes, both of fact:**

- `DecayedBaby` (in `tests/halo_rig.gd`, `extends Baby`) is used by `tests/test_halo.gd` only. The
  parity suite preloads the rig for its rim stand-in and runs its halos over a plain `Baby.new()`.
- That plain baby is outside the tree, with no stroller and no world. `decay_rate()` answers 0.0 there,
  so `decay_taken_over()` takes nothing; section 3 says so in one clause, since the parity test
  rests on it.

**The text for plan.md:**

- §3, `decay_taken_over()`: add "On a baby with no stroller or world it takes nothing, as
  `decay_rate()` answers 0.0 there."
- §4 Tests: `tests/fixtures/prediction_reference.gd` moves: it gains the reference series beside each
  reference gross (`event_series()` and `crowd_series()`: the same samples, before her sensitivity,
  empty or held by the path table of §3). `tests/halo_rig.gd` moves: its `DecayedBaby`, which
  `tests/test_halo.gd` uses, gains the override of `decay_taken_over()` that §5's halo test needs (a
  fixed answer, keeping a copy of the series it was handed). `tests/test_event_phase.gd` and
  `tests/test_wall_shield.gd` stay as "expected not to move".
- §5, `tests/test_prediction_reuse.gd`: its `ReferenceEvent` and `ReferenceCrowd` sources override
  `projected_series()` to answer the reference series; the reference series equals the cached source's
  `projected_series()` bit for bit on every case where the gross parity is checked; the halo-driven
  parity (identical totals, the rims, the caret) passes unedited in what it asserts, the told source
  keeping the total landing it was told.

## B. The stretch is the baby crying: the fact holds

**Checked in the code:**

- `Baby._feel_the_frame()` returns at once while `_state == GameEnums.BabyState.CRYING`, so
  `_update_excitement()` does not run: the bar, `_clock` (and with it the decay window) and
  `last_frame_incoming()` stop.
- `Baby._update_state()` sets the cry at a full bar once the overflow reaches
  `EXCITEMENT_OVERFLOW_TO_CRY` (9.5 points inside 3.0 s). A cry ends the day in play: the HUD's word
  for the state is "crying - day lost", and the day controller acts on it.
- The probe's rig has no handling of a cry, so it walks on.

**Checked in `probe-fable/day8-raw.txt`:** on seed 4431 the bar reads 100.00 and the incoming 12.00 on
every tick from 84.0 s to the walk's end at 180.1 s, while the candidates' present sum moves and falls
to 0. No other of the 22 walks has such a stretch (day 8, seed 5152 touches 100 for two ticks at 25.3 s
and comes down).

So my account in section 6 ("a flat 12 a second that no candidate's present rate shows", a trace for
the builder, "if it is the game") is wrong and goes. The 12 a second is the last reading before the cry.

## B. The figures: one holds, two do not

r2-opus.md gives the figures "without the stretch" as: day 8's caret seconds 24.3, the two car accidents'
first amber ticks equal, fork 2's difference 0.1 s. The first two are the figures of the sharing over the
gains only, which takes the stretch's effect out of the total landing and **keeps its ticks**. The
correction itself says the ticks are not a game state and drop from every figure. Dropping them:

| Figure | plan.md now | r2-opus.md | With the ticks from 84.0 s on seed 4431 dropped |
|---|---|---|---|
| Day 8, seconds a caret is up, as built / stepped | 20.7 / 24.3 to 24.9 | 24.3 stepped | **17.0 / 20.6** |
| The two car accidents on that seed (first amber at 98.7 s and 171.4 s) | 0.3 s sooner | equal | **they drop out: both first go amber after the cry** |
| Day 8, things that ever carry amber | 15 | not given | **13** (so 25 things over the four days: 19 car accidents, 3 pigeon flocks, 2 leaf blowers, 1 loudspeaker) |
| First amber tick, all days | equal on 13 to 15, sooner on 9 to 11 | | **equal on 13, 0.1 to 0.5 s sooner on 9**, the two flocks and the one early tick as before |
| Fork 2, the two sharings apart | 0.7 s | 0.1 s | **0.1 s** (holds) |
| Fork 1, the whole landing apart from the pick | 0.8 s | not given | **0.6 s** (two of the eight ticks were after the cry) |
| §8, day 8's mean difference to the rim five seconds on, stepped against as built | 22.7 against 20.7 | not given | **22.8 against 21.4** |

Unchanged by the cry: day 1, 5 and 11's figures, the dog walker's, the 470 full-red thing-ticks with no
caret, and 5 of the 8 full-red rims with no caret before them.

**How it was recomputed:** the `ZT|8|4431` and `ZP|8|4431` lines with a time of 84.0 s or more (962 tick
lines, 1851 thing lines) left out of `day8-raw.txt`, and `analyze.js` and `critique-check.js` run again:
`probe-fable/day8-analysis-without-the-cry.txt` and `probe-fable/critique-check-without-the-cry.txt`.
The cut is where the bar pins at 100.00. The cry itself comes about 1.6 s later (9.5 points of overflow
at 6 a second net); no caret figure falls between the two, and the build's probe cuts by the baby's
state.

**The text for plan.md:**

- §1: the measurement's lead says "the ticks after the one cry left out (section 6)". The table reads:
  things 0 / 11 / 13 / 1, "the same 25 things"; seconds 12.7 / 17.0 / 1.8 as built and
  16.4 / 20.6 / 2.2 after; first amber tick "equal on 13, 0.1 to 0.5 s sooner on 9, 1.2 and 1.3 s sooner
  on two pigeon flocks, one single early tick". The sentence "The two ranges are one stretch ..." goes.
- §6, measure 2: expected 0, 11, 13 and 1, the same 25 things (19 car accidents, 3 pigeon flocks, 2 leaf
  blowers, 1 loudspeaker), none lost. Measure 3: expected 16.4, 20.6 and 2.2 s; the game's net equal to
  the probe's column C within 0.05 on every thing-tick but those where the two incomings differ by the
  alley's 3.0, which are counted.
- §6, "The one stretch" is replaced by r2-opus.md's paragraph, with the check it asks for made
  concrete: "Day 8, seed 4431: from 84.0 s the bar is full and the baby cries. `Baby._feel_the_frame()`
  returns while she cries, so the bar, its decay window and `last_frame_incoming()` stop, and the rig,
  which has no cry, walks on for 96 s. A cry ends the day in play, so the probe's ticks after it are
  not a state the caret meets and are left out of every figure here. The build's probe run leaves out
  the ticks after a cry on every walk, by the baby's state (`Baby.condition()` answering
  `GameEnums.BabyState.CRYING`)." The builder's trace task and "if it is the game" go.
- §7: fork 1 reads 0.6 s; fork 2 reads "Measured: 0.1 s of caret in the 22 walks."
- §8: "22.8 against 21.4" for day 8.
- §10: point 5 goes, and the lead reads "Four details".

Fork 2's pick does not move, as both files already say.

## Still disagreed

Nothing about the rule, the structure, the forks or the two corrections of fact. Open until the Opus
planner confirms them: the figures of the table above in place of r2-opus.md's two (20.6 s and 13 things
on day 8, the two car accidents dropped), and the two small corrections to A's text.
