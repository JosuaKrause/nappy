# The dog walker's send in the game's view: Fable's design

For the queue entry feathery-sparrow (the dog walker no longer lands her at the market stall), branch `game-dog-walker-after-stall`, draft PR #2072, against the signed plan `.claude/briefs/designs/dog-walker-stall-rethink/plan.md`. Design only. Everything below was measured on that branch's head in a detached checkout, with two environment-switched edits kept as `fable-probes/experiments.patch` (evidence, not code to ship); every run's output is in `fable-probes/`, its order and times in `fable-probes/queue.log`.

## 1. What differs is where she walks, not the view

**The probe's view is the game's.** On seed 5152 at the send point the probe's camera centre is at y 2848.02 with a margin of 9.6 px; the game's is her y plus 0.03 with the same margin (`senddiag-probe-5152-4400-1108-1001.txt`, `senddiag-game-headless-5152.txt`). Both test the send with the same code: the dog walker's whole footprint (`EventFootprints.footprint_of()`: 82.25 px above his feet for the danger caret, 14.5 px below) must be outside the camera's 640 by 360 view grown by that margin (`VisibleView.placement_view()`). The cameras differ only sideways (the look-ahead is 46 px in the headless game, about 31 px windowed, about 34 px in the probe's model), which does not decide this.

**The probe's walker is not the game's.** She walks the exact middle of her two-tile sidewalk (y 2848.0), and there the top of his footprint at the far end of a street that runs down the screen (3120 - 82.25 = 3037.75) is 0.2 px outside the view's bottom edge (3037.57). The game's scripted walker is 3.2 px nearer the wall (y 2851.2): the edge is at 3040.8, the far end is 3 px in view, the search for a place out of her sight (`PendingWarning.furthest_out_of_sight_along()`, which answers nothing when its first point is in view) answers nothing, and the send is refused every 0.2 s until she has turned onto his street. A player has 18 px of room either side of the middle (a 64 px sidewalk, a 14 px body). A street that runs up the screen has 68 px to spare, because only 14.5 px of him is below his feet; that is why the three failing game runs are all one kind of city.

**How many.** The plan's build with the probe's walker 4 px toward the wall, 450 seeds (`base-lat4-line-seeds-*.txt`): the send is late on 228 walks against 10 on the middle line. Of the 226 cities whose dog-walker street runs down the screen, 222 are late (217 sent at 7.9 s, 5 at 8.1 s, against 4.7 s) and 218 of those for the view alone; his thought is "keep away" on 30 walks against 3, so "cross" is said on 420, under the plan's 440. On seeds 1 to 30 the one-second reader (the probe's walker who crosses his street a second after his thought, `GLOW_MODES=HIS GLOW_REACT=1.0`) is over the walking decay of 6.0 a second on 15 of 15 such walks. The probe at 4 px reproduces the game on seeds 5152, 71717 and 5165: in both she has turned onto his street when he is sent (on seed 5152 her tile is (61, 90) in both; `base-lat4-game-seeds.txt`, `game-headless-base-seed-71717-run-log.txt`).

**The correction to the probe** (`tests/probes/dotted_hare_glow_cross.gd`), the camera model left as it is:
- `GLOW_LATERAL=<px>` moves her off the middle along the stall's street, positive toward the wall (his street's side), the point she lands on from her first crossing left in place and the corner she steps across his street from moved with her. The patch has it; two earlier versions that got those two points wrong are under `fable-probes/corner-not-moved/` and one renamed file, and none of their numbers is used here.
- The `DOGSENT` line gains how many tries were refused since the seven-tile mark, which test refused the last (the view, or the room test `clear_to_send()`), and by how many px the far end was in or out of view at the mark.
- Every gate run is made at three places: the middle, the wall side (+18) and the curb side (-18).
- The game's own check stays the run log's `ahead dog_walker` line (the second he is sent and her tile), kept for day 1 in the game-run files and compared with the probe's `DOGSENT` at +4.

## 2. The send: search his way from the junction corner past the far end

**Pick.** The seven-tile mark, the retry and the view test stay. Going to the park, the search starts in the corner of the junction box at the far end of his street, where his sidewalk runs on two more tiles, instead of at the street's last tile; and it steps 4 px instead of half a tile. So there is always a first point out of her view wherever she walks on her sidewalk, and he is created at the edge of her view as the plan intends, never in it (the no-pop-in rule is untouched: olive-hedgehog #598).

- `src/routes/tutorial_route.gd`: a new answer beside `way_toward_her_along()` (the two points down the middle of the line's sidewalk on a lesson's street, far end first): the point his way may be searched from, the middle of the sidewalk tile on the far side of that corner, on the same row; `Vector2.INF` for a crossing, a route too short, or ground there that is not sidewalk. The route knows its junction boxes; the director must not work the corner out itself (routes are below events).
- `src/events/simulation/event_director.gd`, `_down_the_lessons_street()`: not homeward, search from that point with a new constant, called `LESSON_WALKER_EDGE_STEP` here, the name the builder's (4 px: how near the view's edge he is created, so that the moment he walks into view does not move by up to 0.4 s with where she stands); where the route gives none or the search answers nothing, search from the far end as today. Walking home is unchanged. The comment on the function and on `LESSON_WALKER_SEND_TILES`, and the sentence in `docs/EVENTS.md` on where the first dog walker is created, say so.

**Measured** (the patch: `EXP_BEYOND` tiles past the far end, `EXP_STEP` px), HIS walker, a second to react:

| walker | street up the screen: sent, thought after, reader over | street down the screen: sent, thought after, reader over |
|---|---|---|
| plan's build, middle (30 seeds) | 4.1 s, 1.2 s, 0 of 14 | 4.7 s, 1.9 s, 0 of 15 |
| plan's build, wall +18 (30) | 4.2 s, 1.2 s, 0 of 14 | 7.8 s, 0.7 s, 13 of 13 |
| pick, middle (30) | the same as the plan's build | the same as the plan's build |
| pick, wall +18 (30) | 4.2 s, 1.2 s, 0 of 14 | 4.8 s, 2.0 s, 0 of 15 |
| pick, curb -18 (30) | 4.2 s, 1.2 s, 0 of 14 | 4.8 s, 2.0 s, 0 of 16 |
| pick, wall +18 (450) | 218 at 4.2 s, 6 at 7.0 s | 218 at 4.8 s, 4 at 4.1 s, 4 at 8.0 s |

At the wall side over 450 seeds (one tile past the far end): sent on time 440; the 10 late ones are the middle line's ten on the plan's build (seeds 27, 1108, 1129, 1142, 1179, 1197, 1210, 1252, 1266, 1279), refused by the room test (`clear_to_send()` false for a start at the view's edge, a placed plan too near it: read on 27, 1108, 1129, 1266 and 1279, `diag-*.txt`), none by the view; "cross" 449, "keep away" 1 (seed 27, the plan's named refusal); the stall's thought stands 3.8 s or more on 406 of 429; his thought within 0.3 s / 0.3 to 1 s / over 1 s of the stall's coming down 206 / 107 / 116 (the plan's 206 / 110 / 112); reader over the decay 11: the plan's eight and seeds 44, 1133 and 1266. On 44 and 1133 he is sent on time and another thought holds the slot until 5.9 s, so his goes up 0.5 s late (on 44 the stall's, gone up at 4.8 s after the thought about the man shouting; on 1133 the man shouting's); 44 does the same on the plan's build at that place and at the curb side, and passes on the middle (`*-seed-44.txt`); why her place moves the stall's thought is not traced. 1266 is a room-test late send whose thought on the middle line is the guard's "keep away". None is the send's. In the headless game (`game-headless-exp-*`): seeds 5152, 71717 and 5165 are sent at 5.5 s with her at the mark and say "cross" at 7.5 s (the plan's build: 8.7 s, "keep away" at 9.2 s); seed 4400 is unchanged (4.1 s, 5.3 s).

**Tests, each with its mutation.**
- `tests/test_tutorial_route.gd`: the new point is on the row of `way_toward_her_along()`, past its far end by the corner's depth, on sidewalk, on the suite's seeds; nothing for a crossing. Mutation: answer the far end.
- `tests/test_event_director.gd` (its fake route gains the answer): (i) the far end in view by 3 px and the corner out of view: he is sent, his footprint wholly out of the view. Mutation: search from the far end; nothing is sent. (ii) As she is moved a px at a time across her 36 px of room, the top of his footprint stays within the step of the view's edge. Mutation: a half-tile step. (iii) The route gives no point: he is sent from the far end as today. Mutation: no fallback. The three existing tests of the far end, the view's edge and the seven tiles stay as they are.
- `tests/tutorial_walk_rig.gd` `walk()` takes her place across the sidewalk on the stall's street; `tests/test_tutorial_dog_walkers.gd` walks the 24 seeds a second time at the wall side, walking only, and holds what it holds today: he is in her view before she is on his street. Mutation: the director's search from the far end; fails on seeds 5152, 71717 and 5165 among others.

**Rejected.**
- *Another tile count.* Her row does not change along the stall's street, so the far end is in view at every count from the corner back to about eleven tiles (computed from the view's width, not run), and sent from further back is main's send, which the plan measured (reader over on 29 of 29).
- *A send keyed to time.* The place fails, not the moment; and the plan found the head start's band a quarter second wide.
- *A fixed creation point with no view test.* A point safe for the wall side is 48 px out of view for the curb side: 1.5 s more of his walk before he shows, on top of the 0.75 s between the two kinds of city.
- *A smaller footprint (leaving out the caret's 82 px).* It would let part of what is drawn of him appear in view; that overturns the no-pop-in rule and would go to the board. Not picked.
- *Creating him early and holding him.* He is seen standing at the edge, and his thought goes up early.

## 3. Gates to measure again

At the middle the pick is the plan's build on 30 seeds, but the code changes, so **all of gates 1 to 7, 9 and 10 are run again at the middle with their limits unchanged** (450 seeds, LINE, CROSSING, HIS, instant and a second). Gate 8 (day 2) is not: day 2 has no such send; it is run once to show its count is unchanged (419 of 450).

**New, at the wall side and the curb side** (450 seeds, LINE and HIS with a second):
- A. Tries refused by the view: 0 at every place. Late sends: at most 12 at each place, each named with the test that refused.
- B. Gate 1's zeros hold at each place.
- C. His "cross" at least 440 at each place.
- D. The stall's thought stands 3.8 s or more on at least 400 walks at each place.
- E. Reader over the decay at most 12 at each place, each seed beyond the plan's eight named with its cause and none of them a refusal by the view; gate 4a's five seeds pass at each place.
- F. Reported, no limit: gate 3b's three counts; his thought's delay after the send by kind of city (expected 1.2 s and 2.0 s, within 0.1 s, at all three places).

**Game runs:** the plan's twelve, windowed (`tools/shot.sh`), before and after, with the `ahead dog_walker` line. Expected on day 1: seeds 5152, 71717 and 5165 sent within a retry of the mark and "cross", never "keep away"; seeds 4400, 4431 and 71808 as now. On seed 5152 the stall's thought stands under three seconds in this scripted walk on both builds (a leaf blower's "not that way"); that is the walk's, and is reported, not gated. Day 2: no line changes.

## What changes in the signed plan and the record

- **Part (a)** gains: going to the park he is searched for from the corner past the far end, at a 4 px step. **The gates** gain A to F and the three places. **Fork 3** (the refused sends, accepted and named) names all ten: the six, and 27, 1129, 1266 and 1279, the room test's at every place. **"What was not measured"** gains the list below.
- **The record** `docs/decisions/2026-12-08-feathery-sparrow.md`, departure 3: the cause is her place across the sidewalk and the 0.2 px, not a wider view; the evidence README's sentence that the game runs differ from the probe goes with it.

## Forks that do not block, with my pick

1. **One tile past the far end or the corner's whole two.** Pick: two, the ground the route has there, not a tuned allowance. One covers her 18 px and the larger margin of running with about 10 px to spare; two also covers her camera's lead when she steps down the screen at the mark (up to about 32 px), which one would answer with a retry or two. The 450-seed run here is one tile; two is the same on seeds 1 to 30 at the middle and the wall (`exp-b2-*`), as it must be where one already has a place.
2. **A 4 px step or the half tile.** Pick: 4 px. Half a tile also passes the reader on 30 seeds (`exp-b1-s16-lat9-*`) but his thought moves between 1.2 and 1.6 s after the send with her place.
3. **Seeds 44, 1133, 1266 at the wall side.** Pick: named, and left to step 3 (the man shouting) and to fork 3; not cured here (inbox #2040 in dappled-hawk).
4. **The suite's second walk at the wall side** costs 24 walks. Pick: pay it; it is the only test in the tree that fails on the defect.

## Not measured

The curb side and the CROSSING walker over 450 seeds; two tiles over 450 seeds; a walker who moves across the sidewalk at the mark; a runner at the wall side; the windowed game; **the dog walker sent on her walk home**, which is created at his street's near end with the same test and may stand on the same 0.2 px: the builder prints its slack on the suite's 24 seeds, and under 21 px it is a finding for the orchestrator, not part of this build.

## The player's words

Nothing here overturns them, so nothing goes to the board: the lesson order (gentle-owl #1253), one true lesson a thought (inbox #2066 in velvet-kestrel) and no pop-in (olive-hedgehog #598) all stand. The orchestrator's two settled points (day 2's crash takes option (a); a runner may meet him on his street) are untouched.
