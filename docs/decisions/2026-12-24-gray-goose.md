# gray-goose — No traffic light stands inside a roadblock · 2026-12-25

**What was asked.** The assistant found it, the player did not ask: on day 13, seed 4242, traffic lights stood inside the army's rows of barriers. A row was to keep off a light where it can, and where it cannot the light was to be gone for that day; the row still shuts what it shut, and the lights of a crossing that stays open stay.

**What was built.**

- **A region wall across a street stands clear.** Where a body of the wall would be over a fixture or a tree's pit at the mouth, the whole wall stands the fewest tiles in from the junction at which none is (`SealPlanner.place_hard_on`). The light stays where it is, before the wall. The wall goes at most to two tiles short of the street's other end, and short of the first alley or archway that opens onto the street, which it may not let her round.
- **Where no such tile exists, the light is taken down for the day.** The wall stands clear of the pits, or at its mouth where every tile has one, and `RegionPlan.lights_taken_down()` names the lights under it; `City` hides their heads. Only the head goes: the light is that of the street the wall holds, which no car drives, and `TrafficSignals` is unchanged.
- **A roadblock's row keeps its whole drawn ground off a tree's pit** (`BodySpec.keeping_off_tree_pits()`, `FixtureGroundRule`), the rule pull request #2793 wrote for the closed road, which the fixtures' feet already came under.
- **The row day 13's task swaps across a section is judged by the same rule** (`EventScheduler.across_the_section`), and takes the section's nearest tile to its middle that passes.

**Counted** with `tests/probes/gray_goose_fixtures_in_rows.gd`, 30 cities, every day from 7 to 14 planned in full. A row is counted once for each day it stands.

| Rows in something | before | after |
| --- | --- | --- |
| Traffic light inside, all of them region walls on streets running across | 364 | 0 |
| Tree's pit, region walls | 37 | 4 |
| Tree's pit, other roadblock rows | 23 | 0 |
| Crossing lamp, light for people on foot, precinct post | 0 | 0 |
| Guard's post in a tree's pit, days 9 to 14 | 81 | 12 |

The closed streets of each day are as many as before. The region wall's rows are as many; day 13 has 550 rows of `roadblock` where it had 558, and day 9 32 of `closing_roadblock` where it had 33. 40 lights are taken down over the 180 city-days with a wall, at most 9 on one day over the thirty cities.

**Pictures** of the three places of the item, before and after, in the running game: `docs/evidence/gray-goose-lights-out-of-the-rows-2026-12-25/`. In the headless running game on day 13, a light the day takes down has its head hidden and every other head shows.

**Rejected.**

- Taking every such light down and leaving the walls at their mouths: nearly every wall has a clear tile a few tiles in.
- Moving a light: a signal head's place says which road it stops.
- Holding the wall to the near half of its street: a street with a tree on each side, a few tiles apart, has no clear tile there.
- Letting the wall go past an alley or an archway: she would walk round the region's boundary through it.

**Left as they are.**

- Two walls of the thirty cities (days 13 and 14) stand with a tree's pit under a sidewalk body: an alley opens two or three tiles from the junction and every tile short of it has the tree. A light there is taken down.
- A guard's post may still fall in a tree's pit: he is a man, not part of the row.
- The checkpoint's booths at a door are no roadblock and were not counted.

**Picks of the builder, open to overturn:** the wall moves before a light is taken; roadblocks keep off trees as well as lights, which the item did not ask for; behind a wall that stands in from its mouth she can walk those few tiles of the closed street.

**The day-13 guard's suite** (`tests/test_day13_guard.gd`) stands one more roadblock across a section on its second city, as the task does, where the day placed none near enough to the guard for him to come all the way: with the walls standing elsewhere that city draws no such one.
