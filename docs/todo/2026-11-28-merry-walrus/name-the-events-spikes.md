# Name what makes the events' tick frames 20 to 62 ms

`events` holds frames of 20 to 62 ms on a route walk with nothing a mark or a task explains (day 8, seed 777, at 8.97 s: 62 ms in one tick; day 12, seed 777, at 4.8 s and 6.5 s: 29 and 30 ms), inside `EventManager._physics_process()`. The tick's steps (`step_what_is_ahead()`: the units drawn near her, the sited beats, the streaming and what is owed ahead; `step_the_encounters()`; the warnings) are one bucket, so a frame names the manager and not the step.

**Proposed, not asked for:** split `events` by those steps in the frame record, as `resistance` and `rig` were split out of `physics_rest`, then cut the largest of them without changing a placement.
