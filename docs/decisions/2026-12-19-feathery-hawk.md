# feathery-hawk — One object says where a park can be entered · 2026-12-22

Step 2 of the entry's plan (hedged parks, park by park, from the player's "are the hedges blocking? That might give a twist to some parks because you can only enter in a few places", inbox #2388 in jolly-otter, and "we can even do four way entrances for the parks", inbox #2442 in plush-yak). Nothing changes in play: no hedge is laid and there is no setting for one.

**Built.** `CalmEdge` answers the ground that touches a calm area, its ways in (`ways_in()`) and where a route that comes to a junction ends (`end_cells_at()`). A way in is a stretch of the area's sides she can step in along, read off the walkable ground, so an open park has one, its whole edge, a court one at each archway, and a park shut along its sides but for two or four gaps has two or four, by the same reading. The map lays the edges when it is finished, holds them for the run and hands them out (`CityMap.calm_edge()`); taking an authored scene's own edges off and on again, which every city does while it is built, drops none. No route ends at a junction with no street, as in the middle of a lot of four blocks that took its streets in. The junction need not be one of the area's: an archway can open straight into the box of a junction on the lot's rim, which no street of the court leads to, and a route ends there.

**Who walked a park's rim for themselves and asks the edge instead:**

| Reader | Asks |
|---|---|
| the day's tree (`RouteTree`), where a route may start and which streets are the park's | `frontage()`, `cells()`, `streets()`, `junctions()` |
| the tutorial route (`TutorialRoute`), where it ends and what is beside its park; her thoughts on the way to the park and back to the route read it there | `end_cells_at()`, `touches()` |
| the streets an area is entered from (`ClosurePlanner.CalmArea.access`), which the count of ways to an area, the street closures and the generator's checks read | `frontage()` |
| the regions (`RegionPlanner`), whose own walk round a calm area records the streets that are gone as well; a commercial square has no edge and is walked from its rect | `frontage()` |
| the fence that shuts a park (`ParkClosure`), and through it day 12's cordon | `ways_in()` |
| the developer's route overlay (`RouteLines`), its last point | `tile_inside_from()` |

**Who does not read the rim, looked at and left:** the seals and the day's line rules read a route's end off the tree (`RouteSource.end_tiles()`); whoever chases her, the red arrow and the escape's planner walk the map's own ground, which will hold a hedge as it holds a statue's footing; what stands in a park (`CalmAreas`, the spoilers, the masts, the people, the trees) asks for the lot, which is step 5's; the generator keeps dead ends off a street beside calm ground by blocks; the drawn paths (`ParkPaths`) run to the four sides of the lawn whatever is outside it, and are handed the ways in by the park's layout (step P2 of the parks' plan).

**Measured beside main:**

- 48 generated cities on all fourteen days (672 days): every tree, every street an area is entered from, every fence that would shut one, every closure and seal, and the escape's two chains are equal, line for line (`tests/probes/route_fingerprint.gd`, which now prints the parks' streets and fences as well; its whole-map hashes of the grid, the floods and the corridor, which read nothing of this, were left out of the run for time).
- After main was merged: every placement of the sampled days and escapes (18823 lines, `placement_fingerprint.gd`) and every officer of day 12's cordon on eleven cities (5892 lines, `cordon_placement_fingerprint.gd` over its first ten seeds and its large park) are equal too.
- With the edges held through a city's building, the regions asking them and the court's middle junction refused: 28 cities on all fourteen days, seven on each of four layouts (the game's, blocks of 10 by 12 with houses four rows deep, courts with two archways, the player's street widths), are equal to main line for line, trees, entry streets, fences, closures, seals, region walls, tutorial routes and the escape's chains. With only a junction with no street refused, eight cities, two on each of those four layouts, are equal again on the same.
- **Time**, on a loaded machine, alternating this and main: planning a day shows no difference beyond the runs' own spread (about 1.1 s a day on both). **Making a city is slower, by about 70 ms in 0.9 s** (16 cities, four runs each): while the map is unfinished each ask works out a whole edge, about 125 asks a city at under 1 ms each, where main walked the rim alone.

**Chosen, open to overturning:**

- **Edges are laid when the map is finished, not kept from the first ask.** The generator asks about calm areas while dead ends and big buildings still go down, and an edge kept from then would be stale. Before that, and while an authored scene shows a part of a map, each ask reads the ground as it stands; the scene recipes' builder lays the edges again after it writes a stretch's ground.
- **Where no way in lies at a junction's box, a route there ends at the nearest one along that side.** For an open park this never comes up, since the ground beside the box is always a way in; it is what makes a park with gaps an answer of the same question.
- **Two of the plan's answers are left to the steps that read them**: the cells walked along a hedge to its gap (step 4) and the ground the day may stand a thing on (step 5). Until then nothing in the game would ask, and the tree still starts its routes at the corners it always did.

**Tried and dropped:** refusing an end at a junction that is not one of `junctions()` does not keep out the junction in the middle of a court's lot, whose box can hold a cell of the court's archway and so make it one of them, and it refuses a real way in, the archway that opens straight into the box of a junction on the lot's rim (on the game's own layout, seed 534632 has one). Whether the junction has a street is the whole rule. `junctions()` still lists the middle one, since the day's tree reads that and no day is to change. `tile_inside_from()` first asked for a tile she steps onto across the rim. A court's archway shares its cell with the court, so for a route to a court there was none and the overlay lost its last point; it asks for the area's tile beside the cell.
