# What a park is given: its kind, its middle, its corners

**What the player gets:** parks that differ from one another: a fountain garden, a pond garden, an open park with a wide lawn or a paved quiet square, each with what stands in its middle and what its corners are for, and in a large park a playground with more than the swings.

**The middles are approved**, shown as pictures: "honestly all variations can go in", narrowed for small parks to "only if there is still a reason in the game for them to show up" (inbox #2735 in pebbly-hawk). Read as: today's parks of one block are given middles until the entry tiny-finch's sizes come (the orchestrating session's reading, open to correction).

**What it is:** what is left of steps 1 to 4 of the rule in [plan.md](plan.md), section 1, with what [plan-2.md](plan-2.md), sections 1 and 3, add. `ParkLayout` (`src/city/park_layout.gd`) is handed a park's ways in, the style of its paths and the size of its sand, and lays the open place, the paths and the playground (the record minty-ibis). Left to build:

- **The kind.** Which park is which of the four is rolled from the city's seed (proposed) and handed to the layout: its ways in, what stands in its middle (a fountain, a statue, a round bed or nothing) and what its corners are for, a pond among them.
- **The middle and the corners.** The layout takes neither. The open place has the size its middle needs: round a fountain 256 by 176 px, where the largest it lays is 168 by 120 (`ParkPaths.PLACES`).
- **The sand.** A large park is handed a playground of 7 by 4 tiles, a narrow one 3 by 3 with the swings alone. The game hands every park 3 by 3. Their word on that ground: "the playground floor itself should be crashpad flooring mats or whatever is used for playground floors" (inbox #2736 in amber-marten). **Read as** (the assistant's reading): a soft safety floor and not sand, which is in the sandbox alone.
- **The ways in of a hedged park** are answered by the map's one object for a calm area, `CityMap.calm_edge()` (its `ways_in()`, read off the walkable ground by `CalmEdge`, `src/routes/calm_edge.gd`), each opening one `ParkLayout.Entrance` at its middle. The layout is handed them and `CalmEdge` never asks the layout, so a hedge stands, gaps and all, before a park's paths are laid.
- **The swing frame** is stood by `City._dress_block()`; it goes to `ParkFurniture`, the one owner of a park's things, when the sand's size does.

**Waits for:** nothing for what the layout takes. What stands in a middle or a corner comes with [benches-trees-and-people.md](benches-trees-and-people.md) and [a-pond-in-some-parks.md](a-pond-in-some-parks.md); a hedged kind waits for the hedges (the entry feathery-hawk).

**Shown to the player:** each kind of park captured from the game, with her in it.

**The large playground is 8 by 6 tiles**, in place of the 7 by 4 above: of the layout shown at that size, with three children in the sandbox, the player said "looks good" (inbox #2752 in calm-gecko). What they said of its floor and its sandbox is in the entry curly-walrus (its item on the playground).
