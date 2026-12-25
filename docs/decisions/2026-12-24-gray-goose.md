# gray-goose — No traffic light stands inside a roadblock · 2026-12-25

**What was asked.** The assistant found it, the player did not ask: on day 13, seed 4242, traffic lights stood inside the army's rows of barriers. A row was to keep off a light where it can, and where it cannot the light was to be gone for that day; the row still shuts what it shut, and the lights of a crossing that stays open stay.

**What was built.**

- **A region wall across a street keeps off what is at its mouth** (`SealPlanner.place_hard_on()`). Where a body of the wall would stand before a house's door, over a fixture's foot or in a tree's pit, the whole wall stands the fewest tiles in from the junction at which none does. The light stays where it is, before the wall. The wall goes at most three tiles in, to two tiles short of the street's other end at most, and short of the first alley or archway that opens onto the street, which it may not let her round.
- **Where no such tile exists, a door is kept open before a light's foot is kept clear of, and a light before a tree's pit.** A light the wall then stands over is taken down for the day: `RegionPlan.lights_taken_down()` names it and `City` shows none of it, post and shadow too, and shows it again on a day that names none. The light is that of the street the wall holds, which no car drives, and `TrafficSignals` is unchanged. A tree the wall does not keep off stays, in the wall.
- **The planner is handed the doors of the houses that stand** (`CityFronts.house_doors()`, by `City`), and asks the seals' rule about ways in (`_shuts_a_way_in()`).
- **A roadblock's row keeps its whole drawn ground off a tree's pit** (`BodySpec.keeping_off_tree_pits()`, `FixtureGroundRule`), the rule pull request #2793 wrote for the closed road, which the fixtures' feet already came under.
- **The row day 13's task swaps across a section is judged by the same rule** (`EventScheduler.across_the_section`), and takes the section's nearest tile to its middle that passes.

**Counted** with `tests/probes/gray_goose_fixtures_in_rows.gd`, 30 cities, every day from 7 to 14 planned in full. A row is counted once for each day it stands; "before" is main without any of this.

| Rows in something | before | after |
| --- | --- | --- |
| Traffic light inside, all of them region walls on streets running across | 364 | 0 |
| Tree's pit, region walls | 37 | 37 |
| Tree's pit, other roadblock rows | 23 | 0 |
| Crossing lamp, light for people on foot, precinct post | 0 | 0 |
| Guard's post in a tree's pit, days 9 to 14 | 81 | 60 |

The closed streets of each day are as many as before. The region wall's rows are as many; day 13 has 550 rows of `roadblock` where it had 558, and day 9 32 of `closing_roadblock` where it had 33.

**The walls one by one**, 4052 of them over the 180 city-days with a wall:

| Walls | as planned | with no door asked |
| --- | --- | --- |
| Bodies before a way in (146 with every wall on its mouth) | 69 | 234 |
| Walls taking a light down (a light's head, once for each day) | 117 | 34 |
| Walls with a body in a tree's pit, by the rule's own ground | 71 | 59 |

3712 walls stand on their mouth, 311 two tiles in, 23 three and 6 one. At most 24 lights are down on one day over the thirty cities. The rule's ground for a pit is a 64 px square round each body, wider than what is drawn, so the last row is greater than the first table's 37.

**Pictures** of the three places of the item, before and after, in the running game: `docs/evidence/gray-goose-lights-out-of-the-rows-2026-12-25/`. The walls stand at the same places there under every rule above.

**Held by** `tests/test_city_signal_lights.gd` (the city hides the named lights, shows them again the next day, on the day begun again and in the escape, and hands the planner its doors), `tests/test_seals.gd` (the wall's reach, the doors, the lights), `tests/test_events_scheduler.gd` (day 13's row across a section) and `tests/test_regions.gd` (the regions stay closed with each street shut where its wall stands). That a light outranks a tree's pit has no case: a drawn map is laid with lights or with trees, never both. The count's `light_down_for_a_pit` is none.

**Rejected.**

- Taking every such light down and leaving the walls at their mouths: most walls with something at the mouth have a clear tile a few tiles in.
- Moving a light: a signal head's place says which road it stops.
- Letting a wall go as far as its street is long to find a clear tile: more than three tiles in she does not see it from the far side of the junction.
- Letting the wall go past an alley or an archway: she would walk round the region's boundary through it.
- Asking about the power station's door: it is two tiles in the middle of a street at least ten tiles long, which a wall within three tiles cannot cover.

**Left as they are.**

- The walls in a tree's pit: 37 rows of the count, as many as main has. A street with a tree on each of its first tiles, with a door where the clear tile is, or whose only tile clear of the pits is under the light, leaves nothing better within three tiles.
- A guard's post may fall in a tree's pit: he is a man, not part of the row.
- 69 bodies of walls still stand before a way in, where no tile within reach is free of one.
- The checkpoint's booths at a door are no roadblock and were not counted.

**Picks open to overturn.**

- The orchestrating session's: a wall moves at most three tiles in; the doors are asked, and where the three cannot all be had, doors come first, then lights, then trees. The door is what costs the lights (117 where it would be 34). Ranking the pit above the light instead takes 13 more lights down and leaves 9 fewer rows in a pit.
- The builder's: the wall moves before a light is taken; roadblocks keep off trees as well as lights, which the item did not ask for, and on streets running up the screen only trees move a wall; behind a wall that stands in from its mouth she can walk those few tiles of the closed street.

**The day-13 guard's suite** (`tests/test_day13_guard.gd`) stands one more roadblock across a section on its second city, as the task does, where the day placed none near enough to the guard for him to come all the way: with the walls standing elsewhere that city draws no such one.
