# The dog walker's send in the game's view: the Opus plan (feathery-sparrow, PR #2072)

Opus planner, 2026-12-08. Design only. Evidence: `probe-opus/` beside this file (scratch checkout of `origin/game-dog-walker-after-stall`, a diagnostic print and two experiment knobs, none to ship). Player's words: gentle-owl #1253 (the lessons' order), inbox #2066 in velvet-kestrel (every thought teaches one true lesson), inbox #2040 in dappled-hawk (not too much at once), olive-hedgehog #598 (no pop-in). Settled and not reopened: day 2's option (a); a runner may meet him on his street.

## What the measurement shows: the cause is not the one the record names

The record's departure 3 says the game's view holds the far end of his street at the seven-tile mark. Measured on seed 5152 at the mark, the same attempt in both (`viewdiag-probe-3-seeds.txt`, `viewdiag-game-5152.txt`):

| | probe | game (windowed, the twelve-run walk) |
|---|---|---|
| her place | (2199, 2848) | (2206, 2851): 3 px nearer his street |
| the view's centre from her | 34 px ahead, 0 across | 28 px ahead, 0 across |
| the margin it is grown by | 9.6 px | 9.5 px |
| his feet at the far end of his street | 82 px below the view's bottom edge | 79 px below it |
| send | at once, 4.7 s | refused at every retry until she is on his street (8.5 s) |

The far end is out of her view in the game too. What reaches into it is **his drawing**: the dog walker's box (`EventFootprints.footprint_of()`) stands 82.25 px above his feet, so at the far end it clears the bottom edge by 0.15 px for a walker on the drawn line and overlaps it by about 3 px in the game. `PendingWarning.furthest_out_of_sight_along()` answers no place, because the place it starts from, the far end, is not wholly out of her sight. She walks the stall's street parallel to that edge, so the overlap never changes until she turns onto his street.

**This is half of all day-1 layouts, not three seeds** (`runA-line-viewdiag-*.txt`, 450 seeds, the line): the seeds come in two layouts. On **222**, his street runs down the screen from the corner and his drawing at the far end clears the view by **0.15 px** at the mark and all along the stall's street. On **228**, his street runs up the screen and it clears by 68 px. With her walk moved **3 px down the screen**, as the game's scripted walks sit (`C1-shift3-line-*.txt`, 450 seeds, no change to the send), **all 222 are sent late**: 217 at 7.9 s and 5 at 8.1 s instead of 4.7 s, his thought 2.0 s later than on the line on 217. His *keep away* in place of *cross* rises from 3 to 17 walks (433 *cross*). So in play the send at the mark is a coin toss on 222 of 450 layouts, decided by which side of the drawn line she pushes the pram. The probe never sees it, because it walks the line to the pixel.

## (1) The probe's view

**What differs.** (a) **Her place across her sidewalk.** The probe walks the drawn line exactly, while a player walks anywhere on the sidewalk; this alone decides 5152, 71717 and 5165. (b) **The camera's lead.** The rig's `FollowCamera` leads her by 34 px along her heading at a steady walk, while the place the game's events read (`StrollerViewFocus`, the camera's place held once a tick) leads her by 28 px. The 6 px do not decide this send (the far end is 104 to 117 px inside sideways), but they move every time a gate reads off sight along her heading. (c) The view's size (640 x 360), its centre across her heading and the margin are the same in both.

**How the probe gets the game's view.**
1. **The rig's camera is held to the game's by a suite**, `tests/test_follow_camera.gd` (new; combined, for the reason it states: the claim is that a test rig stands where the game stands). It walks the real stroller scene with real frames, with a reader before her in the tree reading `StrollerViewFocus` once a tick as the events do (the arrangement of `tests/test_camera_view_gap.gd`). It feeds `tests/tutorial_walk_rig.gd`'s `FollowCamera` the same places, and checks the two within 1 px on every tick after the settle, on a steady walk, a run, a start from rest and a quarter turn. Today it fails by about 6 px. The builder corrects `FollowCamera` until it passes; which step it gets wrong (the read a tick behind her move, or the smoothing's step) is the suite's to show. Mutations: `FollowCamera` without its smoothing; the place read one tick later.
2. **Her place is sampled, not assumed.** The probe gains `GLOW_ASIDE=<px>`: her whole walk moved that far across lesson (2)'s street, toward the side lesson (3)'s street lies on. The dog-walker gates are read at 0 and at 8 px (a quarter tile, inside her sidewalk).
3. **The probe prints what decided the send.** `DOGSENT` gains how far past the far end he was created and by how many px his drawing clears her view there. A `DOGSENTSUMMARY` line counts the walks sent more than 0.3 s after the mark and names each.

*Rejected:* running the probe's walker as the real stroller with real frames. The probe steps the events, the watchers and the HUD by hand, so letting frames pass would make it the game, whose check is the twelve runs. A headless game also has the steady camera (`Stroller.use_a_steady_camera()`: no smoothing), so it would not be the player's view either.

## (2) The send

**Pick: he is created on the first place out of her sight at or past the far end of his street.** Where the far end is out of her sight, that is the far end and nothing changes. Where his drawing there reaches into her view, the place is a quarter tile further on, then a half, up to two tiles, on ground he stands on and that is open to him. From that place the run toward the corner is `furthest_out_of_sight_along()` as now. Every place is held to the same out-of-sight rule, so nothing appears in her view (olive-hedgehog #598). The send stays at the seven-tile mark, so the stall's thought keeps its four seconds.

Measured (`C2-shift3-beyond8-line-his-react1-*.txt`, her walk 3 px down the screen, the place searched in quarter tiles up to two tiles): the 222 down-the-screen walks are sent at the mark again: 218 at 4.7 s, and 4 at 8.1 s (the named 27, 1129, 1266, 1279). He is created a quarter tile past the far end, and his thought goes up 0.2 s later than on the line (218). Over the 450: his *cross* on 445 (gate 2: at least 440), *keep away* on 27, 1129, 1133, 1266 and 1279. The his-street one-second reader is over the decay on 6 of 441 landed walks, every one a named seed (1108, 1142, 1179, 1197, 1210, 1252). In the game (`game-beyond8-*.txt`, the twelve-run walks, windowed): 5152, 71717 and 5165 each send on the first try at the mark, he is created 8 px past the far end, and his thought is *cross* at 7.5 to 7.6 s, where the branch says *keep away* at 9.2 s. On the line (0 px) the search answers the far end on all 450 seeds (`runA`: his drawing there is out of sight on every one), so every gate of the signed plan is unchanged at 0 px by construction. Past the far end, on all 222 of the down-the-screen layouts, the ground is his and open, and out of her sight at a half tile (16 px clear), one tile (32) and two tiles (64).

*Rejected:*
- **Another tile count.** On the 222 layouts the overlap is set by her place across her sidewalk, not by how far along she is. It clears only where the far end leaves the view sideways, about ten and a half tiles short, and eight tiles already cuts the stall's thought short on 14 of 29 walks.
- **A send that waits for the first place on his street out of her sight.** On these layouts every place on his street from the mark to the corner is in her view for her off the line, so the first place out of sight is past the far end. That is the pick.
- **A send keyed to time.** It changes when he is sent, not where he can stand, so the refusal is the same.
- **A fixed place a tile or more past the far end on every walk.** It moves his timing on all 450 walks (0.5 s for each half tile) and needs every gate measured again, to fix walks the search fixes by a quarter tile.
- **Letting a few pixels of him show.** A sliver of his head appearing at the screen's edge is pop-in (olive-hedgehog #598).

## Parts, tests, mutations

- `src/events/simulation/pending_warning.gd`: `static func first_out_of_sight_past(map, row, her, end, away, reach, in_view) -> Vector2`: from `end` along the unit `away`, in `ROUTE_STEP` steps (a quarter tile, as `on_its_route()` walks) up to `reach` px, the first place `_may_stand()` passes (open to it, its ground, wholly out of her sight), or `Vector2.INF`.
- `src/events/simulation/event_director.gd`: going to the park, `_down_the_lessons_street()` asks it from `way[0]`, away from `way[1]`, within `LESSON_WALKER_PAST_THE_END` (two tiles; a new constant whose doc says why: the corner of the junction box beyond the far end, on his line), and hands what it answers to `furthest_out_of_sight_along()` as its start. The path is still `[start, way[1] * 2 - way[0]]`, along the same line. The walk home is unchanged. Its doc and `docs/EVENTS.md` ("The lessons on the tutorial route": "from its far end or from the edge of her view") say "at or past its far end".
- `tests/test_event_director.gd`, beside `_test_part_of_the_street_in_view_the_dog_walker_is_created_at_the_edge_of_it`, with its `FakeTutorialRoute`:
  - **his drawing at the far end reaching 3 px into her view**: sent on the first ask at the mark, created between a quarter and a half tile past the far end, with everything he draws out of her view there. Mutation: the start handed as `way[0]` (today's), which refuses;
  - **the far end out of her view**: created at the far end, as before. Mutation: the search starting a quarter tile on;
  - **no ground he stands on past the far end** (a calm zone): not sent, asked again. Mutation: the ground check dropped.
- `tests/test_no_pop_in.gd`: if it walks the lesson's send, it gains the place past the far end; otherwise the director case above holds it.
- `tests/tutorial_walk_rig.gd`: `walk()` gains `aside` (px across lesson (2)'s street toward lesson (3)'s), and `tests/test_tutorial_dog_walkers.gd` walks each seed at 0 and 8 px. Walking at 8 px, the first is still in her view before his street. Mutation: the pick reverted, which fails on the seeds of the down-the-screen layout among `Rig.seeds()`.
- `tests/test_follow_camera.gd`, the camera suite of (1).
- The probe: `GLOW_ASIDE`, `DOGSENT`'s two numbers, `DOGSENTSUMMARY`.

## (3) Gates measured again on the corrected probe

The camera fix moves every sight time, and the pick moves his place on the 222 layouts off the line. So **every gate of the signed plan is run again**, with its limits unchanged, at `GLOW_ASIDE=0` and `8`, both seed ranges and the three walkers, instant and with `GLOW_REACT=1.0`. They are: gate 1 (back over the street, the stall asking first, *keep away* after his *cross*, a sidewalk-is-blocked thought before his, two texts); 2 (his *cross* at least 440); 3, 3a, 3b (the stall's "we're fine" 428, standing 3.8 s on at least 400); 4 and 4a (the one-second reader at most 8, the named seeds only); 4b reported; 5; 6; 7; 8 (day 2, re-run once: the camera fix touches its sights); 9; 10. Gates new to the plan:
- **11. The send at the mark**: `DOGSENTSUMMARY`, sent within 0.3 s of the mark on every walk at 0 and 8 px but the plan's ten named late seeds (1108, 1142, 1179, 1197, 1210, 1252 sent at 7.1 s; 27, 1129, 1266, 1279 at 8.1 s, each refused after a place was found, a different cause, left named).
- **12. Created past the far end**: on no walk at 0 px; at 8 px on the down-the-screen layouts, by at most a half tile.
- **13. The camera suite** green, and its mutations failing.
- **The twelve game runs** at the head: 5152, 71717 and 5165 send on the first try at the mark and say his *cross* (7.5 to 7.6 s measured here), with no *keep away* (on the branch: *keep away* at 9.2 s).

## What changes in the signed plan and the record

Part (a) gains "created at or past the far end" and its constant. "The probe" gains the camera suite, `GLOW_ASIDE` and the send lines. The gates gain 11 to 13 and are read at two places across her sidewalk. The record's departure 3 is corrected: the cause is his drawing at the far end reaching about 3 px into the view, on the 222 layouts where his street runs down the screen, because the game's walk is 3 px nearer his street than the drawn line. It is not a wider view. The camera differs by 6 px along her heading, which does not decide this send.

## Forks that do not block, with the pick (none overturns the player's words; nothing for the board)

1. **The search's step**: a quarter tile (pick, `PendingWarning.ROUTE_STEP`'s) against a pixel-exact place. The quarter tile costs at most 0.25 s of his walk.
2. **How far past the far end**: two tiles (pick); the most measured need is a quarter tile at 3 px aside.
3. **The camera's check**: a suite holding the rig to the game (pick) against the real stroller in the probe (rejected above).
4. **How far aside the probe walks**: 8 px (pick), against the measured 3 px of the game's walks or 16 px; a wider place only adds a run of the gates; 8 px itself is not measured here.
5. **The walk home's dog walker**: unchanged (pick). The same edge can refuse it, which is not measured; `tests/test_tutorial_dog_walkers.gd` holds it met before her door on every seed.

## Not measured

The stall's four seconds under the pick (it moves his thought only later, by 0.2 s on the changed walks, so it can only gain); her place at 8 px; the camera suite's correction and the gates after it; the walk home; the instant and her-street walkers under the pick.
