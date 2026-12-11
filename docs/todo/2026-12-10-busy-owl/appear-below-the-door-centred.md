# She appears just below the door, centred under it, and the camera is centred there before she appears

**Asked** (inbox #2099 in tiny-swan, quoted in the entry's README): she should spawn just below the door, and the camera should centre that position before she spawns.

On day 1's opening shot, she is shown just below her home's door, centred under it (the door is at the middle of the facade), and not at the lot's left corner where `CityMap.doorstep_world_position()` puts her today. The shot's last view is centred on that spot, with no look-ahead ahead of her, and the camera is already there before she is shown. This replaces cozy-toad's pick that the view rests a look-ahead ahead of her toward the route; the change quotes it and updates `docs/MECHANICS.md`.

**Asked, second note** (inbox #2101 in tiny-swan, quoted in the entry's README): she appears where stepping out of the door facing down puts her, facing south. On days 1 and 2 she then walks down by herself (the game leads her, as `Stroller.lead()` does) and turns to face the route's direction (`TutorialRoute.facing_from()`) before the player gains control. Every other day she simply appears facing south. This replaces cozy-toad's at-rest look-ahead and golden-sparrow's start facing as they stand; the route facing is kept, reached by the walk.

**Proposed, not asked for** (the filer's, open to overturn): the walk is about one step down onto the sidewalk's middle, at her own walking speed, and the camera either follows the walk or stays centred where she appeared; the builder picks the smaller one and says so.

What else reads `doorstep_world_position()` (the routes, the closure planner, the finale, the resistance's placements, scenery residency) is checked before the spot moves: the day's start and the flood from home must keep their guarantees (`city` skill, the home's doorstep exemption).
