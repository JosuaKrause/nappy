# curly-koala — The view holds still on her while she stands at the start of a day · 2026-12-13

**Asked** (inbox #2078 in dappled-otter, inbox #2099 in tiny-swan): no jump in the view when she appears, and the camera centred on her spot before she appears.

**Found.** From day 3 on the day puts her down facing south (`Stroller.reset_at()`) with the camera snapped onto her, and the camera's look-ahead (`CAMERA_LOOK_AHEAD`, 46 px in her facing, squashed on the up-down axis by `OBLIQUE_Y`, 0.7) eased toward the way she faces at `CAMERA_LOOK_AHEAD_EASE` (3.0 a second) while she stood still. The view slid south by 32 world px in about a second. Days 1 and 2 hide it in the walk out.

**Built.** `Stroller._lead()` answers nothing until her first step of the day: a tick moved by her input or by `lead()` (`_has_stepped`, cleared by `reset_at()`). It then eases in at the same rate as before. Turning on the spot is not a step. `reset_at()` hands `CameraTickPlace` no first step, since a standing camera has none, and a camera that starts from rest later is the tick place's own growth. `docs/MECHANICS.md` says so. Tests, in `tests/test_stroller.gd`: the offset stays zero while she stands (facing south, and put down facing another way) and eases to the squashed lead on a step; the look-ahead case that settled after `reset_at()` now steps first. On main the new cases fail (3 failed checks).

**Measured** (`docs/evidence/curly-koala-still-view-2026-12-13/`, day 3, seed 4242, 640x360 window, a burst of about three seconds): before the fix the picture slid 6 px by the sixth frame and 9 px from the twelfth on; after it, 0 px in every frame.

**Rejected.** Starting the camera already at the look-ahead's rest: the view is still, but she stands 32 world px off centre from the first frame, against the note that the camera is centred on her spot (inbox #2099 in tiny-swan). Measuring the lead from her moved distance instead of a flag: the same answer with a second piece of state to keep in step.

**Open to the player's overturn** (the orchestrator's reading, filed with the entry): no look-ahead while she stands, easing in on her first step, and a turn on the spot is not a step.
