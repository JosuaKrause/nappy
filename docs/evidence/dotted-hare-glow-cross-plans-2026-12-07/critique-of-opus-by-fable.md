# Critique of the Opus planner's plan, by the Fable planner

2026-12-07. Read whole: `plan-opus.md`, its probe `probe/zz_glow_cross_game.gd.txt` (diffed against
mine) and its outputs. One more engine run was made for this critique, in a detached checkout since
removed: `probe-fable/reconcile-focus-both.txt` (my probe, with and without the start position
handed to the day's planning, on 73 seeds, 292 walks; the script is
`probe-fable/dotted_hare_glow_first_reconcile.gd.txt`).

The two plans agree on the core: the measurement is done, the cross half gets a second once-a-run
count in the hint ledger, the follow-up is the whole cross text, it may come on a later day, the
plain line is not held back, nothing goes to the board.

## 1. Where it is right, and what I change in my plan

1. **The bookkeeping: one id per text.** Its rule records `glow_line` for the plain text and
   `glow_line_cross` for the cross text, and lets the plain text go up only while both have their
   show left. Mine named the ids for what is taught and recorded two on one showing. Every case comes
   out the same (cross first: one line; plain first: the cross text still owed; a cut line gives back
   what it counted; a save from before the build hears the cross text once more), and its form needs
   one remembered id (`_glow_id`) where mine needs a list. I take its form.
2. **The start position.** Its probe hands `EventManager.start_day()` her doorstep, as
   `DayDirector._plan_the_walk()` does; mine left the default. The parked probe does it its way
   (section 3 says what the difference changes: nothing she meets, on 146 walks).
3. **The rate on the route's line.** My "1 in 150" was a small sample's low draw. The figure to use is
   the pooled one, 9 of 450 (2.0 %), and my section 2 ("the gap as filed does not matter") softens to
   its "a little": it is small, not negligible.
4. **`docs/EVENTS.md` is named** (the thought bubble row's sentence that the glow's line "is said once a
   run, counted in the hint ledger under its own id"); mine left it to a search. And the cues skill
   states no count, as it says (I read lines 204 to 216): not touched.
5. **Its tests 2 and 7**: the seed-4400 shape played through `HudLines`, and a ledger restored with
   `glow_line` spent and `glow_line_cross` not (a save from before the build). Both go into the joint list.
6. **A leaf blower can be the stray thing** (its seed 1279), not only a man shouting.

## 2. Where it is wrong, with evidence

1. **`src/ui/texts.gd` is touched.** The plan lists it under "not touched". The comment over the two
   constants (lines 140 to 142) reads "The glow's line, said on the teaching line once a run when a
   thing a thought has named wears its rim"; after the build that sentence is untrue, and a comment is
   held to the present tense like a doc.
2. **The seconds of the second line.** The plan expects the cross text "at 6.4 or 7.0 s, as in the
   other 292", "2.0 s after the dog walker's thought", and at 6.4 s on seed 4400. Its own `SUMMARY`
   lines put the line at 6.3 or 6.9 s on 282 of the 292 (1.9 s after his thought at 4.4 or 5.0 s; 6.4 and
   7.0 are the old plan's predictions, not the probe's figures). And two of its eight are not like the
   others: on seeds 1266 and 1279 his thought goes up at 9.4 s (`first cross thought 9.4 dog_walker`),
   and my second `HudLines` on those seeds puts the cross moment at 11.0 s, 9 px from him, released by
   the thought being obsolete. The numbers the build reports should read: 6.3 or 6.9 s on six of the
   eight and on 4400, 11.0 s on two. That all eight get the cross text is confirmed: my run finds a
   cross moment after the plain line on each of its eight seeds and its two near misses.
3. **The parked probe's seeds as a constant of 301.** Its sweep held the one engine for half an hour
   (the process had run 29 min 56 s when I looked, and my 150 seeds took 701 s). A probe that costs
   that on every run by name will not be run. The default should be the named seeds (4400, the nine
   lost, the three near misses), with the range given on the command line or the environment as both
   scratch probes take it.
4. **The cost is stated for day 1 only.** "The fix changes nothing in the other 292 walks or in any
   crossing walk" holds on day 1. Over a run, its own rule's larger effect is on the crossing walks: 267
   of its 300 (and 132 of my 150) spend `glow_line` on the plain text, and each of those runs is now
   owed the cross text on a later day. The plan says so under "what a player hears then" and leaves it
   out of "does it matter", the cost and the numbers. The joint plan should say plainly that this is
   where the rule mostly acts, that it is at most one more 3 s line a run, and that its rate on later
   days is not measured (both probes walk day 1).
5. **Its crossing table counts two refunded flashes as "plain line said".** On seeds 1176 and 1273 the
   crossing walk's line stands 0.1 s (`0.1 s of rim under it`), is refunded, and no later thought can
   raise it (their `SHOWS` hold no further cross, between or keep-away thought). By the ledger those
   runs have heard nothing: 267 plain and 29 not said, not 269 and 27.
6. **The 27 crossing walks with no line are in its table and not in its text.** Section 5 below.

Smaller: its tests 1, 3 and 5 assert which ids the ledger holds spent. The suite already reads the
ledger through its methods, so this is allowed; the checks that carry the rule are the ones on what
is said next, and each of the three should end on one.

## 3. (a) The two measurements, reconciled

**They are the same measurement on different seeds.** The probes differ in two things: the seeds
(mine 1 to 150, its 1000 to 1299), and the start position handed to the day's planning (its, as the
game; mine, none). I ran mine both ways on its seeds 1000 to 1039, its eight lost seeds and its two
near misses:

- on those 98 walks my `GLOWLINE` line is its `GLOWLINE` line, character for character, with the start
  position and without;
- on all 146 walks run both ways (those, and 24 of my own seeds), the line, the thoughts shown and
  every moment are identical with and without the start position. The day's plan does differ (its
  count at dawn on every walk, and at the end on 131), in places she does not come to.

So the difference in the rate is the draw. **What counts as lost is the same in both**: the run's
counted line on the route's line is the plain text; a line refunded under 1.0 s is not counted (its
1176 and 1273, my 16).

| Day 1, 450 game seeds, pooled | Count |
|---|---|
| The route's line: the run's line is the cross text | 441 |
| The route's line: the plain text, the cross half lost | 9 (2.0 %; its 8 of 300, my 1 of 150), plus 3 near misses whose 0.1 s line is refunded |
| The crossing walk: the cross text | 6 (1.3 %) |
| The crossing walk: the plain text | 399 (89 %) |
| The crossing walk: nothing said | 45 (10 %): 42 with no moment, 3 whose 0.1 s line was refunded |

The coordinator's two crossing figures do not conflict: its "4 of 300 hear the cross half" and my
"132 of 150 hear the plain text" are two rows of this table.

## 4. (b) The second count, settled

- **When.** At the first cross moment of the run at which the cross text has not been said: the same
  day or any later one. Both plans pick this; neither holds it to day 1.
- **Crossed or not.** Only while a cross thought stands, its fade not begun, and its thing wears a
  rim: she has not crossed and her words have stood 2.0 s, or the thought is in its obsolete second
  (its seed 1129 and my 27, at 11.1 s, on the crossing walk). **Never after the thought is down**:
  its fork d is rejected by both of us, and the data adds a reason to its two. On the crossing walk the
  dog walker's rim is drawn at 9.7 to 11.6 s, after his thought came down at 8.4 s, and on 127 of my
  150 crossing walks the cross-the-street thought ("The sidewalk is blocked. Let's cross the street.")
  stands during those seconds. That is a thought that asks a move, which takes the line from the
  glow's line, so the moment fork d wants is mostly not free.
- **The text.** The whole cross text, both sentences; no third string.
- **Closing with the number.** Not a fork for the board and not our pick. It is named once in the
  plan, under the picks open to overturn, as what overturning the second count returns to (today's
  rule, and the entry closed with the table above), because the entry itself offered that ending and
  the pick adds a line where inbox #2040 in dappled-hawk asks for care.

## 5. (c) The crossing walks with no glow line on day 1

**It is real**: 15 of my 150 and 27 of its 300, 42 of 450 (9.3 %), the same share in two disjoint
samples. On my 15 seeds the route's line has no moment at a man shouting either (the line is said
at the dog walker), so it is the seed, not the walk. The reconcile run lists the day's plans of the
man shouting's row (`homeless_yeller`) with the ones on the lesson's street (lesson 6, timing the
man shouting, the last street before the park):

- **On 11 of the 15 no man shouting stands on the lesson's street at all** (seeds 8, 20, 24, 28, 34,
  35, 60, 77, 84, 85, 116; also its 1035, the one seed of its 27 in my run). On every control seed (1
  to 7, 16, 44) and on nine of its ten lost and near-miss seeds one does. The lesson's row is not
  placed; which rule of the dawn refuses it is not measured.
- **On 4 he stands there and no thought names him when she reaches him**, because the thought about a
  thing is shown once a run for its row (`walk_wide/homeless_yeller` in the ledger) and that show is
  already spent: on seeds 63, 67 and 103 on a first sight of him from the street before, sorted *not
  that way* (10.9 to 13.0 s on the route's line), and on seed 38 on a stray man shouting near the
  doorstep (4.3 s). His rim is then drawn for 4.7 to 7.1 s with no cloud, and the glow's line, which
  needs a standing thought, has nothing to hold on to.

**It does not belong to this design.** Both causes sit upstream of `HudLines` (the tutorial's dawn
placement, and the once-a-row count of the thought at sight), both also cost the lesson its own
thought ("Loud in bursts. Let's pass between them."), which is a larger loss than the glow's line,
and the second count neither worsens nor mends it. It is a new entry, filed by the orchestrator with
this section's figures; the joint plan names it under "what waits" and builds nothing for it.

## 6. What remains disagreed

Nothing on the rule. Four points for round 1, none of them a fork for the player:

1. `src/ui/texts.gd`'s comment is in the build's files (2.1).
2. The parked probe: one probe, its seeding, a short default list of named seeds, the range by
   argument (2.3); its `HELD` counts by the ledger, a refunded flash counted apart (2.5).
3. The plan states the later-day line as the rule's main effect and its cost, and names "close with
   the number" as the overturn (2.4, section 4).
4. The side finding becomes a new entry (section 5); the Opus planner has not yet said where it
   stands on it.
