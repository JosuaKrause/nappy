# plush-lark — Cars get past a crosswalk somebody stands at · 2026-12-22

The player, after playing the trial of the bigger city: "cars indefinitely stay at crosswalks because there are always people", and "I was standing far enough away that anyone reasonably would not expect me to cross" (inbox #2566 in fluffy-koala).

**What it was.** The cars stood for her, not for the people: a crowd car gives way at a crosswalk to nobody else. It waited for as long as she was within 56 px of the paint along the street and half a street across, so the wall behind the curb and the first steps along the block counted too. And for the crosswalk past a junction it stopped inside the junction, where one car locks the streets for blocks round it. It was so on `main` before the new streets, on the new streets and on the trial alike.

**Built.**
- **`CrosswalkWish` says whether she plainly wants to cross**: on the road at the crosswalk, for as long as she is there; walking toward it; or standing at the curb at its end, 5 s of every 11. By the wall, along the block or walking away she holds nobody, and having crossed she is not waited for at the far curb. It answers with the crosswalks near her as ground she may go over, and from when each is hers.
- **A car asks one question of the way it will drive** (`WayPastHer`, `DrivenWay`): could she touch it at a place of its way before it could stand there? Her body and her stroller count, at a run and at any angle, and its whole body, until its tail is past her. That gives it a pace; it waits before the junction where she wants to cross ground on its way; and if she steps out in front of it, it stops where it is, on the paint too. The crowd's cars and the events' ask the same.
- **She has the right over an ordinary street always, over the main road from her green**, and once on the road with the right she keeps it to the curb. With the power out she has it against a car that turns onto the main road and not against one that drives along it.
- **A car that stands sets off only where its way touches her neither where she is nor where she walks to within 0.6 s**, whoever has the right and whatever the light shows. Until it has come to its own speed again it brakes as hard as it can for somebody who turns back into its way.
- **A car that stands for her in front of it goes on standing**, and sounds its horn for a horn's length, is silent for one, and so on. On `main` it sounds it once and drives off after two. **This ends an answer of the player's.** Asked "does a car that waits for her at a green light feel fair and readable, or would you rather it never moved while she is in front of it, or warned her before it moved?", with the pick "two horns of patience, then it goes", they answered "yes" (inbox #2501 in spry-lynx), and the record golden-pelican-freckled-swan holds that rule. Their later words replace it: "a car also shouldn't start moving if she would touch it" (inbox #2575 in frosty-elk).
- **For a crosswalk past a junction a car waits before the junction** (the entry mossy-otter, its own record).

**Why it is one question and not rules by crosswalk.** Three versions decided first which crosswalk counts, by the street, by the main road, by before or past the junction, by turning or not, and only then whether she is in the way. The reviews of pull request #2597 found a crosswalk that was picked wrongly each time: a patrol that stood wherever it was on her street; a turning car that struck her on the crosswalk it turned onto; and a car turning off the main road that had stood for her on its crosswalk and set off into her on her own green, 63 times in 1,200 drawn cases, where `main` never did. Every mend added a case, and the next fault was the case beside it.

**Measured: the table.** One junction, every arm a car comes from, every way it goes on (straight, either turn, the half turn), each of her four crosswalks, seven kinds and moments of junction, and what she does drawn inside each cell, 13,152 cases (`tests/probes/plush_lark_table.gd`, seeds 1 and 2). Struck, and touched by a front or side that moves, `main` at 30afb539f against this:

| | cases | struck, `main` | struck, here | touched, `main` | touched, here |
|---|---|---|---|---|---|
| ordinary streets | 2048 | 64 | **0** | 167 | 14 |
| ordinary, one arm missing | 864 | 24 | **0** | 65 | 5 |
| the main road, on her green | 2048 | 42 | **0** | 111 | 8 |
| just after her green (amber) | 2048 | 41 | **4** | 102 | 19 |
| on her red | 2048 | 74 | **18** | 160 | 54 |
| just before her green (amber) | 2048 | 39 | **6** | 94 | 22 |
| the power out | 2048 | 111 | **24** | 244 | 62 |
| all | 13152 | 395 | **52** | 943 | 184 |

- Where she has the right, over an ordinary street and on her green, no car strikes her. A front or a side still moving at 20 px/s or more touches her there in 27 cases of 4,960 (343 on `main`), none a strike. 19 of the 27 are on ordinary streets or with an arm missing, and in 16 of those she stands still on the sidewalk before she has set out. The review of pull request #2597 traced eight of the 16: each time she stood in mid-block, 59 to 154 px from the crosswalk, less than 2 px too near the road, and a car in the lane beside her went by at 70 to 172 px/s with the edges of the two just overlapping. The car drives past her there, since she is not crossing and has no right. In two of the other three of the 19 she walks into the rear part of a car's side, at 27 and 36 px/s, and the third is in the middle of the junction, by the front of a turning car at 60 px/s. The 8 on the main road on her green were not looked into.
- **By a car that had stood near her**: `main` 25, here 4, all of them where she steps out with no right (on her red, or over the dark main road), into a car already on its way.
- **No cell has more strikes than `main`.** With 16 cases a cell, five of the cells had one more; asked 200 times each on both trees they have 26 to 31, 2 to 7, 5 to 13, 13 to 19 and 8 to 19, this against `main`.

**Measured: the corner the last review found**, 1,200 drawn cases a line (`tests/probes/plush_lark_off_the_main_road.gd`), struck / by a car that had stood near her / touched:

| | `main` | here |
|---|---|---|
| on her green | 0 / 0 / 41 | 0 / 0 / 0 |
| up to an amber's length before it | 7 / 0 / 76 | 0 / 0 / 3 |
| the power out | 75 / 4 / 245 | 2 / 0 / 19 |

With the power out, 3 of these had been struck by a car that had stood near her and was driving again as she turned back into its way (11 strikes against `main`'s 75 then). The orchestrator accepted those, provided such a car brakes as hard as it can and honks. It does now, and none of them is left.

**Measured: the days.** Six cities, the whole of a day each, her standing at the curb, `main` with pebbly-gecko in it (76545e56e) against this:

| | before | after |
|---|---|---|
| stands of 12 s or more that no red light explains | 121 | 23 |
| of 40 s or more | 115 | 0 |
| the longest | the whole 195 s watched | 24 s |
| car-seconds stood at the paint for her | 18,404 | 0 |

No car stands for ever, and what is left are cars that wait for the other street's cars or for room past the junction. A car that waits for her before a junction counts as waiting for the junction there, up to 5 s at a time.

**Measured: what the traffic charges her.**

- **32 walks of a minute in four cities** (`tests/probes/golden_pelican_pull_off_walks.gd`: over the main road, along the middle of a road, over crosswalks): 10,050 points of excitement on `main` and 9,279 here, 615 horns and 532, 23 strikes and 18. So a day costs her a little less, and fewer nerves.
- **Standing still in front of a car that waits for her, in the middle of a block** (`tests/probes/plush_lark_stands_before_a_car.gd`): about 12 points a second before her baby's own calming, the horn on for two thirds of the time. For the first 6.6 s it is the same on `main` to the point, and there the car then drives into her and the day ends. **At a crosswalk** it is 4 a second on both, the noise of the cars alone, since a car that gives way there does not honk. The table of costs (`docs/COSTS.md`) has the catalogue's rows and no traffic, so neither is in it; a horn's jolt is `Tuning.CAR_HORN_INTENSITY`, unchanged.

**What it costs a tick.**

The crowd's tick with her at a junction of the main road, on six days and with the power out in two of them (`tests/probes/plush_lark_tick_cost.gd`, both trees one after the other twice, each tick the least of three runs, set against a fixed piece of work since other work ran on the machine):
- **The mean is 0.33 ms above `main`**, 0.19 to 0.50 by day, on ticks of 1.4 to 6.7 ms.
- **The asks of the dearest tick are 1.2 ms.**
- A junction staged full of 18 to 21 cars that all turn there: 5.6 to 6.7 ms in the dearest tick, 2.2 to 2.8 in the mean, where a version that asked every car every tick had 5.0 to 9.2. The cars that drive are all asked, so the cap does not hold it lower.

**The crowd's walkers are driven through on crosswalks more often than before, and that is made worse here.** Neither the cars nor the walkers look at each other there. With her at the curb for 60 s, the times a walker's middle was in the way of a driving car's front, `main` against this: 64 and 156 (city 4242, day 1), 61 and 68 (90210, day 5), 146 and 177 (31337, day 1), so 2.4 times as many on the first. At her own crosswalk, with the meetings of the edges alone counted too, there are 19, 2 and 3 in the minute, where `main` has none. As many walkers step onto the paint in both; more cars drive, since they no longer stand. In a little over half the walker was in the lane first, in the rest he walked into the car's way, so both have to give way, over the whole city: the entry leafy-magpie, which is built after this one and after speckled-wombat.

**Tried and not kept.**
- Rules by crosswalk, as above.
- A pass with no least speed: braking down to nothing beside her, a car took ten seconds and more over the crosswalk, and one city had 13 stands of 12 s in a minute where a crawl of 30 px/s, from which a car stands at once, has 3.
- Her ground no further than she is: a car's side beside her as she cut the corner was no concern of hers until she was level with it, and one drawn case walked into it at 21 px/s. It reaches where she comes to within 0.6 s.
- A car that brakes for somebody who turns back only while it is slower than it takes a turn at: one that had stood was past that speed in half a second, and sped up at her with its horn on.

**Approved by the player**, on the film of the first pass (inbox #2601 in misty-hare: "looks good"): that the traffic goes on past somebody at the curb, her 5 s and its slow turn after them, and that at the very edge, with the stroller over the curb, the cars wait for as long as she stands there. Standing along the very edge, the stroller on the sidewalk, she no longer holds them: the crowd's cars keep over and go past (the record golden-pelican-tiny-llama). The entry had asked that a car give way every time she is there, however long it has stood, which cannot hold together with cars that do not stay for good.

**Open to the player's overturn:**
- That a car that stands for her in front of it no longer drives off after two horns, and that its horn goes on and off meanwhile. The first is read from the player's later words, quoted under "Built"; the turns of the horn are the builder's.
- That a car that turns onto the main road gives way to her there (the orchestrator's pick).
- That she keeps the main road once she is on it with her green, until she is at a curb: she can stand on it and hold it.
- That where a light decides, standing at the curb is no wish to cross, at the side street's crosswalk of that corner too.
- That a car stops on the paint when she steps out in front of it. The other way is a car that reaches her with no warning she could use.
- That no car passes her slower than 30 px/s: it crawls by or stands.
- That in a crowded junction the standing cars are asked in turns, four asks a tick with the ones that drive first.

**Left.**
- **A steady line on one street still holds up the street that crosses it**, with her nowhere near. It is the entry fluffy-badger, which has the numbers.
- The crowd's walkers and the cars on a crosswalk, as above.
- No vehicle ever overlapping her, off a crosswalk too, the touches at the curb's edge included, is the entry speckled-wombat.

Evidence: `docs/evidence/plush-lark-past-her-at-the-curb-2026-12-22/`.
