# Critique of the Opus plan, by the Fable planner: tall-otter, the caret's projection geometry

Read whole: `plan-opus.md`, `probe-opus/analysis.txt`, `analyze-geo.js`, `probe-geo.patch.txt` and
the head of the `zg-day*.txt` lines. New evidence for this critique is in `probe-fable/`:
`ghost-compare.txt` (the same 22 walks with finished things kept and retired, tick by tick) and
`lilac-hare-analyzer-retired-vs-not.txt` (lilac-hare's own analyzer on both).

The two plans agree on the answer: no course model, nothing under `src/`, the cues reference's
sentence corrected, the cause is her own turns. What follows is where they differ.

## Where Opus is right and I change my plan

1. **Its decomposition is the better proof and goes in the record ahead of my split.** Putting her
   real course into the projection takes the wreck's error from 58.9 to 0.0 and the flock's from 24.8
   to 8.0, while the thing's real course and rate leave them at 58.9 and 24.7. My split by how far
   she strayed says the same thing less directly. Its straight stretches agree with mine: the man
   shouting 6.2 as built on 308 ticks (mine 6.1 on 474), and my straight-walk rig 8.2.
2. **Its paragraph for the cues reference is the base text.** I add one sentence to it: the
   agreement is measured only where she keeps her line, on a rig that retires the finished.
3. **The probe gets the retirement step in this build** (my fork 3 said no; see (a)).
4. **Its side finding goes in the record** (my plan had only the flock's fade; see (d)).
5. **Its reopen conditions are kept**, with one change: the rig it defers already exists and has
   run, so the record states the result instead of a threshold to test later (see (c)).

## Where Opus is wrong, with the evidence

1. **"23 things landed 40 or more ... a caret before 3" is not a count of rims without a caret,
   and three of its "no caret" flocks had the game's amber caret.** Two faults in
   `analyze-geo.js`'s last block:
   - It counts what landed before the decay (`landed_ever()` over five seconds). The rim is full
     red at a net of 40. Its 15 men shouting land 40.0 to 41.5 in five seconds, which from a calm bar
     is a rim near 10 to 30: with the finished retired no man shouting reaches a full-red rim in the
     22 walks, and on the straight rig his rim tops at 31.3 in 136 walks.
   - It looks for the gain in the six seconds before the first five-second window that lands 40
     *begins*, which is up to five seconds before the landing itself. The flocks it lists with a
     top gain of 4.1, 0.0 and 4.1 (day 5 seed 4431, day 8 seeds 5152 and 4431) carried the game's
     amber caret from 7.4, 9.5 and 8.8 s and their rims went full red at 11.9, 12.9 and 13.3 s
     (`probe-fable/geometry-retired.txt`): the caret was first by 3.4 to 4.5 s, once she had turned
     toward them.
   The figure for the record is the one on the rim the player sees, retired: **5 rims reach full
   red, 3 with the amber caret first, 2 without**. Its conclusion (a course model for the things
   moves none of them) holds a fortiori.
2. **The rig where things follow her was the question, and Opus did not run it.** Section 2 ends by
   saying the tutorial walk cannot measure a thing following a mother who keeps walking, and section
   7 leaves that rig for a reopening. So its rejection of the course model for the pursuers, the
   patrol car and the loose dog rests on argument (a pursuer's doubled red caret overrides amber).
   The argument is right; `probe-fable/follow-summary.txt` measures it: the waiting charging dog's
   doubled red caret is up 1.75 to 3.75 s before it catches her and its rim tops at 12.5; the patrol
   car's projected landing is within 1.1 points; the loose dog's whole pass projects 25.9, under the
   40 an amber caret needs. Against Opus's own reopen threshold (a thing-course error over 10 points
   mean) the rows read 8.2 (the man shouting), 7.7 (the loose dog), 4.2 (the charging dog), 0.4 (the
   patrol car), 2.4 (the wreck); the flock's 11.8 is its rate, not its course.
3. **"The telegraph's end is on the thing's own clock, so a projection that damps the samples
   before it would be exact"** holds for a telegraph already running. It does not hold for the
   flock that waits: its warning starts when she comes within 150 px, which is on her course, and
   most of its over-read is the burst fading after that (see (d)).

Opus's own figures do not need the retirement fix: it measures what landed from `landed_ever()`,
which does not freeze, a finished thing projects nothing in its snapshots, and it cites no rim.

## (a) The probe never retires finished things

**True, and it reproduces the merged figures exactly.** `tests/probes/curly_puffin_sight.gd`'s tick
calls `EventManager.step_what_is_ahead()` and `step_the_encounters()` and never
`step_the_repeats()`, which the game's tick runs first and which takes each finished instance out
(`EventStreaming.retire_finished()`). A finished instance's clock stops, so its five-second ledger
(`landed()`) stays at its last value; the unpatched probe sums `landed()` over every candidate (its
lines 743 to 755), so the ledger also sits in the total the decay is shared over and raises every
other rim. With one line added (`ZZ_RETIRE=1` in `probe-fable/probe-geometry.patch.txt`):

| On the 22 walks | finished kept (the probe as it is) | retired as the game does |
|---|---|---|
| thing-ticks with a rim of 5 or more from a thing that landed nothing in the last 5 s | 4470 (days 5, 8, 11; none on day 1) | 0 |
| thing-ticks at a full-red rim | 470 (293 of them from finished things) | 139 |
| things whose rim reaches full red, and of them with no caret first | 8, 5 | 5, 2 |
| things that go amber by day, and amber ticks | 0, 11, 13, 1; 164, 206, 22 | the same |
| the caret's net on every tick where a thing lands | | identical (largest difference 0.00) |
| day 1, every figure | | identical (491 landing ticks) |
| rim on ticks where the thing really lands, days 5, 8, 11 | 1.3, 2.2, 2.3 higher on average, up to 20.2 | |

The first row is `ghost-compare.txt`'s count by the thing's own printed rate; my plan's 4522 is the
same thing counted by `geometry.js`'s rule (under 0.5 landed in the window). The 470 and the 8 and 5
are the lilac-hare record's own numbers, reproduced to the unit by its own analyzer on my
not-retired run.

**What it changes in the merged records.**

- **lilac-hare** (`docs/decisions/2026-12-07-lilac-hare.md`, the caret from a calm bar). Its claim
  stands: it is about the caret's net (unchanged on every tick) and the day-1 dog walker (day 1 is
  identical). What changes is its last section and the rim columns of
  `built/day{5,8,11}-*-analysis.txt`:
  - "5 of the 8 rims that reached full red had no caret" is 2 of 5.
  - "no caret stands on any of the 470 full-red thing-ticks" is 139 ticks; the sentence still
    holds, since the retired ticks are among the 470 and the caret's net is the same.
  - "reads low by 10 to 40" on the things that converge is mostly the frozen ledgers. Signed
    difference to the rim five seconds on, not yet on her, kept then retired: the loose dog -23.7,
    -19.9, -10.7 (555, 1080, 868 ticks) becomes +0.7, +11.7, +6.9 (10, 14, 11 ticks); the pigeon
    flock -16.8, -27.9, -32.0 becomes +4.1, +4.5, +23.0; the man shouting -2.5, -3.0, -9.8 becomes
    -0.5, +0.7, -4.5. The charging dog (-13.5 to -11.0 on day 8, 30 ticks) and the patrol car (-24.7 to
    -22.8 on day 8, 20 ticks) stay low. The wreck's +44.8 to +51.3 is unchanged.
  - The all-things figure flips sign: -7.2, -8.7, -11.8 becomes +17.2, +15.7, +9.1 on a fifth to
    two fifths of the ticks (2569, 2625, 1528 become 642, 1034, 304). On the scripted route the caret reads high against the rim, not low.
  - Its "does not improve on busy days (16.7 against 15.7, 22.8 against 21.4)" rests on those tick
    sets. I did not recompute the before-build side; the decision it supported was made on day 1.
  - Top rims quoted from it: the charging dog 39.9 is 29.5, the patrol car 29.3 is 26.9, the loose
    dog's 26.6 to 33.3 is 25.8 or under 25, the day-5 flock on seed 5152 at 49.4 is 28.6 (it was
    full red only as a finished thing).
- **bouncy-walrus** (`docs/decisions/2026-12-07-bouncy-walrus.md`, a rim shows the noise that
  landed). Its claim and every figure it names hold: the dog walker's 17.4 and the stills are day 1
  (identical); the calm-bar flock passes read 57.3 and 42.2 retired as recorded, since they come
  before anything has finished. Its probe edit prints a line only for a drawn rim, so a finished
  thing's frozen ledger is mostly not printed, but the shared total still lifts the others on day
  8: in `summary-after.txt` the charging dog's top net 39.9 is 29.5 retired and the patrol car's
  29.3 is 26.9, and the day-8 part of "21 pairs reached half strength before and 46 after" is not
  recomputed (it needs that edit rerun with the step, and the old `baby.gd` for its before). Day 2
  and the bare walks I did not run; the record says they agree with day 1's.

**Does the probe get the fix in this build: yes.** I change my pick. The unpatched probe computes a
rim's net from those ledgers itself, and three edits in a row inherited the fault, so the next one
would too. The build adds `_events.step_the_repeats(CurlyPuffinSight.STEP)` first in its tick, as
the game's tick has it, with the header saying so; the check is the unpatched probe's output before
and after the line, expected identical on days 1 and 2 (if it is not, the curly-puffin record gets
the same pointer). `tests/probes/sunny_tapir_sight_two.gd` and `dotted_hare_glow_cross.gd` step the
same two calls and net their rims from `landed()` the same way: pick, the same line in the same
pull request where their output on their recorded days does not change, otherwise named to the
orchestrator. The merged records are not rewritten: the tall-otter record states the corrections
above, the lilac-hare and bouncy-walrus records get one pointing sentence each, and both evidence
READMEs get the limit.

## (b) A played walk for the wreck's caret

**Not needed, and not a review item. This stays disagreed.** Opus and I agree on the facts (a true
statement about going straight on; my rig adds that walked into, the amber caret leads the full-red
rim by 5.2 s with a top net of 66.6 against a top rim of 66.0) and on the pick (keep it). Opus puts
the judgement to the player as a review item or a board note. The player's recorded words already
answer it: the statement of 2026-09-20 that `tests/test_event_carets.gd` holds
(`_test_walking_toward_a_stationary_thing_earns_a_caret`) overturned their own earlier wish for no
caret when walking into a car from the side, on the ground that the caret is the net gain of
carrying on (the suite's comment quotes it; PLAYTEST-115 7 is the same rule). An open point their words answer is not put back to them. What reopens it is the
player saying, in any playtest, that the mark over a wreck down a street they were leaving was noise;
the record says so in one sentence.

## (c) The straight-walk probe: in the tree

**In the tree; Opus's decomposition stays a patch.** The two are different kinds of file. Opus's is
260 lines of temporary code inside another probe, and a patch in the evidence is right for it, as
lilac-hare did. `tests/probes/tall_otter_follow.gd` is a standalone file of 160 lines that runs in
about a minute, and it is the measurement both plans' reopen conditions name: Opus's section 7
describes it as still to be built. Kept as a patch it is the same file hidden from the next change
to the projection. The cost is real and small: whoever changes `EventInstance.setup()`,
`WhereSheIs` or `ExcitementSource.projected_series()` keeps it parsing.

Its limits against the rig Opus describes: open ground (no walls, no crowd), the bar stepped in the
probe by the baby's rule and not by `Baby`, one start per case and not six seeds, the patrol car on
a straight route and not investigating. None of them bears on the decision. If the course model is
ever reopened, Opus's generated-city rig with its decomposition is the stronger instrument and the
record should say that.

## (d) The rate reads high in a warning phase or for a flock that never notices her

**It survives the retirement fix; it is not an entry.**

- **Survives:** Opus measures it from `landed_ever()` and from rates in its snapshots, neither of
  which a frozen ledger touches. My straight rig shows the flock's share independently: its
  projected landing is over what landed at every offset it lands at (10.3, 13.5, 15.4 and 7.6 at
  0, 30, 60 and 100 px off its middle, never under).
- **What it is:** the projection reads `EventInstance.caret_intensity_over_horizon()`, which undoes
  the damping of a warning or a quiet wait on purpose; its comment says that without it a cyclist
  ridden at her through its 2 s warning reads at 15% the whole time and the projection
  under-counts the approach. That is what puts the flock's caret up before she sets it off. The
  over-read is the part of the horizon before the thing is live and, for the flock, the 4 s burst
  fading. The flock she passes without its noticing her is harmless: at 140 px off it projects 0.0,
  at 100 px 11.9 with no caret.
- **Why not an entry:** it is on the careful side, at most 18 points before the decay, and it
  produces no caret that nothing follows: in 170 straight walks no amber caret is followed by a rim
  under 30 (the nearest is the flock 30 px off, caret 48.9, rim 37.0). An exact timeline for the
  waiting flock needs the projection to work out when her course sets it off, which is a model of
  the kind this design declines. And an entry the planners proposed unasked is how tall-otter came
  to be. It goes in the tall-otter record with Opus's three figures and mine, and comes back when
  the follow probe's column of amber carets with no rim of 30 after them is above zero, or the
  player reports a caret nothing followed.

## What remains disagreed

1. **(b)**: a review item or board note for the wreck's caret (Opus) or none, because the player's
   words answer it (mine).
2. **The heavy-landing figure in the record**: Opus's 3 of 23 before the decay, or the rim's 3 of 5
   retired (mine). I would keep Opus's table of six variants and drop its last block.
3. **(c)** and **(d)** only if Opus, having seen the rig's output, still wants the straight-walk
   probe as a patch or the rate finding filed.

Nothing here overturns the player's words, so nothing goes to the board. The two options that
would (projecting her along her route; counting what a thing already lands) are rejected by both
plans.
