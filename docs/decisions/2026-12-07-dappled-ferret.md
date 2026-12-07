# dappled-ferret — A quiet thing on day 2 is not built: every quiet obstacle a row can place on her sidewalk is a wall · 2026-12-07

Closed without a build: the entry asked for a quiet thing on day 2's walk, so the tutorial shows a harmless thing that is silent there too. It was measured, found not buildable from an existing row, and closed without a build on the orchestrator's pick, open to the player's overturn.

## The player's words

- The tutorial must teach which obstacles are harmless (inbox #2045 in teal-gecko).
- The lessons and their order are the player's (gentle-owl #1253, minty-dolphin #834); day 1 stays as it is.

## The planners' pick

Fork 14.4 of the tutorial's plan (`docs/evidence/sunny-tapir-glow-plans-2026-12-07/plan-final.md`, section 14.4): both planners said no for day 1 and yes for day 2, whose walk has three thoughts against day 1's five. The record `2026-12-06-sunny-tapir-downy-magpie` built the day-1 half as none and left the day-2 half as this entry.

## What was measured

- A `skip` slot on street 0's line sidewalk, from its middle, in `TutorialLessons._second_walks_layout()`: the dawn's own note said "day 2's tutorial: skip has no tile of its slot the day's rules allow" on every seed tried, and `test_dawn_tutorial` said the skip stood on its slot on 0 of 13 seeds. The probe `tests/probes/sunny_tapir_sight_two.gd` showed day 2's thoughts unchanged on six seeds, bare and with the crowd: the food cart's *fine, with room* at 4.6 to 5.6 s, the car accident's *not that way* at 6.3 to 6.9 s, the way to the park at 23.5 to 24.3 s, and no glow line.
- A sweep of `skip` and `scaffolding` over streets 0, 1, 3 and 4, both sidewalks, six seeds, with the layout's other slots as they are: neither stood once.
- **Why, in the code.** The two are the halves of the soft seal, which `SealPlanner` places: their rows are `scripted_on(0, 1)` with no `ground(...)`, so the dawn offers them no tile.
- **Why, if they could stand.** The skip is pinned `AT_THE_KERB`, 16 px in from the kerb edge, with a 22 px body (`VEHICLE_BODY`), on a 64 px band: 64 - 16 - 22 = 26 px of room, under the 28 px she needs (`FarSidewalk.ROOM`, twice `PLAYER_BODY_RADIUS`, 14 px). `SeenThings._case_of` then gives no case (not *fine, quiet*), and `RouteSidewalkRule` refuses it on her line. The scaffold fills the whole band.
- **The other quiet rows** (every intensity-0 row in `docs/COSTS.md`): the rows that can stand on her sidewalk with a body leave her no room, `delivery_van`, `repair_van` and `construction` placeable, and the seal halves (`skip`, `scaffolding`, `moving_van`, `burnt_out_car`, `works_fence`, `fallen_tree`, `burst_water_main`, `collapsed_frontage`, `barricade` and the craters) with no ground to be placed on at all. `neighbor` (a walker who goes on) and `squirrels` (a flock on a park lawn) are not obstacles on her sidewalk. The one small body, `food_cart` (14 px), has a field (intensity 10), so its thought is *fine, with room*.

## The decision and its reason

**No quiet thing on day 2.** The orchestrator's pick, open to the player's overturn. In the real game every quiet row that can stand on her own sidewalk with a body leaves her no room, so a quiet thing she walks past on her own sidewalk would teach a case the game never has. The tutorial already teaches two harmless things, the market stall (*fine, far*) and the food cart (*fine, with room*). None of the tutorial's measured walks shows the *fine, quiet* case: the committed probe outputs (`docs/evidence/sunny-tapir-sight-two-2026-12-07/probe-output.txt`, `docs/evidence/sunny-tapir-glow-line-2026-12-07/probe-output.txt`) hold *fine, far* (market stall, café tables, chatting mother) and *fine, with room* (food cart) and no *fine, quiet*, and the stills README says it was not captured.

## Options rejected

- **A new small quiet row** (a bollard, a bench, a newspaper stand: body about 14 px, no field, on the sidewalk). It costs a catalogue row and a drawing of its own, and it would exist only for the tutorial. It was the builder's pick for the lesson itself.
- **A placeable, narrower `skip`**: ground added and the body or the kerb pin shrunk until 64 - pin - radius is at least 28. It changes the soft seal's geometry and `docs/COSTS.md`, and it too would be a case only the tutorial shows.

What would make it worth discussing again: a player who has only the tutorial's lessons and is stopped by a silent thing they do not read as passable.
