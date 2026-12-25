# The rig walks past a guard who has left his roadblock

**Seen:** on the last night's walk out through the tunnel on seed 555001, the route rig turns back and forth while a roadblock's guard is on its heels and runs out of time, with the way open (https://github.com/JosuaKrause/nappy/pull/2615#discussion_r5028432809).

**The cause,** read from the code by that review: `RouteRigPlanner._is_stationary_hazard()` (`src/dev/route_rig_planner.gd`) goes by the event's row, which says a roadblock holds its place. So the ground to keep off moves with a guard who is chasing her, and the next step is shut each time he runs beside her.

**What it takes:** ground round a chasing guard is not read as standing ground.

**What is judged:** that walk ends by the exit, and the rig's own suite (`tests/test_route_rig.gd`). The times of the last night's other walks, taken with the same rig, may be too long for the same reason.
