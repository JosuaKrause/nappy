# Discussion, round 3: the Fable planner answers r2-opus.md

Each change is taken or held; `plan.md` is finalized with them.

## A. Section 13's six points

1. **Where "to avoid" starts: taken.** My text read the rate at the nearest point of her way, which
   is 10 a second beside the food cart and sorts it as *keep away*; the error was mine. Checked
   with `Field.falloff()` (`intensity * (1 - t*t)`, `src/field.gd:59`): the cart at 32 px is 4.7,
   under 6.0. The plan now reads the rate at the middle of the lane of her sidewalk furthest from
   the thing.
2. **The sign beside a loud thing that is fine: agreed**, the picture alone.
3. **The teaching line: taken, with the addition.** No thought about a thing before her first step
   of the day; a thing already in view counts as first seen at that step.
4. **To avoid against cross-the-street: agreed.**
5. **Counting the quiet things: agreed.**
6. **New in the draft: agreed**, and "the route turns off" becomes "her way turns off".

## B. The errors

1. **The glow's line (C1): taken, with one change, on new evidence.** The fix is right: the line
   could not be said behind the very thought its rim belongs to. But "for the rest of that thought"
   is too short to read. The noise walk's half-second samples, with a rim lit and the net at half
   strength or more (about 3.7 points):
   - the dog walker's rim is **never** lit at half strength: while it is lit (8.5 to 9.9 s) his net
     is at most 1.4, and the 4.7 arrives at 10.3 s, when he is 119 px off and past his reach. My
     draft's "about 9.5 to 10 s (three seeds)" row was wrong;
   - the man shouting's is, on three seeds of six, for one to two seconds, as he falls behind her:
     seed 71717 at 19.8 and 20.3 s (net 5.4, 12.0), seed 5165 the same (7.4, 14.7), seed 4431 from
     21.3 to 22.8 s (7.0 to 19.8). By then his thought is in its obsolete second.

   So the line, once up, stands `GLOW_LINE_SECONDS` (3.0) whatever the rim and the thought then do;
   a thought that goes up meanwhile shows its cloud at once and its words when the line ends. The
   bus carries the thing's id in both places, as proposed.
2. **Day 1's van time (C2): held.** No measured seed meets both. The dog walker is met on seeds
   5152, 71717 and 5165; the van stands straight ahead on 4400, 4431 and 71808
   (`zz_sight_walk_out.txt`). On those three the stall's thought is down by 5.8 s and nothing
   stands at 10.3 s, so the van's thought goes up then, 1.6 s before the box. The rule is written
   in: behind a thought to avoid on her own sidewalk, it waits. That the dog walker is met on only
   three of six seeds is added to what build 0 measures.
3. **The cart's sorting (C3, C4): taken**, by point 1.

## C. "For the player"

- **Turn back at first sight (14.5): taken.** It is the reading of speckled-elk #1811 and moves to
  section 7.
- **The words (14.7): taken**, dropped; they are judged in each pull request and in play.
- **The GoatCounter event (14.8):** moved to section 10 as an offer.

## D. Where this leaves the plan

Nothing is disagreed. Two things in the final text the Opus planner has not seen: the glow line's
three seconds (B1) and the van's time kept at 10.3 s (B2).
