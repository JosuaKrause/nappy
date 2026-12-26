# golden-pelican — The army truck at its real size, solid and with a front that ends the day · 2026-12-25

Step J of golden-pelican's plan, its third part, after the police car (golden-pelican-teal-alpaca) and the fire truck (golden-pelican-crisp-dolphin). The unmarked van is the last. The entry curly-egret, room for the whole column, is closed with it.

**Built.**
- **The truck is 172 by 55 px on the ground** (`VehicleFootprint`), from its model's own pictures in all eight ways, its wheels in three steps by the way driven, and its long shadow. Before, it was drawn 56 px long and had no body at all.
- **It takes the fire truck's way for everything**, none of it asked by the vehicle's name: it stands for whoever is in its lane, turns over the whole junction (`LongTurn`), waits behind the cars before it and has the crowd make way (`RoadShare`), and goes past her at the curb's edge. `RoadShare` holds several long cars at once now: of two one behind the other the rear one waits, and of two that meet one waits before they are in each other's way (below).
- **Day 13's three drive 160 px apart** (`Tuning.COLUMN_SPACING`), 128 before: 49 px of road between two, and the lamps of the one in front show. The column asks for room for all three (the record curly-egret).
- **Its noise is priced from its middle**, as every real-size vehicle's is.
- **The badge and the thought's picture** come from the model.

**It is solid, and its front ends the day on the road.** On main it had no body and struck nobody. The player was asked just this, "army trucks never kill her. I'd say yes to all three, so every moving vehicle is equally dangerous", and answered "new car rule should apply generally" (inbox #2583 in plush-magpie); the signed plan's step J gives it footprint, strike and horn. The deadly sides are the entry speckled-wombat's. That the front comes now and the sides later is the orchestrator's decision, open to the player's overturn.
- **She is told in time.** The badge stands for a second before the truck is made; its front is level with her 3.1 s after the badge goes up. Somebody in its lane is stood for, and a strike follows the horn by 2.8 s on the main road at the least, 2.7 times what she needs to walk off it.

**Measured, the column past her** (`tests/probes/golden_pelican_the_column_past_her.gd`, 12 cities, 96 columns for each thing she does). The points are what lands before any walk gives some back.

| She | struck | all three past her | points, main | points, now |
|---|---|---|---|---|
| stands at the curb | 0 | 96 | 201 | 209 |
| steps off at the badge | 0 | 96 | 201 | 208 |
| steps off at the truck | 0 | 96 | 202 | 213 |
| stays in its lane | 0 | 0 (on main 96) | 206 | 354 in 24 s |
| stands in its lane for 10 s, then steps off | 0 | 96 | not asked | 320 |
| follows it | 0 | 72, as on main | 266 | 269 |

- **The column that stands for her drives on once she steps aside**, all three, in 96 of 96: its front is level with where she stood 2.3 s after she begins to step off.
- **The traffic behind it waits and then follows.** Among day 13's cars and people, with the lights on for all of them (24 columns in three cities): 42 cars stand in that lane behind the column as she steps off after 10 s, 7 when its last truck has passed her; with her at the curb, 18 and 3. That it drives through none of them is `tests/test_long_car_in_traffic.gd`'s.
- **At a red light it stands in her view, behind the cars before it.** On main it drove through the light and the cars; now it waits as every car does. With her at the curb a truck stood in her view in 12 of those 24 columns, up to 9 truck-seconds, all of them before a red light but the 0.1 to 2.7 it takes the queue to drive off on green. For somebody who stands on there up to 646 points land, 203 where the light is green for it. She walks away from it: down the sidewalk past the trucks, from half a second after she sees the first, 116 to 194 land, and nobody is struck. In what light the column comes is not looked at when it is made, and that is left so.

**How many come** (days 13 and 14 walked whole in 12 cities, `tests/probes/tall_raven_convoy_siting.gd`): 15 trucks are sent ahead of her beside the column, on main 15; asked for one every five seconds in 6 cities, 300 and on main 326. **Day 13's plan is main's, line for line, in 12 cities**, 1,949 placements: as many streets shut, the same roadblocks.

**The escape** draws 288 trucks over ten cities for the director to send where it drew 257, beside 69 vans (68), 53 roadblocks (54) and 209 explosions (208), on 291 streets as before. Nobody tuned it back: "Doesn't matter if escape numbers changed. The original numbers weren't that good and are certainly not gospel" (inbox #2890). `tests/test_observers.gd`'s log is recorded again for that, 68 rows of the escape's plan in place of 61, 821 placements in place of 814.
- **No truck has a place at dawn there**, so none shuts a street: each is sent up the road ahead of her as she walks, down a lane the whole of it fits through. Every one of 24 cities (seeds 1 to 24) has its walk to the tunnel and to the bridge.
- **Walked by the plain walker** (`tests/probes/escape_winnable.gd`, 12 cities, both ways out, 24 walks), before a truck was kept from the holes: none ended a walk, as on main. 2 walks came out, on main 1; what ended every other one, on both, was the guard at a roadblock, whom that walker does not lure away.

**A truck is taken round no hole.** An explosion leaves a crater in one lane, and a small car goes round it by the other lane, over within a tile. The truck that did so came up to 80 px over the sidewalk with its load across the crater, and stood for good for somebody on that sidewalk. So a vehicle that turns as a long one does is sent only along a way the whole of it fits through (`WayOn.driven()`): with a hole in its lane, under its swing at a junction or under its nose at the end of the way, it takes another way out of the junction before, or is not sent. An explosion waits while a car has yet to drive over its place (`SetOffWatch`), so no crater opens under a truck or before one. One that a body put down later still leaves no way stands there, silent, until she is gone; it turned round on the spot before.
- **Counted** (`tests/probes/golden_pelican_trucks_in_the_escape.gd`, 12 cities, both ways out, 24 walks, nothing ending them):

| | main | before | now |
|---|---|---|---|
| trucks she met | 74 | 67 | 24 |
| trucks over a sidewalk | 19, in 13 walks | 26, in 16 walks | 0 |
| trucks over a crater | 24 | 39 | 0 |
| trucks that turned on the spot | 41 | 3 | 0 |
| trucks that stood for more than 3 s with her off the road | 0 | 0 | 0 |

Main's truck is the small one of before, measured by its own ground.

- **She meets a third to a seventh as many as on main**: 24 against 74 above, and 4 against 30 in eight walks the review made in other cities, whose 24 walks met 14 trucks, 15 of them none. The craters lie ahead of her when the trucks are to come: with none laid, four of those walks meet 15, on main 16 and here 1. She is met by unmarked vans, roadblocks and explosions all the same. **This takes back what the record frosty-marmot decided, a crater one lane wide so that a truck drives round it**: a truck of this length cannot. That is left so on "Doesn't matter if escape numbers changed" (inbox #2890), open to the player's overturn, whose order has the trucks first (inbox #785 in minty-lemur). What would bring them back: explosions only in the lane that drives her own way, which leaves the trucks' lane free, a change to the escape's plan.
- **Not built: a change of lane laid for its length**, gentle enough to keep its back off the curb. It needs a long run of road before the hole and after it; how much was not measured.

**Two trucks that meet go one after the other** (`tests/test_long_cars_meet.gd`). A junction one has is no other's until its tail is out of it, whoever comes first, but for one that comes in behind it by the same street. Staged from every pair of arms, every way out, at seven distances, 756 meetings: none has one in the other, and none is stuck; before, 382 had, by up to 88 px. On one street with her at the curb's edge, where one truck has to go over the middle to pass her, one of the two waits: that one before her, or the other past her. As a last guard no step takes one truck into another, and none is made within 200 px before or behind one.
- **Which of two goes first beside her is settled once**, by the one that has to go over the middle for her, as it comes to know of the other (`RoadShare.settles_who_goes_first()`), and both keep to it until they are past each other. The other goes first where this one can be back in its own lane, and clear of the junction, by where it would stand, with no truck behind it; else this one does, and a column goes with its first. One too near to wait past her is let by. Asked anew each step, both could wait for each other as long as she stood there: one had begun to steer over before it knew of the other, or stood with its nose in the junction the other had to drive through. With her at seven places along the curb, on both sides of both kinds of street, and the two at 61 distances, 1,708 meetings: 59 stood for good, now none. Twelve of those that stood are in the suite, and four of a column of three that meets one. With her 3, 6 or 10 px back from the curb, 90 meetings drawn at random: none.
- **What can still stand there, of random meetings:** 2 of 80 in which she walks along the curb beside the truck that goes by, 210 px toward the one that waits, and stops when the first is past her middle: the one that waits has stood by then and the other has no road left to come back in. And 3 of 80 of a column of three with one that is under 1,200 px from its first truck as they come to know of each other, its own place to wait being a junction. Either ends when she steps back from the curb. The first would need the waiting truck to stand some 300 px further off. Neither is built.

**No truck of the column is made on a car.** The crowd is told where a truck is put down, as it is for a standing body, and takes the car there away where she cannot see it (`Crowd.recycle_cars_on()`). Whether she can see it is asked of the camera's own view beside the crowd's radius of about 550 px, since the third truck is made nearer than that, off the screen all the same. Of 144 columns among day 13's traffic, in six cities, no truck is made on a car. One sent ahead of her can be: `LaneMover.leave_if_unseen()` leaves a car that is within a square as high as the view is wide, so one up the street, off the screen, counts as seen and stays. The review found it once in 24 trucks, 463 px from her; the truck lay in no car in her view.

**She at the edge of the curb and at the corner of its turns.** It goes past her at the curb's very edge and touches her nowhere (`tests/test_event_car_past_the_curb.gd`), and no part of it comes over a sidewalk or into a waiting car in any of its eight turns (`tests/test_long_turn.gd`), as the fire truck. Asked once with the army truck in its list, `tests/test_event_car_step_out.gd` finds no step off a crosswalk's curb that is into it while it drives, and no strike from one that stands for her; it is not kept in that list, since the fire truck's case is the same code at nearly the same size and the suite is slow.

**What it costs.** A picture page of its own, 608 by 757 px, 1.8 MB of the graphics card's memory, held on days 13 and 14 and in the escape alone (`ResistanceHappenings.pages_of()`, `main.ESCAPE_ONLY_GROUPS`); the eleven small drawings before it lay on a shared page. A truck is three draws, shadow, body and wheels.

**What stands still.** Nobody is in the open back (the approved model), and nobody is drawn behind the dark glass of the cab. Its canvas rides with the body's bob and does not flutter; that would be a second set of its eight bodies, and is not built. **Left for later:** the canvas in the wind of driving and a driver behind the glass are made once the game has moved to Rust (inbox #2897), not before.

**Rejected.** Leaving it without a body until speckled-wombat: a real-size truck that drives through her would stand beside a fire truck that does not.

## What the player said of it

- "the riot van and army truck look good." (inbox #2336 in amber-lemur): the model is built on that look.
- "a lot of the other ones look too small" (inbox #2512 in olive-hawk): the larger one is in.
- "New: the army truck, larger -- looks good" (inbox #2555 in fluffy-koala): in the game, the clips of `docs/evidence/golden-pelican-the-army-truck-at-real-size-2026-12-25/`.
- "the columns happens on the main road, no?" · "I don't think we need the column to add the barricade?" · "yes remove them" (inbox #1183 in gentle-owl): kept, down the main road, leaving nothing.
- "just spawn in the car just ahead of the player? then you guarantee an encounter" · "the same for the dog walker and the convoy" (inbox #1460 in silky-lemur), "Army convoy should definitely placed for her not at dawn. Otherwise it might have driven away by then" (inbox #852 in minty-dolphin): kept, made up the road just out of her sight.
- "the lesson to learn is to step away (which is the original lesson from the fire truck) so yeah, it should end the day if she follows" (inbox #1460 in silky-lemur): kept; following is the dearest thing in the table above but standing in its way, and stepping away costs the least.
- "frequency order is trucks > explosions > vans > barriers > empty" (inbox #785 in minty-lemur), "no, trucks get placed ahead of her if they're on route." (inbox #1740 in minty-hare): kept in the plan, 288, 209, 69 and 53; she meets fewer trucks than that, for the craters.
- "they're off route blokades" (inbox #1740 in minty-hare): the trucks that bar the escape's streets off her way are other rows, unchanged.
- "maybe sidewalk tiles having some cracks every now and then (from the armored trucks maybe?)." (PLAYTEST-30): cracked ground comes with the days, not from the trucks, as before.
- "new car rule should apply generally. the side is okay came from the smaller draw size earlier -- now this problem doesn't exist anymore" (inbox #2583 in plush-magpie): the front is built; **the sides are open**, in the entry speckled-wombat.
- "after the title shows a few fades to black with short 1s segments of army trucks driving besides her." (PLAYTEST-139): the trailer's scene plays with the new trucks.
- "oh, can you start the trucks in the trucks scene a little bit further down. the first truck is almost off screen already when the scene starts" (inbox #616 in golden-ferret): kept, the scene's first truck starts where it did, `trailer-trucks`.
- "if you draw the spokes they need to be turning." (inbox #2264 in sandy-heron): its steel wheels have no spokes, and turn in three pictures, `tests/test_event_vehicle_wheels.gd`.
- "cars could bop up and down while the wheels stay in the same place" (PLAYTEST-56): its body rides on its wheels.
- "I don't want any pop in" (inbox #598 in olive-hedgehog): made out of sight by its own length, `tests/test_no_pop_in.gd`.
- "it's a general rule that living entities should have some form of movement or animation. And also for some non living things" (inbox #2880): what stands still is named above.
