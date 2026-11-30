# Place the task without a hitch in the tick that touches its mark: what is left

The touch of a mark places the next task in one physics callback (`ResistanceDirector._begin_step()`, the frame record's `resistance` bucket). What remains, 6 to 30 ms a touch, headless on a `--route` walk:

- `WayConfirmation` asks `DayReach.paths_within()` (her paths over a circle of the drawn ground) once for the placed tile and once for day 8's door frontage, with the same circle: about 5 ms each. A memo in `DayReach` or `WayConfirmation` (`src/events/model`) holds it.
- Day 10's neighbor start (`_send_the_neighbor_home()`, about 30 ms in `_begin_step()`).
- `_rig_her_route_for()`, 2 to 5 ms on days 6, 7 and 11.

**Proposed, not asked for:** the same cuts as before, exact caching and asking the nearest first, read from `probes/director_placement_fingerprint.gd` equal line for line.
