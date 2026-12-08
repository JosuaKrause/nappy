# tall-otter, the caret's projection geometry: the Opus plan

The Opus planner's plan for the queue entry **tall-otter, "the caret's projection geometry"**
(`docs/todo/2026-12-07-tall-otter/`), written apart from the Fable planner's. Design only.

**The things named here.** The **amber caret** is the mark over a thing projected to net her 40
points on the baby's excitement bar over the next five seconds (`Tuning.EXPECTED_IMPACT_POINTS`
over `Tuning.EXPECTED_IMPACT_HORIZON`); the **rim** is the glow traced round a thing, colored by
what it netted over the last five seconds. The caret is what she very likely gets if she keeps doing
what she is doing, and the rim, once she does, roughly matches it (PLAYTEST-115 7). Today the caret
projects her along a straight line at her present velocity and each thing along a straight line at
`EventInstance.caret_velocity()` (a pursuer's chase speed along its heading, a mover's route speed
along its heading, zero for a flock or anything standing), at the thing's live rate held over the
horizon (`caret_intensity_over_horizon()`: a telegraph's damping undone, a pulse at its mean).

## 1. The answer

**Build no course model for the things. Correct the one current sentence that gives the wrong
cause, and park the course model with the rig and the numbers that would reopen it.**

The entry's premise is measured wrong. On the 22 walks of the tutorial rig the disagreement between
the caret and what the thing then lands is almost all **her own turns**, not the things' courses:
put her real course into the projection and the car accident's error goes from 58.9 points to 0.0,
the pigeon flock's from 24.8 to 8.0, the charging dog's from 13.1 to 1.9; put the thing's real course
and real rate in instead and they stay at 58.9, 24.7 and 12.3. The rig's route turns at corners
(five seconds of walking is 460 px, a block 256 px), so its walks break the caret's own premise, "if
she keeps doing what she is doing", on nearly every tick: only 11% of the measured thing-ticks have
her real course within 16 px of her straight line. A projection of her that knows her turns would
overturn the player's words (it is no longer "keeps doing"), and no course model of the things can
see a turn she has not made.

## 2. What was measured

**Probe.** `tests/probes/curly_puffin_sight.gd` at origin/main `15a22b8159487f07b681294f9c00cef7e203adb6`,
in a detached checkout, with `probe-opus/probe-geo.patch.txt` applied by `git apply` (the
lilac-hare instrumentation of `docs/evidence/lilac-hare-caret-plans-2026-12-07/built/`, plus a
decomposition), never committed. Per tick it snapshots every event (place, axis, caret velocity,
live and present rate, its birds, `landed_ever()`); five seconds later it works out the thing's
whole projected landing again six ways, walls left out: **as built** (both straight, its live rate
held), **her real course**, **its real course**, **its real course and real live rate**, **both
real**, and **both real at the rate it really had**, which is the check against what it really
landed in those five seconds (`landed_ever()` at the end less at the start, since `landed()`
freezes with a finished event's clock). **Commands:** `ZZ_DAYS=<day> tools/test.sh
probes/curly_puffin_sight.gd` for days 1, 5, 8 and 11 (six seeds, the crowd on, the ticks of a
crying baby left out), the `ZG` lines kept as `probe-opus/zg-day<day>.txt`, read by `node
probe-opus/analyze-geo.js zg-day1.txt zg-day5.txt zg-day8.txt zg-day11.txt` (`probe-opus/analysis.txt`).
**Check:** the last variant matches what landed within 1.7 points mean on every row but the alley
robbery (21.5, walls inside the alley the probe leaves out); the as-built variant less the present
rate matches the game's own gross within 0.45 mean.

**The figures** (ticks before the thing lands on her, present rate under 0.5 a second, any figure 5
or more; mean absolute difference between the projected landing and what landed, points over five
seconds, before the decay):

| Row | Ticks | As built | Her real course | Its real course and rate | Both real |
|---|---|---|---|---|---|
| car accident | 390 | 58.9 | 0.0 | 58.9 | 0.0 |
| loudspeaker | 266 | 25.7 | 0.9 | 27.3 | 2.0 |
| leaf blower | 615 | 17.0 | 1.5 | 16.8 | 1.3 |
| pigeon flock | 482 | 24.8 | 8.0 | 24.7 | 5.8 |
| man shouting (`homeless_yeller`) | 2004 | 11.5 | 6.1 | 10.7 | 3.0 |
| charging dog | 131 | 13.1 | 1.9 | 12.3 | 1.1 |
| police patrol | 56 | 10.9 | 7.1 | 9.8 | 4.8 |
| loose dog | 85 | 10.9 | 9.2 | 5.7 | 5.8 |
| cat dash | 67 | 10.8 | 7.4 | 2.9 | 0.1 |

**Before a heavy landing.** 23 things landed 40 or more in some five seconds (15 men shouting, 6
flocks, 1 charging dog, 1 loudspeaker). The projected gain reached 40 in the six seconds before that
window for **3** as built, **3** with the thing's real course and rate, **9** with her real course and
**10** with both. The three flocks with no caret read 0.0 to 4.1 as built and 43.9 to 49.1 with her
real course: she turned the corner into them.

**Where she really walked straight** (her real course within 16 px of the straight line for the
whole five seconds; 1,491 of 13,553 lines), the thing's own course is what is left: the man shouting
6.2 as built against 4.4 with his course, the loose dog 8.4 against 6.5, the flock 8.9 high under
every course (its rate, section 8). No pursuer, police patrol or car accident falls in a straight
stretch, so **the tutorial walk cannot measure a thing following a mother who keeps walking**; that
rig is section 7's, and is needed only if the course model is reopened.

## 3. What is built

**One doc paragraph, no code, no test.** The cues skill's `references/halo-and-projection.md`, the
last bullet of "The amber caret moves her too" ("What it does not fix is the projection's
geometry ..."), says the caret reads low on a thing that turns toward her or stays with her. It
becomes, in substance:

> **She is projected straight on, because the caret is what she gets if she keeps doing what she
> is doing** (PLAYTEST-115 7). Where she turns, the rim then reports a walk the caret was not asked about: a wreck down
> the street she turns out of reads high, a flock or the man shouting round the corner she turns
> into reads low, and the two cues each say a true thing. Measured on the tutorial walk, her turns
> are nearly all of the disagreement and the things' own courses a few points; the record tall-otter
> holds the figures and the rig a course model of the things would be measured on.

**Checks:** `tools/lint.sh` (a governed doc). **The queue and the record** are the orchestrator's:
the entry tall-otter leaves the queue resolved by this paragraph, and its record holds section 2's
figures, the forks, what was rejected and what reopens it; the evidence (this folder's
`probe-opus/`) is copied under `docs/evidence/tall-otter-caret-plans-<date>/` as **verify** says.

## 4. The car accident off her route: a played walk, or not

**A played walk is needed to judge whether it reads as a warning or as noise, and nothing else
needs one.** The numbers settle that it is not a projection error: with her real course the wreck's
projection equals what landed (0.0 against 0.0 on all 390 ticks), and with her straight course its
field is really ahead of her, so each amber caret on a wreck is a true statement about going straight
on. No rig can say whether the player meant to go straight on. **My pick: keep it, as a warning.**
The check goes to the player as a review item or a board note (the board's check first): walk a day
with a sealed street off the route and say whether the caret over the wreck read as a warning or as
noise. It does not block the paragraph above.

## 5. Forks, each with my pick; none blocks

- **A course model for the things (the entry's item 1): not built, parked** (section 7). It moves
  0 of the 20 heavy landings with no caret before them into having one, and changes the rows' error
  by -1.6 to +7.9 points (the cat dash 7.9 and the loose dog 5.2 most, rows that land under 40 in
  five seconds; the loudspeaker worse by 1.6). It
  overturns nothing the player said: they asked that the caret and the rim roughly agree when she
  keeps doing what she does.
- **Projecting her along something other than her straight line** (the street she is on, the
  day's route): **not proposed.** It would overturn PLAYTEST-115 7's "if I keep doing what I'm
  doing", so if the Fable planner or the orchestrator wants it, **it goes to the board first**, with
  this cost: a caret that guesses her turns is wrong whenever she does not take the guessed one, and
  the game has no route for her after the tutorial.
- **The probe:** kept as a patch in the evidence (`probe-geo.patch.txt`), as lilac-hare kept its
  own, not parked as a new probe file; the alternative is a parked `tests/probes/` copy.

## 6. Rejected

- **The entry's course model as written** (pursuit steering, the flock's birds, the route's path):
  measured, its share of the error is small and, for every pursuer, mostly hidden: each pursuer
  in the catalogue carries a lethal spec, so once its course reaches her `caret_strength()` shows the
  doubled red caret before it asks the amber one.
- **Counting a wreck's caret followed by a rim of 0.0 as an error**: section 4.
- **Projecting her own turns**: section 5.

## 7. What would reopen the course model, and how it is measured then

**Reopened if** the player reports a thing that followed her while she walked straight on and came
with no caret, or the dedicated rig below shows a row's thing-course error over 10 points mean.
**The rig:** a probe on a generated city, her walking straight at `Tuning.WALK_SPEED` down a long
street with the real `Baby`, one real instance of a row at a time met the way the game meets it
(the loose dog sent down her line, `PendingWarning.down_her_line()`; the man shouting pacing on her
sidewalk, met and overtaken; the police patrol sent ahead at a heat where it investigates; the
charging dog placed waiting on her street; the flock on her sidewalk, walked through and beside),
six seeds each, with this probe's decomposition. **Before and after:** per row the mean absolute
difference of the as-built and the modelled projection to what landed, the seconds of amber caret,
and for every heavy landing whether a caret came before it and how far ahead; a model is kept only
where it closes the gap without a caret that nothing then lands on.

## 8. Found, outside this entry (for the orchestrator to file or drop)

**The live rate reads high on things still in a telegraph or a quiet notice.** "Both real" against
"both real at the rate it really had" is the caret's live rate (`caret_intensity_over_horizon()`,
which undoes the damping of a thing still in its telegraph or notice) against what the thing then
put out: the dog walker 6.4 against 0.6 signed, the pigeon flock 5.7 against 0.9, the police patrol
4.8 against 0.3 (all ticks). A thing whose telegraph ends inside the horizon, or a flock she passes
without its noticing her, is projected live for the whole five seconds. The telegraph's end is on the
thing's own clock, so a projection that damps the samples before it would be exact; it is the rate's
timeline, not the geometry, and its own question.
