# Round 2, Opus: conditions on plan.md (not signed yet)

Read whole: `plan.md`, `fable-probes/r2/` (`gate-build.patch`, `final-experiments.patch`, the queue scripts and the outputs they name). I ran no probe. I sign once the five conditions below are in the plan. Points (3) and (4) need wording only; points (1), (2) and (5) need a gate or a measure.

## (1) The 450-seed build and the gates

**What that build is.** It is `gate-build.patch`, run with `EXP_A1=1 EXP_Y1=1 EXP_N1=1` (`queue-b.sh`). My three cures are in it as I wrote them: `_end_early()` with no `show_given_back()`, the 0.7 cut at a turn onto a crossing street, and *not that way* resting after another thought. The one swap is the wait rule (`EXP_N1`) in place of (g), the pre-empt (`EXP_P1`). The plan says so.

**What the swap can move.** The wait rule keeps *every* thought that rests after another from taking a standing thought's place. That covers *not that way* thoughts and harmless thoughts alike, not only on the five walks the plan names. So in that build it also protected the stall's "Loud, but across the street. We're fine." from being replaced after its first second. Two of the table's rows can therefore move under (g):
- the stall's thought standing 3.8 s or more, 421 of 428;
- his thought within 0.3 s / 0.3 to 1 s / over 1 s of the stall's, 206 / 110 / 112.

**Condition 1.** The gates gain:
- *(1a)* the stall's thought stands 3.8 s or more on at least 400 of 428 walks, each other walk named with the thought that cut it;
- *(1b)* the 0.3 s / 1 s distribution, and the longest unbroken stretch of text (the probe's `TEXT` line), reported against the joint column;
- *(1c)* the five walks the pre-empt cures (seeds 2, 17, 18, 82 and 134) pass the one-second reader.

The plan should also say in one line that every limit is the joint column's, and that the head's re-run with (g) decides. Gate 4's "only the eight seeds above; any other seed is a failure to explain before merging" already does this for the reader. The twelve walks are listed with their causes, as asked.

## (2) The line-follower's 1.25 s window: a wrong lesson to cure, not a fork

A player who follows the drawn line round the corner and crosses after 1.5 s is over the decay on 29 of 29 walks, at 16.2 and 24.3 a second (`t7-walking-reader-*`). A player who stops to read for 2 s is over on 14 of 29, and at 3 s on 29 of 29 (`t7-standing-reader-*`). On day 1, following the drawn line is exactly what she is asked to do. Reading the seven words of "That's loud. Let's cross at the crosswalk." takes about that long by itself. So the commonest player obeys the thought and still walks into his noise. That is the cues rule's "she cannot act on it in the time it gives", and a lesson the player's audit asks to be altered (inbox #2066 in velvet-kestrel).

The window is not the probe's. The probe follows her with play's own camera (`Rig.FollowCamera` set to `AS_IN_PLAY`), so the game will not widen it. The plan's geometry argument is right: he is whole in view at most 180 px away on a street up or down the screen, his field reaches 105 px, and she closes at 124 px a second once she turns toward him. The send cannot buy more time. Only his approach can.

**Condition 2.**
- *(2a)* The gates gain the line-following reader at 1.25, 1.5 and 2.0 s, and the standing reader at 2 s, over 450 seeds, each seed over the decay named.
- *(2b)* Before the build is briefed, one cure is measured on seeds 1 to 30 and then on 450. **Every dog walker's dog stops to look at the pram** when he first comes wholly into her view: the walker stands about 1.5 s, then walks on. It is a behaviour of the row on every day, not of the lesson's dog walker alone (merry-wombat #1841), so **balance** and **events** govern it, and its cost on later days is read from the balance probes. Its gate: the line-following reader at 1.5 s over the decay on at most 5 of 450, with every other gate holding, re-sweeping 6, 7 and 8 tiles since the stop may let him be sent earlier. Its tests: `tests/test_events_catalogue.gd` or the dog walker's own suite holds the stop; mutation: no stop.
- *(2c)* If it fails, or its balance cost is not acceptable, the window goes to the player as a question on the board, with these numbers, the cure tried and the pick (ship the step for its gain over main, where the one-second reader fails 29 of 29). Shipping it as a non-blocking fork narrows what the audit asked.

## (3) His thought 0.3 s after the stall's on 206 of 428 walks

**Accepted, with the reason the plan gives.** The stall's thought has stood its full 4 s, there is never more than one cloud or one line of text on a frame, and nothing is replaced within a fraction of a second, which is what the code cites inbox #2040 in dappled-hawk for (`HintWatch.STAND_SECONDS`). A pause bought by sending him later costs her reading time one for one, and (2) is the scarcer of the two. The code's own rest after another thought (`REST_SECONDS`) protects a harmless thought from following a lesson, not a lesson from following a harmless thought.

**Condition 3.**
- the burst includes one walk with the 0.3 s gap, so the player judges the crowding on the screen;
- the review item's question stays;
- if (2b)'s stop passes, the send tile is chosen again with it for the larger gap at an equal reading window.

## (4) My cut and my cures

In as I wrote them, with matching tests and mutations:
- (d), the obeyed thought stays spoken for;
- (e), the 0.7 cut at a turn onto a crossing street, with lesson (4)'s van test and the 0.9 mutation;
- (f), *not that way* resting after another thought;
- (g), my round-1 pre-empt proposal.

(f) was conditional in my round 1; I accept it unconditionally, since it is the rule the code states for a thought that asks no move, with gate 6 holding it. All the suites the plan names exist on main: `tests/test_her_way.gd`, `tests/test_event_director.gd`, `tests/test_tutorial_route.gd`, `tests/test_tutorial_dog_walkers.gd`, `tests/test_hint_watch.gd`, `tests/test_seen_things.gd` and `tests/test_hint_watchers.gd`.

**Condition 4.** One sentence in (g): a winner that rests after another never takes a standing *not that way*'s place, so (f) and (g) cannot chain two thoughts that ask no move. The experiment already does this; the plan text should say it.

## (5) The olive-yak steps

The changes to steps 2, 3 and 4 are accepted as written.

**Condition 5.**
- Step 2 also lists (2b)'s measure, and (2c)'s question if the stop fails.
- If the stop lands, docs/EVENTS.md's dog walker row says what the stop does in play.
- Step 2's review item is the plan's, replacing olive-yak's "do lessons (2), (3) and (4) read as one thing after another" (the plan's item asks that and more).

Nothing else in the plan overturns the player's words.
