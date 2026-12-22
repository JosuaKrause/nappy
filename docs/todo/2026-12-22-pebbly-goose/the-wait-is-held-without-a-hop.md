# The wait is held without a hop

**What the player gets:** a walker who waits for somebody stands still until they walk on, and walks on with a step.

**Where it is:** the 2.5 s are `BUMP_STEP_ASIDE_TIME` in `src/autoload/tuning.gd`, and the wait is in `src/crowd/walker_strategy.gd` (`step_aside()` starts it, `_yield_factor()` answers no speed while it lasts). **crowd-traffic** governs them.

**Built when:** a traced walker that is made to wait twice in a row covers no ground between the two waits without a step of its picture.
