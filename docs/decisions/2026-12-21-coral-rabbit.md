# coral-rabbit — She walks and runs 1.35 times as fast, and what is timed to her goes with her · 2026-12-22

coral-rabbit's one item.

**The player's words**, direct quotes: "the movement speed can be faster since everything is bigger now" (inbox #2531 in dappled-heron); "the horizontal and vertical block walking time should be the same even if they're visually not the same size" (inbox #2565 in fluffy-koala); after playing 1.35, "I do like the overall horizontal speed though" (inbox #2566 in fluffy-koala). **On the clips of what is built**, her walk and run and the day-3 dog, before and now: "All yes, I might add some comments later but they can go in as is for now" (inbox #2608 in dappled-stork).

**Built.** She walks 124.2 px a second where it was 92 and runs 226.8 where it was 168, the same up and down the screen as sideways, and speeds up and slows in the same proportion (945 and 1215), so an about-turn takes the 0.37 s it took. The run goes with the walk, as in the trial they liked.

| What | Before | Now | Why |
|---|---|---|---|
| What chases her at a pursuer's speed (`Tuning.PURSUER_SPEED`: the charging dog, the robber, the guards) | 130 | 175.5 px a second, halfway between her walk and her run | walking loses and running wins by 51 on each side |
| Where the dog and the robber lunge from | 104 and 116 px | 131 and 143 | 0.6 s of their run, as before |
| Loose dog, schoolchildren, street chase, convoy | 132, 120, 150, 120 | 164, 152, 182, 152 | they keep their lead over her walk |
| Horn before a car | 2.2 and 2.9 s | the same | 2.7 of her walks across the road; the contract asks for 2 |
| Cat ahead of her; how near people clear her lane | 184; 96 px | 248; 130 | the same seconds of her walk |
| The cyclist's peak | 18 | 21.6 | his full pass costs 16.0 again; the player said he may not become cheaper (PLAYTEST-144 16). His speed stays 165 |
| The car crash's noise | 50 | 64 | squeezing past it costs 63 of 100 points again, where her pace alone made it 47; it closes the street by costing more than half (the record M118) |
| What counts as a wall (`EventScheduler.WALL_WORTH_OF_COST`) | 0.48 of the meter | 0.36 | a pass is shorter in time, so it costs less; no row changes sides at any heat |
| Day 13's guard chases for | 30 s | 3900 px, 22 s | as much ground as before |
| The masked man on the stairs sets off within | 426 px | 420 | measured: from 418 to 421 all twelve ways past him come out as before |
| The last day's explosions go off within | from her run | the same, at most 900 px | nothing stands farther off than that |
| Her camera's smoothing and look-ahead | 6 and 3 a second | 8.6 and 4.0, worked from her walk | below |
| The squirrels, the pigeons, the alley's mouse, the artwork loaded around her | | follow her walk or her run | none is caught, and nothing loads late |

**Stay as they were:** the people and the cars, the seconds of a day, every other peak, the 1.75 s of a waiting charger's warning. Her running step covers the ground it did, 3.0 times a second and not 2.2.

**Her camera leads her as far as before.** With a fixed smoothing it trailed her by a third more and she stood 22 px behind the middle of the view sideways and 8 up or down, where it was 28 and 14: what comes at her showed later. Worked from her walk it is 28.3 px before and now sideways, 14.6 and 14.6 up or down, read off the windowed game on one seed. A turn, a stop and a start of a run move the view over the same ground in fewer seconds, without a jerk.

**A late answer** (`tests/probes/coral_rabbit_reaction.gd`, through that camera, one answer: turn and run; the cyclist, step aside). Counted from the badge or the raised hand, whoever got away after 0.3, 0.5, 0.8 or 1.0 s still does. The tightest is the day-3 dog met going up or down the street and answered after a full second: 31 px clear, 74 before. Counted from when the thing itself shows, so with the badge missed: half a second late, up or down the street, the dog now catches her (67 px clear before), and the robber and the van's guard sent after her pass at 33 and 32 px (80 and 79 before). At 0.8 s all three caught her before too. Sideways nobody who got away is lost.

**The day-3 dog's timing** the player approved holds: from the lunge 0.35 s walking into it, 0.58 s standing (0.60), 2.05 s walking away. Walking away sideways it is 2.05 s too, where a rounding let the dog wait out its approach and it was 3.95; that is mended for every pursuer, with a test. From the badge to the catch it is shorter: 1.12 s walking into it (1.32), 1.52 s standing (1.88).

**Whole days**, walked by the route rig to the calm area and home, 26 days: seeds 4242, 7, 63 and 11 on days 1, 3, 5 and 9; 21, 29, 42, 101 and 202 on days 2 and 5. The rig goes round nothing and answers nothing.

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
- A pass costs less where nothing was done about it: loose dog 24 to 20 points, schoolchildren 14 to 11, street chase 8 to 6, fire engine 32 to 28, convoy 30 to 23. The convoy is now under the 25 that earned it a badge and keeps the badge.
- The loose dog no longer earns a red caret (30 points projected, the line is 40; it was 40).
- A walker who turns back from a waiting dog, robber or roadblock is out of its reach sooner (the tightest 0.57 s early, was 0.17).
- The roadblock of the escape still catches everybody who walks past it, farther on: 293 to 411 px behind the band, where it was 30 to 217.
- Pushed along a wall of posters, she slides 50 px before the first tears (37 before).
- A van that takes people stops 141 to 156 px from her, up or down a street (120 to 156).
- Walking east, the standing foot strays 0.4 to 0.8 px in 13 of 16 standings, 1.4, 2.5 and 10.4 in three; people walk close by her there, but whether they are the reason was not found. Her run was not measured: its pictures and their ground are the same.

**The saved scenes and the recorded walks.** Every scene under `scene-recipes/` covers the ground it covered: its legs are 1.35 times shorter in time, and its ticks, its length and its picture's moment moved with them. No observation was dropped and no distance or count changed. The people, the cars, the fire engine, a guard's check and the neighbor's walk home take the seconds they took, so eleven scenes were set by a traced run of each: on day 11 she stands 3.2 s after reading the mark (the same people and a car are in the picture), at the fire half a second before she turns away (the engine drives in while she is there), on day 9 she goes some 60 px farther along the street before she turns (the cat crosses farther ahead of her), and on day 10 she reaches the neighbor sooner, so the walker and the car are asked for after the warning and not before it. The three walks `tests/test_route_rig.gd` holds the rig to were recorded again over the same ground.

**Day 14's scene steps down the sidewalk for a tenth of a second first.** Played with no screen, the view stops following her at one place west of the station's door, at her old pace too; the old scene passed because the cat ran inside the picture that stood still. In a window the view follows her to the door. Why it stops with no screen was not found.

**What it replaces.** curly-marmot's plan, section 4, kept her at 92 px a second. One walk and one run stays (PLAYTEST-27).

**Rejected.** The old acceleration: the van's man's one second of notice was then shorter than her answer. The masked man's distance worked from equal seconds: 575 px, which loses ways that got past him. Mending a missed badge with longer warnings: the times to a catch are the player's.

**Picks, open to the player's overturn:** the run with the walk; every number in the table but the walk, the car crash's 64 in place of 50 among them; the convoy's badge; the camera; the reaction after a missed badge as it is.

**For the escape with two hallways** (#2586): its masked man needs his own distance, measured on her real body the same way.

**Clips, and every day of the table:** `docs/evidence/coral-rabbit-her-pace-2026-12-22/`.
