# Round 1, the Fable planner: answers to the critique of `plan.md`

Each point of `critique-of-fable-by-opus.md`, in its order: **conceded**, **held** or **met in the middle**, with the reason. Code read on origin/main at `2fe5a9b49`. I ran no game: the one run that decides a difference exists (`opus-bend-run.txt`), and the rest turns on code named below.

## The run

**Accepted, with its limits said.** Walkers one lane over cost 3 contacts in 626 s on her careless line against 1 on main and 13 to 16 for a bend, so the lane change stands. Three limits go into the joint plan's gate. The counts are 1 to 16 a cell. The thing stood on streets running up only, in the third tile of every block, twice the plan's density. And the price is on the line near the houses: 14 and 15 contacts at 40 and 42 px against 4 on main. The run also shows what my plan had wrong about timing: the lane change works on main with only the tile recorded, so it waits for neither step C nor step S.

One thing the run does not show and the code does: `WalkerStrategy._sidewalk_after_a_turn()` refuses a walker the turn into a lane that is taken within three tiles (`BODY_TURN_CLEARANCE_TILES`), before it looks at the other lane. A body in the second or third tile of a side therefore turns away the walkers who would round the corner into the curb lane; those of the lane along the houses still turn in. The run had exactly that and no walker hung, so it is accepted, and the step that lays the first bodies counts the walkers on a side with a spot beside one without.

## What is wrong

1. **Nothing keeps an event off a lamp, a bin or a light: conceded.** Rule 5 tests a tile's middle, and no pole's foot covers one. A standing body, and the ground under a parked vehicle's picture, keeps 8 px from every foot; the whole cross-section only beside a body.
2. **Step 2's check proves the hole: conceded.** "Equal to main" becomes "within the gate", with a test that no body of the day touches a foot.
3. **The spots wait for too much: conceded.** The run needs neither C nor S. Held in part on the record itself: see 9 and 10 for who reads it.
4. **Eight poles under a cap of six: conceded.** `TrafficSignals.has_lights()` gives every crossing of the main road four heads, and two walks over the main road give four lights for people. No cap. A crossing of the main road has eight poles and no lamp. The main road's lamp stands on each sidewalk of each block, but **not in the middle**: in the fourth tile from one end, for the reason the critique gives against the Opus plan's own lamps (a van of 140 px keeps 84 px from a foot).
5. **Doors are not known where the owner stands: conceded.** `Building._build_entrance()` rolls the bay in the drawn house. Rule 6 holds for her own door, the alleys' mouths and the ways in, which the map knows. The things at the curb are 42 px and more from any wall and need no door. The large trees wait for a step that makes the doors a fact of the map.
6. **The day's places do not all go through one answer: conceded, with one change.** The placers that never ask `RowGround` are named in the joint plan. Two are settled without a question at dawn. Her street holds no fixture at all, on either sidewalk, so the raid's vans, day 7's van and the neighbor's walk ask nothing. And the masts ask once, in `MastSites.is_eligible()`, not each dawn (my critique, point 4).
7. **The bin against rule 2: conceded.** Not for symmetry. `bins-on-a-sidewalk.png` shows it beside her: a can as wide as the stroller (15 px) and 18 px high, opaque. With no body she is drawn in front of it or behind it while her feet are inside it, on every fifth side. A tree's guard has the same foot but is bars she can see through, and the player's word covers it. The bin stands in a spot, its foot's middle 14 px from the road so that its trash lies on the sidewalk (the bin's README).
8. **The mailbox floor has no way to be kept: conceded.** Mailboxes are given out first, one to each 4 by 4 field from the places that pass.

## What is missing

9. **A chase: met in the middle.** Conceded that the plan had no word on it. Held against the fix. A record of tiles read by "whoever finds a way" does two things to a chase in the code: `EventPursuit` steps straight at her through `Navigator.step()`, which slides on one axis and has no way round (only a row that `walks_round_buildings()` has one), so he stops at the tile when she is straight beyond it; `_notice()` needs `clear_line_to()`, which asks `passable()` of every tile on the line, so she is not noticed across a mailbox's tile, as she is not across a post's (`CityMap._open()`'s doc says a post blocks that line). That takes the chase's way, which the steering rules out. The Opus plan's own 3.3 is right: a hold by the foot's pixels. He slides round the foot as she does, and his line of sight is untouched.
10. **The day's figures that walk: met in the middle.** Conceded that they walked through the hydrant. Held against "the same record": `PlanBuilder._along_street_path()` stops a route short of the first tile the row cannot pass. A dog walker's route is 30 tiles and a patrol's 40, two to three sides long; with a spot on two sides in five, two curb-lane routes in three would be cut. So the record is the crowd's alone. A row that walks is judged at its start and at both ends, its line stays whole, and the walking figure is held clear by the same pixels as the chaser.
11. **A body at the houses just past a spot: conceded.** A body of the day that leaves the curb lane open keeps two clear tiles along from a fixture's body.
12. **How an answer by length is paid: conceded in substance, held on the place.** A row's own extent has to count from the first body on. It is asked of the candidate plan in a `StreetRule`, not added to `RowGround`'s question (my critique, point 3).

## "Where it is better than mine", and step 1

- **Step 1 folded into the lamps: held.** The owner holding today's trees is one mechanism with a check of its own (the day's fingerprint equal to main). It shows nothing, and it delays nothing: the first thing she sees waits for the pictures as game art, and step 1 is merged while they are made.

## The differences, one line each

1. Walkers change lane, from a run-long record of the tiles the bodies take. **The record is read by the crowd's walkers only.** Figures on foot are held clear by the foot's pixels. *Held in part.*
2. A standing row keeps 8 px from every foot; the whole cross-section only beside a body; by its own box. *Conceded; asked in a `StreetRule`.*
3. The bin has a body and stands in a spot. Pole, lamp, light, tree: none. *Conceded.*
4. Bench, flower bed, slide: a body. Swing, sandbox: none. **The seesaw: a body along its beam**, which is 22 px high, higher than a bicycle stand. *Conceded but for the seesaw.*
5. A lamp at one corner of every ordinary crossing; one more on one side in four with no tree and no spot, in the fourth tile; on the main road one to each sidewalk of each block, in the fourth tile, none at its crossings. *Conceded, the place moved off the middle.*
6. Four lights for people on foot to a crossing of the main road, no cap. *Conceded.*
7. Two sides in five have a spot, bins among them; a picture with half as many beside it, and one with twice. *Agreed.*
8. A spot is one or two tiles, in the third and fourth tile from its end. Tiles 0 and 1 stay free for the mouth: a closure's barrier, and a region wall whose picture is 64 px deep. Two kinds may share a spot. *Agreed, the first tile named.*
9. Which stand holds a bicycle is fixed for the run. **Each body is what is drawn.** *Held on the body.*
10. No spot on her street, the main road, a pedestrian street, an alley, a passage, a street with one sidewalk, or within a tile of an alley's mouth, a way in or an archway. Her street holds nothing at all. *Agreed.*
11. Mailboxes first, one to each 4 by 4 field; then relay mailboxes; the rest by each place's own roll. *Conceded; places are sited before kinds, so that a kind switched on moves nothing.*
12. Doors become a fact of the map before the large trees. *Conceded.*
13. The hydrant and its posts are one long rounded body. *Conceded.*
14. Two clear tiles between a fixture's body and a body of the day in the other lane. *Conceded.*
15. Masts, the raid, spoilers, park figures and officers by name. *Conceded; masts once for the run, the raid by her street being bare.*
16. The steps before the flip need neither C nor S. *Conceded.* The owner alone goes first and the rule that keeps the day off a foot goes in before the first lamp is drawn. *Held.*
17. The larger trees wait for the flip; on a road of 64 px a crown from the lower sidewalk reaches into the far one. *Agreed.*
