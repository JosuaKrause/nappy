# leafy-magpie — Nobody of the crowd is driven through at a crossing · 2026-12-24

The player, of ten seconds of traffic at a corner of the main road: "a lot of pedestrians get run over. need to recheck the crossing of the streets. what's the plan for a fix", and later "the movement logic and crossing wait logic and pedestrian logic needs updating. has nothing to do with the graphics" (inbox #2752 in calm-gecko). What it could not bring back: cars that stand without end at crosswalks (inbox #2566 in fluffy-koala).

## Built

- **Where no light decides, whoever is on foot goes first.** He looks before the first step onto any road (`GapInTheTraffic`): a car that can still stop calmly before the junction does not hold him up, since it stops for whoever is on the road (`PeopleOnTheRoad`); one that comes too fast he lets by. The ones at a curb go over together.
- **A car that has stood 4 s has its turn**: whoever comes to the curb after it lets it go, and it goes before the crossing cars.
- **Only one of the two ever waits for the other**: he at the curb for a car, a car for who is on the road. A car asks nothing of who stands at a curb.
- At the main road's lights as before (mossy-goose); over the side street beside it people go in a gap while its cars have green.
- A car that turns stops short of the crosswalk it turns over, and whoever is on the road stands clear of its tail as that comes round; a car that turns round in the street stops short of him too. No car is put down in a junction with somebody on the road there while there is any other place.
- No roll puts a walker on a crosswalk; a scene may, and he is on his way over from there.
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
- **The crowd's tick is dearer by about 1.2 ms, 16 to 20 in a hundred.** Its middle over 30 s a corner, run in turn on day 1 of two cities: 6.4 and 7.1 ms on main (bcdb7b3cf), 6.8 and 7.0 before, 7.7 to 7.9 and 8.2 to 8.4 now. A walker who stands in his place is stepped every third tick, and a car is asked about people every third.
- **Her way along the main road**, people she walks into past five junctions, day 2, held on her line (`tests/probes/mossy_goose_at_the_light.gd`). By the curb, six walks each in two cities beside main (477fdabd6): city 4242 126 before and 107 now, city 31337 102 and 108, so 228 and 215 together: no difference that can be told from chance, one walk going from 12 to 28. By the wall and down the middle, four walks in city 4242: 39 and 45, 2 and 0. Her mean excitement was not measured.

**Beside those nine, five other cities** (1701, 8812, 555, 777 and 2024 on days 1, 3 and 6, three corners each, 60 s a corner, the same probe), measured before the last two mends to cars that turn. Two people driven through, both by one car that turned round before a junction and that nothing held there; its cause is mended, and that corner counts none since. Three meetings the first pass of the same corners had, each of another cause, are gone too: a recycled car put down in a junction with somebody in it (two), and the tail of a turning car.

**The waits are longer there than the nine days show.** With no light the longest wait at a curb is under 24 s at 42 of the 45 corners and 36, 49 and 52 s at the other three, all near the map's western edge, where cars that turn come out of a queue one after another and each has its turn before anybody could set out. The longest a car stood first in line at a crosswalk is 18.5 s, over 10 s at 9 of the 45.

## Tried and left

- **A car lets somebody go first who has stood at the curb for over 6 s.** At the worst corner his wait went from 49 to 44 s: a rule more for next to nothing.

- **People at the curb who claim a turn and cars that wait for them.** Cars stood up to 32 s and people up to 60: each waited for the other, and a car creeping in a queue counted as one that comes at full speed.
- Every car asked about people on every tick, and every walker at a curb on every tick: 3 to 4 ms more a tick on the same busy machine.
- A turn that counts only time spent standing for people: a car that stood for people and crossing cars in turn never got it.

## Not held by a suite

That a car finds another place than a held junction when all its first rolls fail; two corners of the probe (1701 day 1, 777 day 3) show it. That a car which turns waits for somebody on the crosswalk it turns over: every case tried in `tests/test_wait_at_the_curb.gd` had him out of its way in time with the rule taken out, too. The probe above counts it (its causes `b`, `c` and `g`).

## Picks, open to the player's overturn

The 4 s; that the cars of the dark main road keep the right, and let somebody over after 5 s; that people beside the main road cross the side street in a gap while its cars have green.
