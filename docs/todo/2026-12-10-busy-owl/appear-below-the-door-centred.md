# She appears just below the door, centred under it, and the camera is centred there before she appears

**Asked** (inbox #2099 in tiny-swan, quoted in the entry's README): she should spawn just below the door, and the camera should centre that position before she spawns.

On day 1's opening shot, she is shown just below her home's door, centred under it (the door is at the middle of the facade), and not at the lot's left corner where `CityMap.doorstep_world_position()` puts her today. The shot's last view is centred on that spot, with no look-ahead ahead of her, and the camera is already there before she is shown, so nothing moves when she appears. This replaces cozy-toad's pick that the view rests a look-ahead ahead of her toward the route; the item quotes it in the pull request and updates `docs/MECHANICS.md`, the record's successor and the review item.

Her facing is built on south, out of the door (the orchestrator's pick, open to the board question `which-way-she-faces-at-the-door`), against `TutorialRoute.facing_from()`'s route facing. A look-ahead that eases in once she walks, as on every other day, then slides the view as she goes; whether that is acceptable, or the camera should stay centred until she moves, is the builder's smaller pick to state.

What else reads `doorstep_world_position()` (the routes, the closure planner, the finale, the resistance's placements, scenery residency) is checked before the spot moves: the day's start and the flood from home must keep their guarantees (`city` skill, the home's doorstep exemption).
