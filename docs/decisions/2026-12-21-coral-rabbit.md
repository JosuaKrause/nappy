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
| The last day's explosions go off within | from her run | the same, at most 900 px | nothing stands farther off than that |
| Her camera's smoothing and look-ahead | 6 and 3 a second | 8.6 and 4.0, worked from her walk | below |
| The squirrels, the pigeons, the alley's mouse, the artwork loaded around her | | follow her walk or her run | none is caught, and nothing loads late |

**Stay as they were:** the people and the cars, the seconds of a day, every other peak, the 1.75 s of a waiting charger's warning. Her running step covers the ground it did, 3.0 times a second and not 2.2.

**Her camera leads her as far as before.** With a fixed smoothing it trailed her by a third more and she stood 22 px behind the middle of the view sideways and 8 up or down, where it was 28 and 14: what comes at her showed later. Worked from her walk it is 28.3 px before and now sideways, 14.6 and 14.6 up or down, read off the windowed game on one seed. A turn, a stop and a start of a run move the view over the same ground in fewer seconds, without a jerk.

**A late answer** (`tests/probes/coral_rabbit_reaction.gd`, through that camera, one answer: turn and run; the cyclist, step aside; `main` at 63ff4db96 and this change at 5480e3711, one run each). **Whoever got away before still does**, at 0.3, 0.5, 0.8 and 1.0 s, counted from the badge or the raised hand and counted from when the thing itself shows. The nearest it comes, against a catch of 26 px (the cyclist's 33):

| Walking into it, answered | Before | Now |
|---|---|---|
| Day-3 dog, up or down, 1.0 s after its badge | 74 px | 40 |
| Day-3 dog, up or down, 0.5 s after it shows | 67 | 30 |
| Robber, the same | 80 | 42 |
| Van's guard, the same | 79 | 41 |
| Day-3 dog, sideways, 1.0 s after it shows | 112 | 35 |
| Cyclist, sideways, 1.0 s after he shows | 42 | 35 |

At 0.8 s after they show, up or down, the first three caught her before too. The margins are thinner than they were; the dog's 30 px is 4 clear of its catch.

**The van comes up with her.** At a car's slowest pace it gained 6 px a second on somebody walking away, where it was 38. Sent on two real cities with her turning round at its badge and walking away, it stopped for her 232 times of 260 before, 13 times with that pace, and 232 times at 175.5, after some 5.3 s across the screen and 2.6 up or down it in the middle (7 and 3.5 before). **Whoever runs from it gets away as before**: it never stopped for her in 260 tries, on either. A lead of 38 px a second, 162, gave 99: it loses her at the lights.

**The day-3 dog's timing** the player approved holds: from the lunge 0.35 s walking into it, 0.58 s standing (0.60), 2.05 s walking away. Walking away sideways it is 2.05 s too, where a rounding let the dog wait out its approach and it was 3.95; that is mended for every pursuer, with a test. From the badge to the dog showing it is 0.53 s, and 0.55 walking away, as before. From the badge to the catch it is shorter: 1.12 s walking into it (1.32), 1.52 s standing (1.88).

**What an answer to the day-3 dog costs the baby.** The dog comes to its lunge 0.17 s sooner. Held to the old 1.5 s, it ran on behind whoever turned as it lunged: 1.0 s of running up or down a street and 23 points on the bar, 0.75 s and 16.5 before. It lets go after 1.25 s now, so that answer is 0.75 s and 17 points. What a player notices is a dog that breaks off a quarter of a second sooner. It evens out over how soon she answers and not at each: turned and run within half a second of the badge, she pays 2.5 points less than before (16.4 for 19.0, 12.3 for 14.8); 0.8 s after the badge, or 0.3 s after the dog shows, up or down, 7 points more (17 for 10), because the dog is out and near by then; a full second after the badge, 3 less. A man put down beside her holds on for the 1.5 s he did, since his chase costs what it did.

**Whole days**, taken before her turn and the van's speed were settled (`8cd658b01` and `805f5b298`) and not again, walked by the route rig to the calm area and home, 26 days: seeds 4242, 7, 63 and 11 on days 1, 3, 5 and 9; 21, 29, 42, 101 and 202 on days 2 and 5. The rig goes round nothing and answers nothing.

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
- The loose dog no longer earns an amber caret (30 points projected, the line is 40; it was 40).
- A walker who turns back from a waiting dog, robber or roadblock is out of its reach sooner (the tightest 0.57 s early, was 0.17).
- The roadblock of the escape still catches everybody who walks past it, farther on: 293 to 411 px behind the band, where it was 30 to 217.
- Pushed along a wall of posters, she slides 50 px before the first tears (37 before).
- A van that takes people stops 139 px or more from her (120), so up or down a street it stops less often for somebody who stands still.
- Walking east, the standing foot strays 0.4 to 0.8 px in 13 of 16 standings, 1.4, 2.5 and 10.4 in three; people walk close by her there, but whether they are the reason was not found. Her run was not measured: its pictures and their ground are the same.

**The saved scenes and the recorded walks.** Every scene under `scene-recipes/` covers the ground it covered: its legs are 1.35 times shorter in time, and its ticks, its length and its picture's moment moved with them. No observation was dropped and no distance or count changed. The people, the cars, the fire engine, a guard's check and the neighbor's walk home take the seconds they took, so eleven scenes were set by a traced run of each: on day 11 she stands 3.2 s after reading the mark (the same people and a car are in the picture), at the fire half a second before she turns away (the engine drives in while she is there), on day 9 she goes some 60 px farther along the street before she turns (the cat crosses farther ahead of her), and on day 10 she reaches the neighbor sooner, so the walker and the car are asked for after the warning and not before it. The trailer's dog starts 470 px from her and not 431, since its stand-off is longer. The three walks `tests/test_route_rig.gd` holds the rig to were recorded again; two go over the same ground, and day 10's on seed 2 parts from the old one near (4144, 3877) and turns back west, so it is a new walk; why the rig turns there was not found. At the fire she stands 7 px farther up the street than her legs alone would put her, since a step nearer the baby cries before the scene is over.

**Day 14's scene steps down the sidewalk for a tenth of a second first.** Played with no screen, the view stops following her at one place west of the station's door, at her old pace too; the old scene passed because the cat ran inside the picture that stood still. In a window the view follows her to the door. Why it stops with no screen was not found.

**What it replaces.** curly-marmot's plan, section 4, kept her at 92 px a second. One walk and one run stays (PLAYTEST-27).

**Rejected.** The old acceleration: the van's man's one second of notice was then shorter than her answer. Scaling it and the slowing with the speed alone (945 and 1215): a turn then takes a third more ground, and four late answers that got away before were caught. Both by 1.35 twice (1276 and 1640): a tap of up to a tenth of a second then moved her 1.8 times as far. A turn straight aside as slow as a start: the cyclist then caught her a full second after he shows sideways. The whole first step as room outside her view for what is sent at her: the day-3 dog's half second from badge to dog was then 0.67 s for somebody walking away. The masked man's distance worked from equal seconds: 575 px, which loses ways that got past him. Mending a missed badge with longer warnings: the times to a catch are the player's.

**Picks, open to the player's overturn:** the run with the walk; every number in the table but the walk, the car crash's 64 in place of 50 among them; how quickly she gets up to speed and slows; the day-3 dog's 1.25 s; the van's speed; the robber's 143 px in place of the player's 116; the convoy's badge; the camera; the reaction after a missed badge as it is.

**For the escape with two hallways** (#2586): its masked man needs his own distance, measured on her real body the same way.

**Clips, and every day of the table:** `docs/evidence/coral-rabbit-her-pace-2026-12-22/`.
