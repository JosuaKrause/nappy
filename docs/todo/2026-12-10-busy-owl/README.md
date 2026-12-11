priority: now

# busy-owl — She appears below the door, centred, with the camera centred there first · filed 2026-12-10

**The player's words** (inbox #2099 in tiny-swan; the playtest file is `docs/playtests/2026-12-10-tiny-swan.md`), direct quote: "also, the player spawns far away from the door facing the wrong direction. what is the choice for the direction? is there anything behind it? otherwise it should just spawn just below the door. and the camera should center that position *before* the player spawns".

**Read as** (the filer's reading):
- she appears just below her home's door, centred under it, not at the home lot's left corner where `CityMap.doorstep_world_position()` puts her today (the tile below the home rect's left edge, half a tile right if that is walkable); the door is drawn at the middle of the facade;
- the camera is centred on that spot before she appears: the opening shot's view comes to rest centred on it, not a look-ahead ahead of her.

**What exists today** (searched: `tools/decisions.sh golden-sparrow`, the record cozy-toad, `docs/review/2026-12-09-cozy-toad.md`, `src/city/city_map.gd`, `src/routes/tutorial_route.gd`).
- `CityMap.doorstep_world_position()` is "the pavement outside the front door, not the doorway itself": the tile just below the home rect's left edge, or half a tile to its right when that tile is walkable. It is where every day starts and ends, so many systems read it (the route tree, the closure planner, the finale planner, scenery residency, the resistance director).
- The way she faces on day 1 is `TutorialRoute.facing_from()` (record golden-sparrow, "Day 1's ground is one street along her own street, the bend, then four"): toward the route's first leg, not out of the door.
- The record cozy-toad (`docs/decisions/2026-12-09-cozy-toad.md`) put her look-ahead at rest before she is shown (`Stroller.settle_the_view()`), so the shot ends on a view that stands `Stroller.CAMERA_LOOK_AHEAD` (46 px) ahead of her toward the route. Its review item named this a pick the run can overturn: "the shot ends on her view at rest, which stands a look-ahead ... ahead of her toward the route rather than centred on her, so the camera does not move once she is shown". This entry overturns that pick (the filer's reading of the words; the items say what replaces it).

**Which way she faces is not settled by the player's words.** The board holds the question `which-way-she-faces-at-the-door`. The orchestrator's pick, which this entry is built on and which the board's answer can overturn, is south, out of the door, against the route facing of record golden-sparrow (`TutorialRoute.facing_from()`). If the answer differs, only the facing item changes.

**The item.** `appear-below-the-door-centred.md`.

**Proposed, not asked for** (the filer's): the band `now`, as a playtest note; building on south for the facing; keeping the day's start and end position as it is for every other day and system unless the item finds the new spot must be the day's start position too (the item says which).
