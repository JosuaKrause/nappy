# The time, checked (Opus planner; replaces A1 of r2-opus.md)

Scripts and outputs: `hours.py`, `hours.out`, `days.py`, `days.out` beside this file. Transcripts from 14 December, 00:00 UTC,
to 26 December, 06:00; those of the 12th and 13th are not there. A **unit** is a million fresh tokens; the others are weighed as they are priced
(written to the cache 1.25, read from it 0.1, output 5). How the weekly limit itself counts, I do not know.

## What the check says
- **The orchestrator is right: 8,100 lines a day is no measure of what helpers can write.** I count 1,046 hours in 823 runs of
  builders and fixers and 386 hours in 624 reviews. My builder hours are higher because I put every run there whose description names no
  other work, models and pictures included. On average 3.9 builders were at work side by side, at most 25.
- **About 110 added code lines a builder hour**, by both counts. But in 830 of the 1,046 hours a tool was running, much of it
  Godot, tests and renders, which the Rust builders do not wait for.
- **The trial went much faster:** 4,044 lines in 2.3 builder hours, about 1,750 an hour. It was an easy piece, with one yardstick
  and nothing around it. The real parts lie somewhere between the two, and nobody can say where before stage 0.
- **The weekly limit binds.** It was met on 15 December at 22:14 UTC, and nothing was merged from the 16th to the 18th; and again on 22
  December at 22:36, after about 1,170 units in that week. Work went on after the second time, to about 2,730 units; how, I do
  not know.
- **At the old cost, 25 builders with their reviews use up 1,170 units in about 14 hours.** So the number of builders decides
  little. What a part costs decides.
- Two thirds of a builder's cost is reading its own long conversation again. Small parts, fresh builders and no waiting for
  Godot are what makes the move cheaper.

| 170,000 to 220,000 lines | Builder hours | Units | Weeks at 1,170 units |
|---|---|---|---|
| at the cost of the last twelve days | 1,550 to 2,000 | 5,200 to 6,700 | 4.4 to 5.7 |
| at a third of it (a guess) | 500 to 670 | 1,700 to 2,200 | 1.5 to 1.9 |
| at the trial's cost, its review included | 100 to 130 | 220 to 290 | 0.2 |

## Section 13, the text to put for "How that corrects the range"
- **Two things set the time, and the longer one counts.**
  *The stages one after another* (guessed, in days): stage 0: 2 to 4; step 1: 2 to 4; the player's look: 1 to 3; the wave of
  steps 2 and 3: 3 to 5; steps 4 and 5: 2 to 4; faults that show only in the whole game: 5 to 14. Together 15 to 34 days,
  about two to five weeks.
  *The weekly limit* (counted for the past, guessed for the move): 1.5 to 5.7 weeks for the writing (the table above, copied
  here), and up to half as much again for the faults of the whole game: two to eight and a half weeks.
- **The range told is three to eight weeks.** Three, since both would have to go at their best for two. Eight, since that is about what the
  old cost and the limit as it was met give together.
- **Counted:** the hours, the lines, the tokens, the days on which the limit was met, the trial. **Guessed:** the days of each
  stage, that a ported part costs about a third of what the queue's work did, and the joining.
- **What corrects it:** each part of stage 0 is written down with its lines, its builder hours and its units, reviews included.
  Units a thousand lines, times what is left, over what a week allows, gives the weeks. It is told to the player at the end of stage 0 and
  again at gates 1 and 2, longer or shorter.
- **How many builders at once** follows from it: as many as the rest of the week pays for, and never more than 25 to 30. A wave
  starts after a reset. A builder hands over before its conversation grows long.

## For the player, "How long", the text to put
**How long.** Count on three to eight weeks in which nothing new comes into how the game plays. The writing itself is not what
takes long. What decides is how much the helpers may do in a week: in the last two weeks they reached that limit both times, each time
after about three and a half days. We counted what the work of these two weeks used. How much less the new game needs for each part is a guess.
After the first part of the work, before you see anything, we will have measured it, and we tell you a better figure then.

## One question more for the player (it can take the place of the one on the Mac)
**May the work go on when the week's limit is reached?**
*What it is about.* The helpers have a limit for each week. When it is reached they stand still until Saturday morning.
- *Stand still until Saturday* (our pick, until we know what a part costs): costs nothing more; the move is nearer to eight weeks if
  the parts are dear.
- *Go on for extra money:* the move is shorter. We cannot say how much it would cost before the first parts are measured, and we
  ask you again with that figure.
