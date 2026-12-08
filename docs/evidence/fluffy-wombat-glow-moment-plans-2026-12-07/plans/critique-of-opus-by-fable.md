# Critique of the Opus plan, by Fable

fluffy-wombat, the glow line has no moment on a crossing walk. Read whole: `plan-opus.md`, `probe-opus/`
(`flips-1-150.txt`, `runlog-excerpts.txt`, `verbose-8-63.txt`, the two seed-63 stills). New evidence for this
critique is in `probe-fable/critique-*`: a second detached checkout at `15a22b815` (removed), with Opus's rule
and my count key each behind a scratch switch and a print of every sort **per thing** (instance id), run on 33
seeds: every seed in Opus's flips list and my seeds above 1000.

## Where Opus is right, and what I change

- **Its flip count is the right number to report**, and my plan lacked it: a *not that way* thought said, and
  later a thing of that row passed with no thought, on 13 of 300 walks in seeds 1 to 150. I add it as a
  before/after row, and Opus's probe line `NOTTHATWAY` with it, **keyed by thing, not by row** (below).
- **Day 2 has to be measured, not left to the reviewer.** Opus's test list names day 2's loud car accident, whose
  lesson *is* a *not that way* thought. My key change touches exactly that thought's count, so the probe's
  day switch and day 2's thoughts per walk become part of the build, and Opus's test (the accident stays
  *not that way*) is one I take over.
- **Cause A is read the same way by both**: the unplaced man shouting is the recorded limit, no build.
- **A correction to my own table**, found on the new run: "most thoughts one walk gains: 1" holds in seeds
  1 to 150 only. Seed 1109's crossing walk gains two (two rows gain one each). One a row a run stands.

## Where Opus is wrong, with evidence

**1. Cause B is not one man sorted twice. It is two things of one row.** The probe's `SIGHT` lines name a row,
and `flips-1-150.txt` tallies by row. Read per thing (`critique-opus-flips-per-thing.txt`), of Opus's 33 flips
**30 are another thing of the row**, 326 to 1617 px from the first: all 17 leaf-blower flips, and 12 of the 13
that were said. On seed 63 the man sorted *not that way* stands at (3600,3164), up the street the route turns
off; the man she passes paces the lesson's beat at x=3152, 731 px away. Opus's own two stills show it: in the
first he is the figure at the top right corner, behind her turn; in the second the man with the rim is at the
crosswalk below and left. In none of my 28 printed walks is the lesson's own man ever sorted *not that way*.

**2. So the thought is not false.** The second man stands on a street the route never comes back to (route
ahead 208 to 357 px off him on the said flips, his noise there 0). "Let's not go that way" is true of him.
What is wrong is the silence at the next man, which the row's shared count causes.

**3. Opus's rule, as written, holds nothing back.** Implemented to the letter (the route's line from her to
its end, the rate at the farthest lane of its sidewalk nearest the thing, held when above the walking decay
of 6.0): of **176** *not that way* sorts in the 66 walks, **0** pass the test (highest rate 5.97), and her
thoughts are identical with and without it (347 and 347). The plan's predictions do not come: flips said 13,
predicted 0, measured 13; crossing walks with no moment in 1 to 150 stay 15, predicted 11 (20, 63, 67, 103
do not recover). Not even the 3 flips that are one thing are caught (67 crossing, 110 crossing, 140 line: a
pacing man or her own crossing brings him near later; at first sight the rate is 1.27, 0 and 0).

**4. Its reason against my fix rests on the same misreading.** Fork 2 refuses a second count because it
gives "two contradicting thoughts about one man". On 12 of the 13 it is two men, each thought true of its own.

Small: the said flips are 7 men shouting and 6 leaf blowers, not 6 and 7.

## (a) The two fixes

One symptom (a *not that way* thought, then a lit rim with no thought), not one cause seen twice: Opus puts
it in the sort of one thing, the per-thing prints put it in the count two things share. **Only the count key
belongs, and it goes first and alone.** Measured on the same 33 seeds (`critique-33-seeds-both.txt`): 12 of
Opus's 13 said flips get their passing thought (15's route's-line walk does not: the lesson's man's thought
goes up in the same second), and crossing walks with no moment go from 15 to 3 there (38, 84, 1149), 42 to 30
on the 450. A repaired sort rule would need his pacing beat and the path she will really walk, for 1 said flip
in 300 walks, which the count key already answers (67 crossing: *not that way*, then *keep away*).

Cost in thoughts said. Opus's rule: none, since it changes nothing (as predicted it would have swapped 13
for 13). The count key: 14 more on the 300 walks of seeds 1 to 150 (679 to 684 on the route's line, 827 to
836 crossing), 31 more on these 66 flip-heavy walks. What Opus's objection does get right is how they land:
the two thoughts come back to back (seed 103: *not that way* until 16.6 s, *between* from 16.6 s; seed 63:
half a second apart), about two men who look alike. I keep the fix and want that pair in a burst in the pull
request, open to the player's overturn (inbox #2040 in dappled-hawk).

## (b) The unplaced man shouting, 29 seeds

Agreed, no build. The item is `docs/review/2026-10-24-grassy-beaver-calm-newt.md` (grassy-beaver, the lessons
on day 1's route: five choices open to overturn), whose open choice is the man shouting on lesson (5)'s
crosswalk or on almost no day. Context to add there, as a cost on the "does not stand" side, not a new question:
he is not stood on 29 of 450 seeds (the calm rule on every tile on 22, mostly the route's-line rule on 7); on
those days a player who crosses when the dog walker's thought says so also gets no glow line on day 1 (in
play: seed 28 mine, seed 8 Opus's); the line is once a run, so it is a delay, and Opus's note that day 2 has no
rim lasting a second on her route makes it day 3 at the earliest. Opus sends nothing to the board; I add only
this context to the existing question.

## (c) The run-log cue line for the glow line

In this build, on one condition the telemetry skill sets: a new line answers a question open in the queue.
It is in if the pull request leaves the entry's way 1 open as that question (when does a run that missed on
day 1 get the line), which I pick. It is out, a metric, if way 1 is closed here by Opus's probe that carries
the ledger through days 2 to 5. I would not close it that way: this debate shows what the bare probe misses
(it walks through the stall, turns in the tick of the thought, and its by-row lines misled a planner), and
days 3 on have no route for it to walk. Opus's measurement is welcome beside the line, not instead of it.

## (d) The "sidewalk is blocked" thought after the dog walker's cross thought

**Real**: 372 of 450 probe crossing walks, 3 to 6 s after his thought; on every crossing walk of the new run
the market stall is then sorted from 128 px off the route's line, which is her standing on its sidewalk; in
play on seed 28 she stands at the stall under those words, then steps off and is told "Not on the road. Let's
use the crosswalk." **A defect of the sequence, not of a rule**: the *cross* case checks that the far sidewalk
is open only abreast of where he is heard (`SeenThings._crossing_answers()`), and the stall of lesson (2)
stands just past that stretch, so each thought is right alone and together they send her over and back, three
instructions in about 8 s on day 1's first street. **An entry of its own, not this build**, proposed and not
asked for: first a played walk (cross at his thought, stop at the stall; my seed 28 run is a replayed script,
and its thoughts came in another order than the probe's), then the player's choice between where lesson (2)'s
stall stands and a *cross* that needs the far sidewalk open to the next crosswalk, a rule for every day.
Opus's plan does not touch it.

## What remains disagreed

- Whether a second count is too much text (Opus's fork 2). The evidence removes its stated reason; the back
  to back pair is the part still open, and it is the player's eye that settles it.
- The cue line in the build, and way 1 by the probe or by played runs.
- Nothing else: with its rule measured inert, Opus's plan builds no change, and both plans leave cause A alone.
