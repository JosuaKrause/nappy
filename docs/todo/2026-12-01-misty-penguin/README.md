priority: next

# misty-penguin — Game decisions read the camera's steady per-tick place, the picture keeps its easing · filed 2026-12-01

**Proposed, not asked for** (the orchestrator's pick, from the review of the pull request that made headless runs repeatable, sunny-swan; open to overturn, inbox #1831 in dotted-raven). The player's ask behind it is that a street holds the same events whatever her path (inbox #1268 in olive-ferret) and that the game is not laggy (speckled-elk #1811); neither says what the sight tests read.

**The problem.** Several yes-or-no decisions about whether and when something comes are taken against `VisibleView`, which `EventManager` sets each tick from `Stroller.view_centre_of()`: the drawn camera's eased, physics-interpolated place. That place is a fact of the frame's wall-clock timing, so near the edge of the view a decision can flip on a different tick from one run to the next. The dawn's plan, a unit's draw and the streaming read her position only, so what a street holds and where is the seed's; these decisions are not. A slow machine that runs several ticks a frame widens the gap between the drawn place and the tick's own (speckled-elk #1811).

**The pick.** The decisions read the camera's own smoothed place on each physics tick (smoothing runs on the physics callback, `process_callback = 0`, and the look-ahead is set in `_physics_process()` through `_update_camera()`), not her unsmoothed place, which the record sunny-swan rejects because a sent-in thing would pop into the picture. The drawn picture keeps its interpolation. The two differ by at most one tick of camera travel, so placing a thing out of sight of that view grown by one tick's travel does not pop in.

**Plainer alternative.** Keep the drawn view for the decisions and accept that their tick follows frame timing, as the architecture doc now says; the player decides.

Items: measure-the-unexplained-point.md, list-the-readers.md, steady-view-for-the-decisions.md.
