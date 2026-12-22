# plush-lark — Cars get past a crosswalk somebody stands at · 2026-12-22

The player, after playing the trial of the bigger city: "cars indefinitely stay at crosswalks because there are always people", and "I was standing far enough away that anyone reasonably would not expect me to cross" (inbox #2566 in fluffy-koala).

**What it was.** The cars stood for her, not for the people: a crowd car gives way at a crosswalk to nobody else. It waited for as long as she was within 56 px of the paint along the street and half a street across, so the wall behind the curb and the first steps along the block counted too. And for the crosswalk past a junction it stopped inside the junction, where one car locks the streets for blocks round it. It was so on `main` before the new streets, on the new streets and on the trial alike.

**Built.**
- **`CrosswalkWish` says whether she plainly wants to cross**: on the road at the crosswalk, for as long as she is there; walking toward it; or standing at the curb at its end, 5 s of every 11. By the wall, along the block or walking away she holds nobody, and having crossed she is not waited for at the far curb. The crowd's cars and the events' read the one answer.
- **In the traffic's 6 s a car passes her no faster than it can come to a stand from before she could touch it**, whatever she does: at a run, at any angle, all of her ground counted, her stroller turned to the road with it (`HerGround`, `VehicleTouch`), until its tail is past her. If she steps out in front of it, it stops where it is, on the paint too.
- **Where her stroller, turned to the road, would be in a car's way, that lane waits for as long as she stands there**: facing the road, her middle up to 7 px from the curb's edge on a street running up the screen and 15 px on one running across, and with her stroller along the curb up to 3 and 11 px (run by the second review of pull request #2597, 25 s at each px).
- **An event car stops for her step only at the crosswalk it is going over.**
- **A car that turns in a junction owes her the crosswalk it turns onto**, and the one straight past the junction not at all: it never comes to that paint, and would stand in the junction for her. One question answers for both ways out of a junction (`GiveWay.owes_her_the_crosswalk_past()`), for the crowd's cars and the events'. It waits before the junction, and in the traffic's turn it takes its arc at a pace it can stand from.
- **A car that turns onto the main road gives way to her there too.** It turns on the side street's green, which is the green she crosses the main road on, so no light kept the two apart: on `main` it struck her 13 times in 1,200 drawn steps. It waits while she is on that crosswalk or walks to it, and not for standing at the curb, where her light tells her when. What drives straight on along the main road gives way to nobody, as before.
- **For a crosswalk past a junction a car waits before the junction** (the entry mossy-otter, its own record).
- **A car that waits for her at a crosswalk gives the junction up**, on either side of it. The nearest car had the right of way though it stood for her, and the other street waited at an empty junction (found by the second review of pebbly-gecko, pull request #2551).

**Measured**, six cities, the whole of a day each, her standing at the curb, `main` with pebbly-gecko in it against this:

| | before | after |
|---|---|---|
| stands of 12 s or more that no red light explains | 121 | 42 |
| of 40 s or more | 115 | 0 |
| the longest | the whole 195 s watched | 36 s |
| car-seconds stood for her | 18,404 | 104 |

None of the 42 is for her, and they are the same 42 with the crosswalk a car turns onto asked for. With the first pass, which let cars by faster than it should, they were 27, the longest 27 s.

A car that waits for her before a junction counts as waiting for the junction there, up to 5 s at a time. What is left are cars that wait for the other street's cars.

Three days of 40 s, stands of 12 s or more, before pebbly-gecko: at the curb 29 on the old streets, 47 on the new ones, 51 on the trial, 4 with the first pass; on the tile behind the curb 22, 36, 58 and 0.

**No step off the curb that was asked is into a car that drives.** `tests/probes/plush_lark_step_out.gd` counts every touch of her ground by a front or a side that moves, and every strike, on both streets, from either curb, a car setting off and one coming at full speed:
- 4,000 drawn steps, walking and running, turned up to 75 degrees either way from straight across, from 1 to 60 px behind the curb, anywhere along the crosswalk: none.
- 8,400 steps from the curb's edge in front of the lane beside her, every second tick, straight across and turned 15, 30 and 45 degrees either way: none.
- 1,280 drawn steps with the lanes 5 px further from the curb, as speckled-wombat may have them: none.
- 1,440 drawn steps at the crosswalk past a junction, two thirds of them in front of a car that turns onto it, while she is waited for and in the traffic's turn: none. And 800 in front of a car that turns onto the main road: none.

`tests/test_crosswalk_step_out.gd` asks a part of it on every pull request. Without the pass it fails in 12 of its 16 ways, with the pass ending at the car's middle in 9. That counts her walking into the side of a car beside her too: it has stopped by then. `tests/test_crosswalk_step_out_past_a_junction.gd` asks a part of those and `tests/test_event_car_step_out.gd` the patrol, the fire engine and the van, straight on and round both corners. The van stops for its man as it sees her, so it is seldom near her and driving.

**Before the turn was asked for, a turning car struck her.** The rule asked for her at the crosswalk over the street a car drives along, so one about to turn was asked about the street it left. Of 520 steps a cell it struck her 8 and 9 times at the corner it comes to first, where `main` stands before the junction and strikes her never, and 14 and 3 times at the other, where `main` has 19 and 10 (the second review of pull request #2597).

**The first pass was struck.** It counted her middle and the way straight across. Stepping off 15 to 45 degrees from straight, toward the car or along with it, she was struck on the paint, in up to 6 of 75 moments in the lane beside her, and on `main` in none (the review of pull request #2597 found it). Its stop for her step had no reach either: a patrol stood still wherever it was on her street while she was on a crosswalk of it.

**The crowd's walkers are driven through on crosswalks more often than before, and that is made worse here.** Neither the cars nor the walkers look at each other there. With her at the curb for 60 s, the times a walker's middle was in the way of a driving car's front, `main` against this: 64 and 117 (city 4242, day 1), 61 and 66 (90210, day 5), 146 and 168 (31337, day 1). As many walkers step onto the paint in both; more cars drive, since they no longer stand (19 and 34 of them in the first city). In a little over half the walker was in the lane first, in the rest he walked into the car's way, so both have to give way, over the whole city: an entry of its own.

**Tried and not kept.** 
- A pass with no least speed: braking down to nothing beside her, a car took ten seconds and more over the crosswalk, and one city had 13 stands of 12 s in a minute where a crawl of 30 px/s, from which a car stands at once, has 3.
- Passing over the places on a turning car's way that cannot decide its pace. Asking them all takes about 0.9 ms (measured beside other work on the machine), for a car about to turn onto the crosswalk she is at and up to three times in a tick of 33 ms; the places' own geometry is most of it, so passing over them saved a tenth.
- The px between her and the car's way instead of the seconds she needs to it: her stroller has to turn first, so the px stop cars she cannot reach.

**Approved by the player**, on the film of it (inbox #2601 in misty-hare: "looks good"): that the traffic goes on past somebody at the curb, her 5 s and its slow turn after them, and that at the very edge the cars wait for as long as she stands there. The entry had asked that a car give way every time she is there, however long it has stood, which cannot hold together with cars that do not stay for good. That film shows the first pass; in the same scene a car goes by her at about 105 px/s now, where it was 110 to 125, and speeds up once its tail is past her and not its middle.

**Open to the player's overturn:**
- That a car that turns onto the main road gives way to her there (the orchestrator's pick): of a queue that all turns, with her over the road once at each green, 2 or 3 cars get through in two greens, against 3 to 5 with nobody there. Only somebody who walks to and fro the whole green, or stands at the very edge of the curb on a turning car's side, holds the turning cars of that street for longer.
- That a car stops on the paint when she steps out in front of it. The other way is a car that reaches her with no warning she could use.
- That no car passes her slower than 30 px/s: it crawls by or stands.

**Left.**
- **A steady line on one street still holds up the street that crosses it**, with her nowhere near: in the two cities of the six that were run on `main` as well, the stands are the same to the line. pebbly-gecko took them from 21 to 8 over the three days of 40 s; over six whole days 101 of 12 s or more are left, five of them of 42 to 49 s in one queue. It is the entry fluffy-badger, which has the numbers.
- The crowd's walkers and the cars on a crosswalk, as above.
- No vehicle ever overlapping her, off a crosswalk too, is the entry speckled-wombat; its places are the end of `CarStrategy._give_way()` for a car that sets off and `give_way_on_the_step()` for the overlap.

Evidence: `docs/evidence/plush-lark-past-her-at-the-curb-2026-12-22/`.
