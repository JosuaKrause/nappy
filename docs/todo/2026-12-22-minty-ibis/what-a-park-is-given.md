# What a park is given: its kind, its middle, its corners

**What the player gets:** parks that differ from one another: a fountain garden, a pond garden, an open park with a wide lawn or a paved quiet square, each with what stands in its middle and what its corners are for, and in a large park a playground with more than the swings.

**The middles are approved**, shown as pictures: "honestly all variations can go in", narrowed for small parks to "only if there is still a reason in the game for them to show up" (inbox #2735 in pebbly-hawk). Read as: today's parks of one block are given middles until the entry tiny-finch's sizes come (the orchestrating session's reading, open to correction).

**What it is:** what is left of steps 1 to 4 of the rule in [plan.md](plan.md), section 1, with what [plan-2.md](plan-2.md), sections 1 and 3, add. `ParkLayout` (`src/city/park_layout.gd`) is handed a park's ways in, the style of its paths and the size of its sand, and lays the open place, the paths and the playground (the record minty-ibis). Left to build:

- **The kind.** Which park is which of the four is rolled from the city's seed (proposed) and handed to the layout: its ways in, what stands in its middle and what its corners are for, a pond among them. The middle is rolled and stands already, apart from any kind (`CityMap._middle_of_the_park()`: a fountain, a statue, a round bed or nothing).
- **The open place has the size its middle needs.** Round a small fountain in a park of one block the gravel is 14 px wide at the sides and 11 above and below, and the benches stand back on the grass; no such park of twenty cities has room for a wider place, since the sand begins at its edge, so the place is chosen before the sand is laid. That moves sand, and the save's format goes up with it.
- **The larger fountain stands in the middle of large parks**, where the small one stands now. Its round of gravel is 256 by 176 px, where the largest the layout lays is 168 by 120 (`ParkPaths.PLACES`), and that round's pictures (`round_wide*`) are on the parks' page while the ground is laid from the ground's page alone (`GroundKit`), so they move there. Whether it is right for a large park is asked in the review item minty-ibis-mossy-chipmunk.
- **The corners.** The layout takes nothing for them.
- **The sand.** A large park is handed a playground of 7 by 4 tiles, a narrow one 3 by 3 with the swings alone. The game hands every park 3 by 3. Their word on that ground: "the playground floor itself should be crashpad flooring mats or whatever is used for playground floors" (inbox #2736 in amber-marten). **Read as** (the assistant's reading): a soft safety floor and not sand, which is in the sandbox alone.
- **The ways in of a hedged park** are answered by the map's one object for a calm area, `CityMap.calm_edge()` (its `ways_in()`, read off the walkable ground by `CalmEdge`, `src/routes/calm_edge.gd`), each opening one `ParkLayout.Entrance` at its middle. The layout is handed them and `CalmEdge` never asks the layout, so a hedge stands, gaps and all, before a park's paths are laid.
- **The swing frame** is stood by `City._dress_block()`; it goes to `ParkFurniture`, the one owner of a park's things, when the sand's size does.

**Waits for:** nothing for what the layout takes. A pond in a corner comes with [a-pond-in-some-parks.md](a-pond-in-some-parks.md); a hedged kind waits for the hedges (the entry feathery-hawk).

**Shown to the player:** each kind of park captured from the game, with her in it.
