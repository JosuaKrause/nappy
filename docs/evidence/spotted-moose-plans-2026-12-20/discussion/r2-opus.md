# Round 2, the Opus planner: answers to `joint-plan.md`

Read whole: `critique-of-opus-by-fable.md`, `r1-fable.md`, `joint-plan.md`. Code on origin/main at `2fe5a9b49`. No game run this round: what follows is read in the code, or is arithmetic on the plan's own numbers.

## 1. The four points

1. **Who reads the record of taken tiles: conceded.** The code is as the plan says.
   - `PlanBuilder._along_street_path()` ends a route at `step - 1` of the first tile its row cannot pass. A record in that row's mover cuts beats.
   - `EventPursuit` goes straight at her through `Navigator.step()`, which tries the larger and then the smaller part of the step along an axis. Straight along the street the second part is zero, so he stands at the tile.
   - `Navigator.clear_line()` asks `passable()` of the tiles on the line, so he would not notice her over a mailbox.

   The record is the crowd's alone. **I do not take the replacement as written** (steps 7 and 8): see points 2 and 3 below. That is a fault in how it is built, not a wish to go back to the record.
2. **The unseen first step of its own: conceded.** It has its own check, the fingerprint equal to main. It must not stand in front of the first lamp with steps 2 and 3 behind it; see section 3.
3. **The body of an empty bicycle stand: conceded.** Which stand holds a bicycle is now fixed for the run, so nothing opens or shuts, and that was my only reason. `BodySpec` says it: "Anything that stands still is solid at the width it is drawn."
4. **The seesaw: conceded.** The beam is 22 px high and about 70 long. With no body she would stand in it.

Three reasons in the two papers need a word:
- **`StreetInvalidation` is the right judge**: yes. I give up the row's length in `RowGround`'s question. But the rule cannot be built with what the plan names (point 4).
- **`MastSites.is_eligible()`**: yes. `EventWorld` works the sites out once when it is handed its city, and the same function is asked for the mast added on day 11 and by the director's siting, so one question there covers all three.
- **`_sidewalk_after_a_turn()`: the claim is wrong for the plan's own spots** (point 6).

## 2. The joint plan as a builder reads it

In the order of their weight.

1. **The pictures wait for the flip, so nothing can be seen before it.** Steps 4, 9, 10, 11 and 12 wait for "the furniture's family of step M4 of sandy-penguin". That plan puts M1 to M4 and R1 in the line **after** the flip ("After the flip two lines run side by side"). So "steps 1 to 12 before the flip" cannot happen as written, and no step of this plan makes the pictures.
   *Replacement, a step of its own:* "**P. The pictures of the street's fixtures are game art**: the lamp dark and lit, the new traffic light, the light for people, hydrant, post, mailbox, relay mailbox, newspaper boxes, bicycle stand, bicycle, bin, each in its four ways, from the renders committed in the three evidence folders, with their feet from `renders/parts.json`. Waits for nothing. Checks: the atlas bake; each foot in the table equal to the picture's." It may be two pull requests, lamps and lights first.
2. **Step 8 ends every walk it meets.** It puts the carrying round into `Navigator.step()`. `EventRouteWalk._keep_to()` calls `move_to()`, and when what it gets back is not the point asked for it calls `_figure.end_its_route()` for every row that does not pace a beat. So a walker whose route was not bent has its walk **ended** at the first mailbox. `ParkCordon` (line 856) asks whether the step of a whole leg comes back equal to the leg, and would refuse the officer's way.
   *Replacement:* "`Navigator.step()` stays as it is. A new `Navigator.step_round()` takes that step and carries it round a body. Only those who steer freely call it: `EventPursuit`, `EventGrab`, `EventDeparture`, `RoadblockFarGuard`, and `Navigator.reaches()`, which says whether such a chase arrives. The step is never longer than the one asked for."
3. **Step 7 bends only the routes `PlanBuilder` makes.** A dog walker or a patrol sent toward her gets its route from `EventDirector` (line 1306 for the walker of the lessons, 1628 for a run across her line), its next leg from `WayOn.next_leg()`, and the station's queue from `station_way.gd`. None goes through `PlanBuilder`. They walk through the mailbox, or have their walk ended (point 2).
   *Replacement:* "**7. A figure on a route steps aside at a body**, in the one place every route is walked, `EventRouteWalk._keep_to()`. The point the route has reached is moved toward the houses by what the owner answers for that place and the figure's radius, rising over 24 px before the foot and falling after it; the figure goes to that point, and has reached its route when it is there. The route itself is not changed, so its length, its beat and every rule that reads it stay. Only a leg that runs along the side is moved. A run that crosses the sidewalk is sited so that its line clears every body." The owner's answer reads only the place, so it cannot drift.
   *Check:* a patrol made by `PlanBuilder`, a dog walker sent by the director and one that takes a further leg each pass each kind, reach the end of their route, and are never in a foot.
4. **The rule of step 3 asks for a box the plan has not got.** `EventPlan.bounds()` is the one point a row stands at, or the ends of its route. The box a picture covers is worked out in the simulation layer (`EventFootprints.drawn_box_of()`), which a rule in the model layer may not ask.
   *Replacement:* "the rule asks with the ground the row stands on, `BodyStance.of_plan(map, plan).pieces()`, which is in the model layer and lies the way the row lies on its street. What stands still is solid at its drawn width, so this is the picture's ground too."
5. **Step 3 cannot leave the game's day as on main.** Its check says "the game's own fingerprint equal to main". But rules 5 and 6 hold for every fixture, and the owner already holds today's trees and traffic lights. 8 px round a pit, no standing row in a crown's `hides` box, and 8 px round the traffic lights all refuse ground main gives away today.
   *Replacement:* "Until step 15 today's trees and traffic lights are refused as on main, by the tiles of `footprint_tiles()` and not at all. The rule of 8 px and the crown's `hides` box begin for trees with step 15, for traffic lights with step 12, each read beside main in that step."
6. **"A corner" in 3.2 is not what the code does.** `_open_tiles_ahead()` counts from the walker's own tile. A walker who turns from the crossing's last tile toward a body in the **third** tile counts 3, and `_sidewalk_after_a_turn()` refuses only under 3 (`BODY_TURN_CLEARANCE_TILES`). So it goes on, finds the other lane clearer and takes it. Nobody is turned away by a spot in the third or fourth tile; a body in the second would do it.
   *Replacement:* "A spot begins in the third tile and not the second for this too: from there a walker rounding the corner still turns in, into the lane along the houses." A builder who moves a spot one tile nearer then knows what breaks.
7. **The record misses part of the hydrant.** `GroundShape.tiles_under()` takes the tile the middle stands on, and another only if the body covers **its** middle. The hydrant's foot is 50 long over two tiles and ends 16 from the road on a street running across; a tile's middle is 16 today and 18 after the flip. So the second tile is on the edge today and missing then, and curb walkers step back into the far post.
   *Replacement:* "the record holds every curb tile the foot touches by 4 px or more along the side." The walk of step 9 is read with a two-tile body as well; the run had one tile.
8. **A spot's second thing does not fit where the numbers need it.** A stand with a bicycle and a bin take 48 + 8 + 15 = 71 of 64, two empty stands and a bin 24 + 8 + 24 + 8 + 15 = 79. So a bin fits only beside one empty stand, and "50 beside another kind" is not reached. And 64 px of feet shifted by up to 6 leave the fourth tile.
   *Replacement:* "The bin is rolled first. With a bin the spot of stands holds one empty stand; without, two empty or one with a bicycle. The shift is up to 6 px and never more than what the feet leave of the 64. The number of bins beside another kind is what comes out, not 50."
9. **Gates that are numbers nobody measured for this.**
   - *Step 9*, "no more contacts than 3, 4, 14 and 15". Those are single counts of one run; the same build with another order of rolls gives 6 for 3. And the streets running across are held to them without ever having been read. *Right:* "over two days' crowds, her two careless lines together (7 in the run) stay at or under 14 for each 626 s a line, all four (36) at or under 48; the bend had 21 and 29 on the first. Streets across and two-tile bodies are read and written down, and judged by the player's clip." The two limits are start values, about two steps of chance above the reading.
   - *Step 3*, "2215 or more". That is the cost of another refusal (three tiles, judged by the tile, on every side). *Right:* call it a start value.
   - *Steps 9 and 16*, the frame's time "beside main" has no limit. *Right:* as **verify** says a measurement is read, with the build's own spread beside it.
10. **The lessons of days 1 and 2 are not named.** `DawnTutorial` stands each lesson on the tiles of its slot, and "a row no tile of its slot takes is not placed". The lesson with the delivery van is a short slot just past a crossing, where spots stand. A spot there can take the lesson away for good on that seed.
    *Add to step 3's checks:* "on days 1 and 2 every lesson main places stands, on the suite's seeds and 18 cities, with every kind handed in. Where one is lost, the side of the slot holds no spot: the owner is handed the route's streets as it is handed her street." The route is worked out from the map; whether it can be before the owner is the builder's to show. If not, the lesson's side is the question to bring back.
11. **The new traffic light is in no step.** The table keeps "as today", 10 by 42 px. The light for people is 63 high, so in step 12 it would stand taller than the traffic light beside it. The modelled one is 80.
    *Replacement, step 12:* "the main road's traffic lights at real size, and the lights for people on foot" (two pull requests if the builder likes: the first is only a picture).
12. **Steps that are more than one mechanism.**
    - *3* is three: the rule; the seals' search; the masts and the named askers. Split as 3a, 3b, 3c, side by side.
    - *11* is two: the bin stands; its state follows the day. Split: the bin nearly empty (spotted-stork's first picture), then the states.
    - *16* is five: the owner takes over `_dress_block()` with nothing changed; lamps, gateposts, bins; benches with their sitters; beds and the playground; trees. One pull request each.
13. **Small.** "At twice this plan's number of bodies" (3.2) is two and a half times (every side against two in five). Steps 4 and 5 go into one release, or lamps stand dark at dusk. "No mast is refused at a dawn" should read "for a fixture": `DawnMasts` refuses a closed, a held and a home tile each day.

## 3. The order

**The shortest way to something she sees: P and 1 side by side, then the lamps at the crossings' corners.** Steps 2 and 3 are not needed for them.
- A corner's lamp covers one tile of the crossing's box. `RowGround` refuses a list of tiles today, the trees'. The owner of step 1 adds the lamp's own tile to it. The census reads two refused curb tiles at the ends of every side as 2238 of 2241; the box's own corner was not read, so the count is read once.
- A vehicle at a curb stands in a side, not in the box (`_wants_this_side()` refuses the curb rows a tile with two curbs): the middle of a side's first tile is 68 px from the lamp, and a van's half today is 44, so it stays clear. Seals stand in the sides. The masts are the one other asker (their sites snap to the sidewalk beside a crossing): one line in `is_eligible()`.
- The test "nothing the day stands touches a foot" comes with it. If a seed breaks it, the step waits for 3a.
- Nothing is done twice: the tiles stay `RowGround`'s half of the rule, and 3a adds the px.

W1, the step of curly-marmot that step 1 follows, is pull request #2457: open, mergeable and green, so it is not what holds this up.

**The lights for people on foot** (12) stand at the main road's crossings and need the same, so they can come second.

**A hydrant and a mailbox sooner**: yes, by two steps. 7 and 8 as rewritten touch different files from 3 and 6, so after step 2 all of them are built side by side, and 9 follows. None can be dropped: without 3 a van stands in a mailbox, without 6 walkers go through it, without 7 a dog walker does, without 8 a chaser gains on her there. Mailbox and hydrant before the relay mailbox saves nothing. Step 6 goes in before W2, which writes the same file.

| Round | Built side by side | She sees |
|---|---|---|
| 1 | P (lamps and lights first), 1 | nothing |
| 2 | lamps at the crossings, lit at dusk; the lights at the main road; 2 | **lamps**, then the lights |
| 3 | 3a, 3b, 3c, 6, 7, 8; the rest of P | nothing |
| 4 | 9: hydrant, mailbox, relay mailbox | **the first bodies** |
| 5 | 10; the bin, then its states; the lamps on the sides and the main road | the rest |

The lamps on the sides move from step 4 to round 5: they stand where vans stand and need 3a.

## 4. Signed or not

**Not signed yet. No decision is open between us**; the frame, the numbers, the owner, the seeds and all four held points are agreed. What is left is text, in this order:
1. the step P, since without it the plan shows nothing before the flip (point 1);
2. steps 7 and 8 as rewritten (points 2 and 3);
3. the rule asks with `BodyStance`, and leaves today's trees and lights as on main until their steps (points 4 and 5);
4. the corner, the hydrant's second tile and the spot's arithmetic (points 6, 7 and 8);
5. the gates of steps 3 and 9, and the lessons of days 1 and 2 (points 9 and 10);
6. the order of section 3, the new traffic light, and the steps split (points 11 and 12).

With these lines in, or with a reason from the code against one of them, I sign without another round.
