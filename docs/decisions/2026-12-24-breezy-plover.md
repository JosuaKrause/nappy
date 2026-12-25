# breezy-plover — The large garbage heap has a body · 2026-12-24

**What was asked and answered.** The player was asked "Do you want the big heaps to stop you? I'd still say yes, because walking through something that big looks like a mistake." Their answer is the general word: "So for now put everything in without waiting for my feedback but keep adding everything to the review PR, too" (inbox #2785 in velvet-sparrow), read as a yes. All of how it is built is the assistant's.

**Built.** From day 12 the large heap, as high as her shoulder, stops her, the crowd and whoever chases her; sacks and small heaps are walked over as before. It is solid on the ground its sacks and its chair cover, on to the wall it leans on, so that there is nothing behind it to be caught in. It is on the map's record of solid bodies like whatever the day stands.

**Picks, open to the player's overturn, the first two above all.**
- **The dawns leave bare the walls a large heap comes to lean on by the last day**, from the first poster day on, since she could not get to a sheet behind one. Ten cities then have 280 sheets she can tear each and not 308, 9 of 100 fewer; no other sheet moves, and nothing in the game counts them (no task, ending, text or table asks how many hang or are torn). The other way is no wall kept bare: then 3 to 4 large heaps a city stand on the upper sidewalks, since by day 12 a sheet hangs on nearly every place for one.
- **The way past is 42 or 43 px wide** of 72 on a street running across, and 47 or 48 of 80 beside one running up, from the heap's front to the curb, for her 28; two tiles past either end nobody stands on it. A wider way, 48 px, was weighed and not taken: stepping aside she is neither stopped nor slowed at any heap, and whoever runs into one is stopped by its front, however wide the way beside it. Fewer large heaps would stand for it.
- It looks for a place up to eight tiles along its wall, a sack three; where it finds none the place has a small heap.
- **None comes to stand while the day runs.** One in the way of what is put down later is a small one from then on. Day 13's guard waits where he would with no garbage about, and a heap under him gives way.
- A poster crew is sent to no wall that something solid stands before, and leaves such a place out of the wall it pastes.

**The streets are nearly as full as before.** Large heaps standing in ten cities (401 to 410, `tests/probes/breezy_plover_heaps_by_wall.gd`), beside main's, whose heaps have no body:

| Day | upper sidewalks | lower sidewalks | beside a street running up |
|---|---|---|---|
| 12 | 132 of 165 | 172 of 220 | 543 of 609 |
| 13 | 161 of 211 | 218 of 277 | 691 of 775 |
| 14 | 191 of 248 | 261 of 336 | 865 of 966 |

So three quarters or more on the streets running across and nine tenths beside the others. What refuses the rest is somebody who stands on the way past; without that reason alone day 14 has 239, 338 and 1004. A small heap stands in each one's place.

**A run past one.** In two cities on days 12 to 14 she ran past 69 heaps along the wall, the middle and the curb, with the stroller and somebody after her who set out 90 px behind, and each run again with the heaps' bodies off (`tests/probes/breezy_plover_run_past_a_heap.gd`).
- Stepping aside in time costs her 0.1 s, 0.3 at most, and never stops her. Running into the heap and only then turning costs 0.5 to 0.9 s, of which she stands 0.27. Nothing holds her for good, and nobody catches her who would not without the heap.
- The ways of the day's task (to the mark, on to the swing or the roadblock, to the station's door) take as long as without the heaps, to 0.3 s.
- **Somebody close at her back as she comes to it**: 60 px behind her he catches her in none of 48 runs, 40 px behind in 9, of which 8 are all those where she runs into the heap by the wall, and 1 of the other 40; without the heap in none. He is that close only over the first 80 px of a run, since he gives up once she has drawn ahead of him for a third of a second.

**The days beside the build without a body** (thirty cities, days 12 to 14): every plan, every closed street, the task's place and whom the mark sends in, and where, the same on all 90 days (`tests/probes/breezy_plover_days_beside_main.gd`, run on both). No ground and no calm area is cut off by a heap. The way to where she stands for the task is as long as without the heaps in 122 of 180 readings and one to four tiles longer in the rest.

**The escape.** 48 walks of the escape's city section end as on main, to the tenth of a second (`tests/probes/escape_winnable.gd`).

**The walkers.** Beside 48 heaps for a minute each (two cities, days 12 and 14, the upper sidewalks, the lower ones and beside a street running up), and again with the heaps' bodies off (`tests/probes/breezy_plover_past_a_heap.gd`):

| | with the body | without |
|---|---|---|
| Came by on its sidewalk | 546 | 547 |
| Turned round there | 31 | 31 |
| Walked through it | 0 | 343 |
| Stood 6 s beside it | 0 | 0 |
| There at once, at the mean and at most | 0.70 and 6 | 0.72 and 6 |

So nobody comes through, nobody sticks and nobody piles up. Few large heaps stand on a pedestrian street: one of three cities has any, three, with 41 who came by and 42 without the bodies, and four there at most both times.

**Time.** The tick of day 13 with her walking, the middle of 1200 in ms, three runs of each in turns: 8.69, 8.59 and 10.06, and on main 8.28, 8.93 and 8.78, so no more apart than the runs of one are (`tests/probes/curly_walrus_garbage_tick.gd`). The walls left bare are worked out once a run, in 0.08 s, and the garbage of day 14 is put out in 0.3 s as the day starts (`tests/probes/breezy_plover_dawn_time.gd`); the record curly-walrus-leafy-elk has 0.1 to 0.3 s for it without bodies.

**Whoever a task sends in has his ground too** (the entry spry-marmot, closed by its own record).

**Two saved scenes go round a heap.** The hall scene of day 13 meets one on the lower sidewalk above the power station: its rig, which kept to the wall's lane, goes round whatever is on the record of bodies and keeps a tile off its end. In the last night's scene one stands on the sidewalk west of the station's door, and her walk goes round it.

**Tried and turned down.**
- **No heap at any front where a sheet could hang**: 2 to 3 large heaps a city were left on the upper sidewalks.
- **No large heap on a sidewalk the day's routes are walked along**: 55 to 61 of 100 were left on the streets running across.
- **The large heaps on the way a task sends her turned small as the task is set** (15 to 25 heaps of some 850): a repair while the day runs, where a place is to be checked before anything is accepted on it, and a heap she had seen would have been smaller when she came back.

**What the player said of it, and how it is met.**
- "So for now put everything in without waiting for my feedback but keep adding everything to the review PR, too" (inbox #2785 in velvet-sparrow): in, with a review item.
- "none of the non-moving obstacles do anything" · "I can freely walk over them" (PLAYTEST-07 16): the large heap, the one garbage that looks like an obstacle, stops her. Sacks and small heaps are low, and are walked over.
- "static blockages in general shouldn't increase excitement" (PLAYTEST-25 9): a heap costs nothing.
- "garbage starts accumulating" (PLAYTEST-30): three quarters or more of the large heaps stand, and a small one for each that does not.
- "all obstacles should be routable around by eg crossing to the other side of the street" (PLAYTEST-69): every one is passed on its own sidewalk.
- "Before the small obstacles were covering like only 3/4 of the sidewalk leaving things ambiguous. Now it's pretty clear when a sidewalk is blocked" (inbox #2388 in jolly-otter): a heap covers two fifths and leaves a way one and a half of her wide. Whether that reads at once is the player's to judge, and stands in the review item.
- "on the pedestrian street people don't turn around when their path is blocked so they accumulate" (PLAYTEST-143): nobody does at a heap, on a pedestrian street or elsewhere: as many stand beside one as where it has no body, six at most, and none for 6 s (the walkers, above).
- "trees read like obstacles (they add noise) so it makes detecting actual obstacles harder" (PLAYTEST-58): a thing that looks like an obstacle now is one.
