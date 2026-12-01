priority: next

# misty-penguin — Game decisions read a per-tick view place the stroller steps itself, the picture keeps its easing · filed 2026-12-01

**Proposed, not asked for** (the orchestrator's pick, from the review of the pull request that made headless runs repeatable, sunny-swan, and amended by the measurement in the record misty-penguin; open to overturn, inbox #1831 in dotted-raven). The player's ask behind it is that a street holds the same events whatever her path (inbox #1268 in olive-ferret) and that the game is not laggy (speckled-elk #1811); neither says what the sight tests read.

**The problem.** Yes-or-no decisions about whether, where and when something comes are taken against `VisibleView`, which `EventManager` sets each tick from `Stroller.view_centre_of()`: the drawn camera's `get_screen_center_position()`. That place is a fact of the frame loop, not of the tick: the engine's smoothing takes its steps with the frames (three a tick when one frame is drawn a tick, more when more are), and interpolation puts the place between two ticks by the frame's fraction. Near the edge of the view a decision can flip on a different tick from one run to the next, and the record misty-penguin lists every reader (fifteen, of which seven move what she meets). The dawn's plan, a unit's draw and the streaming read her position only, so what a street holds and where is the seed's; these decisions are not. A slow machine that runs several ticks a frame widens the gap between the drawn place and the tick's own (speckled-elk #1811).

**The pick.** The decisions read a place the stroller steps itself on each physics tick: her place followed with a fixed share per tick, plus the look-ahead she already steps on the tick. The camera node is told that place with its own smoothing off and its physics interpolation on, so the picture is eased by the stroller's law and drawn between two tick places. The engine camera's own per-tick place is not an option (it follows the frame loop, which the record misty-penguin measures), and her unsmoothed place, which the record sunny-swan rejects, would pop a sent-in thing into the picture. The drawn view and the tick place then differ by at most one tick of the camera's travel, the margin the placing of a thing out of sight is grown by.

**Plainer alternative.** Keep the drawn view for the decisions and accept that their tick follows frame timing, as the architecture doc says; the player decides.

Items: steady-view-for-the-decisions.md.
