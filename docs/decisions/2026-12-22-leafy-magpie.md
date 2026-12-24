# leafy-magpie — Nobody of the crowd is driven through at a crossing · 2026-12-24

The player, of ten seconds of traffic at a corner of the main road: "a lot of pedestrians get run over. need to recheck the crossing of the streets. what's the plan for a fix", and later "the movement logic and crossing wait logic and pedestrian logic needs updating. has nothing to do with the graphics" (inbox #2752 in calm-gecko). What it could not bring back: cars that stand without end at crosswalks (inbox #2566 in fluffy-koala).

## Built

- **Where no light decides, whoever is on foot goes first.** He looks before the first step onto any road (`GapInTheTraffic`): a car that can still stop calmly before the junction does not hold him up, since it stops for whoever is on the road (`PeopleOnTheRoad`); one that comes too fast he lets by. The ones at a curb go over together.
- **A car that has stood 4 s has its turn**: whoever comes to the curb after it lets it go, and it goes before the crossing cars.
- **Only one of the two ever waits for the other**: he at the curb for a car, a car for who is on the road. A car asks nothing of who stands at a curb.
- At the main road's lights as before (mossy-goose); over the side street beside it people go in a gap while its cars have green.
- A car that turns stops short of the crosswalk it turns over; no car is put down in a junction with somebody on the road there.
- What a car does for her is unchanged: she is nobody in this rule.

## Measured

Her at three corners a day, 40 s each, the crowd's own tick (`tests/probes/leafy_magpie_who_meets_whom.gd`), before / now. Before is the crowd's cars at their real size alone (794345715b5c007aa5d3947955eb353da19c83bd, refs/pull/2713/head). People driven through; the longest a car stood first in line at a crosswalk with room beyond; the longest wait on foot at a curb with no light and at the main road's; how many stepped onto a road.

| City, day | driven through | car stands, s | no light, s | main road, s | over |
|---|---|---|---|---|---|
| 4242, day 1 | 443 / 1 | 15.4 / 7.5 | 0.0 / 10.1 | 18.6 / 19.8 | 2291 / 2106 |
| 4242, day 5 | 238 / 0 | 12.4 / 8.3 | 0.0 / 9.8 | 18.2 / 18.2 | 1714 / 1567 |
| 4242, day 9 | 34 / 0 | 3.4 / 4.5 | 0.7 / 4.4 | 15.4 / 15.4 | 518 / 464 |
| 90210, day 1 | 208 / 0 | 10.7 / 6.5 | 0.0 / 6.6 | 18.7 / 18.6 | 1951 / 1796 |
| 90210, day 5 | 101 / 0 | 4.0 / 5.6 | 0.0 / 4.2 | 18.7 / 20.2 | 1444 / 1334 |
| 90210, day 9 | 11 / 0 | 2.2 / 4.9 | 1.6 / 1.2 | 16.3 / 17.0 | 453 / 422 |
| 31337, day 1 | 383 / 0 | 17.2 / 9.8 | 0.0 / 11.8 | 18.4 / 18.2 | 2240 / 2050 |
| 31337, day 5 | 201 / 0 | 16.6 / 6.2 | 0.0 / 7.6 | 18.3 / 24.0 | 1767 / 1606 |
| 31337, day 9 | 19 / 0 | 5.4 / 3.1 | 3.4 / 3.4 | 18.4 / 17.8 | 515 / 468 |

- 1638 driven through before, 1 now, and 8 in a hundred fewer people get over in the same time. The one is a car that the day's first placement put into a junction, already turning, 0.6 s after the day began.
- The crowd's middle tick, in turn with the head before, twice on a busy machine: 14.1 and 12.6 ms before, 13.2 and 10.4 now. A walker who stands in his place is stepped every third tick, and a car is asked about people every third.
- **Her way along the main road**, people she walks into past five junctions, city 4242, day 2, four walks each, held on her line (`tests/probes/mossy_goose_at_the_light.gd`): by the wall 39 before and 45 now, down the middle 2 and 0, by the curb 73 and 85. One walk differs from the next by 5 to 10, so what is added by the curb, three a walk past ten corners, is small beside that.

## Tried and left

- **People at the curb who claim a turn and cars that wait for them.** Cars stood up to 32 s and people up to 60: each waited for the other, and a car creeping in a queue counted as one that comes at full speed.
- Every car asked about people on every tick, and every walker at a curb on every tick: 3 to 4 ms more a tick on the same busy machine.
- A turn that counts only time spent standing for people: a car that stood for people and crossing cars in turn never got it.

## Not held by a suite

That a car which turns waits for somebody on the crosswalk it turns over: every case tried in `tests/test_wait_at_the_curb.gd` had him out of its way in time with the rule taken out, too. The probe above counts it (its causes `b`, `c` and `g`).

## Picks, open to the player's overturn

The 4 s; that the cars of the dark main road keep the right, and let somebody over after 5 s; that people beside the main road cross the side street in a gap while its cars have green.
