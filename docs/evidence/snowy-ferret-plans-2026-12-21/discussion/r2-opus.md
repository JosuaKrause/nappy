**The Opus side signs `plan.md`, draft 1, whole, once the six replacements below are in it.** None of them changes a step, the order or who builds what. No further round is needed from this side.

Read against the code at 798427686 and both critiques. New arithmetic: `opus/lights_slow.py`, output in `opus/lights_slow.out.txt` (one car alone, no crowd). No game was run.

## The five lines of "Still disagreed"

| Line | Answer |
|---|---|
| 1. T2 straight after H | **Signed.** My "after the pick" is withdrawn. The count is people for each seen px of street, which the pair does not change. The numbers in 2.4 need a correction (replacement 2); T2 still wins with them |
| 2. "Nearest" by walking before the pick, the generator left alone | **Signed.** It waits for step 1 alone, holds nobody up, and at 0.643 the arrow is wrong in 7 of 24 cities. Replacements 3 and 4 say what it touches today |
| 3. The lights' floor | **Signed in its form, not in its size** (replacement 1). Half a second over two drives at the mean pace is not enough |
| 4. A stand-off by its parts | **Signed.** It is better than my "way in" for the dog: 26 px of catch by distances and 78 px of lunge by speeds give 0.60, 0.35 and 2.05 s at every pair. The naming bound, distances under 0.571 of the speeds, checks (136.5 against 78) |
| 5. The deadly reach round a solid row, whole in seen px, landing with the noise | **Signed.** The firefight checks: 84 px against a stop at 44, so by the share it fails under 0.524. The suite's sentence for the truck needs a change (replacement 5) |

## Replacements

**1. The lights' floor is set by the slowest car (2.1).** Cars drive at 130 to 185 px a second, and one cannot pass another. The draft's floor uses the mean, 157.5. A car at 130 then meets red at nearly every light against the wave, in a corner the player may well pick:

| Speeds, depth | Floor | Her longest wait | Against the wave, a car at 130 | A car at 157.5 |
|---|---|---|---|---|
| 0.643, 416 | draft | 20.7 s | **95% stopped, 10.3 s a light** | 1.0 s |
| | below | 21.6 s | 33%, 3.1 s | 0.7 s |
| 0.4, 320 | draft | 28.7 | **94%, 12.7 s** | 4.2 s |
| | below | 30.6 | 33%, 3.7 s | 0.6 s |
| 0.4, 416 | draft | 31.7 | **93%, 12.3 s** | 3.4 s |
| | below | 33.9 | 33%, 2.9 s | 4.4 s |

At 1, at 0.8, and at 0.643 on blocks 320 deep, both floors give the same cycle, today's 21.3 s among them. The sentence:

> main green = the larger of (side green + two ambers) x 0.540625 / 0.459375 and **one block's drive at the mean pace (the offset) + one block's drive at the slowest car's (`Tuning.CAR_SPEED.x`, 130) + 0.5 s**; cycle = main green + side green + two ambers.

- The heading's "two blocks' drive" becomes "the slowest car's drive to the next light", also in step 3's suite and in section 5.
- The table's cycles and waits become 26.6 and 21.6 s at 0.643 on 416, 35.6 and 30.6 s at 0.4 on 320, 38.9 and 33.9 s at 0.4 on 416.
- Step 3's "told" becomes "up to 20.7 s, 21.6 on blocks 416 deep (30.6 and 33.9 at 0.4)".
- Whether the half second is enough with queues is left to step 3's measurement with a crowd. This answers line 3's question: at 0.4 on 320 the mean car then waits 0.6 s, not 4.2.

**2. The fullness with T2 (2.4 and "Still disagreed" 1).** The draft multiplies the split by 0.77 and leaves out the 1.30 that the new streets add, which 0.77 is there to cancel. The sentence:

> With T2 in, sidewalks running up are **1.26** times as full as today's at 0.643 and **1.48** at 0.4, those running across **0.78** and **0.60**; without it 1.64 and 1.93, and 1.01 and 0.78.

This also makes it agree with step 3's "about a quarter fuller and a fifth emptier".

**3. Step 5 does change today's game a little (2.5, step 5 and section 3's first sentence).** The streets' tiles are not square at 1 and 1: a road of 128 px is tiles of 44, 40 and 44, one of 96 px two of 48, a sidewalk's 40 or 36. A sweep by px therefore differs from one by tiles on the game's own city. The sentences:

> Step 5 is the one step that may change the game at 1 and 1: by px 2 of 799 pairs of calm areas rank differently, and no nearest one in 24 cities (Probe 2). Its suite holds "main's, label for label" on a map of square tiles only, and its description says how often the arrow and a chaser's way differ on the game's city.

**4. Step 5's files and the two thresholds in tiles.** The arrow's sweep is `WalkField`'s own. `CityMap.walk_field_from()` is another sweep, read by the generator and by day 1's wrong-way arrow (`WayToRoute`), which relies on each step being exactly one nearer. The sentences:

> **Files**: `src/world/walk_field.gd`, `src/world/chase_way.gd`, `src/resistance/resistance_director.gd`. `CityMap.walk_field_from()` stays, and with it the wrong-way arrow of day 1, which asks for the way back and compares no places.
> Two readers compare the sweep's length with a count of tiles and are put in px with it: the arrow's hold (`ARROW_HOLD_TILES`, 4, so that it does not flicker between two places) and how stale a chaser's way may get (`ChaseWay.REFRESH_SHARE`, a quarter of his walk, held against tiles she has moved).

**5. The truck's check (step 2).** Walking straight at the truck with the stroller ahead she is stopped at 50 px (28 + 14 + 8), outside its 46, so it does not end her day there today either. It does when she passes close, at 42. The sentence:

> the truck that backs in ends her day at 42 px from its middle, where her own body stops, above it as beside it, at 1 and 0.4;

That she can walk the stroller straight into it and live follows from the rows' numbers and was not played. `EventDef.validate()` counts her own 14 px and not the stroller. It is so on today's streets, belongs to no step here, and is for the orchestrator to file or not.

**6. The lights' line in section 6, "Not verified".** Add:

> Everything in 2.1 is one car alone: a queue's start, and slow cars holding up fast ones, are first seen in step 3.

## The rest, checked

- **The cut: signed.** The noise alone second, a chaser's ranges never before his steps. The numbers check: with ranges by 0.643 and steps still whole, 50.2 px at 130 is 0.39 s.
- **The clock left to T1: signed**, though my critique took the formula. About 110 s of walking at 0.643 fits in 210 and in the curfew's 180, and `--day-length` is there for the rest.
- **The warnings lengthened where the catalogue is made: signed.** `ChargerTiming` reaches the rows that way already. How a 6.5 s warning plays at 16 s (0.4 and 1) is for a run to show.
- **The keys and the pointer: signed**, and in the branch (`Stroller.press_for()`); so is the range from 0.4.
- **Steps 1 to 5, P, and their place among H to T3: signed.**

## Left to the first builds

The pair itself, the far sidewalk nearly silent, the lights with a crowd, the lengthened warnings, and whether step 4 needs its cut in two.
