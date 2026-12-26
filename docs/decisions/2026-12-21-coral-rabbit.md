# coral-rabbit — She walks and runs 1.35 times as fast, and what is timed to her goes with her · 2026-12-22

coral-rabbit's one item.

**The player's words**, direct quotes: "the movement speed can be faster since everything is bigger now" (inbox #2531 in dappled-heron); "the horizontal and vertical block walking time should be the same even if they're visually not the same size" (inbox #2565 in fluffy-koala); after playing 1.35, "I do like the overall horizontal speed though" (inbox #2566 in fluffy-koala). **On the clips of what is built**, her walk and run and the day-3 dog, before and now: "All yes, I might add some comments later but they can go in as is for now" (inbox #2608 in dappled-stork).

**Built.** She walks 124.2 px a second where it was 92 and runs 226.8 where it was 168, the same up and down the screen as sideways, gets up to speed 1.35 times as quickly (945 px a second each second, 700 before) and slows 1.35 times 1.35 as quickly (1640, 900 before), whether she lets go or is steered aside or back. So **a turn, a step aside and a stop take the ground they took**, and an about-turn into a run takes 0.32 s, 0.37 before. **A tap of a key** moves her 1.2 to 1.35 times as far as it did, no more than the city grew: 3.4 px where it was 2.9 for a fifteenth of a second, 7.6 where it was 6.3 for a tenth. Her feet stand as they stood: read off the pictures of a stop and a start beside `main`'s, a foot put down stays on its stone until it lifts (`feet-stop-and-start.webp`). The run goes with the walk, as in the trial they liked.

| What | Before | Now | Why |
|---|---|---|---|
| What chases her at a pursuer's speed (`Tuning.PURSUER_SPEED`: the charging dog, the robber, the guards) | 130 | 175.5 px a second, halfway between her walk and her run | walking loses and running wins by 51 on each side |
| Where the dog and the robber lunge from | 104 and 116 px | 131 and 143 | 0.6 s of their run, as before. The robber's 116 is the player's own answer ("116px, keep every rule", azure-tapir #526), given at the old pace: from his lunge to his catch, her walking into him, it was 0.41 s and is 0.39; at 116 px it would be 0.30 |
| The unmarked van drives at | 130, a car's slowest | 175.5, as fast as what chases her | below |
| The least a run may draw a charger's radius at (`--chargers`) | 0.85 | 1.05 | the waiting dog's radius is 130 px as written and its stand-off 131, so any factor under about 1.01 puts the radius inside it. `chargers=2,1`, the README's old example, is refused for that and is gone from it |
| The van's man runs after a passer-by for at most | 7 s | 8 | people now make way for him from 130 px and not 96, and hurry while they do: to cover his reach after one takes 7.4 s, 6.4 before |
| Loose dog, schoolchildren, street chase, convoy | 132, 120, 150, 120 | 164, 152, 182, 152 | they keep their lead over her walk |
| Horn before a car | 2.2 and 2.9 s | the same | 2.7 of her walks across the road; the contract asks for 2 |
| Cat ahead of her; how near people clear her lane | 184; 96 px | 248; 130 | the same seconds of her walk |
| The cyclist's peak | 18 | 21.6 | his full pass costs 16.0 again; the player said he may not become cheaper (PLAYTEST-144 16). His speed stays 165 |
| The car crash's noise | 50 | 64 | squeezing past it costs 63 of 100 points again, where her pace alone made it 47; it closes the street by costing more than half (the record M118) |
| What counts as a wall (`EventScheduler.WALL_WORTH_OF_COST`) | 0.48 of the meter | 0.36 | a pass is shorter in time, so it costs less; no row changes sides at any heat |
| Day 13's guard chases for | 30 s | 3900 px, 22 s | as much ground as before |
| The masked man on the stairs sets off within | 426 px | 430 | measured on her real body: from 429 to 431 all twelve ways past him come out as before |
| The day-3 dog is shaken off by running no sooner than | 1.5 s after it is made | 1.25 | below |
| The last day's explosions go off within | 890 px, 985 with the longer view (#2758) | 1019 and 1045 | from her run and from how far her view can come, as `main` works them out; it was held at 900 px here until then |
| The road a burning front needs for its engine | 1157 px | 1216 | how far her view can come while the badge is up |
| Her camera's smoothing and look-ahead | 6 and 3 a second | 8.6 and 4.0, worked from her walk | below |
| The lead that grows the longer she goes one way (#2758) | begins after 0.5 s, whole after 3, gone in 1.5 | 0.37, 2.2 and 1.1 s, the same px of her walk; as far as before | below |
| How much faster calm ground fills the sleep meter than a street | 15 (#2625) | 20 | one walk across a park is worth what it was: 0.93 of a full meter in the big one, 0.67 in a small one |
| The steps of what chases her | 3 a second | 3 | the player picked the sprint at three; the pictures' foot covers 86.7 px a cycle and he goes 117, so it slides forward by a quarter of the way while it is down. The guard's jog 2.1, as before |
| How far a bump knocks her | 2.7 px | the same | it has a rate of its own, 900, and does not follow how quickly she stops |
| The squirrels, the pigeons, the alley's mouse, the artwork loaded around her | | follow her walk or her run | none is caught, and nothing loads late |

**Stay as they were:** the people and the cars, the seconds of a day, every other peak, the 1.75 s of a waiting charger's warning. Her running step covers the ground it did, 3.0 times a second and not 2.2.

**Her camera leads her as far as before.** With a fixed smoothing it trailed her by a third more and she stood 22 px behind the middle of the view sideways and 8 up or down, where it was 28 and 14: what comes at her showed later. Worked from her walk it is 28.3 px before and now sideways, 14.6 and 14.6 up or down, read off the windowed game on one seed. A turn, a stop and a start of a run move the view over the same ground in fewer seconds, without a jerk. With `main` at fb439a384 (#2727, she sees as far ahead going up as going down) the further reach up is eased by her walk as the rest of the lead is (`CAMERA_UP_REACH_EASE`, half of it there 0.7 s after she turns up, `main`'s 0.9), and at a steady walk the picture's edge ahead of her feet is 250 px going up, 208 going down and 362 across, `main`'s 249, 207 and 361 (`tests/probes/sandy_quail_view_reach.gd`).

**The lead that grows** (`LeadGrowth`, crisp-sparrow, #2758) was tuned at the old pace. **How far it reaches is the player's and stays, in px on the screen**: 110 across, 45 down, 33 up. **How soon is a stretch walked**: at three seconds she would have gone 373 px of the street before the whole of it is there, and 276 at the old pace, so what lies ahead would show later on the same street. It is worked from her walk, as the rest of her camera is: nothing for the first 46 px, whole after 276, and gone from a way she no longer goes in 138. In seconds 0.37, 2.2 and 1.1 where it was 0.5, 3 and 1.5. The 0.4 s in which a tap or a short stop moves nothing stay, since they are the player's finger and no ground of hers. Read off her own camera (`tests/probes/crisp_sparrow_lead_grows.gd`), `main` at bcdb7b3cf beside this change merged with it:

| With the lead whole | Before | Now |
|---|---|---|
| In the picture ahead of her and behind her, walking across | 469 and 171 px | 470 and 170 |
| The same, walking up; walking down | 280 and 80; 250 and 110 | 281 and 79; 251 and 109 |
| A policeman who chases her from behind is in it for, walking across; up; down | 4.2 s; 2.5; 2.2 | 3.1 s; 1.9; 1.6 |
| The view's top speed as she turns about; from across to up; from up to down | 156 px/s; 111; 126 | 231; 151; 202, the same with no lead that grows |
| As she stops from a walk across | 109 px/s | 148 (117 if it took its old seconds) |
| What is drawn of her comes to the corners the thumbs cover, at the game's reach and at the most a run may ask for | 19 and 12 px | 17 and 11 |
| The furthest corner of her view from her, at the most a run may ask for, of the 553 px past which things are taken away | | 523 |

Four short steps aside, a third of a second each, move the view 28 px across and 31 up or down where it was 24 and 23, with the growing lead and without it: a third of a second takes her farther. Two clips of a walk and a run with turns and stops (`docs/evidence/coral-rabbit-the-lead-at-her-pace-2026-12-24/`), 50 ms a picture, were looked at and the view's step read from each picture to the next: it runs up and dies away at every turn and stop, by at most some 8 px from one step to the next, and swings a little aside and back only as she turns about by way of the side, as it did at the old pace.

**A late answer** (`tests/probes/coral_rabbit_reaction.gd`, through that camera with the lead grown whole, at the game's 30 ticks a second, one answer: turn and run; the cyclist, step aside; `main` at bcdb7b3cf beside this change merged with it). **The last moment an answer still works comes sooner**: about a quarter of a second for somebody walking up or down a street into what comes, half a second standing with it coming from above or below or walking into it from the side, and 0.7 standing with it coming from the side (the dog 2.67 to 1.97, the robber and the guard 2.80 to 2.07), which is ample still. From the badge, walking into the dog, there is 1.30 s. What it means: whoever answers within 0.7 s of seeing the dog gets away, and one who needs 0.8 to 1.0 s got away before and is caught now.

| The last moment she can turn and run and get away | Before | Now |
|---|---|---|
| Day-3 dog, up or down, walking into it, after its badge | 1.57 s | 1.30 |
| The same, after the dog shows | 1.00 | 0.73 |
| The same, standing, after it shows | 1.80 | 1.30 |
| Day-3 dog, sideways, walking into it, after it shows | 1.90 | 1.40 |
| Robber, up or down, walking into him, after his badge | 1.63 | 1.37 |
| The same, after he shows | 1.07 | 0.80 |
| The van's guard, up or down, walking into him, after he shows | 1.03 | 0.77 |
| Robber or guard from above, standing, after he shows | 1.90 and 1.87 | 1.37 |
| Robber or guard from the side, walking into him, after he shows | 1.93 | 1.43 |
| Cyclist, stepping aside, after he shows: up or down, and sideways | 0.73 and 1.50 | 0.70 and 1.40 |
| Waiting dog, robber and roadblock, after they notice her | 1.47, 1.60, 1.73 | 1.37, 1.50, 1.57 |

**The lead that grows gives some of it back**, on both sides alike: before it the dog could be answered until 0.87 s after it showed, and here until 0.63. Somebody who has just turned into a street has that shorter time still, until she has walked some 276 px of it.

**It cannot be `main`'s again while walking away loses.** The screen shows as many px as it did, and she and what chases her close them 1.35 times as fast. **The player's own timing fixes their speed**: walking away, the dog's lunge, 0.6 s of its run, is closed at its speed less hers, and only 175.5 px a second makes that the 2.05 s the player approved. The slowest pursuer the contract allows, 144 px a second, 20 over her walk, was tried before the lead grew: the dog could be answered until 0.73 s after it shows and the robber until 0.80, still sooner than `main`'s 0.87 and 0.90 of then, and from the dog's lunge to its catch it would take 4.35 s with her walking away up or down a street and 11.73 across. For the dog's 0.87 s, walking into it, it would have to come no faster than she walks: at 125 px a second it is 0.83. A longer badge gives nothing to whoever misses it, and half a second is the dog's approved badge. So the game keeps the chasers' speed.

**The van comes up with her.** At a car's slowest pace it gained 6 px a second on somebody walking away, where it was 38. Sent on two real cities with her turning round at its badge and walking away (`tests/probes/coral_rabbit_van_follows.gd`), it stopped for her 232 times of 260 before, 13 times with that pace, and at 175.5 on the deeper blocks 283 times of 332, 85 of 100 where it was 89, after some 3.5 s across the screen and 2.3 up or down it in the middle (7 and 3.5 before). It was 291 before `main` was merged at 797b9a0c9; the cars' new rule at crosswalks (#2597), which the van keeps too, is the likely reason and was not taken apart. **Whoever runs from it gets away as before**: it never stopped for her, on either. A lead of 38 px a second, 162, gave 99: it loses her at the lights.

**The day-3 dog's timing** the player approved holds: from the lunge 0.35 s walking into it, 0.58 s standing (0.60), 2.05 s walking away. Walking away sideways it is 2.05 s too, where a rounding let the dog wait out its approach and it was 3.95; that is mended for every pursuer, with a test. From the badge to the dog showing it is 0.53 s, and 0.55 walking away, as before. From the badge to the catch it is shorter: 1.12 s walking into it (1.32), 1.52 s standing (1.88).

**What an answer to the day-3 dog costs the baby.** The dog comes to its lunge sooner, so it lets go after 1.25 s rather than 1.5, and what a player notices of that is a dog that breaks off a quarter of a second sooner. Measured walking into it up or down a street, her view reaching farther up (#2727): turned and run as it lunges, she pays 11 to 13 points, `main` 8 to 10; within 0.8 s of the badge some 2 points less than on `main` (17.0 for 19.3 at 0.3 s, 7.2 for 8.9 at 0.8 s); and a later answer costs more: 1.0 s after the badge 11 points for 6, and **0.5 s after the dog shows, a beginner who missed the badge, 10 points for 5**. A man put down beside her holds on for the 1.5 s he did, since his chase costs what it did.

**Whole days**, on blocks ten deep, taken before her turn and the van's speed were settled (`8cd658b01` and `805f5b298`) and not again, walked by the route rig to the calm area and home, 26 days: seeds 4242, 7, 63 and 11 on days 1, 3, 5 and 9; 21, 29, 42, 101 and 202 on days 2 and 5. The rig goes round nothing and answers nothing.

| | Before | Now |
|---|---|---|
| Won | 15 | 15 |
| Lost to crying | 2 | 2 |
| Lost to a dog, a cyclist or a car | 9 | 8 |
| Home with the baby awake | 0 | 1 |
| Seconds to the calm area, on the 14 days both reach it | 23.2 | 17.6 |
| Seconds home, on the 14 days both win | 55.1 | 45.4 |
| Highest noise on those days, of 100 | 37 | 32 |
| People walked into on those days | 11.5 | 10.6 |

Seed 4242's day 5 is the one that turned from calm reached to crying, after 15.4 s: the rig walked into twelve people in 14 s, past two men who shout and into a dog walker. Before, it passed the same three and walked into five in 24 s. That is where the people happened to stand: on the way to the calm area it walks into 3.9 people where it was 4.3, over the days that get there, and seed 42's day 2 turned the other way, from crying to home. Walking faster does not make a day cry sooner.

**What else is different, found by measuring.**
- A cyclist sent down her line waits for room more often, a second or so at a time: he comes only where every place she can reach while his badge is up has a way for him, and that reach grew from 260 to 319 px with her run. The forced cyclist's fixed interval in `tests/test_return_patrols.gd` is therefore asked on a drawn street, where he always has room.
- A dog held back by something shut could stand there for good while she stood still: it comes to rest a hair inside its stand-off (131.2998 of 131.3 px), and a held lunge's notice stood still for as long as it was inside. The pause now takes the stand-off's tolerance, as the lunge does (`EventPursuit.pause_a_held_notice()`); `main` rests at exactly 104 px.
- A pass costs less where nothing was done about it: loose dog 24 to 20 points, schoolchildren 14 to 11, street chase 8 to 6, fire engine 32 to 28, convoy 30 to 23. The convoy is now under the 25 that earned it a badge and keeps the badge.
- The loose dog no longer earns an amber caret (30 points projected, the line is 40; it was 40).
- A walker who turns back from a waiting dog, robber or roadblock is out of its reach sooner (the tightest 0.57 s early, was 0.17).
- The roadblock of the escape still catches everybody who walks past it, farther on: 293 to 411 px behind the band, where it was 30 to 217.
- Pushed along a wall of posters, she slides 50 px before the first tears (37 before).
- A van that takes people stops 138 px or more from her (120), so up or down a street it stops less often for somebody who stands still.
- **What drives counts her quicker turn** (`HerGround.seconds_to_reach()`, #2597): it took her to speed up at one rate, and since a step aside is quicker than a start now, it said 0.221 s where she needs 0.200. It asks `Tuning.quickness()`, as her own step does, so a car still makes sure of her in time. The fire engine and the unmarked van, which stand or drive and never crawl, stand for somebody within some 2 px of the curb's edge, half a px more than before (the police car goes past at a crawl since #2757): in 120 staged passes of a fire engine it was near her and driving 10 times where it was 15, and struck or touched her in none.
- Walking east, the standing foot strays 0.4 to 0.8 px in 13 of 16 standings, 1.4, 2.5 and 10.4 in three; people walk close by her there, but whether they are the reason was not found. Her run was not measured: its pictures and their ground are the same.

**The cars at crosswalks at her new pace.** The table of a car and her at one junction (`tests/probes/plush_lark_table.gd`, plush-lark's), both seeds, 13,152 cases, this change before the mends below beside `main`: struck 71 where it was 54, touched 218 where it was 186. By whose the crosswalk was as she set out:

| She goes over | struck, `main` | struck, now | who errs |
|---|---|---|---|
| the main road on red | 27 | 35 | she |
| the main road in the dark, where the cars owe her their horn | 23 | 25 | she |
| the main road while its light for people on foot is green | 0 | 2 | below |
| the side street beside the main road, always hers | 4 | 8 | below |
| an ordinary street, always hers | 0 | 1 | below |

Eighteen of the cases struck now and not on `main` were followed tick by tick on both, all of those on green and on the ordinary street among them.

- **Cars that counted on her old pace, mended.** A car looked for a crosswalk near her only once she was on that street's sidewalk, 72 px before the curb: 0.43 s at her old run, 0.32 at this one, and the fastest car needs 0.55 to stand. It counts now from as far off as she runs in that time, 146 px (`CrosswalkWish.COMES_TO_IT`). Where she comes to next as she cuts a corner was hers up to 56 px beside the paint, a third of a second of her old run; it is a third of a second of this one, 76 px (`CrosswalkWish.CUTS_THE_CORNER_BY`). And who walks to the road aslant has the ground beside the paint from her last steps to the curb, not from the road on. Four of the eighteen are spared by it.
- **Not the crossing at all**, four: over the far sidewalk already, she ran on for as many seconds as before and so farther, out over the next road. The probe ends a case by ground now, 60 px past the curb.
- **The other ten.** Two are over the main road on red, in front of a car that drives along it at 135 and 155 px a second, where she errs. Eight cut the corner or run on out of the junction: a car that brakes as hard as it can is at 20 to 30 px a second as she runs into its front, but for one that turns at 70. Some are on ground of hers and some on none; those where she set out with the right are told one by one below.

**A car counts her before she is level with it.** She runs faster than any car drives, 227 px a second to 185, so one she is behind is not away from her for driving on; at 168 she came level with the slower ones only, and seldom. The question a car asks of its way (`WayPastHer`) left out everybody wholly behind its rear end. So a car held its speed until she was level with that end and only then braked as hard as it can, with too little time left, and stood or drove with its front where she turned. Now it goes no faster, with her behind it, than it can stand from before she could be in front of its middle, which is where it strikes (`WayPastHer._before_she_is_in_front()`, `VehicleTouch.seconds_until_in_front()`). It is asked only while the car is over ground she may cross or still comes to it, and it neither holds a car before a junction nor makes one stand. `CarStrategy` has no rule of its own for it and is `main`'s, line for line. `tests/test_way_past_her.gd` holds the pace, `tests/test_vehicle_touch.gd` the time to its front, and `tests/test_car_strategy.gd` twelve runs up on a car from behind, seven of which are struck without it and two more without the next mend.

**And her crosswalk counts for a car as she runs to it along the road.** On its road she had the ground beside it only once she was within 56 px of the paint: a third of a second of her old run, a quarter of this one. She has it now as she will be there within the 0.6 s a car looks ahead for her (`CrosswalkWish`, held by `tests/test_crosswalk_wish.gd`).

**Tried before, and gone with it: when a car should drive on instead of braking.** It answered the late brake and not its cause. A car drove on where she came up from behind faster than it drove and it could not stand in time, first only with her on the road and, as she then ran, never in front of it (that spared seed 2, cell 353, case 8 of the table below), then also where its middle was off the crosswalk before she could be level with it, and then on even as she turned toward it. Each condition answered strikes the one before had made, and the last review found the next two: with her line leaning up to 72 degrees toward the car's way a car let go of its brake for a tick as she stepped out, since for that one tick she seemed to miss it (staged below: seed 0, case 178, on an ordinary crosswalk), or kept its speed with 17 ticks left where it needed 12, since it had begun to go on. In a third (case 495) it braked in time by its own rule, from the tick she was level with its rear end, and that was too late.

**Staged beside a car** (`tests/probes/coral_rabbit_beside.gd`): 1,500 runs from behind a car that goes straight on, along the sidewalk and turning onto a crosswalk that is hers ahead of both (an ordinary street, and the side street at the main road with the power out and in its green). Struck with cars 52 by 28 px and those earlier rules: 75, 16 and 11 as they were added to, 11 with none, and `main`, at her old pace, 0. At a walk, 750 runs, nobody.

**With those rules**, the whole table of both seeds, 13,152 cases, still with the small cars: struck 58 and touched 201, where it was 71 and 218 before them. Over the main road on red 30 and in the dark 24, where she errs. **Where the crosswalk is hers as she sets out**, 9,056 cases: struck 4, and `main` strikes her in none of the four.

| Case | Where she is struck, and whether that ground is hers | Why the car could not spare her |
|---|---|---|
| seed 1, cell 158, case 12: the main road dark, the car turns round, she is over the side street | 18 px beside the paint, on the road: hers | she stands half way as it passes her and runs off slantwise into its way; it brakes as hard as it can from her first step, from 90 px a second, and has not stood when she reaches its front, 7 ticks later |
| seed 1, cell 368, case 1: over the main road on green | 13 px beside the paint, on the road: hers, as the road up to 56 px beside it is | it already brakes as hard as it can on the tick before she turns off the paint, so no car could have known |
| seed 2, cell 207, case 2: she set out over the side street, which is hers; the car turns at 70 px a second | the main road's crosswalk, red for her: not hers | she errs |
| seed 2, cell 402, case 13: she set out over the side street | 84 px past the paint, on the far side of the junction: not hers | she runs on through the junction |

**Beside the crowd's cars at their real size** (#2713 at 4d1bf775d merged in, before #2714). Everything above was measured with cars 52 by 28 px. Measured again with the real ones, 88.5 by 46.4 px of ground, those cars at her old pace beside them at this one. The junction table is asked over its two parts that a car drives through her ground in: a car that turns, over the two crosswalks it turns over, and a car that goes straight on, over all four; both seeds, 16 cases a cell.

| | Real cars, old pace | Real cars, this pace |
|---|---|---|
| Staged beside a car, 1,500 runs: struck, touched | 0, 13 | 0, 22 (11 and 142 with the small cars, before the mends above) |
| A car turns at her corner, 3,328 cases: struck, touched | 9, 58 | 11, 59 |
| A car goes straight on, 3,264 cases: struck, touched | 27, 76 | 30, 73 |
| Of all these, struck on a crosswalk that was hers | 0 | 0 |
| She stands 0 to 14 px behind the curb's edge, 120 places, three cars each: places every car goes past her at, and the nearest any comes | 120, 2.6 px | 120, 2.6 px |
| The horn before a car that drives at her, on a road of 96 and of 128 px, at 130 to 185 px a second | 2.20 and 2.90 s | the same |
| That she needs to walk over the road, and twice that, which the contract asks for | 1.04 and 1.39 s; 2.09 and 2.78 | 0.77 and 1.03 s; 1.55 and 2.06 |

So no wait at the curb becomes a wait for good, and the horn leaves her more time than it did.

**Struck at this pace and not at the old**, 14 of the 41, each followed tick by tick; 9 were struck at the old pace only.

| Cases | What happens |
|---|---|
| the car drives straight on: seed 1, cells 129/10, 144/8, 144/12, 145/3 | she walks or runs over the dark main road in front of a car that keeps its speed. **Its horn is no warning here**: she steps into its way from beside it, so it starts 0.1 to 0.4 s before the strike. What she has is the sight of the car, which is in view all the while. The 2.2 and 2.9 s of horn are for somebody who is in its way already |
| seed 1, cells 193/15, 209/10, 384/10 and 401/7; seed 2, cell 401/6 | the same over the main road on red, in some of them cutting the corner |
| seed 1, cell 401/11 | she sets out over the main road as her light ends and cuts so far that she runs on up the middle of the junction, 160 px from where she began, into a car that slowed for her while she was at the crosswalk and goes on once she is off it |
| seed 2, cell 195/4 | she set out over the side street, which is hers, crossed it and walked on out over the main road on red, 155 px from where she began |
| the car turns: seed 1, cell 277/4; seed 2, cells 196/11 and 388/11 | over the main road on red or as her light has just ended; the car brakes and is at 0 to 34 px a second as she runs into its front |

In all fourteen she errs, in front of a car she can see. In none did a car count on her old pace.

**Not measured:** the rest of the table with the real cars, the half turn in the junction and the turning car at the crosswalks it does not drive over.

**Tried: standing up to 76 px beside the paint as being at the crosswalk too.** It spared two more, both cutting over the middle of the main road's junction, in the dark and as the light had changed; but the middle of that junction was then hers for only standing there, and cars stood for her where they owe a horn (`tests/test_tuning_fairness.gd`).

**A car keeps over for her as she runs up beside it.** The earlier braking had a price of its own, and so had her pace without it. A car goes past somebody at the curb's very edge only by keeping over inside its lane, which it does while it drives (golden-pelican-tiny-llama), and it began to only once she was beside it. It slows for her before that now, and once it stands it cannot steer. So where she ran up along the curb and stopped at its edge ahead of a car, no more than 12 px from its road, it stood there for as long as she did: in 5 of 364 staged runs, and in none on `main`. It counts her now from where she comes to within the 0.6 s a car looks ahead for her as well, along the street and across it (`LaneBerth.beside()`, the events' cars too): none of 743 runs in two draws, nor of 757 at a walk. `tests/test_lane_berth.gd` holds what it counts, and `tests/test_car_past_the_curb.gd` has her run up on a car and stop, two of whose twelve cases fail without it.

**With all three, on `main` at 5adba7163**, beside the crowd that looks (#2766) and at the cars' real size. Both sides are asked with one probe, which ends a case by ground; `main`'s own ends it by time, so an earlier count had 10 for its turning car where this has 9.

| | `main`, old pace | This pace, before the mends | Now |
|---|---|---|---|
| Staged beside a car, 1,500 runs, her line up to 54 degrees toward the car's way: struck, touched | 0, 13 | 0, 31 | 0, 18 |
| The same up to 72 degrees (`BESIDE_SLANT=0.8`), as the last review staged it | 0, 13 | 7, 41 | 0, 18 |
| With somebody of the crowd on the crosswalk too (`BESIDE_PEOPLE=1`) | 0, 13 | 7, 38 | 0, 18 |
| With her stopping, turning back or waiting too, and a second car behind in half of them (`BESIDE_DOES=1`) | | | 0, 22 |
| The junction table, both parts, four draws, 26,368 cases: struck, touched | 70, 258 | | 80, 271 |
| She stands 0 to 14 px behind the curb's edge: places every car goes past her at, of 120, and the nearest | 120, 2.6 px | 120, 2.6 px | 120, 2.6 px |

**Whether the table's strikes above `main`'s are chance.** The first two draws have 41 where `main` has 36. Two more were asked on both sides: 39 and 34. Draw by draw it is 24 and 17, 17 and 19, 25 and 21, 14 and 13. Of all 26,368 cases 29 are struck only here and 19 only on `main`; chance alone parts 48 cases as unevenly or more in one of five such counts, so the ten may be chance and may not. **What they are is the same in each**: the fifteen of the new draws were followed tick by tick like the fourteen above, and in every one she is on the main road, on red, in the dark or as her light ends, or in the middle of the junction, and runs into the way of a car she could see. By whose the crosswalk was as she set out: over an ordinary street 0 struck and 0 on `main`, over the main road on green 0 and 0, on red 46 and 40, in the dark 28 and 27, over the side street 6 and 3, all of these past that crosswalk and out on the main road. In none a car counted on her old pace.

**Run up on a car with a good half second before it**, 720 places set by hand: along the curb and out onto the crosswalk at 20 to 75 degrees it struck her in 51 of 240 before and in none now, as on `main`; slantwise over the road from its far side in 109 of 480, 13 of them on the crosswalk, and in 38 now, none on it, where `main` strikes her in 43. What is left there is 25 to 86 px before the paint: she runs out of the middle of a block across a car's lane, and a car waits for her only as she comes near the crosswalk. **Set down with a quarter of a second before it**, 60 px, beside a car at 185 px a second, 18 of 240 more are struck, 16 on the crosswalk, and none on `main`. No play comes to that: with her that near and running, the car would have slowed already. In the staged runs above she comes from 160 px and more behind.

**What a car loses to somebody it would never meet** (`tests/probes/coral_rabbit_never_meets.gd`): she goes along the sidewalk beside a car that drives straight on, and at the corner goes on over the other street or turns away, never onto its road. Every case is driven with her and with nobody there. It is slowed more often than on `main`, by more than a quarter of a second, and loses little:

| | `main`, old pace | This pace, before the mends | Now |
|---|---|---|---|
| She runs, 387 cases: slowed, and lost on average | 205, 0.47 s | 283, 0.52 s | 331, 0.63 s |
| She walks, 396 cases | 91, 0.38 s | 162, 0.57 s | 169, 0.61 s |

Most of the difference is her pace: she comes up with more cars. The mends add a tenth of a second to a car she runs past. That is what it takes, since she may turn onto the crosswalk at any step. **Where she runs up and stops at the corner** the tenth does not hold: a car loses 3.0 s there on average, 2.5 before the mends and 1.6 on `main`, which is the wait she is owed at a curb, begun sooner.

**No car stands longer for it.** Standing at three corners each of two cities on days 1 and 9 (`tests/probes/leafy_magpie_who_meets_whom.gd`), the longest a car stood at the head of its queue is 8.8 s and 8.4 on `main`, none as long as 10; the longest somebody of the crowd waited at a curb 10.6 s, once, and 7.2 on `main`; one of them was driven through on either side. With her walking back and forth over a crosswalk, six days of two minutes (`tests/probes/plush_lark_cars_at_crosswalks.gd`), cars stood for her 257 car-seconds, 143 of them inside a junction, where it is 344 and 362 in two runs on `main`, 160 and 166 of them inside; 53 stands were longer than 12 s, the longest 55, and 65 and 60 s on `main`. **Two runs of the same day are not the same there**: day 1 of city 4242 had 17 such stands once and 4 the next time, so one run of it says nothing.

**The tick beside `main`'s** (#2779 on both sides), a junction staged full of cars, two rounds in turn on a busy machine (load 7 to 10 on 24 threads), the mean of the crowd's tick in ms (`tests/probes/plush_lark_tick_cost.gd`):

| | `main` | Now |
|---|---|---|
| Her walking over: the main road; ordinary streets | 4.5 and 4.5; 5.2 and 5.3 | 4.9 and 5.1; 5.5 and 5.6 |
| Her at the corner: the main road; ordinary streets | 2.9 and 2.8; 3.2 and 3.1 | 3.4 and 3.3; 4.0 and 4.0 |

So the crowd's tick costs 0.3 to 0.9 ms more with sixteen cars round her, which is the cars asked of her. On eight real days with her walking over the main road, this and `main` one after the other at a load of 8 to 9, the cars asked of her cost 0.19 to 0.89 ms a tick here and 0.17 to 0.97 on `main`, day by day at most 0.08 ms more, and the whole tick was dearer by at most 0.13 ms (the review of #2615).

**Tried and not needed:** the first mend beside the old rules of when a car drives on. The mend alone leaves nobody struck, so they went.

**The police car at its real size** (#2757), met on the patrol routes of eight cities (`tests/probes/coral_rabbit_police_car.gd`), 535 encounters here and the same 535 on `main` at bcdb7b3cf. The car sets out just out of her view and up to 200 px farther; it drives 74 px a second on both. A man it lets out goes at a pursuer's speed.

| What she does | | Before | Now |
|---|---|---|---|
| Stands, 131 times | its man gets out, and reaches her | 131 and 131 | 131 and 131 |
| | he is out, after the car first shows | 2.80 s (the least 1.47) | 2.80 (1.47) |
| | what it lands on her, on average | 64 points | 61 |
| Walks to meet it, 112 times | the car is level with her, after it first shows | 2.67 s (the least 1.80) | 2.15 (1.53) |
| | its man gets out, and reaches her | 77 and 61 | 59 and 58 |
| | what it lands on her, on average | 41 points | 33 |
| The same, and runs from its man half a second after he is out | he reaches her | none of 77 | none of 59 |
| | what it lands on her, on average | 13 points | 11 |

So who walks on is still reached and who runs still gets away. **For somebody walking toward it the car stops less often**, 59 times of 112 where it was 77: the two close 1.2 times as fast, and more often it is past her before it has a place to stop. Walking on with the car behind her, it reaches the end of its way before it comes up with her, on both. At the curb's very edge it goes past her as on `main` (`tests/test_event_car_past_the_curb.gd`, which passes at her pace). **The raid before her door** (day 10) comes only once she is out of its sight, so her pace moves nothing of when; its cars let nobody out for her. Walking past costs less, as everything does: the van 27 points where it was 36, on the line it stands nearest to, and the police car 2.7 where it was 3.3 (`docs/COSTS.md`).

**The saved scenes and the recorded walks.** Every scene under `scene-recipes/` is the one of the deeper blocks (#2625) with its legs 1.35 times shorter in time, and its ticks, its length and its picture's moment moved with them. No observation was dropped and no distance or count changed. The people, the cars, the fire engine, a guard's check and the neighbor's walk home take the seconds they took, so some scenes were set by a traced run: on day 11 she stands 3.2 s after reading the mark (the same people and a car are in the picture), at the fire she stands 7 px farther up the street, since a step nearer the baby cries before the scene is over, on day 9 she goes some 60 px farther along the street before she turns (the cat crosses farther ahead of her), and on day 10 she reaches the neighbor sooner, so the walker and the car are asked for after the warning and not before it. The trailer's dog starts 470 px from her and not 431, since its stand-off is longer. The three walks `tests/test_route_rig.gd` holds the rig to were recorded again: days 6 and 10 go the way #2625 recorded them, and day 12's goes on up the same street past (3308, 1890), where that one turned west. Day 12's was recorded once more after `main` was merged at 797b9a0c9: at one corner she goes a little farther up the street before she turns and is some 66 px behind from there. It passes at the head before that merge (a70aae314) and `main`'s own walk of day 12 did not change with those commits, so what moved it is one of them at her pace; the cars' new rule at crosswalks (#2597) is the likely one and it was not taken apart. `main` at cca8ed4fa, the modelled fronts, moves none of the three. Day 12's was recorded again after `main` at 44f0d126a: from its twenty-second sample on she is some 66 px farther along the same way, one corner taken sooner; the merge alone moves it, and the cars' mend above does not. Which of the three merged changes it is was not looked into. Day 6's was recorded again after `main` at 7cac8c393, with walkers who wait at red (#2719) and event walkers she bumps into (#2726): on a straight, some 2 s in, she is pushed 7 px aside and is back within 2 px; `main`'s own walk of day 6 passes there. The bump is the whole cause: with it switched off and the walkers at red as they are, her walk is the one recorded before. After `main` at 54255b063, whose routes keep out of alleys (#2725), all three were recorded again: each takes `main`'s way at her pace where the old way turned elsewhere, day 6 from its sixth sample, day 10 from its twenty-seventh and day 12 from its twentieth. The three scenes #2725 moved to other streets (the trailer's turn to the other sidewalk and its army trucks, and day 13's roadblock) stand on those streets with their walks at her pace; the roadblock's is `main`'s new walk with its legs re-timed as the old one's were. After `main` at 0ed23d209, whose blockers fill a sidewalk (#2776), all three were recorded again; the cars' mends move none of them. Day 6's comes to its mark as before and then turns back, since the day's task lies elsewhere now; day 10's goes the same way, some 27 px ahead from its twenty-eighth sample; and day 12's goes round one corner otherwise from its twenty-fifth.

**Day 6's walk was recorded once more** after `main` was merged at b432a7247. Up to the day's mark it is the walk it was. #2714 gives the parked vehicles their real size, so the day's events are laid out anew, and the day's task lies at (5296, 810) where it was at (6416, 1890): from the mark she goes west and not back south. It ends a sample short of the task now. With #2713 alone merged in, all three walks held as they were.

**The run log `tests/test_observers.gd` holds was recorded again** after `main` was merged at 4dc0b76c3. She comes out of her door on foot since #2756, before the day begins, and at this pace that takes about a quarter of a second less. The neighbor who leaves for work walks on meanwhile, so as day 1 begins he is 142 px from her and not 161, and as day 2 begins he is still near enough (36 px) for a line of his own. Nothing else in the log moved.

**The 27 saved scenes play through** on that merge as they are, `trailer-city` past the 90 s the tool gives a scene.

**After `main` was merged at bcdb7b3cf and 6ffb1a191** a scene's crowd is met at any time of its play and no longer at one tick (#2775), so none of the ticks this change had moved for it matters; the numbers of people and cars asked for are `main`'s. Day 12's walk has the two new last legs the playground gave it (#2755), at her pace. She touches the swing there after 11.1 s, and the robber the task sends reached her two ticks before the scene was over, where `main` ends just before he does: the scene is 0.3 s shorter and asks for the task and the cat 9 and 10 ticks sooner. `trailer-park-circle` ends 24 px from where it began and fails its last observation, here and on `main` since #2755; it is not mended here.

**The escape's walks, timed again** on the deeper blocks, four cities (555001, 8081, 31415, 77) and both ways out, by the route rig, which nothing can catch: seven get out after 61 to 156 s of the 180, where at her old pace seven took 88 to 173, so the longest has 24 s to spare and not 7. The eighth, 555001's tunnel, runs out of time through the rig's own fault, and is no place a player is stuck in: twice a roadblock's guard is on her heels, and while he runs beside her the rig goes on keeping off the ground round him as if he stood there, so every new way leads back; once he gives up she goes straight on, and the time ends some seconds before the exit. At her old pace that was the same city's bridge. The rig is older than this change, and the other seven times may be longer than they need be for the same reason.

**What it replaces.** curly-marmot's plan, section 4, kept her at 92 px a second. One walk and one run stays (PLAYTEST-27).

**Rejected.** The old acceleration: the van's man's one second of notice was then shorter than her answer. Scaling it and the slowing with the speed alone (945 and 1215): a turn then takes a third more ground, and four late answers that got away before were caught. Both by 1.35 twice (1276 and 1640): a tap of up to a tenth of a second then moved her 1.8 times as far. A turn straight aside as slow as a start: the cyclist then caught her a full second after he shows sideways. The whole first step as room outside her view for what is sent at her: the day-3 dog's half second from badge to dog was then 0.67 s for somebody walking away. The masked man's distance worked from equal seconds: 575 px, which loses ways that got past him. Mending a missed badge with longer warnings: the times to a catch are the player's.

**Picks, open to the player's overturn:** the run with the walk; that a car slows for her from farther off a corner (146 px); that a car slows for somebody who runs up behind it before she is level with it, and keeps over for them, so that it is a little slower past somebody who only runs by; every number in the table but the walk, the car crash's 64 in place of 50 among them; how quickly she gets up to speed and slows; the day-3 dog's 1.25 s; the van's speed; the robber's 143 px in place of the player's 116; the convoy's badge; the camera, and that its lead grows over the same stretch of street and not in the same seconds; the reaction after a missed badge as it is.

**For the escape with two hallways** (#2586): its masked man needs his own distance, measured on her real body the same way.

**Clips, and every day of the table:** `docs/evidence/coral-rabbit-her-pace-2026-12-22/`; the growing lead: `docs/evidence/coral-rabbit-the-lead-at-her-pace-2026-12-24/`.
