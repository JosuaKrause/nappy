# plush-lark — Cars get past a crosswalk somebody stands at · 2026-12-22

The player, after playing the trial of the bigger city: "cars indefinitely stay at crosswalks because there are always people", and "I was standing far enough away that anyone reasonably would not expect me to cross" (inbox #2566 in fluffy-koala).

**What it was.** The cars stood for her, not for the people: a crowd car gives way at a crosswalk to nobody else. It waited for as long as she was within 56 px of the paint along the street and half a street across, so the wall behind the curb and the first steps along the block counted too. And for the crosswalk past a junction it stopped inside the junction, where one car locks the streets for blocks round it. It was so on `main` before the new streets, on the new streets and on the trial alike.

**Built.**
- **`CrosswalkWish` says whether she plainly wants to cross**: on the road at the crosswalk, for as long as she is there; walking toward it; or standing at the curb at its end, 5 s of every 11. By the wall, along the block or walking away she holds nobody, and having crossed she is not waited for at the far curb. The crowd's cars and the events' read the one answer.
- **In the traffic's 6 s a car passes her no faster than it can stop from** before she could run into its lane (about 28 px/s beside her). If she steps out in front of it, it stops where it is, on the paint too.
- **For a crosswalk past a junction a car waits before the junction** (the entry mossy-otter, its own record).
- **A car that waits for her at a crosswalk gives the junction up**, on either side of it. The nearest car had the right of way though it stood for her, and the other street waited at an empty junction (found by the second review of pebbly-gecko, pull request #2551).

**Measured**, six cities, the whole of a day each, her standing at the curb, `main` with pebbly-gecko in it against this:

| | before | after |
|---|---|---|
| stands of 12 s or more that no red light explains | 121 | 27 |
| of 40 s or more | 115 | 0 |
| the longest | the whole 195 s watched | 27 s |
| car-seconds stood for her | 18,404 | 76 |

A car that waits for her before a junction counts as waiting for the junction there, up to 5 s at a time. What is left are cars that wait for the other street's cars.

Three days of 40 s, stands of 12 s or more, before pebbly-gecko: at the curb 29 on the old streets, 47 on the new ones, 51 on the trial, 4 after; on the tile behind the curb 22, 36, 58 and 0.

**She is never struck stepping out**: `tests/test_crosswalk_step_out.gd` steps her off either curb, walking and running, on both streets, in front of a car setting off and one coming at full speed. Without the slow pass she is struck in 9 of its 16 ways, without the patrol's stop at 3 of its moments.

**What that does not say.** The slow pass is made for a strike as it is today: her middle in the box in front of a car, at 20 px/s or more. A car may still roll into her below that, at 18 px/s at most, and touch her body before it has stopped. Measured with her body as a circle of 14 px and a car's as 52 by 28, stepping out from the very curb, 75 moments a way:
- In front of a car in the lane beside her a moving car touches her in 19 to 27 of the 75, in the far lane in 1 to 7. That counts her walking into the side of one that goes past, at up to 94 px/s in the near lane and 118 in the far one: a car speeds up again as soon as its middle is past her.
- **Where she stands as it passes:** a car's side goes by 18 px from the curb on a street running up the screen and 10 px on one running across. Standing with her middle at the curb's edge she is clear of it by 4 px on the first and touched by it on the second, while her middle is within 4 px of the edge. Her stroller in front of her reaches 22 px.

For speckled-wombat (touching a moving car's front or side ends the day) the pass has to count her body and not her middle, brake to a stand and not to 18 px/s, and last until the car's tail is past her (`CarStrategy.pass_her_at_a_crosswalk()`).

**Tried and not kept.** The first version of the slow pass, which still had her struck in 4 of the 16 ways.

**The picks are open to the player's overturn:**
- **That a car goes on past somebody at the curb at all.** The entry asked that it give way every time she is there, however long it has stood. That and "cars indefinitely stay" cannot both hold for somebody who only stands there, so she has her 5 s, waits 6, and has them again; and as soon as she walks to the road every car that can stop does.
- The 5 s and the 6 s.
- That a car stops on the paint when she steps out in front of it. The other way is a car that reaches her with no warning she could use.

**Left.**
- **A steady line on one street still holds up the street that crosses it**, with her nowhere near: in the two cities of the six that were run on `main` as well, the stands are the same to the line. pebbly-gecko took them from 21 to 8 over the three days of 40 s; over six whole days 101 of 12 s or more are left, five of them of 42 to 49 s in one queue. It is the entry fluffy-badger, which has the numbers.
- A passing car brushes the front of her stroller where it hangs over the curb. No vehicle ever overlapping her is the entry speckled-wombat; its places are the end of `CarStrategy._give_way()` for a car that sets off and `give_way_on_the_step()` for the overlap.

Evidence: `docs/evidence/plush-lark-past-her-at-the-curb-2026-12-22/`.
