# mossy-moose — Where she touches a roadblock from is worked out once · 2026-12-13

*(Filed from a review finding, not from the player's words.)* One agent branch, `game-mossy-moose-touch-ground`. Nothing changes in play.

**What it is.** `RuledRoadblockGround.tiles_touching()` (`src/events/model/dawn_phases/ruled_roadblock_ground.gd`) owns how far from a roadblock's body she touches it, the plan's disc plus a tile and a half, and the walk over the square of tiles round the body. It gives the tiles on the map within that reach, by row and then by column. Its two callers keep their own questions: the dawn's close by takes every one that is walkable and not shut, and the resistance director takes the nearest one on her paths that is reachable from home. The order is the one both loops had, so a tie between two tiles at one distance falls as it did.

**Cost.** The director now measures a distance for every tile of the square before it asks her paths, where it skipped the tiles off her paths first. It runs only while the director looks for day 13's roadblock, never each frame.

**How it is held.** `tests/test_ruled_roadblock_ground.gd`, on a drawn street: the farthest tile of the reach is in, the next one out is not, and the order is by row and then by column. The reach widened by a tile fails it. The suites of the roadblock phase, the dawn, day 13's guard, the resistance reach and the scheduler pass with the check counts they had.

**Rejected.** A method on `EventPlan`: it would have to ask the map's questions. One function with a flag or a callable for the two callers' filters: a mode switch over two different questions. The walkable and shut filter inside the owner: the director's tiles come from her paths and need neither.
