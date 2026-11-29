# Name what makes the events' tick frames up to 106 ms

`events` holds frames of 31 to 106 ms on a route walk with nothing a mark or a task explains (day 8, seed 12345: 106 ms; day 8, seed 777: 65 and 62 ms; day 12, seed 777: 31 ms), inside `EventManager._physics_process()`. On v0.29.2 the same walks never take more than 4.1 ms in `events`, so this is a regression with a range of commits to search (`git log v0.29.2..origin/main` on the tick's steps), and the largest game-side hitch the record names. The tick's steps (`step_what_is_ahead()`: the units drawn near her, the sited beats, the streaming and what is owed ahead; `step_the_encounters()`; the warnings) are one bucket, so a frame names the manager and not the step.

**Proposed, not asked for:** split `events` by those steps in the frame record, as `resistance` and `rig` were split out of `physics_rest`, then cut the largest of them without changing a placement.
