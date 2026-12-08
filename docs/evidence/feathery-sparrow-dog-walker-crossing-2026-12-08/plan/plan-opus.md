# Lessons (2), (3) and (4) of day 1 with no thought undoing the one before: the Opus plan

Planner: Opus, 2026-12-08. Question: the queue entry feathery-sparrow, "The sidewalk-is-blocked thought sends her back over the street she crossed for the dog walker" (`docs/todo/2026-12-08-feathery-sparrow/` on branch `game-dog-walker-after-stall`, draft PR #2072, its review, its record and evidence), step 2 of the olive-yak joint plan ("Every thought bubble teaches one true lesson", `docs/evidence/olive-yak-thought-bubble-audit-2026-12-08/plan.md` on main).
**The player's words kept:** every bubble teaches one true lesson, and one whose follower undoes it is altered (inbox #2066 in velvet-kestrel, the cues skill's rule); the lessons and their order (gentle-owl #1253): (2) a noise passed wide, the market stall across the street, "Loud, but across the street. We're fine."; (3) the dog walker on her own sidewalk, "That's loud. Let's cross at the crosswalk."; (4) crossing with no cars, where the delivery van shuts the sidewalk the line arrives toward, "The sidewalk is blocked. Let's cross the street."; and (6) the man shouting, timed. (The brief's "(4) the man shouting" is lesson (6) in gentle-owl #1253's numbering. Both are below.) Not too much information at once (inbox #2040 in dappled-hawk).
Evidence: `probe-opus/` beside this file (the patches E1 to E3, every probe output, `tally.js`, which counts each number below from the probe's lines and gives the builder's 450-seed rows exactly).

## What the numbers show: one cause for each failure

Day 1's route (`docs/CITY.md`, "The tutorial's ground") runs along street 0 from the doorstep's corridor, bends at its far junction (j1, a box of 6 by 6 tiles), then goes three streets straight on. The stall stands mid street 0 on the far sidewalk. The dog walker comes up street 1's line sidewalk toward j1 and on along hers. Seed 1: she walks east on row 89, the stall is at (94, 85), and the line turns south at the box x 98 to 103.

1. **Guard alone, 203 walks silent at the stall.** His *cross* goes up at 4.4 to 5.8 s, while the stall is still ahead and the nearest crosswalk is the one behind her at the junction she came onto street 0 by. On seed 1 its stripes are 85 px back. Crossing there lands her on the stall's sidewalk with the stall between her and j1. That is the overlap the olive-yak plan named, and 2a is its cure.
2. **2a's 31 "keep away" straight after "cross" are not geometry.** 2a puts her 12 to 76 px from the stripes when his thought goes up, so she obeys within 0.3 to 0.4 s. The thought goes obsolete before `HintWatch.COUNTED_AFTER_SECONDS` (1.0 s), and `HintWatch._end_early()` then does two things: it refunds the ledger, and it calls `show_given_back()`, which un-spends the thing in `SeenThings`. So the dog walker is offered again, sorted from the far side, and said *keep away* 0.1 s later. On main his thought stands 2.7 to 2.9 s before it goes obsolete, so it is never refunded and none of this happens.
3. **2a's 224 sidewalk-is-blocked thoughts before his are false lessons of their own.** On seed 3 she is at (96, 89) and the body is scaffolding at (105, 89), 290 to 318 px ahead. That is on the street straight on past j1, where her route turns away. `CrossStreetWatcher` looks along `HerWay.straight_on()` through the junction box on every day, although `HerWay`'s header says that on a route day her way is the route's line. Main has 5 such thoughts only because his thought held the bubble at that moment. 2a's later send uncovers them.
4. **2a's 5 "keep away" in place of "cross" are true.** On seeds 27, 1129, 1133, 1266 and 1279 he comes into whole view late (9.5 s on 1129, against 7.1 to 7.8 s elsewhere), or behind another thought, and the guard refuses the crossing because another row's field reaches the far sidewalk (a leaf blower on 1129). Crossing into that noise is no answer: that is the guard's own point.
5. **The stall's "not that way" after his thought comes from a second market stall**, at 13 to 15 s, 2.0 to 6.6 s after his thought has come down. Lesson (2)'s stall is behind her by then. Whether that thought is true is olive-yak step 3's question (the line changes side on street 2, and *not that way* only where that way is open). It does not undo (3).
6. **2a crowds the walk that does not cross.** His thought now comes at the bend, where step 3's *not that way* thoughts are sorted, so on LINE walks a *not that way* starts under 0.5 s after his thought ends on 49 walks (main: 3).

## The design: step 2 is one PR in five parts, on PR #2072's branch

The branch keeps the guard, its tests and the probe's `REACH` line. Its record is rewritten to the five parts.

**(a) 2a, as olive-yak words it.** `TutorialRoute.is_coming_to_lesson()`, going to the park, begins where her steps have passed lesson (2)'s slot by the stall's reach: the middle of street 0 plus 2 tiles (64 px; `probe-opus/E1-...patch` holds the code measured). Test, `tests/test_tutorial_dog_walkers.gd`: he is not sent while the stall's slot is ahead of her by its reach, and when he can be sent a crosswalk lies ahead within the cross case's ten tiles. Mutation: the coming ground from her front step. The fallback (the stall's slot from the arrival box) is struck: its lead test passes, and the move loses the stall's *fine, far* on 28 of 60 walks.
**(b) The guard (2b)**, as built on the branch.
**(c) An obeyed thought keeps its thing spoken for.** `HintWatch._end_early()` still refunds the ledger but no longer calls `show_given_back()`. That call stays only in `_give_back_if_replaced_barely_seen()`, for a thought a higher hint replaces within its first second. `HintWatcher.show_given_back()`'s header says so. An obsolete thought ended because she did what it asked, the thing went, or the thing is behind her, and none of those is "the same moment again". The refund stays, so the walk home's dog walker is still taught (PLAYTEST-05 6). Test, `tests/test_hint_watch.gd`, with its fake watcher counting `show_given_back()`: a thought obsolete within `COUNTED_AFTER_SECONDS` refunds its show and is not given back, and one replaced within it is given back. Mutation: put the call back in `_end_early()`. The test in `tests/test_hint_watchers.gd` that a thought given back is offered again stays as it is.
**(d) The sidewalk-is-blocked thought looks only as far as her way goes on along her street.** On a walk with a route line, while she is within it, `CrossStreetWatcher._shut_ahead_and_open_across()` cuts `HerWay.straight_on()` at the corner where the route's line turns onto a crossing street (a piece of the line more than `ALONG_COSINE` off her street's axis). It uses that length both for the shutting body and for the way across. Where the line only changes side and goes on (lesson (4)'s junction), the line runs within `ALONG_COSINE`, so there is no cut. Off the route, and on days with no route, nothing changes, so it is no tutorial-only aid (merry-wombat #1841): it is the "her way" `HerWay` already describes. **Where the route line comes from:** `SeenThings` already makes the walk's `RouteLine` once (`begin_walk()`). It gains `route_way(at) -> HerWay` (the route's line from her, empty off the route), and `SimulationBuilder` hands `CrossStreetWatcher` the `SeenThings` it hands the three `SeenThingWatcher`s. The cut itself is a pure `HerWay` method, `until_it_turns_off(route: HerWay) -> HerWay`, tested in the suite that holds `HerWay`. Tests in `tests/test_hint_watchers.gd`, using `_route_that_turns_off()` and a route that changes side and goes on:
- a body shutting the sidewalk straight on past the turn asks nothing (mutation: no cut);
- the same body on her street before the turn asks;
- a body shutting the sidewalk straight on where the line changes side and goes on asks (mutation: cut wherever the line leaves her sidewalk; that kills lesson (4)).
**(e) A *not that way* thought rests after another, as a harmless one does.** `SeenThingWatcher.rests_after_another()` is true for the *not that way* case too, so the thought waits `HintWatch.REST_SECONDS` (2.0 s) after another comes down. `SeenThingWatcher`'s own header already says that *not that way* asks no move. Test, `tests/test_hint_watchers.gd`: a *not that way* thing's watcher rests and a *cross* one does not. Mutation: the old line.
**Probe:** `tests/probes/dotted_hare_glow_cross.gd` gains `DOGWALKERSUMMARY`, so these counts are printed rather than counted by hand. It gives walks with his *cross*, *keep away* straight after it, *keep away* in its place, a `cross_street` thought before his, and the next thought after his by case and gap (under 0.5 s / 0.5 to 2 s / over 2 s); `probe-opus/tally.js` is the reference.
**Docs:** docs/EVENTS.md, "What each thought teaches" (the cross-street row and the false-lesson list as they stand after), and the two dog walkers of lesson (3)'s street. The record `docs/decisions/2026-12-08-feathery-sparrow.md` is rewritten, and the entry closes.

## Numbers, 450 seeds (1 to 150 and 1000 to 1299), day 1, before and after

| CROSSING walks | main | guard alone | 2a + guard | + (c) + (d) (E2) | all five (E3, the gate) |
|---|---|---|---|---|---|
| sidewalk-is-blocked back over the street she crossed | 372 | 0 | 0 | 0 | **0** |
| the stall asks first after the crossing | 432 | 203 | 0 | 0 | **0** |
| his *cross* | 450 | 447 | 445 | 445 | **445** (gate: at least 440) |
| his *keep away* straight after his *cross* | 0 | 1 | 31 | 0 | **0** (gate: 0) |
| his *keep away* in place of *cross* | 0 | 3 | 5 | 5 | **5** (gate: at most 5, each listed with the row whose field is on the far sidewalk) |
| a sidewalk-is-blocked thought before his | 5 | 4 | 224 | 0 | **0** (gate: at most main's 5) |
| the stall's *fine, far* | 428 | 428 | 428 | 428 | **428** (gate: unchanged) |
| the stall's *not that way* next after his | 1* | 27 | 40 | 39 | 41, all 2.0 to 6.6 s after (step 3's) |
| *not that way* next after his: under 0.5 s / 0.5 to 2 s / over 2 s | 82/14/15 | 143/90/86 | 0/29/202 | 0/31/203 | **0**/37/221 |
| his noise on her at the stripes (of crossings landed) | | | 6/441 (builder) | 9/441 | 0/441 (plan's limit: 10 of 450) |
| frames holding two texts | 0 | 0 | 0 | 0 | **0** |

*My parser counts 1 on main where the builder's table has 6; every other cell matches the builder's.
LINE walks (she walks at him): *not that way* under 0.5 s after his thought: main 3, guard alone 3, 2a 52, E2 49, **E3 0**. *Not that way* walks by row, CROSSING (leaf blower, cafe tables, stall, pigeons, man shouting): main 180, 65, 31, 16, 14; E3 152, 93, 50, 15, 20. The man shouting's own cases (lesson (6)), CROSSING: main keep away 315, between 103; E3 325, 88; LINE between 315, 99, unchanged. (e) also drops *not that way* thoughts whose moment passes during the rest (LINE leaf blower 166 under E2 to 55). Step 3 judges what is left.
**Not covered by the probe:** lesson (4)'s own thought. The probe's delivery van drives, and main raises `cross_street` on 5 of 450 LINE walks, none of them at lesson (4). (d)'s third test and the game runs hold lesson (4).

## The game, the burst, what the player judges

- **Game runs:** the twelve walks of `game-runs-fable.txt`, at main and at the head, every thought-bubble line. Expected: the stall's *fine, far* (1.1 to 2.1 s) has come down before his *cross* (about 7 to 8 s, against 4.5 to 5.8 s on main); no *keep away* of his; no `cross_street` before his. Then the seven striped-newt walks, scripted again from the probe's new trail, as bursts before and after. Any other difference is reported.
- **Burst:** seed 6, starting before his thought (about 6.5 s) and running through the crossing to the corner of street 1, in the description (**session-captures**).
- **What the player judges (review item):** play day 1 and obey every thought. Does (2)'s cloud come down before the dog walker is in sight? Does (3)'s *cross* land her on an open sidewalk at the corner, with nothing after it saying otherwise? On a walk straight past him, does a *not that way* still crowd in? On street 2, does (4)'s van still say cross?

## Steps of the olive-yak plan that change

- **Step 2:** it gains (c), (d) and (e), the fallback is struck, and the gates are the table's. "Never *keep away* in its place" becomes 0 straight after *cross* and at most 5 in its place, each a true refusal by the guard, listed in the record.
- **Step 3:** (a) no longer carries step 2's cure. It stays for its own cases: lesson (2)'s stall said *not that way* from the doorstep's street (game seeds 5152, 71717 and 5165), and the second stall where the line changes side (the 41 above). Its numbers start from step 2's head.
- **Step 4:** *fine across* is unchanged and is no longer a precondition of step 2.
- **Steps 0, 1, 1b and 5:** unchanged.

## Candidates rejected

- **The guard alone with a designed answer for the stall:** any answer there is a thought after his saying the crossing was wrong. The stall shuts the sidewalk he sent her to, and the ways on are back into his noise or the road.
- **The dog walker on the stall's sidewalk:** he would be across from her, so *fine, far*, which repeats (2), and (3) is lost.
- **The dog walker on another street:** streets 2 and 3 hold (4) and (6), and moving (3) behind (4) breaks the player's order.
- **The stall's slot at the arrival box or the far end:** measured by the builder. *Fine, far* is lost on 28 of 60 walks (arrival box), and with the far end it is lost on 4 and the stall asks on 14 of 30.
- **A different trigger for his thought** (his *cross* only once the crosswalk ahead answers): the same timing as 2a by another mechanism, with him in view and unsorted for 2 to 3 s while she walks at him.
- **Step 3(a)'s *fine, far* as the cure for 2a's re-sort:** it would put a second thought 0.1 s after *cross* (inbox #2040 in dappled-hawk).

## Forks that do not block, with my pick (none overturns the player's words; none goes to the board)

1. **Where (d)'s line comes from.** Pick: `SeenThings.route_way()`, handed in. The alternative, the watcher deriving its own `RouteLine`, derives the same fact twice (**designing-classes**).
2. **The 5 true *keep away*.** Pick: accept, each listed. The alternative is a dawn rule keeping lesson (3)'s far sidewalk out of other rows' fields (a rule like `RouteLineRule`, which keeps rows off the route's line); it would be an entry of its own.
3. **(e) in step 2 or in step 3.** Pick: step 2, because 2a is what moves his thought next to the bend's *not that way* (LINE 3 to 49). The alternative is step 3, accepting the crowding until then.
4. **The ledger refund on an early obeyed thought.** Pick: kept, so the walk home's dog walker is taught (PLAYTEST-05 6). The alternative is to count it, so lesson (3) is taught once a run when she obeys at once.
