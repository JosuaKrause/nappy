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

**Which way she faces is settled by a second note** (inbox #2101 in tiny-swan, direct quote): "then let's do this: she spawns exactly where it would make sense when exiting the door facing down. on day 1 and 2 she then automatically walks down and faces the correct direction before the player gains control". It answers the board question which-way-she-faces-at-the-door.

**Read as** (the filer's reading of #2101):
- she appears exactly where stepping out of the door facing down puts her: just below the door, centred under it, facing south;
- on days 1 and 2 she then walks down by herself (the game leads her, as `Stroller.lead()` does) and turns to face the route's direction (`TutorialRoute.facing_from()`) before the player gets control;
- every other day she simply appears facing south;
- the camera is centred on where she appears, before she appears.

**What this replaces, as they stand:**
- cozy-toad's at-rest look-ahead (the shot ends on a view a look-ahead ahead of her toward the route). It is replaced by a view centred on where she appears.
- cozy-toad's spot, quoted from its record's picks open to overturn: "She appears on the doorstep tile, where the day has always put her, at the foot of her front steps below the door. The alternative is a short walk down the steps out of the doorway, which the words do not ask for and which would move her start." It is replaced by her spot just below the door, centred under it, on every day, which does move her start; and on days 1 and 2 #2101 now asks for a walk down, so the rejected alternative's walk is built, as the game's own lead after she appears, not as a walk down steps out of the doorway.
- golden-sparrow's start facing (she starts facing `TutorialRoute.facing_from()`). It is replaced by facing south at the spot; the route facing is kept, reached by the walk on days 1 and 2.

**Scope.** Her spot just below the door, centred under it, and facing south apply on every day, since it is where every day starts (`doorstep_world_position()` has many readers, which the item checks first). The walk down and the turn to the route's facing are days 1 and 2 only.

**The item.** `appear-below-the-door-centred.md`.

**Proposed, not asked for** (the filer's, open to the player's overturn): how far she walks down (about one step, onto the sidewalk's middle), its speed (her own walk), and whether the camera follows the walk or stays where it is centred; the band `now`, as a playtest note. After a skip of the opening shot she lands at the walk's end, already turned, with no pop (the filer's pick; the words say nothing of a skip). The plainer alternatives: a longer walk, a faster one, a camera that stays; after a skip, she appears at the spot facing south with the walk and turn left out.
